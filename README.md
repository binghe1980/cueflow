<div align="center">

<img src="assets/icon.png?v=20260622" alt="Cueflow" width="120" />

# Cueflow

**眼神锁住镜头，台词随声流动 —— 支持刘海融合与全机型悬浮窗的原生 Mac 提词器**

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.3.0-3b82f6.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/macOS-14%2B-111827.svg?logo=apple&logoColor=white)](#系统要求)
[![Chip](https://img.shields.io/badge/Apple%20Silicon-supported-f59e0b.svg)](#系统要求)
[![Website](https://img.shields.io/badge/官方网站-cueflow.flowlab.im-16a34a.svg)](https://cueflow.flowlab.im/)

### 🌐 语言切换 / Language: **🇨🇳 简体中文（当前）** &nbsp;|&nbsp; **[🇺🇸 English Documentation →](README.en.md)**

**官方网站 · [cueflow.flowlab.im](https://cueflow.flowlab.im/)** &nbsp;·&nbsp; **[直接下载 v1.3.0 (.dmg)](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg)** &nbsp;·&nbsp; **[GitHub Releases](https://github.com/binghe1980/cueflow/releases)**

</div>

---

> **Cueflow** 是一款常驻菜单栏的原生 macOS 提词器。在带刘海的 MacBook 上，它与物理刘海无缝融为一体；在 **Mac mini、Mac Studio、iMac 或外接显示器**上，则自动切换为可自由拖拽、支持顶部摄像头磁吸的独立悬浮窗。内置本机离线语音跟随引擎，**听你读到哪、就滚到哪**，录屏与视频会议共享屏幕时还能对观众自动隐身。

## 核心亮点（v1.3 全新升级）

### 1. 全机型原生双形态：刘海融合 × 自由悬浮窗

- **硬件自适应启动**：首次打开自动识别当前屏幕——MacBook 刘海屏默认启用「刘海融合模式」；Mac mini / Mac Studio / iMac / 外接显示器自动启用「自由悬浮窗模式」，也可随时在菜单栏或工具栏一键切换。
- **刘海无缝融合**：纯黑视觉从 MacBook 物理刘海向下自然延展，文字紧贴摄像头正下方，视线几乎零偏移；开始提词且鼠标移开后控制栏自动隐去。
- **独立可拖拽悬浮窗**：支持任意位置 1:1 丝滑拖动与四边缩放；靠近屏幕顶部松手可自动磁吸至摄像头区域（居中 / 左 / 右），内置 **四档背景透明度（100% / 88% / 72% / 55%）**。

### 2. 四种顺手提词读法

- **语音跟随（v1.3 深度调优）** —— 本机语音识别实时对齐你的语速，支持中文、英文及内置离线 **WhisperKit 中英混读**：
  - **口播标注语法**：用 `**重点词**` 自动渲染醒目的琥珀金重音高亮；用 `【停顿 2 秒】`、`【微笑看镜头】` 标记舞台动作提示（浅青色显示，语音对齐引擎自动跳过、绝不卡壳）。
  - **口语容错与呼吸急刹**：智能匹配百分比（`95%`）、序数、四位年份与口语量词读法，优化平翘舌 / 前后鼻音近音追踪；停顿换气时 180ms 灵敏急刹，不抢跑、不乱跳。
  - **单击任意句即刻跳读**：录制 NG 重来时，直接在提词窗单击任意一句，光标即刻定位并从该句继续语音跟读。
- **留海单行迷你提词** —— 将提词窗折叠为单行大字，只聚焦当前句并按语速平滑推进（长句自动横滚），余光扫一眼即可接上，读稿痕迹降到最低。
- **随讲模式（结构化大纲卡片）** —— 适合脱稿演讲与直播：为每个要点挂载必讲数据、选讲案例、金句与提醒，用热键或触控板双指横滑在卡片间从容切换。
- **自动匀速播放** —— 经典平滑匀速滚动，支持按直观的「字/分」调节速度，字号、宽幅、高度、倒计时均可实时微调。

### 3. 专业出镜光学与录屏隐身

- **窄幅防扫视限宽（440pt / 640pt / 840pt）**：开启限宽后每行居中控制在约 14–16 字，即使拉宽窗口，台词也始终锁定在镜头正下方的黄金窄视场角内，彻底消除“眼球左右扫动”的读稿感。
- **摄像头眼神校准预览**：开录前可打开本机摄像头实时镜像画面对照试读两句，直观调出最自然的平视字号与高度（纯本机实时预览，绝不录像或保存，且同样受录屏隐身保护）。
- **物理分光镜水平镜像**：支持一键水平镜像翻转文字，可直接配合桌面专业光学分光提词器玻璃与相机机位使用。
- **屏幕共享隐身（`⌥⌘H`）**：在 Zoom、腾讯会议、Google Meet、OBS 等软件录屏或共享屏幕时，提词窗口对观众隐藏（尽力而为，取决于具体采集方式）。

### 4. 一体化 Cueflow 工作台与 AI 脚本工坊

- **一体化工作台窗口**：将 **脚本库、AI 脚本工坊、排练统计、偏好设置** 整合进统一的原生 macOS 工具栏窗口，告别多窗口零散切换。
- **口播专用编辑器**：
  - **智能口播断句（Breath Lines）**：按呼吸气口与标点一键将密集长段落拆分为易读短句，支持 `⌘Z` 撤销。
  - **模拟上屏行宽**：编辑区折行宽度与实际提词窗一致，所见即上屏；支持一键插入 `★ 重点词`、`⏸ 动作/停顿` 与大纲卡片标记，脚本自动保存并支持搜索、置顶、复制。
- **AI 脚本工坊**：内置短视频口播、直播开场白、产品介绍、课程/知识分享、播客开场、面试/自我介绍 **6 大场景模板**，支持导入 `TXT / Markdown / Word / PDF` 文档作为素材，按专业表达框架（3 秒钩子、FAB 卖点、STAR 经历等）流式生成可直接提词的结构化稿件。API 密钥与提示词仅存于云端网关，客户端零密钥，输入内容仅用于当次生成、不存储。
- **计时条与本机排练统计**：提词窗内置静音计时条（正计时 / 倒计时 / 预计剩余，到点仅视觉与触感提醒、绝不漏音进麦克风）；排练统计页展示近期 **语速走势图**、时长、字数与完成度，数据 100% 存于本机。

### 5. 菜单栏控制面板、触控板手势与 Cloudflare 在线更新

- **控制中心式菜单栏面板**：左键点击菜单栏图标弹出卡片式快捷面板（切换屏幕/形态、切换脚本、一键开播、检查更新），右键保留经典原生菜单；语音聆听时菜单栏图标实时点亮状态反馈。
- **触控板双指手势**：鼠标悬停提词窗即可双指横滑调速（随讲模式下切段）、纵滑滚稿（随讲模式下翻阅素材）。
- **Cloudflare 在线更新提醒**：基于 Sparkle 2 + Ed25519 签名校验。启动后自动静默检测新版本并在菜单栏面板与工作台顶部常驻提醒，也可随时在菜单栏面板或「偏好设置 → 通用 → 软件更新」手动点击 **「检查更新」** 一键在线升级。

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
- **老版本在线升级**：已安装旧版的用户可直接在菜单栏点击 **「检查更新…」** 在线升级至 `v1.3.0`。

安装步骤：
1. 双击打开 `Cueflow-v1.3.0-macos.dmg`，将 **Cueflow** 拖入 **Applications（应用程序）** 文件夹。
2. 从「应用程序 / 启动台」打开 **Cueflow**，菜单栏右侧会出现 Cueflow 图标，首次启动附带 3 步快速上手引导。

> 安装包约 136 MB（已内置离线 Whisper 语音模型，开箱即享离线中英混读）。
>
> **Apple 官方签名与公证**：Cueflow 已通过 **Apple Developer ID 签名**与 **Apple 公证（Notarization）**，双击即可直接运行，无任何“无法验证开发者”或“已损坏”拦截。

### 校验安装包完整性（可选）

下载后可对照 Release 页附带的 `SHA256SUMS-v1.3.0.txt` 校验 SHA-256：

```bash
shasum -a 256 ~/Downloads/Cueflow-v1.3.0-macos.dmg
```

---

## 键盘快捷键

| 快捷键 | 功能 |
| --- | --- |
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

> 以上 `⌥⌘` 全局组合键在任意 App 前台时均可响应，且不会干扰日常打字。
>
> 空格、方向键、数字键 `1–9` 等裸键控制（适配蓝牙翻页器与免提录制）默认关闭，需要时可在「工作台 → 偏好设置 → 快捷键」中开启「免提快捷键」。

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
