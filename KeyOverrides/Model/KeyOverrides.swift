import Foundation

/// The modifiers each key holds, as HID bits; zero leaves the key as macOS has it.
struct KeyOverrides: Equatable, Sendable {
    var capsLock: UInt8 = 0
    var rightCommand: UInt8 = 0
    var rightOption: UInt8 = 0

    func configuration(functionKeysAreStandard: Bool) -> KeyRemapConfiguration {
        let keys: [(HIDUsage, UInt8)] = [(.rightCommand, rightCommand), (.rightOption, rightOption)]
        return KeyRemapConfiguration(
            bindings: keys.compactMap { key, modifiers in
                modifiers == 0 ? nil : .init(usage: key.usage, modifiers: modifiers)
            },
            capsLockModifiers: capsLock == 0 ? nil : capsLock,
            functionKeysAreStandard: functionKeysAreStandard)
    }
}
