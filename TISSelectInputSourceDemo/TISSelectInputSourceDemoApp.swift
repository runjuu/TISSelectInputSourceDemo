import SwiftUI

@main
struct TISSelectInputSourceDemoApp: App {
    @StateObject private var manager = InputSourceManager()

    var body: some Scene {
        WindowGroup {
            ContentView(manager: manager)
        }
    }
}
