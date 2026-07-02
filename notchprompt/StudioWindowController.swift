//
//  StudioWindowController.swift
//  Cueflow (随读)
//
//  F9 AI Script Studio — window shell for the 4-step wizard.
//

import AppKit
import SwiftUI

@MainActor
final class StudioWindowController: NSWindowController {
    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 840, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        let root = StudioWizardView(dismiss: { [weak window] in
            window?.close()
        })
        window.contentViewController = NSHostingController(rootView: root)
        window.title = L(.stuWindowTitle)
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 760, height: 540)
        // Sit above the overlay panel (.screenSaver) so the notch never blocks this window.
        window.level = NSWindow.Level(Int(NSWindow.Level.screenSaver.rawValue) + 1)
        window.setFrameAutosaveName("CueflowStudioWindow")
        window.setFrame(NSRect(x: 0, y: 0, width: 840, height: 620), display: false)
        window.center()

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }
}
