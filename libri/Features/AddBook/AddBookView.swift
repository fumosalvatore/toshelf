import SwiftData
import SwiftUI

/// Pannello che si apre dal menu + della libreria: mostra i libri del catalogo
/// e aggiunge quello scelto allo scaffale con un tocco. Resta aperto, così si
/// possono aggiungere più libri di seguito; "Fine" lo chiude.
struct AddBookView: View {
    let shelf: Shelf

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var savedBooks: [SavedBook]
    @State private var searchText = ""

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visibleBooks: [Book] {
        trimmedSearch.isEmpty ? Book.catalog : Book.catalog.filter { $0.matches(trimmedSearch) }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Add to \(shelf.name)")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Title, author or ISBN")
                )
                .autocorrectionDisabled()
                .task(id: trimmedSearch) { await announceResults() }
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
        let books = visibleBooks
        if Book.catalog.isEmpty {
            ContentUnavailableView(
                "Empty Catalog",
                systemImage: "books.vertical",
                description: Text("There are no books to add yet.")
            )
        } else if books.isEmpty {
            ContentUnavailableView.search(text: trimmedSearch)
        } else {
            resultsList(books)
        }
    }

    private func resultsList(_ books: [Book]) -> some View {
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
                Text(books.count == 1 ? "1 book" : "\(books.count) books")
                    .appFont(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .listStyle(.plain)
    }

    /// Dice a VoiceOver quanti libri corrispondono, quando smetti di scrivere.
    private func announceResults() async {
        guard !trimmedSearch.isEmpty else { return }
        do {
            try await Task.sleep(for: .milliseconds(700))
        } catch {
            return
        }
        let count = visibleBooks.count
        Announcer.announce(count == 0
                           ? "No books found"
                           : (count == 1 ? "1 book found" : "\(count) books found"))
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
                BookCover(imageName: book.coverImage)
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

/// Titolo, autori, pagine e ISBN. Usa solo stili di testo dinamici, così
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
            let details = [book.pagesText, book.isbn.map { "ISBN \($0)" }].compactMap { $0 }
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

    /// Cresce con la dimensione del testo, ma con un limite.
    @ScaledMetric(relativeTo: .body) private var scaledWidth: CGFloat = 50
    @Environment(\.colorSchemeContrast) private var contrast

    private var width: CGFloat { min(scaledWidth, 110) }

    var body: some View {
        CoverImage(name: imageName) {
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
        BookRow(book: Book.catalog[0], isSaved: false) {}
        BookRow(book: Book.catalog[1], isSaved: true) {}
        BookRow(book: Book.catalog[2], isSaved: false) {}
    }
    .listStyle(.plain)
}

#Preview("Very large text") {
    List {
        BookRow(book: Book.catalog[0], isSaved: false) {}
        BookRow(book: Book.catalog[1], isSaved: true) {}
    }
    .listStyle(.plain)
    .environment(\.dynamicTypeSize, .accessibility3)
}
