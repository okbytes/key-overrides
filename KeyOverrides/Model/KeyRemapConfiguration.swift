import Foundation

/// What the helper applies to the built-in keyboard. Crosses XPC, so it stays plain data.
struct KeyRemapConfiguration: Codable, Equatable, Sendable {
    /// One physical key that holds a set of modifiers down instead of acting as itself.
    struct Binding: Codable, Equatable, Sendable {
        /// The key's keyboard-page usage.
        var usage: UInt16
        /// HID modifier bits, Left Control at bit 0 through Right Command at bit 7.
        var modifiers: UInt8
    }

    var bindings: [Binding] = []
    /// What Caps Lock holds once it is no tap; nil leaves the key as macOS has it.
    var capsLockModifiers: UInt8?
    /// macOS's "Use F1, F2, etc. keys as standard function keys": flips the top row's fn layer.
    var functionKeysAreStandard = false

    static let off = KeyRemapConfiguration()

    var isOff: Bool { bindings.isEmpty && capsLockModifiers == nil }

    func modifiers(for usage: UInt16) -> UInt8? {
        bindings.first { $0.usage == usage }?.modifiers
    }
}
