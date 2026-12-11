import Foundation

/// Qualsiasi fonte capace di cercare libri.
///
/// Grazie a questo protocollo la schermata di ricerca non dipende direttamente
/// da Google Books, e nelle anteprime si può usare un servizio finto
/// (`PreviewBookService`) che funziona senza rete.
nonisolated protocol BookSearchService: Sendable {
    func search(_ query: String, scope: SearchScope) async throws -> [Book]
}

nonisolated enum BookSearchError: Error, Sendable {
    /// Il server ha risposto con un codice HTTP inatteso.
    case badStatus(Int)
    /// Troppe richieste: la quota dell'API è finita (HTTP 429).
    case rateLimited
}

nonisolated enum HTTP {
    /// Esegue una GET e controlla il codice di stato.
    static func get(_ url: URL, session: URLSession = .shared, headers: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { return data }
        switch http.statusCode {
        case 200..<300: return data
        case 429: throw BookSearchError.rateLimited
        default: throw BookSearchError.badStatus(http.statusCode)
        }
    }
}

extension Error {
    /// Vero se l'errore nasce dall'annullamento della richiesta (per esempio
    /// perché l'utente ha continuato a scrivere): in quel caso non va mostrato.
    nonisolated var isCancellation: Bool {
        self is CancellationError || (self as? URLError)?.code == .cancelled
    }
}

/// Servizio finto per anteprime e prove senza rete.
nonisolated struct PreviewBookService: BookSearchService {
    var books: [Book] = Book.samples
    var failure: (any Error)? = nil

    func search(_ query: String, scope: SearchScope) async throws -> [Book] {
        try await Task.sleep(for: .milliseconds(300))
        if let failure { throw failure }
        return books
    }
}
