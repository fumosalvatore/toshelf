import SwiftUI

/// Riga di un risultato. Tutta la riga è un pulsante: un tocco aggiunge il
/// libro alla libreria. Con VoiceOver è un solo elemento, che legge titolo,
/// autori e pagine insieme e si attiva con un doppio tocco.
struct BookRow: View {
    let book: Book
    let isSaved: Bool
    let onAdd: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onAdd) {
            // Con le dimensioni di testo per l'accessibilità non c'è spazio in
            // orizzontale: copertina, testo e stato vanno uno sotto l'altro.
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))

            layout {
                BookCover(url: book.coverURL)
                BookInfo(book: book)
                    .frame(maxWidth: .infinity, alignment: .leading)
                status
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(book.accessibilityDescription)
        .accessibilityValue(isSaved ? "Nella libreria" : "")
        .accessibilityHint(isSaved ? "" : "Aggiunge il libro alla libreria")
        .accessibilityAddTraits(.isButton)
    }

    /// Stato del libro. Non si basa solo sul colore: cambia anche il simbolo
    /// (più / spunta) e, con testo grande, compare la scritta.
    @ViewBuilder
    private var status: some View {
        let label = Label(
            isSaved ? "Nella libreria" : "Aggiungi",
            systemImage: isSaved ? "checkmark.circle.fill" : "plus.circle"
        )
        .font(dynamicTypeSize.isAccessibilitySize ? .body.weight(.semibold) : .title2)
        .foregroundStyle(.tint)

        if dynamicTypeSize.isAccessibilitySize {
            label.labelStyle(.titleAndIcon)
        } else {
            label.labelStyle(.iconOnly)
        }
    }
}

/// Titolo, autori, pagine e ISBN. Usa solo stili di testo dinamici, così
/// segue la dimensione scelta in Impostazioni.
struct BookInfo: View {
    let book: Book
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(book.title)
                .font(.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            if let authors = book.authorsText {
                Text(authors)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            let details = [book.pagesText, book.isbn.map { "ISBN \($0)" }].compactMap { $0 }
            if !details.isEmpty {
                Text(details.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Copertina decorativa: VoiceOver la salta, perché titolo e autori sono già
/// nell'etichetta della riga.
struct BookCover: View {
    let url: URL?

    /// Cresce con la dimensione del testo, ma con un limite.
    @ScaledMetric(relativeTo: .body) private var scaledWidth: CGFloat = 50
    @Environment(\.colorSchemeContrast) private var contrast

    private var width: CGFloat { min(scaledWidth, 110) }

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                ZStack {
                    Rectangle().fill(.quaternary)
                    Image(systemName: "book.closed")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: width, height: width * 1.5)
        .clipShape(.rect(cornerRadius: 6))
        .overlay {
            // Con "Aumenta contrasto" il bordo diventa netto.
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(
                    contrast == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(.quaternary),
                    lineWidth: contrast == .increased ? 1.5 : 0.5
                )
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    List {
        BookRow(book: Book.samples[0], isSaved: false) {}
        BookRow(book: Book.samples[1], isSaved: true) {}
        BookRow(book: Book.samples[2], isSaved: false) {}
    }
    .listStyle(.plain)
}

#Preview("Testo molto grande") {
    List {
        BookRow(book: Book.samples[0], isSaved: false) {}
        BookRow(book: Book.samples[1], isSaved: true) {}
    }
    .listStyle(.plain)
    .environment(\.dynamicTypeSize, .accessibility3)
}
