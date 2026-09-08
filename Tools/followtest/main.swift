// Standalone actual TextKit rendering / viewport regression; no microphone used.
import AppKit
import SwiftUI

let app = NSApplication.shared
let canvas = FollowingTextCanvas(frame: NSRect(x: 0, y: 0, width: 440, height: 190))
let window = NSWindow(contentRect: canvas.frame, styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = canvas
let script = String(repeating: "今天我们从容地介绍这个产品，让下一句话提前显示。你好👨‍👩‍👧‍👦，欢迎使用 CueFlow。", count: 12)
var input = FollowingTextView(text: script, fontSize: 26, highlight: 0, scrollLead: 0,
                              anchorFraction: 0.2, reset: UUID(), reread: 0)
var failures = 0
func check(_ condition: Bool, _ message: String) {
    print("\(condition ? "PASS" : "FAIL") \(message)")
    if !condition { failures += 1 }
}
func settle(_ frames: Int = 90) {
    for _ in 0..<frames {
        input.confirmedOffset = Int(input.highlight)
        canvas.update(input)
        canvas.display()
        usleep(16000)
    }
}
settle(2)
check(canvas.scrollY < 1, "start at top")
input.highlight = 140; input.scrollLead = 145
settle(12)
let fastPosition = canvas.scrollY
settle()
print("settle delta: \(canvas.scrollY - fastPosition)")
check(abs(canvas.scrollY - fastPosition) < 5, "cross-screen relocation settles within 200ms after recognition")
check(canvas.scrollY > 190, "unbroken paragraph scrolls in middle, including emoji and Latin")
let advanced = canvas.scrollY
input.scrollLead = 140
for seconds in [1, 3, 10] {
    settle(seconds * 60)
    check(canvas.scrollY >= advanced, "pause \(seconds)s does not rebound")
}
input.highlight = 30; input.scrollLead = 30; input.reread += 1
settle()
check(canvas.scrollY < advanced, "confirmed reread scrolls back")
canvas.setFrameSize(NSSize(width: 300, height: 190))
input.fontSize = 32
settle()
check(canvas.scrollY.isFinite, "width and font relayout remains valid")
input.highlight = 0; input.scrollLead = 0; input.reset = UUID()
settle()
check(canvas.scrollY < 1, "new session resets to top")
input.highlight = 75; input.scrollLead = 78
settle()
canvas.display()
if let rep = canvas.bitmapImageRepForCachingDisplay(in: canvas.bounds) {
    canvas.cacheDisplay(in: canvas.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
exit(failures == 0 ? 0 : 1)
