import SwiftData

extension ModelContext {
    /// Salva subito le modifiche.
    ///
    /// SwiftData salva da solo, ma solo ogni tanto: se l'app viene chiusa
    /// subito dopo un'aggiunta o una rimozione, la modifica andrebbe persa.
    func persist() {
        do {
            try save()
        } catch {
            print("Salvataggio non riuscito: \(error)")
        }
    }
}
