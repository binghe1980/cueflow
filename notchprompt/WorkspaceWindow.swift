//
//  WorkspaceWindow.swift
//  Cueflow
//
//  Unified standard-level macOS Workspace using native `.unified` window toolbar:
//   1. Scripts & Smart Oral Editor
//   2. AI Script Studio (template generator & polisher)
//   3. Rehearsal Stats (with pace trend chart)
//   4. Preferences / Settings Center
//

import AppKit
import Combine
import SwiftUI

enum WorkspaceTab: String, CaseIterable, Identifiable {
    case scripts
    case studio
    case stats
    case settings

    var id: String { rawValue }

    var titleKey: LK {
        switch self {
        case .scripts:  return .wsNavScripts
        case .studio:   return .wsNavStudio
        case .stats:    return .wsNavStats
        case .settings: return .wsNavSettings
        }
    }

    var symbol: String {
        switch self {
        case .scripts:  return "doc.text.fill"
        case .studio:   return "sparkles"
        case .stats:    return "chart.bar.fill"
        case .settings: return "slider.horizontal.3"
        }
    }
}

@MainActor
final class WorkspaceNavigationModel: ObservableObject {
    static let shared = WorkspaceNavigationModel()
    @Published var activeTab: WorkspaceTab = .scripts
}

struct WorkspaceView: View {
    @ObservedObject private var nav = WorkspaceNavigationModel.shared
    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var lm = LocalizationManager.shared
    @ObservedObject private var vf = VoiceFollowController.shared
    @ObservedObject private var updater = CueflowUpdater.shared

    var body: some View {
        ZStack {
            Group {
                switch nav.activeTab {
                case .scripts:
                    ScriptEditorView()
                case .studio:
                    StudioWizardView(dismiss: {
                        model.isOverlayVisible = true
                        nav.activeTab = .scripts
                    })
                case .stats:
                    StatsView()
                case .settings:
                    SettingsCenterView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Hidden Cmd+1...4 keyboard shortcut bindings
            HStack(spacing: 0) {
                ForEach(Array(WorkspaceTab.allCases.enumerated()), id: \.element.id) { index, tab in
                    Button("") { nav.activeTab = tab }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [.command])
                        .opacity(0)
                        .frame(width: 0, height: 0)
                }
            }
            .allowsHitTesting(false)
        }
        .frame(minWidth: 880, minHeight: 580)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 3) {
                    ForEach(WorkspaceTab.allCases) { tab in
                        toolbarTabPill(tab)
                    }
                }
                .padding(3)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }

            ToolbarItemGroup(placement: .primaryAction) {
                if let newVer = updater.availableUpdateVersion {
                    Button {
                        updater.checkForUpdates()
                    } label: {
                        Label(lm.l(.updateAvailableBanner, newVer), systemImage: "arrow.down.circle.fill")
                            .foregroundStyle(.green)
                    }
                    .help(lm.l(.updateInstallNow))
                }

                Button {
                    CameraCalibrationWindowController.shared.show()
                } label: {
                    Image(systemName: "viewfinder")
                }
                .help(lm.l(.camCalibMenu))

                Button {
                    model.isOverlayVisible.toggle()
                } label: {
                    Label(
                        model.isOverlayVisible ? lm.l(.popHidePrompter) : lm.l(.popShowPrompter),
                        systemImage: model.isOverlayVisible ? "eye.slash" : "eye"
                    )
                }
                .help(model.isOverlayVisible ? lm.l(.popHidePrompter) : lm.l(.popShowPrompter))

                Button {
                    if !model.isOverlayVisible { model.isOverlayVisible = true }
                    if vf.isListening {
                        vf.stop()
                    } else {
                        model.toggleRunning()
                    }
                } label: {
                    Label(
                        (model.isRunning || vf.isListening) ? lm.l(.menuPause) : lm.l(.menuStart),
                        systemImage: (model.isRunning || vf.isListening) ? "pause.fill" : "play.fill"
                    )
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func toolbarTabPill(_ tab: WorkspaceTab) -> some View {
        let selected = nav.activeTab == tab
        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                nav.activeTab = tab
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                Text(lm.l(tab.titleKey))
                    .font(.system(size: 12.5, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .primary : .secondary)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(selected ? Color(nsColor: .controlBackgroundColor) : Color.clear)
                    .shadow(color: selected ? Color.black.opacity(0.09) : .clear, radius: 1.5, y: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

@MainActor
final class WorkspaceWindowController: NSWindowController {
    static let shared = WorkspaceWindowController()

    private init() {
        let hosting = NSHostingController(rootView: WorkspaceView())
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 980, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = L(.wsWindowTitle)
        window.titleVisibility = .hidden
        window.toolbarStyle = .unified
        window.contentViewController = hosting
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 860, height: 560)
        window.level = .normal
        window.setFrameAutosaveName("CueflowUnifiedWorkspaceWindow")
        window.center()
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(tab: WorkspaceTab? = nil) {
        if let tab {
            WorkspaceNavigationModel.shared.activeTab = tab
        }
        window?.title = L(.wsWindowTitle)
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}
