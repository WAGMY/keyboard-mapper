// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

struct MappingSettings: View {
    @ObservedObject var model: MappingModel
    @ObservedObject var service: AppKeyboardMappingService
    @State private var selectedID = ""
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true
    @StateObject private var login = MapperLoginItem()

    private let text = MapperText.mapping
    private var selected: AppKeyboardMappingProfile? { service.profiles.first { $0.id == selectedID } }

    var body: some View {
        Form {
            Section(text.title) {
                Toggle(text.enabled, isOn: $model.enabled)
                Text(text.description).font(.caption).foregroundStyle(.secondary)
                if model.enabled {
                    if !model.accessibilityGranted {
                        status(MapperText.extra("permission"), symbol: "lock.circle", color: .orange)
                    } else if service.isSecureInput {
                        status(text.secureInput, symbol: "pause.circle", color: .secondary)
                    } else if service.isRunning {
                        status(text.active, symbol: "checkmark.circle.fill", color: .green)
                    } else if service.profiles.contains(where: { !$0.activeMappings.isEmpty }) {
                        status(text.failed, symbol: "exclamationmark.triangle", color: .orange)
                    }
                }
                if !model.accessibilityGranted {
                    Button(MapperText.extra("grant")) { model.requestPermission() }
                }
            }

            Section(MapperText.extra("general")) {
                Toggle(MapperText.extra("showMenuBarIcon"), isOn: $showMenuBarIcon)
                Text(MapperText.extra("hiddenIconHint")).font(.caption).foregroundStyle(.secondary)
                Toggle(MapperText.extra("launchAtLogin"), isOn: Binding(
                    get: { login.isEnabled }, set: { login.setEnabled($0) }))
                    .disabled(login.isBusy)
                if login.needsApproval {
                    Text(MapperText.extra("loginApproval")).font(.caption).foregroundStyle(.secondary)
                    Button(MapperText.extra("loginSettings")) { login.openSettings() }
                }
                if let error = login.error {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }

            Section(text.applications) {
                if service.profiles.isEmpty {
                    Text(text.empty).foregroundStyle(.secondary)
                } else {
                    Picker(text.applications, selection: $selectedID) {
                        ForEach(service.profiles) { profile in
                            Text(model.name(for: profile.id)).tag(profile.id)
                        }
                    }
                }
                if let profile = selected {
                    HStack(spacing: 10) {
                        Image(nsImage: model.icon(for: profile.id)).resizable().frame(width: 32, height: 32)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(model.name(for: profile.id)).fontWeight(.medium)
                            Text(profile.id).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            service.save(service.profiles.filter { $0.id != profile.id })
                        } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help(text.remove).accessibilityLabel(text.remove)
                    }
                    if let url = model.urls[profile.id] {
                        HStack(alignment: .top) {
                            Text(url.path).font(.caption.monospaced()).foregroundStyle(.secondary)
                                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            Button {
                                NSWorkspace.shared.activateFileViewerSelecting([url])
                            } label: { Image(systemName: "folder") }
                            .buttonStyle(.borderless)
                            .help(MapperText.extra("reveal")).accessibilityLabel(MapperText.extra("reveal"))
                        }
                    } else {
                        Text(MapperText.extra("missing")).font(.caption).foregroundStyle(.secondary)
                    }
                    if profile.id == MappingDefaults.turboX {
                        Text(MapperText.extra("automaticPath")).font(.caption).foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Button {
                        model.chooseApplication { selectedID = $0 }
                    } label: { Label(text.addApplication, systemImage: "plus") }
                    Spacer()
                    Button(MapperText.extra("restore")) { model.restorePresets() }
                        .disabled(MappingDefaults.builtInIDs.allSatisfy { id in service.profiles.contains { $0.id == id } })
                }
            }

            if let profile = selected {
                Section(text.mappings) {
                    Toggle(text.applicationEnabled, isOn: Binding(
                        get: { selected?.isEnabled ?? false },
                        set: { value in updateProfile { $0.isEnabled = value } }))
                    Button(text.swap) { updateProfile { $0.swapControlAndCommand() } }
                    ForEach(profile.rules) { rule in mappingRow(rule, profile: profile) }
                    Button {
                        updateProfile { profile in
                            guard let source = AppKeyboardKey.allCases.first(where: { key in
                                !profile.rules.contains { $0.source == key }
                            }), let target = AppKeyboardKey.allCases.first(where: {
                                $0.isModifier == source.isModifier && $0 != source
                            }) else { return }
                            profile.rules.append(AppKeyboardMappingRule(source: source, target: target))
                        }
                    } label: { Label(text.addMapping, systemImage: "plus") }
                    .disabled(profile.rules.count >= AppKeyboardKey.allCases.count)
                    Text(text.keyHint).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(MapperText.extra("fnHint")).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 590, minHeight: 580)
        .toolbar {
            Button { model.refreshApplications(); service.syncWithPreferences() } label: {
                Label(MapperText.extra("refresh"), systemImage: "arrow.clockwise")
            }
            Button(MapperText.extra("runInBackground")) { MapperDelegate.runInBackground() }
            Button { NSApp.terminate(nil) } label: { Image(systemName: "power") }
                .help(MapperText.extra("quit")).accessibilityLabel(MapperText.extra("quit"))
        }
        .onAppear { repairSelection(); model.refreshApplications(); login.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login.refresh()
        }
        .onChange(of: service.profiles.map(\.id)) { _, _ in repairSelection() }
        .alert(text.title, isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("OK") { model.error = nil }
        } message: { Text(model.error ?? "") }
    }

    private func mappingRow(_ rule: AppKeyboardMappingRule, profile: AppKeyboardMappingProfile) -> some View {
        HStack(spacing: 10) {
            Toggle(text.enabled, isOn: Binding(get: { rule.isEnabled }, set: { value in
                updateRule(rule.id) { $0.isEnabled = value }
            }))
            .labelsHidden().toggleStyle(.checkbox).help(text.enabled)
            Picker(text.source, selection: Binding(get: { rule.source }, set: { value in
                updateRule(rule.id) {
                    $0.source = value
                    if !$0.isValid {
                        $0.target = AppKeyboardKey.allCases.first { $0.isModifier == value.isModifier && $0 != value }!
                    }
                }
            })) {
                ForEach(AppKeyboardKey.allCases.filter { key in
                    key == rule.source || !profile.rules.contains { $0.source == key }
                }) { key in Text(key.displayName).tag(key) }
            }
            .labelsHidden().accessibilityLabel(text.source)
            Image(systemName: "arrow.right").foregroundStyle(.tertiary).accessibilityHidden(true)
            Picker(text.target, selection: Binding(get: { rule.target }, set: { value in
                updateRule(rule.id) { $0.target = value }
            })) {
                ForEach(AppKeyboardKey.allCases.filter { $0.canBeTarget && $0.isModifier == rule.source.isModifier && $0 != rule.source }) { key in
                    Text(key.targetDisplayName).tag(key)
                }
            }
            .labelsHidden().accessibilityLabel(text.target)
            Button { updateProfile { $0.rules.removeAll { $0.id == rule.id } } } label: {
                Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain).help(text.remove).accessibilityLabel(text.remove)
        }
        .opacity(model.enabled && profile.isEnabled && rule.isEnabled ? 1 : 0.5)
    }

    private func status(_ message: String, symbol: String, color: Color) -> some View {
        Label(message, systemImage: symbol).font(.caption).foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func repairSelection() {
        if selected == nil { selectedID = service.profiles.first?.id ?? "" }
    }

    private func updateProfile(_ update: (inout AppKeyboardMappingProfile) -> Void) {
        var profiles = service.profiles
        guard let index = profiles.firstIndex(where: { $0.id == selectedID }) else { return }
        update(&profiles[index])
        service.save(profiles)
    }

    private func updateRule(_ id: UUID, _ update: (inout AppKeyboardMappingRule) -> Void) {
        updateProfile { profile in
            guard let index = profile.rules.firstIndex(where: { $0.id == id }) else { return }
            update(&profile.rules[index])
        }
    }
}
