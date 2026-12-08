// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

@main
enum MapperTests {
    private static var checks = 0
    private static var failures: [String] = []

    static func main() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("mapper-tests-\(UUID().uuidString)")
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }

        // Simulate different account names, spaces, non-ASCII names and a new
        // client cache version. No path in the preset belongs to its author.
        for user in ["alice", "New User", "测试用户"] {
            let home = root.appendingPathComponent(user)
            let locator = MappingApplicationLocator(home: home, applications: root.appendingPathComponent("Applications"))
            expect(locator.resolve(MappingDefaults.turboX) == nil, "missing cache is harmless for \(user)")
            let old = try makeApp(locator.turboXCache.appendingPathComponent("v12.9.zip-cache/Exceed.app"),
                                  id: MappingDefaults.turboX, version: "12.9")
            let newest = try makeApp(locator.turboXCache.appendingPathComponent("v12.10.zip-cache/Exceed.app"),
                                     id: MappingDefaults.turboX, version: "12.10")
            _ = try makeApp(locator.turboXCache.appendingPathComponent("v99.zip-cache/Exceed.app"),
                            id: MappingDefaults.turboX + ".Other", version: "99")
            let discovered = locator.resolve(MappingDefaults.turboX)
            expect(sameLocation(discovered, newest), "numeric newest version for \(user): got \(discovered?.path ?? "nil"), expected \(newest.path)")
            expect(locator.resolve(MappingDefaults.turboX, runningURL: old) == old, "running version takes priority")
            expect(sameLocation(locator.resolve(MappingDefaults.turboX, savedPath: "/Users/someone-else/Exceed.app"), newest),
                   "old absolute username cannot override current cache")
            let portable = locator.portablePath(newest)
            expect(portable.hasPrefix("~/.etxc-webcache/"), "saved home path is portable")
            expect(locator.expand(portable).path == newest.path, "portable path expands under this account")
            let otherHome = MappingApplicationLocator(home: root.appendingPathComponent(user + "-other"))
            expect(otherHome.resolve(MappingDefaults.turboX, registeredURL: newest) == nil,
                   "Launch Services entries from another account are ignored")
        }

        let locator = MappingApplicationLocator(home: root, applications: root.appendingPathComponent("Applications"))
        let cloud = try makeApp(locator.applications.appendingPathComponent(
            "七星阵.app/Contents/Frameworks/QXZ Core Services.app/Contents/MacOS/stream_viewer.app"),
            id: MappingDefaults.cloudDesktop, version: "1")
        expect(locator.resolve(MappingDefaults.cloudDesktop)?.path == cloud.path, "resolve nested cloud viewer")
        let custom = try makeApp(root.appendingPathComponent("Custom.app"), id: "org.example.custom", version: "1")
        expect(locator.resolve("org.example.custom", savedPath: "~/Custom.app")?.path == custom.path, "resolve custom portable application")
        expect(locator.resolve("org.example.wrong", savedPath: custom.path) == nil, "wrong bundle identity is rejected")

        let suite = "com.vorssaint.keyboard-mapper.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        MappingDefaults.register(in: defaults)
        let profiles = AppKeyboardMappingSupport.decode(defaults.data(forKey: MappingDefaults.profilesKey))
        expect(profiles.map(\.id) == MappingDefaults.builtInIDs && defaults.bool(forKey: MappingDefaults.enabledKey),
               "first launch seeds both enabled profiles")
        expect(profiles.allSatisfy { $0.activeMappings == [.control: .command, .command: .control, .function: .control] },
               "both presets perform simultaneous swaps and map Fn to Control")
        defaults.set(false, forKey: MappingDefaults.enabledKey)
        defaults.set(AppKeyboardMappingSupport.encode([]), forKey: MappingDefaults.profilesKey)
        MappingDefaults.register(in: defaults)
        expect(!defaults.bool(forKey: MappingDefaults.enabledKey)
            && AppKeyboardMappingSupport.decode(defaults.data(forKey: MappingDefaults.profilesKey)).isEmpty,
               "relaunch preserves disabled state and removed profiles")

        defaults.removeObject(forKey: "presetRevision")
        var oldProfile = AppKeyboardMappingProfile(bundleIdentifier: MappingDefaults.turboX, isEnabled: false)
        oldProfile.swapControlAndCommand()
        defaults.set(AppKeyboardMappingSupport.encode([oldProfile]), forKey: MappingDefaults.profilesKey)
        MappingDefaults.register(in: defaults)
        var upgraded = AppKeyboardMappingSupport.decode(defaults.data(forKey: MappingDefaults.profilesKey))
        expect(upgraded.count == 1 && !upgraded[0].isEnabled && upgraded[0].rules.last?.source == .function,
               "Fn upgrade preserves app off state and removed apps")
        upgraded[0].rules.removeAll { $0.source == .function }
        defaults.set(AppKeyboardMappingSupport.encode(upgraded), forKey: MappingDefaults.profilesKey)
        MappingDefaults.register(in: defaults)
        expect(AppKeyboardMappingSupport.decode(defaults.data(forKey: MappingDefaults.profilesKey))[0].rules.count == 2,
               "removing Fn after upgrade is respected on relaunch")

        let swap = profiles[0].activeMappings
        let output = AppKeyboardMappingSupport.modifierOutput(for: MappingDefaults.turboX)
        expect(AppKeyboardMappingSupport.flags(CGEventFlags(rawValue: 0x100110), mappings: swap, output: output).rawValue == 0x40101,
               "observed system Fn-as-Command becomes native left Control for TurboX")
        expect(AppKeyboardMappingSupport.modifierKeyCode(54, mappings: swap, output: output) == 59,
               "TurboX modifier events use left Control")
        expect(AppKeyboardMappingSupport.flags(CGEventFlags(rawValue: 0x100), mappings: swap, output: output).rawValue == 0x100,
               "modifier release clears mapped flags")
        let cloudOutput = AppKeyboardMappingSupport.modifierOutput(for: MappingDefaults.cloudDesktop)
        expect(AppKeyboardMappingSupport.modifierKeyCode(54, mappings: swap, output: cloudOutput) == 62,
               "cloud viewer retains the original side policy")
        expect(AppKeyboardMappingSupport.profile(for: "org.example.unconfigured", in: profiles) == nil,
               "unconfigured apps are untouched")
        var state = AppKeyboardMappingState()
        expect(state.keyDown(0, flags: [], isRepeat: false, mappings: [.a: .b]) == 11, "ordinary remap down")
        expect(state.cancel().map(\.target) == [11], "focus switch releases held mapped keys")
        expect(state.keyUp(0) == nil, "physical release after cancellation is swallowed")

        checkFunctionAndLeftModifiers()

        if failures.isEmpty { print("TESTS OK (\(checks) checks)") }
        else { failures.forEach { print("FAIL: \($0)") }; exit(1) }
    }

    private static func checkFunctionAndLeftModifiers() {
        let mappings = MappingDefaults.profiles[0].activeMappings
        let output = AppKeyboardMappingSupport.ModifierOutput.leftPrimaryModifiers
        for source in [AppKeyboardKey.control, .command, .option, .shift, .function] {
            for target in [AppKeyboardKey.control, .command] where source != target {
                for (code, side) in [(source.rawValue, source.leftFlag), (source.rightKeyCode, source.rightFlag)] {
                    let input = CGEventFlags(rawValue: source.flag.rawValue | side | 0x100)
                    let rule = [source: target]
                    let mapped = AppKeyboardMappingSupport.flags(input, mappings: rule, output: output,
                                                                 functionKeyDown: source == .function)
                    expect(mapped.rawValue == target.flag.rawValue | target.leftFlag | 0x100,
                           "every side of \(source) maps to left \(target)")
                    expect(AppKeyboardMappingSupport.modifierKeyCode(code, mappings: rule, output: output) == target.rawValue,
                           "flagsChanged names left \(target)")
                    let held = AppKeyboardMappingSupport.mappedModifierFlags(input, mappings: rule, output: output,
                                                                             functionKeyDown: source == .function)
                    let releases = AppKeyboardMappingSupport.modifierReleases(held)
                    expect(releases.count == 1 && releases[0].keyCode == target.rawValue && releases[0].flags.isEmpty,
                           "focus/quit cleanup releases left \(target)")
                }
            }
        }

        var function = AppKeyboardFunctionState()
        for key in [AppKeyboardKey.left, .f1, .forwardDelete] {
            let input = CGEventFlags.maskSecondaryFn.union(.maskNumericPad)
            function.update(type: .keyDown, keyCode: key.rawValue, flags: input)
            expect(!function.isDown && AppKeyboardMappingSupport.flags(input, mappings: mappings, output: output,
                                                                        functionKeyDown: function.isDown) == input,
                   "\(key) with system function flag never becomes Control")
            expect(AppKeyboardMappingSupport.mappedModifierFlags(input, mappings: mappings, output: output).isEmpty,
                   "function-row key does not leave a mapped modifier held")
        }
        function.update(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn)
        expect(function.isDown, "physical Fn press is tracked")
        let leftControl = CGEventFlags(rawValue: AppKeyboardKey.control.flag.rawValue | AppKeyboardKey.control.leftFlag)
        expect(AppKeyboardMappingSupport.flags(.maskSecondaryFn, mappings: mappings, output: output,
                                               functionKeyDown: function.isDown) == leftControl,
               "Fn modifier press, letter and mouse flags become left Control without Fn")
        function.update(type: .flagsChanged, keyCode: 63, flags: [])
        expect(!function.isDown && AppKeyboardMappingSupport.flags([], mappings: mappings, output: output,
                                                                   functionKeyDown: function.isDown).isEmpty,
               "Fn release leaves no Control or Fn flag")
        expect(AppKeyboardMappingRule(source: .function, target: .command).isValid
            && !AppKeyboardMappingRule(source: .command, target: .function).isValid,
               "Fn is a modifier source, never a software-generated Fn target")
        expect(AppKeyboardMappingSupport.flags(.maskSecondaryFn, mappings: [.command: .control], output: output,
                                               functionKeyDown: true) == .maskSecondaryFn,
               "unmapped physical Fn retains normal system behavior")
        let rightControl = CGEventFlags(rawValue: AppKeyboardKey.control.flag.rawValue | AppKeyboardKey.control.rightFlag)
        expect(AppKeyboardMappingSupport.flags(rightControl, mappings: [.command: .control], output: output) == rightControl,
               "left-output policy does not change unmapped physical right Control")
    }

    private static func expect(_ condition: Bool, _ message: String) {
        checks += 1
        if !condition { failures.append(message) }
    }

    private static func sameLocation(_ lhs: URL?, _ rhs: URL) -> Bool {
        // Directory enumeration may return /private/var while FileManager's
        // temporaryDirectory uses its /var alias on macOS.
        lhs?.resolvingSymlinksInPath().path == rhs.resolvingSymlinksInPath().path
    }

    @discardableResult
    private static func makeApp(_ url: URL, id: String, version: String) throws -> URL {
        let contents = url.appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: [
            "CFBundleIdentifier": id, "CFBundleShortVersionString": version, "CFBundlePackageType": "APPL",
        ], format: .xml, options: 0)
        try data.write(to: contents.appendingPathComponent("Info.plist"))
        return url
    }
}
