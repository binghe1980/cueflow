//
//  VoiceFollow.swift
//  Cueflow (随读)
//
//  Low-latency voice-follow orchestrator combining:
//   1. Script vocabulary contextual biasing (`contextualStrings` + `taskHint` + Whisper prompt)
//   2. 20ms acoustic VAD (Voice Activity Detection) with adaptive noise floor & 180ms breath brake
//   3. C0-continuous VAD elastic micro-pacing phase-locked to AlignmentEngine confirmed offsets
//   4. Transparent live engine badge state (On-Device Fast / Local Whisper / Cloud Fallback / Permission)
//

import AppKit
import Foundation
import Speech
import AVFoundation

// MARK: - Apple speech engine

final class AppleSpeechEngine {
    private let recognizer: SFSpeechRecognizer?
    private let requireOnDevice: Bool
    private let contextualPhrases: [String]
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    var onText: ((String) -> Void)?
    var onEnded: ((Error?) -> Void)?
    var onLevel: ((Float) -> Void)?

    init(localeID: String, requireOnDevice: Bool, contextualPhrases: [String] = []) {
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeID))
        self.requireOnDevice = requireOnDevice
        self.contextualPhrases = contextualPhrases
    }

    var isAvailable: Bool { recognizer?.isAvailable ?? false }
    var supportsOnDevice: Bool { recognizer?.supportsOnDeviceRecognition ?? false }
    var recognizerExists: Bool { recognizer != nil }

    static func requestSpeechAuthorization() async -> Bool {
        await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
        }
    }

    static func requestMicrophoneAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    func start() throws {
        guard let recognizer else {
            throw NSError(domain: "Cueflow", code: 2, userInfo: [NSLocalizedDescriptionKey: "No recognizer for this language."])
        }
        task?.cancel()
        task = nil

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.taskHint = .dictation
        if !contextualPhrases.isEmpty {
            req.contextualStrings = contextualPhrases
        }
        if requireOnDevice {
            guard recognizer.supportsOnDeviceRecognition else {
                throw NSError(domain: "Cueflow", code: 4,
                              userInfo: [NSLocalizedDescriptionKey: "On-device model unavailable for this language."])
            }
            req.requiresOnDeviceRecognition = true
        } else {
            req.requiresOnDeviceRecognition = false
        }
        request = req

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else {
            throw NSError(domain: "Cueflow", code: 3, userInfo: [NSLocalizedDescriptionKey: "No microphone input (sample rate 0)."])
        }
        input.removeTap(onBus: 0)
        // 512 frames (~10-12ms at 48kHz) delivers snappy VAD and faster partial emission.
        input.installTap(onBus: 0, bufferSize: 512, format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
            self?.reportLevel(buffer)
        }
        audioEngine.prepare()
        try audioEngine.start()

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            if let result {
                let text = result.bestTranscription.formattedString
                DispatchQueue.main.async { self?.onText?(text) }
            }
            if error != nil || (result?.isFinal ?? false) {
                DispatchQueue.main.async { self?.onEnded?(error) }
            }
        }
    }

    func stop() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
    }

    private func reportLevel(_ buffer: AVAudioPCMBuffer) {
        guard let channel = buffer.floatChannelData?[0] else { return }
        let n = Int(buffer.frameLength)
        guard n > 0 else { return }
        var sum: Float = 0
        for i in 0..<n { let s = channel[i]; sum += s * s }
        let level = min(1, (sum / Float(n)).squareRoot() * 20)
        DispatchQueue.main.async { self.onLevel?(level) }
    }
}

// MARK: - Voice-follow orchestrator

@MainActor
final class VoiceFollowController: ObservableObject {
    static let shared = VoiceFollowController()

    enum EngineStateBadge: Equatable {
        case idle
        case preparing
        case onDeviceFast       // Apple 本机离线低延迟
        case localWhisper       // WhisperKit 本地离线中英混读
        case cloudFallback      // 未开系统听写，回退云端（可一键优化）
        case permissionDenied   // 麦克风/语音权限被拒
        case failed(String)     // 其它异常
    }

