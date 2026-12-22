//
//  FloatingWindowController.swift
//  Cueflow
//
//  First-class free-floating, draggable & resizable prompter window.
//  Handles 1:1 interior dragging deterministically at the NSPanel event level
//  so SwiftUI views / text layers can never block window movement, while outer
//  edges remain native AppKit resize handles and buttons/clicks work on first tap.
//

import AppKit
import Combine
import SwiftUI

private final class FloatingPanel: NSPanel {
    var onCustomDragMoved: (() -> Void)?
    var onCustomDragEnded: (() -> Void)?

    private var dragEligible = false
    private var isCustomDragging = false
    private var dragStartMouseScreen: NSPoint = .zero
    private var dragStartWindowOrigin: NSPoint = .zero

    private static let resizeBorderInset: CGFloat = 9
    private static let dragThreshold: CGFloat = 4

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            if !isKeyWindow { makeKey() }
            let localPt = event.locationInWindow
            let contentBounds = NSRect(origin: .zero, size: frame.size)
            // Keep outer 9pt perimeter reserved for native macOS window edge/corner resizing.
            dragEligible = contentBounds.insetBy(dx: Self.resizeBorderInset, dy: Self.resizeBorderInset).contains(localPt)
            isCustomDragging = false
            dragStartMouseScreen = NSEvent.mouseLocation
            dragStartWindowOrigin = frame.origin
            super.sendEvent(event)

        case .leftMouseDragged:
            if dragEligible {
                let curScreen = NSEvent.mouseLocation
                let dx = curScreen.x - dragStartMouseScreen.x
                let dy = curScreen.y - dragStartMouseScreen.y
                if !isCustomDragging && hypot(dx, dy) >= Self.dragThreshold {
                    isCustomDragging = true
                }
                if isCustomDragging {
                    let nextOrigin = NSPoint(
                        x: (dragStartWindowOrigin.x + dx).rounded(),
                        y: (dragStartWindowOrigin.y + dy).rounded()
                    )
                    setFrameOrigin(nextOrigin)
                    onCustomDragMoved?()
                    return
                }
            }
            super.sendEvent(event)

        case .leftMouseUp:
            let wasDragging = isCustomDragging
            dragEligible = false
            isCustomDragging = false
            if wasDragging {
                // Release any pressed SwiftUI control highlight cleanly without firing a tap action.
                if let cancelUp = NSEvent.mouseEvent(
                    with: .leftMouseUp,
                    location: NSPoint(x: -50, y: -50),
                    modifierFlags: event.modifierFlags,
                    timestamp: event.timestamp,
                    windowNumber: windowNumber,
                    context: nil,
                    eventNumber: event.eventNumber,
                    clickCount: 0,
                    pressure: 0
                ) {
                    super.sendEvent(cancelUp)
                }
                onCustomDragEnded?()
                return
            }
            super.sendEvent(event)

        case .rightMouseDown, .otherMouseDown:
            if !isKeyWindow { makeKey() }
            super.sendEvent(event)

        default:
            super.sendEvent(event)
        }
    }

    @objc func pasteScript(_ sender: Any?) {
        guard let text = NSPasteboard.general.string(forType: .string) else { return }
        Task { @MainActor in PrompterModel.shared.pasteScript(text) }
    }

    @objc func snapTopCenter(_ sender: Any?) {
        Task { @MainActor in PrompterModel.shared.snapFloatingWindow(to: .topCenter) }
    }

    @objc func snapTopLeft(_ sender: Any?) {
        Task { @MainActor in PrompterModel.shared.snapFloatingWindow(to: .topLeft) }
    }

    @objc func snapTopRight(_ sender: Any?) {
        Task { @MainActor in PrompterModel.shared.snapFloatingWindow(to: .topRight) }
    }

    @objc func openEditor(_ sender: Any?) {
        NotificationCenter.default.post(name: .cueflowOpenScriptEditor, object: nil)
    }

    @objc func hideOverlay(_ sender: Any?) {
        Task { @MainActor in PrompterModel.shared.isOverlayVisible = false }
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let view = contentView else { return }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: L(.ctxPaste), action: #selector(pasteScript(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L(.ovEditScript), action: #selector(openEditor(_:)), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L(.floatSnapTopCenter), action: #selector(snapTopCenter(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L(.floatSnapTopLeft), action: #selector(snapTopLeft(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L(.floatSnapTopRight), action: #selector(snapTopRight(_:)), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L(.ovHideWindow), action: #selector(hideOverlay(_:)), keyEquivalent: ""))
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
}

private final class FloatingClickThroughHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class FloatingWindowController {
    private let model: PrompterModel
    private let panel: FloatingPanel
    private var observers: [NSObjectProtocol] = []
    private var cancellables: Set<AnyCancellable> = []
    private var suppressPersist = false

    private static let topMargin: CGFloat = 10
    private static let sideMargin: CGFloat = 18
    /// Gentle snap radius evaluated ONLY when the user finishes dragging and releases the mouse button.
    private static let releaseSnapDistance: CGFloat = 14

