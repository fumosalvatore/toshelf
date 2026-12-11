import Foundation

/// Un libro trovato con la ricerca.
///
/// È il modello di dominio dell'app: il servizio di Google Books converte il
/// suo JSON in `Book`, così il resto dell'app non dipende dal formato dell'API.
///
/// Solo `title` è obbligatorio. Gli altri campi restano `nil` quando mancano:
/// è l'interfaccia a decidere come mostrarli (o ometterli), così VoiceOver non
/// legge mai valori finti come "0 pagine".
nonisolated struct Book: Identifiable, Hashable, Codable, Sendable {
    /// ID del volume su Google Books.
    let id: String
    let title: String
    let authors: [String]
    let isbn13: String?
    let isbn10: String?
    let pageCount: Int?
    let coverURL: URL?

    init(
        id: String,
        title: String,
        authors: [String] = [],
        isbn13: String? = nil,
        isbn10: String? = nil,
        pageCount: Int? = nil,
        coverURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.authors = authors
        self.isbn13 = isbn13
        self.isbn10 = isbn10
        self.pageCount = pageCount
        self.coverURL = coverURL
    }

    /// Chiave usata per evitare doppioni nella libreria: Google può avere più
    /// volumi (con ID diversi) per la stessa edizione, ma l'ISBN è lo stesso.
    var libraryKey: String { isbn13 ?? isbn10 ?? id }

    /// ISBN da mostrare: preferisce quello a 13 cifre.
    var isbn: String? { isbn13 ?? isbn10 }

    /// Autori come lista naturale nella lingua del dispositivo: "Rossi e Bianchi".
    var authorsText: String? {
        authors.isEmpty ? nil : authors.formatted(.list(type: .and))
    }

    /// "1 pagina" / "320 pagine"; `nil` se il dato manca.
    var pagesText: String? {
        guard let pageCount, pageCount > 0 else { return nil }
        return pageCount == 1 ? "1 pagina" : "\(pageCount) pagine"
    }

    /// Etichetta unica per VoiceOver, con le sole parti disponibili:
    /// "Il nome della rosa, di Umberto Eco, 503 pagine".
    var accessibilityDescription: String {
        [title, authorsText.map { "di \($0)" }, pagesText]
            .compactMap { $0 }
            .joined(separator: ", ")
    }

    /// Normalizza un ISBN: toglie trattini e spazi e accetta solo 10 o 13 caratteri.
    /// Restituisce `nil` se il testo non è un ISBN.
    static func normalizedISBN(_ text: String) -> String? {
        let cleaned = text.uppercased().filter { $0.isNumber || $0 == "X" }
        let digitsOnly = text.filter { !$0.isWhitespace && $0 != "-" }
        guard cleaned.count == digitsOnly.count else { return nil }
        switch cleaned.count {
        case 13 where cleaned.allSatisfy(\.isNumber):
            return cleaned
        case 10 where cleaned.dropLast().allSatisfy(\.isNumber):
            return cleaned
        default:
            return nil
        }
    }
}

extension Book {
    /// Libri di esempio per le anteprime di Xcode.
    nonisolated static let samples: [Book] = [
        Book(
            id: "sample-1",
            title: "Il nome della rosa",
            authors: ["Umberto Eco"],
            isbn13: "9788845278600",
            pageCount: 503
        ),
        Book(
            id: "sample-2",
            title: "Le città invisibili",
            authors: ["Italo Calvino"],
            isbn13: "9788804668237",
            pageCount: 164
        ),
        Book(
            id: "sample-3",
            title: "Good Omens",
            authors: ["Terry Pratchett", "Neil Gaiman"]
        ),
    ]
}
