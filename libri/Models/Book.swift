import Foundation

/// Un libro del catalogo.
///
/// Solo `title` è obbligatorio. Gli altri campi restano `nil` quando mancano:
/// è l'interfaccia a decidere come mostrarli (o ometterli), così VoiceOver non
/// legge mai valori finti come "0 pagine".
nonisolated struct Book: Identifiable, Hashable, Sendable {
    /// Identificativo unico nel catalogo, per esempio "nome-della-rosa".
    let id: String
    let title: String
    let authors: [String]
    let isbn13: String?
    let isbn10: String?
    let pageCount: Int?
    /// Nome dell'immagine della copertina in Assets.xcassets.
    let coverImage: String?
    let coverURL: URL?
    let storeURL: URL?

    init(
        id: String,
        title: String,
        authors: [String] = [],
        isbn13: String? = nil,
        isbn10: String? = nil,
        pageCount: Int? = nil,
        coverImage: String? = nil,
        coverURL: URL? = nil,
        storeURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.authors = authors
        self.isbn13 = isbn13
        self.isbn10 = isbn10
        self.pageCount = pageCount
        self.coverImage = coverImage
        self.coverURL = coverURL
        self.storeURL = storeURL
    }

    /// Chiave usata per evitare doppioni nella libreria.
    var libraryKey: String { isbn13 ?? isbn10 ?? id }

    /// ISBN da mostrare: preferisce quello a 13 cifre.
    var isbn: String? { isbn13 ?? isbn10 }

    /// Autori come lista naturale nella lingua del dispositivo: "Rossi and Bianchi".
    var authorsText: String? {
        authors.isEmpty ? nil : authors.formatted(.list(type: .and))
    }

    /// "1 page" / "320 pages"; `nil` se il dato manca.
    var pagesText: String? {
        guard let pageCount, pageCount > 0 else { return nil }
        return pageCount == 1 ? "1 page" : "\(pageCount) pages"
    }

    /// Etichetta unica per VoiceOver, con le sole parti disponibili:
    /// "Il nome della rosa, by Umberto Eco, 503 pages".
    var accessibilityDescription: String {
        [title, authorsText.map { "by \($0)" }, pagesText]
            .compactMap { $0 }
            .joined(separator: ", ")
    }

    /// Vero se il titolo, un autore o l'ISBN contengono il testo cercato.
    func matches(_ text: String) -> Bool {
        title.localizedStandardContains(text)
            || authors.contains { $0.localizedStandardContains(text) }
            || (isbn ?? "").contains(text)
    }
}
