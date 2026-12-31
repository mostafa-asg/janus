import SwiftUI

/// Janus — a flashcard game from front/back image pairs.
/// See README.md and docs/card-format.md for the card format.
@main
struct JanusApp: App {
    @StateObject private var store = CardStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
