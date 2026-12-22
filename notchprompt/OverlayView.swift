//
//  OverlayView.swift
//  Cueflow
//
//  Polished zero-distraction prompter UI for both Notch Overlay and Floating Window:
//   • Responsive compact control bar (< 520pt width collapses inactive mode labels
//     so narrow 340-440pt anti-eye-scan columns never clip or collide).
//   • Dynamic physical notch safe-area (`safeAreaInsets.top`) clearance on MacBooks.
//   • Arbitrated non-overlapping footer HUD + 2pt bottom reading progress streamline.
//   • Centered anti-eye-scan column constraint, horizontal mirror flip, rich oral
//     markup, click-any-line voice seek, and 1-click Camera Eye-Contact Calibration.
//

import AppKit
import SwiftUI

private extension Color {
    static let notchBlack = Color(.sRGB, red: 0, green: 0, blue: 0, opacity: 1.0)
}

enum NotchLayout {
    static func height(base: Double,
                       voiceActive: Bool,
                       voiceHeight: Double,
                       cueActive: Bool = false,
                       cueHeight: Double = 300,
                       miniActive: Bool = false,
                       miniFontSize: Double = 20) -> CGFloat {
        if voiceActive { return Swift.max(CGFloat(base), CGFloat(voiceHeight)) }
        if cueActive { return Swift.max(CGFloat(base), CGFloat(cueHeight)) }
        if miniActive { return Swift.max(88, CGFloat(miniFontSize) + 64) }
        return CGFloat(base)
    }
}

private struct AppleNotchShape: InsettableShape {
    var bottomCornerRadiusRatio: CGFloat = 0.18
    var sideWallDepthRatio: CGFloat = 0.82
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        guard r.width > 0, r.height > 0 else { return Path() }

        let w = r.width
        let h = r.height
        let depthRatio = max(0.60, min(sideWallDepthRatio, 0.95))
        let lowerArcStartY = r.minY + (h * depthRatio)
        let maxBottomRadiusFromDepth = max(0, r.maxY - lowerArcStartY)
        let maxBottomRadiusFromWidth = w * 0.5
        let targetBottomRadius = h * bottomCornerRadiusRatio
        let bottomRadius = max(
            0,
            min(targetBottomRadius, min(maxBottomRadiusFromDepth, maxBottomRadiusFromWidth))
        )

        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - bottomRadius))
        if bottomRadius > 0 {
            p.addArc(
                center: CGPoint(x: r.maxX - bottomRadius, y: r.maxY - bottomRadius),
                radius: bottomRadius,
                startAngle: .degrees(0),
                endAngle: .degrees(90),
                clockwise: false
            )
        } else {
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        }

        p.addLine(to: CGPoint(x: r.minX + bottomRadius, y: r.maxY))
        if bottomRadius > 0 {
            p.addArc(
                center: CGPoint(x: r.minX + bottomRadius, y: r.maxY - bottomRadius),
                radius: bottomRadius,
                startAngle: .degrees(90),
                endAngle: .degrees(180),
                clockwise: false
            )
        } else {
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }

        p.addLine(to: CGPoint(x: r.minX, y: r.minY))
        p.closeSubpath()
        return p
    }

    func inset(by amount: CGFloat) -> some InsettableShape {
        var s = self
        s.insetAmount += amount
        return s
    }
}

