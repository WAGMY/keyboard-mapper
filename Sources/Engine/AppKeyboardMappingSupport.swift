// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// Physical keys, independent of the current input source. Modifier choices
/// cover both sides. Outputs normally retain their side, with a narrow
/// compatibility policy for clients that cannot use a mapped right Control.
enum AppKeyboardKey: Int64, CaseIterable, Codable, Identifiable {
    case control = 59, command = 55, option = 58, shift = 56, function = 63
    case a = 0, b = 11, c = 8, d = 2, e = 14, f = 3, g = 5, h = 4
    case i = 34, j = 38, k = 40, l = 37, m = 46, n = 45, o = 31, p = 35
    case q = 12, r = 15, s = 1, t = 17, u = 32, v = 9, w = 13, x = 7, y = 16, z = 6
    case zero = 29, one = 18, two = 19, three = 20, four = 21
    case five = 23, six = 22, seven = 26, eight = 28, nine = 25
    case minus = 27, equal = 24, leftBracket = 33, rightBracket = 30
    case semicolon = 41, quote = 39, comma = 43, period = 47
    case slash = 44, backslash = 42, grave = 50, isoSection = 10
    case escape = 53, tab = 48, space = 49, `return` = 36, delete = 51, forwardDelete = 117
    case left = 123, right = 124, up = 126, down = 125
    case home = 115, end = 119, pageUp = 116, pageDown = 121
    case f1 = 122, f2 = 120, f3 = 99, f4 = 118, f5 = 96, f6 = 97
    case f7 = 98, f8 = 100, f9 = 101, f10 = 109, f11 = 103, f12 = 111

    var id: Int64 { rawValue }
    var isModifier: Bool { Self.modifiers.contains(self) }
    static let modifiers: [Self] = [.control, .command, .option, .shift, .function]
    // Fn can be a source, but software cannot reproduce every hardware Fn
    // action (media keys, Globe shortcuts) by setting an event flag.
    var canBeTarget: Bool { self != .function }

    var flag: CGEventFlags {
        switch self {
        case .control: return .maskControl
        case .command: return .maskCommand
        case .option: return .maskAlternate
        case .shift: return .maskShift
        case .function: return .maskSecondaryFn
        default: return []
        }
    }

    // NX_DEVICE*KEYMASK from IOKit/hidsystem/IOLLEvent.h.
    var leftFlag: UInt64 {
        switch self {
        case .control: return 0x0001
        case .command: return 0x0008
        case .option: return 0x0020
        case .shift: return 0x0002
        default: return 0
        }
    }

    var rightFlag: UInt64 {
        switch self {
        case .control: return 0x2000
        case .command: return 0x0010
        case .option: return 0x0040
        case .shift: return 0x0004
        default: return 0
        }
    }

    var rightKeyCode: Int64 {
        switch self {
        case .control: return 62
        case .command: return 54
        case .option: return 61
        case .shift: return 60
        default: return rawValue
        }
    }

    static func modifier(for keyCode: Int64) -> Self? {
        modifiers.first { $0.rawValue == keyCode || $0.rightKeyCode == keyCode }
    }
}

struct AppKeyboardMappingRule: Codable, Equatable, Identifiable {
    var id = UUID()
    var source: AppKeyboardKey
    var target: AppKeyboardKey
    var isEnabled = true

    var isValid: Bool { source != target && target.canBeTarget && source.isModifier == target.isModifier }
}

struct AppKeyboardMappingProfile: Codable, Equatable, Identifiable {
    var bundleIdentifier: String
    var isEnabled = true
    var rules: [AppKeyboardMappingRule] = []
    var id: String { bundleIdentifier }

    var activeMappings: [AppKeyboardKey: AppKeyboardKey] {
        guard isEnabled else { return [:] }
        var result: [AppKeyboardKey: AppKeyboardKey] = [:]
        for rule in rules where rule.isEnabled && rule.isValid && result[rule.source] == nil {
            result[rule.source] = rule.target
        }
        return result
    }

    /// Replaces only the two affected sources and leaves other rules intact.
    mutating func swapControlAndCommand() {
        rules.removeAll { $0.source == .control || $0.source == .command }
        rules.insert(contentsOf: [
            AppKeyboardMappingRule(source: .control, target: .command),
            AppKeyboardMappingRule(source: .command, target: .control),
        ], at: 0)
    }
}

