import Foundation
var failures = 0
func check(_ ok: Bool, _ label: String) {
 print("\(ok ? "PASS" : "FAIL") \(label)"); if !ok { failures += 1 }
}
let script = "1万块变100万，是不是觉得我在画饼"
for opening in ["一万块", "1万块", "10000块"] {
 let e = AlignmentEngine(script: ScriptTokenizer.tokens(script))
 let cursor = e.consume(recognizedTail: ScriptTokenizer.tokens(opening))
 check(cursor == 3, "numeric opening anchors at three spoken tokens: \(opening)")
}
check(ScriptTokenizer.tokens("1万块变100万") == ScriptTokenizer.tokens("一万块变一百万"), "spoken and written quantities share comparison tokens")
check(ScriptTokenizer.tokens("１００万元") == ScriptTokenizer.tokens("一百万元"), "fullwidth quantity normalizes")
check(ScriptTokenizer.tokens("100 people use GPT4 version 3.14") == ["100","people","use","gpt4","version","3","14"], "English and mixed letter-number words unchanged")
check(ScriptTokenizer.tokens("3.14万元") == ["3","14","万","元"], "decimal quantity is not misread as two integers")
check(ScriptTokenizer.tokens("001号 2026年 12:30") == ["001","号","2026","年","12","30"], "identifiers years and times unchanged")
let tokens = ScriptTokenizer.tokenize(script)
check(tokens.allSatisfy { $0.start >= 0 && $0.end <= script.count && $0.start < $0.end }, "expanded quantity offsets stay within original text")
check(zip(tokens,tokens.dropFirst()).allSatisfy { $0.end <= $1.end }, "expanded quantity highlight never moves backwards")
let e = AlignmentEngine(script: tokens.map(\.text))
_ = e.consume(recognizedTail: ScriptTokenizer.tokens("一万块"))
let cursor = e.consume(recognizedTail: ScriptTokenizer.tokens("一万块变一百万"))
check(cursor > 0 && tokens[cursor - 1].end == "1万块变100万".count, "spoken quantity maps to exact original character end")
let random = AlignmentEngine(script: tokens.map(\.text))
check(random.consume(recognizedTail: ScriptTokenizer.tokens("八万块")) == 0, "different amount does not start following")
exit(failures == 0 ? 0 : 1)
