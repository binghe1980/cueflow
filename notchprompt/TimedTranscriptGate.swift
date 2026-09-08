import Foundation

/// Audio time moves forward even when the speaker rereads an earlier paragraph.
/// This clock prevents decoder replay of older audio from looking like a reread.
struct TimedTranscriptGate {
    struct Word {
        let text: String
        let start: Double
        let end: Double
    }
    private(set) var audioFrontier: Double = 0
    mutating func consume(_ words: [Word], audioEnd: Double) -> String? {
        guard audioEnd.isFinite, audioEnd > 0 else { return nil }
        let valid = words.compactMap { word -> Word? in
            let text = word.text.replacingOccurrences(of: "<\\|[^>]*\\|>", with: "", options: .regularExpression)
            guard word.start.isFinite, word.end.isFinite, word.start >= 0,
                  word.end > word.start, word.start < audioEnd,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            // Whisper sees padded audio; its last word may end beyond the available PCM.
            return Word(text: text, start: word.start, end: min(word.end, audioEnd))
        }
        guard let frontier = valid.map(\.end).max(), frontier > audioFrontier + 0.06 else { return nil }
        audioFrontier = frontier
        return valid.filter { $0.end > frontier - 6 }.map(\.text).joined()
    }
}

/// Owns a bounded snapshot so inference never reads WhisperKit's mutable capture
/// array concurrently with its audio callback. The sample clock survives pruning.
final class TimedAudioBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var samples: [Float] = []
    private var total = 0
    private let capacity = 192_000

    func append(_ incoming: [Float]) {
        lock.lock(); defer { lock.unlock() }
        total += incoming.count
        if incoming.count >= capacity {
            samples = Array(incoming.suffix(capacity))
        } else {
            let excess = samples.count + incoming.count - capacity
            if excess > 0 { samples.removeFirst(excess) }
            samples.append(contentsOf: incoming)
        }
    }

    func snapshot() -> (samples: [Float], total: Int) {
        lock.lock(); defer { lock.unlock() }
        return (samples, total)
    }
}
