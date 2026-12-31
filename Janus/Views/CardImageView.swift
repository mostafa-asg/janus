import SwiftUI

/// Shows a card image stored in the app container, with a placeholder
/// if the file is missing (shouldn't happen, but never crash the game).
struct CardImageView: View {
    @EnvironmentObject private var store: CardStore
    let filename: String

    var body: some View {
        if let image = UIImage(contentsOfFile: store.imageURL(for: filename).path) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.secondary.opacity(0.15))
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
            .aspectRatio(1, contentMode: .fit)
        }
    }
}
