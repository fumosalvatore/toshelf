import Foundation

/// I libri che si possono mettere sugli scaffali.
///
/// Per aggiungere un libro:
/// 1. trascina l'immagine della copertina in `Assets.xcassets` e dalle un
///    nome, per esempio `nome-della-rosa`;
/// 2. aggiungi qui sotto un `Book` con `coverImage` uguale a quel nome.
///
/// Se l'immagine manca, l'app mostra il titolo scritto grande al suo posto.
/// `id` deve essere diverso per ogni libro.
extension Book {
    nonisolated static let catalog: [Book] = [
        Book(
            id: "nome-della-rosa",
            title: "Il nome della rosa",
            authors: ["Umberto Eco"],
            isbn13: "9788845278600",
            pageCount: 503,
            coverImage: "nome-della-rosa"
        ),
        Book(
            id: "citta-invisibili",
            title: "Le città invisibili",
            authors: ["Italo Calvino"],
            isbn13: "9788804668237",
            pageCount: 164,
            coverImage: "citta-invisibili"
        ),
        Book(
            id: "good-omens",
            title: "Good Omens",
            authors: ["Terry Pratchett", "Neil Gaiman"],
            coverImage: "good-omens"
        ),
    ]
}
