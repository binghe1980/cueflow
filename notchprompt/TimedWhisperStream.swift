import Foundation
import WhisperKit

/// Uses the same implementation for microphone input and clock-paced PCM tests.
/// Only completed decodes with word timing can advance the transcript.
/// Optimized with a 5.5s rolling inference window (~2x faster CoreML decode) and
/// script-vocabulary prompt biasing for mixed Chinese-English accuracy.
actor TimedWhisperStream {
    private let kit: WhisperKit
    private let audio: any AudioProcessing
    private let language: String?
    private let promptTokens: [Int]?
    private let onText: (String, Double, Double) -> Void
    private let onLevel: (Float) -> Void
    private var running = false
    private var started = false
    private var gate = TimedTranscriptGate()

    /// 5.5 seconds at 16 kHz — short enough for sub-300ms Apple Silicon decode,
    /// long enough for stable phrase context and word timestamps.
    private static let inferenceWindowSamples = 88_000
    /// Trigger decode every ~220ms of fresh audio (down from 350ms).
    private static let stepTriggerSamples = 3_520

    init(kit: WhisperKit,
         audio: any AudioProcessing,
         language: String?,
         promptTokens: [Int]? = nil,
         onText: @escaping (String, Double, Double) -> Void,
         onLevel: @escaping (Float) -> Void = { _ in }) {
        self.kit = kit
        self.audio = audio
        self.language = language
        self.promptTokens = promptTokens
        self.onText = onText
        self.onLevel = onLevel
    }

    func start() async throws {
        guard !started, !Task.isCancelled else { return }
        started = true
        running = true
        gate = TimedTranscriptGate()
        defer { running = false; audio.stopRecording() }
        let buffer = TimedAudioBuffer()
        try audio.startRecordingLive { [onLevel, weak processor = audio as? AudioProcessor] samples in
            guard !samples.isEmpty else { return }
            buffer.append(samples)
            // Called on the same queue that appends the captured PCM. Only our
            // locked buffer is read by inference, so no cross-thread array access.
            processor?.purgeAudioSamples(keepingLast: 0)
            let rms = sqrt(samples.reduce(Float(0)) { $0 + $1 * $1 } / Float(samples.count))
            onLevel(min(1, rms * 20))
        }
        var processed = 0
        var options = DecodingOptions(task: .transcribe, language: language)
        options.skipSpecialTokens = true
        options.wordTimestamps = true
        options.temperatureFallbackCount = 0
        if let promptTokens, !promptTokens.isEmpty {
            options.promptTokens = promptTokens
        }
        while running && !Task.isCancelled {
            let snapshot = buffer.snapshot()
            guard snapshot.total - processed >= Self.stepTriggerSamples else {
                try await Task.sleep(nanoseconds: 20_000_000)
                continue
            }
            processed = snapshot.total
            let windowSamples: [Float]
            if snapshot.samples.count > Self.inferenceWindowSamples {
                windowSamples = Array(snapshot.samples.suffix(Self.inferenceWindowSamples))
            } else {
                windowSamples = snapshot.samples
            }
            let offset = Double(snapshot.total - windowSamples.count) / 16000
            let end = Double(snapshot.total) / 16000
            let decodeStart = ProcessInfo.processInfo.systemUptime
            let results: [TranscriptionResult] = try await kit.transcribe(
                audioArray: windowSamples, decodeOptions: options)
            guard running && !Task.isCancelled else { return }
            let allWords = results.flatMap(\.allWords)
            if allWords.isEmpty, results.contains(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                throw NSError(domain: "CueFlow.TimedWhisper", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "语音模型未返回词级时间信息，无法稳定跟随。"])
            }
            let words = allWords.map { TimedTranscriptGate.Word(text: $0.word,
                start: Double($0.start) + offset, end: Double($0.end) + offset) }
            if let text = gate.consume(words, audioEnd: end) {
                onText(text, gate.audioFrontier, ProcessInfo.processInfo.systemUptime - decodeStart)
            }
        }
    }

    func stop() {
        started = true
        running = false
        audio.stopRecording()
    }
}
