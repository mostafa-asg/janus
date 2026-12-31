import Foundation

/// Owns the deck: card records (JSON) + image files, both in the app
/// container under Application Support/Janus/. No server, no accounts.
@MainActor
final class CardStore: ObservableObject {
    @Published private(set) var cards: [Card] = []

    /// Application Support/Janus/
    let rootDirectory: URL
    /// Application Support/Janus/Images/
    var imagesDirectory: URL { rootDirectory.appendingPathComponent("Images", isDirectory: true) }
    private var deckFile: URL { rootDirectory.appendingPathComponent("cards.json") }

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory,
                                               in: .userDomainMask)[0]
        rootDirectory = support.appendingPathComponent("Janus", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDirectory,
                                                 withIntermediateDirectories: true)
        load()
    }

    // MARK: - Queries

    /// Cards due for review, hardest (lowest box) first, shuffled within a box.
    var dueCards: [Card] {
        cards.filter(\.isDue)
            .shuffled()
            .sorted { $0.box < $1.box }
    }

    var knownCount: Int { cards.filter { $0.box >= 4 }.count }

    func contains(id: String) -> Bool {
        cards.contains { $0.id == id }
    }

    func imageURL(for filename: String) -> URL {
        imagesDirectory.appendingPathComponent(filename)
    }

    // MARK: - Mutations

    func add(_ card: Card) {
        cards.append(card)
        save()
    }

    func grade(cardID: String, correct: Bool) {
        guard let index = cards.firstIndex(where: { $0.id == cardID }) else { return }
        Leitner.grade(&cards[index], correct: correct)
        save()
    }

    func delete(cardID: String) {
        guard let index = cards.firstIndex(where: { $0.id == cardID }) else { return }
        let card = cards.remove(at: index)
        try? FileManager.default.removeItem(at: imageURL(for: card.frontImageFile))
        try? FileManager.default.removeItem(at: imageURL(for: card.backImageFile))
        save()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: deckFile),
              let decoded = try? JSONDecoder().decode([Card].self, from: data)
        else { return }   // first launch: empty deck
        cards = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(cards) else { return }
        try? data.write(to: deckFile, options: .atomic)
    }
}
