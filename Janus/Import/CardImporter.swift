import Foundation

/// What happened during an import, for showing the user a summary.
struct ImportReport {
    var addedTitles: [String] = []
    var skippedDuplicates: Int = 0
    /// Filenames that could not be paired (missing their other side).
    var unpairedFiles: [String] = []

    var summary: String {
        var lines: [String] = []
        if !addedTitles.isEmpty {
            lines.append("Added \(addedTitles.count) card(s): \(addedTitles.joined(separator: ", "))")
        }
        if skippedDuplicates > 0 {
            lines.append("Skipped \(skippedDuplicates) already in your deck.")
        }
        if !unpairedFiles.isEmpty {
            lines.append("Couldn't pair: \(unpairedFiles.joined(separator: ", ")). "
                         + "Select both the -front and -back image.")
        }
        return lines.isEmpty ? "Nothing to import." : lines.joined(separator: "\n")
    }
}

/// Imports front/back PNG pairs picked in the file importer.
///
/// Pairing: by the `id` + `side` in each file's embedded `flummi-card`
/// metadata (docs/card-format.md). Files without readable metadata fall back
/// to filename pairing (`<slug>-front.png` / `<slug>-back.png`).
/// Duplicates (same card id) are skipped; unpaired files are reported.
@MainActor
enum CardImporter {

    /// One picked file, identified as one side of one card.
    private struct SideFile {
        var url: URL
        var cardID: String
        var side: CardSide
        var metadata: CardMetadata?   // nil for filename-fallback files
        var fallbackTitle: String     // slug, used when metadata is absent
    }

    static func importFiles(_ urls: [URL], into store: CardStore) -> ImportReport {
        var report = ImportReport()

        // 1. Identify each file as front/back of some card id.
        var sides: [SideFile] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            if let metadata = readMetadata(from: url) {
                sides.append(SideFile(url: url, cardID: metadata.id,
                                      side: metadata.side, metadata: metadata,
                                      fallbackTitle: metadata.word ?? metadata.id))
            } else if let fallback = filenameFallback(for: url) {
                sides.append(fallback)
            } else {
                report.unpairedFiles.append(url.lastPathComponent)
            }
        }

        // 2. Group by card id; a card needs one front and one back.
        let grouped = Dictionary(grouping: sides, by: \.cardID)
        for (cardID, files) in grouped {
            guard let front = files.first(where: { $0.side == .front }),
                  let back = files.first(where: { $0.side == .back }) else {
                report.unpairedFiles.append(contentsOf: files.map { $0.url.lastPathComponent })
                continue
            }
            guard !store.contains(id: cardID) else {
                report.skippedDuplicates += 1
                continue
            }

            // 3. Copy images into the app container and create the card.
            let meta = front.metadata ?? back.metadata
            let safeID = cardID.replacingOccurrences(of: "/", with: "-")
            let frontName = "\(safeID)-front.png"
            let backName = "\(safeID)-back.png"
            do {
                try copy(front.url, to: store.imageURL(for: frontName))
                try copy(back.url, to: store.imageURL(for: backName))
            } catch {
                report.unpairedFiles.append(front.url.lastPathComponent)
                continue
            }

            let card = Card(
                id: cardID,
                title: meta?.word ?? front.fallbackTitle,
                subtitle: meta?.pinyin,
                meaning: meta?.meaning,
                example: meta?.example,
                components: meta?.components?.map(\.component) ?? [],
                frontImageFile: frontName,
                backImageFile: backName
            )
            store.add(card)
            report.addedTitles.append(card.title)
        }
        return report
    }

    private static func copy(_ source: URL, to destination: URL) throws {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: source, to: destination)
    }

    /// `<slug>-front.png` / `<slug>-back.png` → card id `file:<slug>`.
    private static func filenameFallback(for url: URL) -> SideFile? {
        let name = url.deletingPathExtension().lastPathComponent
        for side in [CardSide.front, .back] {
            let suffix = "-\(side.rawValue)"
            if name.hasSuffix(suffix) {
                let slug = String(name.dropLast(suffix.count))
                return SideFile(url: url, cardID: "file:\(slug)", side: side,
                                metadata: nil, fallbackTitle: slug)
            }
        }
        return nil
    }

    // MARK: - PNG metadata

    /// Reads the JSON in the PNG text chunk with keyword `flummi-card`.
    ///
    /// Parsed by hand rather than via ImageIO: ImageIO only surfaces known
    /// PNG keys, while arbitrary text chunks are exactly what we need.
    /// Supports `tEXt` (Latin-1) and uncompressed `iTXt` (UTF-8) — the two
    /// forms Pillow writes. Compressed `zTXt` is not supported.
    static func readMetadata(from url: URL) -> CardMetadata? {
        guard let data = try? Data(contentsOf: url),
              let json = pngTextChunk(keyword: "flummi-card", in: data)
        else { return nil }
        return try? JSONDecoder().decode(CardMetadata.self, from: json)
    }

    /// Walks PNG chunks looking for a text chunk with the given keyword.
    /// Chunk layout: 4-byte big-endian length, 4-byte type, data, 4-byte CRC.
    static func pngTextChunk(keyword: String, in data: Data) -> Data? {
        let signature: [UInt8] = [137, 80, 78, 71, 13, 10, 26, 10]
        guard data.count > signature.count, Array(data.prefix(8)) == signature else { return nil }

        var offset = 8
        while offset + 12 <= data.count {
            let length = Int(data[offset]) << 24 | Int(data[offset + 1]) << 16
                       | Int(data[offset + 2]) << 8 | Int(data[offset + 3])
            let type = String(bytes: data[(offset + 4)..<(offset + 8)], encoding: .ascii)
            let chunkStart = offset + 8
            let chunkEnd = chunkStart + length
            guard chunkEnd <= data.count else { return nil }
            let chunk = data[chunkStart..<chunkEnd]

            if type == "tEXt", let text = parseTEXt(chunk, keyword: keyword) {
                return text
            }
            if type == "iTXt", let text = parseITXt(chunk, keyword: keyword) {
                return text
            }
            if type == "IEND" { break }
            offset = chunkEnd + 4   // skip CRC
        }
        return nil
    }

    /// tEXt: keyword, 0x00, Latin-1 text.
    private static func parseTEXt(_ chunk: Data, keyword: String) -> Data? {
        guard let zero = chunk.firstIndex(of: 0),
              String(bytes: chunk[..<zero], encoding: .isoLatin1) == keyword
        else { return nil }
        let text = chunk[(zero + 1)...]
        // JSON is ASCII-safe apart from string contents; re-encode via Latin-1
        // string so the decoder always sees valid UTF-8.
        guard let string = String(bytes: text, encoding: .isoLatin1) else { return nil }
        return string.data(using: .utf8)
    }

    /// iTXt: keyword, 0x00, compression flag, compression method,
    /// language tag, 0x00, translated keyword, 0x00, UTF-8 text.
    private static func parseITXt(_ chunk: Data, keyword: String) -> Data? {
        guard let zero = chunk.firstIndex(of: 0),
              String(bytes: chunk[..<zero], encoding: .isoLatin1) == keyword
        else { return nil }
        var rest = chunk[(zero + 1)...]
        guard rest.count >= 2, rest[rest.startIndex] == 0 else { return nil }  // uncompressed only
        rest = rest.dropFirst(2)
        // Skip language tag and translated keyword (both NUL-terminated).
        for _ in 0..<2 {
            guard let end = rest.firstIndex(of: 0) else { return nil }
            rest = rest[(end + 1)...]
        }
        return Data(rest)
    }
}
