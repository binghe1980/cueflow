//
//  CameraCalibrationWindow.swift
//  Cueflow
//
//  Live local-only webcam eye-contact calibration window. Lets creators check
//  their gaze angle while reading the prompter and fine-tune column width & font
//  size in real time. Hidden from screen sharing (`sharingType = .none`) and
//  immediately releases the camera hardware when closed.
//

import AppKit
import AVFoundation
import SwiftUI

@MainActor
final class CameraPreviewModel: ObservableObject {
    @Published var isAvailable: Bool = false
    let session = AVCaptureSession()
    private var configured = false

    func start() {
        Task { @MainActor in
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            let authorized: Bool
            if status == .authorized {
                authorized = true
            } else if status == .notDetermined {
                authorized = await AVCaptureDevice.requestAccess(for: .video)
            } else {
                authorized = false
            }
            guard authorized, let device = AVCaptureDevice.default(for: .video) else {
                isAvailable = false
                return
            }
            if !configured {
                session.beginConfiguration()
                session.sessionPreset = .medium
                if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
                    session.addInput(input)
                    configured = true
                }
                session.commitConfiguration()
            }
            guard configured else {
                isAvailable = false
                return
            }
            isAvailable = true
            let s = session
            DispatchQueue.global(qos: .userInitiated).async {
                if !s.isRunning { s.startRunning() }
            }
        }
    }

    func stop() {
        let s = session
        DispatchQueue.global(qos: .userInitiated).async {
            if s.isRunning { s.stopRunning() }
        }
    }
}

private struct CameraPreviewLayerView: NSViewRepresentable {
    let session: AVCaptureSession

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        if let conn = preview.connection, conn.isVideoMirroringSupported {
            conn.automaticallyAdjustsVideoMirroring = false
            conn.isVideoMirrored = true
        }
        view.layer = preview
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let preview = nsView.layer as? AVCaptureVideoPreviewLayer,
           let conn = preview.connection, conn.isVideoMirroringSupported {
            conn.automaticallyAdjustsVideoMirroring = false
            conn.isVideoMirrored = true
        }
    }
}

struct CameraCalibrationView: View {
    @ObservedObject var cam: CameraPreviewModel
    var onClose: () -> Void

    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var lm = LocalizationManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black)

                if cam.isAvailable {
                    CameraPreviewLayerView(session: cam.session)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Subtle eye-level guide crosshair
                    VStack(spacing: 0) {
                        Spacer().frame(height: 76)
                        HStack(spacing: 8) {
                            Rectangle().fill(Color.green.opacity(0.45)).frame(height: 1)
                            Circle().stroke(Color.green.opacity(0.75), lineWidth: 1.5).frame(width: 10, height: 10)
                            Rectangle().fill(Color.green.opacity(0.45)).frame(height: 1)
                        }
                        .padding(.horizontal, 24)
                        Spacer()
                    }
                    .allowsHitTesting(false)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "video.slash.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.6))
                        Text(lm.l(.camCalibNoCam))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                }
            }
            .frame(height: 220)

            Text(lm.l(.camCalibHint))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                HStack {
                    Text(lm.l(.fieldFontSize)).font(.caption).frame(width: 72, alignment: .leading)
                    Slider(value: $model.fontSize, in: 14...44, step: 1).controlSize(.small)
                    Text("\(Int(model.fontSize))pt").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 44, alignment: .trailing)
                }

                if model.displayMode == .floating {
                    HStack {
                        Text(lm.l(.fieldOverlayWidth)).font(.caption).frame(width: 72, alignment: .leading)
                        Slider(value: $model.floatingWidth, in: 340...1000, step: 10).controlSize(.small)
                        Text("\(Int(model.floatingWidth))").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 44, alignment: .trailing)
                    }
                } else {
                    HStack {
                        Text(lm.l(.fieldOverlayWidth)).font(.caption).frame(width: 72, alignment: .leading)
                        Slider(value: $model.overlayWidth, in: 400...1000, step: 10).controlSize(.small)
                        Text("\(Int(model.overlayWidth))").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 44, alignment: .trailing)
                    }
                }

                Toggle(lm.l(.toggleConstrainWidth), isOn: $model.constrainReadingWidth)
                    .font(.caption)
            }

            HStack {
                if model.displayMode == .floating {
                    Button(lm.l(.widthPresetNarrow)) {
                        model.floatingWidth = 440
                        model.snapFloatingWindow(to: .topCenter)
                    }
                    .controlSize(.small)
                }
                Spacer()
                Button(lm.l(.camCalibClose)) {
                    onClose()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(width: 420)
    }
}

@MainActor
final class CameraCalibrationWindowController: NSWindowController, NSWindowDelegate {
    static let shared = CameraCalibrationWindowController()
    private let camModel = CameraPreviewModel()

    private init() {
        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 420),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        window.title = L(.camCalibTitle)
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.sharingType = .none
        super.init(window: window)
        window.delegate = self

        let root = CameraCalibrationView(cam: camModel) { [weak self] in
            self?.closeAndRelease()
        }
        let hosting = NSHostingController(rootView: root)
        window.contentViewController = hosting
        window.setContentSize(hosting.view.fittingSize)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        PrompterModel.shared.isOverlayVisible = true
        window?.title = L(.camCalibTitle)
        if let screen = NSScreen.main {
            let vf = screen.visibleFrame
            let w = window?.frame.width ?? 420
            let h = window?.frame.height ?? 420
            // Position below the top prompter zone so the user looks straight up toward the camera
            let y = max(vf.minY + 40, vf.maxY - 260 - h)
            window?.setFrameOrigin(NSPoint(x: (vf.midX - w / 2).rounded(), y: y.rounded()))
        }
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        camModel.start()
    }

    func closeAndRelease() {
        camModel.stop()
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        camModel.stop()
    }
}
