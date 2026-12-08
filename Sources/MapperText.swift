// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

enum MapperText {
    static let locales = ["en-US", "pt-BR", "tr", "ru", "es", "sk", "de", "fr", "it", "ja", "ko", "uk", "zh-Hans", "zh-TW", "zh-HK"]
    static let language = Bundle.preferredLocalizations(from: locales).first ?? "en-US"
    static let mapping = AppKeyboardMappingStrings.localized(language)

    static func extra(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Mapper")
    }
}

extension AppKeyboardKey {
    var displayName: String {
        switch self {
        case .control: return "⌃ Control"
        case .command: return "⌘ Command"
        case .option: return "⌥ Option"
        case .shift: return "⇧ Shift"
        case .function: return "Fn / 🌐"
        case .zero: return "0"
        case .one: return "1"
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .minus: return "−"
        case .equal: return "="
        case .leftBracket: return "["
        case .rightBracket: return "]"
        case .semicolon: return ";"
        case .quote: return "'"
        case .comma: return ","
        case .period: return "."
        case .slash: return "/"
        case .backslash: return "\\"
        case .grave: return "`"
        case .isoSection: return "§"
        case .escape: return "⎋"
        case .tab: return "⇥"
        case .space: return "␣"
        case .return: return "↩"
        case .delete: return "⌫"
        case .forwardDelete: return "⌦"
        case .left: return "←"
        case .right: return "→"
        case .up: return "↑"
        case .down: return "↓"
        case .home: return "↖"
        case .end: return "↘"
        case .pageUp: return "⇞"
        case .pageDown: return "⇟"
        default: return String(describing: self).uppercased()
        }
    }

    var targetDisplayName: String {
        switch self {
        case .control: return "⌃ " + MapperText.extra("leftControl")
        case .command: return "⌘ " + MapperText.extra("leftCommand")
        default: return displayName
        }
    }
}
