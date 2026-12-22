//
//  WhisperKitEngine.swift
//  Cueflow (随读)
//
//  Local, offline ASR via WhisperKit (Apple Silicon). Multilingual model →
//  supports Chinese-English mixed reading. Caches the loaded WhisperKit pipeline
//  across sessions so re-starting voice follow is instant (0ms cold-load wait),
//  and biases decoding with vocabulary tokens from the active script.
//

import Foundation
import WhisperKit

@MainActor
final class WhisperKitEngine {
    /// Shared warm instance so toggling voice follow on/off doesn't reload CoreML weights every time.
    private static var warmKit: WhisperKit?
    private static var warmingTask: Task<WhisperKit?, Never>?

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

    static var hasBundledModel: Bool {
        guard let bundled = Bundle.main.resourceURL?
            .appendingPathComponent("WhisperBundle/openai_whisper-base/config.json") else { return false }
        return FileManager.default.fileExists(atPath: bundled.path)
    }

    /// Optional background prewarm when bundled offline model exists, removing cold-start lag.
    static func prewarmIfBundled() {
        guard warmKit == nil, warmingTask == nil, hasBundledModel else { return }
        warmingTask = Task { @MainActor in
            let loaded = try? await WhisperKit(Self.makeConfig())
            if let loaded { Self.warmKit = loaded }
            Self.warmingTask = nil
            return loaded
        }
    }

    private static func acquireKit() async throws -> WhisperKit {
        if let warmKit { return warmKit }
        if let warmingTask, let loaded = await warmingTask.value {
            return loaded
        }
        let fresh = try await WhisperKit(Self.makeConfig())
        warmKit = fresh
        return fresh
    }

    /// `languageHint` nil = auto-detect (best for mixed zh/en).
    /// `scriptPrompt` biases Whisper's decoder toward exact names/terms in the user's script.
    func start(languageHint: String?, scriptPrompt: String? = nil) async {
        guard !Task.isCancelled else { return }
        stop()
        let current = session
        if Self.warmKit == nil {
            onStatus?(Self.hasBundledModel ? "加载本地语音模型…" : "下载语音模型（首次，请稍候）…")
        }
        do {
            let wk = try await Self.acquireKit()
            guard session == current, !Task.isCancelled else { return }
            whisperKit = wk
            guard let tokenizer = wk.tokenizer else {
                onFailure?("本地语音模型未就绪，请重新开始。")
                return
            }
            var encodedPrompt: [Int]? = nil
            if let scriptPrompt, !scriptPrompt.isEmpty {
                let rawTokens = tokenizer.encode(text: String(scriptPrompt.prefix(180)))
                    .filter { $0 < tokenizer.specialTokens.specialTokenBegin }
                if !rawTokens.isEmpty {
                    encodedPrompt = Array(rawTokens.suffix(96))
                }
            }
            let t = TimedWhisperStream(
                kit: wk,
                audio: wk.audioProcessor,
                language: languageHint,
                promptTokens: encodedPrompt,
                onText: { [weak self] text, frontier, cost in
                    Task { @MainActor [weak self] in
                        guard let self, self.session == current else { return }
                        FollowDiagnostics.shared.record(.engine, ["stage": 10,
                            "audioFrontier": frontier, "decodeMs": cost * 1000])
                        self.onText?(text)
                    }
                },
                onLevel: { [weak self] level in
                    Task { @MainActor [weak self] in
                        guard let self, self.session == current else { return }
                        self.onLevel?(level)
                    }
                }
            )
            transcriber = t
            onStatus?("聆听中…（本地离线跟随）")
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
