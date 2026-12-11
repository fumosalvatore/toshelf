import Foundation
import Observation

/// Perché la ricerca non è riuscita: ogni caso ha un messaggio diverso, così
/// l'utente (e VoiceOver) sa cosa fare.
enum SearchFailure: Equatable {
    case offline
    case rateLimited
    case server

    init(_ error: any Error) {
        switch error {
        case BookSearchError.rateLimited:
            self = .rateLimited
        case let urlError as URLError where [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost].contains(urlError.code):
            self = .offline
        default:
            self = .server
        }
    }

    var title: String {
        switch self {
        case .offline: "Sei offline"
        case .rateLimited: "Troppe ricerche"
        case .server: "Ricerca non riuscita"
        }
    }

    var message: String {
        switch self {
        case .offline: "Controlla la connessione e riprova."
        case .rateLimited: "Google Books ha raggiunto il limite di ricerche. Riprova tra qualche minuto."
        case .server: "Google Books non risponde correttamente. Riprova tra poco."
        }
    }

    var systemImage: String {
        switch self {
        case .offline: "wifi.exclamationmark"
        case .rateLimited: "hourglass"
        case .server: "exclamationmark.triangle"
        }
    }
}

/// Stato della schermata di ricerca.
@Observable
final class SearchViewModel {
    enum State: Equatable {
        /// Nessuna ricerca: si mostrano le istruzioni.
        case idle
        case loading
        case results([Book])
        case noResults
        case failed(SearchFailure)
    }

    /// Ciò che identifica una ricerca: se cambia, la view rilancia `search()`.
    struct Request: Hashable {
        var query: String
        var scope: SearchScope
        var attempt: Int
    }

    var query = ""
    var scope: SearchScope = .all
    private(set) var state: State = .idle
    private var attempt = 0

    private let service: any BookSearchService

    init(service: any BookSearchService) {
        self.service = service
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var request: Request {
        Request(query: trimmedQuery, scope: scope, attempt: attempt)
    }

    /// Rilancia l'ultima ricerca (pulsante "Riprova").
    func retry() {
        attempt += 1
    }

    /// Esegue la ricerca. La view la chiama da `.task(id: request)`: se l'utente
    /// scrive ancora, il task viene annullato e la ricerca riparte.
    func search() async {
        let text = trimmedQuery
        guard text.count >= 2 else {
            state = .idle
            return
        }

        // Attesa breve (debounce): niente richiesta a ogni lettera digitata.
        do {
            try await Task.sleep(for: .milliseconds(450))
        } catch {
            return
        }

        state = .loading
        do {
            let books = try await service.search(text, scope: scope)
            guard !Task.isCancelled else { return }
            if books.isEmpty {
                state = .noResults
                Announcer.announce("Nessun risultato per \(text)")
            } else {
                state = .results(books)
                Announcer.announce(books.count == 1 ? "1 risultato" : "\(books.count) risultati")
            }
        } catch {
            guard !error.isCancellation, !Task.isCancelled else { return }
            let failure = SearchFailure(error)
            state = .failed(failure)
            Haptics.error()
            Announcer.announce("\(failure.title). \(failure.message)", priority: .high)
        }
    }
}
