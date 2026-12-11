import Foundation

/// Ricerca su Google Books.
///
/// La chiave API (in `Config/Secrets.plist`) è facoltativa solo in teoria:
/// senza chiave Google usa una quota condivisa che finisce quasi subito e
/// risponde con HTTP 429 (`BookSearchError.rateLimited`).
nonisolated struct GoogleBooksService: BookSearchService {
    var apiKey: String?
    var session: URLSession = .shared

    /// Servizio usato dall'app, con la chiave letta da `Secrets.plist`.
    ///
    /// Solo nelle build di debug: avviando l'app con l'argomento
    /// `-SampleBooks` si usano i libri di esempio, senza rete né chiave
    /// (utile per provare l'interfaccia o per una demo offline).
    static var live: any BookSearchService {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SampleBooks") {
            return PreviewBookService()
        }
        #endif
        return GoogleBooksService(apiKey: Secrets.googleBooksAPIKey)
    }

    func search(_ query: String, scope: SearchScope) async throws -> [Book] {
        var components = URLComponents(string: "https://www.googleapis.com/books/v1/volumes")!
        var items = [
            URLQueryItem(name: "q", value: Self.query(for: query, scope: scope)),
            URLQueryItem(name: "maxResults", value: "20"),
            URLQueryItem(name: "printType", value: "books"),
        ]
        if let apiKey, !apiKey.isEmpty {
            items.append(URLQueryItem(name: "key", value: apiKey))
        }
        components.queryItems = items

        let data = try await HTTP.get(components.url!, session: session)
        let response = try JSONDecoder().decode(GoogleBooksResponse.self, from: data)

        // Google a volte ripete lo stesso volume; `List` richiede ID unici.
        var seen = Set<String>()
        return (response.items ?? [])
            .compactMap(\.book)
            .filter { seen.insert($0.id).inserted }
    }

    /// Costruisce il parametro `q` con gli operatori di Google:
    /// `intitle:` e `inauthor:` su ogni parola, `isbn:` se il testo è un ISBN.
    static func query(for text: String, scope: SearchScope) -> String {
        let words = text.split(whereSeparator: \.isWhitespace)
        switch scope {
        case .all:
            if let isbn = Book.normalizedISBN(text) { return "isbn:\(isbn)" }
            return words.joined(separator: " ")
        case .title:
            return words.map { "intitle:\($0)" }.joined(separator: " ")
        case .author:
            return words.map { "inauthor:\($0)" }.joined(separator: " ")
        }
    }
}
