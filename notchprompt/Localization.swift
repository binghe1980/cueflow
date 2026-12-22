//
//  Localization.swift
//  Cueflow (随读)
//
//  Lightweight in-code localization with runtime language switching.
//  Default language is Simplified Chinese. SwiftUI views observe
//  `LocalizationManager.shared`; AppKit surfaces rebuild on the
//  `.appLanguageDidChange` notification.
//

import Foundation
import Combine

enum AppLanguage: String, CaseIterable, Identifiable {
    case zhHans = "zh-Hans"
    case en = "en"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .zhHans: return "简体中文"
        case .en: return "English"
        }
    }
}

extension Notification.Name {
    static let appLanguageDidChange = Notification.Name("CueflowAppLanguageDidChange")
}

/// Localization keys. Raw values double as the en fallback is NOT used;
/// English text lives in the table below for clarity.
enum LK: String {
    // Status-bar menu
    case menuStart, menuPause, menuResetScroll, menuJumpBack
    case menuPrivacyMode, menuShowOverlay, menuIncreaseSpeed, menuDecreaseSpeed
    case menuToggleWindowMode, menuScriptEditor, menuSettings, menuCheckUpdates, menuQuit
    case menuShortcutUnavailableOne, menuShortcutsUnavailableN, menuInUseByOther

    // Edit menu
    case editMenu, editUndo, editRedo, editCut, editCopy, editPaste, editSelectAll

    // Overlay right-click + buttons
    case ctxPaste, ctxClear
    case ovStartAutoScroll, ovPauseSwitchManual, ovJumpBack5
    case ovPasteScript, ovClearScript, ovDecreaseSpeed, ovIncreaseSpeed, ovQuit
    case ovVoiceStart, ovVoiceStop, ovEditScript
    case ovCueStart, ovCueStop
    case ovHideWindow, ovResetTop
    case modeScrollShort, modeVoiceShort, modeCueShort, modeMiniShort
    case speedUPMFormat
    case floatSnapTopCenter, floatSnapTopLeft, floatSnapTopRight, floatOpacity
    case emptyActionPaste, emptyActionWorkspace, emptyActionAI
    case vfBadgeOnDevice, vfBadgeLocalWhisper, vfBadgeCloudWarn
    case vfActionUseLocalWhisper, vfActionOpenDictation, vfActionOpenPrivacy
    case summaryInlineFormat

    // Workspace & enhanced editor + menu popover + onboarding
    case wsWindowTitle, wsNavScripts, wsNavStudio, wsNavStats, wsNavSettings
    case edSmartBreak, edSmartBreakHelp, edPreviewCards, edEditRaw
    case edInsertSection, edInsertMust, edInsertOptional, edInsertBudget
    case edActiveInPrompter, edWordsCountFormat, edCardsCountFormat
    case popOpenWorkspace, popShowPrompter, popHidePrompter, popWindowForm, popPrompterMode
    case onbTitle, onbSubtitle, onbStep1Title, onbStep1MacMiniDesc, onbStep1NotchDesc
    case onbStep2Title, onbStep2Desc, onbTestMicBtn, onbMicReady
    case onbStep3Title, onbStep3Desc, onbFinishBtn, onbOpenGuide
    case secLaunchAtLogin, toggleLaunchAtLogin
    // Polish round: responsive bar, camera eye calibration, mirror, width presets, editor safety & chart
    case opacityPreset100, opacityPreset88, opacityPreset72, opacityPreset55
    case widthPresetNarrow, widthPresetStandard, widthPresetWide
    case toggleConstrainWidth, constrainWidthHint, toggleMirrorMode, mirrorModeHint
    case camCalibMenu, camCalibTitle, camCalibHint, camCalibNoCam, camCalibClose
    case edInsertEmphasis, edInsertStageCue, edPaperWidthToggle, edPaperWidthHelp
    case edSnippetSection, edSnippetMust, edSnippetOptional, edSnippetEmphasis, edSnippetStageCue
    case libPin, libUnpin, libDuplicate, libCopySuffix
    case libDeleteConfirmTitle, libDeleteConfirmMsg
    case statsTrendTitle, vfClickToSeekHint, popSnapTopCenterShort
    // Software Update UI (Cloudflare auto-update + manual check)
    case secSoftwareUpdate, fieldCurrentVersion, toggleAutoCheckUpdates, btnCheckUpdatesNow
    case updateAvailableBanner, updateInstallNow, popCheckUpdatesShort

    // Scrolling empty/ready states + default script
    case scrollEmpty, scrollReady, defaultScript

    // Settings — sections & fields
    case setTitle, setSubtitle
    case secLanguage, fieldLanguage
    case secPlayback, fieldSpeed, fieldScrollMode, scrollModeInfinite, scrollModeStopAtEnd
    case fieldCountdown, countdownAlways, countdownFreshStart, countdownNever, fieldCountdownDuration
    case secAppearance, fieldFontSize, fieldOverlayWidth, fieldOverlayHeight
    case secWindow, fieldDisplayMode, displayModeNotch, displayModeFloating, toggleAdaptiveFont
    case secDisplay, fieldShowOverlayOn, displayAutoBuiltin
    case secPrivacy, toggleShowOverlay, toggleLimitCapture, privacyBestEffort
    case secShortcuts
    case scStartPause, scResetScroll, scJumpBack, scTogglePrivacy, scToggleOverlay, scIncreaseSpeed, scDecreaseSpeed

    // Window titles
    case winSettingsTitle, winScriptEditorTitle

    // Script editor
    case edImport, edExport, edEstimatedReadTime, edFileOpFailed, edOK, edFileOpFailedMsg

    // File panels
    case panelImport, panelImportMsg, panelExport, panelExportMsg

    // Script library
    case libScripts, libNewScript, libDelete, libUseInPrompter, libTitle, libUntitled, libEmpty, libSearch
    case libCurrent, libSaveToLibrary, libSavedRecords

    // Voice follow (F3 beta)
    case menuVoiceFollowTest, vfWindowTitle, vfStart, vfStop, vfLanguage, vfHeard, vfHint
    case vfNoScript, vfPermissionDenied, vfUnavailable, vfListening, vfReady, vfOnDevice, vfReloadScript
    case vfLangZh, vfLangEn, vfEnableDictationHint, vfLangMixed

    // Voice engine setting
    case secVoiceEngine, fieldVoiceEngine, veAuto, veAppleZh, veAppleEn, veWhisperMixed
    case fieldVoiceNotchHeight

    // F5 随讲（cue card）
    case menuCueMode, scEnterCue, scNextPoint, scPrevPoint
    case cueNoOutlineHint, cueEnterHint, cueSectionNoMaterial, cueNextPoint, cueLastPoint
    case scOverview, scJumpPoint, cueOverviewTitle, cueOverviewHint, scCueScroll

    // F5 脚本库切换
    case menuScriptsEmpty, scNextScript, scPrevScript

