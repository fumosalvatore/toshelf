import SwiftData
import SwiftUI

/// Pannello che si apre con il + di uno scaffale: mostra i libri del catalogo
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
                .navigationTitle("Aggiungi a \(shelf.name)")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text("Titolo, autore o ISBN")
                )
                .autocorrectionDisabled()
                .task(id: trimmedSearch) { await announceResults() }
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
        let books = visibleBooks
        if Book.catalog.isEmpty {
            ContentUnavailableView(
                "Catalogo vuoto",
                systemImage: "books.vertical",
                description: Text("Non ci sono ancora libri da aggiungere.")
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
                Text(books.count == 1 ? "1 libro" : "\(books.count) libri")
                    .font(.headline)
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
                           ? "Nessun libro trovato"
                           : (count == 1 ? "1 libro trovato" : "\(count) libri trovati"))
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

#Preview {
    let container = PreviewData.container
    let shelf = try! container.mainContext.fetch(FetchDescriptor<Shelf>()).first!
    return AddBookView(shelf: shelf)
        .modelContainer(container)
}
