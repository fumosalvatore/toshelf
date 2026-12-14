import SwiftUI
import UIKit

// Piccoli aiuti usati in tutta l'app: annunci VoiceOver, feedback aptico,
// Liquid Glass e copertine dagli asset.

/// Fa leggere un messaggio a VoiceOver senza spostare il focus.
///
/// Serve per i cambiamenti che l'utente non vede con il dito sullo schermo:
/// "12 risultati", "Libro aggiunto alla libreria", "Ricerca non riuscita".
/// Se VoiceOver è spento la chiamata non fa nulla.
enum Announcer {
    enum Priority {
        /// Si mette in coda e non interrompe ciò che VoiceOver sta leggendo
        /// (per esempio i caratteri appena digitati).
        case normal
        /// Interrompe la lettura in corso: per conferme ed errori.
        case high
    }

    static func announce(_ message: String, priority: Priority = .normal) {
        var text = AttributedString(message)
        text.accessibilitySpeechAnnouncementPriority = switch priority {
        case .normal: .default
        case .high: .high
        }
        AccessibilityNotification.Announcement(text).post()
    }
}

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

/// Liquid Glass con ripiego per iOS 17–25.
///
/// Da iOS 26 i controlli usano il vetro di sistema, che rispetta da solo
/// "Riduci trasparenza" e "Aumenta contrasto" diventando più opaco. Sulle
/// versioni precedenti si usano gli stili `bordered` e un fondo pieno.
extension View {
    /// Pulsante di vetro. `prominent` lo riempie con il colore di tinta.
    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else if prominent {
            buttonStyle(.borderedProminent)
        } else {
            buttonStyle(.bordered)
        }
    }

    /// Vetro dietro una vista, con la forma indicata. `tint` colora il vetro;
    /// `fallback` è il fondo pieno usato prima di iOS 26.
    @ViewBuilder
    func glassBackground(
        in shape: some Shape,
        tint: Color? = nil,
        interactive: Bool = false,
        fallback: Color
    ) -> some View {
        if #available(iOS 26, *) {
            glassEffect(Glass.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            background(fallback, in: shape)
        }
    }
}

/// La copertina presa da Assets.xcassets. Se il nome manca o l'immagine non
/// è negli asset, mostra `placeholder`.
struct CoverImage<Placeholder: View>: View {
    let name: String?
    var contentMode: ContentMode = .fill
    @ViewBuilder let placeholder: () -> Placeholder

    var body: some View {
        if let name, let image = UIImage(named: name) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            placeholder()
        }
    }
}