enum AppKeyboardMappingSupport {
    private static let turboXClient = "com.OpenText.Exceed-TurboX-Client"

    enum ModifierOutput {
        case preserveSides, leftControl, leftPrimaryModifiers

        func usesLeftSide(source: AppKeyboardKey, target: AppKeyboardKey) -> Bool {
            guard source != target else { return false }
            if source == .function { return true }
            switch self {
            case .preserveSides: return false
            case .leftControl: return target == .control
            case .leftPrimaryModifiers: return target == .control || target == .command
            }
        }
    }

    /// In a TurboX 12.5.2 Windows session, the mapped right Control+V failed
    /// while native and mapped left Control+V pasted successfully. Fn remapped
    /// by macOS can arrive as right Command, so use left Control consistently
    /// for this client's mapped output. Unmapped keys retain their own side.
    static func modifierOutput(for bundleIdentifier: String?) -> ModifierOutput {
        bundleIdentifier == turboXClient ? .leftControl : .preserveSides
    }

    /// TurboX's installed app is only a launcher. The remote window belongs
    /// to a separate, versioned client in its download cache, with a different
    /// bundle ID. Match these verified identities, never an OpenText prefix
    /// or a process name. A client-specific profile, including an explicit
    /// off choice, always wins over the launcher's profile.
    static func profile(for bundleIdentifier: String?,
                        in profiles: [AppKeyboardMappingProfile]) -> AppKeyboardMappingProfile? {
        guard let bundleIdentifier else { return nil }
        if let exact = profiles.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            return exact
        }
        guard bundleIdentifier == turboXClient else { return nil }
        return profiles.first { $0.bundleIdentifier == "com.opentext.connectivity.etx.Client-Launcher-12.app" }
    }

    static func decode(_ data: Data?) -> [AppKeyboardMappingProfile] {
        guard let data,
              let profiles = try? JSONDecoder().decode([AppKeyboardMappingProfile].self, from: data)
        else { return [] }
        var apps = Set<String>()
        return profiles.compactMap { profile in
            guard !profile.bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  apps.insert(profile.bundleIdentifier).inserted else { return nil }
            var cleaned = profile
            var sources = Set<AppKeyboardKey>()
            var ids = Set<UUID>()
            cleaned.rules = profile.rules.filter {
                $0.isValid && sources.insert($0.source).inserted && ids.insert($0.id).inserted
            }
            return cleaned
        }
    }

    static func encode(_ profiles: [AppKeyboardMappingProfile]) -> Data? {
        try? JSONEncoder().encode(profiles)
    }

    /// Read the original snapshot for every source. In-place substitutions
    /// would turn Control ↔ Command into a chain and lose one of the keys.
    static func flags(_ flags: CGEventFlags,
                      mappings: [AppKeyboardKey: AppKeyboardKey],
                      output: ModifierOutput = .preserveSides,
                      functionKeyDown: Bool = false) -> CGEventFlags {
        guard mappings.keys.contains(where: \.isModifier) else { return flags }
        // Arrow and function-row events also carry maskSecondaryFn, even
        // without a physical Fn press. Only a flagsChanged for key 63 is
        // evidence of a held Fn; preserve the system flag on other events.
        let modifiers = AppKeyboardKey.modifiers.filter {
            $0 != .function || (functionKeyDown && mappings[.function] != nil)
        }
        var result = flags.rawValue
        for source in modifiers {
            result &= ~(source.flag.rawValue | source.leftFlag | source.rightFlag)
        }
        for source in modifiers where source == .function ? functionKeyDown : flags.contains(source.flag) {
            let target = mappings[source] ?? source
            result |= target.flag.rawValue
            if output.usesLeftSide(source: source, target: target) {
                result |= target.leftFlag
            } else {
                if flags.rawValue & source.leftFlag != 0 { result |= target.leftFlag }
                if flags.rawValue & source.rightFlag != 0 { result |= target.rightFlag }
            }
        }
        return CGEventFlags(rawValue: result)
    }

    static func modifierKeyCode(_ keyCode: Int64,
                                mappings: [AppKeyboardKey: AppKeyboardKey],
                                output: ModifierOutput = .preserveSides) -> Int64 {
        guard let source = AppKeyboardKey.modifier(for: keyCode),
              let target = mappings[source] else { return keyCode }
        if output.usesLeftSide(source: source, target: target) { return target.rawValue }
        return keyCode == source.rightKeyCode ? target.rightKeyCode : target.rawValue
    }

    /// Only the modifier contributions introduced by configured rules. The
    /// owner uses this snapshot to release the same left/right keys on stop.
    static func mappedModifierFlags(_ flags: CGEventFlags,
                                    mappings: [AppKeyboardKey: AppKeyboardKey],
                                    output: ModifierOutput = .preserveSides,
                                    functionKeyDown: Bool = false) -> CGEventFlags {
        let sourceMask = AppKeyboardKey.modifiers.reduce(UInt64(0)) { mask, source in
            guard mappings[source] != nil else { return mask }
            if source == .function && !functionKeyDown { return mask }
            return mask | source.flag.rawValue | source.leftFlag | source.rightFlag
        }
        return self.flags(CGEventFlags(rawValue: flags.rawValue & sourceMask), mappings: mappings,
                          output: output, functionKeyDown: functionKeyDown)
    }

    static func modifierReleases(_ flags: CGEventFlags) -> [(keyCode: Int64, flags: CGEventFlags)] {
        var remaining = flags.rawValue
        var releases: [(Int64, CGEventFlags)] = []
        for modifier in AppKeyboardKey.modifiers where flags.contains(modifier.flag) {
            let sides = [(modifier.rawValue, modifier.leftFlag), (modifier.rightKeyCode, modifier.rightFlag)]
                .filter { flags.rawValue & $0.1 != 0 }
            // Synthetic modifier events sometimes carry no device-side bits.
            for (keyCode, side) in sides.isEmpty ? [(modifier.rawValue, UInt64(0))] : sides {
                remaining &= ~side
                if remaining & (modifier.leftFlag | modifier.rightFlag) == 0 {
                    remaining &= ~modifier.flag.rawValue
                }
                releases.append((keyCode, CGEventFlags(rawValue: remaining)))
            }
        }
        return releases
    }
}