    init(model: PrompterModel) {
        self.model = model

        let width = max(340, CGFloat(model.floatingWidth))
        let isMini = Self.isMiniActive(model: model)
        let height = isMini ? Self.miniHeight(for: model) : max(150, CGFloat(model.floatingHeight))

        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        // Disabled intentionally: `FloatingPanel.sendEvent` handles 1:1 dragging directly without double-delta or NSHostingView blocks.
        panel.isMovableByWindowBackground = false
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.ignoresMouseEvents = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.minSize = NSSize(width: 320, height: isMini ? 76 : 140)
        panel.maxSize = NSSize(width: 2200, height: 1400)
        panel.sharingType = model.privacyModeEnabled ? .none : .readOnly

        let hosting = FloatingClickThroughHostingView(rootView: FloatingView(model: model))
        panel.contentView = hosting
        self.panel = panel

        panel.onCustomDragMoved = { [weak self] in
            MainActor.assumeIsolated {
                self?.persistFrame(keepingAnchor: .free)
            }
        }
        panel.onCustomDragEnded = { [weak self] in
            MainActor.assumeIsolated {
                self?.evaluateMagneticSnapAfterDragEnded()
            }
        }

        positionInitially(width: width, height: height)

        let resize = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification, object: panel, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.handleUserResize() } }
        observers = [resize]

        wireBindings()
    }

    deinit {
        for o in observers { NotificationCenter.default.removeObserver(o) }
    }

    private static func isMiniActive(model: PrompterModel) -> Bool {
        model.miniPrompterEnabled && model.readingMode != .cue && !VoiceFollowController.shared.isListening
    }

    private static func miniHeight(for model: PrompterModel) -> CGFloat {
        max(86, CGFloat(model.fontSize) + 64)
    }

    private func wireBindings() {
        model.$floatingSnapToken
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.snap(to: self.model.floatingSnapAnchor, animated: true)
            }
            .store(in: &cancellables)

        model.$selectedScreenID
            .dropFirst()
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                let anchor = self.model.floatingSnapAnchor == .free ? .topCenter : self.model.floatingSnapAnchor
                self.snap(to: anchor, animated: true)
            }
            .store(in: &cancellables)

        Publishers.CombineLatest3(
            model.$miniPrompterEnabled.removeDuplicates(),
            model.$readingMode.removeDuplicates(),
            VoiceFollowController.shared.$isListening.removeDuplicates()
        )
        .dropFirst()
        .receive(on: RunLoop.main)
        .sink { [weak self] _, _, _ in
            self?.syncHeightForModeChange()
        }
        .store(in: &cancellables)

        Publishers.CombineLatest(model.$floatingWidth, model.$floatingHeight)
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] w, h in
                guard let self, !self.suppressPersist else { return }
                guard NSEvent.pressedMouseButtons == 0 else { return }
                let cur = self.panel.frame
                let targetW = max(320, CGFloat(w))
                let targetH = Self.isMiniActive(model: self.model) ? Self.miniHeight(for: self.model) : max(140, CGFloat(h))
                guard abs(cur.width - targetW) > 1.5 || abs(cur.height - targetH) > 1.5 else { return }
                let newOriginY = cur.maxY - targetH
                let newOriginX = cur.midX - targetW / 2
                self.suppressPersist = true
                self.panel.setFrame(NSRect(x: newOriginX.rounded(), y: newOriginY.rounded(), width: targetW.rounded(), height: targetH.rounded()), display: true)
                self.suppressPersist = false
            }
            .store(in: &cancellables)
    }

    private func syncHeightForModeChange() {
        let wantMini = Self.isMiniActive(model: model)
        let currentFrame = panel.frame
        let targetHeight: CGFloat
        if wantMini {
            if currentFrame.height > 130 {
                model.savedMultiLineFloatingHeight = Double(currentFrame.height)
            }
            panel.minSize = NSSize(width: 320, height: 76)
            targetHeight = Self.miniHeight(for: model)
        } else {
            panel.minSize = NSSize(width: 320, height: 140)
            let restored = max(160, CGFloat(model.savedMultiLineFloatingHeight))
            targetHeight = currentFrame.height < 130 ? restored : currentFrame.height
        }
        guard abs(currentFrame.height - targetHeight) > 1 else { return }
        let newOriginY = currentFrame.maxY - targetHeight
        let newFrame = NSRect(x: currentFrame.origin.x, y: newOriginY, width: currentFrame.width, height: targetHeight)
        suppressPersist = true
        panel.setFrame(newFrame, display: true, animate: true)
        suppressPersist = false
        model.floatingHeight = Double(targetHeight)
        model.floatingOriginY = Double(newOriginY)
    }

    func setVisible(_ visible: Bool) {
        if visible {
            ensureOnValidScreen()
            panel.level = .statusBar
            panel.alphaValue = 1.0
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    func setPrivacyMode(_ enabled: Bool) {
        panel.sharingType = enabled ? .none : .readOnly
    }

    private func targetScreen() -> NSScreen? {
        let screens = NSScreen.screens
        let descriptors = NSScreen.currentDescriptors
        if let id = ScreenSelection.chooseFloatingScreenID(
            selectedScreenID: model.selectedScreenID,
            screens: descriptors
        ), let match = screens.first(where: { $0.directDisplayID == id }) {
            return match
        }
        return NSScreen.main ?? screens.first
    }

    private func anchorOrigin(for anchor: PrompterModel.FloatingSnapAnchor, size: NSSize, on screen: NSScreen) -> NSPoint {
        let vf = screen.visibleFrame
        let topY = (vf.maxY - size.height - Self.topMargin).rounded()
        switch anchor {
        case .topCenter, .free:
            return NSPoint(x: (vf.midX - size.width / 2).rounded(), y: topY)
        case .topLeft:
            return NSPoint(x: (vf.minX + Self.sideMargin).rounded(), y: topY)
        case .topRight:
            return NSPoint(x: (vf.maxX - size.width - Self.sideMargin).rounded(), y: topY)
        }
    }

    func snap(to anchor: PrompterModel.FloatingSnapAnchor, animated: Bool) {
        guard anchor != .free, let screen = targetScreen() else { return }
        let size = panel.frame.size
        let origin = anchorOrigin(for: anchor, size: size, on: screen)
        suppressPersist = true
        panel.setFrame(NSRect(origin: origin, size: size), display: true, animate: animated)
        suppressPersist = false
        persistFrame(keepingAnchor: anchor)
    }

    private func positionInitially(width: CGFloat, height: CGFloat) {
        suppressPersist = true
        defer { suppressPersist = false }

        let size = NSSize(width: width, height: height)
        let origin: NSPoint
        if model.floatingOriginX.isFinite, model.floatingOriginY.isFinite {
            let saved = NSPoint(x: model.floatingOriginX, y: model.floatingOriginY)
            let candidate = NSRect(origin: saved, size: size)
            let intersectsAny = NSScreen.screens.contains { $0.visibleFrame.intersects(candidate) }
            if intersectsAny {
                origin = saved
            } else if let screen = targetScreen() {
                origin = anchorOrigin(for: .topCenter, size: size, on: screen)
                model.floatingSnapAnchor = .topCenter
            } else {
                origin = NSPoint(x: 200, y: 200)
            }
        } else if let screen = targetScreen() {
            origin = anchorOrigin(for: .topCenter, size: size, on: screen)
            model.floatingSnapAnchor = .topCenter
        } else {
            origin = NSPoint(x: 200, y: 200)
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: false)
    }

    private func ensureOnValidScreen() {
        let f = panel.frame
        let onScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(f) }
        if !onScreen {
            snap(to: .topCenter, animated: false)
        }
    }

    private func handleUserResize() {
        guard !suppressPersist else { return }
        if !Self.isMiniActive(model: model), panel.frame.height >= 140 {
            model.savedMultiLineFloatingHeight = Double(panel.frame.height)
        }
        persistFrame(keepingAnchor: model.floatingSnapAnchor)
    }

    private func evaluateMagneticSnapAfterDragEnded() {
        let f = panel.frame
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x: f.midX, y: f.midY)) }) ?? targetScreen() else {
            persistFrame(keepingAnchor: .free)
            return
        }

        let vf = screen.visibleFrame
        let topTargetY = vf.maxY - f.height - Self.topMargin
        if abs(f.origin.y - topTargetY) <= Self.releaseSnapDistance {
            let candidates: [(PrompterModel.FloatingSnapAnchor, CGFloat)] = [
                (.topCenter, (vf.midX - f.width / 2).rounded()),
                (.topLeft, (vf.minX + Self.sideMargin).rounded()),
                (.topRight, (vf.maxX - f.width - Self.sideMargin).rounded()),
            ]
            if let match = candidates.min(by: { abs(f.origin.x - $0.1) < abs(f.origin.x - $1.1) }),
               abs(f.origin.x - match.1) <= Self.releaseSnapDistance {
                let snappedOrigin = NSPoint(x: match.1, y: topTargetY.rounded())
                suppressPersist = true
                panel.setFrame(NSRect(origin: snappedOrigin, size: f.size), display: true, animate: true)
                suppressPersist = false
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                persistFrame(keepingAnchor: match.0)
                return
            }
        }
        persistFrame(keepingAnchor: .free)
    }

    private func persistFrame(keepingAnchor anchor: PrompterModel.FloatingSnapAnchor) {
        let f = panel.frame
        model.floatingWidth = Double(f.size.width)
        model.floatingHeight = Double(f.size.height)
        model.floatingOriginX = Double(f.origin.x)
        model.floatingOriginY = Double(f.origin.y)
        if model.floatingSnapAnchor != anchor {
            model.floatingSnapAnchor = anchor
        }
    }
}
