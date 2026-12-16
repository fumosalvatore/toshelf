import CoreText
import SwiftUI
import UIKit

/// Il font dell'app, scelto in Text Settings e salvato in `UserDefaults`.
/// Con qualunque font il testo segue Dynamic Type.
enum AppFont: String, CaseIterable, Identifiable {
    case system
    case atkinson
    case lexend
    case openDyslexic
static let storageKey = "appFont"

    var id: Self { self }

    var title: String {
        switch self {
        case .system: "System"
        case .atkinson: "Atkinson Hyperlegible"
        case .lexend: "Lexend"
        case .openDyslexic: "OpenDyslexic"
        }
    }

    var summary: String {
        switch self {
        case .system: "The standard iPhone typeface."
        case .atkinson: "Designed by the Braille Institute for readers with low vision."
        case .lexend: "Wide, evenly spaced letters that make reading more fluent."
        case .openDyslexic: "Heavy letter bottoms help readers with dyslexia keep letters from flipping or swapping."
        }
    }

    /// Nomi PostScript del Regular e del Bold, uguali ai nomi dei file in
    /// Resources/Fonts. `nil` per il font di sistema.
    private var faces: (regular: String, bold: String)? {
        switch self {
        case .system: nil
        case .atkinson: ("AtkinsonHyperlegible-Regular", "AtkinsonHyperlegible-Bold")
        case .lexend: ("Lexend-Regular", "Lexend-Bold")
        case .openDyslexic: ("OpenDyslexic-Regular", "OpenDyslexic-Bold")
        }
    }

    /// La scelta salvata, per chi legge fuori da SwiftUI (l'avvio dell'app).
    static var current: AppFont {
        UserDefaults.standard.string(forKey: storageKey).flatMap(AppFont.init(rawValue:)) ?? .system
    }

    /// Carica i font inclusi nell'app. Va chiamata una volta all'avvio:
    /// così non serve la voce "Fonts provided by application" in Info.plist.
    static func registerFonts() {
        for name in allCases.compactMap(\.faces).flatMap({ [$0.regular, $0.bold] }) {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf")
                    ?? Bundle.main.url(forResource: name, withExtension: "otf") else {
                assertionFailure("Font \(name) non trovato nel bundle")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// I titoli della barra di navigazione sono di UIKit e non leggono il
    /// `.font` di SwiftUI: li impostiamo con l'aspetto globale della barra.
    /// Vale per le barre create da qui in poi (la libreria la ricrea).
    static func applyToNavigationBars(_ font: AppFont) {
        let bar = UINavigationBar.appearance()
        guard let bold = font.faces?.bold,
              let large = UIFont(name: bold, size: 34),
              let inline = UIFont(name: bold, size: 17) else {
            bar.largeTitleTextAttributes = nil
            bar.titleTextAttributes = nil
            return
        }
        bar.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large)]
        bar.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: inline)]
    }

    /// Dimensione di ogni stile di testo con la grandezza standard ("Large").
    /// Da qui `Font.custom(_:size:relativeTo:)` scala come il font di sistema.
    static func baseSize(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        default: 17
        }
    }

    /// I font inclusi hanno solo Regular e Bold: dal semibold in su si usa il
    /// Bold. Il `headline` di sistema è già in semibold. `nil` per il sistema.
    func fontName(weight: Font.Weight?, style: Font.TextStyle?) -> String? {
        guard let faces else { return nil }
        let heavy: [Font.Weight] = [.semibold, .bold, .heavy, .black]
        if let weight { return heavy.contains(weight) ? faces.bold : faces.regular }
        return style == .headline ? faces.bold : faces.regular
    }
}

/// Applica il font scelto dall'utente. Si aggiorna da solo quando la
/// preferenza cambia, perché legge `@AppStorage`.
private struct AppFontModifier: ViewModifier {
    @AppStorage(AppFont.storageKey) private var appFont: AppFont = .system

    /// Stile dinamico (segue Dynamic Type) oppure `nil` per una misura fissa.
    let style: Font.TextStyle?
    let size: CGFloat?
    let weight: Font.Weight?
    let design: Font.Design?

    func body(content: Content) -> some View {
        content.font(font)
    }

    private var font: Font {
        if let name = appFont.fontName(weight: weight, style: style) {
            if let style {
                return .custom(name, size: size ?? AppFont.baseSize(for: style), relativeTo: style)
            }
            return .custom(name, fixedSize: size ?? 17)
        }
        if let style {
            return .system(style, design: design, weight: weight)
        }
        return .system(size: size ?? 17, weight: weight, design: design)
    }
}

extension View {
    /// Al posto di `.font(.headline)`: `.appFont(.headline)`.
    func appFont(_ style: Font.TextStyle, weight: Font.Weight? = nil, design: Font.Design? = nil) -> some View {
        modifier(AppFontModifier(style: style, size: nil, weight: weight, design: design))
    }
    func appFont(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> some View {
        modifier(AppFontModifier(style: nil, size: size, weight: weight, design: design))
    }
}
