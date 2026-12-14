import SwiftUI

/// Uno scaffale in legno: il fondo, i libri in fila, il pulsante + e la
/// mensola con l'etichetta.
///
/// L'effetto tridimensionale nasce da tre strati: il fondo più scuro in alto
/// (profondità), il piano della mensola più chiaro (luce dall'alto) e il bordo
/// frontale con un'ombra sotto. I libri proiettano un'ombra sul fondo.
struct ShelfView: View {
    let shelf: Shelf
    /// I libri da mostrare: tutti, oppure solo quelli che corrispondono alla ricerca.
    let books: [SavedBook]
    let showsAddButton: Bool
    let onAdd: () -> Void
    let onSelect: (SavedBook) -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    /// Altezza delle copertine: cresce con la dimensione del testo scelta in
    /// Impostazioni, così chi usa caratteri grandi vede anche libri più grandi.
    @ScaledMetric(relativeTo: .body) private var scaledCoverHeight: CGFloat = 130

    private var theme: ShelfTheme { ShelfTheme(colorScheme: colorScheme, contrast: contrast) }
    private var coverHeight: CGFloat { min(scaledCoverHeight, 280) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal) {
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(books) { book in
                        CoverTile(book: book, height: coverHeight, theme: theme) {
                            onSelect(book)
                        }
                    }
                    if showsAddButton {
                        AddToShelfButton(shelfName: shelf.name, theme: theme, action: onAdd)
                            .frame(height: coverHeight)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 18)
            }
            .background(theme.backPanel)

            // Piano della mensola, colpito dalla luce.
            Rectangle()
                .fill(theme.plankTop)
                .frame(height: 8)
                .accessibilityHidden(true)

            ShelfLabel(
                name: shelf.name,
                count: books.count,
                theme: theme,
                onRename: onRename,
                onDelete: onDelete
            )
        }
        .clipShape(.rect(cornerRadius: 6))
        .overlay {
            if theme.isHighContrast {
                RoundedRectangle(cornerRadius: 6).strokeBorder(.white, lineWidth: 3)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 6, y: 5)
    }
}

/// La targhetta sul bordo della mensola: nome e numero di libri, scritti
/// grandi su fondo chiaro, più il menu con le opzioni dello scaffale.
private struct ShelfLabel: View {
    let name: String
    let count: Int
    let theme: ShelfTheme
    let onRename: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.title2.weight(.bold))
                Text(Shelf.countText(count))
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // VoiceOver: "Da leggere, 4 libri, intestazione".
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            // Menu sempre visibile: chi vede poco non deve indovinare
            // che esiste una pressione prolungata.
            Menu {
                Button("Rinomina", systemImage: "pencil", action: onRename)
                Button("Elimina scaffale", systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.title2.weight(.bold))
                    .frame(minWidth: 44, minHeight: 44)
                    .glassBackground(in: .circle, interactive: true, fallback: .clear)
            }
            .accessibilityLabel("Opzioni dello scaffale \(name)")
        }
        .foregroundStyle(theme.labelText)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .modifier(LabelPlate(theme: theme))
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(theme.plankFront)
    }
}

/// Il fondo della targhetta: vetro color crema; con "Aumenta contrasto"
/// resta pieno (giallo con bordo spesso), che si legge meglio.
private struct LabelPlate: ViewModifier {
    let theme: ShelfTheme

    func body(content: Content) -> some View {
        if theme.isHighContrast {
            content
                .background(theme.labelBackground, in: .rect(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(theme.labelText, lineWidth: 3)
                }
        } else {
            content.glassBackground(
                in: .rect(cornerRadius: 16),
                tint: theme.labelBackground,
                fallback: theme.labelBackground
            )
        }
    }
}

/// Un libro sullo scaffale: la sua copertina. Se la copertina non c'è,
/// mostra il titolo scritto grande su fondo chiaro.
struct CoverTile: View {
    let book: SavedBook
    let height: CGFloat
    let theme: ShelfTheme
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            CoverImage(name: book.coverImage) {
                TitleCover(title: book.title)
            }
            .frame(width: height * 0.66, height: height)
            .clipShape(.rect(cornerRadius: 3))
            .overlay {
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(theme.bookBorder, lineWidth: theme.bookBorderWidth)
            }
            .shadow(color: .black.opacity(0.5), radius: 3, x: 3, y: 2)
            // Con "Inverti colori" le copertine restano come sono.
            .accessibilityIgnoresInvertColors()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(book.book.accessibilityDescription)
        .accessibilityHint("Apre la scheda ingrandita")
    }
}

