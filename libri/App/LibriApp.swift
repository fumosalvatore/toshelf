import SwiftData
import SwiftUI

@main
struct LibriApp: App {
    init() {
        AppFont.registerFonts()
        AppFont.applyToNavigationBars(UserDefaults.standard.bool(forKey: AppFont.storageKey))
    }

    var body: some Scene {
        WindowGroup {
            BookcaseView()
                // Font predefinito per i testi senza uno stile proprio.
                .appFont(.body)
        }
        .modelContainer(for: [Shelf.self, SavedBook.self])
    }
}
