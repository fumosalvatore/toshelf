import SwiftUI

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
