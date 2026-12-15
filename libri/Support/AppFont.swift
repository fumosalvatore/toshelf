import CoreText
import SwiftUI
import UIKit

/// Il font dell'app: quello di sistema (SF Pro) oppure Atkinson Hyperlegible,
/// disegnato dal Braille Institute per chi vede poco. Le lettere che si
/// confondono facilmente (I l 1, O 0, b d p q) hanno forme ben distinte.
///
/// La scelta si salva in `UserDefaults` e si cambia in Text Settings.
/// In entrambi i casi il testo segue Dynamic Type.
enum AppFont {
    static let storageKey = "usesHyperlegibleFont"

    static let regularName = "AtkinsonHyperlegible-Regular"
    static let boldName = "AtkinsonHyperlegible-Bold"

    /// Carica i file .ttf inclusi nell'app. Va chiamata una volta all'avvio:
    /// così non serve la voce "Fonts provided by application" in Info.plist.
    static func registerFonts() {
        for name in [regularName, boldName] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                assertionFailure("Font \(name).ttf non trovato nel bundle")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// I titoli della barra di navigazione sono di UIKit e non leggono il
    /// `.font` di SwiftUI: li impostiamo con l'aspetto globale della barra.
    /// Vale per le barre create da qui in poi (la libreria la ricrea).
    static func applyToNavigationBars(_ hyperlegible: Bool) {
        let bar = UINavigationBar.appearance()
        guard hyperlegible,
              let large = UIFont(name: boldName, size: 34),
              let inline = UIFont(name: boldName, size: 17) else {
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

    /// Atkinson Hyperlegible ha solo Regular e Bold: dal semibold in su si
    /// usa il Bold. Il `headline` di sistema è già in semibold.
    static func fontName(weight: Font.Weight?, style: Font.TextStyle?) -> String {
        let heavy: [Font.Weight] = [.semibold, .bold, .heavy, .black]
        if let weight { return heavy.contains(weight) ? boldName : regularName }
        return style == .headline ? boldName : regularName
    }
}

/// Applica il font scelto dall'utente. Si aggiorna da solo quando la
/// preferenza cambia, perché legge `@AppStorage`.
private struct AppFontModifier: ViewModifier {
    @AppStorage(AppFont.storageKey) private var hyperlegible = false

    /// Stile dinamico (segue Dynamic Type) oppure `nil` per una misura fissa.
    let style: Font.TextStyle?
    let size: CGFloat?
    let weight: Font.Weight?
    let design: Font.Design?

    func body(content: Content) -> some View {
        content.font(font)
    }

    private var font: Font {
        if hyperlegible {
            let name = AppFont.fontName(weight: weight, style: style)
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

    /// Al posto di `.font(.system(size:))`. La misura arriva già scalata
    /// (es. da `@ScaledMetric`) o è legata al disegno, come sui dorsi.
    func appFont(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> some View {
        modifier(AppFontModifier(style: nil, size: size, weight: weight, design: design))
    }
}
