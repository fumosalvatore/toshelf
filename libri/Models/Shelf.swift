import Foundation
import SwiftData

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

    /// "1 libro" / "4 libri".
    static func countText(_ count: Int) -> String {
        count == 1 ? "1 libro" : "\(count) libri"
    }
}
