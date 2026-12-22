//
//  AlignmentEngine.swift
//  Cueflow (随读)
//
//  Pure-Foundation forced-alignment for voice-follow (F3). Maintains a cursor
//  into the script tokens and relocates it from a stream of recognized tokens
//  using a local-continuity-first, gap-tolerant matcher with confirmed remote
//  relocation.
//
//  Dual-level phonetic matching:
//   • Global jump search uses strict toneless pinyin so remote sentences never
//     false-jump on loose phonetic resemblance.
//   • Tight local forward tracking (cursor + 1 ... cursor + 4) additionally
//     tolerates common Mandarin accent/ASR partial pairs (zh/z, ch/c, sh/s,
//     in/ing, en/eng, er/liang) and spoken digit expansions (e.g. "2026" <-> "二零二六").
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
    private let scriptKeys: [String]            // strict phonetic/normalized match keys
    private let scriptFuzzyKeys: [String]       // Mandarin near-homophone keys for tight local tracking
    private let scriptSpokenDigitKeys: [[String]?] // spoken digit sequences for raw numeric tokens (e.g. "2026")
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
        let strict = script.map(AlignmentEngine.phoneticKey)
        self.scriptKeys = strict
        self.scriptFuzzyKeys = strict.map(AlignmentEngine.fuzzyPhoneticKey)
        self.scriptSpokenDigitKeys = script.map(AlignmentEngine.spokenDigitPinyinSequence)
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

    /// Manually anchor the alignment cursor to a user-clicked token position (for NG retakes).
    func seek(to tokenIndex: Int) {
        cursor = min(max(0, tokenIndex), script.count)
        lastTail = []
        lastRecognitionCount = -1
        pendingAnchor = nil
        pendingCount = 0
        misses = 0
        decision = .relocated
        matchedLength = 0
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
        let grewByOneOrMore = recognizedTail.count > previousRecognition.count
        previousRecognition = recognizedTail

        let needle = recognizedTail.suffix(config.lookback).map(AlignmentEngine.phoneticKey)
        guard let last = needle.last else { return cursor }

        let tail = Array(needle)
        let tailFuzzy = tail.map(AlignmentEngine.fuzzyPhoneticKey)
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

        let lastIsChinese = recognizedTail.last.map {
            $0.count == 1 && $0.unicodeScalars.contains(where: ScriptTokenizer.isCJKScalar)
        } ?? false

        // 1) Global unique 4..8-token suffix check (enables instant 1-callback intentional jumps
        //    when the spoken phrase is globally unambiguous across the entire script).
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

        // 2) Tight local forward continuation (95% of real oral prompting!).
        //    Evaluated BEFORE any remote ambiguity abort so a repeated phrase elsewhere in
        //    the script NEVER stalls a speaker who is reading smoothly through `cursor`!
        if cursor > 0, cursor < script.count {
            // 2a) Spoken digit expansion right at cursor (e.g. "2026" read as "二零二六").
            if let digitSeq = scriptSpokenDigitKeys[cursor],
               tailFuzzy.count >= digitSeq.count,
               Array(tailFuzzy.suffix(digitSeq.count)) == digitSeq {
                return accept(cursor + 1, .continuation, digitSeq.count)
            }

            // 2b) Two-token local continuation (with near-homophone & English fuzzy tolerance
            //     on the preceding context token; strict or near-homophone on the new endpoint).
            if tail.count >= 2 {
                let p0 = tail[tail.count - 2], p1 = tail[tail.count - 1]
                let f0 = tailFuzzy[tailFuzzy.count - 2], f1 = tailFuzzy[tailFuzzy.count - 1]
                let ends = (cursor + 1...min(script.count, cursor + 3)).filter { end in
                    guard end >= 2 else { return false }
                    let prevMatch = Self.localTokenMatch(strictA: p0, fuzzyA: f0,
                                                         strictB: scriptKeys[end - 2], fuzzyB: scriptFuzzyKeys[end - 2],
                                                         allowChineseFuzzy: true)
                    // Only allow Chinese fuzzy on the endpoint for immediate next syllable (cursor + 1)
                    // so we never overshoot across a sentence boundary into a different paragraph.
                    let allowEndpointFuzzy = (end == cursor + 1)
                    let endMatch = Self.localTokenMatch(strictA: p1, fuzzyA: f1,
                                                        strictB: scriptKeys[end - 1], fuzzyB: scriptFuzzyKeys[end - 1],
                                                        allowChineseFuzzy: allowEndpointFuzzy)
                    return prevMatch && endMatch
                }
                if ends.count == 1 {
                    return accept(ends[0], .continuation, 2)
                }
            }

            // 2c) Single-syllable immediate step when actively tracking (misses == 0) and ASR
            //     just emitted a fresh token matching `cursor` strictly (unique in cursor...cursor+1).
            if misses == 0, grewByOneOrMore {
                let immediateMatches = (cursor...min(script.count - 1, cursor + 1)).filter { idx in
                    scriptKeys[idx] == last
                }
                if immediateMatches == [cursor] {
                    return accept(cursor + 1, .continuation, 1)
                }
            }
        }

        // 3) Fast opening acquisition at cursor == 0: start moving on 2+ opening tokens
        //    instead of forcing the speaker to finish 3-4 words while the screen sits frozen.
        if cursor == 0 {
            if tail.count >= 3, scriptKeys.count >= 3,
               zip(tail.suffix(3), scriptKeys.prefix(3)).allSatisfy({ $0 == $1 }) {
                return accept(3, .nearby, 3)
            }
            if tail.count == 2, scriptKeys.count >= 2,
               scriptKeys[0] == tail[0], scriptKeys[1] == tail[1] {
                return accept(2, .nearby, 2)
            }
        }

        // 4) Local window gap-tolerant alignment around `cursor` (-1 ... +20).
        typealias Match = (anchor: Int, score: Int, distance: Int)
        func best(in range: Range<Int>, allowLocalFuzzy: Bool) -> Match? {
            var result: Match?
            for anchor in range where AlignmentEngine.keysSimilar(last, scriptKeys[anchor])
                || (allowLocalFuzzy && anchor == cursor && tailFuzzy.last == scriptFuzzyKeys[anchor]) {
                // Keep Chinese sentence-boundary protection: endpoint must match strict pinyin
                // unless it is the exact immediate next expected character (`anchor == cursor`).
                if lastIsChinese, last != scriptKeys[anchor] {
                    if !(allowLocalFuzzy && anchor == cursor && tailFuzzy.last == scriptFuzzyKeys[anchor]) {
                        continue
                    }
                }
                let score = backwardMatchScore(anchoredAt: anchor, needle: tail, needleFuzzy: tailFuzzy, allowFuzzy: allowLocalFuzzy)
                guard score >= config.minScore else { continue }
                let distance = abs(anchor + 1 - cursor)
                if result == nil || score > result!.score ||
                    (score == result!.score && distance < result!.distance) {
                    result = (anchor, score, distance)
                }
            }
            return result
        }

        let local = best(in: max(0, cursor - 1)..<min(scriptKeys.count, cursor + 20), allowLocalFuzzy: true)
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

        // 5) Only now — after confirming the speech is NOT continuing locally — abort if
        //    the remote phrase matches multiple identical paragraphs across the script.
        if candidates.count > 1 {
            decision = .ambiguous
            pendingAnchor = nil
            pendingCount = 0
            return cursor
        }

        // 6) Global relocation (reread or fuzzy forward jump) with 2-callback confirmation.
        guard misses >= 2, let candidate = best(in: 0..<scriptKeys.count, allowLocalFuzzy: false),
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
    private func backwardMatchScore(anchoredAt anchor: Int,
                                    needle: [String],
                                    needleFuzzy: [String],
                                    allowFuzzy: Bool) -> Int {
        var ni = needle.count - 1
        var si = anchor
        var matches = 0
        var gaps = 0
        while ni >= 0 && si >= 0 {
            let matched = AlignmentEngine.keysSimilar(needle[ni], scriptKeys[si])
                || (allowFuzzy && needleFuzzy[ni] == scriptFuzzyKeys[si])
            if matched {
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

    private static func localTokenMatch(strictA: String, fuzzyA: String,
                                        strictB: String, fuzzyB: String,
                                        allowChineseFuzzy: Bool) -> Bool {
        if strictA == strictB { return true }
        if keysSimilar(strictA, strictB) { return true }
        if allowChineseFuzzy && fuzzyA == fuzzyB { return true }
        return false
    }

    /// A single CJK char → strict toneless pinyin (homophones share a key); otherwise the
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

    /// Canonical Mandarin near-homophone key used ONLY inside the tight local cursor window:
    /// folds retroflex/alveolar initials (zh/z, ch/c, sh/s), front/back nasal finals (ing/in, eng/en),
    /// and oral numeral "liang" <-> "er" ("两" <-> "二").
    /// Note: "jiang" -> "jian" remains distinct from "xian" ("现"), preserving sentence boundaries.
    static func fuzzyPhoneticKey(_ strictKey: String) -> String {
        guard !strictKey.isEmpty, strictKey.utf8.allSatisfy({ $0 >= 97 && $0 <= 122 }) else {
            return strictKey
        }
        if strictKey == "liang" { return "er" }
        var s = strictKey
        if s.hasPrefix("zh") { s = "z" + s.dropFirst(2) }
        else if s.hasPrefix("ch") { s = "c" + s.dropFirst(2) }
        else if s.hasPrefix("sh") { s = "s" + s.dropFirst(2) }

        if s.hasSuffix("ing") { s = String(s.dropLast(3)) + "in" }
        else if s.hasSuffix("eng") { s = String(s.dropLast(3)) + "en" }
        return s
    }

    /// Precomputes digit-by-digit spoken fuzzy pinyin for raw digit tokens (like "2026" -> ["er","lin","er","liu"])
    /// so years/codes read aloud in Chinese digits still advance smoothly without altering ScriptTokenizer.
    private static func spokenDigitPinyinSequence(_ token: String) -> [String]? {
        guard token.count >= 1 && token.count <= 6,
              token.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
        let digitMap: [Character: String] = [
            "0": "lin", "1": "yi", "2": "er", "3": "san", "4": "si",
            "5": "wu", "6": "liu", "7": "qi", "8": "ba", "9": "jiu"
        ]
        let mapped = token.compactMap { digitMap[$0] }
        return mapped.count == token.count ? mapped : nil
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