    @Published var isListening = false
    @Published var status: String = ""
    @Published var hint: String = ""
    @Published var recognizedText: String = ""
    @Published var audioLevel: Float = 0
    @Published private(set) var isVoiceActive = false
    @Published private(set) var engineBadge: EngineStateBadge = .idle
    @Published private(set) var cursor: Int = 0
    @Published private(set) var onDevice = false
    /// Smoothed confirmed highlight. Viewport anticipation is kept separate so
    /// unread words are never marked read just to reveal the next line.
    @Published var displayCharOffset: Double = 0
    @Published private(set) var scrollCharOffset: Double = 0
    @Published private(set) var followReset = UUID()
    @Published private(set) var rereadRevision = 0
    private(set) var diagnosticSequence = 0
    private(set) var diagnosticRecognitionTime: Double = 0
    private var previousRecognitionTime: Double = 0

    private(set) var lines: [String] = []
    private(set) var markupDoc: OralMarkupDocument = OralMarkupDocument(displayText: "", emphasisRanges: [], stageCueRanges: [])
    private var lineStartOffsets: [Int] = []
    private var normalizedScriptText: String = ""
    private var activeRawScriptText: String = ""
    private var contextualPhrases: [String] = []
    private var scriptCharacterCount = 0
    private var scriptTokens: [ScriptToken] = []
    private var aligner: AlignmentEngine?
    private var engine: AppleSpeechEngine?
    private var whisperEngine: WhisperKitEngine?
    private var whisperStartTask: Task<Void, Never>?
    private var localeID = "zh-CN"
    private var restartCount = 0
    private var triedServer = false
    private var hasText = false

    // Acoustic VAD + C0-continuous elastic micro-pacing state
    private var noiseFloor: Float = 0.015
    private var lastVoiceDetectedAt: Date = .distantPast
    private var vadElasticLead: Double = 0
    private var isMostlyCJKScript: Bool = true

    // Smoothing / anticipation driver
    private var baseCharOffset: Double = 0      // recognition-confirmed leading edge
    private var lastBaseAdvance = Date()
    private var charRateEMA: Double = 0          // chars/sec, smoothed
    private var displayTask: Task<Void, Never>?
    private var displayRunning = false
    private var aggressiveLead = false           // larger elastic leash for WhisperKit windowing

    var lineCount: Int { lines.count }

    func lineStartOffset(_ i: Int) -> Int {
        (i >= 0 && i < lineStartOffsets.count) ? lineStartOffsets[i] : 0
    }

    var currentLineIndex: Int {
        guard !scriptTokens.isEmpty, !lineStartOffsets.isEmpty else { return 0 }
        let idx = min(max(cursor, 0), scriptTokens.count - 1)
        let offset = scriptTokens[idx].start
        var line = 0
        for (i, start) in lineStartOffsets.enumerated() {
            if start <= offset { line = i } else { break }
        }
        return line
    }

    /// Character offset up to which the script is considered "already read".
    var readUpToOffset: Int {
        guard cursor > 0, !scriptTokens.isEmpty else { return 0 }
        return scriptTokens[min(cursor, scriptTokens.count) - 1].end
    }

    /// Character range of the token currently being read (for highlight).
    var currentTokenRange: (Int, Int)? {
        guard cursor < scriptTokens.count else { return nil }
        let t = scriptTokens[cursor]
        return (t.start, t.end)
    }

    /// Line index for the smoothed leading edge (for auto-scroll).
    var displayLineIndex: Int {
        guard !lineStartOffsets.isEmpty else { return 0 }
        let off = Int(displayCharOffset.rounded())
        var line = 0
        for (i, start) in lineStartOffsets.enumerated() {
            if start <= off { line = i } else { break }
        }
        return line
    }

    /// Normalized 0...1 reading progress across the active script.
    var progressFraction: Double {
        guard scriptCharacterCount > 0 else { return 0 }
        return min(1.0, max(0.0, displayCharOffset / Double(scriptCharacterCount)))
    }

