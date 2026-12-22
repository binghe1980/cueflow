//
//  OralMarkup.swift
//  Cueflow
//
//  Lightweight oral-prompting markup parser & styler:
//   • `**重点词**` -> strips the `**` delimiters on screen and highlights the phrase
//     in warm amber-gold (#FFD166) with semibold weight so key emphasis pops at a glance.
//   • `【停顿 2 秒】` / `【微笑看镜头】` -> kept visible on screen as a distinct soft-cyan
//     stage cue, and automatically marked as non-spoken so Voice Follow skips right
//     past stage directions without waiting for the speaker to read them aloud!
//
//  Pure Foundation core (`OralMarkupDocument`) so CLI regression tests can compile it
//  without AppKit/SwiftUI when needed.
//

import Foundation
#if canImport(SwiftUI)
import SwiftUI
#endif
#if canImport(AppKit)
import AppKit
#endif

struct OralMarkupDocument: Equatable {
    /// Clean text shown on the prompter (with `**` syntax markers stripped).
    let displayText: String
    /// Character offset ranges `(start..<end)` in `displayText` that are `**emphasis**`.
    let emphasisRanges: [Range<Int>]
    /// Character offset ranges `(start..<end)` in `displayText` that are `【stage cues】` (skipped by ASR).
    let stageCueRanges: [Range<Int>]

    func isStageCueCharacter(at index: Int) -> Bool {
        for r in stageCueRanges {
            if r.contains(index) { return true }
        }
        return false
    }
}

enum OralMarkup {
    /// Parses `**emphasis**` and `【stage cues】` into a clean display string + character offset ranges.
    /// Unmatched `**` or `【` pass through literally so half-typed text never disappears.
    static func parse(_ raw: String) -> OralMarkupDocument {
        let chars = Array(raw)
        let n = chars.count
        var out: [Character] = []
        out.reserveCapacity(n)

        var emphasis: [Range<Int>] = []
        var stageCues: [Range<Int>] = []

        var i = 0
        while i < n {
            // 1. Stage cue: 【...】 (single-line bounded so an unclosed bracket doesn't swallow paragraphs)
            if chars[i] == "【" {
                var closeIdx: Int? = nil
                var j = i + 1
                while j < n && chars[j] != "\n" {
                    if chars[j] == "】" {
                        closeIdx = j
                        break
                    }
                    j += 1
                }
                if let close = closeIdx, close > i + 1 {
                    let startOut = out.count
                    out.append(contentsOf: chars[i...close])
                    let endOut = out.count
                    stageCues.append(startOut..<endOut)
                    i = close + 1
                    continue
                }
            }

            // 2. Emphasis: **...** (single-line bounded, non-empty inner content)
            if i + 1 < n && chars[i] == "*" && chars[i + 1] == "*" {
                var closeIdx: Int? = nil
                var j = i + 2
                while j + 1 < n && chars[j] != "\n" {
                    if chars[j] == "*" && chars[j + 1] == "*" {
                        closeIdx = j
                        break
                    }
                    j += 1
                }
                if let close = closeIdx, close > i + 2 {
                    let startOut = out.count
                    out.append(contentsOf: chars[(i + 2)..<close])
                    let endOut = out.count
                    if endOut > startOut {
                        emphasis.append(startOut..<endOut)
                    }
                    i = close + 2
                    continue
                }
            }

            out.append(chars[i])
            i += 1
        }

        return OralMarkupDocument(
            displayText: String(out),
            emphasisRanges: emphasis,
            stageCueRanges: stageCues
        )
    }

    #if canImport(SwiftUI)
    /// Builds a styled SwiftUI `AttributedString` for Auto-Scroll and Mini Prompter views.
    static func styledAttributedString(for raw: String, baseFontSize: CGFloat) -> AttributedString {
        let doc = parse(raw)
        var attr = AttributedString(doc.displayText)
        attr.foregroundColor = Color.white.opacity(0.96)

        if doc.emphasisRanges.isEmpty && doc.stageCueRanges.isEmpty {
            return attr
        }

        let str = doc.displayText
        for r in doc.emphasisRanges {
            if let range = attributedRange(charRange: r, in: str, attributed: attr) {
                // Warm amber-gold emphasis that reads effortlessly on dark backgrounds
                attr[range].foregroundColor = Color(red: 1.0, green: 0.83, blue: 0.36)
                attr[range].font = .system(size: baseFontSize, weight: .bold)
            }
        }
        for r in doc.stageCueRanges {
            if let range = attributedRange(charRange: r, in: str, attributed: attr) {
                attr[range].foregroundColor = Color(red: 0.48, green: 0.83, blue: 0.98).opacity(0.88)
                attr[range].font = .system(size: max(12, baseFontSize * 0.86), weight: .semibold)
            }
        }
        return attr
    }

    private static func attributedRange(charRange: Range<Int>, in string: String, attributed: AttributedString) -> Range<AttributedString.Index>? {
        guard charRange.lowerBound >= 0, charRange.upperBound <= string.count else { return nil }
        let sIdx = string.index(string.startIndex, offsetBy: charRange.lowerBound)
        let eIdx = string.index(string.startIndex, offsetBy: charRange.upperBound)
        guard let aStart = AttributedString.Index(sIdx, within: attributed),
              let aEnd = AttributedString.Index(eIdx, within: attributed) else { return nil }
        return aStart..<aEnd
    }
    #endif
}