    // F5 随讲设置
    case secCue, fieldCueNotchHeight, toggleCueTotalTimer
    case scCuePager, scSpeedKeys

    // F5 随讲录入（模板 / 语法提示 / 列表徽章）
    case libNewBlank, libNewCue, libCueTemplateTitle, libCueTemplateBody
    case cueSyntaxHint, badgeCue, badgeRead

    // F5 空格暂停
    case toggleSpacePause, scSpacePause

    // F6 设置中心 — 分类导航
    case catGeneral, catPrompting, catAppearance, catVoice, catPrivacy, catShortcuts
    // 侧栏分组标题
    case grpGeneral, grpPrompting, grpSystem

    // F6 动效
    case secMotion, fieldMotionStyle, motionStandard, motionBrisk, motionMinimal, motionReduceHint

    // F6 实时预览 / 显示模式可视卡
    case previewTitle, previewSample, displayNotchDesc, displayFloatingDesc

    // F6 计时器
    case secTimer, fieldTimerMode, timerOff, timerCountUp, timerCountDown, timerRemaining
    case fieldTimerTarget, timerReachedTarget, timerRemainNeedStopMode

    // F6 排练统计
    case menuStats, winStatsTitle, statsTitle, statsSubtitle
    case statsThisSession, statsDuration, statsWords, statsAvgSpeed, statsCompletion, statsWordsPerMin
    case statsTotals, statsTotalSessions, statsTotalTime, statsRecent, statsScript
    case statsEmpty, statsClear, statsClearConfirmTitle, statsClearConfirmMsg, statsCancel
    case toggleStatsEnabled, toggleShowSummary, summaryTitle, summaryDismiss

    // F7 手势翻页
    case secGesture, toggleGestureControl, gestureHint

    // F8 留海迷你提词
    case menuMiniPrompter, secMini, toggleMiniPrompter, miniHint

    // 免提裸键总开关
    case secHandsFree, toggleHandsFree, handsFreeHint

    // F9 AI 脚本工坊
    case menuScriptStudio, stuWindowTitle
    case stuStep1Title, stuStep2Title, stuStep3Title, stuStep4Title
    case stuBack, stuGenerate, stuStop, stuRetry, stuRegenerate
    case stuEditResult, stuSave, stuSaveAndUse, stuSaved, stuTitleLabel
    case stuDuration, stuTone, stuGenLanguage
    case stuToneProfessional, stuToneWarm, stuToneHumorous, stuToneEnergetic
    case stuRequiredHint, stuEstimated, stuDurationOff
    case stuMockBadge, stuQuotaRemaining, stuCatalogMissing
    case stuErrOffline, stuErrQuota, stuErrUpstream, stuErrMaintenance, stuErrGeneric
    case stuImportFromDoc, stuImportTruncated, stuThinking
    case stuPrivacyTitle, stuPrivacyMsg, stuPrivacyOK, stuCancel
    case stuNewRun, stuEffort, stuEffortDeep, stuEffortFast
    case stuRewrite, stuRewriteSuffix
}

@MainActor
final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    private static let defaultsKey = "appLanguage"

    @Published var language: AppLanguage {
        didSet {
            guard oldValue != language else { return }
            UserDefaults.standard.set(language.rawValue, forKey: Self.defaultsKey)
            NotificationCenter.default.post(name: .appLanguageDidChange, object: nil)
            objectWillChange.send()
        }
    }

    private init() {
        if let raw = UserDefaults.standard.string(forKey: Self.defaultsKey),
           let lang = AppLanguage(rawValue: raw) {
            language = lang
        } else {
            language = .zhHans // 默认简体中文
        }
    }

    func l(_ key: LK) -> String {
        let entry = Self.table[key]
        return entry?[language] ?? entry?[.en] ?? key.rawValue
    }

    /// Convenience for `String(format:)` localized strings.
    func l(_ key: LK, _ args: CVarArg...) -> String {
        String(format: l(key), arguments: args)
    }
}

/// Global convenience for non-view contexts (controllers, AppDelegate).
@MainActor
func L(_ key: LK) -> String { LocalizationManager.shared.l(key) }

@MainActor
func L(_ key: LK, _ args: CVarArg...) -> String {
    String(format: LocalizationManager.shared.l(key), arguments: args)
}

