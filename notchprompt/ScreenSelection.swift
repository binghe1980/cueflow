//
//  ScreenSelection.swift
//  notchprompt
//

import AppKit
import Foundation
import CoreGraphics

struct ScreenDescriptor: Equatable {
    let id: CGDirectDisplayID
    let localizedName: String
    let isBuiltIn: Bool
    let isMenuBarScreen: Bool
    var hasHardwareNotch: Bool = false
}

extension NSScreen {
    /// True only on displays with a physical camera housing notch (macOS 12+).
    var hasPhysicalNotch: Bool {
        safeAreaInsets.top > 0
    }

    var directDisplayID: CGDirectDisplayID? {
        guard let n = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        return CGDirectDisplayID(n.uint32Value)
    }

    static var currentDescriptors: [ScreenDescriptor] {
        screens.compactMap { screen in
            guard let id = screen.directDisplayID else { return nil }
            return ScreenDescriptor(
                id: id,
                localizedName: screen.localizedName,
                isBuiltIn: CGDisplayIsBuiltin(id) != 0,
                isMenuBarScreen: id == CGMainDisplayID(),
                hasHardwareNotch: screen.hasPhysicalNotch
            )
        }
    }
}

enum ScreenSelection {
    static func chooseScreenID(
        selectedScreenID: CGDirectDisplayID,
        screens: [ScreenDescriptor]
    ) -> CGDirectDisplayID? {
        guard !screens.isEmpty else { return nil }

        if selectedScreenID != 0,
           let selected = screens.first(where: { $0.id == selectedScreenID }) {
            return selected.id
        }

        if let builtIn = screens.first(where: { $0.isBuiltIn }) {
            return builtIn.id
        }

        if let namedBuiltIn = screens.first(where: { looksBuiltIn($0.localizedName) }) {
            return namedBuiltIn.id
        }

        if let menuBar = screens.first(where: { $0.isMenuBarScreen }) {
            return menuBar.id
        }

        return screens.first?.id
    }

    /// Resolves the target screen for Floating mode (prefers user choice, then active main/menu-bar display).
    static func chooseFloatingScreenID(
        selectedScreenID: CGDirectDisplayID,
        screens: [ScreenDescriptor]
    ) -> CGDirectDisplayID? {
        guard !screens.isEmpty else { return nil }
        if selectedScreenID != 0,
           let selected = screens.first(where: { $0.id == selectedScreenID }) {
            return selected.id
        }
        if let menuBar = screens.first(where: { $0.isMenuBarScreen }) {
            return menuBar.id
        }
        return screens.first?.id
    }

    /// Smart hardware recommendation: use `.notch` only when the active main screen (or chosen screen)
    /// actually has a physical notch; default to `.floating` on Mac mini, Studio, iMac, or external monitors.
    static func recommendedDisplayMode(
        selectedScreenID: CGDirectDisplayID,
        screens: [ScreenDescriptor]
    ) -> PrompterModel.DisplayMode {
        guard !screens.isEmpty else { return .floating }
        if selectedScreenID != 0,
           let selected = screens.first(where: { $0.id == selectedScreenID }) {
            return selected.hasHardwareNotch ? .notch : .floating
        }
        // Check main / menu-bar screen first: if user works on an external main monitor or Mac mini, float there.
        if let mainScreen = screens.first(where: { $0.isMenuBarScreen }) {
            return mainScreen.hasHardwareNotch ? .notch : .floating
        }
        if screens.contains(where: { $0.hasHardwareNotch }) {
            return .notch
        }
        return .floating
    }

    private static func looksBuiltIn(_ localizedName: String) -> Bool {
        let normalized = localizedName.lowercased()
        return normalized.contains("built-in") || normalized.contains("built in")
    }
}
