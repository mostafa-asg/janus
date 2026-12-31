import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max") }
            DeckView()
                .tabItem { Label("Deck", systemImage: "rectangle.stack") }
        }
    }
}
