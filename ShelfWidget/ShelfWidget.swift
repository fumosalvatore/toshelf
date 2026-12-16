//
//  ShelfWidget.swift
//  ShelfWidget
//
//  Created by Salvatore Fumo on 16/12/2026.

import SwiftData
import SwiftUI
import WidgetKit

/// Un libro come lo vede il widget: solo ciò che serve per disegnarlo.
struct WidgetBook: Identifiable {
    let id: String
    let title: String
    let authors: String?
    let coverImage: String?
    let coverData:Data?
    let colorIndex: Int?
}

struct ShelfEntry: TimelineEntry {
    let date: Date
    let shelfName: String?
    let books: [WidgetBook]
}

struct ShelfProvider: TimelineProvider {
    func placeholder(in context: Context) -> ShelfEntry {
        ShelfEntry(date: .now, shelfName: "To Read", books: [])
    }

    func getSnapshot(in context: Context, completion: @escaping (ShelfEntry) -> Void) {
        Task { @MainActor in completion(loadEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShelfEntry>) -> Void) {
        Task { @MainActor in
            // .never: il widget non si aggiorna da solo, lo avvisa l'app (passo 8).
            completion(Timeline(entries: [loadEntry()], policy: .never))
        }
    }

    /// Legge il primo scaffale dal database condiviso.
    @MainActor
    private func loadEntry() -> ShelfEntry {
        var descriptor = FetchDescriptor<Shelf>(sortBy: [SortDescriptor(\.order)])
        descriptor.fetchLimit = 1
        guard let shelf = try? sharedstore.container.mainContext.fetch(descriptor).first else {
            return ShelfEntry(date: .now, shelfName: nil, books: [])
        }
        let books = shelf.sortedBooks.map { saved in
            WidgetBook(
                id: saved.libraryKey,
                title: saved.title,
                authors: saved.book.authorsText,
                coverImage: saved.coverImage,
                coverData: saved.coverData,
                colorIndex: nil
            )
        }
        return ShelfEntry(date: .now, shelfName: shelf.name, books: books)
    }
}
struct ShelfWidgetView: View {
    let entry: ShelfEntry
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    private let plankHeight: CGFloat = 18

    var body: some View {
        GeometryReader { geo in
            // Un widget non scorre: si mostrano al massimo 4 libri, grandi
            // abbastanza da leggere il titolo sulla copertina.
            let spacing: CGFloat = 8
            let headerHeight: CGFloat = 34
            let rowWidth = geo.size.width - 24
            let maxHeight = min(geo.size.height - plankHeight - headerHeight - 6, 150)
            let fitting = min(max(entry.books.count, 1), 4)
            let widthForAll = (rowWidth - spacing * 3) / 4
            let coverHeight = min(maxHeight, widthForAll / 0.66)

            VStack(spacing: 0) {
                header
                    .frame(height: headerHeight)
                    .padding(.horizontal, 14)
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(entry.books.prefix(fitting)) { book in
                        WidgetCover(book: book, height: coverHeight)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                Plank(theme: ShelfTheme(colorScheme: colorScheme, contrast: contrast))
                    .frame(height: plankHeight)
            }
        }
        .containerBackground(for: .widget) {
            Color(.secondarySystemGroupedBackground)
        }
        // VoiceOver: un solo elemento che legge scaffale e titoli.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// Nome dello scaffale, in alto.
    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(entry.shelfName ?? "No shelves yet")
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .lineLimit(1)
        .padding(.top, 8)
    }

    private var accessibilityText: String {
        guard let name = entry.shelfName else { return "No shelves yet" }
        guard !entry.books.isEmpty else { return "\(name), empty shelf" }
        let titles = entry.books.map(\.title).formatted(.list(type: .and))
        return "\(name), \(Shelf.countText(entry.books.count)): \(titles)"
    }
}

struct WidgetCover: View {
    let book: WidgetBook
    let height: CGFloat

    var body: some View {
        Group {
            if let image = thumbnail {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                DrawnCover(title: book.title, authors: book.authors,
                           colorIndex: book.colorIndex, height: height)
            }
        }
        .frame(width: height * 0.66, height: height)
        .clipShape(.rect(cornerRadius: 3))
    }

    /// Copertina rimpicciolita: i widget hanno circa 30 MB di memoria e
    /// un'immagine troppo grande li lascia vuoti.
    private var thumbnail: UIImage? {
        // Prima la copertina scaricata da Apple Books, poi quella negli asset.
        let image: UIImage
        if let data = book.coverData, let saved = UIImage(data: data) {
            image = saved
        } else if let name = book.coverImage, let asset = UIImage(named: name) {
            image = asset
        } else {
            return nil // nessuna immagine: il widget disegna la copertina
        }
        let scale = (height * 3) / image.size.height
        return image.preparingThumbnail(of: CGSize(width: image.size.width * scale,
                                                    height: image.size.height * scale))
    }
}
struct ShelfWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShelfWidget", provider: ShelfProvider()) { entry in
            ShelfWidgetView(entry: entry)
        }
        .configurationDisplayName("Shelf")
        .description("The books on your first shelf.")
        .supportedFamilies([.systemMedium])
        // La mensola arriva fino ai bordi del widget.
        .contentMarginsDisabled()
    }
}
