//
//  AlignmentEngine.swift
//  Cueflow (随读)
//
//  Pure-Foundation forced-alignment for voice-follow (F3). Maintains a cursor
//  into the script tokens and relocates it from a stream of recognized tokens
//  using a nearby-first, gap-tolerant backward match with confirmed relocation.
//
//  Matching is FUZZY/phonetic so common ASR errors still align:
//   • CJK characters are compared by toneless pinyin → homophone errors match
//     (the #1 Chinese ASR error, e.g. 云/运/晕 all "yun").
//   • Latin words are compared by small edit distance → near-misses match
//     (e.g. "claude" vs "cloud", "demo" vs "demos").
//  Whole-script search is reserved for recovery; distinct consistent partials
//  confirm rereads/jumps. No app deps beyond ScriptTokenizer (CJK test).
//

import Foundation

struct AlignmentConfig {
    /// Number of most-recent recognized tokens to consider as the "needle".
    var lookback: Int = 12
    /// Skipped script tokens tolerated while scoring (omissions/misrecognitions).
    var maxGap: Int = 4
    /// Minimum aligned tokens required to (re)locate the cursor — guards noise.
    var minScore: Int = 3
}

final class AlignmentEngine {
    let script: [String]
    let config: AlignmentConfig
    private let scriptKeys: [String]            // phonetic/normalized match keys
    private var lastTail: [String] = []
    private var lastRecognitionCount = -1
    private var pendingAnchor: Int?
    private var pendingCount = 0
    private var misses = 0
    private var previousRecognition: [String] = []
    enum Decision: Int {
        case empty = 0, unchanged = 1, uniqueSuffix = 2, continuation = 3
        case nearby = 4, noMatch = 5, ambiguous = 6, confirming = 7
        case relocated = 8, revision = 9
    }
    private(set) var decision: Decision = .empty
    private(set) var matchedLength = 0
    private(set) var cursor: Int = 0            // tokens read through (0...count)

    init(script: [String], config: AlignmentConfig = AlignmentConfig()) {
        self.script = script
        self.config = config
        self.scriptKeys = script.map(AlignmentEngine.phoneticKey)
    }

    func reset() {
        cursor = 0
        lastTail = []
        lastRecognitionCount = -1
        pendingAnchor = nil
        pendingCount = 0
        misses = 0
        previousRecognition = []
        decision = .empty
        matchedLength = 0
    }

    /// Apple may finalize and restart its growing transcript. A new utterance
    /// must not be mistaken for a shortening of the previous ASR hypothesis.
    func beginRecognitionSession() {
        previousRecognition = []
        lastTail = []
        lastRecognitionCount = -1
        pendingAnchor = nil
        pendingCount = 0
        misses = 0
    }

