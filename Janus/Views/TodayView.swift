import SwiftUI
import UniformTypeIdentifiers

/// Home screen: how many cards are due, start the game, import new pairs.
struct TodayView: View {
    @EnvironmentObject private var store: CardStore
    @State private var showingGame = false
    @State private var showingImporter = false
    @State private var importReport: ImportReport?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Text("🏛️")
                    .font(.system(size: 64))
                Text("Janus")
                    .font(.largeTitle.bold())

                if store.cards.isEmpty {
                    Text("No cards yet.\nImport a front/back image pair to begin.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                } else if store.dueCards.isEmpty {
                    Text("All done for today 🎉")
                        .font(.title3)
                    Text("\(store.cards.count) cards in your deck · \(store.knownCount) nearly known")
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(store.dueCards.count) card(s) due")
                        .font(.title3)
                    Text("\(store.cards.count) in deck · \(store.knownCount) nearly known")
                        .foregroundStyle(.secondary)
                    Button {
                        showingGame = true
                    } label: {
                        Text("Start guessing")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal, 40)
                }

                Spacer()

                Button {
                    showingImporter = true
                } label: {
                    Label("Import card images", systemImage: "square.and.arrow.down")
                }
                Text("Select both the -front and -back PNGs\n(you can pick many pairs at once).")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("Today")
            .fullScreenCover(isPresented: $showingGame) {
                GameView(queue: store.dueCards)
            }
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: [.png, .image],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    importReport = CardImporter.importFiles(urls, into: store)
                }
            }
            .alert("Import", isPresented: Binding(
                get: { importReport != nil },
                set: { if !$0 { importReport = nil } }
            )) {
                Button("OK", role: .cancel) { importReport = nil }
            } message: {
                Text(importReport?.summary ?? "")
            }
        }
    }
}
