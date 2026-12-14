import SwiftUI

@main
struct DriftlogApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Recent passages") {
                    Label("Harbor → Lighthouse, 6.2 nm", systemImage: "sailboat")
                    Label("Bay loop, 3.1 nm", systemImage: "wind")
                }
            }
            .navigationTitle("Driftlog")
            .tint(Color("Brand"))
        }
    }
}
