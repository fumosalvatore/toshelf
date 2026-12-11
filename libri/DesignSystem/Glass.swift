import SwiftUI

/// Liquid Glass con ripiego per iOS 17–25.
///
/// Da iOS 26 i controlli usano il vetro di sistema, che rispetta da solo
/// "Riduci trasparenza" e "Aumenta contrasto" diventando più opaco. Sulle
/// versioni precedenti si usano gli stili `bordered` e un fondo pieno.
extension View {
    /// Pulsante di vetro. `prominent` lo riempie con il colore di tinta.
    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else if prominent {
            buttonStyle(.borderedProminent)
        } else {
            buttonStyle(.bordered)
        }
    }

    /// Vetro dietro una vista, con la forma indicata. `tint` colora il vetro;
    /// `fallback` è il fondo pieno usato prima di iOS 26.
    @ViewBuilder
    func glassBackground(
        in shape: some Shape,
        tint: Color? = nil,
        interactive: Bool = false,
        fallback: Color
    ) -> some View {
        if #available(iOS 26, *) {
            glassEffect(Glass.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            background(fallback, in: shape)
        }
    }
}
