//
//  StudioGenerator.swift
//  Cueflow (随读)
//
//  F9 AI Script Studio — generation abstraction. The wizard talks to
//  `StudioGenerating` only; M1 ships `MockStudioGenerator` (local, offline),
//  M2 swaps in `StudioClient` (Cloudflare gateway, SSE) without UI changes.
//

import Foundation

// MARK: - Errors (wire contract, PRD §6.2)

enum StudioError: LocalizedError, Equatable {
    case offline
    case quotaExceeded(resetHint: String?)   // 429
    case upstreamFailed                      // 502
    case maintenance                         // 503
    case badRequest                          // 400
    case interrupted                         // stream dropped mid-generation

    var errorDescription: String? {
        switch self {
        case .offline: return "offline"
        case .quotaExceeded: return "quota exceeded"
        case .upstreamFailed: return "upstream failed"
        case .maintenance: return "maintenance"
        case .badRequest: return "bad request"
        case .interrupted: return "interrupted"
        }
    }
}

// MARK: - Protocol

@MainActor
protocol StudioGenerating: AnyObject {
    /// Streams the generated script as text chunks (Markdown convention).
    func generate(_ request: StudioRequest) -> AsyncThrowingStream<String, Error>
    /// Remaining daily quota if known (from X-Quota-Remaining). nil = unknown.
    var quotaRemaining: Int? { get }
    /// Whether the backend is reachable (mock: always true).
    func checkHealth() async -> Bool
}

// MARK: - Mock (M1)

/// Local generator producing a plausible, convention-correct script so the
/// whole wizard flow can be exercised offline before the gateway exists.
@MainActor
final class MockStudioGenerator: StudioGenerating {
    private(set) var quotaRemaining: Int? = nil

    func checkHealth() async -> Bool { true }

    func generate(_ request: StudioRequest) -> AsyncThrowingStream<String, Error> {
        let script = Self.sampleScript(for: request)
        return AsyncThrowingStream { continuation in
            let task = Task {
                // Emit in small chunks to exercise the streaming UI.
                var buffer = ""
                for ch in script {
                    buffer.append(ch)
                    if buffer.count >= 6 {
                        continuation.yield(buffer)
                        buffer = ""
                        try await Task.sleep(nanoseconds: 18_000_000)
                    }
                }
                if !buffer.isEmpty { continuation.yield(buffer) }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: Sample content

    private static func sampleScript(for request: StudioRequest) -> String {
        let f = request.fields
        let topic = f["topic"] ?? f["productName"] ?? f["targetRole"] ?? "示例主题"
        let en = request.locale.hasPrefix("en")
        let total = max(30, request.targetDurationSec)
        func budget(_ fraction: Double) -> String {
            let s = max(4, Int(Double(total) * fraction))
            return String(format: "[%d:%02d]", s / 60, s % 60)
        }

        if en {
            return """
            ## Hook   \(budget(0.08))
            (Mock draft) Still spending hours on \(topic)? Here's the shortcut.
            > Tip: high energy, look at the lens

            ## Pain   \(budget(0.17))
            You've tried the usual way. It eats your whole evening, and the result still feels off.

            ## The fix   \(budget(0.55))
            Here's what actually works, in three moves.
            First, start from a template instead of a blank page.
            Second, lock the structure before polishing words.
            Third, read it out loud once — your ears catch what your eyes miss.
            > Data: placeholder — replace with your own number
            >? Optional: mention a personal anecdote

            ## Call to action   \(budget(0.12))
            Follow for the next one — I'll share the exact template I use.
            """
        }

        switch request.templateId {
        case "live-opening":
            let host = f["hostName"] ?? "主播"
            return """
            ## 开场打招呼   \(budget(0.15))
            （示例稿）欢迎刚进直播间的朋友，我是\(host)。今天咱们聊：\(topic)。
            > 提示：微笑，扫一遍弹幕

            ## 今天播什么   \(budget(0.25))
            今晚三个看点：干货、福利、还有一个小惊喜。
            \(f["mainPush"].map { "重点是：\($0)。" } ?? "重点内容马上展开。")

            ## 留人理由   \(budget(0.25))
            \(f["benefits"] ?? "整点有抽奖，别走开。")
            > 必讲：报出具体福利时间点

            ## 互动指令   \(budget(0.15))
            想听的朋友扣个 1，让我看看今天来了多少老朋友。

            ## 循环欢迎段   \(budget(0.20))
            刚进来的朋友，我是\(host)，今天讲\(topic)，整点有福利，先点个关注不迷路。
            >? 每 10–15 分钟复播一次
            """
        case "product-intro":
            let product = f["productName"] ?? "产品"
            return """
            ## 场景痛点   \(budget(0.15))
            （示例稿）每天下班腰酸背痛，站也不是坐也不是？

            ## 产品登场   \(budget(0.12))
            \(product)——\(f["positioning"] ?? "一句话定位待填")。

            ## 核心卖点   \(budget(0.40))
            \(f["sellingPoints"] ?? "卖点一\n卖点二")
            > 按 FAB 展开：特性 → 优势 → 对你意味着什么

            ## 信任状   \(budget(0.12))
            \(f["trustEvidence"] ?? "很多老客户都在回购。")
            >? 此处补一个具体数字

            ## 价格与行动   \(budget(0.21))
            \(f["priceOffer"] ?? "今天下单有专属优惠。")现在点下方链接就能带回家。
            """
        case "interview":
            return """
            ## 一句话定位   \(budget(0.12))
            （示例稿）面试官好，我是一名面向「\(topic)」的候选人，擅长把想法落成结果。

            ## 关键经历   \(budget(0.50))
            \(f["experiences"] ?? "经历一：情境、行动、结果。\n经历二：情境、行动、结果。")
            > STAR：情境-任务-行动-结果
            >? 此处补一个具体数字

            ## 能力匹配   \(budget(0.20))
            这两段经历正好对应岗位最看重的能力。
            > 追问预演：这个项目里你个人的贡献是什么？

            ## 求职动机与收束   \(budget(0.18))
            \(f["motivation"] ?? "我关注贵司很久，这个岗位和我的路径高度契合。")期待有机会深入交流。
            """
        default: // short-video / course / podcast-opening share the generic skeleton
            return """
            ## 钩子   \(budget(0.08))
            （示例稿）还在为「\(topic)」头疼？接下来 60 秒讲透它。
            > 提示：语速快、直视镜头

            ## 痛点   \(budget(0.17))
            \(f["painPoint"] ?? "老办法费时费力，效果还不稳定。")

            ## 干货   \(budget(0.55))
            \(f["corePoints"] ?? f["keyPoints"] ?? f["highlights"] ?? "第一，先搭结构。\n第二，再填内容。\n第三，读一遍出声改。")
            > 数据：占位——替换成你的真实数字
            >? 备用：加一个自己的案例

            ## 行动号召   \(budget(0.12))
            点个关注，下期把我的模板直接发你。
            """
        }
    }
}