struct OverlayView: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject private var vf = VoiceFollowController.shared
    @State private var isHovering = false
    @State private var autoHideControls = false
    @State private var hideTask: Task<Void, Never>?

    private var isActivelyPrompting: Bool {
        model.isRunning || vf.isListening
    }

    private var controlsVisible: Bool {
        !model.isCountingDown && (!autoHideControls || isHovering || !isActivelyPrompting)
    }

    /// True when any bottom status strip or timer is visible so we reserve footer room.
    private var hasFooterHUD: Bool {
        if model.inlineSummarySession != nil { return true }
        if model.timerMode != .off && model.hasStartedSession && !model.isCountingDown { return true }
        switch vf.engineBadge {
        case .idle: return false
        case .onDeviceFast, .localWhisper: return vf.cursor == 0
        default: return true
        }
    }

    var body: some View {
        let shape = AppleNotchShape()
        let hideTopStrokeHeight: CGFloat = 2
        let safeNotch = CGFloat(model.activeNotchSafeTopInset)
        // If screen has a physical camera cutout and width is narrow (< 620), place controls below the camera housing so center notch never blocks clicks!
        let controlsTopOffset: CGFloat = (safeNotch > 0 && model.overlayWidth < 620) ? (safeNotch + 4) : 7
        let topPad: CGFloat = controlsVisible
            ? (controlsTopOffset + 38)
            : max(18, safeNotch + 6)
        let bottomPad: CGFloat = hasFooterHUD ? 32 : 14

        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .withinWindow)
                .clipShape(shape)
                .opacity(0.0)

            shape
                .fill(Color(.sRGB, red: 0, green: 0, blue: 0, opacity: model.backgroundOpacity))

            shape
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
                .mask(
                    VStack(spacing: 0) {
                        Color.clear.frame(height: hideTopStrokeHeight)
                        Color.white
                    }
                )

            PrompterContentSurface(
                model: model,
                vf: vf,
                fontSize: CGFloat(model.fontSize),
                voiceAnchorFraction: 0.22
            )
            .padding(.horizontal, 20)
            .padding(.top, topPad)
            .padding(.bottom, bottomPad)
            .animation(.easeOut(duration: 0.22), value: topPad)
            .animation(.easeOut(duration: 0.18), value: bottomPad)
            .clipShape(Rectangle())

            EyeLineAnchorView(visible: isActivelyPrompting && model.readingMode != .cue && !model.miniPrompterEnabled,
                              topOffset: topPad + CGFloat(model.fontSize) * 0.75)

            if controlsVisible {
                PrompterControlsBar(
                    model: model,
                    isFloating: false,
                    availableWidth: CGFloat(model.overlayWidth)
                )
                .padding(.horizontal, 10)
                .padding(.top, controlsTopOffset)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.opacity)
            }

            PrompterOverlaysHUD(model: model, vf: vf)

            PrompterProgressStreamline(model: model, vf: vf)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)

            if model.isCountingDown {
                ZStack {
                    Color.black.opacity(0.92)
                    Text("\(model.countdownRemaining)")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .clipShape(shape)
                .allowsHitTesting(false)
            }
        }
        .frame(width: model.overlayWidth,
               height: NotchLayout.height(base: model.overlayHeight,
                                          voiceActive: vf.isListening,
                                          voiceHeight: model.voiceFollowNotchHeight,
                                          cueActive: model.readingMode == .cue,
                                          cueHeight: model.cueNotchHeight,
                                          miniActive: model.miniPrompterEnabled
                                              && model.readingMode != .cue
                                              && !vf.isListening,
                                          miniFontSize: model.fontSize))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.16)) { isHovering = hovering }
            scheduleAutoHideIfNeeded()
        }
        .onChange(of: isActivelyPrompting) { _, _ in
            scheduleAutoHideIfNeeded()
        }
    }

    private func scheduleAutoHideIfNeeded() {
        hideTask?.cancel()
        if isActivelyPrompting && !isHovering {
            hideTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, isActivelyPrompting, !isHovering else { return }
                withAnimation(.easeInOut(duration: 0.25)) { autoHideControls = true }
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) { autoHideControls = false }
        }
    }
}

