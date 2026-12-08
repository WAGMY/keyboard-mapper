// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

enum MappingDefaults {
    static let enabledKey = "appKeyboardMappingEnabled"
    static let profilesKey = "appKeyboardMappingProfiles"
    static let pathsKey = "applicationPaths"
    static let turboX = "com.OpenText.Exceed-TurboX-Client"
    static let cloudDesktop = "com.aliyun.wuying.viewer"
    static let builtInIDs = [turboX, cloudDesktop]

    static var profiles: [AppKeyboardMappingProfile] {
        builtInIDs.map { id in
            var profile = AppKeyboardMappingProfile(bundleIdentifier: id)
            profile.swapControlAndCommand()
            profile.rules.append(AppKeyboardMappingRule(source: .function, target: .control))
            return profile
        }
    }

    static func register(in defaults: UserDefaults) {
        // An empty saved list is intentional. Never restore deleted rules or
        // re-enable an app on subsequent launches.
        if defaults.object(forKey: profilesKey) == nil {
            defaults.set(AppKeyboardMappingSupport.encode(profiles), forKey: profilesKey)
        } else if defaults.integer(forKey: "presetRevision") < 1 {
            var saved = AppKeyboardMappingSupport.decode(defaults.data(forKey: profilesKey))
            for index in saved.indices where builtInIDs.contains(saved[index].id) {
                if !saved[index].rules.contains(where: { $0.source == .function }) {
                    saved[index].rules.append(AppKeyboardMappingRule(source: .function, target: .control))
                }
            }
            defaults.set(AppKeyboardMappingSupport.encode(saved), forKey: profilesKey)
        }
        defaults.set(1, forKey: "presetRevision")
        defaults.register(defaults: [enabledKey: true])
    }
}

/// Resolves a path for display only. The filter always matches the bundle ID,
/// so missing, moved or newly downloaded clients still get their rules.
struct MappingApplicationLocator {
    var home = FileManager.default.homeDirectoryForCurrentUser
    var applications = URL(fileURLWithPath: "/Applications", isDirectory: true)

    var turboXCache: URL { home.appendingPathComponent(".etxc-webcache", isDirectory: true) }

    func resolve(_ identifier: String, savedPath: String? = nil,
                 runningURL: URL? = nil, registeredURL: URL? = nil) -> URL? {
        if let runningURL, matches(runningURL, identifier) { return runningURL }
        if identifier == MappingDefaults.turboX {
            return cachedTurboX() ?? registeredURL.flatMap { url in
                // Launch Services can retain another account's cache path.
                url.standardizedFileURL.path.hasPrefix(turboXCache.standardizedFileURL.path + "/")
                    && matches(url, identifier) ? url : nil
            }
        }
        if let savedPath {
            let url = expand(savedPath)
            if matches(url, identifier) { return url }
        }
        if identifier == MappingDefaults.cloudDesktop {
            let url = applications.appendingPathComponent(
                "七星阵.app/Contents/Frameworks/QXZ Core Services.app/Contents/MacOS/stream_viewer.app")
            if matches(url, identifier) { return url }
        }
        return registeredURL.flatMap { matches($0, identifier) ? $0 : nil }
    }

    func portablePath(_ url: URL) -> String {
        let prefix = home.standardizedFileURL.path + "/"
        let path = url.standardizedFileURL.path
        return path.hasPrefix(prefix) ? "~/" + path.dropFirst(prefix.count) : path
    }

    func expand(_ path: String) -> URL {
        path.hasPrefix("~/") ? home.appendingPathComponent(String(path.dropFirst(2)))
            : URL(fileURLWithPath: path)
    }

    private func matches(_ url: URL, _ identifier: String) -> Bool {
        url.pathExtension.lowercased() == "app" && Bundle(url: url)?.bundleIdentifier == identifier
    }

    private func cachedTurboX() -> URL? {
        guard let enumerator = FileManager.default.enumerator(
            at: turboXCache, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return nil }
        var candidates: [(url: URL, version: String)] = []
        for case let url as URL in enumerator {
            // A cache may contain large remote-session data. Only inspect its
            // bundle directories, never walk inside apps or follow symlinks.
            if enumerator.level > 5 || (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink == true {
                enumerator.skipDescendants()
                continue
            }
            guard url.pathExtension.lowercased() == "app" else { continue }
            enumerator.skipDescendants()
            guard matches(url, MappingDefaults.turboX) else { continue }
            let version = Bundle(url: url)?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                ?? url.lastPathComponent
            candidates.append((url, version))
        }
        return candidates.sorted {
            let order = $0.version.compare($1.version, options: .numeric)
            return order == .orderedSame ? $0.url.path > $1.url.path : order == .orderedDescending
        }.first?.url
    }
}
