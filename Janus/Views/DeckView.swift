import SwiftUI

/// Grid of every card (fronts), tap for the back and review stats.
struct DeckView: View {
    @EnvironmentObject private var store: CardStore

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        NavigationStack {
            Group {
                if store.cards.isEmpty {
                    ContentUnavailableView(
                        "No cards yet",
                        systemImage: "rectangle.stack",
                        description: Text("Import a front/back pair from the Today tab.")
                    )
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(store.cards) { card in
                                NavigationLink(value: card.id) {
                                    VStack(spacing: 6) {
                                        CardImageView(filename: card.frontImageFile)
                                        Text(card.title)
                                            .font(.subheadline)
                                            .lineLimit(1)
                                        Text("Box \(card.box)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Deck")
            .navigationDestination(for: String.self) { cardID in
                if let card = store.cards.first(where: { $0.id == cardID }) {
                    CardDetailView(card: card)
                }
            }
        }
    }
}

/// One card in detail: back image, breakdown, stats, delete.
struct CardDetailView: View {
    @EnvironmentObject private var store: CardStore
    @Environment(\.dismiss) private var dismiss
    let card: Card

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardImageView(filename: card.backImageFile)

                VStack(alignment: .leading, spacing: 4) {
                    Text(card.title).font(.title2.bold())
                    if let subtitle = card.subtitle {
                        Text(subtitle).foregroundStyle(.secondary)
                    }
                    if let meaning = card.meaning {
                        Text(meaning)
                    }
                    if let example = card.example {
                        Text(example).italic().foregroundStyle(.secondary)
                    }
                }

                if !card.components.isEmpty {
                    Divider()
                    Text("Building blocks").font(.headline)
                    ForEach(card.components) { component in
                        HStack {
                            Text(component.text).font(.title3)
                            if let reading = component.reading {
                                Text(reading).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let meaning = component.meaning {
                                Text(meaning)
                            }
                        }
                    }
                }

                Divider()
                Text("Review").font(.headline)
                LabeledContent("Box", value: "\(card.box) of \(Leitner.maxBox)")
                LabeledContent("Next due",
                               value: card.dueDate.formatted(date: .abbreviated, time: .omitted))
                LabeledContent("Times seen", value: "\(card.timesSeen)")
                LabeledContent("Got it", value: "\(card.timesCorrect)")

                Button(role: .destructive) {
                    store.delete(cardID: card.id)
                    dismiss()
                } label: {
                    Label("Delete card", systemImage: "trash")
                }
                .padding(.top, 8)
            }
            .padding()
        }
        .navigationTitle(card.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
