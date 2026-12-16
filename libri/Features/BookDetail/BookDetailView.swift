import SwiftData
import SwiftUI

/// La "lente" sul libro: si apre toccando una copertina e mostra tutto in
/// grande, a schermo intero. Pensata per chi vede poco:
/// - copertina larga quasi quanto lo schermo;
/// - titolo più grande del titolo di sistema, che cresce ancora con Dynamic Type;
/// - pulsanti grandi, con testo e non solo icone.
struct BookDetailView: View {
    @Bindable var book: SavedBook
    /// Chiamata quando l'utente conferma la rimozione: l'eliminazione vera la
    /// fa la libreria, dopo che questa schermata si è chiusa.
    let onRemove: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorSchemeContrast) private var contrast
    @Query(sort: \Shelf.order) private var shelves: [Shelf]
    @State private var isConfirmingRemoval = false

    /// Partono da dimensioni già grandi e crescono con il testo di sistema.
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 40
    @ScaledMetric(relativeTo: .title) private var authorSize: CGFloat = 28
    @ScaledMetric(relativeTo: .title2) private var detailSize: CGFloat = 22

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    cover
                    texts
                    shelfPicker
                    appleBooksButton
                    removeButton
                }
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // Testo e non solo una X: più facile da trovare per chi vede poco.
                    Button {
                        dismiss()
                    } label: {
                        Text("Close")
                            .appFont(.title3, weight: .semibold)
                    }
                }
            }
        }
    }

    private var cover: some View {
        CoverImage(name: book.coverImage, contentMode: .fit, data: book.coverData, url: book.coverURL) {
            // La stessa copertina disegnata dello scaffale, in grande: così
            // lo zoom passa da una all'altra senza cambiare colore.
            DrawnCover(
                title: book.title,
                authors: book.book.authorsText,
                colorIndex: nil,
                height: 340 / 0.66
            )
            .aspectRatio(0.66, contentMode: .fit)
        }
        .frame(maxWidth: 340)
        .clipShape(.rect(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(.primary, lineWidth: contrast == .increased ? 4 : 1.5)
        }
        .shadow(color: .black.opacity(0.3), radius: 10, y: 6)
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }

    private var texts: some View {
        VStack(spacing: 12) {
            Text(book.title)
                .appFont(size: titleSize, weight: .bold)
                .accessibilityAddTraits(.isHeader)
            if let authors = book.book.authorsText {
                Text(authors)
                    .appFont(size: authorSize, weight: .medium)
            }
            if let pages = book.book.pagesText {
                Text(pages)
                    .appFont(size: detailSize)
            }
            if let isbn = book.book.isbn {
                Text("ISBN \(isbn)")
                    .appFont(size: detailSize)
                    // VoiceOver legge l'ISBN cifra per cifra, non come un numero enorme.
                    .accessibilityLabel("ISBN \(isbn.map(String.init).joined(separator: " "))")
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.primary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Apre il libro nell'app Libri (Apple Books). C'è solo per i libri
    /// trovati con la ricerca, che hanno il collegamento allo store.
    @ViewBuilder
    private var appleBooksButton: some View {
        if let url = book.storeURL {
            Link(destination: url) {
                Label("Open in Apple Books", systemImage: "book")
                    .appFont(.title3, weight: .semibold)
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .glassButton(prominent: true)
            .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
            .accessibilityHint("Opens the book in the Books app")
        }
    }

    private var shelfPicker: some View {
        Menu {
            Picker("Shelf", selection: $book.shelf) {
                ForEach(shelves) { shelf in
                    Text(shelf.name).tag(Optional(shelf))
                }
            }
        } label: {
            Label("Shelf: \(book.shelf?.name ?? "none")", systemImage: "books.vertical")
                .appFont(.title3, weight: .semibold)
                .frame(maxWidth: .infinity, minHeight: 56)
        }
        .glassButton()
        .accessibilityHint("Moves the book to another shelf")
        .onChange(of: book.shelf) { _, newShelf in
            guard let newShelf else { return }
            modelContext.persist()
            Haptics.success()
            Announcer.announce("Moved to \(newShelf.name)", priority: .high)
        }
    }

    private var removeButton: some View {
        Button(role: .destructive) {
            isConfirmingRemoval = true
        } label: {
            Label("Remove from library", systemImage: "trash")
                .appFont(.title3, weight: .semibold)
                .frame(maxWidth: .infinity, minHeight: 56)
        }
        .glassButton(prominent: true)
        // Rosso scuro: il testo bianco ha contrasto 6,5:1 (il rosso di sistema
        // arriva a circa 3,5:1, troppo poco per chi vede poco).
        .tint(Color(hex: 0xB3261E))
        // Attaccata al pulsante, così la richiesta di conferma compare lì vicino.
        .confirmationDialog(
            "Remove \(book.title)?",
            isPresented: $isConfirmingRemoval,
            titleVisibility: .visible
        ) {
            Button("Remove from library", role: .destructive, action: onRemove)
        }
    }
}

#Preview {
    let container = PreviewData.container
    let book = try! container.mainContext.fetch(FetchDescriptor<SavedBook>()).first!
    return BookDetailView(book: book) {}
        .modelContainer(container)
}
