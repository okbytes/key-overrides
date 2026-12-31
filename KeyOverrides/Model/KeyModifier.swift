import Foundation

/// A modifier an overridden key can hold; the raw value is its left-side HID bit.
enum KeyModifier: UInt8, CaseIterable, Sendable {
    // Declared in macOS's ⌃⌥⇧⌘ order, which is the order the switches show.
    case control = 0x01
    case option = 0x04
    case shift = 0x02
    case command = 0x08

    var glyph: String {
        switch self {
        case .control: "⌃"
        case .option: "⌥"
        case .shift: "⇧"
        case .command: "⌘"
        }
    }

    var name: String {
        switch self {
        case .control: "Control"
        case .option: "Option"
        case .shift: "Shift"
        case .command: "Command"
        }
    }
}
