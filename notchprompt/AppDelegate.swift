//
//  AppDelegate.swift
//  Cueflow (随读)
//
//  Created by Saif on 2026-02-08. Rebranded & extended for Cueflow.
//

import AppKit
import Combine
import SwiftUI

extension Notification.Name {
    static let cueflowOpenScriptEditor = Notification.Name("CueflowOpenScriptEditor")
    static let cueflowOpenScriptStudio = Notification.Name("CueflowOpenScriptStudio")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    private let shortcutModifiers: NSEvent.ModifierFlags = [.command, .option]

    private let model = PrompterModel.shared

    private var statusItem: NSStatusItem?
    private var statusPopover: NSPopover?
    private var overlayController: OverlayWindowController?
    private var floatingController: FloatingWindowController?
    private var cancellables: Set<AnyCancellable> = []
    private var languageObserver: NSObjectProtocol?
    private var editorObserver: NSObjectProtocol?
    private var studioObserver: NSObjectProtocol?
    private var statsRecordObserver: NSObjectProtocol?

    private var startPauseItem: NSMenuItem?
    private var showOverlayItem: NSMenuItem?
    private var privacyModeItem: NSMenuItem?
    private var windowModeItem: NSMenuItem?
    private var cueModeItem: NSMenuItem?
    private var miniPrompterItem: NSMenuItem?
    private weak var scriptsSubmenu: NSMenu?
    private var speedUpItem: NSMenuItem?
    private var speedDownItem: NSMenuItem?
    private var shortcutWarningItem: NSMenuItem?
    private var shortcutWarningDetailItem: NSMenuItem?
    private var shortcutWarningSeparator: NSMenuItem?

    private lazy var hotkeyManager = GlobalHotkeyManager(
        onCommand: { [weak self] command in self?.performShortcut(command) },
        onJumpToIndex: { [weak self] index in self?.model.cueJumpToSection(index) },
        onCueScroll: { [weak self] delta in self?.model.cueScrollMaterials(delta) }
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isFirstRun = !UserDefaults.standard.bool(forKey: "hasSavedSession")
        model.loadFromDefaults()
        if isFirstRun {
            model.script = L(.defaultScript)
        }
        // Automatically select Floating Window on Mac mini / non-notch external monitors!
        model.applyHardwareAdaptiveDisplayMode(screens: NSScreen.currentDescriptors)

        overlayController = OverlayWindowController(model: model)
        floatingController = FloatingWindowController(model: model)
        applyWindowConfiguration()

#if DEBUG
        ScreenSelectionSelfTests.run()
        runShortcutSelfChecks()
#endif

        setupEditMenu()
        wireModel()
        hotkeyManager.registerAll()
        setupStatusBar()
        installEditKeyHandler()
        // Start Cloudflare-backed Sparkle updater ~1.5s after launch for automatic update reminders.
        CueflowUpdater.shared.startAfterLaunch()

        languageObserver = NotificationCenter.default.addObserver(
            forName: .appLanguageDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildStatusMenu() }
        }

