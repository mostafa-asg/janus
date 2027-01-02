import Foundation

/// Which face of a card an image shows.
enum CardSide: String, Codable {
    case front
    case back
}

/// One building block of a card's answer — e.g. 明 (míng, "bright") in 明天.
/// Kept language-agnostic: `text` is the piece, `reading` how it sounds.
struct Component: Codable, Hashable, Identifiable {
    var text: String
    var reading: String?
    var meaning: String?

    var id: String { text }
}

/// A flashcard: a front/back image pair plus review state.
/// Images live as files in the app container; only filenames are stored here.
struct Card: Codable, Hashable, Identifiable {
    /// Unique id from the card metadata, e.g. "zh-ming-tian-2026-12-31".
    var id: String
    /// Prompt text, e.g. "明天" or "die Strecke". May be empty for
    /// filename-only imports.
    var title: String
    /// Reading/pronunciation, e.g. "míngtiān". Optional.
    var subtitle: String?
    var meaning: String?
    var example: String?
    var components: [Component]

    /// Filenames inside the store's Images directory.
    var frontImageFile: String
    var backImageFile: String

    // Review state (Leitner).
    var box: Int = 1                 // 1...5
    var dueDate: Date = Date()       // new cards are due immediately
    var timesSeen: Int = 0
    var timesCorrect: Int = 0
    var lastReviewedAt: Date?
    var createdAt: Date = Date()

    /// Due for the whole calendar day of `dueDate`, so cards graded before
    /// this fix (with a time-of-day in their due date) also appear in the
    /// morning of their due day.
    var isDue: Bool {
        Calendar.current.startOfDay(for: dueDate) <= Date()
    }
}

/// The JSON embedded in each PNG's `flummi-card` text chunk.
/// Spec: docs/card-format.md. Unknown fields are ignored by the decoder,
/// so generators can extend the format without breaking the app.
struct CardMetadata: Decodable {
    var id: String
    var side: CardSide
    var word: String?
    var pinyin: String?
    var meaning: String?
    var example: String?
    var components: [ComponentDTO]?

    struct ComponentDTO: Decodable {
        var char: String
        var pinyin: String?
        var meaning: String?

        var component: Component {
            Component(text: char, reading: pinyin, meaning: meaning)
        }
    }
}
