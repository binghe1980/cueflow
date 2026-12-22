//
//  MenuBarPopoverView.swift
//  Cueflow
//
//  Control-Center style menu-bar popover with grouped translucent surface cards,
//  live status badge, camera eye-contact calibration shortcut, and zero hardcoded strings.
//

import AppKit
import SwiftUI

struct MenuBarPopoverView: View {
    var onOpenWorkspace: (WorkspaceTab) -> Void
    var onOpenGuide: () -> Void
    var onCheckUpdates: () -> Void
    var onQuit: () -> Void

    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var library = ScriptLibrary.shared
    @ObservedObject private var lm = LocalizationManager.shared
    @ObservedObject private var vf = VoiceFollowController.shared
    @ObservedObject private var updater = CueflowUpdater.shared

    private var activeMode: PrompterModel.PrompterExperienceMode {
        if vf.isListening { return .voice }
        if model.readingMode == .cue { return .cue }
        if model.miniPrompterEnabled { return .mini }
        return .scroll
    }

    private func setExperienceMode(_ target: PrompterModel.PrompterExperienceMode) {
        if !model.isOverlayVisible { model.isOverlayVisible = true }
        switch target {
        case .scroll:
            if vf.isListening { vf.stop() }
            if model.readingMode == .cue { model.exitCueMode() }
            model.miniPrompterEnabled = false
        case .voice:
            if !vf.isListening {
                model.stop()
                if model.readingMode == .cue { model.exitCueMode() }
                Task { await vf.start(scriptText: model.cueScript.spokenOnly, engine: model.voiceEngine) }
            }
        case .cue:
            if vf.isListening { vf.stop() }
            model.enterCueMode()
        case .mini:
            if vf.isListening { vf.stop() }
            if model.readingMode == .cue { model.exitCueMode() }
            model.miniPrompterEnabled = true
        }
    }

    private var currentScriptTitle: String {
        if let id = model.activeScriptID, let title = library.title(for: id), !title.isEmpty {
            return title
        }
        let firstLine = model.script.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        let trimmed = firstLine.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? lm.l(.libUntitled) : String(trimmed.prefix(24))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. Header: Brand + Live State Dot + Eye Calibration + Privacy + Visibility
            HStack(spacing: 7) {
                HStack(spacing: 5) {
                    Text("Cueflow")
                        .font(.system(size: 13.5, weight: .bold))
                    if vf.isListening {
                        Circle().fill(Color.green).frame(width: 6, height: 6)
                    } else if model.isRunning {
                        Circle().fill(Color.accentColor).frame(width: 6, height: 6)
                    }
                }
                Spacer()

                Button {
                    CameraCalibrationWindowController.shared.show()
                } label: {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 12))
                }
                .buttonStyle(.borderless)
                .help(lm.l(.camCalibMenu))

                Button {
                    model.privacyModeEnabled.toggle()
                } label: {
                    Image(systemName: model.privacyModeEnabled ? "lock.shield.fill" : "lock.open")
                        .font(.system(size: 12))
                        .foregroundStyle(model.privacyModeEnabled ? Color.green : .secondary)
                }
                .buttonStyle(.borderless)
                .help(lm.l(.menuPrivacyMode))

