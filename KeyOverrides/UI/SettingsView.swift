import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @State private var launchStatus = LaunchAtLogin.status
    @State private var launchError: String?

    var body: some View {
        @Bindable var model = AppModel.shared
        Form {
            Section {
                LabeledContent {
                    ModifierToggles(key: "Caps Lock", modifiers: $model.overrides.capsLock)
                } label: {
                    Text("Caps Lock")
                    if model.overrides.capsLock != 0 {
                        Text("Tap for Escape. Hold with H J K L for ← ↓ ↑ →.")
                    }
                }
                LabeledContent("Right Command") {
                    ModifierToggles(key: "Right Command", modifiers: $model.overrides.rightCommand)
                }
                LabeledContent("Right Option") {
                    ModifierToggles(key: "Right Option", modifiers: $model.overrides.rightOption)
                }
                if let problem = model.remap.status.problem {
                    ProblemRow(problem: problem)
                }
            } footer: {
                Text("Applies to the built-in keyboard only.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                Toggle("Launch at login", isOn: launchAtLogin)
                launchDetail
                Toggle(isOn: $model.showInMenuBar) {
                    Text("Show in menu bar")
                    if !model.showInMenuBar {
                        Text("Open Key Overrides again to get back to Settings.")
                    }
                }
            } footer: {
                Text(Self.versionLabel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) {
            _ in
            launchStatus = LaunchAtLogin.status
        }
    }

    @ViewBuilder private var launchDetail: some View {
        if launchStatus == .requiresApproval {
            LabeledContent("Approval needed") {
                Button("Open Login Items…", action: SMAppService.openSystemSettingsLoginItems)
            }
        } else if let launchError {
            Text(launchError)
                .font(.callout)
                .foregroundStyle(.red)
        }
    }

    private var launchAtLogin: Binding<Bool> {
        Binding {
            launchStatus == .enabled
        } set: { enabled in
            do {
                try LaunchAtLogin.set(enabled)
                launchError = nil
            } catch {
                launchError = error.localizedDescription
            }
            launchStatus = LaunchAtLogin.status
        }
    }

    private static var versionLabel: String {
        let info = Bundle.main.infoDictionary
        let value = { (key: String) in info?[key] as? String ?? "" }
        return
            "\(value("CFBundleDisplayName")) \(value("CFBundleShortVersionString")) (\(value("CFBundleVersion")))"
    }
}

/// The modifiers a key holds, one switch each; with none on, it is the key macOS knows.
private struct ModifierToggles: View {
    let key: String
    @Binding var modifiers: UInt8

    var body: some View {
        HStack(spacing: 6) {
            ForEach(KeyModifier.allCases, id: \.self) { modifier in
                Toggle(isOn: isHeld(modifier)) {
                    Text(modifier.glyph).frame(width: 20)
                }
                .help(modifier.name)
                .accessibilityLabel("\(key) holds \(modifier.name)")
            }
        }
        .toggleStyle(.button)
    }

    private func isHeld(_ modifier: KeyModifier) -> Binding<Bool> {
        Binding {
            modifiers & modifier.rawValue != 0
        } set: { isOn in
            if isOn { modifiers |= modifier.rawValue } else { modifiers &= ~modifier.rawValue }
        }
    }
}

private struct ProblemRow: View {
    let problem: KeyRemapProblem

    var body: some View {
        LabeledContent {
            if let fix = problem.fix {
                Button(fix.title, action: fix.run)
            }
        } label: {
            Label(problem.message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)
        }
    }
}
