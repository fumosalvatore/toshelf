import Foundation

/// Dove cercare: in tutti i campi, solo nel titolo o solo negli autori.
nonisolated enum SearchScope: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case title
    case author

    var id: Self { self }

    /// Nome mostrato nei filtri di ricerca (e letto da VoiceOver).
    var title: String {
        switch self {
        case .all: "Tutti"
        case .title: "Titolo"
        case .author: "Autore"
        }
    }
}
