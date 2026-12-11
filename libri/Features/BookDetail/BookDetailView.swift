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
                        Text("Chiudi")
                            .font(.title3.weight(.semibold))
                    }
                }
            }
        }
    }

    private var cover: some View {
        AsyncImage(url: book.coverURL) { phase in
            if let image = phase.image {
                image.resizable().scaledToFit()
            } else {
                ZStack {
                    Color(hex: 0xFFF8E7)
                    Image(systemName: "book.closed")
                        .font(.system(size: 80))
                        .foregroundStyle(Color(hex: 0x1A1A1A))
                }
                .aspectRatio(2 / 3, contentMode: .fit)
            }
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
                .font(.system(size: titleSize, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            if let authors = book.book.authorsText {
                Text(authors)
                    .font(.system(size: authorSize, weight: .medium))
            }
            if let pages = book.book.pagesText {
                Text(pages)
                    .font(.system(size: detailSize))
            }
            if let isbn = book.book.isbn {
                Text("ISBN \(isbn)")
                    .font(.system(size: detailSize))
                    // VoiceOver legge l'ISBN cifra per cifra, non come un numero enorme.
                    .accessibilityLabel("ISBN \(isbn.map(String.init).joined(separator: " "))")
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.primary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var shelfPicker: some View {
        Menu {
            Picker("Scaffale", selection: $book.shelf) {
                ForEach(shelves) { shelf in
                    Text(shelf.name).tag(Optional(shelf))
                }
            }
        } label: {
            Label("Scaffale: \(book.shelf?.name ?? "nessuno")", systemImage: "books.vertical")
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.bordered)
        .accessibilityHint("Sposta il libro su un altro scaffale")
        .onChange(of: book.shelf) { _, newShelf in
            guard let newShelf else { return }
            modelContext.persist()
            Haptics.success()
            Announcer.announce("Spostato in \(newShelf.name)", priority: .high)
        }
    }

    private var removeButton: some View {
        Button(role: .destructive) {
            isConfirmingRemoval = true
        } label: {
            Label("Rimuovi dalla libreria", systemImage: "trash")
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.borderedProminent)
        // Rosso scuro: il testo bianco ha contrasto 6,5:1 (il rosso di sistema
        // arriva a circa 3,5:1, troppo poco per chi vede poco).
        .tint(Color(hex: 0xB3261E))
        // Attaccata al pulsante, così la richiesta di conferma compare lì vicino.
        .confirmationDialog(
            "Rimuovere \(book.title)?",
            isPresented: $isConfirmingRemoval,
            titleVisibility: .visible
        ) {
            Button("Rimuovi dalla libreria", role: .destructive, action: onRemove)
        }
    }
}

#Preview {
    let container = PreviewData.container
    let book = try! container.mainContext.fetch(FetchDescriptor<SavedBook>()).first!
    return BookDetailView(book: book) {}
        .modelContainer(container)
}