struct AppKeyboardFunctionState {
    private(set) var isDown = false

    mutating func update(type: CGEventType, keyCode: Int64, flags: CGEventFlags) {
        guard type == .flagsChanged, keyCode == AppKeyboardKey.function.rawValue else { return }
        isDown = flags.contains(.maskSecondaryFn)
    }
}

/// Pins a press to its initial mapping. Repeats and releases must agree even
/// if the preferences change while the key is down. On a focus change the
/// owner releases mapped keys to the previous app; their remaining physical
/// repeats/releases are swallowed until the next fresh press.
struct AppKeyboardMappingState {
    struct Press: Equatable {
        let source: Int64
        let target: Int64
        var flags: CGEventFlags
    }

    private var held: [Int64: Press] = [:]
    private var cancelled = Set<Int64>()

    mutating func keyDown(_ keyCode: Int64, flags: CGEventFlags, isRepeat: Bool,
                          mappings: [AppKeyboardKey: AppKeyboardKey]) -> Int64? {
        if cancelled.contains(keyCode) {
            guard !isRepeat else { return nil }
            cancelled.remove(keyCode)
        }
        if var press = held[keyCode] {
            press.flags = flags
            held[keyCode] = press
            return press.target
        }
        // A repeat without a down belongs to a press started before this tap.
        let target = isRepeat ? keyCode : (AppKeyboardKey(rawValue: keyCode)
            .flatMap { mappings[$0]?.rawValue } ?? keyCode)
        held[keyCode] = Press(source: keyCode, target: target, flags: flags)
        return target
    }

    mutating func keyUp(_ keyCode: Int64) -> Int64? {
        if cancelled.remove(keyCode) != nil { return nil }
        let target = held.removeValue(forKey: keyCode)?.target ?? keyCode
        return held.values.contains { $0.target == target } ? nil : target
    }

    mutating func cancel() -> [Press] {
        let releases = held.values.filter { $0.source != $0.target }
        cancelled.formUnion(releases.map(\.source))
        held.removeAll()
        var targets = Set<Int64>()
        return releases.sorted { $0.source < $1.source }.filter { targets.insert($0.target).inserted }
    }
}
