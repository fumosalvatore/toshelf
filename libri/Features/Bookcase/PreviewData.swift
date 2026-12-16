import SwiftData

/// Database in memoria con scaffali e libri di esempio, per le anteprime.
enum PreviewData {
    /// Libri finti, usati solo nelle anteprime di Xcode.
    static let books: [Book] = [
        Book(id: "preview-1", title: "Il nome della rosa", authors: ["Umberto Eco"],
             isbn13: "9788845278600", pageCount: 503),
        Book(id: "preview-2", title: "Le città invisibili", authors: ["Italo Calvino"],
             isbn13: "9788804668237", pageCount: 164),
        Book(id: "preview-3", title: "Good Omens", authors: ["Terry Pratchett", "Neil Gaiman"]),
    ]

    static var container: ModelContainer {
        let container = try! ModelContainer(
            for: Shelf.self, SavedBook.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let toRead = Shelf(name: "To Read", order: 0)
        let read = Shelf(name: "Read", order: 1)
        context.insert(toRead)
        context.insert(read)
        for (index, book) in books.enumerated() {
            let saved = SavedBook(book: book)
            context.insert(saved)
            saved.shelf = index == 0 ? read : toRead
        }
        return container
    }
}
