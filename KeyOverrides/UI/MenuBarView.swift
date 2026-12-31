import AppKit
import SwiftUI

struct MenuBarLabel: View {
    private var status: KeyRemapManager.Status { AppModel.shared.remap.status }

    var body: some View {
        Image(systemName: symbol)
            .accessibilityLabel("Key Overrides")
    }

    private var symbol: String {
        if status.problem != nil { return "exclamationmark.triangle" }
        return status == .active ? "keyboard.fill" : "keyboard"
    }
}

struct MenuBarMenu: View {
    private var status: KeyRemapManager.Status { AppModel.shared.remap.status }

    var body: some View {
        Text(status.problem?.message ?? summary)
        if let fix = status.problem?.fix {
            Button(fix.title, action: fix.run)
        }
        Divider()
        Button("Settings…") { AppModel.shared.settingsWindow.show() }
            .keyboardShortcut(",")
        Button("Quit") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var summary: String {
        switch status {
        case .off: "No keys overridden"
        case .active: "Key overrides are on"
        default: "Starting…"
        }
    }
}
