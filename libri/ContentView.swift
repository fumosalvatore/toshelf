import SwiftData
import SwiftUI

/// Schermata principale: la libreria a scaffali.
struct ContentView: View {
    var body: some View {
        BookcaseView()
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.container)
}
