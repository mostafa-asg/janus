import SwiftUI

/// One review session: guess from the front, tap to flip, grade honestly.
/// The queue is a snapshot taken when the session starts.
struct GameView: View {
    @EnvironmentObject private var store: CardStore
    @Environment(\.dismiss) private var dismiss

    let queue: [Card]
    @State private var index = 0
    @State private var flipped = false
    @State private var correctCount = 0

    private var current: Card? {
        queue.indices.contains(index) ? queue[index] : nil
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let card = current {
                    ProgressView(value: Double(index), total: Double(queue.count))
                    Text("Card \(index + 1) of \(queue.count)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    flipCard(card)
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.45)) { flipped.toggle() }
                        }

                    if flipped {
                        HStack(spacing: 16) {
                            gradeButton(title: "Not yet", systemImage: "xmark",
                                        tint: .red) { grade(card, correct: false) }
                            gradeButton(title: "Got it", systemImage: "checkmark",
                                        tint: .green) { grade(card, correct: true) }
                        }
                    } else {
                        Text("Say the answer out loud, then tap to flip.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    summary
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Guess!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    /// Front and back stacked, rotated around the vertical axis.
    /// The back is pre-rotated 180° so it isn't mirrored when shown.
    @ViewBuilder
    private func flipCard(_ card: Card) -> some View {
        ZStack {
            CardImageView(filename: card.frontImageFile)
                .opacity(flipped ? 0 : 1)
            CardImageView(filename: card.backImageFile)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(flipped ? 1 : 0)
        }
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0),
                          perspective: 0.4)
        .shadow(radius: 8, y: 4)
    }

    private func gradeButton(title: String, systemImage: String,
                             tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
    }

    private func grade(_ card: Card, correct: Bool) {
        store.grade(cardID: card.id, correct: correct)
        if correct { correctCount += 1 }
        flipped = false
        index += 1
    }

    private var summary: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("🎉").font(.system(size: 56))
            Text("\(correctCount) of \(queue.count) today")
                .font(.title2.bold())
            Text(correctCount == queue.count
                 ? "Perfect round. See you tomorrow!"
                 : "The missed ones will be back soon — that's how they stick.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }
}
