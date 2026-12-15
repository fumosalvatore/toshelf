# ToShelf

App iOS in SwiftUI per sistemare i propri libri su **scaffali virtuali**, progettata per essere comoda da usare anche **per chi vede poco**.

Realizzata per la Individual Challenge di dicembre 2026, con l'obiettivo di imparare a progettare interfacce accessibili: VoiceOver, Dynamic Type e contrasto elevato.

## Funzionalità

- **Scaffali con un nome**: al primo avvio ci sono "To Read" e "Read". Puoi crearne altri, rinominarli o eliminarli.
- **Aggiunta in un tocco**: il riquadro "Add" alla fine di ogni scaffale apre il catalogo; un tocco su un libro lo mette su quello scaffale.
- **Ricerca nei tuoi libri**: la barra in alto filtra per titolo, autore o ISBN e indica quanti libri hai.
- **Scheda ingrandita**: toccando una copertina si apre, con un'animazione di zoom, una scheda a schermo intero con copertina grande, titolo e autore in caratteri molto grandi, spostamento su un altro scaffale e rimozione.
- **Effetto "Dock"**: il libro sotto il dito si ingrandisce e i vicini crescono un po' meno.
- **Copertine disegnate**: se un libro non ha l'immagine, l'app disegna una copertina colorata con titolo e autore.

## Accessibilità

| Area | Cosa fa l'app |
|---|---|
| **Contrasto** | Testi e copertine disegnate con contrasto di almeno 7:1. Con *Aumenta contrasto* gli scaffali passano a una variante ad alto contrasto con bordi netti. |
| **Dynamic Type** | Tutto il testo segue la dimensione scelta in Impostazioni; anche copertine e pulsanti crescono con il testo. |
| **Font leggibile** | Dal pulsante *Text settings* si può attivare **Atkinson Hyperlegible**, il font del Braille Institute in cui lettere simili (I l 1, O 0, b d p q) hanno forme ben distinte. |
| **VoiceOver** | Ogni libro è un solo elemento ("Titolo, by Autore, 503 pages"), i nomi degli scaffali sono intestazioni, e aggiunte, rimozioni e risultati della ricerca vengono annunciati. |
| **Feedback aptico** | Vibrazioni diverse per aggiunta, libro già presente, creazione di uno scaffale ed eliminazione. |
| **Riduci movimento** | Con l'opzione attiva l'effetto Dock resta fermo e lo zoom diventa una dissolvenza. |
| **Inverti colori** | Le copertine mantengono i colori originali. |

## Requisiti

- Xcode 27 o successivo: il progetto usa il nuovo formato `project.xcproj`.
- iOS 17 o successivo, solo iPhone. Su iOS 26 i controlli usano il vetro di sistema; lo zoom verso la scheda richiede iOS 18.

## Come avviarla

1. Apri `libri.xcodeproj` in Xcode.
2. Nel target `libri` → **Signing & Capabilities** scegli il tuo **Team**.
3. Scegli un simulatore o il tuo iPhone e premi **Run** (⌘R).

Non servono chiavi API né connessione: il catalogo dei libri è incluso nell'app.

## Aggiungere libri al catalogo

Il catalogo è in [`libri/Models/Catalog.swift`](libri/Models/Catalog.swift).

1. Trascina l'immagine della copertina in `Assets.xcassets` e dalle un nome, per esempio `nome-della-rosa`.
2. Aggiungi in `Book.catalog` un `Book` con `coverImage` uguale a quel nome e un `id` diverso da tutti gli altri.

Se l'immagine manca, l'app disegna la copertina da sola.

## Struttura del progetto

```text
libri/
├── App/LibriApp.swift              avvio e database SwiftData
├── Models/
│   ├── Book.swift                  il libro (valore semplice) ed etichetta VoiceOver
│   ├── Catalog.swift               i libri disponibili
│   └── Library.swift               Shelf e SavedBook (SwiftData)
├── Features/
│   ├── Bookcase/                   la libreria: scaffali, copertine, effetto Dock
│   ├── AddBook/                    il catalogo per aggiungere libri
│   ├── BookDetail/                 la scheda ingrandita
│   └── Settings/                   le impostazioni del testo
├── Support/
│   ├── AppFont.swift               font di sistema o Atkinson Hyperlegible
│   └── Helpers.swift               annunci VoiceOver, aptica, vetro, zoom
└── Resources/Fonts/                Atkinson Hyperlegible e la sua licenza
```

## Crediti

Il font [Atkinson Hyperlegible](https://www.brailleinstitute.org/freefont/) è del Braille Institute of America ed è distribuito con licenza SIL Open Font License 1.1 (vedi [`OFL-AtkinsonHyperlegible.txt`](libri/Resources/Fonts/OFL-AtkinsonHyperlegible.txt)).
