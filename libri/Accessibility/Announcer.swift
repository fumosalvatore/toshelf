import SwiftUI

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