/// First-class free-floating, draggable/resizable prompter window content (ideal for Mac mini & external monitors).
struct FloatingView: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject private var vf = VoiceFollowController.shared
    @State private var isHovering = false
    @State private var autoHideControls = false
    @State private var hideTask: Task<Void, Never>?

    private let corner: CGFloat = 16

    private var isActivelyPrompting: Bool {
        model.isRunning || vf.isListening
    }

    private var controlsVisible: Bool {
        !model.isCountingDown && (!autoHideControls || isHovering || !isActivelyPrompting)
    }

    private var hasFooterHUD: Bool {
        if model.inlineSummarySession != nil { return true }
        if model.timerMode != .off && model.hasStartedSession && !model.isCountingDown { return true }
        switch vf.engineBadge {
        case .idle: return false
        case .onDeviceFast, .localWhisper: return vf.cursor == 0
        default: return true
        }
    }

    var body: some View {
        GeometryReader { geo in
            let font: CGFloat = model.adaptiveFontSize
                ? max(14, min(64, geo.size.width / 22))
                : CGFloat(model.fontSize)
            let topPad: CGFloat = controlsVisible ? 42 : 14
            let bottomPad: CGFloat = hasFooterHUD ? 32 : 14

            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                    .opacity(model.floatingOpacity < 0.99 ? 1.0 : 0.0)

                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(Color.black.opacity(model.floatingOpacity))

                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Color.white.opacity(isHovering ? 0.18 : 0.09), lineWidth: 1)
                    .allowsHitTesting(false)

                PrompterContentSurface(
                    model: model,
                    vf: vf,
                    fontSize: font,
                    voiceAnchorFraction: 0.24
                )
                .padding(.horizontal, 20)
                .padding(.top, topPad)
                .padding(.bottom, bottomPad)
                .animation(.easeOut(duration: 0.22), value: topPad)
                .animation(.easeOut(duration: 0.18), value: bottomPad)
                .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))

                EyeLineAnchorView(visible: isActivelyPrompting && model.readingMode != .cue && !model.miniPrompterEnabled,
                                  topOffset: topPad + font * 0.85)

                if controlsVisible {
                    PrompterControlsBar(
                        model: model,
                        isFloating: true,
                        availableWidth: geo.size.width
                    )
                    .padding(.horizontal, 9)
                    .padding(.top, 7)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .transition(.opacity)
                }

                PrompterOverlaysHUD(model: model, vf: vf)

                PrompterProgressStreamline(model: model, vf: vf)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .allowsHitTesting(false)

                if isHovering {
                    ResizeCornerGrip()
                        .padding(6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        .allowsHitTesting(false)
                }

                if model.isCountingDown {
                    ZStack {
                        Color.black.opacity(0.92)
                        Text("\(model.countdownRemaining)")
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                    .allowsHitTesting(false)
                }
            }
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.16)) { isHovering = hovering }
                scheduleAutoHideIfNeeded()
            }
            .onChange(of: isActivelyPrompting) { _, _ in
                scheduleAutoHideIfNeeded()
            }
        }
    }

    private func scheduleAutoHideIfNeeded() {
        hideTask?.cancel()
        if isActivelyPrompting && !isHovering {
            hideTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, isActivelyPrompting, !isHovering else { return }
                withAnimation(.easeInOut(duration: 0.25)) { autoHideControls = true }
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) { autoHideControls = false }
        }
    }
}

/// Sleek 2pt reading progress streamline along the bottom edge across all 4 modes.
private struct PrompterProgressStreamline: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject var vf: VoiceFollowController

    private var fraction: Double {
        if vf.isListening {
            return vf.progressFraction
        }
        if model.readingMode == .cue {
            let count = model.cueScript.sections.count
            guard count > 0 else { return 0 }
            return Double(min(count, model.activeSectionIndex + 1)) / Double(count)
        }
        if model.hasStartedSession || model.isRunning {
            return model.liveScrollProgress
        }
        return 0
    }

    var body: some View {
        GeometryReader { geo in
            let p = min(1.0, max(0.0, fraction))
            if p > 0.005 {
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 2)
                    Capsule()
                        .fill(vf.isListening ? Color.green.opacity(0.82) : Color.white.opacity(0.45))
                        .frame(width: max(4, geo.size.width * CGFloat(p)), height: 2)
                        .animation(.easeOut(duration: 0.15), value: p)
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 2)
            }
        }
        .frame(height: 6)
    }
}

/// Shared content surface across Notch and Floating windows — supports anti-eye-scan
/// centered column cap (`constrainReadingWidth`) and optical glass mirror flip (`mirrorHorizontally`).
private struct PrompterContentSurface: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject var vf: VoiceFollowController
    let fontSize: CGFloat
    let voiceAnchorFraction: CGFloat

    private var isScriptEmpty: Bool {
        model.script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// ~15 CJK characters wide when anti-eye-scan column constraint is enabled.
    private var maxReadingColumnWidth: CGFloat? {
        guard model.constrainReadingWidth, !isScriptEmpty, !model.miniPrompterEnabled else { return nil }
        return max(300, min(560, fontSize * 16.5))
    }

    var body: some View {
        Group {
            if isScriptEmpty {
                InteractiveEmptyPrompterView(model: model)
            } else {
                ZStack {
                    if vf.isListening {
                        FollowingPrompterView(vf: vf, fontSize: fontSize, anchorFraction: voiceAnchorFraction)
                    } else if model.readingMode == .cue {
                        CueCardView(model: model, fontSize: fontSize)
                            .overlay { GestureCaptureLayer(model: model) }
                    } else if model.miniPrompterEnabled {
                        MiniPrompterView(model: model, fontSize: fontSize)
                            .overlay { GestureCaptureLayer(model: model) }
                    } else if model.cueScript.hasStructure && !model.cueScript.hasSpoken {
                        CueEnterHintView()
                    } else {
                        PrompterScroller(model: model, fontSize: fontSize)
                            .overlay { GestureCaptureLayer(model: model) }
                    }
                }
                .frame(maxWidth: maxReadingColumnWidth ?? .infinity)
                .frame(maxWidth: .infinity, alignment: .center)
                .scaleEffect(x: model.mirrorHorizontally ? -1 : 1, y: 1)
            }
        }
    }
}

