import SwiftData
import SwiftUI

@main
struct LibriApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Shelf.self, SavedBook.self])
    }
}
