// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Combine

/// Main-run-loop event filter. No system-wide HID mapping is installed, so
/// quitting Keyboard Mapper also removes every mapping without a recovery helper.
final class AppKeyboardMappingService: ObservableObject {
    private let defaults: UserDefaults
    private let profilesKey: String
    private let enabledKey: String
    private let isAvailable: () -> Bool
    private let modifierOutput: (String?) -> AppKeyboardMappingSupport.ModifierOutput

    @Published private(set) var profiles: [AppKeyboardMappingProfile] = []
    @Published private(set) var isRunning = false
    @Published private(set) var isSecureInput = false

    private var eventTap: EventTap?
    private var activationObserver: NSObjectProtocol?
    private var frontmostPID: pid_t?
    private var frontmostBundleID: String?
    private var mappings: [AppKeyboardKey: AppKeyboardKey] = [:]
    private var state = AppKeyboardMappingState()
    private var functionState = AppKeyboardFunctionState()
    private var mappedModifierFlags: CGEventFlags = []
    private lazy var secureInputWatch = SecureInputWatch { [weak self] _ in
        self?.syncWithPreferences()
    }

    init(defaults: UserDefaults, profilesKey: String, enabledKey: String,
         isAvailable: @escaping () -> Bool = { true },
         modifierOutput: @escaping (String?) -> AppKeyboardMappingSupport.ModifierOutput = AppKeyboardMappingSupport.modifierOutput) {
        self.defaults = defaults
        self.profilesKey = profilesKey
        self.enabledKey = enabledKey
        self.isAvailable = isAvailable
        self.modifierOutput = modifierOutput
        profiles = AppKeyboardMappingSupport.decode(
            defaults.data(forKey: profilesKey))
        SessionActivity.shared.onChange { [weak self] _ in self?.syncWithPreferences() }
    }

    func save(_ profiles: [AppKeyboardMappingProfile]) {
        guard let data = AppKeyboardMappingSupport.encode(profiles) else { return }
        defaults.set(data, forKey: profilesKey)
        syncWithPreferences()
    }

    func syncWithPreferences() {
        let next = AppKeyboardMappingSupport.decode(
            defaults.data(forKey: profilesKey))
        if profiles != next { profiles = next }
        let wanted = isAvailable()
            && defaults.bool(forKey: enabledKey)
            && profiles.contains { !$0.activeMappings.isEmpty }
        isSecureInput = IsSecureEventInputEnabled()
        if wanted { secureInputWatch.start() } else { secureInputWatch.stop() }
        guard wanted, canRun else {
            stop()
            return
        }
        updateFrontmostApplication()
        mappings = activeMappings
        if let eventTap, eventTap.isActive { return }
        stop()
        updateFrontmostApplication()
        installTap()
    }

    private var canRun: Bool {
        AXIsProcessTrusted() && SessionActivity.shared.isActive && !IsSecureEventInputEnabled()
    }

    private var activeMappings: [AppKeyboardKey: AppKeyboardKey] {
        AppKeyboardMappingSupport.profile(for: frontmostBundleID, in: profiles)?.activeMappings ?? [:]
    }

    private func updateFrontmostApplication() {
        let app = NSWorkspace.shared.frontmostApplication
        if frontmostPID != app?.processIdentifier || frontmostBundleID != app?.bundleIdentifier {
            releaseHeldKeys()
            frontmostPID = app?.processIdentifier
            frontmostBundleID = app?.bundleIdentifier
        }
        mappings = activeMappings
    }

    private func installTap() {
        // Modifier flags also accompany clicks and scrolls. Mapping them keeps
        // Command-click and Control-click consistent with the held keyboard key.
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged,
            .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
            .otherMouseDown, .otherMouseUp, .leftMouseDragged, .rightMouseDragged,
            .otherMouseDragged, .mouseMoved, .scrollWheel]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        let tap = EventTap(
            mask: mask,
            onRearmRefused: { [weak self] tap in
                guard let self, self.eventTap === tap else { return }
                self.stop()
                self.syncWithPreferences()
            },
            handler: { [weak self] type, event in
                guard let self else { return Unmanaged.passUnretained(event) }
                return self.handle(type: type, event: event)
            },
            rearm: { [weak self] in
                guard let self else { return false }
                self.releaseHeldKeys()
                // The disabled interval may have lost Fn's release. Require
                // a fresh physical press rather than retaining a stuck Fn.
                self.functionState = AppKeyboardFunctionState()
                return self.canRun
                    && self.isAvailable()
                    && self.defaults.bool(forKey: self.enabledKey)
            })
        guard tap.install() else { return }
        eventTap = tap
        isRunning = true
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.updateFrontmostApplication() }
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        guard !OwnKeyEvent.isPosted(event), !IsSecureEventInputEnabled() else {
            return Unmanaged.passUnretained(event)
        }
        // An activation notice can be queued behind the first key of the new
        // app. Resolve that boundary before selecting a keyboard mapping.
        if type == .keyDown || type == .keyUp || type == .flagsChanged {
            updateFrontmostApplication()
        }
        let source = event.getIntegerValueField(.keyboardEventKeycode)
        functionState.update(type: type, keyCode: source, flags: event.flags)
        let output = modifierOutput(frontmostBundleID)
        let flags = AppKeyboardMappingSupport.flags(event.flags, mappings: mappings, output: output,
                                                    functionKeyDown: functionState.isDown)
        mappedModifierFlags = AppKeyboardMappingSupport.mappedModifierFlags(event.flags, mappings: mappings, output: output,
                                                                           functionKeyDown: functionState.isDown)
        let target: Int64?
        switch type {
        case .keyDown:
            target = state.keyDown(source, flags: flags,
                                   isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
                                   mappings: mappings)
        case .keyUp:
            target = state.keyUp(source)
        case .flagsChanged:
            target = AppKeyboardMappingSupport.modifierKeyCode(source, mappings: mappings, output: output)
        default:
            event.flags = flags
            return Unmanaged.passUnretained(event)
        }
        guard let target else { return nil }
        if target != source {
            event.setIntegerValueField(.keyboardEventKeycode, value: target)
            // Let the receiving app translate the new physical key through
            // its input source, instead of retaining the source key's text.
            event.keyboardSetUnicodeString(stringLength: 0, unicodeString: nil)
        }
        event.flags = flags
        return Unmanaged.passUnretained(event)
    }

    private func releaseHeldKeys() {
        let releases = state.cancel()
        let modifierFlags = mappedModifierFlags
        mappedModifierFlags = []
        guard let pid = frontmostPID else { return }
        for press in releases {
            guard let event = CGEvent(keyboardEventSource: nil,
                                      virtualKey: CGKeyCode(press.target), keyDown: false) else { continue }
            event.flags = press.flags
            // Deliver cleanup to the app that received the down, never to
            // whichever app happened to become frontmost in the meantime.
            event.postToPid(pid)
        }
        for release in AppKeyboardMappingSupport.modifierReleases(modifierFlags) {
            guard let event = CGEvent(keyboardEventSource: nil,
                                      virtualKey: CGKeyCode(release.keyCode), keyDown: false) else { continue }
            event.type = .flagsChanged
            event.flags = release.flags
            event.postToPid(pid)
        }
    }

    private func stop() {
        releaseHeldKeys()
        functionState = AppKeyboardFunctionState()
        eventTap?.stop()
        eventTap = nil
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
        }
        activationObserver = nil
        mappings = [:]
        isRunning = false
    }

    func suspend() {
        stop()
        secureInputWatch.stop()
    }
}