extension LocalizationManager {
    static let table: [LK: [AppLanguage: String]] = [
        // MARK: Menu
        .menuStart: [.zhHans: "开始", .en: "Start"],
        .menuPause: [.zhHans: "暂停", .en: "Pause"],
        .menuResetScroll: [.zhHans: "重置滚动", .en: "Reset Scroll"],
        .menuJumpBack: [.zhHans: "回退 5 秒", .en: "Jump Back 5s"],
        .menuPrivacyMode: [.zhHans: "隐私模式", .en: "Privacy Mode"],
        .menuShowOverlay: [.zhHans: "显示提词窗口", .en: "Show Overlay"],
        .menuIncreaseSpeed: [.zhHans: "加速", .en: "Increase Speed"],
        .menuDecreaseSpeed: [.zhHans: "减速", .en: "Decrease Speed"],
        .menuToggleWindowMode: [.zhHans: "切换窗口形态（刘海/独立）", .en: "Toggle Window Mode"],
        .menuScriptEditor: [.zhHans: "脚本编辑器…", .en: "Script Editor…"],
        .menuSettings: [.zhHans: "设置…", .en: "Settings…"],
        .menuCheckUpdates: [.zhHans: "检查更新…", .en: "Check for Updates…"],
        .menuQuit: [.zhHans: "退出 Cueflow", .en: "Quit Cueflow"],
        .menuShortcutUnavailableOne: [.zhHans: "快捷键不可用：%@（被其他应用占用）", .en: "Shortcut unavailable: %@ (in use by another app)"],
        .menuShortcutsUnavailableN: [.zhHans: "有快捷键不可用（%d 个）", .en: "Shortcuts unavailable (%d)"],
        .menuInUseByOther: [.zhHans: "被其他应用占用：%@", .en: "In use by another app: %@"],

        // MARK: Edit menu
        .editMenu: [.zhHans: "编辑", .en: "Edit"],
        .editUndo: [.zhHans: "撤销", .en: "Undo"],
        .editRedo: [.zhHans: "重做", .en: "Redo"],
        .editCut: [.zhHans: "剪切", .en: "Cut"],
        .editCopy: [.zhHans: "复制", .en: "Copy"],
        .editPaste: [.zhHans: "粘贴", .en: "Paste"],
        .editSelectAll: [.zhHans: "全选", .en: "Select All"],

        // MARK: Overlay
        .ctxPaste: [.zhHans: "粘贴", .en: "Paste"],
        .ctxClear: [.zhHans: "清空", .en: "Clear"],
        .ovStartAutoScroll: [.zhHans: "开始自动滚动", .en: "Start auto scroll"],
        .ovPauseSwitchManual: [.zhHans: "暂停并切换为触控板手动滚动", .en: "Pause and switch to manual trackpad scroll"],
        .ovJumpBack5: [.zhHans: "回退 5 秒", .en: "Jump back 5 seconds"],
        .ovPasteScript: [.zhHans: "从剪贴板粘贴脚本", .en: "Paste script from clipboard"],
        .ovClearScript: [.zhHans: "清空脚本", .en: "Clear script"],
        .ovDecreaseSpeed: [.zhHans: "减速", .en: "Decrease speed"],
        .ovIncreaseSpeed: [.zhHans: "加速", .en: "Increase speed"],
        .ovQuit: [.zhHans: "退出 Cueflow", .en: "Quit Cueflow"],
        .ovVoiceStart: [.zhHans: "语音跟随（中文）", .en: "Voice follow (Chinese)"],
        .ovVoiceStop: [.zhHans: "停止语音跟随", .en: "Stop voice follow"],
        .ovCueStart: [.zhHans: "进入随讲（提纲卡）", .en: "Enter cue mode (outline cards)"],
        .ovCueStop: [.zhHans: "退出随讲", .en: "Exit cue mode"],
        .ovEditScript: [.zhHans: "打开工作台编辑稿件", .en: "Open Workspace to edit script"],
        .ovHideWindow: [.zhHans: "隐藏提词窗 (⌥⌘O)", .en: "Hide prompter (⌥⌘O)"],
        .ovResetTop: [.zhHans: "回到开头 (⌥⌘R)", .en: "Back to top (⌥⌘R)"],
        .modeScrollShort: [.zhHans: "匀速", .en: "Scroll"],
        .modeVoiceShort: [.zhHans: "跟读", .en: "Voice"],
        .modeCueShort: [.zhHans: "随讲", .en: "Cards"],
        .modeMiniShort: [.zhHans: "单行", .en: "Mini"],
        .speedUPMFormat: [.zhHans: "%d字/分", .en: "%d wpm"],
        .floatSnapTopCenter: [.zhHans: "磁吸：顶部摄像头居中", .en: "Snap: Top Center (Webcam)"],
        .floatSnapTopLeft: [.zhHans: "磁吸：顶部左侧", .en: "Snap: Top Left"],
        .floatSnapTopRight: [.zhHans: "磁吸：顶部右侧", .en: "Snap: Top Right"],
        .floatOpacity: [.zhHans: "浮窗背景不透明度", .en: "Floating window opacity"],
        .emptyActionPaste: [.zhHans: "粘贴剪贴板", .en: "Paste Clipboard"],
        .emptyActionWorkspace: [.zhHans: "写稿 / 脚本库", .en: "Write / Library"],
        .emptyActionAI: [.zhHans: "AI 生成稿件", .en: "AI Script"],
        .vfBadgeOnDevice: [.zhHans: "本机极速跟随", .en: "On-device fast"],
        .vfBadgeLocalWhisper: [.zhHans: "本地离线混读", .en: "Local offline"],
        .vfBadgeCloudWarn: [.zhHans: "云端识别（延迟较高）", .en: "Cloud ASR (higher lag)"],
        .vfActionUseLocalWhisper: [.zhHans: "切本地离线引擎", .en: "Use Local Engine"],
        .vfActionOpenDictation: [.zhHans: "开启系统听写", .en: "Enable Dictation"],
        .vfActionOpenPrivacy: [.zhHans: "开启麦克风权限", .en: "Grant Mic Access"],
        .summaryInlineFormat: [.zhHans: "完成练习 · 用时 %@ · %d 字 · %d 字/分", .en: "Done · %@ · %d words · %d wpm"],

        // MARK: Workspace, Smart Editor, Popover & Onboarding
        .wsWindowTitle: [.zhHans: "Cueflow · 工作台", .en: "Cueflow · Workspace"],
        .wsNavScripts: [.zhHans: "我的脚本", .en: "Scripts"],
        .wsNavStudio: [.zhHans: "AI 脚本工坊", .en: "AI Studio"],
        .wsNavStats: [.zhHans: "排练记录", .en: "Stats"],
        .wsNavSettings: [.zhHans: "偏好设置", .en: "Settings"],
        .edSmartBreak: [.zhHans: "智能口播断句", .en: "Breath Lines"],
        .edSmartBreakHelp: [.zhHans: "按呼吸气口与标点将长段落自动拆成易读短句（可 ⌘Z 撤销）", .en: "Split long paragraphs into natural breath-length lines (⌘Z to undo)"],
        .edPreviewCards: [.zhHans: "卡片预览", .en: "Card Preview"],
        .edEditRaw: [.zhHans: "编辑文稿", .en: "Edit Text"],
        .edInsertSection: [.zhHans: "+ 章节卡", .en: "+ Section"],
        .edInsertMust: [.zhHans: "+ 必讲点", .en: "+ Must-Say"],
        .edInsertOptional: [.zhHans: "+ 选讲素材", .en: "+ Optional"],
        .edInsertBudget: [.zhHans: "+ 时长[1:00]", .en: "+ [1:00]"],
        .edActiveInPrompter: [.zhHans: "当前提词中", .en: "Active on screen"],
        .edWordsCountFormat: [.zhHans: "%d 字", .en: "%d words"],
        .edCardsCountFormat: [.zhHans: "%d 张提纲卡", .en: "%d cards"],
        .popOpenWorkspace: [.zhHans: "打开 Cueflow 工作台…", .en: "Open Cueflow Workspace…"],
        .popShowPrompter: [.zhHans: "显示提词窗", .en: "Show Prompter"],
        .popHidePrompter: [.zhHans: "隐藏提词窗", .en: "Hide Prompter"],
        .popWindowForm: [.zhHans: "窗口形态", .en: "Window Mode"],
        .popPrompterMode: [.zhHans: "提词模式", .en: "Read Mode"],
        .onbTitle: [.zhHans: "欢迎使用 Cueflow", .en: "Welcome to Cueflow"],
        .onbSubtitle: [.zhHans: "看着摄像头自然口播 —— 你读到哪，提词就跟到哪。", .en: "Speak naturally to the camera — the script follows your voice."],
        .onbStep1Title: [.zhHans: "1. 已为你匹配最佳窗口形态", .en: "1. Matched to Your Display"],
        .onbStep1MacMiniDesc: [.zhHans: "检测到无刘海显示器（如 Mac mini / 外接屏），已自动启用「自由悬浮窗」并停靠在屏幕顶部摄像头下方，可随时拖拽、缩放与调透明度。", .en: "Non-notch display detected (Mac mini / external monitor). Floating window mode is active at the top camera zone — drag, resize, or adjust opacity anytime."],
        .onbStep1NotchDesc: [.zhHans: "检测到内置刘海屏，已启用「顶部刘海融合」；连接外接显示器时也可一键切为「自由悬浮窗」。", .en: "Built-in notch display detected. Notch mode is active; you can switch to Floating Window anytime for external monitors or video calls."],
        .onbStep2Title: [.zhHans: "2. 低延迟口播语音跟随", .en: "2. Low-Latency Voice Follow"],
        .onbStep2Desc: [.zhHans: "点击提词窗上的「跟读」即可语音跟读。建议开启麦克风权限；开启 macOS「键盘 → 听写」或选择内置离线模型可获得极速本机响应。", .en: "Pick “Voice” on the prompter to follow your speech. Grant microphone access; enable macOS Dictation or use the bundled local model for instant response."],
        .onbTestMicBtn: [.zhHans: "授权麦克风与语音识别", .en: "Authorize Mic & Speech"],
        .onbMicReady: [.zhHans: "权限已就绪", .en: "Permissions Ready"],
        .onbStep3Title: [.zhHans: "3. 记住两个顺手热键", .en: "3. Two Handy Shortcuts"],
        .onbStep3Desc: [.zhHans: "⌥⌘P 开始 / 暂停滚动   ·   ⌥⌘O 随时显示 / 隐藏提词窗\n录制时鼠标移开，顶部按钮会自动隐去，把视线完全留给台词；屏幕共享时默认对观众隐身。", .en: "⌥⌘P Start / Pause   ·   ⌥⌘O Show / Hide Prompter\nMove the pointer away while reading to auto-hide controls. Hidden from screen sharing by default."],
        .onbFinishBtn: [.zhHans: "开始使用 Cueflow", .en: "Start Using Cueflow"],
        .onbOpenGuide: [.zhHans: "新手引导…", .en: "Welcome Guide…"],
        .secLaunchAtLogin: [.zhHans: "启动", .en: "Startup"],
        .toggleLaunchAtLogin: [.zhHans: "登录 macOS 时自动启动 Cueflow", .en: "Launch Cueflow at login"],
        .opacityPreset100: [.zhHans: "100% 纯黑不透明", .en: "100% Opaque"],
        .opacityPreset88: [.zhHans: "88% 标准暗透", .en: "88% Standard Dark"],
        .opacityPreset72: [.zhHans: "72% 轻透悬浮", .en: "72% Translucent"],
        .opacityPreset55: [.zhHans: "55% 高透参考", .en: "55% See-Through"],
        .widthPresetNarrow: [.zhHans: "窄幅防扫视 (440pt · 推荐直视镜头)", .en: "Narrow Anti-Eye-Scan (440pt · Recommended)"],
        .widthPresetStandard: [.zhHans: "标准宽幅 (640pt)", .en: "Standard Width (640pt)"],
        .widthPresetWide: [.zhHans: "宽屏大字 (840pt)", .en: "Wide Display (840pt)"],
        .toggleConstrainWidth: [.zhHans: "文字居中防扫视限宽（每行约 14~16 字）", .en: "Center & cap line length (~15 words/chars) to prevent eye scanning"],
        .constrainWidthHint: [.zhHans: "开启后即使拉宽窗口，台词也保持在摄像头正下方的黄金窄视场角内，录视频看不出眼球左右摆动。", .en: "Keeps script lines within a tight central column beneath your webcam so viewers never notice horizontal eye movement."],
        .toggleMirrorMode: [.zhHans: "水平镜像翻转（分光提词镜专用）", .en: "Horizontal mirror flip (for optical beam-splitter glass)"],
        .mirrorModeHint: [.zhHans: "配合桌面物理分光提词器反射玻璃时开启。", .en: "Enable when reflecting your display onto physical teleprompter beam-splitter glass."],
        .camCalibMenu: [.zhHans: "摄像头眼神校准预览…", .en: "Webcam Eye-Line Calibration…"],
        .camCalibTitle: [.zhHans: "Cueflow · 眼神与视线校准", .en: "Cueflow · Eye-Contact Calibration"],
        .camCalibHint: [.zhHans: "看着上方的提词窗试读两句，同时用余光观察画面里自己的眼神是否自然平视。窄窗口 + 靠近摄像头位置最不容易看出读稿（本预览仅本机实时显示，绝不录像）。", .en: "Read two lines from the prompter above and check whether your gaze looks natural. A narrower column right below your webcam gives the best eye contact (live local preview only, never recorded)."],
        .camCalibNoCam: [.zhHans: "未检测到可用摄像头或尚未授予摄像头权限。", .en: "No camera available or camera permission not granted."],
        .camCalibClose: [.zhHans: "完成校准", .en: "Done"],
        .edInsertEmphasis: [.zhHans: "★ 重点词", .en: "★ Emphasis"],
        .edInsertStageCue: [.zhHans: "⏸ 动作/停顿", .en: "⏸ Stage Cue"],
        .edPaperWidthToggle: [.zhHans: "模拟上屏行宽", .en: "Match Prompter Width"],
        .edPaperWidthHelp: [.zhHans: "按提词窗每行实际字数居中显示稿纸，写稿折行与上屏一致", .en: "Center editor column to match actual prompter line wrapping"],
        .edSnippetSection: [.zhHans: "\n## 新章节要点 [1:00]\n", .en: "\n## New Section [1:00]\n"],
        .edSnippetMust: [.zhHans: "> 核心必讲数据 / 观点\n", .en: "> Key point / data to cover\n"],
        .edSnippetOptional: [.zhHans: ">? 选讲案例（时间充裕再展开）\n", .en: ">? Optional story if time permits\n"],
        .edSnippetEmphasis: [.zhHans: "**重点强调**", .en: "**key phrase**"],
        .edSnippetStageCue: [.zhHans: "【停顿 2 秒 · 微笑看镜头】", .en: "【Pause 2s · smile at camera】"],
        .libPin: [.zhHans: "置顶脚本", .en: "Pin to Top"],
        .libUnpin: [.zhHans: "取消置顶", .en: "Unpin"],
        .libDuplicate: [.zhHans: "复制副本", .en: "Duplicate"],
        .libCopySuffix: [.zhHans: "副本", .en: "Copy"],
        .libDeleteConfirmTitle: [.zhHans: "确定删除这篇脚本吗？", .en: "Delete this script?"],
        .libDeleteConfirmMsg: [.zhHans: "删除后无法恢复。若想保留备份可先「复制副本」或「导出」。", .en: "This action cannot be undone. Duplicate or export first if you want a backup."],
        .statsTrendTitle: [.zhHans: "近期语速走势（字/分）", .en: "Recent Speaking Pace (WPM)"],
        .vfClickToSeekHint: [.zhHans: "单击任意句从该处跟读", .en: "Click any line to read from there"],
        .popSnapTopCenterShort: [.zhHans: "顶部居中磁吸", .en: "Snap Top Center"],
        .secSoftwareUpdate: [.zhHans: "软件更新", .en: "Software Update"],
        .fieldCurrentVersion: [.zhHans: "当前版本", .en: "Current version"],
        .toggleAutoCheckUpdates: [.zhHans: "启动时自动检查新版本并弹出更新提醒", .en: "Automatically check for updates and notify on launch"],
        .btnCheckUpdatesNow: [.zhHans: "立即在线检查更新…", .en: "Check for Updates Online…"],
        .updateAvailableBanner: [.zhHans: "发现新版本 v%@", .en: "New version v%@ available"],
        .updateInstallNow: [.zhHans: "立即更新", .en: "Update Now"],
        .popCheckUpdatesShort: [.zhHans: "检查更新", .en: "Updates"],

        // MARK: Scrolling states
        .scrollEmpty: [.zhHans: "还没有提词稿件", .en: "No script loaded yet"],
        .scrollReady: [.zhHans: "准备就绪。\n按“开始”进入倒计时。", .en: "Ready to prompt.\nPress Start to begin countdown."],
        .defaultScript: [
            .zhHans: "在这里粘贴你的稿件。\n\n提示：用菜单栏图标或快捷键开始/暂停、重置滚动。",
            .en: "Paste your script here.\n\nTip: Use the menu bar icon to start/pause or reset the scroll."
        ],

        // MARK: Settings
        .setTitle: [.zhHans: "设置", .en: "Settings"],
        .setSubtitle: [.zhHans: "配置提词窗口的播放、外观与显示行为。", .en: "Configure playback, appearance, and display behavior for the overlay."],
        .secLanguage: [.zhHans: "语言", .en: "Language"],
        .fieldLanguage: [.zhHans: "界面语言", .en: "Interface language"],
        .secPlayback: [.zhHans: "播放", .en: "Playback"],
        .fieldSpeed: [.zhHans: "速度", .en: "Speed"],
        .fieldScrollMode: [.zhHans: "滚动模式", .en: "Scroll mode"],
        .scrollModeInfinite: [.zhHans: "循环", .en: "Infinite"],
        .scrollModeStopAtEnd: [.zhHans: "到底停止", .en: "Stop at end"],
        .fieldCountdown: [.zhHans: "倒计时", .en: "Countdown"],
        .countdownAlways: [.zhHans: "总是", .en: "Always"],
        .countdownFreshStart: [.zhHans: "仅从头开始时", .en: "Fresh start only"],
        .countdownNever: [.zhHans: "从不", .en: "Never"],
        .fieldCountdownDuration: [.zhHans: "倒计时时长", .en: "Countdown duration"],
        .secAppearance: [.zhHans: "外观", .en: "Appearance"],
        .fieldFontSize: [.zhHans: "字号", .en: "Font size"],
        .fieldOverlayWidth: [.zhHans: "窗口宽度", .en: "Overlay width"],
        .fieldOverlayHeight: [.zhHans: "窗口高度", .en: "Overlay height"],
        .secWindow: [.zhHans: "窗口形态", .en: "Window"],
        .fieldDisplayMode: [.zhHans: "显示形态", .en: "Display mode"],
        .displayModeNotch: [.zhHans: "顶部刘海融合", .en: "Notch overlay"],
        .displayModeFloating: [.zhHans: "自由悬浮窗（推荐外接屏 / Mac mini）", .en: "Floating window (Mac mini / external)"],
        .toggleAdaptiveFont: [.zhHans: "字号随窗口自适应", .en: "Auto-fit font to window size"],
        .secDisplay: [.zhHans: "显示", .en: "Display"],
        .fieldShowOverlayOn: [.zhHans: "在此屏幕显示", .en: "Show overlay on"],
        .displayAutoBuiltin: [.zhHans: "自动（内置屏）", .en: "Auto (Built-in)"],
        .secPrivacy: [.zhHans: "隐私", .en: "Privacy"],
        .toggleShowOverlay: [.zhHans: "显示提词窗口", .en: "Show overlay"],
        .toggleLimitCapture: [.zhHans: "屏幕共享时隐藏窗口", .en: "Limit screen sharing capture"],
        .privacyBestEffort: [.zhHans: "尽力而为，不同录屏/会议软件表现可能不同。", .en: "Best effort only. Capture behavior can vary by app."],
        .secShortcuts: [.zhHans: "键盘快捷键", .en: "Keyboard Shortcuts"],
        .scStartPause: [.zhHans: "开始 / 暂停", .en: "Start / Pause"],
        .scResetScroll: [.zhHans: "重置滚动", .en: "Reset scroll"],
        .scJumpBack: [.zhHans: "回退 5 秒", .en: "Jump back 5 seconds"],
        .scTogglePrivacy: [.zhHans: "切换隐私模式", .en: "Toggle privacy mode"],
        .scToggleOverlay: [.zhHans: "显示 / 隐藏提词窗口", .en: "Toggle overlay visibility"],
        .scIncreaseSpeed: [.zhHans: "加速", .en: "Increase speed"],
        .scDecreaseSpeed: [.zhHans: "减速", .en: "Decrease speed"],

        // MARK: Window titles
        .winSettingsTitle: [.zhHans: "Cueflow · 设置", .en: "Cueflow Settings"],
        .winScriptEditorTitle: [.zhHans: "Cueflow · 脚本编辑器", .en: "Cueflow Script Editor"],

        // MARK: Script editor
        .edImport: [.zhHans: "导入…", .en: "Import..."],
        .edExport: [.zhHans: "导出…", .en: "Export..."],
        .edEstimatedReadTime: [.zhHans: "预计朗读时长：%@", .en: "Estimated read time: %@"],
        .edFileOpFailed: [.zhHans: "文件操作失败", .en: "File Operation Failed"],
        .edOK: [.zhHans: "好", .en: "OK"],
        .edFileOpFailedMsg: [.zhHans: "无法完成此文件操作。", .en: "This file operation could not be completed."],

        // MARK: File panels
        .panelImport: [.zhHans: "导入", .en: "Import"],
        .panelImportMsg: [.zhHans: "选择一个脚本文件，Cueflow 会尝试从常见文档格式中提取文本。", .en: "Choose a script file. Cueflow will try to extract text from common document formats."],
        .panelExport: [.zhHans: "导出", .en: "Export"],
        .panelExportMsg: [.zhHans: "导出为 TXT、MD、RTF、DOCX 或 ODT。", .en: "Export as TXT, MD, RTF, DOCX, or ODT."],

        // MARK: Script library
        .libScripts: [.zhHans: "脚本库", .en: "Scripts"],
        .libNewScript: [.zhHans: "新建脚本", .en: "New script"],
        .libDelete: [.zhHans: "删除", .en: "Delete"],
        .libUseInPrompter: [.zhHans: "用于提词", .en: "Use in prompter"],
        .libTitle: [.zhHans: "标题", .en: "Title"],
        .libUntitled: [.zhHans: "未命名脚本", .en: "Untitled script"],
        .libEmpty: [.zhHans: "还没有保存的脚本。编辑左侧“当前提词内容”后点“保存到脚本库”，或点“导入”。", .en: "No saved scripts yet. Edit “Current” then “Save to library”, or Import."],
        .libSearch: [.zhHans: "搜索脚本", .en: "Search scripts"],
        .libCurrent: [.zhHans: "当前提词内容", .en: "Current prompter text"],
        .libSaveToLibrary: [.zhHans: "保存到脚本库", .en: "Save to library"],
        .libSavedRecords: [.zhHans: "已保存的脚本", .en: "Saved scripts"],

        // MARK: Voice follow (F3 beta)
        .menuVoiceFollowTest: [.zhHans: "语音跟随（测试）…", .en: "Voice Follow (Beta)…"],
        .vfWindowTitle: [.zhHans: "Cueflow · 语音跟随", .en: "Cueflow · Voice Follow"],
        .vfStart: [.zhHans: "开始聆听", .en: "Start listening"],
        .vfStop: [.zhHans: "停止", .en: "Stop"],
        .vfLanguage: [.zhHans: "识别语言", .en: "Language"],
        .vfHeard: [.zhHans: "识别到", .en: "Heard"],
        .vfHint: [.zhHans: "选好识别语言，点“开始聆听”，对着麦克风朗读上方稿件——高亮会跟着你走、自动滚动。这是用于验证跟随效果的测试版。", .en: "Pick a language, click Start, and read the script above aloud — the highlight follows you and auto-scrolls. This is a beta to validate tracking."],
        .vfNoScript: [.zhHans: "还没有稿件。请先在提词器粘贴/导入，或在脚本编辑器编辑。", .en: "No script yet. Paste/import in the prompter, or edit in the Script editor."],
        .vfPermissionDenied: [.zhHans: "麦克风或语音识别权限被拒绝。请在“系统设置 → 隐私与安全性”里开启后重试。", .en: "Microphone or Speech Recognition permission was denied. Enable it in System Settings → Privacy & Security, then retry."],
        .vfUnavailable: [.zhHans: "该语言的语音识别暂不可用。", .en: "Speech recognition is unavailable for this language."],
        .vfListening: [.zhHans: "聆听中…", .en: "Listening…"],
        .vfReady: [.zhHans: "就绪", .en: "Ready"],
        .vfOnDevice: [.zhHans: "本机识别（离线）", .en: "On-device (offline)"],
        .vfReloadScript: [.zhHans: "载入当前提词稿", .en: "Load current script"],
        .vfLangZh: [.zhHans: "中文", .en: "Chinese"],
        .vfLangEn: [.zhHans: "英文", .en: "English"],
        .vfLangMixed: [.zhHans: "中英混读(本地)", .en: "Mixed zh+en (local)"],

        // MARK: Voice engine setting
        .secVoiceEngine: [.zhHans: "语音跟随", .en: "Voice follow"],
        .fieldVoiceEngine: [.zhHans: "识别引擎", .en: "Recognition engine"],
        .veAuto: [.zhHans: "自动（推荐）", .en: "Auto (recommended)"],
        .veAppleZh: [.zhHans: "系统识别·中文", .en: "System·Chinese"],
        .veAppleEn: [.zhHans: "系统识别·英文", .en: "System·English"],
        .veWhisperMixed: [.zhHans: "本地·中英混读(WhisperKit·实验)", .en: "Local·Mixed zh+en (WhisperKit, beta)"],
        .fieldVoiceNotchHeight: [.zhHans: "语音跟随刘海高度", .en: "Notch height (voice follow)"],
        .vfEnableDictationHint: [
            .zhHans: "提示：当前用云端识别，延迟较高。到「系统设置 → 键盘 → 听写」开启对应语言的听写并等其下载完成，即可用本机离线识别、延迟大幅降低。",
            .en: "Tip: using server recognition (higher latency). Enable Dictation for this language in System Settings → Keyboard → Dictation and let it download to get fast on-device recognition."
        ],

        // MARK: F5 随讲（cue card）
        .menuCueMode: [.zhHans: "随讲模式（提纲卡）", .en: "Cue Mode (Outline Cards)"],
        .scEnterCue: [.zhHans: "进入 / 退出随讲", .en: "Enter / exit cue mode"],
        .scNextPoint: [.zhHans: "下一个大纲点", .en: "Next outline point"],
        .scPrevPoint: [.zhHans: "上一个大纲点", .en: "Previous outline point"],
        .scOverview: [.zhHans: "总览（鸟瞰大纲）", .en: "Overview (outline map)"],
        .scJumpPoint: [.zhHans: "跳到第 N 点（随讲时按 1–9）", .en: "Jump to point N (press 1–9 in cue mode)"],
        .scCueScroll: [.zhHans: "点内翻看弹药（随讲时 ↑↓）", .en: "Scroll materials in a point (↑↓ in cue mode)"],
        .cueNoOutlineHint: [
            .zhHans: "这份脚本还没有大纲点。\n用 ## 加一个标题即可使用随讲。",
            .en: "This script has no outline points.\nAdd a heading with ## to use cue mode."
        ],
        .cueEnterHint: [
            .zhHans: "这是随讲脚本（没有逐字台词）。\n按 ⌥⌘G 进入随讲模式查看大纲与素材。",
            .en: "This is a cue script (no read-aloud lines).\nPress ⌥⌘G to enter cue mode."
        ],
        .cueSectionNoMaterial: [.zhHans: "（本点无素材）", .en: "(no materials)"],
        .cueNextPoint: [.zhHans: "下一点 ▸ %@", .en: "Next ▸ %@"],
        .cueLastPoint: [.zhHans: "最后一点 · 准备收尾", .en: "Last point · wrap up"],
        .cueOverviewTitle: [.zhHans: "总览 · 共 %d 点", .en: "Overview · %d points"],
        .cueOverviewHint: [.zhHans: "按 1–9 跳到对应点 · ⌥⌘L 返回", .en: "Press 1–9 to jump · ⌥⌘L to return"],

        // MARK: F5 脚本库切换
        .menuScriptsEmpty: [.zhHans: "（脚本库为空）", .en: "(library is empty)"],
        .scNextScript: [.zhHans: "下一条脚本", .en: "Next script"],
        .scPrevScript: [.zhHans: "上一条脚本", .en: "Previous script"],

        // MARK: F5 随讲设置
        .secCue: [.zhHans: "随讲", .en: "Cue mode"],
        .fieldCueNotchHeight: [.zhHans: "随讲刘海高度", .en: "Notch height (cue mode)"],
        .toggleCueTotalTimer: [.zhHans: "显示全场累计用时", .en: "Show total elapsed time"],
        .scCuePager: [.zhHans: "随讲翻点（单手 / 翻页笔，仅随讲时）", .en: "Cue paging (one hand / clicker, cue mode only)"],
        .scSpeedKeys: [.zhHans: "加速 / 减速（自动滚动播放时）", .en: "Speed up / down (while auto-scroll plays)"],

        // MARK: F5 随讲录入
        .libNewBlank: [.zhHans: "空白脚本", .en: "Blank script"],
        .libNewCue: [.zhHans: "随讲模板（提纲卡）", .en: "Cue template (outline)"],
        .libCueTemplateTitle: [.zhHans: "随讲示例", .en: "Cue example"],
        .libCueTemplateBody: [
            .zhHans: """
## 开场：一句话主题 [2:00]
> 必讲：最关键的数据 / 案例 / 金句
>? 可选：有时间再展开的内容

## 第二部分：标题 [3:00]
> 必讲：要点一
> 必讲：要点二
>? 可选：备用素材

## 收尾：行动号召 [1:00]
> 必讲：让观众记住的一句话
""",
            .en: """
## Opening: one-line theme [2:00]
> Must-say: key data / case / quote
>? Optional: expand if there's time

## Part two: title [3:00]
> Must-say: point one
> Must-say: point two
>? Optional: backup material

## Closing: call to action [1:00]
> Must-say: the one line they should remember
"""
        ],
        .cueSyntaxHint: [
            .zhHans: "随讲语法：  ## 标题   ·   > 必讲   ·   >? 可选   ·   [2:00] 时长   （写了 ## 才能进随讲）",
            .en: "Cue syntax:  ## title  ·  > must-say  ·  >? optional  ·  [2:00] budget  (needs ## to use cue mode)"
        ],
        .badgeCue: [.zhHans: "随讲", .en: "Cue"],
        .badgeRead: [.zhHans: "口播", .en: "Read"],

        // MARK: F5 空格暂停
        .toggleSpacePause: [.zhHans: "用空格暂停 / 继续（播放自动滚动时）", .en: "Space to pause / resume (while auto-scroll plays)"],
        .scSpacePause: [.zhHans: "暂停 / 继续（自动滚动会话中）", .en: "Pause / resume (during a scroll session)"],

        // MARK: F6 设置中心分类
        .catGeneral: [.zhHans: "通用", .en: "General"],
        .catPrompting: [.zhHans: "提词", .en: "Prompting"],
        .catAppearance: [.zhHans: "外观", .en: "Appearance"],
        .catVoice: [.zhHans: "语音", .en: "Voice"],
        .catPrivacy: [.zhHans: "隐私", .en: "Privacy"],
        .catShortcuts: [.zhHans: "快捷键", .en: "Shortcuts"],
        .grpGeneral: [.zhHans: "常规", .en: "General"],
        .grpPrompting: [.zhHans: "提词", .en: "Prompting"],
        .grpSystem: [.zhHans: "系统", .en: "System"],

        // MARK: F6 动效
        .secMotion: [.zhHans: "动效", .en: "Motion"],
        .fieldMotionStyle: [.zhHans: "动画风格", .en: "Animation style"],
        .motionStandard: [.zhHans: "标准", .en: "Standard"],
        .motionBrisk: [.zhHans: "轻快", .en: "Brisk"],
        .motionMinimal: [.zhHans: "极简（几乎无动画）", .en: "Minimal (almost none)"],
        .motionReduceHint: [
            .zhHans: "系统开启「减弱动态效果」时将自动使用极简动画。",
            .en: "Minimal animations are used automatically when system Reduce Motion is on."
        ],

        // MARK: F6 预览 / 显示模式卡
        .previewTitle: [.zhHans: "实时预览", .en: "Live preview"],
        .previewSample: [
            .zhHans: "这是一段示例提词文本，用来预览字号与窗口比例。",
            .en: "Sample prompter text to preview font size and window proportions."
        ],
        .displayNotchDesc: [.zhHans: "贴合刘海，录屏友好", .en: "Hugs the notch, capture-friendly"],
        .displayFloatingDesc: [.zhHans: "可自由拖动的独立窗口", .en: "Free-floating, draggable window"],

        // MARK: F6 计时器
        .secTimer: [.zhHans: "计时器", .en: "Timer"],
        .fieldTimerMode: [.zhHans: "计时方式", .en: "Timer mode"],
        .timerOff: [.zhHans: "关闭", .en: "Off"],
        .timerCountUp: [.zhHans: "正计时（已用时）", .en: "Count up (elapsed)"],
        .timerCountDown: [.zhHans: "倒计时（到目标）", .en: "Count down (to target)"],
        .timerRemaining: [.zhHans: "预计剩余", .en: "Estimated remaining"],
        .fieldTimerTarget: [.zhHans: "倒计时目标", .en: "Countdown target"],
        .timerReachedTarget: [.zhHans: "时间到", .en: "Time's up"],
        .timerRemainNeedStopMode: [
            .zhHans: "「预计剩余」需配合「到底停止」滚动模式。",
            .en: "“Estimated remaining” works with the “Stop at end” scroll mode."
        ],

        // MARK: F6 排练统计
        .menuStats: [.zhHans: "排练统计…", .en: "Rehearsal Stats…"],
        .winStatsTitle: [.zhHans: "Cueflow · 排练统计", .en: "Cueflow · Rehearsal Stats"],
        .statsTitle: [.zhHans: "排练统计", .en: "Rehearsal Stats"],
        .statsSubtitle: [.zhHans: "你的练习记录都保存在本机，不会上传。", .en: "Your practice records stay on this Mac and are never uploaded."],
        .statsThisSession: [.zhHans: "最近一次", .en: "Latest session"],
        .statsDuration: [.zhHans: "时长", .en: "Duration"],
        .statsWords: [.zhHans: "字数", .en: "Words"],
        .statsAvgSpeed: [.zhHans: "平均语速", .en: "Avg. pace"],
        .statsCompletion: [.zhHans: "完成度", .en: "Completion"],
        .statsWordsPerMin: [.zhHans: "字/分", .en: "wpm"],
        .statsTotals: [.zhHans: "累计", .en: "Totals"],
        .statsTotalSessions: [.zhHans: "练习次数", .en: "Sessions"],
        .statsTotalTime: [.zhHans: "累计时长", .en: "Total time"],
        .statsRecent: [.zhHans: "最近记录", .en: "Recent sessions"],
        .statsScript: [.zhHans: "脚本", .en: "Script"],
        .statsEmpty: [.zhHans: "还没有练习记录。开始一次提词，结束后就会出现在这里。", .en: "No records yet. Start prompting; sessions appear here when you finish."],
        .statsClear: [.zhHans: "清空统计", .en: "Clear stats"],
        .statsClearConfirmTitle: [.zhHans: "清空全部统计记录？", .en: "Clear all stats?"],
        .statsClearConfirmMsg: [.zhHans: "此操作不可撤销。", .en: "This cannot be undone."],
        .statsCancel: [.zhHans: "取消", .en: "Cancel"],
        .toggleStatsEnabled: [.zhHans: "记录排练统计", .en: "Record rehearsal stats"],
        .toggleShowSummary: [.zhHans: "结束后显示本次小结", .en: "Show session summary when finished"],
        .summaryTitle: [.zhHans: "本次小结", .en: "Session summary"],
        .summaryDismiss: [.zhHans: "好", .en: "OK"],

        // MARK: F7 手势翻页
        .secGesture: [.zhHans: "手势", .en: "Gestures"],
        .toggleGestureControl: [.zhHans: "触控板手势翻页", .en: "Trackpad gesture control"],
        .gestureHint: [
            .zhHans: "鼠标悬在提词浮层上：普通模式横滑调速、纵滑滚动；随讲模式横滑跳段、纵滑翻看素材。",
            .en: "Hover the overlay: in normal mode swipe sideways to change speed, vertically to scroll; in cue mode swipe sideways to change point, vertically to browse materials."
        ],

        // MARK: F8 单行迷你提词
        .menuMiniPrompter: [.zhHans: "迷你提词（单行）", .en: "Mini Prompter (single line)"],
        .secMini: [.zhHans: "迷你提词", .en: "Mini prompter"],
        .toggleMiniPrompter: [.zhHans: "启用单行迷你提词", .en: "Enable single-line mini prompter"],
        .miniHint: [
            .zhHans: "开启后提词窗缩成一行、只放大显示当前句，按开始后随速度自动逐句；长句横向滚动读完。语音跟读/随讲模式下不生效。",
            .en: "Collapses the prompter to one line showing the current sentence, auto-advancing by speed after Start; long sentences pan horizontally. Inactive in voice / cue mode."
        ],

        // MARK: 免提裸键
        .secHandsFree: [.zhHans: "免提快捷键（演示用）", .en: "Hands-free keys (presenting)"],
        .toggleHandsFree: [.zhHans: "启用免提裸键：空格 / ↑↓ / 数字 / 方向键", .en: "Enable bare keys: Space / ↑↓ / numbers / arrows"],
        .handsFreeHint: [
            .zhHans: "默认关闭。开启后这些裸键会被全局占用以便用翻页笔/单手控制提词——此时在其它 App 里这些键会失效（无法正常打字）。仅在演示/录制时开启。⌥⌘ 组合键始终可用、不受影响。",
            .en: "Off by default. When on, these bare keys are captured globally for clicker / one-hand control — which means they stop working for typing in other apps. Turn on only while presenting/recording. The ⌥⌘ chords always work and are unaffected."
        ],

        // MARK: F9 AI 脚本工坊
        .menuScriptStudio: [.zhHans: "从模板生成脚本…", .en: "Generate from Template…"],
        .stuWindowTitle: [.zhHans: "模板生成", .en: "Script Studio"],
        .stuStep1Title: [.zhHans: "选择场景", .en: "Scenario"],
        .stuStep2Title: [.zhHans: "填写关键信息", .en: "Details"],
        .stuStep3Title: [.zhHans: "生成", .en: "Generate"],
        .stuStep4Title: [.zhHans: "预览", .en: "Preview"],
        .stuBack: [.zhHans: "上一步", .en: "Back"],
        .stuGenerate: [.zhHans: "生成脚本", .en: "Generate"],
        .stuStop: [.zhHans: "停止", .en: "Stop"],
        .stuRetry: [.zhHans: "重试", .en: "Retry"],
        .stuRegenerate: [.zhHans: "再来一版", .en: "New Version"],
        .stuEditResult: [.zhHans: "编辑", .en: "Edit"],
        .stuSave: [.zhHans: "存入脚本库", .en: "Save to Library"],
        .stuSaveAndUse: [.zhHans: "存入并立即使用", .en: "Save & Use Now"],
        .stuSaved: [.zhHans: "已存入脚本库", .en: "Saved"],
        .stuTitleLabel: [.zhHans: "标题", .en: "Title"],
        .stuDuration: [.zhHans: "目标时长", .en: "Duration"],
        .stuTone: [.zhHans: "语气", .en: "Tone"],
        .stuGenLanguage: [.zhHans: "生成语言", .en: "Output Language"],
        .stuToneProfessional: [.zhHans: "专业", .en: "Professional"],
        .stuToneWarm: [.zhHans: "亲切", .en: "Warm"],
        .stuToneHumorous: [.zhHans: "幽默", .en: "Humorous"],
        .stuToneEnergetic: [.zhHans: "高能", .en: "Energetic"],
        .stuRequiredHint: [.zhHans: "请填写必填项：%@", .en: "Required: %@"],
        .stuEstimated: [.zhHans: "预计口播 %@ · 目标 %@", .en: "Estimated %@ · target %@"],
        .stuDurationOff: [.zhHans: "与目标时长偏差较大，可「再来一版」或手动删改", .en: "Far from target — regenerate or trim by hand"],
        .stuMockBadge: [.zhHans: "离线示例模式（云端生成未接入）", .en: "Offline sample mode (cloud not connected)"],
        .stuQuotaRemaining: [.zhHans: "今日剩余生成次数 %d", .en: "%d generations left today"],
        .stuCatalogMissing: [.zhHans: "模板加载失败，请重装应用", .en: "Templates failed to load — please reinstall"],
        .stuErrOffline: [.zhHans: "无法连接网络，请检查网络后重试", .en: "No network connection — check and retry"],
        .stuErrQuota: [.zhHans: "今日免费生成次数已用完，明天再来", .en: "Daily free quota used up — come back tomorrow"],
        .stuErrUpstream: [.zhHans: "生成服务暂时出错，请稍后重试", .en: "Generation service hiccuped — try again shortly"],
        .stuErrMaintenance: [.zhHans: "生成服务维护中，请稍后再试", .en: "Generation service under maintenance — try later"],
        .stuErrGeneric: [.zhHans: "生成中断，请重试", .en: "Generation interrupted — please retry"],
        .stuImportFromDoc: [.zhHans: "从文档导入…", .en: "Import from Document…"],
        .stuImportTruncated: [.zhHans: "文档较长，已截取前 %d 字", .en: "Document too long — kept the first %d characters"],
        .stuThinking: [.zhHans: "AI 正在深度思考，长稿可能需要一两分钟…", .en: "Thinking deeply — longer scripts may take a minute or two…"],
        .stuPrivacyTitle: [.zhHans: "云端生成说明", .en: "About Cloud Generation"],
        .stuPrivacyMsg: [
            .zhHans: "点击生成后，你填写的内容会通过 Cueflow 云端网关发送给大模型服务，仅用于产出这篇脚本；我们不存储你的内容。",
            .en: "When you generate, the fields you filled in are sent through the Cueflow gateway to the language-model service, solely to produce this script. We do not store your content."
        ],
        .stuPrivacyOK: [.zhHans: "知道了，继续生成", .en: "Got it, generate"],
        .stuCancel: [.zhHans: "取消", .en: "Cancel"],
        .stuNewRun: [.zhHans: "再写一篇", .en: "New Script"],
        .stuEffort: [.zhHans: "生成方式", .en: "Mode"],
        .stuEffortDeep: [.zhHans: "深度思考", .en: "Deep"],
        .stuEffortFast: [.zhHans: "快速出稿", .en: "Fast"],
        .stuRewrite: [.zhHans: "AI 润色", .en: "AI Polish"],
        .stuRewriteSuffix: [.zhHans: "润色", .en: "Polished"],
    ]
}
