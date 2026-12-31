/// What still stands between an override and a working one, with the button that fixes it.
struct KeyRemapProblem {
    struct Fix {
        let title: String
        let run: @MainActor () -> Void
    }

    let message: String
    var fix: Fix?
}

extension KeyRemapManager.Status {
    @MainActor var problem: KeyRemapProblem? {
        let getDriver = KeyRemapProblem.Fix(title: "Get Driver…", run: KeyRemapManager.openDriverDownload)
        switch self {
        case .off, .starting, .active:
            return nil
        case .driverMissing:
            return .init(message: "Overrides need the Karabiner virtual keyboard driver.", fix: getDriver)
        case .driverUnsupported:
            return .init(message: "This version of the keyboard driver isn't supported.", fix: getDriver)
        case .helperUnreachable:
            return .init(message: "Can't reach the keyboard helper. It needs a build signed with a team ID.")
        case .noBuiltInKeyboard:
            return .init(message: "This Mac has no built-in keyboard to override.")
        case .keyboardInUse:
            return .init(message: "Another app, such as Karabiner-Elements, is holding the keyboard.")
        case .needsApproval:
            return .init(
                message: "Allow the keyboard helper to run.",
                fix: .init(title: "Open Login Items…", run: KeyRemapManager.openLoginItemsSettings))
        case .driverNotRunning:
            return .init(
                message: "The keyboard driver isn't running. Allow it under Driver Extensions.",
                fix: .init(title: "Open Login Items…", run: KeyRemapManager.openLoginItemsSettings))
        case .needsInputMonitoring:
            return .init(
                message: "Add the keyboard helper under Input Monitoring.",
                fix: .init(title: "Show Helper…", run: KeyRemapManager.showHelperInInputMonitoring))
        }
    }
}
