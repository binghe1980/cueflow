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
    /// Tokenize a script into normalized tokens with source offsets.
    static func tokenize(_ source: String) -> [ScriptToken] {
        var tokens: [ScriptToken] = []
        let chars = Array(source)
        var wordStart = -1
        var wordChars = ""

        func flushWord(end: Int) {
            guard wordStart >= 0, !wordChars.isEmpty else { wordStart = -1; wordChars = ""; return }
            let norm = normalize(wordChars)
            if !norm.isEmpty {
                if let reading = quantityReading(norm, chars: chars, start: wordStart, end: end) {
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

    /// Narrowly normalize integer quantities: "100万" and "一百万" must
    /// sound the same to the aligner. Leave identifiers, years, English and
    /// decimal expressions alone rather than guessing their spoken form.
    private static func quantityReading(_ normalized: String, chars: [Character], start: Int, end: Int) -> String? {
        guard end < chars.count, "十百千万萬亿億元块塊个個".contains(chars[end]),
              normalized.count <= 12,
              normalized.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
              normalized.count == 1 || normalized.first != "0",
              let number = Int64(normalized) else { return nil }
        if start >= 2, ".．:：".contains(chars[start - 1]), chars[start - 2].isNumber { return nil }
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
