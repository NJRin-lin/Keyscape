import SwiftUI

@main
struct PianoKeysApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 1080, minHeight: 760)
        }
        .windowResizability(.contentMinSize)
    }
}
