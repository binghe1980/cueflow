import AppKit
import SwiftUI

/// TextKit owns both wrapping and glyph positions. Offsets supplied by the
/// recognizer are Swift Character offsets, not UTF-16 indexes.
/// Supports:
///  • Rich oral markup (`emphasisRanges` in warm gold, `stageCueRanges` in soft sky-cyan)
///  • Click-any-line to immediately anchor the voice-follow cursor (`onSeek`)
///  • Free two-finger trackpad vertical scrolling to preview ahead/behind (auto-resumes on speech)
struct FollowingTextView: NSViewRepresentable {
    var text: String
    var fontSize: CGFloat
    var highlight: Double
    var scrollLead: Double
    var anchorFraction: CGFloat
    var reset: UUID
    var reread: Int
    var confirmedOffset: Int = 0
    var diagnosticSequence: Int = 0
    var recognitionTime: Double = 0
    var emphasisRanges: [Range<Int>] = []
    var stageCueRanges: [Range<Int>] = []
    var onSeek: ((Int) -> Void)? = nil

    func makeNSView(context: Context) -> FollowingTextCanvas { FollowingTextCanvas() }
    func updateNSView(_ view: FollowingTextCanvas, context: Context) {
        view.update(self)
    }
}

final class FollowingTextCanvas: NSView {
    private let storage = NSTextStorage()
    private let manager = NSLayoutManager()
    private let container = NSTextContainer(size: .zero)
    private var input: FollowingTextView?
    private var utf16Offsets: [Int] = [0]
    private var measuredWidth: CGFloat = -1
    private(set) var scrollY: CGFloat = 0
    private var targetY: CGFloat = 0
    private var manualScrollOverrideY: CGFloat? = nil
    private var lastScrollLeadBeforeManual: Double = 0
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var lastHighlight = -1
    private var relocating = false
    private var lastDiagnosticSequence = -1
    private var lastDiagnosticFrame: Double = 0
    private var downScreenPoint: NSPoint? = nil
    private var downEvent: NSEvent? = nil
    private var draggedWindowDuringPress = false
    override var isFlipped: Bool { true }

