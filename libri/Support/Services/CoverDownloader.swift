import Foundation
import SwiftData
import UIKit

/// Scarica le copertine e le salva con i libri: così lo scaffale (e il
/// widget) le mostrano anche offline.
@MainActor
enum CoverDownloader {
    /// Scarica la copertina di un libro, se ha un indirizzo e manca ancora.
    static func download(for book: SavedBook, in context: ModelContext) async {
        guard book.coverData == nil, let url = book.coverURL,
              let (data, _) = try? await URLSession.shared.data(from: url),
              // Una pagina d'errore non è un'immagine: non va salvata.
              UIImage(data: data) != nil,
              !book.isDeleted else { return }
        book.coverData = data
        context.persist()
    }

    /// Recupera le copertine mancanti. I libri aggiunti con le prime versioni
    /// dell'app non hanno nemmeno l'indirizzo: lo si chiede ad Apple con
    /// l'identificativo del libro. Senza rete non fa nulla e riprova al
    /// prossimo avvio.
    static func recoverMissing(in context: ModelContext) async {
        guard let books = try? context.fetch(FetchDescriptor<SavedBook>()) else { return }
        let missing = books.filter { $0.coverData == nil }

        let withoutURL = missing.filter { $0.coverURL == nil && $0.sourceID.hasPrefix("apple-") }
        if !withoutURL.isEmpty,
           let found = try? await AppleBooksService.lookup(ids: withoutURL.map(\.sourceID)) {
            let byID = Dictionary(found.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            for book in withoutURL where !book.isDeleted {
                guard let match = byID[book.sourceID] else { continue }
                book.coverURL = match.coverURL
                book.storeURL = book.storeURL ?? match.storeURL
            }
            context.persist()
        }

        for book in missing where !book.isDeleted {
            await download(for: book, in: context)
        }
    }
}