        editorObserver = NotificationCenter.default.addObserver(
            forName: .cueflowOpenScriptEditor, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.openScriptEditorWindow() }
        }

        studioObserver = NotificationCenter.default.addObserver(
            forName: .cueflowOpenScriptStudio, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.openScriptStudioWindow() }
        }

        // F6: after a session is recorded, show a screen-share-safe inline summary inside the prompter!
        statsRecordObserver = NotificationCenter.default.addObserver(
            forName: StatsManager.didRecordSession, object: nil, queue: .main
        ) { [weak self] note in
            MainActor.assumeIsolated {
                guard let self, let session = note.object as? RehearsalSession else { return }
                guard self.model.statsEnabled, self.model.showSessionSummary else { return }
                self.model.presentInlineSummary(session)
            }
        }

        // First-launch interactive welcome guide (Mac mini / Notch adaptive).
        if isFirstRun && !UserDefaults.standard.bool(forKey: OnboardingWindowController.completedKey) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                OnboardingWindowController.shared.show()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        StatsManager.shared.finalize(reachedEnd: false)   // archive an in-progress session
        model.saveToDefaults()
        hotkeyManager.unregisterAll()
        cancellables.removeAll()
        if let languageObserver { NotificationCenter.default.removeObserver(languageObserver) }
        if let editorObserver { NotificationCenter.default.removeObserver(editorObserver) }
        if let studioObserver { NotificationCenter.default.removeObserver(studioObserver) }
        if let statsRecordObserver { NotificationCenter.default.removeObserver(statsRecordObserver) }
    }

    // MARK: - Window configuration (notch vs floating, mutually exclusive)

    private func applyWindowConfiguration() {
        let wantFloating = (model.displayMode == .floating)
        let visible = model.isOverlayVisible
        overlayController?.setVisible(visible && !wantFloating)
        floatingController?.setVisible(visible && wantFloating)
        overlayController?.setPrivacyMode(model.privacyModeEnabled)
        floatingController?.setPrivacyMode(model.privacyModeEnabled)
    }

    private func wireModel() {
        model.$privacyModeEnabled
            .receive(on: RunLoop.main)
            .sink { [weak self] enabled in
                self?.overlayController?.setPrivacyMode(enabled)
                self?.floatingController?.setPrivacyMode(enabled)
            }
            .store(in: &cancellables)

        model.$isOverlayVisible
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyWindowConfiguration()
            }
            .store(in: &cancellables)

        model.$displayMode
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyWindowConfiguration()
            }
            .store(in: &cancellables)

        // Resize the notch panel when voice-follow toggles (grows for read-ahead room).
        VoiceFollowController.shared.$isListening
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.overlayController?.reposition()
                self?.updateSpacePauseKey()
            }
            .store(in: &cancellables)

        // Live-resize the notch as the voice-follow height setting is dragged.
        model.$voiceFollowNotchHeight
            .removeDuplicates()
            .throttle(for: .milliseconds(16), scheduler: RunLoop.main, latest: true)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.overlayController?.reposition()
            }
            .store(in: &cancellables)

        // Grow/shrink the notch and toggle single-key cue navigation when
        // entering/leaving 随讲 (cue) mode.
        model.$readingMode
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] mode in
                // Entering 随讲 (by hotkey, button, or auto on a pure-outline
                // script) stops voice-follow so the mic doesn't keep running.
                if mode == .cue { VoiceFollowController.shared.stop() }
                self?.overlayController?.reposition()
                self?.hotkeyManager.setCueNavigationActive(mode == .cue && (self?.model.handsFreeKeysEnabled ?? false))
                self?.updateSpacePauseKey()
            }
            .store(in: &cancellables)

        // Enable ↑↓ speed control only while auto-scroll is actively playing.
        model.$isRunning
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] running in
                self?.hotkeyManager.setSpeedNavigationActive(running && (self?.model.handsFreeKeysEnabled ?? false))
            }
            .store(in: &cancellables)

        // Re-apply all bare-key captures when the hands-free master toggle flips.
        model.$handsFreeKeysEnabled
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] enabled in
                guard let self else { return }
                self.hotkeyManager.setSpeedNavigationActive(self.model.isRunning && enabled)
                self.hotkeyManager.setCueNavigationActive(self.model.readingMode == .cue && enabled)
                self.updateSpacePauseKey()
            }
            .store(in: &cancellables)

        // F6 计时器 + 菜单栏动态状态图标：在自动滚动播放或语音跟随时实时更新菜单栏图标状态。
        Publishers.CombineLatest3(model.$isRunning, VoiceFollowController.shared.$isListening, model.$readingMode)
            .receive(on: RunLoop.main)
            .sink { [weak self] running, listening, mode in
                self?.updateStatusBarIcon(isRunning: running, isListening: listening, readingMode: mode)
                let active = running || listening
                if active {
                    TimerEngine.shared.resume()
                    StatsManager.shared.markActivity()
                } else {
                    TimerEngine.shared.pause()
                }
            }
            .store(in: &cancellables)

        // 重置滚动时：先归档本段统计，再归零计时器（开始新的一段）。
        model.$resetToken
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { _ in
                StatsManager.shared.finalize(reachedEnd: false)
                TimerEngine.shared.reset()
            }
            .store(in: &cancellables)

        // 到底停止：算作完整完成一段，立即归档。
        model.$didReachEndInStopMode
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { reached in
                if reached { StatsManager.shared.finalize(reachedEnd: true) }
            }
            .store(in: &cancellables)

        // Enable the Space play/pause key only during a scroll session (and only
        // while not editing — see updateSpacePauseKey()).
        model.$scrollSessionActive
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateSpacePauseKey() }
            .store(in: &cancellables)

        model.$spacePauseEnabled
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateSpacePauseKey() }
            .store(in: &cancellables)

        // Release the Space key whenever this app comes to the front (so spaces
        // typed in the editor / settings are never swallowed), re-arm when it
        // resigns (presenting in another app).
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .merge(with: NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateSpacePauseKey() }
            .store(in: &cancellables)

        // F8 迷你提词切换时重新定位/缩放留海。
        model.$miniPrompterEnabled
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.overlayController?.reposition() }
            .store(in: &cancellables)

        // Live-resize the notch as the 随讲 height setting is dragged.
        model.$cueNotchHeight
            .removeDuplicates()
            .throttle(for: .milliseconds(16), scheduler: RunLoop.main, latest: true)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.overlayController?.reposition()
            }
            .store(in: &cancellables)

        Publishers.CombineLatest(model.$overlayWidth, model.$overlayHeight)
            .removeDuplicates { lhs, rhs in
                Int(lhs.0) == Int(rhs.0) && Int(lhs.1) == Int(rhs.1)
            }
            .throttle(for: .milliseconds(16), scheduler: RunLoop.main, latest: true)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.overlayController?.reposition()
            }
            .store(in: &cancellables)

        model.$selectedScreenID
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.overlayController?.reposition()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.model.applyHardwareAdaptiveDisplayMode(screens: NSScreen.currentDescriptors)
                self.overlayController?.reposition()
                self.applyWindowConfiguration()
            }
            .store(in: &cancellables)

        // Persist on any settings change (array form keeps the type-checker fast).
        let saveTriggers: [AnyPublisher<Void, Never>] = [
            model.$script.map { _ in () }.eraseToAnyPublisher(),
            model.$isRunning.map { _ in () }.eraseToAnyPublisher(),
            model.$privacyModeEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$speedPointsPerSecond.map { _ in () }.eraseToAnyPublisher(),
            model.$fontSize.map { _ in () }.eraseToAnyPublisher(),
            model.$overlayWidth.map { _ in () }.eraseToAnyPublisher(),
            model.$overlayHeight.map { _ in () }.eraseToAnyPublisher(),
            model.$countdownSeconds.map { _ in () }.eraseToAnyPublisher(),
            model.$countdownBehavior.map { _ in () }.eraseToAnyPublisher(),
            model.$scrollMode.map { _ in () }.eraseToAnyPublisher(),
            model.$selectedScreenID.map { _ in () }.eraseToAnyPublisher(),
            model.$displayMode.map { _ in () }.eraseToAnyPublisher(),
            model.$adaptiveFontSize.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingWidth.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingHeight.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingOriginX.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingOriginY.map { _ in () }.eraseToAnyPublisher(),
            model.$voiceEngine.map { _ in () }.eraseToAnyPublisher(),
            model.$voiceFollowNotchHeight.map { _ in () }.eraseToAnyPublisher(),
            model.$activeScriptID.map { _ in () }.eraseToAnyPublisher(),
            model.$cueNotchHeight.map { _ in () }.eraseToAnyPublisher(),
            model.$showCueTotalTimer.map { _ in () }.eraseToAnyPublisher(),
            model.$spacePauseEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$motionStyle.map { _ in () }.eraseToAnyPublisher(),
            model.$timerMode.map { _ in () }.eraseToAnyPublisher(),
            model.$timerTargetSeconds.map { _ in () }.eraseToAnyPublisher(),
            model.$statsEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$showSessionSummary.map { _ in () }.eraseToAnyPublisher(),
            model.$gestureControlEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$miniPrompterEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$handsFreeKeysEnabled.map { _ in () }.eraseToAnyPublisher(),
            model.$userPickedDisplayMode.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingOpacity.map { _ in () }.eraseToAnyPublisher(),
            model.$floatingSnapAnchor.map { _ in () }.eraseToAnyPublisher(),
            model.$mirrorHorizontally.map { _ in () }.eraseToAnyPublisher(),
            model.$constrainReadingWidth.map { _ in () }.eraseToAnyPublisher()
        ]
        Publishers.MergeMany(saveTriggers)
            .debounce(for: .milliseconds(250), scheduler: RunLoop.main)
            .sink { [weak self] in
                self?.model.saveToDefaults()
            }
            .store(in: &cancellables)
    }

    private func setupEditMenu() {
        let editMenu = NSMenu(title: L(.editMenu))
        editMenu.addItem(withTitle: L(.editUndo), action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: L(.editRedo), action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L(.editCut), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L(.editCopy), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L(.editPaste), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: L(.editSelectAll), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let editMenuItem = NSMenuItem(title: L(.editMenu), action: nil, keyEquivalent: "")
        editMenuItem.submenu = editMenu

        if let mainMenu = NSApp.mainMenu {
            mainMenu.addItem(editMenuItem)
        } else {
            let mainMenu = NSMenu()
            mainMenu.addItem(editMenuItem)
            NSApp.mainMenu = mainMenu
        }
    }

    private func buildStatusMenu() -> NSMenu {
        let menu = NSMenu()

        let startPause = NSMenuItem(title: L(.menuStart), action: #selector(toggleRunning), keyEquivalent: ShortcutCommand.startPause.keyEquivalent)
        startPause.target = self
        startPause.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(startPause)
        startPauseItem = startPause

        let reset = NSMenuItem(title: L(.menuResetScroll), action: #selector(resetScroll), keyEquivalent: ShortcutCommand.reset.keyEquivalent)
        reset.target = self
        reset.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(reset)

        let jumpBack = NSMenuItem(title: L(.menuJumpBack), action: #selector(jumpBack), keyEquivalent: ShortcutCommand.jumpBack.keyEquivalent)
        jumpBack.target = self
        jumpBack.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(jumpBack)

        let privacyMode = NSMenuItem(title: L(.menuPrivacyMode), action: #selector(togglePrivacyMode), keyEquivalent: ShortcutCommand.togglePrivacy.keyEquivalent)
        privacyMode.target = self
        privacyMode.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(privacyMode)
        privacyModeItem = privacyMode

        let showOverlay = NSMenuItem(title: L(.menuShowOverlay), action: #selector(toggleOverlayVisibility), keyEquivalent: ShortcutCommand.toggleOverlay.keyEquivalent)
        showOverlay.target = self
        showOverlay.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(showOverlay)
        showOverlayItem = showOverlay

        let windowMode = NSMenuItem(title: L(.menuToggleWindowMode), action: #selector(toggleWindowMode), keyEquivalent: "")
        windowMode.target = self
        menu.addItem(windowMode)
        windowModeItem = windowMode

        let cueMode = NSMenuItem(title: L(.menuCueMode), action: #selector(toggleCueMode), keyEquivalent: ShortcutCommand.cueToggle.keyEquivalent)
        cueMode.target = self
        cueMode.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(cueMode)
        cueModeItem = cueMode

        let miniMode = NSMenuItem(title: L(.menuMiniPrompter), action: #selector(toggleMiniPrompter), keyEquivalent: "")
        miniMode.target = self
        menu.addItem(miniMode)
        miniPrompterItem = miniMode

        let speedUp = NSMenuItem(title: L(.menuIncreaseSpeed), action: #selector(increaseSpeed), keyEquivalent: ShortcutCommand.speedUp.keyEquivalent)
        speedUp.target = self
        speedUp.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(speedUp)
        speedUpItem = speedUp

        let speedDown = NSMenuItem(title: L(.menuDecreaseSpeed), action: #selector(decreaseSpeed), keyEquivalent: ShortcutCommand.speedDown.keyEquivalent)
        speedDown.target = self
        speedDown.keyEquivalentModifierMask = shortcutModifiers
        menu.addItem(speedDown)
        speedDownItem = speedDown

        refreshShortcutWarningItems(in: menu)

        menu.addItem(.separator())

        let scripts = NSMenuItem(title: L(.libScripts), action: nil, keyEquivalent: "")
        let scriptsMenu = NSMenu()
        scriptsMenu.delegate = self
        scripts.submenu = scriptsMenu
        menu.addItem(scripts)
        scriptsSubmenu = scriptsMenu

        let openScriptEditor = NSMenuItem(title: L(.popOpenWorkspace), action: #selector(openScriptEditorWindow), keyEquivalent: "")
        openScriptEditor.target = self
        menu.addItem(openScriptEditor)

        let openStudio = NSMenuItem(title: L(.menuScriptStudio), action: #selector(openScriptStudioWindow), keyEquivalent: "")
        openStudio.target = self
        menu.addItem(openStudio)

        menu.addItem(.separator())

        let stats = NSMenuItem(title: L(.menuStats), action: #selector(openStatsWindow), keyEquivalent: "")
        stats.target = self
        menu.addItem(stats)

        let open = NSMenuItem(title: L(.menuSettings), action: #selector(openMainWindow), keyEquivalent: ",")
        open.target = self
        open.keyEquivalentModifierMask = [.command]
        menu.addItem(open)

        let guide = NSMenuItem(title: L(.onbOpenGuide), action: #selector(openWelcomeGuide), keyEquivalent: "")
        guide.target = self
        menu.addItem(guide)

        let checkUpdates = NSMenuItem(title: L(.menuCheckUpdates), action: #selector(checkForUpdates(_:)), keyEquivalent: "")
        checkUpdates.target = self
        menu.addItem(checkUpdates)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: L(.menuQuit), action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        quit.keyEquivalentModifierMask = [.command]
        menu.addItem(quit)

        return menu
    }

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.toolTip = "Cueflow"
        item.button?.target = self
        item.button?.action = #selector(handleStatusBarClick(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item
        updateStatusBarIcon(isRunning: model.isRunning,
                            isListening: VoiceFollowController.shared.isListening,
                            readingMode: model.readingMode)
        setupStatusPopover()
    }

    private func updateStatusBarIcon(isRunning: Bool, isListening: Bool, readingMode: PrompterModel.ReadingMode) {
        guard let button = statusItem?.button else { return }
        if isListening {
            let config = NSImage.SymbolConfiguration(paletteColors: [.systemGreen])
            if let img = NSImage(systemSymbolName: "waveform.circle.fill", accessibilityDescription: "Cueflow Listening")?.withSymbolConfiguration(config) {
                img.isTemplate = false
                button.image = img
                return
            }
        } else if isRunning {
            if let img = NSImage(systemSymbolName: "play.circle.fill", accessibilityDescription: "Cueflow Playing") {
                img.isTemplate = true
                button.image = img
                return
            }
        } else if readingMode == .cue {
            if let img = NSImage(systemSymbolName: "list.bullet.rectangle", accessibilityDescription: "Cueflow Cards") {
                img.isTemplate = true
                button.image = img
                return
            }
        }
        if let image = NSImage(systemSymbolName: "text.alignleft", accessibilityDescription: "Cueflow") {
            image.isTemplate = true
            button.image = image
        } else {
            button.title = "Cueflow"
        }
    }

    private func setupStatusPopover() {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let root = MenuBarPopoverView(
            onOpenWorkspace: { [weak self] tab in
                self?.statusPopover?.performClose(nil)
                WorkspaceWindowController.shared.show(tab: tab)
            },
            onOpenGuide: { [weak self] in
                self?.statusPopover?.performClose(nil)
                OnboardingWindowController.shared.show()
            },
            onCheckUpdates: { [weak self] in
                self?.statusPopover?.performClose(nil)
                self?.checkForUpdates(nil)
            },
            onQuit: { [weak self] in
                self?.quitApp()
            }
        )
        popover.contentViewController = NSHostingController(rootView: root)
        statusPopover = popover
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isRightClick = (event?.type == .rightMouseUp) || (event?.modifierFlags.contains(.control) == true)
        if isRightClick {
            statusPopover?.performClose(nil)
            let menu = buildStatusMenu()
            statusItem?.menu = menu
            sender.performClick(nil)
            statusItem?.menu = nil
            return
        }
        if let popover = statusPopover {
            if popover.isShown {
                popover.performClose(sender)
            } else {
                popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
                popover.contentViewController?.view.window?.makeKey()
            }
        }
    }

    private func rebuildStatusMenu() {
        shortcutWarningItem = nil
        shortcutWarningDetailItem = nil
        shortcutWarningSeparator = nil
        setupStatusPopover()
    }

    // MARK: - Edit key handler (Cmd+C/V/X/A/Z bypass for menu-bar apps)

    private func installEditKeyHandler() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command ||
                  event.modifierFlags.intersection(.deviceIndependentFlagsMask) == [.command, .shift] else {
                return event
            }
            let key = event.charactersIgnoringModifiers ?? ""
            let action: Selector? = switch key {
            case "x": #selector(NSText.cut(_:))
            case "c": #selector(NSText.copy(_:))
            case "v": #selector(NSText.paste(_:))
            case "a": #selector(NSText.selectAll(_:))
            case "z" where event.modifierFlags.contains(.shift): NSSelectorFromString("redo:")
            case "z": NSSelectorFromString("undo:")
            default: nil
            }
            if let action, NSApp.sendAction(action, to: nil, from: nil) {
                return nil
            }
            return event
        }
    }

    // MARK: - Actions

    @objc private func toggleRunning() { model.toggleRunning() }
    @objc private func resetScroll() { model.resetScroll() }
    @objc private func jumpBack() { model.jumpBack(seconds: 5) }
    @objc private func togglePrivacyMode() { model.privacyModeEnabled.toggle() }
    @objc private func toggleOverlayVisibility() { model.isOverlayVisible.toggle() }
    @objc private func increaseSpeed() { model.adjustSpeed(delta: PrompterModel.speedStep) }
    @objc private func decreaseSpeed() { model.adjustSpeed(delta: -PrompterModel.speedStep) }

    @objc private func toggleWindowMode() {
        model.selectDisplayMode((model.displayMode == .notch) ? .floating : .notch)
    }

    @objc private func toggleMiniPrompter() {
        model.miniPrompterEnabled.toggle()
    }

    @objc private func toggleCueMode() {
        // Entering 随讲 stops voice-follow so the mic doesn't keep running.
        if model.readingMode != .cue { VoiceFollowController.shared.stop() }
        model.toggleCueMode()
    }

    @objc private func selectScript(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let id = UUID(uuidString: raw) else { return }
        model.loadLibraryScript(id)
    }

    // MARK: - NSMenuDelegate (scripts submenu, populated lazily on open)

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === scriptsSubmenu else { return }
        menu.removeAllItems()

        let items = ScriptLibrary.shared.items
        if items.isEmpty {
            let empty = NSMenuItem(title: L(.menuScriptsEmpty), action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for item in items {
                let title = item.title.isEmpty ? L(.libUntitled) : item.title
                let mi = NSMenuItem(title: title, action: #selector(selectScript(_:)), keyEquivalent: "")
                mi.target = self
                mi.representedObject = item.id.uuidString
                mi.state = (model.activeScriptID == item.id) ? .on : .off
                menu.addItem(mi)
            }
        }

        menu.addItem(.separator())
        let openEditor = NSMenuItem(title: L(.menuScriptEditor), action: #selector(openScriptEditorWindow), keyEquivalent: "")
        openEditor.target = self
        menu.addItem(openEditor)
        let openStudio = NSMenuItem(title: L(.menuScriptStudio), action: #selector(openScriptStudioWindow), keyEquivalent: "")
        openStudio.target = self
        menu.addItem(openStudio)
    }

    @objc private func openMainWindow() {
        WorkspaceWindowController.shared.show(tab: .settings)
    }

    @objc private func openStatsWindow() {
        WorkspaceWindowController.shared.show(tab: .stats)
    }

    @objc private func openScriptEditorWindow() {
        WorkspaceWindowController.shared.show(tab: .scripts)
    }

    @objc private func openScriptStudioWindow() {
        WorkspaceWindowController.shared.show(tab: .studio)
    }

    @objc private func openWelcomeGuide() {
        OnboardingWindowController.shared.show()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    /// Manual "Check for Updates…" — brings app forward and shows Sparkle's UI (up-to-date / new version).
    @objc private func checkForUpdates(_ sender: Any?) {
        CueflowUpdater.shared.checkForUpdates()
    }

    /// Space toggles play/pause, but only when it's both useful and safe:
    /// during an active scroll session, in normal (non-cue) mode, not while
    /// voice-following, the feature is on, and this app isn't frontmost (so it
    /// never intercepts spaces typed in the editor / settings windows).
    private func updateSpacePauseKey() {
        let active = model.handsFreeKeysEnabled
            && model.spacePauseEnabled
            && model.scrollSessionActive
            && model.readingMode == .normal
            && !VoiceFollowController.shared.isListening
            && !NSApp.isActive
        hotkeyManager.setPlayPauseKeyActive(active)
    }

    private func performShortcut(_ command: ShortcutCommand) {
        switch command {
        case .startPause:
            model.toggleRunning()
        case .reset:
            model.resetScroll()
        case .jumpBack:
            model.jumpBack(seconds: 5)
        case .togglePrivacy:
            model.privacyModeEnabled.toggle()
        case .toggleOverlay:
            model.isOverlayVisible.toggle()
        case .speedUp:
            model.adjustSpeed(delta: PrompterModel.speedStep)
        case .speedDown:
            model.adjustSpeed(delta: -PrompterModel.speedStep)
        case .cueToggle:
            if model.readingMode != .cue { VoiceFollowController.shared.stop() }
            model.toggleCueMode()
        case .cueNext:
            model.cueNextSection()
        case .cuePrev:
            model.cuePrevSection()
        case .cueOverview:
            model.toggleCueOverview()
        case .scriptNext:
            model.activateAdjacentScript(forward: true)
        case .scriptPrev:
            model.activateAdjacentScript(forward: false)
        }
    }

    private func refreshShortcutWarningItems(in menu: NSMenu) {
        if let shortcutWarningItem {
            menu.removeItem(shortcutWarningItem)
            self.shortcutWarningItem = nil
        }
        if let shortcutWarningDetailItem {
            menu.removeItem(shortcutWarningDetailItem)
            self.shortcutWarningDetailItem = nil
        }
        if let shortcutWarningSeparator {
            menu.removeItem(shortcutWarningSeparator)
            self.shortcutWarningSeparator = nil
        }

        let unavailable = hotkeyManager.failedRegistrations
        guard !unavailable.isEmpty else { return }

        if unavailable.count == 1, let first = unavailable.first {
            let warning = NSMenuItem(title: L(.menuShortcutUnavailableOne, first.displayShortcut), action: nil, keyEquivalent: "")
            warning.isEnabled = false
            menu.insertItem(warning, at: 0)
            shortcutWarningItem = warning
        } else {
            let warning = NSMenuItem(title: L(.menuShortcutsUnavailableN, unavailable.count), action: nil, keyEquivalent: "")
            warning.isEnabled = false
            menu.insertItem(warning, at: 0)
            shortcutWarningItem = warning

            let detail = unavailable.map(\.displayShortcut).joined(separator: ", ")
            let detailItem = NSMenuItem(title: L(.menuInUseByOther, detail), action: nil, keyEquivalent: "")
            detailItem.isEnabled = false
            menu.insertItem(detailItem, at: 1)
            shortcutWarningDetailItem = detailItem
        }

        let separator = NSMenuItem.separator()
        menu.insertItem(separator, at: unavailable.count == 1 ? 1 : 2)
        shortcutWarningSeparator = separator
    }

#if DEBUG
    private func runShortcutSelfChecks() {
        GlobalHotkeyManager.runSelfChecks()
    }
#endif

    // MARK: - Menu Validation

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem === startPauseItem {
            menuItem.title = model.isRunning ? L(.menuPause) : L(.menuStart)
            return true
        }
        if menuItem === privacyModeItem {
            menuItem.state = model.privacyModeEnabled ? .on : .off
            return true
        }
        if menuItem === showOverlayItem {
            menuItem.state = model.isOverlayVisible ? .on : .off
            return true
        }
        if menuItem === windowModeItem {
            menuItem.state = (model.displayMode == .floating) ? .on : .off
            return true
        }
        if menuItem === cueModeItem {
            menuItem.state = (model.readingMode == .cue) ? .on : .off
            return true
        }
        if menuItem === miniPrompterItem {
            menuItem.state = model.miniPrompterEnabled ? .on : .off
            return true
        }
        if menuItem === speedUpItem || menuItem === speedDownItem {
            return true
        }
        return true
    }
}
