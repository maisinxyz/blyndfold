import SwiftUI

@main
struct MyApp: App {
    @State private var model = Swift.Result { try SessionModel() }

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}
