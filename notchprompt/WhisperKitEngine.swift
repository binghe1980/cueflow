//
//  WhisperKitEngine.swift
//  Cueflow (随读)
//
//  Local, offline ASR via WhisperKit (Apple Silicon). Multilingual model →
//  supports Chinese-English mixed reading. Streams the mic through WhisperKit's
//  timed audio windows and emits recent, completed decodes for AlignmentEngine.
//  First use downloads a CoreML model (~tens–hundreds MB) from the model repo.
//

import Foundation
import WhisperKit

@MainActor
final class WhisperKitEngine {
    private var whisperKit: WhisperKit?
    private var transcriber: TimedWhisperStream?
    private var session = UUID()
    private var streamTask: Task<Void, Never>?

    /// Latest acoustically advancing transcript tail (main queue).
    var onText: ((String) -> Void)?
    /// Input level 0...1 (main queue).
    var onLevel: ((Float) -> Void)?
    /// Human-readable status (main queue).
    var onStatus: ((String) -> Void)?
    var onFailure: ((String) -> Void)?

    /// Build a config that loads the bundled base model offline if present,
    /// otherwise falls back to downloading from the model hub.
    static func makeConfig() -> WhisperKitConfig {
        if let base = Bundle.main.resourceURL?.appendingPathComponent("WhisperBundle") {
            let modelDir = base.appendingPathComponent("openai_whisper-base")
            let tokDir = base.appendingPathComponent("tok")
            if FileManager.default.fileExists(atPath: modelDir.appendingPathComponent("config.json").path) {
                return WhisperKitConfig(model: "base", modelFolder: modelDir.path, tokenizerFolder: tokDir)
            }
        }
        return WhisperKitConfig(model: "base") // fallback: download
    }

    /// `languageHint` nil = auto-detect (best for mixed zh/en).
    func start(languageHint: String?) async {
        guard !Task.isCancelled else { return }
        stop()
        let current = session
        let bundled = Bundle.main.resourceURL?
            .appendingPathComponent("WhisperBundle/openai_whisper-base/config.json")
        let isBundled = bundled.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
        onStatus?(isBundled ? "加载本地语音模型…" : "下载语音模型（首次，请稍候）…")
        do {
            let wk = try await WhisperKit(Self.makeConfig())
            guard session == current, !Task.isCancelled else { return }
            whisperKit = wk
            guard wk.tokenizer != nil else {
                onFailure?("本地语音模型未就绪，请重新开始。")
                return
            }
            let t = TimedWhisperStream(kit: wk, audio: wk.audioProcessor, language: languageHint,
                onText: { [weak self] text, frontier, cost in
                    Task { @MainActor [weak self] in
                        guard let self, self.session == current else { return }
                        FollowDiagnostics.shared.record(.engine, ["stage": 10,
                            "audioFrontier": frontier, "decodeMs": cost * 1000])
                        self.onText?(text)
                    }
                }, onLevel: { [weak self] level in
                    Task { @MainActor [weak self] in
                        guard let self, self.session == current else { return }
                        self.onLevel?(level)
                    }
                })
            transcriber = t
            onStatus?("聆听中…（本地语音跟随）")
            streamTask = Task { [weak self] in
                do { try await t.start() }
                catch is CancellationError { }
                catch {
                    guard let self, self.session == current else { return }
                    self.onFailure?("识别中断：\(error.localizedDescription)")
                }
            }
        } catch {
            guard session == current, !Task.isCancelled else { return }
            onFailure?("本地语音启动失败：\(error.localizedDescription)")
        }
    }

    func stop() {
        session = UUID()
        streamTask?.cancel()
        streamTask = nil
        let t = transcriber
        transcriber = nil
        whisperKit = nil
        Task { await t?.stop() }
    }
}
