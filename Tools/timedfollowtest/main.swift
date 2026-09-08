import Foundation
var failures = 0
func check(_ condition: Bool, _ label: String) {
    print("\(condition ? "PASS" : "FAIL") \(label)")
    if !condition { failures += 1 }
}
typealias Word = TimedTranscriptGate.Word
var gate = TimedTranscriptGate()
check(gate.consume([Word(text: "<|0.00|>今天开始", start: 0.1, end: 1)], audioEnd: 1) == "今天开始", "timestamp tokens never enter script matching")
check(gate.consume([Word(text: "旧内容重算", start: 0.1, end: 1)], audioEnd: 2) == nil, "old acoustic interval cannot rewind script")
check(gate.consume([Word(text: "下一段", start: 2, end: 3)], audioEnd: 3) == "下一段", "new speech advances")
check(gate.consume([Word(text: "今天开始", start: 3, end: 4)], audioEnd: 4) == "今天开始", "real reread at new audio time is accepted")
check(gate.consume([Word(text: "未来", start: 5, end: 8)], audioEnd: 4) == nil, "future-only timing rejected")
check(gate.consume([Word(text: "尾词", start: 4, end: 8)], audioEnd: 4.5) == "尾词" && gate.audioFrontier == 4.5, "padded last word is bounded to captured audio")
check(gate.consume([Word(text: "无效", start: .nan, end: .infinity)], audioEnd: 6) == nil, "invalid time rejected")
check(gate.consume([Word(text: "旧段", start: 1, end: 2), Word(text: "新段", start: 10, end: 11)], audioEnd: 11) == "新段", "old context expires")
check(gate.consume([Word(text: "<|endoftext|>", start: 11, end: 12)], audioEnd: 12) == nil && gate.audioFrontier == 11, "special-only tokens cannot advance clock")
let buffer = TimedAudioBuffer()
for _ in 0..<500 { buffer.append(Array(repeating: 1, count: 1600)) }
let snapshot = buffer.snapshot()
check(snapshot.total == 800_000 && snapshot.samples.count == 192_000, "50 second capture retains 12 seconds with absolute clock")
buffer.append([2, 3])
check(snapshot.samples.last == 1 && buffer.snapshot().samples.suffix(2) == [2, 3], "inference snapshot stays immutable during capture")
buffer.append(Array(repeating: 4, count: 200_000))
check(buffer.snapshot().samples.count == 192_000 && buffer.snapshot().total == 1_000_002, "oversize input bounded without losing clock")
exit(failures == 0 ? 0 : 1)
