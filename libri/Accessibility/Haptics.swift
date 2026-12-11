import UIKit

/// Feedback aptico chiamato direttamente nel punto in cui succede l'azione
/// (il tocco su "aggiungi", l'eliminazione), invece di dipendere da
/// un valore che cambia nella view: così parte sempre, e subito.
///
/// Nota: il simulatore non vibra mai. Il feedback si sente solo su un iPhone
/// vero, con "Feedback aptico di sistema" attivo in Impostazioni → Suoni e feedback aptico.
enum Haptics {
    /// Libro aggiunto alla libreria.
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Libro già presente: l'azione non ha effetto.
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// Tocco su una copertina: un colpetto leggero mentre si apre la scheda.
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// Libro rimosso dalla libreria.
    static func impact() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
