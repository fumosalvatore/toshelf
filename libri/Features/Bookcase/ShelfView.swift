import SwiftData
import SwiftUI
import UIKit

/// Uno scaffale: una scheda bianca con nome e menu in alto, i libri in fila
/// e una mensola di legno sul fondo su cui i libri appoggiano.
struct ShelfView: View {
    let shelf: Shelf
    /// I libri da mostrare: tutti, oppure solo quelli che corrispondono alla ricerca.
    let books: [SavedBook]
    let showsAddButton: Bool
    let onAdd: () -> Void
    /// Spazio dei nomi condiviso con la libreria per lo zoom verso la scheda.
    let zoomNamespace: Namespace.ID
    let onSelect: (SavedBook) -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Posizione del libro che il dito sta premendo, per l'effetto "Dock".
    @State private var pressedIndex: Int?
    /// Altezza delle copertine: cresce con la dimensione del testo scelta in
    /// Impostazioni, così chi usa caratteri grandi vede anche libri più grandi.
    @ScaledMetric(relativeTo: .body) private var scaledCoverHeight: CGFloat = 120

    private var theme: ShelfTheme { ShelfTheme(colorScheme: colorScheme, contrast: contrast) }
    private var coverHeight: CGFloat { min(scaledCoverHeight, 240) }
    private let plankHeight: CGFloat = 26
    private let cornerRadius: CGFloat = 22

    /// Effetto "Dock" del Mac: il libro premuto viene in primo piano e i
    /// vicini crescono un po' meno. Con "Riduci movimento" resta tutto fermo.
    private func dockScale(for index: Int) -> CGFloat {
        guard !reduceMotion, let pressedIndex else { return 1 }
        switch abs(index - pressedIndex) {
        case 0: return 1.25
        case 1: return 1.1
        case 2: return 1.03
        default: return 1
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ShelfHeader(
                name: shelf.name,
                count: books.count,
                onRename: onRename,
                onDelete: onDelete
            )

            ScrollView(.horizontal) {
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(Array(books.enumerated()), id: \.element.id) { index, book in
                        CoverTile(
                            book: book,
                            height: coverHeight,
                            theme: theme,
                            zoomNamespace: zoomNamespace,
                            onPressChange: { pressed in
                                if pressed {
                                    pressedIndex = index
                                } else if pressedIndex == index {
                                    pressedIndex = nil
                                }
                            },
                            action: { onSelect(book) }
                        )
                        .scaleEffect(dockScale(for: index), anchor: .bottom)
                        .zIndex(index == pressedIndex ? 1 : 0)
                    }
                    if showsAddButton {
                        AddBookTile(shelfName: shelf.name, height: coverHeight, action: onAdd)
                    }
                }
                .padding(.horizontal, 16)
                .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.6), value: pressedIndex)
            }
            .scrollIndicators(.hidden)
            // Taglia ai lati come una normale fila, ma lascia spazio sopra
            // al libro ingrandito dall'effetto "Dock".
            .scrollClipDisabled()
            .mask(Rectangle().padding(.top, -80))
            // I libri appoggiano esattamente sul bordo superiore della mensola.
            .padding(.bottom, plankHeight)
        }
        .background {
            ZStack(alignment: .bottom) {
                theme.card
                Plank(theme: theme)
                    .frame(height: plankHeight)
            }
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        }
        .overlay {
            if theme.isHighContrast {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.primary, lineWidth: 2)
            }
        }
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.07), radius: 12, y: 4)
    }
}

/// Nome e numero di libri in alto a sinistra; il menu in alto a destra.
private struct ShelfHeader: View {
    let name: String
    let count: Int
    let onRename: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .appFont(.title2, weight: .bold)
                    .foregroundStyle(.primary)
                Text(Shelf.countText(count))
                    .appFont(.headline, weight: .regular)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // VoiceOver: "To Read, 4 books, heading".
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Menu {
                Button("Rename", systemImage: "pencil") {
                    Haptics.tap()
                    onRename()
                }
                Button("Delete Shelf", systemImage: "trash", role: .destructive) {
                    Haptics.warning()
                    onDelete()
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .background(Color(.systemGray5), in: .circle)
            }
            .tint(Color(.secondaryLabel))
            // Il Menu non ha un'azione al tocco: il colpetto arriva da un tap simultaneo.
            .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
            .accessibilityLabel("\(name) shelf options")
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
    }
}