    /// Jump the voice-follow cursor directly to a clicked character offset in `displayText`
    /// (e.g. clicking a sentence to retake from there after an NG).
    func seekToCharacterOffset(_ clickedOffset: Int) {
        guard !scriptTokens.isEmpty else { return }
        let clamped = min(max(0, clickedOffset), scriptCharacterCount)
        // Find the first token whose span covers or follows `clamped` (snap slightly back to clause start if mid-word).
        var targetTokenIdx = scriptTokens.count
        for (idx, tok) in scriptTokens.enumerated() {
            if tok.end > clamped {
                targetTokenIdx = idx
                break
            }
        }
        cursor = targetTokenIdx
        aligner?.seek(to: targetTokenIdx)
        let newCharPos = Double(targetTokenIdx > 0 ? scriptTokens[targetTokenIdx - 1].end : 0)
        baseCharOffset = newCharPos
        displayCharOffset = newCharPos
        scrollCharOffset = newCharPos
        vadElasticLead = 0
        charRateEMA = 0
        lastBaseAdvance = Date()
        rereadRevision += 1
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func configure(scriptText: String) {
        activeRawScriptText = scriptText
        let collapsed = Self.collapseBlankLines(scriptText)
        let parsedMarkup = OralMarkup.parse(collapsed)
        markupDoc = parsedMarkup
        let normalized = parsedMarkup.displayText
        normalizedScriptText = normalized
        scriptCharacterCount = normalized.count
        scriptTokens = ScriptTokenizer.tokenize(normalized, skippedRanges: parsedMarkup.stageCueRanges)
        aligner = AlignmentEngine(script: scriptTokens.map(\.text))
        contextualPhrases = Self.extractContextualPhrases(from: normalized)
        let cjkCount = scriptTokens.filter { $0.text.unicodeScalars.contains(where: ScriptTokenizer.isCJKScalar) }.count
        isMostlyCJKScript = cjkCount * 2 >= max(1, scriptTokens.count)

        cursor = 0
        baseCharOffset = 0
        displayCharOffset = 0
        scrollCharOffset = 0
        vadElasticLead = 0
        isVoiceActive = false
        noiseFloor = 0.015
        lastVoiceDetectedAt = .distantPast
        followReset = UUID()
        charRateEMA = 0
        lastBaseAdvance = Date()
        lines = normalized.components(separatedBy: "\n")
        var offsets: [Int] = []
        var acc = 0
        for (i, line) in lines.enumerated() {
            offsets.append(acc)
            acc += line.count + (i < lines.count - 1 ? 1 : 0)
        }
        lineStartOffsets = offsets
    }

    /// Extracts high-value domain terms, mixed English/CJK words, and short phrases
    /// from the user's known script to bias Apple SFSpeechRecognizer's language model.
    static func extractContextualPhrases(from script: String) -> [String] {
        var seen = Set<String>()
        var phrases: [String] = []

        func add(_ raw: String) {
            let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard clean.count >= 2, clean.count <= 24, !seen.contains(clean) else { return }
            seen.insert(clean)
            phrases.append(clean)
        }

        // 1. Prioritize embedded English / mixed alphanumeric brand & technical terms (e.g. "CueFlow", "Mac mini", "WhisperKit").
        if let regex = try? NSRegularExpression(pattern: "[A-Za-z][A-Za-z0-9\\-\\. ]{1,22}[A-Za-z0-9]") {
            let ns = script as NSString
            for m in regex.matches(in: script, range: NSRange(location: 0, length: ns.length)) {
                add(ns.substring(with: m.range))
                if phrases.count >= 35 { break }
            }
        }

        // 2. Short clause phrases across the script so rare homophones/names resolve on the first partial.
        let separators = CharacterSet(charactersIn: "，。！？；：、,.!?;:\n\t—…（）()“”\"' ")
        for piece in script.components(separatedBy: separators) {
            let trimmed = piece.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count >= 2 && trimmed.count <= 14 {
                add(trimmed)
            } else if trimmed.count > 14 {
                add(String(trimmed.prefix(12)))
            }
            if phrases.count >= 80 { break }
        }
        return phrases
    }

    /// Drop blank / whitespace-only lines so multi-newline paragraph breaks don't
    /// create large empty gaps in the following view.
    static func collapseBlankLines(_ s: String) -> String {
        s.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    /// Resolve the chosen engine against the script composition, then start.
    func start(scriptText: String, engine: PrompterModel.VoiceEngine) async {
        let r = Self.resolve(engine, tokens: ScriptTokenizer.tokenize(scriptText))
        await start(scriptText: scriptText, localeID: r.locale, useWhisper: r.whisper)
    }

    static func resolve(_ engine: PrompterModel.VoiceEngine, tokens: [ScriptToken]) -> (locale: String, whisper: Bool) {
        switch engine {
        case .appleZh: return ("zh-CN", false)
        case .appleEn: return ("en-US", false)
        case .whisperMixed: return ("auto", true)
        case .auto:
            let cjk = tokens.filter { $0.text.unicodeScalars.contains(where: ScriptTokenizer.isCJKScalar) }.count
            let latin = max(1, tokens.count) - cjk
            return cjk >= latin ? ("zh-CN", false) : ("en-US", false)
        }
    }

    func start(scriptText: String, localeID: String, useWhisper: Bool = false) async {
        // Prewarm local Whisper in background if bundled so 1-click fallback is instant.
        WhisperKitEngine.prewarmIfBundled()

        self.localeID = localeID
        previousRecognitionTime = 0
        FollowDiagnostics.shared.record(.session, ["whisper": useWhisper ? 1 : 0])
        restartCount = 0
        triedServer = false
        hasText = false
        hint = ""
        engineBadge = .preparing
        status = "准备中…"
        configure(scriptText: scriptText)
        guard !scriptTokens.isEmpty else {
            status = L(.vfNoScript)
            engineBadge = .failed(L(.vfNoScript))
            return
        }

        status = "请求麦克风权限…"
        let micOK = await AppleSpeechEngine.requestMicrophoneAccess()
        guard micOK else {
            status = L(.vfPermissionDenied)
            engineBadge = .permissionDenied
            return
        }

        if !useWhisper {
            let speechOK = await AppleSpeechEngine.requestSpeechAuthorization()
            guard speechOK else {
                status = L(.vfPermissionDenied)
                engineBadge = .permissionDenied
                return
            }
        }

        displayRunning = true
        startDisplayLoop()

        if useWhisper {
            startWhisper()
        } else {
            status = "启动识别…"
            startEngine()
        }
    }

    /// One-click switch from cloud fallback to the bundled local WhisperKit engine without losing script state.
    func switchToLocalWhisperNow() {
        let text = activeRawScriptText.isEmpty ? PrompterModel.shared.cueScript.spokenOnly : activeRawScriptText
        PrompterModel.shared.voiceEngine = .whisperMixed
        stop()
        Task { @MainActor in
            await start(scriptText: text, engine: .whisperMixed)
        }
    }

    func openSystemDictationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSystemPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }

    private func ingestAudioLevel(_ level: Float) {
        audioLevel = level
        let now = Date()
        // Adaptive noise floor tracks ambient room hum slowly during quiet moments.
        if level < noiseFloor * 1.4 {
            noiseFloor = max(0.008, min(0.08, noiseFloor * 0.96 + level * 0.04))
        }
        let voiceThreshold = max(0.042, noiseFloor * 2.6)
        if level >= voiceThreshold {
            lastVoiceDetectedAt = now
            if !isVoiceActive { isVoiceActive = true }
        } else if isVoiceActive && now.timeIntervalSince(lastVoiceDetectedAt) > 0.18 {
            // 180ms breath hangover: bridges consonant stops, brakes immediately on real pauses.
            isVoiceActive = false
        }
    }

    private func startWhisper() {
        isListening = true
        onDevice = true
        aggressiveLead = true
        engineBadge = .preparing
        let langHint = dominantLanguageHint
        let w = WhisperKitEngine()
        w.onStatus = { [weak self] s in
            guard let self else { return }
            self.status = s
            if s.contains("聆听中") {
                self.engineBadge = .localWhisper
            }
        }
        w.onFailure = { [weak self] message in
            self?.stop()
            self?.status = message
            self?.engineBadge = .failed(message)
        }
        w.onText = { [weak self] t in self?.handleRecognized(t) }
        w.onLevel = { [weak self] l in self?.ingestAudioLevel(l) }
        whisperEngine = w
        let promptSnippet = normalizedScriptText
        whisperStartTask = Task { await w.start(languageHint: langHint, scriptPrompt: promptSnippet) }
    }

    private var dominantLanguageHint: String {
        isMostlyCJKScript ? "zh" : "en"
    }

    func stop() {
        FollowDiagnostics.shared.record(.stopped, [:])
        isListening = false
        isVoiceActive = false
        displayRunning = false
        displayTask?.cancel()
        displayTask = nil
        engine?.stop()
        engine = nil
        whisperStartTask?.cancel()
        whisperStartTask = nil
        whisperEngine?.stop()
        whisperEngine = nil
        audioLevel = 0
        engineBadge = .idle
        status = L(.vfReady)
    }

    private func startEngine() {
        aggressiveLead = false
        let requireOnDevice = !triedServer
        let eng = AppleSpeechEngine(
            localeID: localeID,
            requireOnDevice: requireOnDevice,
            contextualPhrases: contextualPhrases
        )
        FollowDiagnostics.shared.record(.engine, [
            "phase": 0, "requireOnDevice": requireOnDevice ? 1 : 0,
            "supportsOnDevice": eng.supportsOnDevice ? 1 : 0,
            "available": eng.isAvailable ? 1 : 0
        ])
        guard eng.recognizerExists else {
            status = L(.vfUnavailable)
            engineBadge = .failed(L(.vfUnavailable))
            return
        }

        eng.onText = { [weak self] text in self?.handleRecognized(text) }
        eng.onLevel = { [weak self] level in self?.ingestAudioLevel(level) }
        eng.onEnded = { [weak self] err in self?.handleEnded(err) }

        do {
            try eng.start()
            aligner?.beginRecognitionSession()
            engine = eng
            isListening = true
            hasText = false
            onDevice = requireOnDevice && eng.supportsOnDevice
            FollowDiagnostics.shared.record(.engine, ["phase": 1, "onDevice": onDevice ? 1 : 0])
            if onDevice {
                engineBadge = .onDeviceFast
                status = L(.vfListening) + " · " + L(.vfOnDevice)
                hint = ""
            } else {
                engineBadge = .cloudFallback
                status = L(.vfListening) + " · 云端（延迟较高）"
                hint = L(.vfEnableDictationHint)
            }
        } catch {
            FollowDiagnostics.shared.record(.engine, [
                "phase": 2, "requireOnDevice": requireOnDevice ? 1 : 0,
                "supportsOnDevice": eng.supportsOnDevice ? 1 : 0,
                "errorCode": Double((error as NSError).code)
            ])
            if requireOnDevice && !triedServer {
                triedServer = true
                startEngine()
            } else {
                isListening = false
                let desc = Self.describe(error)
                status = "启动失败：\(desc)"
                engineBadge = .failed(status)
            }
        }
    }

    private func handleEnded(_ error: Error?) {
        guard isListening else { return }

        let old = engine
        old?.onText = nil
        old?.onEnded = nil
        old?.onLevel = nil
        old?.stop()
        engine = nil

        if let error {
            FollowDiagnostics.shared.record(.engine, [
                "phase": 3, "onDevice": onDevice ? 1 : 0,
                "hasText": hasText ? 1 : 0, "errorCode": Double((error as NSError).code)
            ])
            // On-device errored before producing any text (e.g. Error 201 Dictation off) → fall back to server.
            if onDevice && !triedServer && !hasText {
                triedServer = true
                status = "本机听写未开启，已回退云端…"
                engineBadge = .cloudFallback
                startEngine()
                return
            }
            isListening = false
            audioLevel = 0
            isVoiceActive = false
            let desc = Self.describe(error)
            status = "识别错误：\(desc)"
            engineBadge = .failed(status)
            return
        }

        // Clean finalization (pause / ~1-min cap): restart seamlessly to keep following.
        restartCount += 1
        guard restartCount < 60 else {
            isListening = false
            isVoiceActive = false
            status = "识别已停止（长时间空闲）"
            engineBadge = .idle
            return
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard isListening else { return }
            startEngine()
        }
    }

    private func handleRecognized(_ text: String) {
        let start = ProcessInfo.processInfo.systemUptime
        let oldCursor = cursor
        diagnosticSequence += 1
        diagnosticRecognitionTime = start
        recognizedText = text
        if !text.isEmpty { hasText = true; restartCount = 0 }
        guard let aligner else { return }
        let tokens = ScriptTokenizer.tokens(text)
        let newCursor = aligner.consume(recognizedTail: tokens)
        if newCursor != cursor { cursor = newCursor; updateBase() }
        FollowDiagnostics.shared.record(.recognition, [
            "sequence": Double(diagnosticSequence),
            "callbackGapMs": previousRecognitionTime == 0 ? -1 : (start - previousRecognitionTime) * 1000,
            "processingMs": (ProcessInfo.processInfo.systemUptime - start) * 1000,
            "before": Double(oldCursor), "after": Double(cursor),
            "tokenCount": Double(tokens.count), "onDevice": onDevice ? 1 : 0,
            "decision": Double(aligner.decision.rawValue), "matchedLength": Double(aligner.matchedLength)
        ])
        previousRecognitionTime = start
    }

    private func updateBase() {
        let count = scriptTokens.count
        let newBase = Double(cursor > 0 ? scriptTokens[min(cursor, count) - 1].end : 0)
        let now = Date()
        let dt = now.timeIntervalSince(lastBaseAdvance)
        let advance = newBase - baseCharOffset
        if advance > 0, advance <= 24, dt > 0.04, dt < 2.2 {
            let maxInst = isMostlyCJKScript ? 11.0 : 28.0
            let inst = min(maxInst, advance / dt)
            charRateEMA = (charRateEMA == 0) ? inst : (charRateEMA * 0.65 + inst * 0.35)
        }
        if dt >= 2.5 || advance > 28 { charRateEMA = 0 }
        lastBaseAdvance = now

        if newBase < baseCharOffset {
            // Confirmed reread backwards.
            rereadRevision += 1
            vadElasticLead = 0
            displayCharOffset = newBase
            scrollCharOffset = newBase
            charRateEMA = 0
        } else if advance > 24 {
            // Confirmed paragraph jump forwards.
            vadElasticLead = 0
            displayCharOffset = newBase
            scrollCharOffset = newBase
        } else if advance > 0 {
            // C0-continuous handoff: absorb the VAD elastic lead that already moved
            // the viewport while the syllable was being pronounced!
            vadElasticLead = max(0, vadElasticLead - advance)
        }
        baseCharOffset = newBase
    }

    private func startDisplayLoop() {
        guard displayTask == nil else { return }
        displayTask = Task { @MainActor in
            var last = Date()
            while displayRunning && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_000_000)
                let now = Date()
                let dt = min(0.08, now.timeIntervalSince(last)); last = now

                // Acoustic VAD-coupled micro-pacing:
                // Glides gently ONLY while human voice is actively speaking, tethered within
                // ~0.7 line ahead of confirmed ASR, and brakes immediately on breath pauses.
                let fallbackInitialRate = isMostlyCJKScript ? 3.5 : 12.0
                let activePace = charRateEMA > 0.6 ? charRateEMA : fallbackInitialRate
                let maxLeash: Double = {
                    if aggressiveLead { return isMostlyCJKScript ? 13.0 : 34.0 }
                    if engineBadge == .cloudFallback { return isMostlyCJKScript ? 11.0 : 28.0 }
                    return isMostlyCJKScript ? 7.5 : 20.0
                }()

                if isVoiceActive {
                    // Gently taper speed as we approach the end of the elastic leash.
                    let headroom = max(0, 1.0 - (vadElasticLead / max(1, maxLeash)))
                    vadElasticLead = min(maxLeash, vadElasticLead + activePace * headroom * dt)
                }

                // Highlight tracks confirmed speech briskly without marking unread words green.
                displayCharOffset += (baseCharOffset - displayCharOffset) * min(1.0, 24.0 * dt)

                let target = min(Double(scriptCharacterCount), baseCharOffset + vadElasticLead)
                scrollCharOffset = max(scrollCharOffset, target)
            }
        }
    }

    private static func describe(_ error: Error) -> String {
        let ns = error as NSError
        return "\(ns.domain) \(ns.code): \(ns.localizedDescription)"
    }
}
