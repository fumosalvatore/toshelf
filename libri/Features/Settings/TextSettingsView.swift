import SwiftUI

/// Impostazioni del testo: per ora la scelta del font.
///
/// L'anteprima mostra le lettere che si confondono più spesso, così si vede
/// subito la differenza prima di cambiare.
struct TextSettingsView: View {
    @AppStorage(AppFont.storageKey) private var hyperlegible = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: hyperlegibleBinding) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Atkinson Hyperlegible")
                                .appFont(.body, weight: .semibold)
                            Text("A typeface designed by the Braille Institute for readers with low vision.")
                                .appFont(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("Text keeps following the size you choose in Settings › Accessibility › Display & Text Size.")
                        .appFont(.footnote)
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Il1 O0 bdpq rn m")
                            .appFont(.largeTitle, weight: .bold)
                            // VoiceOver: una frase sensata invece di lettere sparse.
                            .accessibilityLabel("Sample of letters that are easy to confuse")
                        Text("The Name of the Rose · Umberto Eco")
                            .appFont(.headline)
                        Text("536 pages · ISBN 9780156001311")
                            .appFont(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text("Preview")
                        .appFont(.footnote)
                }
            }
            .navigationTitle("Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .appFont(.headline)
                }
            }
        }
    }

    /// Aggiorna anche la barra di navigazione (UIKit) prima di salvare la scelta.
    private var hyperlegibleBinding: Binding<Bool> {
        Binding(
            get: { hyperlegible },
            set: { newValue in
                AppFont.applyToNavigationBars(newValue)
                hyperlegible = newValue
                // Il Toggle annuncia già "on/off" a VoiceOver: nessun annuncio in più.
                Haptics.tap()
            }
        )
    }
}

#Preview {
    TextSettingsView()
}
