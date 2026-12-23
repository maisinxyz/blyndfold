import SwiftUI

struct ContentView: View {
    // shortcut: stands in for the session's turn/lean hint (4.2), remove in module 5.
    @State private var sideways = Sideways.turn

    var body: some View {
        VStack(spacing: 24) {
            HeadView(sideways: sideways)
            Picker("Sideways drag", selection: $sideways) {
                Text("Turn").tag(Sideways.turn)
                Text("Lean").tag(Sideways.lean)
            }
            .pickerStyle(.segmented)
            .frame(width: 200)
            .accessibilityLabel("Sideways drag")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 10 / 255, green: 10 / 255, blue: 11 / 255))  // Background #0A0A0B (ui-spec 3.1)
        .preferredColorScheme(.dark)  // dark only (D-89)
    }
}