private struct EyeLineAnchorView: View {
    let visible: Bool
    let topOffset: CGFloat

    var body: some View {
        Group {
            if visible {
                HStack(spacing: 0) {
                    Capsule()
                        .fill(Color.green.opacity(0.65))
                        .frame(width: 3, height: 16)
                        .padding(.leading, 6)
                        .padding(.top, topOffset)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
    }
}

private struct InteractiveEmptyPrompterView: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject private var lm = LocalizationManager.shared

    var body: some View {
        VStack(spacing: 10) {
            Text(lm.l(.scrollEmpty))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))

            HStack(spacing: 8) {
                emptyPill(symbol: "doc.on.clipboard", title: lm.l(.emptyActionPaste)) {
                    if let text = NSPasteboard.general.string(forType: .string) {
                        model.pasteScript(text)
                    }
                }
                emptyPill(symbol: "square.and.pencil", title: lm.l(.emptyActionWorkspace)) {
                    NotificationCenter.default.post(name: .cueflowOpenScriptEditor, object: nil)
                }
                emptyPill(symbol: "sparkles", title: lm.l(.emptyActionAI)) {
                    NotificationCenter.default.post(name: .cueflowOpenScriptStudio, object: nil)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func emptyPill(symbol: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
                Text(title).font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.92))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// Arbitrated single-row footer HUD so status strips, session summaries, and timers never overlap!
private struct PrompterOverlaysHUD: View {
    @ObservedObject var model: PrompterModel
    @ObservedObject var vf: VoiceFollowController
    @ObservedObject private var lm = LocalizationManager.shared

    var body: some View {
        ZStack {
            ScriptFlashBanner(model: model)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .allowsHitTesting(false)

            // Arbitrated bottom row
            HStack(spacing: 8) {
                if let summary = model.inlineSummarySession {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.system(size: 11))
                        Text(lm.l(.summaryInlineFormat,
                                  TimeFormat.clock(summary.duration),
                                  summary.words,
                                  Int(summary.avgWordsPerMin)))
                            .font(.system(size: 11, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.95))
                            .lineLimit(1)
                        Button {
                            model.dismissInlineSummary()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.84), in: Capsule())
                    .overlay(Capsule().stroke(Color.green.opacity(0.35), lineWidth: 1))
                } else {
                    VoiceFollowInlineStatusStrip(vf: vf)
                }

                Spacer(minLength: 4)

                TimerBadge(model: model)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }
}

private struct VoiceFollowInlineStatusStrip: View {
    @ObservedObject var vf: VoiceFollowController
    @ObservedObject private var lm = LocalizationManager.shared
    @State private var dismissedCloudHint = false

    var body: some View {
        Group {
            switch vf.engineBadge {
            case .idle:
                EmptyView()
            case .preparing:
                badgePill(dotColor: .yellow, text: vf.status.isEmpty ? "…" : vf.status)
                    .allowsHitTesting(false)
            case .onDeviceFast:
                if vf.cursor == 0 {
                    badgePill(dotColor: .green, text: lm.l(.vfBadgeOnDevice) + " · " + lm.l(.vfClickToSeekHint))
                        .allowsHitTesting(false)
                }
            case .localWhisper:
                if vf.cursor == 0 {
                    badgePill(dotColor: .green, text: lm.l(.vfBadgeLocalWhisper) + " · " + lm.l(.vfClickToSeekHint))
                        .allowsHitTesting(false)
                }
            case .cloudFallback:
                if !dismissedCloudHint {
                    HStack(spacing: 6) {
                        Circle().fill(Color.orange).frame(width: 6, height: 6)
                        Text(lm.l(.vfBadgeCloudWarn))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineLimit(1)
                        if WhisperKitEngine.hasBundledModel {
                            actionChip(lm.l(.vfActionUseLocalWhisper)) {
                                vf.switchToLocalWhisperNow()
                            }
                        }
                        actionChip(lm.l(.vfActionOpenDictation)) {
                            vf.openSystemDictationSettings()
                        }
                        Button {
                            dismissedCloudHint = true
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Color.black.opacity(0.84), in: Capsule())
                    .overlay(Capsule().stroke(Color.orange.opacity(0.45), lineWidth: 1))
                }
            case .permissionDenied:
                HStack(spacing: 6) {
                    Image(systemName: "mic.slash.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.red)
                    actionChip(lm.l(.vfActionOpenPrivacy)) {
                        vf.openSystemPrivacySettings()
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(Color.black.opacity(0.84), in: Capsule())
                .overlay(Capsule().stroke(Color.red.opacity(0.45), lineWidth: 1))
            case .failed(let msg):
                badgePill(dotColor: .red, text: msg)
                    .allowsHitTesting(false)
            }
        }
        .onChange(of: vf.isListening) { _, listening in
            if listening { dismissedCloudHint = false }
        }
    }

    private func badgePill(dotColor: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(dotColor).frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.82))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(Color.black.opacity(0.68), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func actionChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Color.orange, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct ResizeCornerGrip: View {
    var body: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.white.opacity(0.32))
            .rotationEffect(.degrees(90))
    }
}

/// Responsive transport/controls bar — adapts gracefully down to 320pt narrow columns!
struct PrompterControlsBar: View {
    @ObservedObject var model: PrompterModel
    var isFloating: Bool = false
    var availableWidth: CGFloat = 600
    @ObservedObject private var lm = LocalizationManager.shared
    @ObservedObject private var vf = VoiceFollowController.shared

    /// Below 520pt, unselected mode pills collapse to icon-only so narrow columns never collide.
    private var isCompactWidth: Bool { availableWidth < 520 }
    /// Below 400pt, ultra-compact speed badge omits unit suffix.
    private var isUltraCompact: Bool { availableWidth < 405 }

    private var activeExperienceMode: PrompterModel.PrompterExperienceMode {
        if vf.isListening { return .voice }
        if model.readingMode == .cue { return .cue }
        if model.miniPrompterEnabled { return .mini }
        return .scroll
    }

    private func switchMode(_ target: PrompterModel.PrompterExperienceMode) {
        model.dismissInlineSummary()
        switch target {
        case .scroll:
            if vf.isListening { vf.stop() }
            if model.readingMode == .cue { model.exitCueMode() }
            model.miniPrompterEnabled = false
        case .voice:
            if vf.isListening {
                vf.stop()
            } else {
                model.stop()
                if model.readingMode == .cue { model.exitCueMode() }
                Task { await vf.start(scriptText: model.cueScript.spokenOnly, engine: model.voiceEngine) }
            }
        case .cue:
            if vf.isListening { vf.stop() }
            if model.readingMode == .cue {
                model.exitCueMode()
            } else {
                model.enterCueMode()
            }
        case .mini:
            if vf.isListening { vf.stop() }
            if model.readingMode == .cue { model.exitCueMode() }
            model.miniPrompterEnabled = true
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            // Left: Responsive 4-mode capsule switcher
            HStack(spacing: 2.5) {
                modeChip(.scroll, symbol: "arrow.up.and.down.text.horizontal", label: lm.l(.modeScrollShort))
                voiceModeChip()
                modeChip(.cue, symbol: "list.bullet.rectangle", label: lm.l(.modeCueShort))
                modeChip(.mini, symbol: "rectangle.compress.vertical", label: lm.l(.modeMiniShort))
            }
            .padding(.horizontal, 4.5)
            .padding(.vertical, 3.5)
            .background(Color.black.opacity(0.75), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))

            Spacer(minLength: 4)

            // Right: Contextual transport + quick layout/eye-calibration menu + safe hide
            HStack(spacing: 4) {
                if activeExperienceMode == .cue {
                    OverlayControlButton(symbol: "chevron.left") {
                        model.cuePrevSection()
                    }
                    .help(lm.l(.scPrevPoint))

                    OverlayControlButton(symbol: "chevron.right") {
                        model.cueNextSection()
                    }
                    .help(lm.l(.scNextPoint))
                } else if activeExperienceMode != .voice {
                    OverlayControlButton(
                        symbol: (model.isRunning || model.isCountingDown) ? "pause.fill" : "play.fill",
                        isActive: model.isRunning || model.isCountingDown
                    ) {
                        model.dismissInlineSummary()
                        model.toggleRunning()
                    }
                    .help((model.isRunning || model.isCountingDown) ? lm.l(.menuPause) : lm.l(.ovStartAutoScroll))

                    if !isUltraCompact {
                        OverlayControlButton(symbol: "arrow.counterclockwise") {
                            model.resetScroll()
                        }
                        .help(lm.l(.ovResetTop))
                    }

                    HStack(spacing: 1.5) {
                        OverlayControlButton(symbol: "minus", repeatWhilePressed: true) {
                            model.adjustSpeed(delta: -PrompterModel.speedStep)
                        }
                        .help(lm.l(.ovDecreaseSpeed))

                        Text(isCompactWidth
                             ? "\(model.currentEstimatedUnitsPerMinute)"
                             : lm.l(.speedUPMFormat, model.currentEstimatedUnitsPerMinute))
                            .font(.system(size: 10, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.78))
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 2)

                        OverlayControlButton(symbol: "plus", repeatWhilePressed: true) {
                            model.adjustSpeed(delta: PrompterModel.speedStep)
                        }
                        .help(lm.l(.ovIncreaseSpeed))
                    }
                } else {
                    OverlayControlButton(symbol: "arrow.counterclockwise") {
                        let text = model.cueScript.spokenOnly
                        let eng = model.voiceEngine
                        vf.stop()
                        Task { await vf.start(scriptText: text, engine: eng) }
                    }
                    .help(lm.l(.ovResetTop))
                }

                // Quick layout, anti-eye-scan column presets, mirror & webcam eye calibration menu
                Menu {
                    if isFloating {
                        Button(lm.l(.floatSnapTopCenter)) { model.snapFloatingWindow(to: .topCenter) }
                        Button(lm.l(.floatSnapTopLeft)) { model.snapFloatingWindow(to: .topLeft) }
                        Button(lm.l(.floatSnapTopRight)) { model.snapFloatingWindow(to: .topRight) }
                        Divider()
                        Button(lm.l(.widthPresetNarrow)) {
                            model.floatingWidth = 440
                            model.snapFloatingWindow(to: .topCenter)
                        }
                        Button(lm.l(.widthPresetStandard)) {
                            model.floatingWidth = 640
                            model.snapFloatingWindow(to: .topCenter)
                        }
                        Button(lm.l(.widthPresetWide)) {
                            model.floatingWidth = 840
                            model.snapFloatingWindow(to: .topCenter)
                        }
                        Divider()
                        Button(lm.l(.opacityPreset100)) { model.floatingOpacity = 0.98 }
                        Button(lm.l(.opacityPreset88)) { model.floatingOpacity = 0.88 }
                        Button(lm.l(.opacityPreset72)) { model.floatingOpacity = 0.72 }
                        Button(lm.l(.opacityPreset55)) { model.floatingOpacity = 0.55 }
                        Divider()
                    }
                    Button {
                        model.constrainReadingWidth.toggle()
                    } label: {
                        HStack {
                            Text(lm.l(.toggleConstrainWidth))
                            if model.constrainReadingWidth { Image(systemName: "checkmark") }
                        }
                    }
                    Button {
                        model.mirrorHorizontally.toggle()
                    } label: {
                        HStack {
                            Text(lm.l(.toggleMirrorMode))
                            if model.mirrorHorizontally { Image(systemName: "checkmark") }
                        }
                    }
                    Button(lm.l(.camCalibMenu)) {
                        CameraCalibrationWindowController.shared.show()
                    }
                    Divider()
                    if isFloating {
                        Button(lm.l(.displayModeNotch)) { model.selectDisplayMode(.notch) }
                    } else {
                        Button(lm.l(.displayModeFloating)) { model.selectDisplayMode(.floating) }
                    }
                } label: {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 22, height: 22)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help(lm.l(.camCalibMenu))

                OverlayControlButton(symbol: "square.and.pencil") {
                    NotificationCenter.default.post(name: .cueflowOpenScriptEditor, object: nil)
                }
                .help(lm.l(.ovEditScript))

                OverlayControlButton(symbol: "eye.slash") {
                    model.isOverlayVisible = false
                }
                .help(lm.l(.ovHideWindow))
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3.5)
            .background(Color.black.opacity(0.75), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
        }
    }

    private func modeChip(_ mode: PrompterModel.PrompterExperienceMode, symbol: String, label: String) -> some View {
        let selected = activeExperienceMode == mode
        let showText = selected || !isCompactWidth
        return Button {
            switchMode(mode)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .semibold))
                if showText {
                    Text(label)
                        .font(.system(size: 10.5, weight: selected ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .foregroundStyle(selected ? Color.black : Color.white.opacity(0.86))
            .padding(.horizontal, showText ? 6.5 : 5.5)
            .padding(.vertical, 3.5)
            .background(selected ? Color.white : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .help(label)
    }

    private func voiceModeChip() -> some View {
        let selected = activeExperienceMode == .voice
        let showText = selected || !isCompactWidth
        let levelScale = 1.0 + CGFloat(min(0.45, vf.audioLevel * 0.6))
        return Button {
            switchMode(.voice)
        } label: {
            HStack(spacing: 3.5) {
                ZStack {
                    if selected {
                        Circle()
                            .fill(Color.green.opacity(0.32))
                            .frame(width: 12, height: 12)
                            .scaleEffect(levelScale)
                            .animation(.easeOut(duration: 0.08), value: vf.audioLevel)
                    }
                    Image(systemName: selected ? "mic.fill" : "mic")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(selected ? Color.green : Color.white.opacity(0.86))
                }
                if showText {
                    Text(lm.l(.modeVoiceShort))
                        .font(.system(size: 10.5, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Color.green : Color.white.opacity(0.86))
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, showText ? 6.5 : 5.5)
            .padding(.vertical, 3.5)
            .background(selected ? Color.green.opacity(0.18) : Color.clear, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(selected ? Color.green.opacity(0.55) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(selected ? lm.l(.ovVoiceStop) : lm.l(.ovVoiceStart))
    }
}

struct PrompterScroller: View {
    @ObservedObject var model: PrompterModel
    let fontSize: CGFloat

    var body: some View {
        ScrollingTextView(
            text: model.cueScript.spokenOnly,
            fontSize: fontSize,
            speedPointsPerSecond: model.speedPointsPerSecond,
            isRunning: model.isRunning,
            hasStartedSession: model.hasStartedSession,
            resetToken: model.resetToken,
            jumpBackToken: model.jumpBackToken,
            jumpBackDistancePoints: model.jumpBackDistancePoints,
            manualScrollToken: model.manualScrollToken,
            manualScrollDeltaPoints: model.manualScrollDeltaPoints,
            fadeFraction: CGFloat(model.edgeFadeFraction),
            backgroundOpacity: model.displayMode == .floating ? model.floatingOpacity : model.backgroundOpacity,
            isHovering: false,
            scrollMode: model.scrollMode,
            savedScrollPhaseForResume: model.savedScrollPhaseForResume,
            onSaveScrollPhaseForResume: { phase in
                model.saveScrollPhaseForResume(phase)
            },
            onReachedEnd: {
                if model.isRunning {
                    model.markReachedEndInStopMode()
                }
            },
            onProgress: { p in
                if abs(model.liveScrollProgress - p) > 0.004 {
                    model.liveScrollProgress = p
                }
            }
        )
    }
}

private struct ScriptFlashBanner: View {
    @ObservedObject var model: PrompterModel
    @State private var visible = false
    @State private var title = ""
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        Group {
            if visible {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.82), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                    .transition(.opacity)
            }
        }
        .onChange(of: model.scriptFlashToken) { _, _ in
            title = model.scriptFlashTitle
            withAnimation(.easeOut(duration: 0.15)) { visible = true }
            hideTask?.cancel()
            hideTask = Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    withAnimation(.easeIn(duration: 0.3)) { visible = false }
                }
            }
        }
    }
}

private struct OverlayControlButton: View {
    let symbol: String
    var isActive: Bool = false
    var repeatWhilePressed: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            if !repeatWhilePressed { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .contentShape(Circle())
        }
        .buttonStyle(
            OverlayCircleButtonStyle(
                isActive: isActive,
                repeatWhilePressed: repeatWhilePressed,
                repeatAction: action
            )
        )
    }
}

private struct OverlayCircleButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var repeatWhilePressed: Bool = false
    var repeatAction: (() -> Void)?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Circle()
                    .fill(Color.white.opacity(configuration.isPressed || isActive ? 0.22 : 0.10))
            )
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            )
            .background {
                if repeatWhilePressed {
                    RepeatWhileHeldHelper(
                        isPressed: configuration.isPressed,
                        action: repeatAction ?? {}
                    )
                }
            }
    }
}

private struct RepeatWhileHeldHelper: View {
    let isPressed: Bool
    let action: () -> Void

    @State private var repeatTask: Task<Void, Never>?

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onChange(of: isPressed) { _, pressed in
                if pressed {
                    action()
                    startRepeating()
                } else {
                    stopRepeating()
                }
            }
            .onDisappear { stopRepeating() }
    }

    private func startRepeating() {
        stopRepeating()
        repeatTask = Task {
            try? await Task.sleep(nanoseconds: 280_000_000)
            while !Task.isCancelled {
                await MainActor.run { action() }
                try? await Task.sleep(nanoseconds: 85_000_000)
            }
        }
    }

    private func stopRepeating() {
        repeatTask?.cancel()
        repeatTask = nil
    }
}

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

struct GestureCaptureLayer: View {
    @ObservedObject var model: PrompterModel

    var body: some View {
        TrackpadScrollCaptureView(
            onContinuousVertical: { delta in
                if model.readingMode != .cue {
                    model.handleManualScroll(deltaPoints: delta)
                }
            },
            onHorizontalStep: { dir in
                guard model.gestureControlEnabled else { return }
                model.handleHorizontalGesture(dir)
                Self.haptic()
            },
            onVerticalStep: { step in
                guard model.gestureControlEnabled, model.readingMode == .cue else { return }
                model.handleVerticalDiscrete(step)
                Self.haptic()
            }
        )
    }

    private static func haptic() {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
}

struct TrackpadScrollCaptureView: NSViewRepresentable {
    var onContinuousVertical: (CGFloat) -> Void
    var onHorizontalStep: (PrompterModel.GestureDirection) -> Void
    var onVerticalStep: (Int) -> Void

    func makeNSView(context: Context) -> ScrollCaptureNSView {
        let view = ScrollCaptureNSView()
        view.onContinuousVertical = onContinuousVertical
        view.onHorizontalStep = onHorizontalStep
        view.onVerticalStep = onVerticalStep
        return view
    }

    func updateNSView(_ nsView: ScrollCaptureNSView, context: Context) {
        nsView.onContinuousVertical = onContinuousVertical
        nsView.onHorizontalStep = onHorizontalStep
        nsView.onVerticalStep = onVerticalStep
    }
}

final class ScrollCaptureNSView: NSView {
    var onContinuousVertical: ((CGFloat) -> Void)?
    var onHorizontalStep: ((PrompterModel.GestureDirection) -> Void)?
    var onVerticalStep: ((Int) -> Void)?

    private enum Axis { case undetermined, horizontal, vertical }

    private var accX: CGFloat = 0
    private var accY: CGFloat = 0
    private var axis: Axis = .undetermined
    private var firedDiscrete = false
    private var lastEventTime: TimeInterval = 0
    private let axisDecision: CGFloat = 8
    private let stepThreshold: CGFloat = 40

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func scrollWheel(with event: NSEvent) {
        let rawX = event.hasPreciseScrollingDeltas ? event.scrollingDeltaX : event.deltaX * 10
        let rawY = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.deltaY * 10

        let now = event.timestamp
        if event.phase.contains(.began) || (now - lastEventTime) > 0.15 {
            accX = 0; accY = 0; axis = .undetermined; firedDiscrete = false
        }
        lastEventTime = now
        accX += rawX
        accY += rawY

        if axis == .undetermined, max(abs(accX), abs(accY)) >= axisDecision {
            axis = abs(accX) > abs(accY) ? .horizontal : .vertical
        }

        if axis == .vertical {
            let semanticY = event.isDirectionInvertedFromDevice ? rawY : -rawY
            onContinuousVertical?(semanticY)
        }

        if !firedDiscrete {
            if axis == .horizontal && abs(accX) >= stepThreshold {
                let semanticX = event.isDirectionInvertedFromDevice ? accX : -accX
                onHorizontalStep?(semanticX > 0 ? .right : .left)
                firedDiscrete = true
            } else if axis == .vertical && abs(accY) >= stepThreshold {
                let semanticY = event.isDirectionInvertedFromDevice ? accY : -accY
                onVerticalStep?(semanticY < 0 ? 1 : -1)
                firedDiscrete = true
            }
        }

        if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            accX = 0; accY = 0; axis = .undetermined; firedDiscrete = false
        }
    }
}
