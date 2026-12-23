//
//  CoverViews.swift
//  libri
//
//  Created by Salvatore Fumo on 16/12/2026.
//

import SwiftUI
import UIKit

// Viste condivise tra l'app e il widget: mensola, copertina disegnata e colori.

/// La mensola di legno sul fondo della scheda: un bordo chiaro in alto
/// (la luce) e un legno che scurisce verso il basso.
struct Plank: View {
    let theme: ShelfTheme

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(theme.plankTop)
                .frame(height: 4)
            Rectangle()
                .fill(LinearGradient(colors: theme.plankFront, startPoint: .top, endPoint: .bottom))
        }
        .accessibilityHidden(true)
    }
}

/// Copertina disegnata quando manca l'immagine: colore pastello scelto in
/// base alla posizione nel catalogo (libri vicini hanno colori diversi, e lo
/// stesso libro ha sempre lo stesso colore), titolo con grazie al centro
/// e autore in basso, con un'ombra leggera sul dorso.
struct DrawnCover: View {
    let title: String
    let authors: String?
    /// Posizione del libro nel catalogo; `nil` se non c'è più.
    let colorIndex: Int?
    let height: CGFloat

    /// Fondo pastello e testo scuro dello stesso tono: contrasto almeno 7:1.
    private static let palettes: [(background: UInt32, text: UInt32)] = [
        (0xA9C1A1, 0x1F3A1C), // salvia
        (0xEC907A, 0x4A160C), // corallo
        (0x9FBFD9, 0x14304A), // azzurro
        (0xE6C47E, 0x3D2A06), // senape
        (0xBCAED3, 0x2A1C42), // lavanda
    ]

    private var palette: (background: UInt32, text: UInt32) {
        // Senza posizione usa il titolo (hashValue cambia a ogni avvio, quindi
        // serve un calcolo stabile).
        let seed = colorIndex ?? title.unicodeScalars.reduce(5381) { ($0 &* 33) &+ Int($1.value) }
        return Self.palettes[abs(seed % Self.palettes.count)]
    }

    /// Dimensione del titolo: parte dal 13% dell'altezza e scende finché la
    /// parola più lunga sta su una riga. SwiftUI da solo la spezzerebbe
    /// ("Prejudic-e"), perché `minimumScaleFactor` guarda solo l'altezza.
    private var titleSize: CGFloat {
        let size = height * 0.13
        // Larghezza della copertina meno i margini, con un po' di tolleranza.
        let available = (height * 0.66 - 16) * 0.95
        let font: UIFont = if let name = AppFont.current.fontName(weight: .regular, style: nil),
                              let custom = UIFont(name: name, size: size) {
            custom
        } else {
            UIFont(descriptor: UIFont.systemFont(ofSize: size).fontDescriptor.withDesign(.serif)
                   ?? UIFont.systemFont(ofSize: size).fontDescriptor, size: size)
        }
        let widest = title.split(whereSeparator: \.isWhitespace)
            .map { (String($0) as NSString).size(withAttributes: [.font: font]).width }
            .max() ?? 0
        return widest > available ? size * available / widest : size
    }

    var body: some View {
        ZStack {
            Color(hex: palette.background)
            // Dorso: una sfumatura scura sul lato sinistro.
            LinearGradient(
                colors: [.black.opacity(0.18), .clear],
                startPoint: .leading,
                endPoint: .init(x: 0.12, y: 0.5)
            )
            VStack(spacing: 4) {
                Spacer(minLength: 0)
                Text(title)
                    .appFont(size: titleSize, weight: .regular, design: .serif)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                if let authors {
                    Text(authors)
                        .appFont(size: height * 0.07)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(Color(hex: palette.text))
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
        }
    }
}

/// Colori degli scaffali: scheda, legno della mensola e alto contrasto.
struct ShelfTheme {
    let card: Color
    let plankTop: Color
    let plankFront: [Color]
    let isHighContrast: Bool

    init(colorScheme: ColorScheme, contrast: ColorSchemeContrast) {
        isHighContrast = contrast == .increased
        card = Color(.secondarySystemGroupedBackground)
        if colorScheme == .dark {
            plankTop = Color(hex: 0xA97A4C)
            plankFront = [Color(hex: 0x8A5E36), Color(hex: 0x5E3D20)]
        } else {
            plankTop = Color(hex: 0xEBC08E)
            plankFront = [Color(hex: 0xD49A5E), Color(hex: 0xA86F3D)]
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

    /// Fondo della libreria: grigio caldo chiaro, nero in modalità scura.
    static let libraryBackground = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemGroupedBackground
            : UIColor(red: 0.949, green: 0.945, blue: 0.933, alpha: 1)
    })
}
