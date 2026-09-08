import AppKit
import SwiftUI

/// TextKit owns both wrapping and glyph positions. Offsets supplied by the
/// recognizer are Swift Character offsets, not UTF-16 indexes.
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
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var lastHighlight = -1
    private var relocating = false
    private var lastDiagnosticSequence = -1
    private var lastDiagnosticFrame: Double = 0
    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(_ value: FollowingTextView) {
        let previous = input
        let rebuild = previous?.text != value.text || previous?.fontSize != value.fontSize
        let reset = previous?.reset != value.reset
        let reread = previous?.reread != value.reread
        input = value
        if reset { scrollY = 0; targetY = 0; relocating = false }
        else if reread { relocating = true }
        if rebuild {
            utf16Offsets = [0]
            for character in value.text {
                utf16Offsets.append(utf16Offsets.last! + String(character).utf16.count)
            }
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = value.fontSize * 0.24
            storage.setAttributedString(NSAttributedString(string: value.text, attributes: [
                .font: NSFont.systemFont(ofSize: value.fontSize),
                .foregroundColor: NSColor.white,
                .paragraphStyle: paragraph
            ]))
            setAccessibilityValue(value.text)
            lastHighlight = -1
            measuredWidth = -1
        }
        refreshLayout()
        updateHighlight()
        advance()
    }

    override func layout() {
        super.layout()
        refreshLayout()
        advance()
    }

    private func refreshLayout() {
        guard abs(measuredWidth - bounds.width) > 0.5 else { return }
        measuredWidth = bounds.width
        container.containerSize = NSSize(width: max(1, bounds.width), height: .greatestFiniteMagnitude)
        manager.ensureLayout(for: container)
        // Geometry changes re-anchor to the same spoken character.
        relocating = true
    }

    private func utf16(_ offset: Int) -> Int {
        utf16Offsets[min(max(0, offset), utf16Offsets.count - 1)]
    }

    private func updateHighlight() {
        guard let input else { return }
        let end = min(max(0, Int(input.highlight)), utf16Offsets.count - 1)
        guard end != lastHighlight else { return }
        // Only touch the moving highlight boundary; keep layout/font metrics fixed.
        let lower = max(0, min(lastHighlight, end) - 6)
        let upper = max(max(0, lastHighlight), end)
        storage.beginEditing()
        if upper > lower {
            storage.addAttribute(.foregroundColor, value: NSColor.white,
                                 range: NSRange(location: utf16(lower), length: utf16(upper) - utf16(lower)))
        }
        let dimEnd = max(0, end - 6)
        if dimEnd > lower {
            storage.addAttribute(.foregroundColor, value: NSColor.white.withAlphaComponent(0.48),
                                 range: NSRange(location: utf16(lower), length: utf16(dimEnd) - utf16(lower)))
        }
        if end > dimEnd {
            storage.addAttribute(.foregroundColor, value: NSColor.systemGreen,
                                 range: NSRange(location: utf16(dimEnd), length: utf16(end) - utf16(dimEnd)))
        }
        storage.endEditing()
        lastHighlight = end
    }

    private func advance() {
        guard let input, storage.length > 0, bounds.height > 0 else { return }
        manager.ensureLayout(for: container)
        let index = min(storage.length - 1, utf16(Int(input.scrollLead)))
        let glyph = manager.glyphIndexForCharacter(at: index)
        var range = NSRange()
        let line = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &range)
        let used = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
        let x = manager.location(forGlyphAt: glyph).x
        // Smooth progress within a wrapped line reveals the next line gradually.
        let progress = min(1, max(0, x / max(1, used.width)))
        let anchor = min(bounds.height * input.anchorFraction,
                         max(0, bounds.height - line.height * 2))
        let desired = max(0, line.minY + progress * line.height - anchor)
        if relocating { targetY = desired }
        else { targetY = max(targetY, desired) }
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.05, max(0, now - lastTick))
        lastTick = now
        // Cross-screen relocation should reveal the destination immediately,
        // rather than animate through paragraphs the reader has skipped.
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
