// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

@main
struct KeyboardMapperApp: App {
    @NSApplicationDelegateAdaptor(MapperDelegate.self) private var delegate
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    init() {
        if CommandLine.arguments.contains("--selftest") {
            let profiles = MappingDefaults.profiles
            let valid = profiles.count == 2 && profiles.allSatisfy {
                $0.activeMappings == [.command: .control, .control: .command, .function: .control]
            }
            print(valid ? "SELFTEST OK: two built-in Command / Control swaps with Fn mapping" : "SELFTEST FAILED")
            exit(valid ? 0 : 1)
        }
    }

    var body: some Scene {
        Window(MapperText.mapping.title, id: "settings") {
            MappingSettings(model: .shared, service: MappingModel.shared.service)
                .onAppear { MapperDelegate.prepareSettingsWindow() }
        }
        .defaultSize(width: 660, height: 700)
        .windowResizability(.contentMinSize)

        MenuBarExtra("Keyboard Mapper", systemImage: "keyboard", isInserted: $showMenuBarIcon) {
            MapperMenu(model: .shared, service: MappingModel.shared.service)
        }
    }
}

final class MapperDelegate: NSObject, NSApplicationDelegate {
    private static var settingsWindow: NSWindow?
    private static var startsInBackground = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let event = NSAppleEventManager.shared().currentAppleEvent
        let loginLaunch = event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        Self.startsInBackground = loginLaunch || CommandLine.arguments.contains("--background")
        MappingModel.shared.start()
        Self.prepareSettingsWindow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        Self.startsInBackground = false
        guard let window = Self.settingsWindow else { return true }
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        sender.activate(ignoringOtherApps: true)
        return false
    }

    static func prepareSettingsWindow() {
        // SwiftUI may attach its window after didFinishLaunching. Both entry
        // points converge here, and retaining the single window makes Finder
        // reopen work even with no Dock or menu bar icon.
        DispatchQueue.main.async {
            guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "settings" }) else { return }
            settingsWindow = window
            window.isReleasedWhenClosed = false
            if startsInBackground { window.orderOut(nil) }
        }
    }

    static func runInBackground() {
        settingsWindow?.orderOut(nil)
    }

    static func prepareForSettings() { startsInBackground = false }

    func applicationWillTerminate(_ notification: Notification) {
        MappingModel.shared.stop()
    }
}

private struct MapperMenu: View {
    @ObservedObject var model: MappingModel
    @ObservedObject var service: AppKeyboardMappingService
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Toggle(MapperText.mapping.enabled, isOn: $model.enabled)
        if model.enabled {
            Text(!model.accessibilityGranted ? MapperText.extra("permission")
                : service.isSecureInput ? MapperText.mapping.secureInput
                : service.isRunning ? MapperText.mapping.active : MapperText.mapping.failed)
        }
        Divider()
        Button(MapperText.extra("settings")) {
            MapperDelegate.prepareForSettings()
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")
        Divider()
        Button(MapperText.extra("quit")) { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
