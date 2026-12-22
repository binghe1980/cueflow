//
//  ScriptTokenizer.swift
//  Cueflow (随读)
//
//  Pure-Foundation tokenizer used by voice-follow (F3). Splits a script into
//  normalized comparison tokens: CJK is split per character, Latin per word.
//  Each token keeps its character offsets in the source for later highlighting.
//  No app dependencies → unit-testable standalone.
//

import Foundation

struct ScriptToken: Equatable {
    /// Normalized form used for matching (lowercased, punctuation stripped,
    /// full-width folded to half-width).
    let text: String
    /// Character offsets into the source string (end exclusive).
    let start: Int
    let end: Int
}

enum ScriptTokenizer {
    /// Oral CJK units / classifiers before which an integer is spoken in Chinese words
    /// (e.g. "3秒" -> "三秒", "10分钟" -> "十分钟", "100万" -> "一百万").
    /// Leaves "号" and "年" untouched so identifiers ("001号") and 4-digit years ("2026年")
    /// preserve their raw digit token representation.
    private static let oralMeasureUnits: Set<Character> = Set(
        "十百千万萬亿億元块塊个個秒分天周月季倍折次步点點条條套章集期页頁名位种種层層句段篇款台张張份遍轮輪成代级級"
    )

    /// Tokenize a script into normalized tokens with source offsets.
    /// Automatically skips `【...】` stage-direction cues (e.g. `【停顿 2 秒】`) so Voice Follow
    /// never stalls waiting for non-spoken stage reminders!
    static func tokenize(_ source: String, skippedRanges: [Range<Int>] = []) -> [ScriptToken] {
        var tokens: [ScriptToken] = []
        let chars = Array(source)
        var wordStart = -1
        var wordChars = ""

        // Auto-detect inline 【...】 stage directions if caller didn't pre-parse them.
        let effectiveSkips: [Range<Int>] = skippedRanges.isEmpty ? detectInlineStageCueRanges(chars) : skippedRanges
        var skipCursor = 0
        func isSkipped(_ idx: Int) -> Bool {
            while skipCursor < effectiveSkips.count && effectiveSkips[skipCursor].upperBound <= idx {
                skipCursor += 1
            }
            if skipCursor < effectiveSkips.count && effectiveSkips[skipCursor].contains(idx) {
                return true
            }
            return false
        }

        func flushWord(end: Int) {
            guard wordStart >= 0, !wordChars.isEmpty else { wordStart = -1; wordChars = ""; return }
            let norm = normalize(wordChars)
            if !norm.isEmpty {
                if let percent = percentageReading(norm, chars: chars, start: wordStart, end: end) {
                    // Include trailing '%' in the token's highlight span.
                    let spanEnd = min(chars.count, end + 1)
                    for syllable in percent {
                        tokens.append(ScriptToken(text: String(syllable), start: wordStart, end: spanEnd))
                    }
                } else if let reading = quantityReading(norm, chars: chars, start: wordStart, end: end) {
                    // Several spoken syllables can belong to one printed integer.
                    // Keep the original span; never replace the user's script.
                    for syllable in reading {
                        tokens.append(ScriptToken(text: String(syllable), start: wordStart, end: end))
                    }
                } else {
                    tokens.append(ScriptToken(text: norm, start: wordStart, end: end))
                }
            }
            wordStart = -1
            wordChars = ""
        }

        for i in 0..<chars.count {
            if isSkipped(i) {
                flushWord(end: i)
                continue
            }
            let c = chars[i]
            if isCJK(c) {
                flushWord(end: i)
                let norm = normalize(String(c))
                if !norm.isEmpty {
                    tokens.append(ScriptToken(text: norm, start: i, end: i + 1))
                }
            } else if c.isLetter || c.isNumber {
                if wordStart < 0 { wordStart = i }
                wordChars.append(c)
            } else {
                flushWord(end: i)
            }
        }
        flushWord(end: chars.count)
        return tokens
    }

