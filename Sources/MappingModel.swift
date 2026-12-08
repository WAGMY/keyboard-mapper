// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine
import UniformTypeIdentifiers

final class MappingModel: ObservableObject {
    static let shared = MappingModel()
    let service: AppKeyboardMappingService
    private let defaults: UserDefaults
    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []
    private var scanGeneration = 0
    @Published private(set) var urls: [String: URL] = [:]
    @Published private(set) var accessibilityGranted = AXIsProcessTrusted()
    @Published var error: String?
    @Published var enabled: Bool {
        didSet {
            defaults.set(enabled, forKey: MappingDefaults.enabledKey)
            service.syncWithPreferences()
        }
    }

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        MappingDefaults.register(in: defaults)
        enabled = defaults.bool(forKey: MappingDefaults.enabledKey)
        service = AppKeyboardMappingService(
            defaults: defaults, profilesKey: MappingDefaults.profilesKey,
            enabledKey: MappingDefaults.enabledKey,
            modifierOutput: { _ in .leftPrimaryModifiers })
    }

    func start() {
        guard timer == nil else { return }
        refreshState()
        service.syncWithPreferences()
        refreshApplications()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.refreshState()
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.refreshState()
                self?.refreshApplications()
            })
        }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.refreshState()
            self?.service.syncWithPreferences()
            self?.refreshApplications()
        })
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        service.suspend()
        for observer in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
    }

    private func refreshState() {
        let granted = AXIsProcessTrusted()
        guard granted != accessibilityGranted else { return }
        accessibilityGranted = granted
        service.syncWithPreferences()
    }

    func requestPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshApplications() {
        scanGeneration += 1
        let generation = scanGeneration
        let paths = defaults.dictionary(forKey: MappingDefaults.pathsKey) as? [String: String] ?? [:]
        let queries = service.profiles.map { profile in
            (profile.id,
             NSRunningApplication.runningApplications(withBundleIdentifier: profile.id).first?.bundleURL,
             NSWorkspace.shared.urlForApplication(withBundleIdentifier: profile.id))
        }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let locator = MappingApplicationLocator()
            var resolved: [String: URL] = [:]
            for (id, running, registered) in queries {
                resolved[id] = locator.resolve(id, savedPath: paths[id], runningURL: running, registeredURL: registered)
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.scanGeneration == generation else { return }
                self.urls = resolved
            }
        }
    }

    func name(for id: String) -> String {
        switch id {
        case MappingDefaults.turboX: return "Exceed TurboX Client"
        case MappingDefaults.cloudDesktop: return "七星阵 · 云电脑"
        default:
            guard let url = urls[id] else { return id }
            return FileManager.default.displayName(atPath: url.path)
        }
    }

    func icon(for id: String) -> NSImage {
        if let url = urls[id] { return NSWorkspace.shared.icon(forFile: url.path) }
        return NSWorkspace.shared.icon(for: .applicationBundle)
    }

    func chooseApplication(completion: @escaping (String) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.begin { [weak self] response in
            guard let self, response == .OK, let url = panel.url else { return }
            guard let id = Bundle(url: url)?.bundleIdentifier, !id.isEmpty else {
                self.error = MapperText.extra("invalidApp")
                return
            }
            var paths = self.defaults.dictionary(forKey: MappingDefaults.pathsKey) as? [String: String] ?? [:]
            paths[id] = MappingApplicationLocator().portablePath(url)
            self.defaults.set(paths, forKey: MappingDefaults.pathsKey)
            if !self.service.profiles.contains(where: { $0.id == id }) {
                self.service.save(self.service.profiles + [AppKeyboardMappingProfile(bundleIdentifier: id)])
            }
            self.refreshApplications()
            completion(id)
        }
    }

    func restorePresets() {
        // Keep custom rules and explicit off choices in existing profiles.
        let missing = MappingDefaults.profiles.filter { preset in
            !service.profiles.contains { $0.id == preset.id }
        }
        service.save(service.profiles + missing)
        refreshApplications()
    }
}
