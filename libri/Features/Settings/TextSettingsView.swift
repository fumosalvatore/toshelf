import SwiftUI

/// Impostazioni del testo: per ora la scelta del font.
///
/// L'anteprima mostra le lettere che si confondono più spesso, così si vede
/// subito la differenza prima di cambiare.
struct TextSettingsView: View {
    @AppStorage(AppFont.storageKey) private var appFont: AppFont = .system
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // Elenco con la spunta sulla scelta: VoiceOver legge "Selected".
                    Picker("Typeface", selection: appFontBinding) {
                        ForEach(AppFont.allCases) { font in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(font.title)
                                    .appFont(.body, weight: .semibold)
                                Text(font.summary)
                                    .appFont(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .tag(font)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Typeface")
                        .appFont(.footnote)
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
    private var appFontBinding: Binding<AppFont> {
        Binding(
            get: { appFont },
            set: { newValue in
                AppFont.applyToNavigationBars(newValue)
                appFont = newValue
                // Il Picker annuncia già la scelta a VoiceOver: nessun annuncio in più.
                Haptics.tap()
            }
        )
    }
}

#Preview {
    TextSettingsView()
}
