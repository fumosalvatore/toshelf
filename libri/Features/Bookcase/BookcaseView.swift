import SwiftData
import SwiftUI

/// Schermata principale: la libreria con gli scaffali uno sotto l'altro.
///
/// - La barra in alto filtra i libri che hai già e ti dice quanti sono.
/// - Il + di ogni scaffale apre la ricerca su Google Books per aggiungere libri lì.
/// - Toccando una copertina si apre la scheda ingrandita del libro.
struct BookcaseView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Shelf.order) private var shelves: [Shelf]
    @Query private var allBooks: [SavedBook]
    @AppStorage("didCreateDefaultShelves") private var didCreateDefaultShelves = false

    @State private var searchText = ""
    @State private var shelfForAdding: Shelf?
    @State private var selectedBook: SavedBook?
    /// Libro da eliminare quando la scheda ingrandita si è chiusa del tutto.
    @State private var bookPendingDeletion: SavedBook?

    @State private var isCreatingShelf = false
    @State private var shelfToRename: Shelf?
    @State private var shelfToDelete: Shelf?
    @State private var shelfNameDraft = ""

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool { !trimmedSearch.isEmpty }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Libreria")
                // Titolo grande sulla stessa riga del pulsante "Nuovo scaffale".
                .toolbarTitleDisplayMode(.inlineLarge)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Tutti i libri: \(allBooks.count)")
                )
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        // Testo e non solo un'icona: più facile da capire per chi vede poco.
                        Button {
                            shelfNameDraft = ""
                            isCreatingShelf = true
                        } label: {
                            Text("Nuovo scaffale")
                                .font(.headline)
                        }
                        .glassButton(prominent: true)
                    }
                }
                .task { prepareShelves() }
                .task(id: trimmedSearch) { await announceSearchResults() }
                .sheet(item: $shelfForAdding) { shelf in
                    AddBookView(shelf: shelf)
                }
                .fullScreenCover(item: $selectedBook, onDismiss: deletePendingBook) { book in
                    BookDetailView(book: book) {
                        bookPendingDeletion = book
                        selectedBook = nil
                    }
                }
                .alert("Nuovo scaffale", isPresented: $isCreatingShelf) {
                    TextField("Nome dello scaffale", text: $shelfNameDraft)
                    Button("Crea", action: createShelf)
                    Button("Annulla", role: .cancel) {}
                } message: {
                    Text("Per esempio \"Da leggere\" o \"Gialli\".")
                }
                .alert("Rinomina scaffale", isPresented: isPresented($shelfToRename)) {
                    TextField("Nome dello scaffale", text: $shelfNameDraft)
                    Button("Salva", action: renameShelf)
                    Button("Annulla", role: .cancel) {}
                }
                .confirmationDialog(
                    "Eliminare lo scaffale?",
                    isPresented: isPresented($shelfToDelete),
                    titleVisibility: .visible,
                    presenting: shelfToDelete
                ) { shelf in
                    Button("Elimina \(shelf.name)", role: .destructive) { delete(shelf) }
                } message: { shelf in
                    Text(shelf.books.isEmpty
                         ? "Lo scaffale è vuoto."
                         : "Verranno rimossi anche i suoi libri: \(Shelf.countText(shelf.books.count)).")
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        let visible = visibleShelves
        if shelves.isEmpty {
            ContentUnavailableView {
                Label("Nessuno scaffale", systemImage: "books.vertical")
            } description: {
                Text("Crea uno scaffale per iniziare a sistemare i tuoi libri.")
            } actions: {
                Button("Crea uno scaffale") {
                    shelfNameDraft = ""
                    isCreatingShelf = true
                }
                .glassButton(prominent: true)
                .controlSize(.large)
            }
        } else if visible.isEmpty {
            ContentUnavailableView.search(text: trimmedSearch)
        } else {
            ScrollView {
                LazyVStack(spacing: 28) {
                    ForEach(visible, id: \.shelf.id) { item in
                        ShelfView(
                            shelf: item.shelf,
                            books: item.books,
                            showsAddButton: !isSearching,
                            onAdd: { shelfForAdding = item.shelf },
                            onSelect: { selectedBook = $0 },
                            onRename: {
                                shelfNameDraft = item.shelf.name
                                shelfToRename = item.shelf
                            },
                            onDelete: { shelfToDelete = item.shelf }
                        )
                    }
                }
                .padding()
            }
        }
    }

    // MARK: - Filtro

    /// Gli scaffali da mostrare con i loro libri. Durante la ricerca restano
    /// solo gli scaffali con almeno un libro che corrisponde.
    private var visibleShelves: [(shelf: Shelf, books: [SavedBook])] {
        shelves.compactMap { shelf in
            let books = shelf.sortedBooks.filter(matchesSearch)
            if isSearching && books.isEmpty { return nil }
            return (shelf, books)
        }
    }

    private func matchesSearch(_ book: SavedBook) -> Bool {
        guard isSearching else { return true }
        return book.title.localizedStandardContains(trimmedSearch)
            || book.authors.contains { $0.localizedStandardContains(trimmedSearch) }
            || (book.isbn13 ?? "").contains(trimmedSearch)
    }

    /// Dice a VoiceOver quanti libri corrispondono, quando smetti di scrivere.
    private func announceSearchResults() async {
        guard isSearching else { return }
        do {
            try await Task.sleep(for: .milliseconds(700))
        } catch {
            return
        }
        let count = visibleShelves.reduce(0) { $0 + $1.books.count }
        Announcer.announce(count == 0
                           ? "Nessun libro trovato"
                           : (count == 1 ? "1 libro trovato" : "\(count) libri trovati"))
    }

    // MARK: - Scaffali

    /// Al primo avvio crea due scaffali di partenza. Sistema anche i libri
    /// salvati con la versione precedente dell'app, che non avevano scaffale.
    private func prepareShelves() {
        // `shelves` (la @Query) non vede subito gli scaffali appena inseriti:
        // teniamo il riferimento al primo in una variabile locale.
        var firstShelf = shelves.first
        if !didCreateDefaultShelves && shelves.isEmpty {
            let toRead = Shelf(name: "Da leggere", order: 0)
            modelContext.insert(toRead)
            modelContext.insert(Shelf(name: "Letti", order: 1))
            firstShelf = toRead
        }
        didCreateDefaultShelves = true
        defer { modelContext.persist() }

        let orphans = allBooks.filter { $0.shelf == nil }
        guard !orphans.isEmpty else { return }
        let target = firstShelf ?? {
            let shelf = Shelf(name: "Da leggere", order: 0)
            modelContext.insert(shelf)
            return shelf
        }()
        for book in orphans {
            book.shelf = target
        }
    }

    private func createShelf() {
        let name = shelfNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let order = (shelves.map(\.order).max() ?? -1) + 1
        modelContext.insert(Shelf(name: name, order: order))
        modelContext.persist()
        Haptics.success()
        Announcer.announce("Scaffale \(name) creato", priority: .high)
    }

    private func renameShelf() {
        let name = shelfNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let shelf = shelfToRename, !name.isEmpty else { return }
        shelf.name = name
        modelContext.persist()
        shelfToRename = nil
        Announcer.announce("Scaffale rinominato in \(name)", priority: .high)
    }

    private func delete(_ shelf: Shelf) {
        let name = shelf.name
        shelfToDelete = nil
        modelContext.delete(shelf)
        modelContext.persist()
        Haptics.impact()
        Announcer.announce("Scaffale \(name) eliminato", priority: .high)
    }

    // MARK: - Libri

    /// Elimina il libro solo dopo che la scheda ingrandita è sparita, così
    /// nessuna view legge un oggetto già cancellato.
    private func deletePendingBook() {
        guard let book = bookPendingDeletion else { return }
        bookPendingDeletion = nil
        let title = book.title
        modelContext.delete(book)
        modelContext.persist()
        Haptics.impact()
        Announcer.announce("\(title) rimosso dalla libreria", priority: .high)
    }

    /// Trasforma un opzionale in un `Binding<Bool>` per alert e dialoghi.
    private func isPresented<T>(_ item: Binding<T?>) -> Binding<Bool> {
        Binding(
            get: { item.wrappedValue != nil },
            set: { if !$0 { item.wrappedValue = nil } }
        )
    }
}

// Per vedere la variante ad alto contrasto: nel Canvas apri "Device Settings"
// (icona sotto l'anteprima) e attiva "Increased Contrast".
#Preview("Libreria") {
    BookcaseView()
        .modelContainer(PreviewData.container)
}

#Preview("Modalità scura") {
    BookcaseView()
        .modelContainer(PreviewData.container)
        .preferredColorScheme(.dark)
}
