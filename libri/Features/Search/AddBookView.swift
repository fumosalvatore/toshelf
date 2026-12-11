import SwiftData
import SwiftUI

/// Pannello che si apre con il + di uno scaffale: cerca su Google Books e
/// aggiunge il libro a quello scaffale con un tocco. Resta aperto, così si
/// possono aggiungere più libri di seguito; "Fine" lo chiude.
struct AddBookView: View {
    let shelf: Shelf

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var savedBooks: [SavedBook]
    @State private var viewModel: SearchViewModel

    init(shelf: Shelf, service: any BookSearchService = GoogleBooksService.live, initialQuery: String = "") {
        self.shelf = shelf
        let viewModel = SearchViewModel(service: service)
        viewModel.query = initialQuery
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Aggiungi a \(shelf.name)")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(
                    text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Titolo, autore o ISBN")
                )
                .searchScopes($viewModel.scope, activation: .onSearchPresentation) {
                    ForEach(SearchScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
                .autocorrectionDisabled()
                .task(id: viewModel.request) {
                    await viewModel.search()
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Fine") { dismiss() }
                            .font(.headline)
                            .glassButton(prominent: true)
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            ContentUnavailableView(
                "Cerca un libro",
                systemImage: "magnifyingglass",
                description: Text("Scrivi un titolo, un autore o un codice ISBN.")
            )
        case .loading:
            ProgressView("Ricerca in corso…")
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .noResults:
            ContentUnavailableView.search(text: viewModel.trimmedQuery)
        case .failed(let failure):
            ContentUnavailableView {
                Label(failure.title, systemImage: failure.systemImage)
            } description: {
                Text(failure.message)
            } actions: {
                Button("Riprova") { viewModel.retry() }
                    .glassButton(prominent: true)
                    .controlSize(.large)
            }
        case .results(let books):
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
                Text(books.count == 1 ? "1 risultato" : "\(books.count) risultati")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .listStyle(.plain)
    }

    private func add(_ book: Book, existing: SavedBook?) {
        if let existing {
            Haptics.warning()
            let place = existing.shelf.map { "nello scaffale \($0.name)" } ?? "nella libreria"
            Announcer.announce("\(book.title) è già \(place)", priority: .high)
            return
        }
        let saved = SavedBook(book: book)
        modelContext.insert(saved)
        saved.shelf = shelf
        modelContext.persist()
        Haptics.success()
        Announcer.announce("\(book.title) aggiunto a \(shelf.name)", priority: .high)
    }
}

#Preview("Risultati") {
    let container = PreviewData.container
    let shelf = try! container.mainContext.fetch(FetchDescriptor<Shelf>()).first!
    return AddBookView(shelf: shelf, service: PreviewBookService(), initialQuery: "Calvino")
        .modelContainer(container)
}

#Preview("Errore") {
    let container = PreviewData.container
    let shelf = try! container.mainContext.fetch(FetchDescriptor<Shelf>()).first!
    return AddBookView(shelf: shelf, service: PreviewBookService(failure: BookSearchError.rateLimited), initialQuery: "Calvino")
        .modelContainer(container)
}
