//
//  OnboardingView.swift
//  Cueflow (随读)
//
//  60-second first-launch interactive Welcome Guide tailored automatically to
//  whether the user is on a Mac mini / external monitor or a notched MacBook.
//

import AppKit
import AVFoundation
import Speech
import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void

    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var lm = LocalizationManager.shared
    @State private var permissionsGranted: Bool = false
    @State private var requestingPermissions: Bool = false

    private var hasNotchScreen: Bool {
        NSScreen.currentDescriptors.contains(where: \.hasHardwareNotch)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(lm.l(.onbTitle))
                        .font(.title2.weight(.bold))
                    Text(lm.l(.onbSubtitle))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            // Card 1: Hardware-adapted window mode
            guideCard(
                icon: model.displayMode == .floating ? "macwindow.on.rectangle" : "macbook",
                tint: .blue,
                title: lm.l(.onbStep1Title),
                description: hasNotchScreen ? lm.l(.onbStep1NotchDesc) : lm.l(.onbStep1MacMiniDesc)
            ) {
                Picker("", selection: Binding(
                    get: { model.displayMode },
                    set: {
                        model.isOverlayVisible = true
                        model.selectDisplayMode($0)
                    }
                )) {
                    Text(lm.language == .en ? "Floating Window" : "自由悬浮窗").tag(PrompterModel.DisplayMode.floating)
                    Text(lm.language == .en ? "Notch Overlay" : "顶部刘海融合").tag(PrompterModel.DisplayMode.notch)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 280)
            }

            // Card 2: Voice Follow permissions & offline acceleration
            guideCard(
                icon: "waveform.badge.mic",
                tint: .green,
                title: lm.l(.onbStep2Title),
                description: lm.l(.onbStep2Desc)
            ) {
                HStack(spacing: 10) {
                    if permissionsGranted {
                        Label(lm.l(.onbMicReady), systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    } else {
                        Button {
                            requestVoicePermissions()
                        } label: {
                            Label(lm.l(.onbTestMicBtn), systemImage: "mic.fill")
                        }
                        .controlSize(.small)
                        .disabled(requestingPermissions)
                    }

                    Button(lm.l(.vfActionOpenDictation)) {
                        VoiceFollowController.shared.openSystemDictationSettings()
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }

            // Card 3: Core shortcuts & zero-distraction recording
            guideCard(
                icon: "command.square.fill",
                tint: .indigo,
                title: lm.l(.onbStep3Title),
                description: lm.l(.onbStep3Desc)
            ) {
                EmptyView()
            }

            Spacer(minLength: 4)

            HStack {
                Spacer()
                Button {
                    onFinish()
                } label: {
                    Text(lm.l(.onbFinishBtn))
                        .font(.headline)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560)
        .onAppear {
            refreshPermissionState()
        }
    }

    private func guideCard<Extra: View>(
        icon: String,
        tint: Color,
        title: String,
        description: String,
        @ViewBuilder extra: () -> Extra
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.14))
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                extra()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.06)))
    }

    private func refreshPermissionState() {
        let mic = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let speech = SFSpeechRecognizer.authorizationStatus() == .authorized
        permissionsGranted = mic && speech
    }

    private func requestVoicePermissions() {
        requestingPermissions = true
        Task { @MainActor in
            let mic = await AppleSpeechEngine.requestMicrophoneAccess()
            let speech = await AppleSpeechEngine.requestSpeechAuthorization()
            permissionsGranted = mic && speech
            requestingPermissions = false
        }
    }
}

@MainActor
final class OnboardingWindowController: NSWindowController {
    static let shared = OnboardingWindowController()
    static let completedKey = "hasCompletedOnboardingV2"

    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 520),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L(.onbTitle)
        window.isReleasedWhenClosed = false
        window.level = .normal
        super.init(window: window)

        let root = OnboardingView { [weak self] in
            UserDefaults.standard.set(true, forKey: Self.completedKey)
            self?.window?.close()
            WorkspaceWindowController.shared.show(tab: .scripts)
        }
        let hosting = NSHostingController(rootView: root)
        window.contentViewController = hosting
        window.setContentSize(hosting.view.fittingSize)
        window.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        window?.title = L(.onbTitle)
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.center()
        window?.makeKeyAndOrderFront(nil)
    }
}
