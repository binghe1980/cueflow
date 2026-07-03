//
//  main.swift  (Tools/studiotest)
//  Standalone self-test for the F9 template catalog & request assembly.
//  Not part of the app target.
//
//  Run (from repo root):
//    swiftc notchprompt/ScriptTemplates.swift notchprompt/StudioGenerator.swift \
//      notchprompt/StudioClient.swift Tools/studiotest/main.swift -o .build-dd/studiotest \
//      && .build-dd/studiotest notchprompt/Templates.json
//

import Foundation

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    if cond {
        print("  ok  - \(msg)")
    } else {
        failures += 1
        print("  FAIL- \(msg)")
    }
}

let jsonPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "notchprompt/Templates.json"

print("studiotest: \(jsonPath)")

// MARK: Catalog decoding

guard let catalog = try? TemplateCatalog.load(from: URL(fileURLWithPath: jsonPath)) else {
    print("  FAIL- Templates.json failed to decode")
    exit(1)
}

let expectedIDs = ["short-video", "live-opening", "product-intro", "course", "podcast-opening", "interview", "rewrite"]
check(catalog.templates.count == 7, "catalog has 7 templates (got \(catalog.templates.count))")
check(catalog.templates.map(\.id) == expectedIDs, "template ids & order match PRD")
check(catalog.templates.filter { !$0.isHidden }.count == 6, "picker shows exactly 6 (rewrite hidden)")

for t in catalog.templates {
    check(!t.fields.isEmpty, "\(t.id): has fields")
    check(t.fields.contains { $0.required }, "\(t.id): has at least one required field")
    check(t.durationPresets.isEmpty || t.durationPresets.contains(t.defaultDuration),
          "\(t.id): defaultDuration ∈ presets (or content-length mode)")
    check(t.fields.allSatisfy { $0.maxLength > 0 }, "\(t.id): all maxLength > 0")
    check(t.fields.contains { $0.importAllowed }, "\(t.id): has an import-capable material field")
    check(Set(t.fields.map(\.id)).count == t.fields.count, "\(t.id): field ids unique")
    for f in t.fields {
        check(!f.label.zh.isEmpty && !f.label.en.isEmpty, "\(t.id).\(f.id): label localized both languages")
        if f.kind == .segmented {
            let opts = f.options ?? []
            check(opts.count >= 2, "\(t.id).\(f.id): segmented has ≥2 options")
            if let def = f.defaultOption {
                check(opts.contains { $0.id == def }, "\(t.id).\(f.id): defaultOption exists in options")
            }
        }
    }
}

// MARK: Localized text resolution

if let sv = catalog.template("short-video") {
    check(sv.name.text(for: "zh-Hans") == "短视频口播", "localized name zh")
    check(sv.name.text(for: "en") == "Short Video", "localized name en")
}

// MARK: Field sanitizing / validation

if let sv = catalog.template("short-video") {
    let raw = [
        "topic": "  测试主题  ",
        "corePoints": String(repeating: "长", count: 5000),   // over 2000 cap
        "audience": "   ",                                     // whitespace-only → dropped
        "unknownField": "should be ignored"
    ]
    let clean = StudioRequest.sanitizedFields(raw, template: sv)
    check(clean["topic"] == "测试主题", "sanitize trims whitespace")
    check(clean["corePoints"]?.count == 2000, "sanitize clamps to maxLength")
    check(clean["audience"] == nil, "sanitize drops whitespace-only values")
    check(clean["unknownField"] == nil, "sanitize drops unknown field ids")

    let missing = StudioRequest.missingRequiredFields(["topic": "x"], template: sv)
    check(missing == ["corePoints"], "missing-required reports corePoints (got \(missing))")
    let none = StudioRequest.missingRequiredFields(["topic": "x", "corePoints": "y"], template: sv)
    check(none.isEmpty, "missing-required empty when all filled")
}

// MARK: Request encoding round-trip (wire contract)

if let t = catalog.template("interview") {
    let req = StudioRequest(
        templateId: t.id, templateVersion: t.version, locale: "zh",
        targetDurationSec: 120, tone: .professional,
        fields: ["targetRole": "PM", "experiences": "a\nb"], regenerate: false,
        effort: "fast"
    )
    if let data = try? JSONEncoder().encode(req),
       let back = try? JSONDecoder().decode(StudioRequest.self, from: data) {
        check(back == req, "StudioRequest encodes/decodes round-trip")
        let json = String(data: data, encoding: .utf8) ?? ""
        check(json.contains("\"templateId\":\"interview\""), "wire JSON uses templateId key")
        check(json.contains("\"effort\":\"fast\""), "wire JSON carries effort")
    } else {
        check(false, "StudioRequest round-trip")
    }
}

// MARK: SSE line parsing (gateway wire format)

check(StudioSSE.isDone("data: [DONE]"), "SSE [DONE] detected")
check(StudioSSE.isDone("data:[DONE]"), "SSE [DONE] without space detected")
check(!StudioSSE.isDone("data: {}"), "SSE json line is not DONE")
check(StudioSSE.delta(fromLine: #"data: {"choices":[{"delta":{"content":"你好"}}]}"#) == "你好", "SSE delta extracts CJK content")
check(StudioSSE.delta(fromLine: #"data:{"choices":[{"delta":{"content":"a\nb"}}]}"#) == "a\nb", "SSE delta preserves newlines")
check(StudioSSE.delta(fromLine: "data: [DONE]") == nil, "SSE delta nil for [DONE]")
check(StudioSSE.delta(fromLine: ": keep-alive comment") == nil, "SSE delta nil for comment line")
check(StudioSSE.delta(fromLine: "event: message") == nil, "SSE delta nil for event line")
check(StudioSSE.delta(fromLine: "data: ") == nil, "SSE delta nil for empty payload")
check(StudioSSE.delta(fromLine: "data: not-json") == nil, "SSE delta nil for garbage payload")
check(StudioSSE.delta(fromLine: #"data: {"choices":[]}"#) == nil, "SSE delta nil when choices empty")
check(StudioSSE.delta(fromLine: #"data: {"choices":[{"delta":{}}]}"#) == nil, "SSE delta nil when content missing")

print(failures == 0 ? "studiotest: ALL PASS" : "studiotest: \(failures) FAILURE(S)")
exit(failures == 0 ? 0 : 1)
