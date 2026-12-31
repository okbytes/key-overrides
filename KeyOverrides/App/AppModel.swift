import Foundation

@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    let remap = KeyRemapManager()
    @ObservationIgnored let settingsWindow = SettingsWindowController()
    @ObservationIgnored private let defaults = UserDefaults.standard

    private enum Key {
        static let capsLock = "capsLockOverride"
        static let rightCommand = "rightCommandOverride"
        static let rightOption = "rightOptionOverride"
        static let showInMenuBar = "showInMenuBar"
    }

    var overrides: KeyOverrides {
        didSet {
            defaults.set(Int(overrides.capsLock), forKey: Key.capsLock)
            defaults.set(Int(overrides.rightCommand), forKey: Key.rightCommand)
            defaults.set(Int(overrides.rightOption), forKey: Key.rightOption)
            remap.update(overrides)
        }
    }

    /// The icon's visibility; dragging it out of the menu bar turns this off too.
    var showInMenuBar: Bool {
        didSet { defaults.set(showInMenuBar, forKey: Key.showInMenuBar) }
    }

    private init() {
        // Masked to the four left-side bits a switch can set, whatever the stored number is.
        let defaults = defaults
        func stored(_ key: String) -> UInt8 { UInt8(defaults.integer(forKey: key) & 0x0F) }
        overrides = KeyOverrides(
            capsLock: stored(Key.capsLock), rightCommand: stored(Key.rightCommand),
            rightOption: stored(Key.rightOption))
        showInMenuBar = defaults.object(forKey: Key.showInMenuBar) as? Bool ?? true
    }

    func start() {
        remap.start(overrides)
        // With nothing overridden the app does nothing, so a launch can only be to set it up.
        if overrides == KeyOverrides() { settingsWindow.show() }
    }
}
