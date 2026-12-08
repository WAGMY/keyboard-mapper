// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Combine
import Foundation
import ServiceManagement

/// Service Management can block. Keep reads and changes on the same queue so
/// a refresh cannot race ahead of a change made in Settings.
final class MapperLoginItem: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var needsApproval = false
    @Published private(set) var isBusy = false
    @Published private(set) var error: String?
    private let queue = DispatchQueue(label: "com.vorssaint.keyboard-mapper.login", qos: .userInitiated)

    func refresh() {
        guard !isBusy else { return }
        isBusy = true
        queue.async {
            let status = SMAppService.mainApp.status
            DispatchQueue.main.async { self.apply(status) }
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard !isBusy else { return }
        error = nil
        // Registering a build/download location can leave a login item pointing
        // at an app that is no longer there after installation.
        let app = Bundle.main.bundleURL.standardizedFileURL
        let userApps = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path + "/"
        if enabled, !app.path.hasPrefix("/Applications/"), !app.path.hasPrefix(userApps) {
            error = MapperText.extra("loginInstall")
            return
        }
        isBusy = true
        queue.async {
            var failure: String?
            do {
                if enabled { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
            } catch { failure = error.localizedDescription }
            let status = SMAppService.mainApp.status
            let achieved = enabled ? status == .enabled || status == .requiresApproval
                : status == .notRegistered || status == .notFound
            let message = achieved ? nil : failure
            DispatchQueue.main.async {
                self.error = message
                self.apply(status)
            }
        }
    }

    func openSettings() { SMAppService.openSystemSettingsLoginItems() }

    private func apply(_ status: SMAppService.Status) {
        isEnabled = status == .enabled || status == .requiresApproval
        needsApproval = status == .requiresApproval
        isBusy = false
    }
}
