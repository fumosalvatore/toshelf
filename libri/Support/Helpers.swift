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
        case normal
        case high}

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

enum Haptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// Tocco su una copertina: un colpetto leggero mentre si apre la scheda.
    static func tap() {
        // Un menu può chiedere il colpetto due volte mentre si apre: ne basta uno.
        let now = Date.now
        guard now.timeIntervalSince(lastTap) > 0.2 else { return }
        lastTap = now
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @MainActor private static var lastTap = Date.distantPast

    /// Libro rimosso dalla libreria.
    static func impact() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}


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

/// Transizione "zoom" (iOS 18+): la copertina sullo scaffale si allarga fino
/// a diventare la scheda del libro, e alla chiusura torna al suo posto.
/// Sulle versioni precedenti la scheda si apre con l'animazione standard.
/// Con "Riduci movimento" il sistema usa da solo una dissolvenza.
extension View {
    /// Segna la vista da cui parte (e a cui torna) lo zoom.
    @ViewBuilder
    func zoomSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }

    /// Da mettere sulla schermata che si apre con lo zoom.
    @ViewBuilder
    func zoomTransition(sourceID: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }
}

struct CoverImage<Placeholder: View>: View {
    let name: String?
    var contentMode: ContentMode = .fill
    var data: Data? = nil
    var url: URL? = nil
    @ViewBuilder let placeholder: () -> Placeholder
    
    var body: some View {
        if let data, let image = UIImage(data: data) {
            // 1. Copertina già scaricata e salvata
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else if let name, let image = UIImage(named: name) {
            // 2. Immagine negli asset
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else if let url {
            // 3. Copertina online: mentre arriva si vede il segnaposto
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                } else {
                    placeholder()
                }
            }
        } else {
            placeholder()
        }
    }
}