                Button {
                    model.isOverlayVisible.toggle()
                } label: {
                    Text(model.isOverlayVisible ? lm.l(.popHidePrompter) : lm.l(.popShowPrompter))
                        .font(.caption.weight(.medium))
                }
                .controlSize(.small)
            }

            // New Version Available Reminder Banner (Cloudflare Sparkle feed)
            if let newVer = updater.availableUpdateVersion {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(.green)
                    Text(lm.l(.updateAvailableBanner, newVer))
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Button(lm.l(.updateInstallNow)) {
                        onCheckUpdates()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .controlSize(.mini)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.green.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.green.opacity(0.35), lineWidth: 1)
                )
            }

            // 2. Active Script & Primary Transport Card
            surfaceCard {
                HStack(spacing: 8) {
                    Menu {
                        if library.items.isEmpty {
                            Text(lm.l(.menuScriptsEmpty))
                        } else {
                            ForEach(library.items) { item in
                                Button {
                                    model.loadLibraryScript(item.id)
                                } label: {
                                    HStack {
                                        Text(item.title.isEmpty ? lm.l(.libUntitled) : item.title)
                                        if model.activeScriptID == item.id {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        Divider()
                        Button(lm.l(.wsNavScripts) + "…") { onOpenWorkspace(.scripts) }
                        Button(lm.l(.wsNavStudio) + "…") { onOpenWorkspace(.studio) }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "doc.text.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(currentScriptTitle)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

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
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }

            // 3. Mode & Window Form Card
            surfaceCard {
                VStack(alignment: .leading, spacing: 9) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lm.l(.popPrompterMode))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Picker("", selection: Binding(
                            get: { activeMode },
                            set: { setExperienceMode($0) }
                        )) {
                            Text(lm.l(.modeScrollShort)).tag(PrompterModel.PrompterExperienceMode.scroll)
                            Text(lm.l(.modeVoiceShort)).tag(PrompterModel.PrompterExperienceMode.voice)
                            Text(lm.l(.modeCueShort)).tag(PrompterModel.PrompterExperienceMode.cue)
                            Text(lm.l(.modeMiniShort)).tag(PrompterModel.PrompterExperienceMode.mini)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(lm.l(.popWindowForm))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if model.displayMode == .floating {
                                Button {
                                    model.isOverlayVisible = true
                                    model.snapFloatingWindow(to: .topCenter)
                                } label: {
                                    Label(lm.l(.popSnapTopCenterShort), systemImage: "viewfinder")
                                        .font(.caption2)
                                }
                                .buttonStyle(.link)
                            }
                        }
                        Picker("", selection: Binding(
                            get: { model.displayMode },
                            set: {
                                model.isOverlayVisible = true
                                model.selectDisplayMode($0)
                            }
                        )) {
                            Text(lm.language == .en ? "Floating" : "自由悬浮窗").tag(PrompterModel.DisplayMode.floating)
                            Text(lm.language == .en ? "Notch" : "顶部刘海融合").tag(PrompterModel.DisplayMode.notch)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                }
            }

            // 4. Live Tuning Sliders Card
            surfaceCard {
                VStack(spacing: 8) {
                    compactSlider(
                        icon: "gauge.with.needle",
                        valueText: lm.l(.speedUPMFormat, model.currentEstimatedUnitsPerMinute)
                    ) {
                        Slider(value: $model.speedPointsPerSecond, in: 10...300, step: 5)
                    }

                    compactSlider(
                        icon: "textformat.size",
                        valueText: "\(Int(model.fontSize))pt"
                    ) {
                        Slider(value: $model.fontSize, in: 12...48, step: 1)
                    }

                    if model.displayMode == .floating {
                        compactSlider(
                            icon: "circle.lefthalf.filled",
                            valueText: "\(Int((model.floatingOpacity * 100).rounded()))%"
                        ) {
                            Slider(value: $model.floatingOpacity, in: 0.45...1.0, step: 0.02)
                        }
                    }
                }
            }

            // 5. Footer Workspace, Visible Online Update & App Actions
            HStack(spacing: 6) {
                Button {
                    onOpenWorkspace(.scripts)
                } label: {
                    Label(lm.l(.popOpenWorkspace), systemImage: "macwindow")
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.small)

                Button {
                    onCheckUpdates()
                } label: {
                    Label(lm.l(.popCheckUpdatesShort), systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption)
                }
                .controlSize(.small)
                .help(lm.l(.menuCheckUpdates))

                Menu {
                    Button(lm.l(.wsNavStudio) + "…") { onOpenWorkspace(.studio) }
                    Button(lm.l(.wsNavStats) + "…") { onOpenWorkspace(.stats) }
                    Button(lm.l(.wsNavSettings) + "…") { onOpenWorkspace(.settings) }
                    Button(lm.l(.camCalibMenu)) { CameraCalibrationWindowController.shared.show() }
                    Button(lm.l(.onbOpenGuide)) { onOpenGuide() }
                    Divider()
                    Button(lm.l(.menuCheckUpdates)) { onCheckUpdates() }
                    Divider()
                    Button(lm.l(.menuQuit)) { onQuit() }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuIndicator(.hidden)
                .fixedSize()
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(width: 318)
    }

    private func surfaceCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.045))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
            )
    }

    private func compactSlider<S: View>(icon: String, valueText: String, @ViewBuilder slider: () -> S) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            slider()
                .controlSize(.small)
            Text(valueText)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 58, alignment: .trailing)
        }
    }
}
