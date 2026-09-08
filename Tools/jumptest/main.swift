import Foundation

var failures = 0
func check(_ value: Bool, _ message: String) {
    if !value { failures += 1 }
    print("\(value ? "PASS" : "FAIL") \(message)")
}
let beginning = ScriptTokenizer.tokens("今天我们准备开始介绍全新的产品功能")
let filler = ScriptTokenizer.tokens(String(repeating: "春夏秋冬山川河流", count: 8))
let destination = ScriptTokenizer.tokens("我们在云端部署语音识别服务然后开始练习")
let script = beginning + filler + destination

func run(_ label: String, spoken: [String], backward: Bool = false) {
    let e = AlignmentEngine(script: script)
    var transcript = backward ? destination : beginning
    _ = e.consume(recognizedTail: transcript)
    let start = backward ? 0 : beginning.count + filler.count
    var first: Int?
    var stalls = 0
    var wrong = 0
    var last = e.cursor
    for (i, token) in spoken.enumerated() {
        transcript.append(token)
        let c = e.consume(recognizedTail: transcript)
        if c > start && c <= start + i + 1 {
            if first == nil { first = i + 1 }
            else if c == last { stalls += 1 }
        } else if first != nil { wrong += 1 }
        last = c
    }
    print("RESULT \(label) first=\(first ?? -1) stallsAfter=\(stalls) wrongAfter=\(wrong) end=\(e.cursor)")
    check(e.cursor == start + spoken.count, "\(label) reaches spoken end")
    check(wrong == 0, "\(label) stays in destination after acquisition")
}
run("forward-exact", spoken: destination)
run("forward-homophones", spoken: ScriptTokenizer.tokens("我们在运端布署语音识别服务然后开始练习"))
run("backward", spoken: beginning, backward: true)
var mistakes = destination
mistakes[8] = "错"
mistakes[12] = "错"
run("jump-then-errors", spoken: mistakes)

let repeated = beginning + filler + ScriptTokenizer.tokens("欢迎来到今天课堂我们先学习苹果") + filler + ScriptTokenizer.tokens("欢迎来到今天课堂我们先学习香蕉")
let e = AlignmentEngine(script: repeated)
_ = e.consume(recognizedTail: beginning)
let before = e.cursor
let ambiguous = beginning + ScriptTokenizer.tokens("欢迎来到今天课堂")
for _ in 0..<4 { _ = e.consume(recognizedTail: ambiguous) }
check(e.cursor == before, "ambiguous repeated remote phrase does not choose arbitrary paragraph")

let revision = AlignmentEngine(script: script)
var speech = beginning + destination
_ = revision.consume(recognizedTail: speech)
let end = revision.cursor
speech.removeLast()
_ = revision.consume(recognizedTail: speech)
check(revision.cursor == end, "ASR shortening does not count as reread")
speech.append(destination.last!)
_ = revision.consume(recognizedTail: speech)
check(revision.cursor == end, "restored ASR hypothesis stays stable")

let recovery = AlignmentEngine(script: script)
var offscript = beginning + ScriptTokenizer.tokens("嗯这个事情我想补充另外一个看法")
_ = recovery.consume(recognizedTail: beginning)
for token in destination { offscript.append(token); _ = recovery.consume(recognizedTail: offscript) }
check(recovery.cursor == script.count, "returns after off-script speech")
exit(failures == 0 ? 0 : 1)
