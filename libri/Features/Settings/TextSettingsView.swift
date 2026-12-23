import SwiftUI

/// Impostazioni: scelta del font, privacy e crediti.
///
/// L'anteprima mostra le lettere che si confondono più spesso, così si vede
/// subito la differenza prima di cambiare.
struct TextSettingsView: View {
    /// La stessa pagina va indicata in App Store Connect.
    private static let privacyPolicyURL = URL(string: "https://fumosalvatore.github.io/toshelf/privacy")!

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

                Section {
                    Link(destination: Self.privacyPolicyURL) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                            .appFont(.body)
                    }
                    .accessibilityHint("Opens in the browser")
                } header: {
                    Text("Privacy")
                        .appFont(.footnote)
                } footer: {
                    Text("Your library stays on this iPhone. When you search, the text you type is sent to Apple.")
                        .appFont(.footnote)
                }

                Section {
                    ForEach(FontCredit.all) { credit in
                        Link(destination: credit.url) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(credit.name)
                                    .appFont(.body, weight: .semibold)
                                Text(credit.details)
                                    .appFont(.subheadline)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .accessibilityHint("Opens in the browser")
                    }
                } header: {
                    Text("Font credits")
                        .appFont(.footnote)
                }
            }
            .navigationTitle("Settings")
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

/// Autore e licenza di un font incluso nell'app.
private struct FontCredit: Identifiable {
    let name: String
    let details: String
    let url: URL

    var id: String { name }

    static let all = [
        FontCredit(
            name: "Atkinson Hyperlegible",
            details: "© 2020 Braille Institute of America. SIL Open Font License 1.1.",
            url: URL(string: "https://www.brailleinstitute.org/freefont/")!
        ),
        FontCredit(
            name: "Lexend",
            details: "© 2018 The Lexend Project Authors. SIL Open Font License 1.1.",
            url: URL(string: "https://www.lexend.com")!
        ),
        FontCredit(
            name: "OpenDyslexic",
            details: "By Abelardo Gonzalez, based on Bitstream Vera © Bitstream. Creative Commons Attribution 3.0.",
            url: URL(string: "https://opendyslexic.org")!
        ),
    ]
}

#Preview {
    TextSettingsView()
}
