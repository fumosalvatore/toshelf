import SwiftUI
import UIKit

/// La copertina presa da Assets.xcassets. Se il nome manca o l'immagine non
/// è negli asset, mostra `placeholder`.
struct CoverImage<Placeholder: View>: View {
    let name: String?
    var contentMode: ContentMode = .fill
    @ViewBuilder let placeholder: () -> Placeholder

    var body: some View {
        if let name, let image = UIImage(named: name) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            placeholder()
        }
    }
}
