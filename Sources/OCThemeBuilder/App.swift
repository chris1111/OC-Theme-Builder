import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct OCThemeBuilderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings: SettingsModel
    @StateObject private var preview: PreviewModel

    init() {
        let s = SettingsModel()
        _settings = StateObject(wrappedValue: s)
        _preview = StateObject(wrappedValue: PreviewModel(settings: s))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(preview)
        }
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
