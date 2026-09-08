//
//  main.swift — standalone verification for ScriptTokenizer + AlignmentEngine.
//  Run: swiftc notchprompt/ScriptTokenizer.swift notchprompt/AlignmentEngine.swift \
//             Tools/aligntest/main.swift -o .build-dd/aligntest && .build-dd/aligntest
//  Not part of the app target (lives outside the synchronized notchprompt/ group).
//

import Foundation

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    print((cond ? "✅ " : "❌ ") + msg)
    if !cond { failures += 1 }
}

// 1) Tokenizer: CJK per char, Latin per word, normalized, punctuation dropped.
let toks = ScriptTokenizer.tokens("Hello, 世界！ 2025  Cueflow")
check(toks == ["hello", "世", "界", "2025", "cueflow"], "tokenize mixed -> \(toks)")

// Full-width fold + lowercase
check(ScriptTokenizer.tokens("ＨＥＬＬＯ") == ["hello"], "full-width folds to half-width lowercase")

// 2) Script under test
let scriptText = "大家好 欢迎来到 Cueflow 这是 一个 提词器 测试 thank you very much"
let script = ScriptTokenizer.tokens(scriptText)
print("script (\(script.count)): \(script)")

// 3) Normal read: spoken == script -> cursor reaches the end.
let t1 = AlignmentEngine.simulate(script: script, spoken: script)
check(t1.last == script.count, "normal read reaches end: \(t1.last ?? -1)/\(script.count)")
check(zip(t1, t1.dropFirst()).allSatisfy { $0.1 >= $0.0 }, "normal read is monotonic non-decreasing")

// 4) Skip: omit "这是 一个" (4 CJK tokens) -> still reaches near the end.
let spokenSkip = ScriptTokenizer.tokens("大家好 欢迎来到 Cueflow 提词器 测试 thank you very much")
let t2 = AlignmentEngine.simulate(script: script, spoken: spokenSkip)
check((t2.last ?? 0) >= script.count - 1, "skip read reaches near end: \(t2.last ?? -1)")

// 5) Re-read: speaker repeats an earlier phrase -> cursor moves backward then recovers.
let spokenReread = ScriptTokenizer.tokens(
    "大家好 欢迎来到 Cueflow 这是 一个 欢迎来到 Cueflow 这是 一个 提词器 测试 thank you very much"
)
let engine = AlignmentEngine(script: script)
var revealed: [String] = []
var trace: [Int] = []
for tok in spokenReread { revealed.append(tok); trace.append(engine.consume(recognizedTail: revealed)) }
print("reread trace: \(trace)")
check(zip(trace, trace.dropFirst()).contains { $0.1 < $0.0 }, "re-read makes the cursor jump backward at some point")
check((trace.last ?? 0) >= script.count - 1, "after re-read, reaches near end: \(trace.last ?? -1)")

// 6) Fuzzy: homophone (云→运) + English near-miss (claude→cloud) still align.
let fuzzyScript = ScriptTokenizer.tokens("我们用 Claude 在云端跑")
let fuzzySpoken = ScriptTokenizer.tokens("我们用 cloud 在运端跑")  // claude→cloud, 云→运(同音)
let tf = AlignmentEngine.simulate(script: fuzzyScript, spoken: fuzzySpoken)
print("fuzzy script: \(fuzzyScript)  trace: \(tf)")
check((tf.last ?? 0) >= fuzzyScript.count - 1, "fuzzy(homophone+near word) reaches end: \(tf.last ?? -1)/\(fuzzyScript.count)")

// Isolated remote phrases must not move the viewport; repeated callbacks
// are not additional evidence. A sustained jump must eventually recover.
let sections = ScriptTokenizer.tokens("今天我们介绍产品功能和使用方法。" + String(repeating: "春夏秋冬山川河流", count: 8) + "请认真检查录音设备是否连接正常然后开始朗读")
let relocation = AlignmentEngine(script: sections)
_ = relocation.consume(recognizedTail: ScriptTokenizer.tokens("今天我们介绍"))
let beforeNoise = relocation.cursor
let remote = ScriptTokenizer.tokens("请认真")
for _ in 0..<8 { _ = relocation.consume(recognizedTail: remote) }
check(relocation.cursor == beforeNoise, "duplicate remote partials do not confirm a jump")
_ = relocation.consume(recognizedTail: ScriptTokenizer.tokens("请认真检"))
check(relocation.cursor == sections.count - ScriptTokenizer.tokens("查录音设备是否连接正常然后开始朗读").count,
      "unique four-token jump acquires in first matching callback")
var remoteProgress: [String] = []
for token in ScriptTokenizer.tokens("请认真检查录音设备是否连接正常然后开始朗读") {
    remoteProgress.append(token)
    _ = relocation.consume(recognizedTail: remoteProgress)
}
check(relocation.cursor == sections.count, "sustained remote speech reacquires script")
let repeated = ScriptTokenizer.tokens("欢迎来到今天的课堂我们学习如何表达。欢迎来到今天的课堂我们学习如何表达。")
let repetitionTrace = AlignmentEngine.simulate(script: repeated, spoken: repeated)
check(repetitionTrace.last == repeated.count, "repeated sentences reach end")
check(zip(repetitionTrace, repetitionTrace.dropFirst()).allSatisfy { $0.1 >= $0.0 }, "repeated sentences do not rewind")

let restarted = AlignmentEngine(script: script)
_ = restarted.consume(recognizedTail: script)
restarted.beginRecognitionSession()
for n in 1...8 { _ = restarted.consume(recognizedTail: Array(script.prefix(n))) }
check(restarted.cursor == 8, "recognizer restart permits a genuine reread of the opening")

let boundaryScript = "第二个步骤是检查窗口的位置，请确保下一句话完整显示，不要等文字滚到边缘才继续。现在直接跳到最后一段。"
let boundary = AlignmentEngine(script: ScriptTokenizer.tokens(boundaryScript))
_ = boundary.consume(recognizedTail: ScriptTokenizer.tokens("不要等文字滚到边"))
let beforeBoundary = boundary.cursor
_ = boundary.consume(recognizedTail: ScriptTokenizer.tokens("第二個步驟是檢查窗口的位置，請確保下一句話完整顯示，不要等文字滾到邊緣才講"))
check(boundary.cursor == beforeBoundary, "wrong Chinese sentence ending does not fuzzy-match into next paragraph")
_ = boundary.consume(recognizedTail: ScriptTokenizer.tokens("不要等文字滚到边缘才继续"))
check(boundary.cursor == ScriptTokenizer.tokens("第二个步骤是检查窗口的位置，请确保下一句话完整显示，不要等文字滚到边缘才继续").count, "corrected sentence ending resumes without overshoot")

print(failures == 0 ? "\nALL PASS ✅" : "\n\(failures) CHECK(S) FAILED ❌")
exit(failures == 0 ? 0 : 1)
