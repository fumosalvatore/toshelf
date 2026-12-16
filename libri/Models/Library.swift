import Foundation
import SwiftData
import WidgetKit

/// Uno scaffale della libreria, con un nome scelto dall'utente
/// ("Da leggere", "Letti", "Gialli"…).
@Model
final class Shelf {
    var name: String
    /// Posizione dall'alto verso il basso.
    var order: Int
    /// Eliminando lo scaffale si eliminano anche i suoi libri (`.cascade`).
    @Relationship(deleteRule: .cascade, inverse: \SavedBook.shelf)
    var books: [SavedBook] = []

    init(name: String, order: Int) {
        self.name = name
        self.order = order
    }

    /// Libri nell'ordine in cui sono stati aggiunti: i nuovi vanno in fondo,
    /// accanto al pulsante +.
    var sortedBooks: [SavedBook] {
        books.sorted { $0.dateAdded < $1.dateAdded }
    }

    /// "1 book" / "4 books".
    static func countText(_ count: Int) -> String {
        count == 1 ? "1 book" : "\(count) books"
    }
}

/// Un libro salvato nella libreria (persistito con SwiftData).
///
/// È separato da `Book`: il catalogo resta una lista fissa nel codice, mentre
/// qui finiscono solo i libri che l'utente mette sugli scaffali.
@Model
final class SavedBook {
    /// Stessa chiave di `Book.libraryKey`: impedisce di salvare due volte lo stesso libro.
    @Attribute(.unique) var libraryKey: String
    @Attribute(.externalStorage) var coverData: Data?
    var sourceID: String
    var title: String
    var authors: [String]
    var isbn13: String?
    var isbn10: String?
    var pageCount: Int?
    /// Nome dell'immagine della copertina in Assets.xcassets.
    var coverImage: String?
    var dateAdded: Date
    var coverURL: URL?
    var storeURL: URL?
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
        self.coverURL = book.coverURL
        self.storeURL = book.storeURL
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
            coverImage: coverImage,
            coverURL: coverURL,
            storeURL: storeURL
        )
    }
}

extension ModelContext {
    /// Salva subito le modifiche.
    ///
    /// SwiftData salva da solo, ma solo ogni tanto: se l'app viene chiusa
    /// subito dopo un'aggiunta o una rimozione, la modifica andrebbe persa.
    func persist() {
        do {
            try save()
            // Il widget mostra subito lo scaffale aggiornato.
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Save failed: \(error)")
        }
    }
}
