# ToShelf

App iOS in SwiftUI per sistemare i propri libri su **scaffali virtuali**, progettata per essere comoda da usare anche **per chi vede poco**.

Realizzata per la Challenge di dicembre 2026, con l'obiettivo di imparare a progettare interfacce accessibili: VoiceOver, Dynamic Type e contrasto elevato.

## Funzionalità

- **Scaffali con un nome**: al primo avvio ci sono "To Read" e "Read". Puoi crearne altri, rinominarli o eliminarli.
- **Aggiunta dal pulsante +**: il + in alto apre un menu per creare uno scaffale o aggiungere un libro a uno scaffale scelto; un tocco su un libro del catalogo lo mette su quello scaffale.
- **Ricerca nei tuoi libri**: la barra in alto filtra per titolo, autore o ISBN e indica quanti libri hai.
- **Scheda ingrandita**: toccando una copertina si apre, con un'animazione di zoom, una scheda a schermo intero con copertina grande, titolo e autore in caratteri molto grandi, spostamento su un altro scaffale e rimozione.
- **Effetto "Dock"**: il libro sotto il dito si ingrandisce e i vicini crescono un po' meno.
- **Copertine disegnate**: se un libro non ha l'immagine, l'app disegna una copertina colorata con titolo e autore.

## Accessibilità

| Area | Cosa fa l'app |
|---|---|
| **Contrasto** | Testi e copertine disegnate con contrasto di almeno 7:1. Con *Aumenta contrasto* gli scaffali passano a una variante ad alto contrasto con bordi netti. |
| **Dynamic Type** | Tutto il testo segue la dimensione scelta in Impostazioni; anche copertine e pulsanti crescono con il testo. |
| **Font leggibile** | Dal pulsante *Text settings* si sceglie il font di tutta l'app: quello di sistema, **Atkinson Hyperlegible** (Braille Institute, per chi vede poco: lettere simili come I l 1, O 0, b d p q hanno forme ben distinte), **Lexend** (lettere larghe e spaziate, per una lettura più fluida) oppure **OpenDyslexic** (per la dislessia: il fondo pesante delle lettere aiuta a non capovolgerle). |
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

## Sviluppi futuri: catalogo da Apple Books

Oggi il catalogo è una lista fissa nel codice. In futuro l'aggiunta di un libro cercherà i libri nel **catalogo di Apple Books**, così si potrà aggiungere qualsiasi libro senza toccare il codice.

**Da sapere prima di iniziare**
- Apple non offre un accesso alla libreria personale di Apple Books: si può cercare solo nel **catalogo del Book Store**.
- La ricerca usa la **iTunes Search API** (`https://itunes.apple.com/search?media=ebook&entity=ebook`). È pubblica e senza chiave, ma accetta circa 20 richieste al minuto.
- Le risposte danno titolo (`trackName`), autore (`artistName`), copertina (`artworkUrl100`), link allo store (`trackViewUrl`) e identificativo (`trackId`). Spesso mancano ISBN e numero di pagine: i campi restano opzionali, come già oggi.

**Il lavoro da fare**

1. **Servizio di ricerca**: un `AppleBooksService` che compone l'indirizzo con `URLComponents`, scarica con `URLSession` e decodifica il JSON in strutture `Decodable`, poi le trasforma in `Book`. Va aggiunto anche un tipo di errore: offline, troppe richieste, risposta non valida.
2. **Modello dei dati**:
   - `Book` riceve `coverURL` e `storeURL`.
   - `SavedBook` riceve anche `coverData`, per salvare la copertina e vederla senza rete.
   - I nuovi campi sono opzionali, così SwiftData aggiorna da solo i dati già salvati.
   - Quando manca l'ISBN, la chiave anti-doppioni (`libraryKey`) usa `trackId`.
3. **Copertine in alta risoluzione**: `artworkUrl100` è piccola. Nell'indirizzo si sostituisce `100x100` con una misura più grande, per esempio `600x600`, così la copertina resta nitida nella scheda ingrandita. Mentre carica o se manca, si mostra la copertina disegnata.
4. **Schermata "Add"**:
   - Stati chiari: vuota, caricamento, risultati, nessun risultato, errore con pulsante "Riprova".
   - La ricerca parte quando si smette di scrivere (circa 0,5 s, con `.task(id:)`) e annulla quella precedente.
   - Il catalogo locale resta disponibile senza rete.
5. **Scheda del libro**: un pulsante "Apri in Apple Books" che usa `storeURL`.
6. **Accessibilità**:
   - VoiceOver annuncia il numero di risultati e gli errori, senza spostare il focus.
   - Vibrazione di errore quando la ricerca non riesce.
   - Messaggi e pulsante "Riprova" leggibili anche con testo molto grande.
   - Le copertine scaricate ignorano "Inverti colori".
   - Nessuna informazione affidata solo al colore.
7. **Prove su un iPhone vero**:
   - in modalità aereo;
   - con rete lenta (Network Link Conditioner);
   - con VoiceOver, testo grande e "Aumenta contrasto";
   - aggiungendo molti libri, per verificare doppioni e salvataggio.
8. **App Store Connect**: aggiornare le informazioni sulla privacy. L'app invia solo il testo cercato ad Apple e non raccoglie dati personali.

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
│   ├── AppFont.swift               la scelta del font (sistema, Atkinson, Lexend, OpenDyslexic)
│   └── Helpers.swift               annunci VoiceOver, aptica, vetro, zoom
└── Resources/Fonts/                i font inclusi e le loro licenze
```

## Crediti

Il font [Atkinson Hyperlegible](https://www.brailleinstitute.org/freefont/) è del Braille Institute of America ed è distribuito con licenza SIL Open Font License 1.1 (vedi [`OFL-AtkinsonHyperlegible.txt`](libri/Resources/Fonts/OFL-AtkinsonHyperlegible.txt)).

Il font [Lexend](https://www.lexend.com) è di The Lexend Project Authors ed è distribuito con licenza SIL Open Font License 1.1 (vedi [`OFL-Lexend.txt`](libri/Resources/Fonts/OFL-Lexend.txt)).

Il font [OpenDyslexic](https://opendyslexic.org) è di Abelardo Gonzalez, basato su Bitstream Vera © Bitstream: le modifiche sono distribuite con licenza Creative Commons Attribution 3.0 Unported (vedi [`LICENSE-OpenDyslexic.txt`](libri/Resources/Fonts/LICENSE-OpenDyslexic.txt)).

## Licenza

Il codice di ToShelf è distribuito con la licenza **Apache 2.0**: puoi usarlo, modificarlo e ridistribuirlo, anche per scopi commerciali, purché si mantengano l'avviso di copyright e una copia della licenza. Il testo completo è nel file [`LICENSE`](LICENSE).

Copyright 2026 fumosalvatore.

I font inclusi (Atkinson Hyperlegible, Lexend, OpenDyslexic) non rientrano in questa licenza: restano sotto le proprie licenze, indicate nei crediti.
