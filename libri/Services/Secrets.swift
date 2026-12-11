import Foundation

/// Legge i segreti da `Config/Secrets.plist`, che è escluso da git.
///
/// Se il file manca (per esempio dopo un clone) l'app compila lo stesso e
/// chiama Google Books senza chiave, ma con una quota molto bassa.
nonisolated enum Secrets {
    static let googleBooksAPIKey: String? = {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let key = plist["GoogleBooksAPIKey"] as? String,
              !key.isEmpty else { return nil }
        return key
    }()
}
