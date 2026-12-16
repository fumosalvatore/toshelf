import SwiftData
import SwiftUI

struct AddBookView: View {
    let shelf: Shelf

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var savedBooks: [SavedBook]
    @State private var searchText = ""
    @State private var search: SearchState = .idle

    /// Le situazioni in cui può trovarsi la ricerca su Apple Books.
    enum SearchState {
        case idle                // non sta cercando
        case loading             // aspetta la risposta di Apple
        case results([Book])     // risposta arrivata
        case failed              // qualcosa è andato storto
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Con meno di due lettere non si cerca: si mostra un invito a cercare.
    private var isSearching: Bool { trimmedSearch.count >= 2 }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Add to \(shelf.name)")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Search Apple Books")
                )
                .autocorrectionDisabled()
                .task(id: trimmedSearch) { await runSearch() }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .appFont(.headline)
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !isSearching {
            ContentUnavailableView(
                "Search Apple Books",
                systemImage: "magnifyingglass",
                description: Text("Type a title or an author.")
            )
        } else {
            switch search {
            case .idle, .loading:
                ProgressView("Searching Apple Books…")
                    .appFont(.body)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .results(let books) where books.isEmpty:
                ContentUnavailableView.search(text: trimmedSearch)
            case .results(let books):
                resultsList(books, header: books.count == 1 ? "1 book" : "\(books.count) books")
            case .failed:
                ContentUnavailableView(
                    "Search Unavailable",
                    systemImage: "wifi.exclamationmark",
                    description: Text("Check your connection, then try again.")
                )
            }
        }
    }

    private func resultsList(_ books: [Book], header: String) -> some View {
        let savedByKey = Dictionary(
            savedBooks.map { ($0.libraryKey, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        return List {
            Section {
                ForEach(books) { book in
                    BookRow(book: book, isSaved: savedByKey[book.libraryKey] != nil) {
                        add(book, existing: savedByKey[book.libraryKey])
                    }
                }
            } header: {
                Text(header)
                    .appFont(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .listStyle(.plain)
    }

    /// Aspetta che l'utente smetta di scrivere, poi cerca su Apple Books e
    /// dice a VoiceOver come è andata. Se il testo cambia nel frattempo,
    /// `.task(id:)` annulla questa ricerca e ne avvia una nuova.
    private func runSearch() async {
        guard isSearching else {
            search = .idle
            return
        }
        search = .loading
        do {
            try await Task.sleep(for: .milliseconds(500))
        } catch {
            return // il testo è cambiato: ci pensa la ricerca nuova
        }
        do {
            let books = try await AppleBooksService.search(text: trimmedSearch)
            search = .results(books)
            Announcer.announce(books.isEmpty
                               ? "No books found"
                               : (books.count == 1 ? "1 book found" : "\(books.count) books found"))
        } catch {
            // Annullata perché l'utente ha scritto ancora: nessun errore da mostrare.
            guard !Task.isCancelled else { return }
            search = .failed
            Announcer.announce("Search unavailable. Check your connection, then try again.")
        }
    }

    private func add(_ book: Book, existing: SavedBook?) {
        if let existing {
            Haptics.warning()
            let place = existing.shelf.map { "on the \($0.name) shelf" } ?? "in the library"
            Announcer.announce("\(book.title) is already \(place)", priority: .high)
            return
        }
        let saved = SavedBook(book: book)
        modelContext.insert(saved)
        saved.shelf = shelf
        modelContext.persist()
        Haptics.success()
        Announcer.announce("\(book.title) added to \(shelf.name)", priority: .high)
        saveCover(of: saved)
    }

    /// Scarica la copertina una volta sola e la salva con il libro: così lo
    /// scaffale (e il widget) la mostrano anche offline.
    private func saveCover(of saved: SavedBook) {
        guard saved.coverData == nil, let url = saved.coverURL else { return }
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  !saved.isDeleted else { return }
            saved.coverData = data
            modelContext.persist()
        }
    }
}

#Preview("Catalog") {
    let container = PreviewData.container
    let shelf = try! container.mainContext.fetch(FetchDescriptor<Shelf>()).first!
    return AddBookView(shelf: shelf)
        .modelContainer(container)
}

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
                BookCover(imageName: book.coverImage, url: book.coverURL)
                BookInfo(book: book)
                    .frame(maxWidth: .infinity, alignment: .leading)
                status
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(book.accessibilityDescription)
        .accessibilityValue(isSaved ? "In library" : "")
        .accessibilityHint(isSaved ? "" : "Adds the book to the library")
        .accessibilityAddTraits(.isButton)
    }

    /// Stato del libro. Non si basa solo sul colore: cambia anche il simbolo
    /// (più / spunta) e, con testo grande, compare la scritta.
    @ViewBuilder
    private var status: some View {
        let label = Label(
            isSaved ? "In library" : "Add",
            systemImage: isSaved ? "checkmark.circle.fill" : "plus.circle"
        )
        .appFont(dynamicTypeSize.isAccessibilitySize ? .body : .title2, weight: dynamicTypeSize.isAccessibilitySize ? .semibold : nil)
        .foregroundStyle(.tint)

        if dynamicTypeSize.isAccessibilitySize {
            label.labelStyle(.titleAndIcon)
        } else {
            label.labelStyle(.iconOnly)
        }
    }
}

/// Titolo, autori e pagine. Usa solo stili di testo dinamici, così
/// segue la dimensione scelta in Impostazioni.
struct BookInfo: View {
    let book: Book
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(book.title)
                .appFont(.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            if let authors = book.authorsText {
                Text(authors)
                    .appFont(.subheadline)
                    .foregroundStyle(.secondary)
            }
            let details = [book.pagesText].compactMap { $0 }
            if !details.isEmpty {
                Text(details.joined(separator: " · "))
                    .appFont(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Copertina decorativa: VoiceOver la salta, perché titolo e autori sono già
/// nell'etichetta della riga.
struct BookCover: View {
    let imageName: String?
    /// Copertina online (libri trovati su Apple Books).
    var url: URL? = nil

    /// Cresce con la dimensione del testo, ma con un limite.
    @ScaledMetric(relativeTo: .body) private var scaledWidth: CGFloat = 50
    @Environment(\.colorSchemeContrast) private var contrast

    private var width: CGFloat { min(scaledWidth, 110) }

    var body: some View {
        CoverImage(name: imageName, url: url) {
            ZStack {
                Rectangle().fill(.quaternary)
                Image(systemName: "book.closed")
                    .foregroundStyle(.secondary)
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

#Preview("Rows") {
    List {
        BookRow(book: PreviewData.books[0], isSaved: false) {}
        BookRow(book: PreviewData.books[1], isSaved: true) {}
        BookRow(book: PreviewData.books[2], isSaved: false) {}
    }
    .listStyle(.plain)
}

#Preview("Very large text") {
    List {
        BookRow(book: PreviewData.books[0], isSaved: false) {}
        BookRow(book: PreviewData.books[1], isSaved: true) {}
    }
    .listStyle(.plain)
    .environment(\.dynamicTypeSize, .accessibility3)
}
