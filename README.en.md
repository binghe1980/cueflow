<div align="center">

<img src="assets/icon.png?v=20260622" alt="Cueflow" width="120" />

# Cueflow

**Keep your eyes on the lens while words follow your voice — a native macOS teleprompter for both MacBook notches and every desktop Mac**

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.3.0-3b82f6.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/macOS-14%2B-111827.svg?logo=apple&logoColor=white)](#requirements)
[![Chip](https://img.shields.io/badge/Apple%20Silicon-supported-f59e0b.svg)](#requirements)
[![Website](https://img.shields.io/badge/Website-cueflow.flowlab.im-16a34a.svg)](https://cueflow.flowlab.im/)

### 🌐 Language / 语言切换: **[🇨🇳 切换到简体中文说明 →](README.md)** &nbsp;|&nbsp; **🇺🇸 English (Current)**

**Official Site · [cueflow.flowlab.im](https://cueflow.flowlab.im/)** &nbsp;·&nbsp; **[Direct Download v1.3.0 (.dmg)](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg)** &nbsp;·&nbsp; **[GitHub Releases](https://github.com/binghe1980/cueflow/releases)**

</div>

---

> **Cueflow** is a native menu-bar teleprompter built for every Mac. On notched MacBooks, it melts seamlessly into the hardware notch; on **Mac mini, Mac Studio, iMac, and external monitors**, it automatically switches to a free-dragging floating window that magnetically snaps beneath your top webcam. Powered by on-device speech recognition, Cueflow **listens to your voice and scrolls to match your exact pace**—while staying invisible to viewers during screen recordings and video calls.

## Highlights (New in v1.3)

### 1. Dual Native Form Factors: Seamless Notch × All-Mac Floating Window

- **Hardware-Adaptive Display Detection**: Automatically chooses the optimal mode for your active screen on first launch—Seamless Notch overlay on notched MacBooks, or Floating Window mode on Mac mini, Mac Studio, iMac, and external monitors—with instant one-click switching anytime.
- **Seamless Notch Integration**: Pure black geometry extends organically from the MacBook camera housing so your gaze stays locked on the lens; top controls auto-hide once prompting begins and your cursor moves away.
- **Smooth Free-Dragging Floating Window**: Deterministic 1:1 dragging and four-edge resizing anywhere on screen, magnetic top camera-zone snapping (Top Center / Left / Right) on release, and **four backdrop opacity presets (100% / 88% / 72% / 55%)**.

### 2. Four Effortless Reading Modes

- **Voice-Follow (Upgraded in v1.3)** — Real-time on-device speech alignment supporting Chinese, English, and bundled offline **WhisperKit mixed Chinese-English**:
  - **Spoken Script Markup**: Wrap key phrases in `**emphasis**` for warm amber-gold highlights, and add stage directions in `【Pause 2s】` or `【Smile at lens】` (styled in soft cyan and automatically skipped by speech alignment so tracking never stalls).
  - **Natural Speech Tolerance & Breath Brake**: Smart expansion for percentages (`95%`), ordinals, four-digit years, and spoken units; fuzzy phonetic tolerance for fast conversational speech; and a 180ms acoustic breath brake that stops cleanly the moment you pause.
  - **Click Any Line to Seek**: Doing an NG retake? Simply click any sentence directly inside the prompter window to jump the voice-follow cursor there and keep reading immediately.
- **Notch Mini Single-Line Prompter** — Collapse the prompter into a single enlarged active sentence that advances smoothly (with gentle horizontal panning for long lines), eliminating visible reading cues.
- **Cue Mode (Structured Outline Cards)** — Built for off-script talks and livestreams: attach must-say metrics, optional stories, quotes, and stage reminders to each outline card, and hop between cards with hotkeys or two-finger trackpad swipes.
- **Auto-Scroll** — Silky constant-speed scrolling tuned in intuitive words-per-minute (WPM), with live adjustments for font size, width, height, and countdown.

### 3. Eye-Contact Optics & Screen-Share Ghost Mode

- **Anti-Eye-Scan Narrow Column (`440pt / 640pt / 840pt`)**: Centers text within an optimal narrow field of view directly under the webcam even in wider windows, preventing horizontal eye-scanning tells on camera.
- **Live Webcam Eye-Line Calibration**: Test-read a few lines against a live mirrored local camera feed before hitting record to dial in natural eye contact (100% local live preview, never recorded or saved, and protected from screen capture).
- **Horizontal Mirror Flip**: One-click horizontal mirroring for physical optical beam-splitter teleprompter glass and studio camera rigs.
- **Screen-Share Ghost Mode (`⌥⌘H`)**: Hides the prompter window from viewers while sharing your screen or recording in Zoom, Google Meet, Microsoft Teams, OBS, and more (best-effort, capture-method dependent).

### 4. Unified Cueflow Workspace & AI Script Studio

- **Unified Workspace Window**: Brings **Scripts, AI Studio, Rehearsal Stats, and Preferences** together inside one clean native macOS window with a unified toolbar.
- **Spoken-First Script Editor**:
  - **Smart Breath-Line Breaking**: Split dense written paragraphs into natural breath-length spoken lines in one click (with full `⌘Z` undo).
  - **Match Prompter Width Preview**: Edit with the exact line wrapping of your active prompter window, insert emphasis and stage-cue pills in one click, and organize scripts with instant search, pinning, duplication, and auto-save.
- **AI Script Studio**: Six scenario playbooks—Short Video, Livestream Opening, Product Pitch, Course / Talk, Podcast Intro, and Interview Intro—with `TXT / Markdown / Word / PDF` document import to stream-generate structured, prompter-ready spoken drafts. API keys and system prompts stay strictly on the cloud gateway; zero secrets ship in the client, and inputs are never stored.
- **Silent Timer & Pace Trend Analytics**: Built-in count-up, countdown, and ETA timer using silent visual and haptic alerts that never bleed into your microphone, paired with local **Rehearsal Stats & recent pace trend charts**.

### 5. Control-Center Menu Bar Popover, Gestures & Cloudflare Auto-Updates

- **Control-Center Menu Bar Popover**: Left-click the menu-bar icon for a compact quick-control popover (display/form picker, script switcher, instant Start/Stop, update banner & check button); right-click for the classic native menu. The menu-bar icon dynamically lights up while voice listening is active.
- **Two-Finger Trackpad Gestures**: Hover the prompter to swipe horizontally for speed (or next card in Cue Mode) and vertically to scrub text (or browse card notes).
- **Cloudflare In-App Auto-Updates**: Powered by Sparkle 2 with Ed25519 signature verification via Cloudflare. Cueflow quietly checks for updates after launch, surfaces a non-intrusive **"Update Available"** banner in the menu-bar popover and workspace toolbar, and lets you manually check anytime via **"Check for Updates"**.

---

## Requirements

- **macOS 14.0 (Sonoma) or later**
- Published installer targets **Apple Silicon (M1 / M2 / M3 / M4)** across MacBook Pro / Air, Mac mini, Mac Studio, and iMac.
- **Voice-follow engines**:
  - **Mixed zh+en (WhisperKit)**: Offline speech model is bundled inside the installer—**runs 100% offline on-device**;
  - **Chinese / English**: Uses macOS native speech recognition.

## Download & Install

- **Option 1 — Official Website (Cloudflare CDN Direct Download)**: Visit **[cueflow.flowlab.im](https://cueflow.flowlab.im/)** or download [`Cueflow-v1.3.0-macos.dmg`](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg) directly.
- **Option 2 — GitHub Releases**: Open [GitHub Releases](https://github.com/binghe1980/cueflow/releases/latest) to download `Cueflow-v1.3.0-macos.dmg` and `SHA256SUMS-v1.3.0.txt`.
- **In-App Upgrade**: Existing users can click **"Check for Updates…"** from the menu-bar popover or Preferences to upgrade in place.

Installation:
1. Open `Cueflow-v1.3.0-macos.dmg` and drag **Cueflow** into **Applications**.
2. Launch **Cueflow** from Applications / Launchpad—its icon appears in the menu bar with a 3-step quick-start guide on first run.

> The DMG is ~136 MB because the offline Whisper speech model is bundled out of the box.
>
> **Apple Signed & Notarized**: Cueflow is signed with an **Apple Developer ID** and **notarized by Apple**, so it launches cleanly with a normal double-click—no Gatekeeper warnings.

### Verify Download Integrity (Optional)

Compare the SHA-256 hash against `SHA256SUMS-v1.3.0.txt` on the Release page:

```bash
shasum -a 256 ~/Downloads/Cueflow-v1.3.0-macos.dmg
```

---

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌥⌘P` | Start / Pause prompting |
| `⌥⌘R` | Reset to the beginning |
| `⌥⌘J` | Rewind 5 seconds |
| `⌥⌘O` | Show / Hide the prompter window |
| `⌥⌘H` | Toggle screen-share Ghost Mode |
| `⌥⌘=` / `⌥⌘-` | Increase / Decrease scroll speed |
| `⌥⌘G` | Enter / Exit Cue Card mode |
| `⌥⌘.` / `⌥⌘,` | Cue Mode: Next / Previous outline card |
| `⌥⌘L` | Cue Mode: Outline overview / Return to card |
| `⌥⌘]` / `⌥⌘[` | Switch to next / previous script |

> The `⌥⌘` shortcuts above work globally without interfering with typing in any app.
>
> Bare-key presenter controls (Space, arrow keys, `1–9` for Bluetooth clickers and hands-free takes) are off by default and can be toggled on under **Workspace → Preferences → Shortcuts → Hands-Free Keys**.

---

## Privacy

Cueflow is engineered to be local-first and zero-telemetry:

- **100% Offline WhisperKit Mode**: Audio is processed strictly in local memory and never leaves your Mac.
- **Native macOS Chinese / English Mode**: Prioritizes on-device macOS speech recognition; if your system lacks on-device support for a selected language, macOS may fall back to Apple's speech service (explicitly badged as "Cloud" in the UI) under Apple's privacy policy.
- **Webcam Eye-Line Calibration**: Displays a live local preview only while the calibration sheet is open and immediately releases the camera on close—never recorded or stored.
- **Local Scripts & Rehearsal Stats**: Stored exclusively on your Mac with no accounts, no analytics, no tracking, and no ad SDKs.
- **Transparent Network Scope**: Network access is used solely to check for Cloudflare software updates, generate/polish scripts when you actively invoke AI Script Studio, or fetch an open-source speech model on demand if none is bundled.

---

## Build from Source

```bash
git clone https://github.com/binghe1980/cueflow.git
cd cueflow

# Fetch the bundled offline speech model (~144 MB, excluded from Git)
./scripts/fetch_whisper_model.sh base

# Open in Xcode
open notchprompt.xcodeproj
```

Build a local ad-hoc signed DMG for testing:

```bash
./scripts/build_release_zip.sh v1.3.0
# Output: dist/Cueflow-v1.3.0-macos.dmg
```

Build an official Developer ID signed, Apple-notarized release and publish updates to Cloudflare (requires Developer ID certificate, notarytool profile, and Keychain Sparkle Ed25519 key):

```bash
./scripts/sign_notarize_release.sh v1.3.0
# Or run the end-to-end notarization + Cloudflare R2 & Pages appcast pipeline:
./scripts/release_cloudflare.sh 1.3.0 6 --publish
```

---

## Credits & License

Cueflow builds on top of great open-source software—thank you:

- **[NotchPrompt](https://github.com/saif0200/notchprompt)** by Saif — the original base project, MIT.
- **[Sparkle](https://github.com/sparkle-project/Sparkle)** — secure native software updates for macOS, MIT.
- **[WhisperKit](https://github.com/argmaxinc/WhisperKit)** by Argmax — on-device speech recognition on Apple Silicon, MIT.
- **[swift-transformers](https://github.com/huggingface/swift-transformers)** by Hugging Face — Apache-2.0.
- **[swift-argument-parser](https://github.com/apple/swift-argument-parser)** by Apple — Apache-2.0.
- **[Whisper](https://github.com/openai/whisper)** by OpenAI — bundled offline speech recognition model, MIT.

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the complete third-party license notices.

Original work is licensed under [MITNC-1.0](./LICENSE), which permits use, modification, distribution and commercial use subject to its terms. Third-party materials retain their own licenses.

Anthropic, PBC, its affiliates and those acting on their behalf receive no rights, including for scraping, retention, training or evaluation. Independent users may still choose Claude, Claude Code or other tools for their own permitted uses.

---

## Public Source Scope

This repository distributes the native macOS Cueflow client source code. The hosted AI Script Studio gateway, server prompts, and operational configurations are maintained separately outside the public repository; official release builds connect to the hosted service out of the box.

<div align="center">
<sub>Cueflow — Built for calm, natural on-camera delivery · <a href="README.md">阅读简体中文说明</a></sub>
</div>
