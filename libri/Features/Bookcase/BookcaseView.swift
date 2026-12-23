import SwiftData
import SwiftUI

/// Schermata principale: la libreria con gli scaffali uno sotto l'altro.
///
/// - La barra in alto filtra i libri che hai già e ti dice quanti sono.
/// - Il + in alto apre un menu: nuovo scaffale, oppure un libro su uno scaffale.
/// - Toccando una copertina si apre la scheda ingrandita del libro.
struct BookcaseView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Shelf.order) private var shelves: [Shelf]
    @Query private var allBooks: [SavedBook]
    @AppStorage("didCreateDefaultShelves") private var didCreateDefaultShelves = false
    @AppStorage(AppFont.storageKey) private var appFont: AppFont = .system
    @State private var isShowingTextSettings = false

    @State private var searchText = ""
    @State private var shelfForAdding: Shelf?
    @State private var selectedBook: SavedBook?
    /// Collega ogni copertina alla sua scheda per l'animazione "zoom".
    @Namespace private var bookZoom
    /// Libro da eliminare quando la scheda ingrandita si è chiusa del tutto.
    @State private var bookPendingDeletion: SavedBook?

    @State private var isCreatingShelf = false
    @State private var shelfToRename: Shelf?
    @State private var shelfToDelete: Shelf?
    @State private var shelfNameDraft = ""
    /// Cresce a ogni scaffale creato: fa partire la vibrazione di conferma.
    @State private var createdShelvesCount = 0

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool { !trimmedSearch.isEmpty }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Library")
                // Titolo grande sulla stessa riga del pulsante "+".
                .toolbarTitleDisplayMode(.inlineLarge)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(allBooks.count == 1 ? "Search 1 book…" : "Search \(allBooks.count) books…")
                )
                .toolbar {
                    // Un solo gruppo: da iOS 26 i due pulsanti condividono
                    // la stessa capsula di vetro.
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button {
                            Haptics.tap()
                            isShowingTextSettings = true
                        } label: {
                            Image(systemName: "textformat.alt")
                                .font(.title3.weight(.semibold))
                        }
                        .accessibilityLabel("Settings")
                        Menu {
                            Button("New Shelf", systemImage: "rectangle.stack.badge.plus") {
                                shelfNameDraft = ""
                                isCreatingShelf = true
                            }
                            // Il contenuto del menu compare quando il menu si apre:
                            // è lì che parte il colpetto (un tap sul Menu non arriva).
                            .onAppear { Haptics.tap() }
                            if !shelves.isEmpty {
                                Section("Add a Book to") {
                                    ForEach(shelves) { shelf in
                                        Button(shelf.name, systemImage: "book") {
                                            shelfForAdding = shelf
                                        }
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                        }
                        .accessibilityLabel("Add")
                        .accessibilityHint("A new shelf, or a book on one of your shelves")
                    }
                }
                // La vibrazione arriva dopo la chiusura dell'avviso, così non va persa.
                .sensoryFeedback(.success, trigger: createdShelvesCount)
                .task {
                    prepareShelves()
                    await CoverDownloader.recoverMissing(in: modelContext)
                }
                .task(id: trimmedSearch) { await announceSearchResults() }
                .sheet(item: $shelfForAdding) { shelf in
                    AddBookView(shelf: shelf)
                }
                .fullScreenCover(item: $selectedBook, onDismiss: deletePendingBook) { book in
                    BookDetailView(book: book) {
                        bookPendingDeletion = book
                        selectedBook = nil
                    }
                    .zoomTransition(sourceID: book.persistentModelID, in: bookZoom)
                }
                .alert("New shelf", isPresented: $isCreatingShelf) {
                    TextField("Shelf name", text: $shelfNameDraft)
                    Button("Create", action: createShelf)
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("For example \"To Read\" or \"Mysteries\".")
                }
                .alert("Rename shelf", isPresented: isPresented($shelfToRename)) {
                    TextField("Shelf name", text: $shelfNameDraft)
                    Button("Save", action: renameShelf)
                    Button("Cancel", role: .cancel) {}
                }
                .confirmationDialog(
                    "Delete shelf?",
                    isPresented: isPresented($shelfToDelete),
                    titleVisibility: .visible,
                    presenting: shelfToDelete
                ) { shelf in
                    Button("Delete \(shelf.name)", role: .destructive) { delete(shelf) }
                } message: { shelf in
                    Text(shelf.books.isEmpty
                         ? "The shelf is empty."
                         : "Its books will be removed too: \(Shelf.countText(shelf.books.count)).")
                }
        }
        // Cambiando font si ricrea la barra di navigazione, che così prende
        // il nuovo titolo. Il foglio delle impostazioni sta fuori, e resta aperto.
        .id(appFont)
        .sheet(isPresented: $isShowingTextSettings) {
            TextSettingsView()
        }
    }

    @ViewBuilder
    private var content: some View {
        let visible = visibleShelves
        if shelves.isEmpty {
            ContentUnavailableView {
                Label("No Shelves", systemImage: "books.vertical")
            } description: {
                Text("Create a shelf to start organizing your books.")
            } actions: {
                Button("Create a Shelf") {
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
                LazyVStack(spacing: 20) {
                    ForEach(visible, id: \.shelf.id) { item in
                        ShelfView(
                            shelf: item.shelf,
                            books: item.books,
                            zoomNamespace: bookZoom,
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
            .background(Color.libraryBackground.ignoresSafeArea())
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

    private func announceSearchResults() async {
        guard isSearching else { return }
        do {
            try await Task.sleep(for: .milliseconds(700))
        } catch {
            return
        }
        let count = visibleShelves.reduce(0) { $0 + $1.books.count }
        Announcer.announce(count == 0
                           ? "No books found"
                           : (count == 1 ? "1 book found" : "\(count) books found"))
    }

    // MARK: - Scaffali

    /// Al primo avvio crea due scaffali di partenza. Sistema anche i libri
    /// salvati con la versione precedente dell'app, che non avevano scaffale.
    private func prepareShelves() {
        // `shelves` (la @Query) non vede subito gli scaffali appena inseriti:
        // teniamo il riferimento al primo in una variabile locale.
        var firstShelf = shelves.first
        if !didCreateDefaultShelves && shelves.isEmpty {
            let toRead = Shelf(name: "To Read", order: 0)
            modelContext.insert(toRead)
            modelContext.insert(Shelf(name: "Read", order: 1))
            firstShelf = toRead
        }
        didCreateDefaultShelves = true
        defer { modelContext.persist() }

        // Toglie i libri di prova delle prime versioni (Eco, Calvino, Good Omens).
        for book in allBooks where Book.legacySampleIDs.contains(book.sourceID) {
            modelContext.delete(book)
        }

        let orphans = allBooks.filter { $0.shelf == nil && !$0.isDeleted }
        guard !orphans.isEmpty else { return }
        let target = firstShelf ?? {
            let shelf = Shelf(name: "To Read", order: 0)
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
        createdShelvesCount += 1
        Announcer.announce("Shelf \(name) created", priority: .high)
    }

    private func renameShelf() {
        let name = shelfNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let shelf = shelfToRename, !name.isEmpty else { return }
        shelf.name = name
        modelContext.persist()
        shelfToRename = nil
        Announcer.announce("Shelf renamed to \(name)", priority: .high)
    }

    private func delete(_ shelf: Shelf) {
        let name = shelf.name
        shelfToDelete = nil
        modelContext.delete(shelf)
        modelContext.persist()
        Haptics.impact()
        Announcer.announce("Shelf \(name) deleted", priority: .high)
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
        Announcer.announce("\(title) removed from library", priority: .high)
    }

    /// Trasforma un opzionale in un `Binding<Bool>` per alert e dialoghi.
    private func isPresented<T>(_ item: Binding<T?>) -> Binding<Bool> {
        Binding(
            get: { item.wrappedValue != nil },
            set: { if !$0 { item.wrappedValue = nil } }
        )
    }
}

#Preview("Library") {
    BookcaseView()
        .modelContainer(PreviewData.container)
}

#Preview("Dark mode") {
    BookcaseView()
        .modelContainer(PreviewData.container)
        .preferredColorScheme(.dark)
}