    private static let unreadWhite = NSColor.white.withAlphaComponent(0.96)
    private static let unreadGold = NSColor(srgbRed: 1.0, green: 0.83, blue: 0.36, alpha: 1.0)
    private static let stageCyan = NSColor(srgbRed: 0.48, green: 0.83, blue: 0.98, alpha: 0.88)
    private static let readDim = NSColor.white.withAlphaComponent(0.42)
    private static let activeGreen = NSColor.systemGreen

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        super.resetCursorRects()
        if input?.onSeek != nil {
            addCursorRect(bounds, cursor: .pointingHand)
        }
    }

    func update(_ value: FollowingTextView) {
        let previous = input
        let rebuild = previous?.text != value.text
            || previous?.fontSize != value.fontSize
            || previous?.emphasisRanges != value.emphasisRanges
            || previous?.stageCueRanges != value.stageCueRanges
        let reset = previous?.reset != value.reset
        let reread = previous?.reread != value.reread
        input = value

        if reset {
            scrollY = 0
            targetY = 0
            manualScrollOverrideY = nil
            relocating = false
        } else if reread {
            manualScrollOverrideY = nil
            relocating = true
        } else if manualScrollOverrideY != nil && abs(value.scrollLead - lastScrollLeadBeforeManual) > 1.2 {
            // Speaker resumed reading aloud — release manual trackpad preview smoothly!
            manualScrollOverrideY = nil
        }

        if rebuild {
            utf16Offsets = [0]
            for character in value.text {
                utf16Offsets.append(utf16Offsets.last! + String(character).utf16.count)
            }
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = value.fontSize * 0.32
            let baseAttr = NSMutableAttributedString(string: value.text, attributes: [
                .font: NSFont.systemFont(ofSize: value.fontSize, weight: .medium),
                .foregroundColor: Self.unreadWhite,
                .paragraphStyle: paragraph
            ])
            applyBaseMarkupFonts(to: baseAttr, value: value)
            storage.setAttributedString(baseAttr)
            setAccessibilityValue(value.text)
            lastHighlight = -1
            measuredWidth = -1
            window?.invalidateCursorRects(for: self)
        }
        refreshLayout()
        updateHighlight()
        advance()
    }

    private func applyBaseMarkupFonts(to attr: NSMutableAttributedString, value: FollowingTextView) {
        let boldFont = NSFont.systemFont(ofSize: value.fontSize, weight: .bold)
        let cueFont = NSFont.systemFont(ofSize: max(12, value.fontSize * 0.86), weight: .semibold)
        for r in value.emphasisRanges {
            let nsRange = utf16Range(r)
            if nsRange.length > 0 {
                attr.addAttribute(.font, value: boldFont, range: nsRange)
            }
        }
        for r in value.stageCueRanges {
            let nsRange = utf16Range(r)
            if nsRange.length > 0 {
                attr.addAttribute(.font, value: cueFont, range: nsRange)
            }
        }
    }

    override func layout() {
        super.layout()
        refreshLayout()
        advance()
    }

    // MARK: - Interactive Trackpad Scroll & Click-to-Seek

    override func scrollWheel(with event: NSEvent) {
        guard storage.length > 0, bounds.height > 0 else { return }
        let rawY = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.deltaY * 10
        guard abs(rawY) > 0.1 else { return }
        let delta = event.isDirectionInvertedFromDevice ? rawY : -rawY
        manager.ensureLayout(for: container)
        let totalHeight = manager.usedRect(for: container).height
        let maxScroll = max(0, totalHeight - bounds.height * 0.45)
        let base = manualScrollOverrideY ?? scrollY
        let next = min(max(0, base + delta), maxScroll)
        manualScrollOverrideY = next
        scrollY = next
        lastScrollLeadBeforeManual = input?.scrollLead ?? 0
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        downScreenPoint = NSEvent.mouseLocation
        downEvent = event
        draggedWindowDuringPress = false
    }

    override func mouseDragged(with event: NSEvent) {
        if let start = downScreenPoint {
            let cur = NSEvent.mouseLocation
            if hypot(cur.x - start.x, cur.y - start.y) >= 4 {
                draggedWindowDuringPress = true
            }
        }
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            downScreenPoint = nil
            downEvent = nil
            draggedWindowDuringPress = false
        }
        guard !draggedWindowDuringPress,
              let input, let onSeek = input.onSeek, storage.length > 0 else {
            return
        }
        let localPt = convert(event.locationInWindow, from: nil)
        guard bounds.contains(localPt) else { return }
        let textPt = NSPoint(x: max(0, min(bounds.width - 1, localPt.x)),
                             y: max(0, localPt.y + scrollY))
        manager.ensureLayout(for: container)
        let utf16Idx = manager.characterIndex(for: textPt, in: container, fractionOfDistanceBetweenInsertionPoints: nil)
        let charIdx = characterOffset(forUTF16: utf16Idx)
        let snapped = snapToClauseStartIfNear(charIdx, in: input.text)
        manualScrollOverrideY = nil
        onSeek(snapped)
    }

    private func characterOffset(forUTF16 target: Int) -> Int {
        var lo = 0
        var hi = utf16Offsets.count - 1
        while lo < hi {
            let mid = (lo + hi + 1) / 2
            if utf16Offsets[mid] <= target {
                lo = mid
            } else {
                hi = mid - 1
            }
        }
        return lo
    }

    private func snapToClauseStartIfNear(_ index: Int, in text: String) -> Int {
        let chars = Array(text)
        guard !chars.isEmpty else { return 0 }
        let clamped = min(max(0, index), chars.count - 1)
        let delimiters: Set<Character> = ["\n", "。", "！", "？", "!", "?", "；", ";"]
        // Walk back up to 6 chars; if we hit a sentence start, snap cleanly to it.
        var probe = clamped
        var steps = 0
        while probe > 0 && steps < 6 {
            if delimiters.contains(chars[probe - 1]) {
                return probe
            }
            probe -= 1
            steps += 1
        }
        return clamped
    }

    private func refreshLayout() {
        guard abs(measuredWidth - bounds.width) > 0.5 else { return }
        measuredWidth = bounds.width
        container.containerSize = NSSize(width: max(1, bounds.width), height: .greatestFiniteMagnitude)
        manager.ensureLayout(for: container)
        relocating = true
    }

    private func utf16(_ offset: Int) -> Int {
        utf16Offsets[min(max(0, offset), utf16Offsets.count - 1)]
    }

    private func utf16Range(_ charRange: Range<Int>) -> NSRange {
        let start = utf16(charRange.lowerBound)
        let end = utf16(charRange.upperBound)
        return NSRange(location: start, length: max(0, end - start))
    }

    private func updateHighlight() {
        guard let input else { return }
        let totalChars = max(0, utf16Offsets.count - 1)
        let end = min(max(0, Int(input.highlight)), totalChars)
        guard end != lastHighlight else { return }

        storage.beginEditing()
        // 1. Reset full unread baseline + rich markup colors cleanly when seeking backwards or first build,
        //    or update affected window around moving cursor.
        let fullReset = lastHighlight < 0 || end < lastHighlight
        let lower = fullReset ? 0 : max(0, min(lastHighlight, end) - 8)
        let upper = fullReset ? totalChars : max(max(0, lastHighlight), end)

        if upper > lower {
            storage.addAttribute(.foregroundColor, value: Self.unreadWhite,
                                 range: NSRange(location: utf16(lower), length: utf16(upper) - utf16(lower)))
            // Re-apply gold emphasis for unread spans overlapping lower..<upper
            for r in input.emphasisRanges where r.upperBound > lower && r.lowerBound < upper {
                let unreadPart = max(r.lowerBound, end)..<min(r.upperBound, upper)
                if !unreadPart.isEmpty {
                    storage.addAttribute(.foregroundColor, value: Self.unreadGold, range: utf16Range(unreadPart))
                }
            }
        }

        let dimEnd = max(0, end - 6)
        if dimEnd > lower {
            storage.addAttribute(.foregroundColor, value: Self.readDim,
                                 range: NSRange(location: utf16(lower), length: utf16(dimEnd) - utf16(lower)))
        }
        if end > dimEnd {
            storage.addAttribute(.foregroundColor, value: Self.activeGreen,
                                 range: NSRange(location: utf16(dimEnd), length: utf16(end) - utf16(dimEnd)))
        }

        // Keep stage cues tinted softly (dimmed once passed, bright sky-cyan ahead)
        for r in input.stageCueRanges where r.upperBound > lower && r.lowerBound < upper {
            let color = r.upperBound <= dimEnd ? Self.stageCyan.withAlphaComponent(0.38) : Self.stageCyan
            storage.addAttribute(.foregroundColor, value: color, range: utf16Range(r))
        }

        storage.endEditing()
        lastHighlight = end
    }

    private func advance() {
        guard let input, storage.length > 0, bounds.height > 0 else { return }
        if let manualY = manualScrollOverrideY {
            scrollY = manualY
            needsDisplay = true
            return
        }
        manager.ensureLayout(for: container)
        let index = min(storage.length - 1, utf16(Int(input.scrollLead)))
        let glyph = manager.glyphIndexForCharacter(at: index)
        var range = NSRange()
        let line = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &range)
        let used = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
        let x = manager.location(forGlyphAt: glyph).x
        let progress = min(1, max(0, x / max(1, used.width)))
        let anchor = min(bounds.height * input.anchorFraction,
                         max(0, bounds.height - line.height * 2))
        let desired = max(0, line.minY + progress * line.height - anchor)
        if relocating { targetY = desired }
        else { targetY = max(targetY, desired) }
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.05, max(0, now - lastTick))
        lastTick = now
        if abs(targetY - scrollY) > bounds.height * 0.75 {
            scrollY = targetY - (targetY > scrollY ? 1 : -1) * min(line.height, bounds.height * 0.25)
        }
        scrollY += (targetY - scrollY) * (1 - exp(-20 * dt))
        if abs(targetY - scrollY) < 0.5 { scrollY = targetY; relocating = false }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard storage.length > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        bounds.clip()
        let visible = NSRect(x: 0, y: scrollY, width: bounds.width, height: bounds.height)
        let range = manager.glyphRange(forBoundingRect: visible, in: container)
        manager.drawGlyphs(forGlyphRange: range, at: NSPoint(x: 0, y: -scrollY))
        NSGraphicsContext.restoreGraphicsState()
        recordVisibleGeometry()
    }

    private func recordVisibleGeometry() {
        guard FollowDiagnostics.shared.enabled, let input, storage.length > 0 else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard input.diagnosticSequence != lastDiagnosticSequence || now - lastDiagnosticFrame >= 0.2 else { return }
        lastDiagnosticSequence = input.diagnosticSequence
        lastDiagnosticFrame = now
        let index = min(storage.length - 1, utf16(input.confirmedOffset))
        let glyph = manager.glyphIndexForCharacter(at: index)
        var currentRange = NSRange()
        let current = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &currentRange)
        var nextVisible = -1.0
        var followingLines = 0.0
        var next = NSMaxRange(currentRange)
        while next < manager.numberOfGlyphs {
            var nextRange = NSRange()
            let rect = manager.lineFragmentRect(forGlyphAt: next, effectiveRange: &nextRange)
            let fullyVisible = rect.minY >= scrollY && rect.maxY <= scrollY + bounds.height
            if next == NSMaxRange(currentRange) { nextVisible = fullyVisible ? 1 : 0 }
            if fullyVisible { followingLines += 1 }
            if rect.maxY > scrollY + bounds.height || NSMaxRange(nextRange) <= next { break }
            next = NSMaxRange(nextRange)
        }
        FollowDiagnostics.shared.record(.frame, [
            "sequence": Double(input.diagnosticSequence),
            "sinceRecognitionMs": input.recognitionTime > 0 ? (now - input.recognitionTime) * 1000 : -1,
            "currentVisible": current.minY >= scrollY && current.maxY <= scrollY + bounds.height ? 1 : 0,
            "nextVisible": nextVisible, "followingLines": followingLines,
            "height": bounds.height, "width": bounds.width, "fontSize": input.fontSize,
            "lineHeight": current.height, "scrollError": abs(targetY - scrollY)
        ])
    }
}