    /// Expand "95%" / "100％" to spoken "百分之九十五" / "百分之一百" in CJK scripts.
    private static func percentageReading(_ normalized: String, chars: [Character], start: Int, end: Int) -> String? {
        guard end < chars.count, "%％".contains(chars[end]),
              normalized.count <= 6,
              normalized.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
              normalized.count == 1 || normalized.first != "0",
              let number = Int64(normalized) else { return nil }
        if start >= 2, ".．:：".contains(chars[start - 1]), chars[start - 2].isNumber { return nil }
        guard let spelled = spellOutChineseInteger(number) else { return nil }
        return "百分之" + spelled
    }

    /// Normalize integer quantities in Chinese oral contexts:
    /// - Before known Chinese measure/time/currency units ("100万" -> "一百万", "3秒" -> "三秒", "10分钟" -> "十分钟")
    /// - After ordinal prefix "第" ("第1" -> "第一") or percentage prefix "百分之" ("百分之95" -> "百分之九十五")
    /// Leaves identifiers ("001号"), years ("2026年"), English, times ("12:30"), and decimals ("3.14") untouched.
    private static func quantityReading(_ normalized: String, chars: [Character], start: Int, end: Int) -> String? {
        guard normalized.count <= 12,
              normalized.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
              normalized.count == 1 || normalized.first != "0",
              let number = Int64(normalized) else { return nil }
        // Do not expand fractional part of decimals or clock times.
        if start >= 2, ".．:：".contains(chars[start - 1]), chars[start - 2].isNumber { return nil }
        // Do not expand integer part of a decimal expression like "3.14万元".
        if end + 1 < chars.count, ".．:：".contains(chars[end]), chars[end + 1].isNumber { return nil }

        let hasUnitAfter = end < chars.count && oralMeasureUnits.contains(chars[end])
        let hasOrdinalBefore = start >= 1 && chars[start - 1] == "第"
        let hasPercentBefore = start >= 3 && chars[start - 3] == "百" && chars[start - 2] == "分" && chars[start - 1] == "之"

        guard hasUnitAfter || hasOrdinalBefore || hasPercentBefore else { return nil }
        return spellOutChineseInteger(number)
    }

    static func spellOutChineseInteger(_ number: Int64) -> String? {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.numberStyle = .spellOut
        guard let reading = formatter.string(from: NSNumber(value: number)),
              reading.allSatisfy(isCJK) else { return nil }
        return reading
    }

    /// Convenience: just the normalized token strings (used for recognized text).
    static func tokens(_ source: String) -> [String] {
        tokenize(source).map(\.text).filter { !$0.isEmpty }
    }

    /// Normalize a fragment: NFKC fold (full→half width), lowercase, keep only
    /// alphanumerics and CJK scalars.
    static func normalize(_ s: String) -> String {
        let folded = s.precomposedStringWithCompatibilityMapping.lowercased()
        var out = String.UnicodeScalarView()
        for u in folded.unicodeScalars where CharacterSet.alphanumerics.contains(u) || isCJKScalar(u) {
            out.append(u)
        }
        return String(out)
    }

    private static func detectInlineStageCueRanges(_ chars: [Character]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        let n = chars.count
        var i = 0
        while i < n {
            if chars[i] == "【" {
                var j = i + 1
                var found: Int? = nil
                while j < n && chars[j] != "\n" {
                    if chars[j] == "】" { found = j; break }
                    j += 1
                }
                if let close = found, close > i + 1 {
                    ranges.append(i..<(close + 1))
                    i = close + 1
                    continue
                }
            }
            i += 1
        }
        return ranges
    }

    // MARK: Classification

    static func isCJK(_ c: Character) -> Bool {
        c.unicodeScalars.contains(where: isCJKScalar)
    }

    static func isCJKScalar(_ u: Unicode.Scalar) -> Bool {
        switch u.value {
        case 0x4E00...0x9FFF,   // CJK Unified Ideographs
             0x3400...0x4DBF,   // Ext A
             0xF900...0xFAFF,   // Compatibility Ideographs
             0x3040...0x30FF,   // Hiragana + Katakana
             0xAC00...0xD7AF:   // Hangul syllables
            return true
        default:
            return false
        }
    }
}
