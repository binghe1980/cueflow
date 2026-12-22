<div align="center">

<img src="assets/icon.png?v=20260622" alt="Cueflow" width="112" />

# Cueflow

**眼神锁住镜头，台词随声流动 —— 原生 macOS 刘海融合与全机型悬浮提词器**

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.3.0-3b82f6.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/macOS-14%2B-111827.svg?logo=apple&logoColor=white)](#系统要求)
[![Chip](https://img.shields.io/badge/Apple%20Silicon-M1%E2%80%93M4-f59e0b.svg)](#系统要求)
[![Notarized](https://img.shields.io/badge/Apple-Signed%20%26%20Notarized-10b981.svg)](#下载与安装)
[![Website](https://img.shields.io/badge/官方网站-cueflow.flowlab.im-16a34a.svg)](https://cueflow.flowlab.im/)

### 🌐 语言切换 / Language: **🇨🇳 简体中文（当前）** &nbsp;|&nbsp; **[🇺🇸 English Documentation →](README.en.md)**

**[⬇️ 直接下载 v1.3.0 (.dmg)](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg)** &nbsp;·&nbsp; **[🌐 访问官网](https://cueflow.flowlab.im/)** &nbsp;·&nbsp; **[📦 GitHub Releases](https://github.com/binghe1980/cueflow/releases)** &nbsp;·&nbsp; **[⚡ 快捷键速查](#键盘快捷键)**

<br />

<img src="assets/screenshots/hero-notch-voice.png" alt="Cueflow 刘海无缝融合与离线语音跟随界面" width="100%" />

<sub><b>MacBook 刘海无缝融合 · 本机离线语音跟随实拍界面</b> —— 已读台词自动柔暗、当前句实时绿光追踪、<code>**重点词**</code> 琥珀金重音、<code>【停顿 2 秒】</code> 青色动作提示与静音计时条一目了然。</sub>

</div>

---

> **录口播最尴尬的，从来不是忘词，而是观众一眼就看出你在“偷瞄提词器”。**
>
> **Cueflow** 是一款专为视频创作者、直播主播、课程讲师与高频线上会议人士打造的**原生 macOS 提词器**。在 MacBook 上，它从物理刘海自然向下生长，把台词死死钉在摄像头正下方；在 **Mac mini、Mac Studio、iMac 或外接显示器**上，它自动变身为可自由拖拽、支持顶部摄像头磁吸的磨砂悬浮窗。内置 100% 本机离线语音引擎，**听你读到哪、就滚到哪**，录屏与会议共享屏幕时还能对观众自动隐身。

---

## 为什么创作者换上了 Cueflow？

| 😣 传统出镜痛点 | ✨ Cueflow 给出的原生解法 |
| :--- | :--- |
| **眼神飘忽、眼球左右扫动，读稿感太重** | 台词紧贴摄像头正下方，开启 **`440pt` 防扫视窄栏**（每行约 14–16 字），搭配**摄像头眼神校准预览**，让镜头里的你像在自然聊天。 |
| **匀速滚动总抢跑，一换气就跟不上节奏** | 本机离线 **WhisperKit 中英混读 + 系统语音跟随**：你停它停（`180ms` 呼吸急刹）、你快它快；NG 重来只需**单击任意一句**立刻跳读。 |
| **Mac mini / 外接屏没刘海，很多刘海软件用不了** | **全机型原生双形态**：首次启动硬件自适应，无刘海屏幕自动启用**自由悬浮窗**，1:1 丝滑拖动、顶部摄像头磁吸、四档透明度随心切。 |
| **Zoom / 腾讯会议共享屏幕或 OBS 录屏怕露馅** | 默认开启**录屏隐身护盾（`⌥⌘H`）**：你眼前的提词清晰锐利，观众画面与录屏文件里干干净净。 |
| **不想死背逐字稿，但脱稿直播容易漏掉关键数据** | 一键切换**随讲大纲卡片模式**（必讲要点 `●` / 选讲案例 `○` / 分段时间预算），或折叠为**单行迷你提词**，余光一扫就能从容接话。 |
| **写稿改稿切来切去，长段落上屏根本没法读** | 一体化工作台内置 **AI 脚本工坊（6 大口播模板 + PDF/Word 导入）** 与 **智能口播断句**，一键加重点词与动作提示，写完直接开播。 |

---

## 核心卖点与真实界面一览

### 1. 全机型双形态：MacBook 刘海无缝融合 × 桌面端自由悬浮窗

无论你用的是随身剪辑的 MacBook Pro，还是桌面多屏的 Mac mini / Mac Studio / iMac，Cueflow 打开即贴合你的机位：

- **硬件自适应启动**：自动识别当前显示器——带刘海屏幕默认「刘海融合模式」，纯黑外观与物理刘海浑然一体，开播且鼠标移开后控制栏自动隐去；无刘海屏幕自动切换「自由悬浮窗模式」。
- **丝滑拖拽与摄像头磁吸**：悬浮窗支持任意位置 1:1 跟随拖拽与四边无级缩放；拖到屏幕顶部松手即自动磁吸至**摄像头正下方（居中 / 左 / 右）**，内置 **100% / 88% / 72% / 55%** 四档磨砂透明度，既看得清台词，也不挡背后的演示文稿。
- **控制中心式菜单栏面板**：左键点击菜单栏图标即弹出精致卡片面板——切形态、切模式、换稿件、开关绿色**录屏隐身盾牌**、调字号语速一步到位；语音聆听时菜单栏图标亮起实时绿点反馈，右键保留经典原生菜单。

<p align="center">
  <img src="assets/screenshots/floating-and-menubar.png" alt="Cueflow 自由悬浮窗与控制中心式菜单栏面板" width="100%" />
  <br />
  <sub><b>桌面端自由悬浮窗 + 控制中心菜单栏面板</b> —— 适配 Mac mini / Mac Studio / 外接屏，顶部摄像头磁吸对齐，右上角绿色盾牌一键守护录屏隐身。</sub>
</p>

---

### 2. 四种顺手提词读法，从“逐字口播”到“脱稿直播”全覆盖

不是所有内容都适合同一种提词方式。Cueflow 把四种主流表达习惯浓缩在顶栏同一枚胶囊开关里，随时零延迟切换：

| 读法模式 | 最适合的场景 | 体验亮点 |
| :--- | :--- | :--- |
| **🎙 语音跟读** | 短视频口播、产品评测、中英混读知识分享 | 听声走字、口语容错（百分比/年份/量词）、`180ms` 换气急刹、**单击任意句 NG 跳读** |
| **📏 留海单行迷你** | 熟稿出镜、眼神要求极高的面对面采访 | 折叠为单行大字紧贴镜头，长句平滑横滚，彻底消除读稿痕迹 |
| **🗂 随讲大纲卡片** | 直播带货、脱稿演讲、技术分享、线上汇报 | 按章节展示 `● 必讲要点`、`○ 选讲案例` 与分段时间预算，触控板双指横滑切卡 |
| **↕️ 自动匀速滚动** | 配音旁白、固定时长朗读、配合蓝牙翻页器 | 直观按「字/分」微调速度，支持触控板实时调速与悬停微调 |

#### 🎙 为口播而生的「语音跟读」与口播标注语法（v1.3 深度调优）

- **所见即重音，动作不卡壳**：在稿件里用 `**重点词**` 标注，上屏自动呈现醒目的**琥珀金重音**；用 `【停顿 2 秒】`、`【微笑看镜头】` 写下舞台动作提示，上屏以**柔和浅青色**区分，语音对齐引擎自动跳过这些提示词，绝不卡死进度。
- **懂中文口语，更懂中英混读**：发行包已内置离线 **WhisperKit 模型（100% 本机运行）**，同时支持 macOS 原生中文/英文引擎；智能兼容 `95%`、四位年份、序数词及平翘舌/前后鼻音近音追踪。
- **NG 重来不慌张**：录错一句不必重头开始——直接用鼠标**单击提词窗里的任意一句**，跟读光标立刻落位，开口就能无缝续录。

<p align="center">
  <img src="assets/screenshots/modes-cue-and-mini.png" alt="Cueflow 单行迷你提词与随讲大纲卡片模式" width="100%" />
  <br />
  <sub><b>上：留海单行迷你提词（Mini Mode）</b> 极致克制的单行大字，视线零偏移 &nbsp;|&nbsp; <b>下：随讲大纲卡片（Cue Mode）</b> 结构化呈现进度、时间预算、必讲要点（●）与选讲案例（○）。</sub>
</p>

---

### 3. 一体化 Cueflow 工作台：像写剧本一样准备口播稿

告别“备忘录写稿 → 复制粘贴 → 切窗口调参”的割裂感。Cueflow 将 **脚本库、AI 脚本工坊、排练统计、偏好设置** 收纳进同一个原生 macOS 统一工具栏窗口（`⌘1`–`⌘4` 瞬切）：

- **口播专用编辑器**：
  - **一键智能口播断句（Breath Lines）**：把密密麻麻的书面长段落按呼吸气口自动拆成易读短句，支持 `⌘Z` 一键撤销。
  - **模拟上屏行宽**：编辑区折行宽度与实际提词窗严格一致，**编辑器里看到的每一行，就是镜头前滚过的每一行**。
  - **一键插入标注与大纲**：点击顶栏按钮即可插入 `★ 重点词`、`⏸ 动作/停顿`、`+ 章节卡`、`+ 必讲点`、`+ 选讲素材`，支持脚本置顶、实时搜索、一键复制与实时朗读时长预估。

<p align="center">
  <img src="assets/screenshots/workspace-editor.png" alt="Cueflow 一体化工作台与口播专用编辑器" width="100%" />
  <br />
  <sub><b>一体化工作台 · 口播专用编辑器</b> —— 左侧管理置顶与搜索脚本库，右侧内置智能断句、口播标注工具栏、AI 润色与卡片预览切换。</sub>
</p>

- **AI 脚本工坊（6 大专业场景模板 + 文档导入）**：
  - 内置 **短视频口播、直播开场白、产品介绍、课程/知识分享、播客开场、面试/自我介绍** 六大专业表达框架（3 秒钩子、留人三件套、FAB 卖点、金字塔要点、STAR 经历等）。
  - 支持直接导入 **`TXT / Markdown / Word / PDF`** 参考资料，流式生成结构化、可直接进入“跟读/随讲”双模式的口播成稿。
  - **安全透明**：API 密钥与提示词仅存于云端网关，客户端零密钥，输入素材仅用于当次生成，不落盘、不留存。

<p align="center">
  <img src="assets/screenshots/workspace-studio.png" alt="Cueflow AI 脚本工坊六大口播场景模板" width="100%" />
  <br />
  <sub><b>AI 脚本工坊</b> —— 选定场景模板、填入主题或导入文档，即刻流式生成带时间预算与节奏标注的提词成稿。</sub>
</p>

---

### 4. 专业出镜光学调校 × 看得见的本机排练成长

把每一次出镜前后的细节都打磨到位——从镜头光学到语速复盘，全部本机完成：

- **防扫视窄幅限宽（`440pt / 640pt / 840pt`）**：即使把窗口拉宽方便看清周围界面，也能强制文字居中锁在摄像头正下方的窄视场角内，彻底杜绝“左右摇头读稿”。
- **摄像头眼神校准预览**：开录前一键唤起本机实时镜像画面试读两句，肉眼确认眼神与镜头的自然贴合度（纯实时预览、绝不录像或保存，且受录屏隐身保护）。
- **物理分光镜水平镜像**：一键开启水平镜像翻转，直接配合桌面专业分光提词器玻璃与微单/相机机位使用。
- **静音计时条与本机排练统计**：提词窗内置正计时 / 倒计时 / 预计剩余，到点仅视觉与触控板轻震提醒，绝不漏音进麦克风；每次排练自动沉淀**近期语速走势图（Swift Charts）**、时长、字数与完播率，100% 存于本机。

<table align="center" width="100%">
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/workspace-stats.png" alt="Cueflow 本机排练统计与语速走势图" width="100%" />
      <br />
      <sub><b>本机排练统计</b> —— 语速走势图、完播标记与历史复盘（纯本地存储）</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/workspace-settings.png" alt="Cueflow 可视化外观偏好设置中心" width="100%" />
      <br />
      <sub><b>可视化偏好设置</b> —— 实时窗口预览、窄幅防扫视、光学镜像与眼神校准</sub>
    </td>
  </tr>
</table>

---

## 30 秒快速上手

1. **打开即适配**：下载安装后启动 Cueflow，点击顶部菜单栏图标，首次启动自带 3 步快速引导，自动为你的 Mac 选好「刘海融合」或「自由悬浮窗」。
2. **放进稿子**：直接在工作台写稿、导入 `Word / PDF / Markdown`，或用 **AI 脚本工坊**一键生成；点一下「智能口播断句」并标出几个 `**重点词**`。
3. **直视镜头开讲**：按下 `⌥⌘P` 或在顶栏点选 **🎙 跟读**，开口说话，台词即刻随你的声音自然流动。

> 💡 **为什么我平时截不到 Cueflow 提词窗的图？**
> Cueflow 默认开启了**「录屏与屏幕共享隐身（`⌥⌘H`）」**以防止你在会议、录课或直播时意外露出提词器，因此 macOS 系统截图工具也会自动跳过提词窗。如果你需要截图分享或录制教程，只需按一下 `⌥⌘H`（或在菜单栏面板点击右上角绿色盾牌图标）临时关闭隐身模式即可；拍完再按一次恢复隐身。

---

## 系统要求

- **macOS 14.0（Sonoma）或更高版本**
- 当前发行安装包适用于 **Apple Silicon（M1 / M2 / M3 / M4 系列芯片）**，全面适配 MacBook Pro / Air、Mac mini、Mac Studio 与 iMac。
- **语音跟随引擎**：
  - **中英混读（WhisperKit）**：发行包已内置离线语音模型，**100% 本机离线运行**，无需联网；
  - **中文 / 英文模式**：调用 macOS 内置语音识别能力。

## 下载与安装

- **方式一（官网 Cloudflare 高速直链）**：访问 **[cueflow.flowlab.im](https://cueflow.flowlab.im/)** 或直接下载 [`Cueflow-v1.3.0-macos.dmg`](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg)。
- **方式二（GitHub Releases）**：前往 [GitHub Releases 页面](https://github.com/binghe1980/cueflow/releases/latest) 下载 `Cueflow-v1.3.0-macos.dmg` 及 `SHA256SUMS-v1.3.0.txt`。
- **老版本在线升级**：基于 Sparkle 2 + Ed25519 签名校验与 Cloudflare 更新通道，已安装旧版的用户可直接点击菜单栏 **「检查更新」** 一键在线升级至 `v1.3.0`。

安装步骤：
1. 双击打开 `Cueflow-v1.3.0-macos.dmg`，将 **Cueflow** 拖入 **Applications（应用程序）** 文件夹。
2. 从「应用程序 / 启动台」打开 **Cueflow**，菜单栏右侧会出现 Cueflow 图标，即可开始使用。

> 安装包约 136 MB（已内置离线 Whisper 语音模型，开箱即享离线中英混读）。
>
> **Apple 官方签名与公证**：Cueflow 已通过 **Apple Developer ID 签名**与 **Apple 公证（Notarization）**，双击即可直接运行，无任何“无法验证开发者”或“已损坏”拦截。

### 校验安装包完整性（可选）

下载后可对照 Release 页附带的 `SHA256SUMS-v1.3.0.txt` 校验 SHA-256：

```bash
shasum -a 256 ~/Downloads/Cueflow-v1.3.0-macos.dmg
```

---

## 键盘快捷键与触控板手势

| 快捷键 | 功能 |
| :---: | :--- |
| `⌥⌘P` | 开始 / 暂停提词 |
| `⌥⌘R` | 回到稿件开头 |
| `⌥⌘J` | 后退 5 秒 |
| `⌥⌘O` | 显示 / 隐藏提词窗口 |
| `⌥⌘H` | 屏幕共享隐身（隐私模式）开关 |
| `⌥⌘=` / `⌥⌘-` | 加快 / 放慢滚动速度 |
| `⌥⌘G` | 进入 / 退出随讲卡片模式 |
| `⌥⌘.` / `⌥⌘,` | 随讲模式：下一个 / 上一个要点卡片 |
| `⌥⌘L` | 随讲模式：大纲总览 / 返回当前卡 |
| `⌥⌘]` / `⌥⌘[` | 切换到下一份 / 上一份脚本 |

- **全局可用不打扰**：以上 `⌥⌘` 组合键在任意 App 前台时均可响应，绝不干扰日常打字。
- **触控板双指手势**：鼠标悬停提词窗即可**双指横滑**调速（随讲模式下切换大纲卡）、**双指纵滑**滚稿（随讲模式下翻阅卡内素材）。
- **免提裸键模式**：空格、方向键、数字键 `1–9`（适配蓝牙翻页器与免提录制）默认关闭，需要时可在「工作台 → 偏好设置 → 快捷键」中一键开启。

---

## 隐私说明

Cueflow 坚持本地优先、零打扰的隐私设计：

- **WhisperKit 中英混读模式 100% 本机离线**：音频流仅在内存实时推理，绝不出本机。
- **macOS 原生中文 / 英文模式**：优先调用本机离线语音识别；若当前系统尚未就绪对应语言的本机模型，macOS 可能回退至 Apple 官方语音服务（界面会明确标注「云端」），受 Apple 隐私政策保护。
- **摄像头眼神校准**：仅在校准窗口打开期间展示本机实时预览画面，关闭窗口立即释放摄像头硬件，不录像、不截图、不落盘。
- **脚本与排练统计**：全部保存在本机本地目录，无账号体系，无第三方统计、埋点或广告 SDK。
- **网络权限用途透明**：仅用于检查 Cloudflare 软件更新、用户主动使用 AI 脚本工坊生成/润色稿件，以及在缺失内置模型时按需拉取开源语音模型。

---

## 从源码构建

```bash
git clone https://github.com/binghe1980/cueflow.git
cd cueflow

# 拉取内置离线语音模型（约 144 MB，未纳入 Git 仓库）
./scripts/fetch_whisper_model.sh base

# 使用 Xcode 打开工程
open notchprompt.xcodeproj
```

命令行构建本地自测 DMG（ad-hoc 签名）：

```bash
./scripts/build_release_zip.sh v1.3.0
# 产物：dist/Cueflow-v1.3.0-macos.dmg
```

正式发行版签名、Apple 公证与 Cloudflare 发布（需本机配置 Developer ID 证书、Notary Profile 与 Sparkle 钥匙串私钥）：

```bash
./scripts/sign_notarize_release.sh v1.3.0
# 或一键完成公证打包 + R2 上传 + appcast 更新：
./scripts/release_cloudflare.sh 1.3.0 6 --publish
```

---

## 致谢与许可

Cueflow 基于以下优秀的开源项目构建，谨致谢意：

- **[NotchPrompt](https://github.com/saif0200/notchprompt)** by Saif —— 本项目早期基线，MIT 协议。
- **[Sparkle](https://github.com/sparkle-project/Sparkle)** —— macOS 原生安全自动更新框架，MIT 协议。
- **[WhisperKit](https://github.com/argmaxinc/WhisperKit)** by Argmax —— Apple Silicon 本机语音识别，MIT 协议。
- **[swift-transformers](https://github.com/huggingface/swift-transformers)** by Hugging Face —— Apache-2.0。
- **[swift-argument-parser](https://github.com/apple/swift-argument-parser)** by Apple —— Apache-2.0。
- **[Whisper](https://github.com/openai/whisper)** by OpenAI —— 内置离线语音识别模型，MIT 协议。

完整的第三方许可声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

本项目原创部分采用 [MITNC-1.0](./LICENSE)，允许按条款使用、修改、分发和商用。第三方内容保留原许可。

本项目不向 Anthropic, PBC、其关联公司及代表其行事的主体授权，包括抓取、留存、训练和评测等用途。独立用户仍可在授权范围内为自己使用 Claude、Claude Code 等工具。

---

## 公开源码范围

本仓库公开分发 Cueflow macOS 原生客户端源码。线上 AI 脚本工坊网关服务、服务端提示词与运维配置独立维护，不包含在公开仓库中；官方发行版客户端直接连接同一线上服务开箱可用。

<div align="center">
<sub>Cueflow — 为每一次从容出镜打造 · <a href="README.en.md">Read in English</a></sub>
</div>
