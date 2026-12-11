import SwiftData

/// Database in memoria con scaffali e libri di esempio, per le anteprime.
enum PreviewData {
    static var container: ModelContainer {
        let container = try! ModelContainer(
            for: Shelf.self, SavedBook.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let toRead = Shelf(name: "Da leggere", order: 0)
        let read = Shelf(name: "Letti", order: 1)
        context.insert(toRead)
        context.insert(read)
        for (index, book) in Book.catalog.enumerated() {
            let saved = SavedBook(book: book)
            context.insert(saved)
            saved.shelf = index == 0 ? read : toRead
        }
        return container
    }
}
