import Foundation
import SwiftData

/// Un libro salvato nella libreria (persistito con SwiftData).
///
/// È separato da `Book`: il catalogo resta una lista fissa nel codice, mentre
/// qui finiscono solo i libri che l'utente mette sugli scaffali.
@Model
final class SavedBook {
    /// Stessa chiave di `Book.libraryKey`: impedisce di salvare due volte lo stesso libro.
    @Attribute(.unique) var libraryKey: String
    var sourceID: String
    var title: String
    var authors: [String]
    var isbn13: String?
    var isbn10: String?
    var pageCount: Int?
    /// Nome dell'immagine della copertina in Assets.xcassets.
    var coverImage: String?
    var dateAdded: Date
    /// Lo scaffale su cui sta il libro.
    var shelf: Shelf?

    init(book: Book, dateAdded: Date = .now) {
        self.libraryKey = book.libraryKey
        self.sourceID = book.id
        self.title = book.title
        self.authors = book.authors
        self.isbn13 = book.isbn13
        self.isbn10 = book.isbn10
        self.pageCount = book.pageCount
        self.coverImage = book.coverImage
        self.dateAdded = dateAdded
    }

    /// Torna al modello di dominio, per riusare le stesse view e le stesse etichette.
    var book: Book {
        Book(
            id: sourceID,
            title: title,
            authors: authors,
            isbn13: isbn13,
            isbn10: isbn10,
            pageCount: pageCount,
            coverImage: coverImage
        )
    }
}
