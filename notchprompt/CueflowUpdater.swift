//
//  CueflowUpdater.swift
//  Cueflow
//
//  Cloudflare-backed Sparkle 2 update coordinator (aligned with Echo DirectAppUpdater):
//   • Waits 1.5s after app launch, starts Sparkle, and runs an immediate quiet
//     background check so users get a native update reminder as soon as a new
//     release is published (while staying silent when already up-to-date).
//   • Tracks `availableUpdateVersion` via `SPUUpdaterDelegate` so even if the
//     user clicks "Remind Me Later" before recording, a non-intrusive "Update vX.Y"
//     pill remains visible in the Menu Bar Popover & Workspace toolbar.
//   • Activates the app before manual "Check for Updates…" so the progress/result
//     dialog always appears in front of other windows.
//

import AppKit
import Combine
import Sparkle

private final class UpdaterDelegateBridge: NSObject, SPUUpdaterDelegate {
    var onFoundVersion: ((String) -> Void)?
    var onNoUpdateFound: (() -> Void)?

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let ver = item.displayVersionString.isEmpty ? item.versionString : item.displayVersionString
        DispatchQueue.main.async { [onFoundVersion] in
            onFoundVersion?(ver)
        }
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater) {
        DispatchQueue.main.async { [onNoUpdateFound] in
            onNoUpdateFound?()
        }
    }
}

@MainActor
final class CueflowUpdater: ObservableObject {
    static let shared = CueflowUpdater()
    private static let automaticChecksDefaultsKey = "SUEnableAutomaticChecks"

    @Published private(set) var automaticallyChecksForUpdates: Bool
    /// Non-nil when Sparkle detected a newer signed release on Cloudflare.
    @Published private(set) var availableUpdateVersion: String? = nil

    private let delegateBridge = UpdaterDelegateBridge()
    private var controller: SPUStandardUpdaterController?
    private var launchTask: Task<Void, Never>?

    private init() {
        if let saved = UserDefaults.standard.object(forKey: Self.automaticChecksDefaultsKey) as? Bool {
            automaticallyChecksForUpdates = saved
        } else {
            automaticallyChecksForUpdates = true
        }
        delegateBridge.onFoundVersion = { [weak self] ver in
            self?.availableUpdateVersion = ver
        }
        delegateBridge.onNoUpdateFound = { [weak self] in
            self?.availableUpdateVersion = nil
        }
    }

    var currentVersionDescription: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "v\(short) (\(build))"
    }

    /// Starts Sparkle ~1.5s after launch and immediately checks Cloudflare feed in the background.
    func startAfterLaunch() {
        guard launchTask == nil else { return }
        launchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled, let self, self.controller == nil else { return }
            self.start(checkOnLaunch: true)
        }
    }

    /// User-initiated manual check from Menu Bar, Popover, or Settings.
    func checkForUpdates() {
        if controller == nil {
            start(checkOnLaunch: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        controller?.checkForUpdates(nil)
    }

    func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        if controller == nil {
            start(checkOnLaunch: false)
        }
        controller?.updater.automaticallyChecksForUpdates = enabled
        UserDefaults.standard.set(enabled, forKey: Self.automaticChecksDefaultsKey)
        automaticallyChecksForUpdates = controller?.updater.automaticallyChecksForUpdates ?? enabled
    }

    private func start(checkOnLaunch: Bool) {
        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: delegateBridge,
            userDriverDelegate: nil
        )
        do {
            try controller.updater.start()
            self.controller = controller
            automaticallyChecksForUpdates = controller.updater.automaticallyChecksForUpdates
            if checkOnLaunch, controller.updater.automaticallyChecksForUpdates {
                controller.updater.checkForUpdatesInBackground()
            }
        } catch {
            NSLog("[Cueflow] Updater could not start: %@", error.localizedDescription)
        }
    }
}