    @discardableResult
    func consume(recognizedTail: [String]) -> Int {
        decision = .empty
        matchedLength = 0
        guard !scriptKeys.isEmpty, !recognizedTail.isEmpty else { return cursor }
        var common = 0
        for (old, new) in zip(previousRecognition, recognizedTail) {
            if old != new { break }
            common += 1
        }
        // A shortening/revision of the same hypothesis is not a spoken reread.
        let revising = !previousRecognition.isEmpty && recognizedTail.count <= previousRecognition.count
            && common >= max(1, recognizedTail.count - 2)
        previousRecognition = recognizedTail
        let needle = recognizedTail.suffix(config.lookback).map(AlignmentEngine.phoneticKey)
        guard let last = needle.last else { return cursor }

        let tail = Array(needle)
        guard tail != lastTail || recognizedTail.count != lastRecognitionCount else {
            decision = .unchanged
            return cursor
        }
        lastTail = tail
        lastRecognitionCount = recognizedTail.count
        func accept(_ end: Int, _ why: Decision, _ length: Int) -> Int {
            if end < cursor && revising {
                decision = .revision
                return cursor
            }
            cursor = end
            decision = why
            matchedLength = length
            pendingAnchor = nil
            pendingCount = 0
            misses = 0
            return cursor
        }
        // Evaluate recent speech independently of the pre-jump context. A
        // longer unique suffix disambiguates repeated short phrases. Strict
        // phonetic equality permits homophones without broad edit-distance guesses.
        var candidates: [(end: Int, length: Int)] = []
        let maxLength = min(8, tail.count, script.count)
        if maxLength >= 4 {
            for end in 4...script.count where scriptKeys[end - 1] == tail.last {
                var length = 0
                var literal = 0
                while length < maxLength && length < end &&
                      scriptKeys[end - 1 - length] == tail[tail.count - 1 - length] {
                    if script[end - 1 - length] == recognizedTail[recognizedTail.count - 1 - length] { literal += 1 }
                    length += 1
                }
                if length >= 4 && (literal >= 2 || length >= 5) {
                    candidates.append((end, length))
                }
            }
        }
        candidates.sort { $0.length > $1.length }
        if let winner = candidates.first,
           candidates.count == 1 || winner.length >= candidates[1].length + 2 {
            return accept(winner.end, .uniqueSuffix, winner.length)
        }
        // After a jump, follow the new neighborhood from two recent tokens;
        // never require the old paragraph to match again. Limit omissions to 2.
        if cursor > 0, tail.count >= 2, cursor < script.count {
            let pair = Array(tail.suffix(2))
            let ends = (cursor + 1...min(script.count, cursor + 3)).filter {
                $0 >= 2 && scriptKeys[$0 - 2] == pair[0] && scriptKeys[$0 - 1] == pair[1]
            }
            if ends.count == 1 { return accept(ends[0], .continuation, 2) }
        }
        if cursor == 0, tail.count >= 3, scriptKeys.count >= 3,
           Array(tail.suffix(3)) == Array(scriptKeys.prefix(3)) {
            return accept(3, .nearby, 3)
        }
        // Ambiguous remote phrases require more speech, not a distance tie-break.
        if candidates.count > 1 {
            decision = .ambiguous
            pendingAnchor = nil
            pendingCount = 0
            return cursor
        }
        typealias Match = (anchor: Int, score: Int, distance: Int)
        let lastIsChinese = recognizedTail.last.map {
            $0.count == 1 && $0.unicodeScalars.contains(where: ScriptTokenizer.isCJKScalar)
        } ?? false
        func best(in range: Range<Int>) -> Match? {
            var result: Match?
            for anchor in range where AlignmentEngine.keysSimilar(last, scriptKeys[anchor]) {
                // The cursor endpoint needs an actual Chinese sound match.
                // Broad pinyin edit distance can turn "讲" into the next "现",
                // overshooting a sentence before the corrected partial arrives.
                if lastIsChinese, last != scriptKeys[anchor] { continue }
                let score = backwardMatchScore(anchoredAt: anchor, needle: tail)
                guard score >= config.minScore else { continue }
                let distance = abs(anchor + 1 - cursor)
                if result == nil || score > result!.score ||
                    (score == result!.score && distance < result!.distance) {
                    result = (anchor, score, distance)
                }
            }
            return result
        }
        // Include the last read token so repeated partials cannot push us to a
        // later occurrence of the same sentence.
        let local = best(in: max(0, cursor - 1)..<min(scriptKeys.count, cursor + 20))
        if let local, local.score >= min(5, tail.count) {
            decision = .nearby
            matchedLength = local.score
            cursor = local.anchor + 1
            pendingAnchor = nil
            pendingCount = 0
            misses = 0
            return cursor
        }
        misses += 1
        // Short weak matches can advance locally, but never relocate globally.
        if let local, pendingAnchor == nil, misses < 3 {
            decision = .nearby
            matchedLength = local.score
            cursor = local.anchor + 1
            return cursor
        }
        guard misses >= 2, let candidate = best(in: 0..<scriptKeys.count),
              candidate.score >= max(5, config.minScore),
              candidate.score >= min(tail.count, 8) - 1 else {
            decision = .noMatch
            pendingAnchor = nil
            pendingCount = 0
            return cursor
        }
        decision = .confirming
        if let previous = pendingAnchor,
           candidate.anchor >= previous, candidate.anchor - previous <= 12 {
            pendingCount += 1
        } else {
            pendingCount = 1
        }
        pendingAnchor = candidate.anchor
        if pendingCount >= 2 {
            if candidate.anchor + 1 < cursor && revising { decision = .revision; return cursor }
            decision = .relocated
            matchedLength = candidate.score
            cursor = candidate.anchor + 1
            pendingAnchor = nil
            pendingCount = 0
            misses = 0
        }
        return cursor
    }

    /// Count fuzzily-aligned tokens scanning backward from `anchor`, allowing a
    /// limited number of skipped script tokens.
    private func backwardMatchScore(anchoredAt anchor: Int, needle: [String]) -> Int {
        var ni = needle.count - 1
        var si = anchor
        var matches = 0
        var gaps = 0
        while ni >= 0 && si >= 0 {
            if AlignmentEngine.keysSimilar(needle[ni], scriptKeys[si]) {
                matches += 1
                ni -= 1
                si -= 1
            } else {
                gaps += 1
                if gaps > config.maxGap { break }
                si -= 1
            }
            if anchor - si > config.lookback + config.maxGap { break }
        }
        return matches
    }

    // MARK: - Fuzzy / phonetic matching

    /// A single CJK char → toneless pinyin (homophones share a key); otherwise the
    /// token unchanged (already normalized lowercase by ScriptTokenizer).
    static func phoneticKey(_ token: String) -> String {
        if token.count == 1,
           let scalar = token.unicodeScalars.first,
           ScriptTokenizer.isCJKScalar(scalar) {
            let m = NSMutableString(string: token)
            CFStringTransform(m, nil, kCFStringTransformMandarinLatin, false)
            CFStringTransform(m, nil, kCFStringTransformStripDiacritics, false)
            return (m as String).replacingOccurrences(of: " ", with: "").lowercased()
        }
        return token
    }

    /// Exact match, or — for word-like keys (≥4 chars) — a small edit distance.
    /// Short keys (incl. short pinyin) require exact match to avoid over-merging.
    static func keysSimilar(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let la = a.count, lb = b.count
        guard min(la, lb) >= 4 else { return false }
        let distance = levenshtein(Array(a), Array(b))
        return distance <= max(1, Int((Double(max(la, lb)) * 0.34).rounded()))
    }

    static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        var cur = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            cur[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                cur[j] = Swift.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &cur)
        }
        return prev[b.count]
    }
}

extension AlignmentEngine {
    /// Simulate streaming recognition (revealing a growing tail) for tests/spike.
    static func simulate(script: [String], spoken: [String], config: AlignmentConfig = AlignmentConfig()) -> [Int] {
        let engine = AlignmentEngine(script: script, config: config)
        var revealed: [String] = []
        var trace: [Int] = []
        for tok in spoken {
            revealed.append(tok)
            trace.append(engine.consume(recognizedTail: revealed))
        }
        return trace
    }
}
