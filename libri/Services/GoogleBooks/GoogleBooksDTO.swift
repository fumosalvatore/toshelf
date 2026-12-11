import Foundation

// Strutture che rispecchiano il JSON di
// https://www.googleapis.com/books/v1/volumes
// Tutti i campi sono opzionali: Google omette quelli che non conosce.

nonisolated struct GoogleBooksResponse: Decodable, Sendable {
    /// Assente quando non ci sono risultati.
    let items: [GoogleVolume]?
}

nonisolated struct GoogleVolume: Decodable, Sendable {
    let id: String
    let volumeInfo: GoogleVolumeInfo
}

nonisolated struct GoogleVolumeInfo: Decodable, Sendable {
    let title: String?
    let authors: [String]?
    let pageCount: Int?
    let industryIdentifiers: [GoogleIndustryIdentifier]?
    let imageLinks: GoogleImageLinks?
}

nonisolated struct GoogleIndustryIdentifier: Decodable, Sendable {
    /// "ISBN_13", "ISBN_10" oppure "OTHER".
    let type: String
    let identifier: String
}

nonisolated struct GoogleImageLinks: Decodable, Sendable {
    let smallThumbnail: String?
    let thumbnail: String?
}

extension GoogleVolume {
    /// Converte il volume in `Book`; `nil` se manca il titolo.
    nonisolated var book: Book? {
        let info = volumeInfo
        guard let title = info.title?.trimmingCharacters(in: .whitespacesAndNewlines),
              !title.isEmpty else { return nil }

        let identifiers = info.industryIdentifiers ?? []
        func isbn(_ type: String) -> String? {
            identifiers.first { $0.type == type }.flatMap { Book.normalizedISBN($0.identifier) }
        }

        return Book(
            id: id,
            title: title,
            authors: info.authors ?? [],
            isbn13: isbn("ISBN_13"),
            isbn10: isbn("ISBN_10"),
            pageCount: info.pageCount.flatMap { $0 > 0 ? $0 : nil },
            coverURL: Self.secureCoverURL(info.imageLinks?.thumbnail ?? info.imageLinks?.smallThumbnail)
        )
    }

    /// Google restituisce le copertine in `http://`, che App Transport Security
    /// blocca: le passiamo in `https://` e togliamo l'effetto "pagina arricciata".
    nonisolated static func secureCoverURL(_ string: String?) -> URL? {
        guard var string else { return nil }
        if string.hasPrefix("http://") {
            string = "https://" + string.dropFirst("http://".count)
        }
        string = string.replacingOccurrences(of: "&edge=curl", with: "")
        return URL(string: string)
    }
}