/// Un libro sullo scaffale: la sua copertina. Se l'immagine non c'è,
/// disegna una copertina colorata con titolo e autore.
struct CoverTile: View {
    let book: SavedBook
    let height: CGFloat
    let theme: ShelfTheme
    let zoomNamespace: Namespace.ID
    /// Avvisa lo scaffale quando il dito preme o lascia la copertina.
    var onPressChange: (Bool) -> Void = { _ in }
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            CoverImage(name: book.coverImage) {
                DrawnCover(
                    title: book.title,
                    authors: book.book.authorsText,
                    colorIndex: Book.catalog.firstIndex { $0.id == book.sourceID },
                    height: height
                )
            }
            .frame(width: height * 0.66, height: height)
            .clipShape(.rect(cornerRadius: 3))
            // Da qui parte lo zoom verso la scheda del libro.
            .zoomSource(id: book.persistentModelID, in: zoomNamespace)
            .overlay {
                if theme.isHighContrast {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(.primary, lineWidth: 2)
                }
            }
            // Ombra verso l'alto a destra, sulla parete della scheda: così non
            // finisce sopra il legno e non viene tagliata dalla mensola.
            .shadow(color: .black.opacity(0.15), radius: 3, x: 2, y: -1)
            // Con "Inverti colori" le copertine restano come sono.
            .accessibilityIgnoresInvertColors()
        }
        .buttonStyle(PressReportingStyle(onPressChange: onPressChange))
        .touchDown(onPressChange)
        .accessibilityLabel(book.book.accessibilityDescription)
        .accessibilityHint("Opens the enlarged book card")
    }
}

/// Stile senza decorazioni che dice quando il pulsante è premuto. Dentro una
/// ScrollView la pressione arriva con un attimo di ritardo: su iOS 17 è
/// l'unico segnale, da iOS 18 `touchDown` la anticipa.
private struct PressReportingStyle: ButtonStyle {
    let onPressChange: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                onPressChange(pressed)
            }
    }
}

extension View {
    /// Avvisa appena il dito tocca la vista (`true`) e quando si alza o
    /// inizia a scorrere (`false`). Non blocca lo scorrimento né il tocco.
    @ViewBuilder
    func touchDown(_ onChange: @escaping (Bool) -> Void) -> some View {
        if #available(iOS 18, *) {
            gesture(TouchDownRecognizer(onChange: onChange))
        } else {
            self
        }
    }
}

/// Riconoscitore UIKit che parte al primo contatto e lavora insieme agli
/// altri gesti: lo scorrimento della ScrollView e il tocco del pulsante
/// continuano a funzionare. Un gesto SwiftUI qui bloccava lo scorrimento.
@available(iOS 18, *)
private struct TouchDownRecognizer: UIGestureRecognizerRepresentable {
    let onChange: (Bool) -> Void
    /// Oltre questa distanza il dito sta scorrendo, non premendo.
    private let scrollThreshold: CGFloat = 10

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let location = recognizer.location(in: recognizer.view)
        switch recognizer.state {
        case .began:
            context.coordinator.start = location
            onChange(true)
        case .changed:
            let start = context.coordinator.start
            if hypot(location.x - start.x, location.y - start.y) > scrollThreshold {
                onChange(false)
            }
        default:
            onChange(false)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var start: CGPoint = .zero

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

/// Il riquadro tratteggiato "Add" alla fine dello scaffale, grande come
/// un libro.
private struct AddBookTile: View {
    let shelfName: String
    let height: CGFloat
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: height * 0.2, weight: .light))
                Text("Add")
                    .appFont(.subheadline)
            }
            .foregroundStyle(.secondary)
            .frame(width: height * 0.66, height: height)
            .background(Color(.systemGray6), in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color(.systemGray3), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add a book to \(shelfName)")
    }
}
