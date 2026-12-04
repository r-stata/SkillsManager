import SwiftUI
import AppKit

@main
struct SkillsManagerApp: App {
    @StateObject private var settings = SettingsStore()
    @StateObject private var library = SkillLibrary()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(library)
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandGroup(replacing: .appInfo) {
                Button("About Skills Manager") {
                    let alert = NSAlert()
                    alert.messageText = "Skills Manager"
                    alert.informativeText = "Version 1.0.0\nDeveloper: 微信公众号 RStata"
                    alert.addButton(withTitle: "好")
                    alert.runModal()
                }
            }
        }
    }
}