/// Copertina di riserva quando manca l'immagine.
private struct TitleCover: View {
    let title: String

    var body: some View {
        ZStack {
            Color(hex: 0xFFF8E7)
            Text(title)
                .font(.headline)
                .foregroundStyle(Color(hex: 0x1A1A1A))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .padding(6)
        }
    }
}

/// Il pulsante + rotondo alla fine dello scaffale.
private struct AddToShelfButton: View {
    let shelfName: String
    let theme: ShelfTheme
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 60
    private var size: CGFloat { min(scaledSize, 110) }

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(theme.addSymbol)
                .frame(width: size, height: size)
                .glassBackground(in: .circle, tint: theme.addFill, interactive: true, fallback: theme.addFill)
                // L'anello chiaro stacca il pulsante dal legno scuro.
                .overlay(Circle().strokeBorder(theme.addRing, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Aggiungi un libro a \(shelfName)")
    }
}

/// Colori degli scaffali.
///
/// Ci sono tre varianti:
/// - **legno chiaro** (modalità chiara) e **legno scuro** (modalità scura);
/// - **alto contrasto**, quando in Impostazioni è attivo "Aumenta contrasto":
///   niente legno, solo nero, bianco e giallo, con bordi spessi. È la
///   combinazione più leggibile per chi vede poco.
///
/// Le etichette hanno sempre testo quasi nero su fondo crema (contrasto circa
/// 18:1) oppure nero su giallo (circa 14:1): ben oltre il 7:1 del livello AAA.
struct ShelfTheme {
    let backPanel: AnyShapeStyle
    let plankTop: Color
    let plankFront: AnyShapeStyle
    let labelBackground: Color
    let labelText: Color
    let bookBorder: Color
    let bookBorderWidth: CGFloat
    let addFill: Color
    let addSymbol: Color
    let addRing: Color
    let isHighContrast: Bool

    init(colorScheme: ColorScheme, contrast: ColorSchemeContrast) {
        if contrast == .increased {
            backPanel = AnyShapeStyle(Color.black)
            plankTop = .white
            plankFront = AnyShapeStyle(Color(hex: 0xFFD60A))
            labelBackground = Color(hex: 0xFFD60A)
            labelText = .black
            bookBorder = .white
            bookBorderWidth = 3
            addFill = Color(hex: 0xFFD60A)
            addSymbol = .black
            addRing = .white
            isHighContrast = true
        } else if colorScheme == .dark {
            backPanel = AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0x24160B), Color(hex: 0x3A2414)],
                startPoint: .top, endPoint: .bottom
            ))
            plankTop = Color(hex: 0x9A6A3E)
            plankFront = AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0x6E4626), Color(hex: 0x4F3119)],
                startPoint: .top, endPoint: .bottom
            ))
            labelBackground = Color(hex: 0xFFF8E7)
            labelText = Color(hex: 0x1A1A1A)
            bookBorder = Color(hex: 0xFFF8E7)
            bookBorderWidth = 1.5
            addFill = Color(hex: 0xFFF8E7)
            addSymbol = Color(hex: 0x111111)
            addRing = Color(hex: 0x111111)
            isHighContrast = false
        } else {
            backPanel = AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0x4A2E17), Color(hex: 0x7A4E2A)],
                startPoint: .top, endPoint: .bottom
            ))
            plankTop = Color(hex: 0xD09C68)
            plankFront = AnyShapeStyle(LinearGradient(
                colors: [Color(hex: 0xA8703D), Color(hex: 0x82542B)],
                startPoint: .top, endPoint: .bottom
            ))
            labelBackground = Color(hex: 0xFFF8E7)
            labelText = Color(hex: 0x1A1A1A)
            bookBorder = Color(hex: 0x1A1A1A)
            bookBorderWidth = 1.5
            addFill = Color(hex: 0x111111)
            addSymbol = .white
            addRing = Color(hex: 0xFFF8E7)
            isHighContrast = false
        }
    }
}

extension Color {
    /// Colore da un valore esadecimale, per esempio `Color(hex: 0xFFD60A)`.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
