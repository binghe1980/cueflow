<div align="center">

<img src="assets/icon.png?v=20260622" alt="Cueflow" width="112" />

# Cueflow

**Keep your eyes locked on the lens while words flow with your voice — a native macOS teleprompter for MacBook notches and every desktop Mac**

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.3.0-3b82f6.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/macOS-14%2B-111827.svg?logo=apple&logoColor=white)](#requirements)
[![Chip](https://img.shields.io/badge/Apple%20Silicon-M1%E2%80%93M4-f59e0b.svg)](#requirements)
[![Notarized](https://img.shields.io/badge/Apple-Signed%20%26%20Notarized-10b981.svg)](#download--install)
[![Website](https://img.shields.io/badge/Website-cueflow.flowlab.im-16a34a.svg)](https://cueflow.flowlab.im/)

### 🌐 Language / 语言切换: **[🇨🇳 切换到简体中文说明 →](README.md)** &nbsp;|&nbsp; **🇺🇸 English (Current)**

**[⬇️ Direct Download v1.3.0 (.dmg)](https://pub-46301f4a38a7459bae527076e814f1c0.r2.dev/releases/Cueflow-v1.3.0-macos.dmg)** &nbsp;·&nbsp; **[🌐 Official Website](https://cueflow.flowlab.im/)** &nbsp;·&nbsp; **[📦 GitHub Releases](https://github.com/binghe1980/cueflow/releases)** &nbsp;·&nbsp; **[⚡ Shortcuts](#keyboard-shortcuts--trackpad-gestures)**

<br />

<img src="assets/screenshots/hero-notch-voice.png" alt="Cueflow Seamless Notch Overlay and On-Device Voice Follow" width="100%" />

<sub><b>Seamless MacBook Notch Fusion · On-Device Voice-Follow in Action</b> — Spoken lines softly dim, active words track in real time, <code>**emphasis**</code> pops in amber gold, and <code>【stage cues】</code> glow in soft cyan while being skipped automatically by speech alignment.</sub>

</div>

---

> **The biggest giveaway on camera isn't forgetting a word—it's viewers noticing your eyes darting across a teleprompter.**
>
> **Cueflow** is a native macOS teleprompter crafted for video creators, livestreamers, educators, and remote presenters. On notched MacBooks, it melts organically out of the hardware notch directly beneath the lens; on **Mac mini, Mac Studio, iMac, and external monitors**, it automatically transforms into a free-dragging, magnetically snapping floating HUD. With a bundled 100% offline speech engine, Cueflow **listens to your voice and advances at your exact pace**—while staying invisible to viewers during recordings and screen shares.

---

## Why Creators Switch to Cueflow

| 😣 Everyday On-Camera Pain | ✨ How Cueflow Solves It Natively |
| :--- | :--- |
| **Wandering eyes and obvious left-to-right scanning** | Locks text directly beneath your webcam with an optional **`440pt` anti-eye-scan narrow column** plus live **Webcam Eye-Line Calibration** for natural eye contact. |
| **Constant-speed prompters rush ahead when you breathe** | On-device **WhisperKit + macOS Voice-Follow**: pauses the moment you pause (`180ms` acoustic breath brake), speeds up when you do, and lets you **click any line** to seek on retakes. |
| **Notch apps break on Mac mini, Studio, or external monitors** | **Hardware-adaptive dual form factors**: auto-detects notched MacBooks vs. non-notch displays, switching seamlessly to a 1:1 draggable floating window with top camera-zone snapping & 4 opacity levels. |
| **Afraid the prompter leaks on Zoom, Meet, or OBS** | **Screen-Share Ghost Mode (`⌥⌘H`)** is on by default—crystal clear to your eyes, hidden from screen recordings and meeting audiences. |
| **Hate reading word-for-word, yet miss key metrics off-script** | Switch to **Cue Mode** (structured outline cards with `●` must-say metrics, `○` optional stories, and time budgets) or **Notch Mini Single-Line Mode** for effortless glanceable delivery. |
| **Drafting spoken scripts across scattered apps is slow** | Unified Workspace bundles a **Spoken-First Editor** (Smart Breath-Line Breaking + WYSIWYG width), **AI Script Studio** (6 scenario playbooks + PDF/Word import), and local **Rehearsal Stats**. |

---

## Feature Tour & Real App Screenshots

### 1. Dual Native Form Factors: Seamless Notch × All-Mac Floating Window

Whether you're filming on a MacBook Pro or presenting from a Mac mini / Studio Display desktop rig, Cueflow adapts to your hardware on launch:

- **Hardware-Adaptive Detection**: Automatically enables Seamless Notch mode on notched MacBooks (pure black geometry hugging the camera housing with auto-hiding controls once prompting begins) and Floating Window mode on Mac mini, Mac Studio, iMac, and external displays.
- **Deterministic 1:1 Dragging & Magnetic Camera Snap**: Drag anywhere inside the floating window or resize from any edge; release near the top of the screen to snap magnetically under your webcam (**Top Center / Left / Right**), with **100% / 88% / 72% / 55%** frosted opacity presets.
- **Control-Center Menu Bar Popover**: Left-click the menu-bar icon for a compact grouped card panel—switch form factors, reading modes, active scripts, font size, speed, or toggle the green **Privacy Shield** in one click; right-click preserves the classic native menu.

<p align="center">
  <img src="assets/screenshots/floating-and-menubar.png" alt="Cueflow Floating Window and Control-Center Menu Bar Popover" width="100%" />
  <br />
  <sub><b>All-Mac Floating Window + Control-Center Menu Bar Popover</b> — Built for Mac mini, Mac Studio, and external monitors, with top camera-zone snapping and one-click Screen-Share Ghost Mode.</sub>
</p>

---

### 2. Four Effortless Reading Modes — From Word-for-Word to Off-Script Talks

Different shoots call for different pacing. Cueflow puts all four reading modes inside one unified capsule switcher at the top of the prompter:

| Reading Mode | Best For | Key Advantage |
| :--- | :--- | :--- |
| **🎙 Voice-Follow** | Short-form videos, reviews, bilingual zh+en talks | On-device speech alignment, spoken number/year tolerance, `180ms` breath brake, **click-any-line NG seek** |
| **📏 Notch Mini Single-Line** | Familiar scripts & ultra-natural eye-contact interviews | Collapses into a single bold line beneath the lens with smooth horizontal panning for long sentences |
| **🗂 Cue Mode (Outline Cards)** | Livestreams, keynotes, demos, team presentations | Structured cards with `●` must-say points, `○` optional stories, section time budgets & trackpad swipes |
| **↕️ Auto-Scroll** | Voiceovers, timed reads, Bluetooth clicker setups | Silky constant-speed scroll tuned in intuitive words-per-minute (WPM) with instant speed control |

#### 🎙 Upgraded Voice-Follow & Oral Script Markup (v1.3)

- **Visual Emphasis Without Breaking Alignment**: Wrap key phrases in `**emphasis**` to highlight them in warm **amber gold**, and write cues like `【Pause 2s】` or `【Smile at lens】` in **soft sky-cyan**—visible at a glance yet automatically skipped by speech tracking so alignment never stalls.
- **Built-In Offline Bilingual Engine**: Bundles **WhisperKit** right inside the installer for 100% offline mixed Chinese-English tracking alongside native macOS Chinese and English speech engines, with natural expansion for percentages (`95%`), ordinals, and four-digit years.
- **Instant Retake Recovery**: Stumbled mid-take? Simply **click any sentence** inside the prompter to drop the voice-follow cursor right there and resume immediately.

<p align="center">
  <img src="assets/screenshots/modes-cue-and-mini.png" alt="Cueflow Mini Single-Line Mode and Cue Card Outline Mode" width="100%" />
  <br />
  <sub><b>Top: Notch Mini Single-Line Mode</b> for zero eye-scan tells &nbsp;|&nbsp; <b>Bottom: Cue Mode</b> showing section progress, time budget, must-say bullets (●), optional stories (○), and next-card preview.</sub>
</p>

---

### 3. Unified Cueflow Workspace & AI Script Studio

Stop bouncing between notes apps, teleprompter paste boxes, and settings dialogs. Cueflow brings **Scripts, AI Studio, Rehearsal Stats, and Preferences** into one native unified-toolbar macOS window (`⌘1`–`⌘4`):

- **Spoken-First Script Editor**:
  - **Smart Breath-Line Breaking**: Turns dense written paragraphs into crisp, breath-paced spoken lines in one click (with full `⌘Z` undo).
  - **Match Prompter Width Preview**: Wraps lines in the editor identically to your active prompter window—what you edit is exactly what scrolls beneath your camera.
  - **One-Click Oral Markup & Library Management**: Insert emphasis, stage cues, section cards, and must-say/optional bullets from the toolbar; pin favorites, search instantly, duplicate revisions, and preview estimated read time.

<p align="center">
  <img src="assets/screenshots/workspace-editor.png" alt="Cueflow Unified Workspace and Spoken-First Script Editor" width="100%" />
  <br />
  <sub><b>Unified Workspace · Spoken-First Script Editor</b> — Pinned & searchable script library, breath-line formatter, one-click oral markup pills, AI polish, and card preview.</sub>
</p>

- **AI Script Studio (6 Scenario Playbooks + Document Import)**:
  - Six craft-tuned playbooks—**Short Video, Livestream Opening, Product Pitch, Course / Talk, Podcast Intro, and Interview Intro**—structured around proven hooks, FAB selling points, and STAR stories.
  - Import **`TXT / Markdown / Word / PDF`** reference docs and stream-generate prompter-ready scripts that work in both Voice-Follow and Cue Mode out of the box.
  - **Zero-Secret Gateway**: API keys and prompts live strictly on the cloud gateway; nothing sensitive ships in the app, and your draft inputs are never stored.

<p align="center">
  <img src="assets/screenshots/workspace-studio.png" alt="Cueflow AI Script Studio Playbooks" width="100%" />
  <br />
  <sub><b>AI Script Studio</b> — Pick a scenario playbook, drop in notes or a PDF/Word file, and stream-generate structured spoken scripts ready to prompt.</sub>
</p>

---

### 4. Pro Eye-Contact Optics & Local Rehearsal Analytics

Dial in studio-grade delivery before you hit record, and review your pacing afterwards—all locally on your Mac:

- **Anti-Eye-Scan Narrow Column (`440pt / 640pt / 840pt`)**: Keeps text centered inside a narrow field of view beneath your webcam even inside wide windows so your eyes stay steady on camera.
- **Live Webcam Eye-Line Calibration**: Test-read against a live local mirrored camera preview before recording to fine-tune height and font size (never recorded or saved, and protected from screen capture).
- **Horizontal Mirror Flip**: One-click optical mirroring for physical beam-splitter teleprompter glass and studio camera rigs.
- **Silent Timer & Rehearsal Pace Trends**: Built-in count-up, countdown, and ETA timer with silent visual + haptic alerts (zero microphone bleed), plus local **Swift Charts pace trend graphs**, word count, and completion history.

<table align="center" width="100%">
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/workspace-stats.png" alt="Cueflow Local Rehearsal Stats and Pace Trend Chart" width="100%" />
      <br />
      <sub><b>Local Rehearsal Stats</b> — Swift Charts pace trends, completion badges, and session history</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/workspace-settings.png" alt="Cueflow Visual Preferences and Live Preview" width="100%" />
      <br />
      <sub><b>Visual Preferences Center</b> — Live preview, anti-eye-scan column, mirror flip & eye calibration</sub>
    </td>
  </tr>
</table>

---

## 30-Second Quick Start

1. **Launch & Auto-Adapt**: Install Cueflow and open it from Applications. First launch includes a 3-step onboarding guide and automatically picks Seamless Notch or Floating Window for your display.
2. **Prepare Your Script**: Paste your script, import `TXT / Markdown / Word / PDF`, or generate one in **AI Script Studio**. Hit **Smart Breath-Line Break** and highlight key beats with `**emphasis**`.
3. **Look Into the Lens & Speak**: Press `⌥⌘P` or click **🎙 Voice** in the top capsule—words flow naturally with your voice while staying invisible on screen shares.

> 💡 **Tip — Why didn't my macOS screenshot capture the prompter window?**
> Cueflow enables **Screen-Share Ghost Mode (`⌥⌘H`)** by default to protect your script during meetings, livestreams, and recordings—which also hides the prompter from macOS screenshot tools. Whenever you want to screenshot or demo Cueflow itself, simply press `⌥⌘H` (or click the green shield icon in the menu-bar popover) to temporarily turn Ghost Mode off, then toggle it right back on afterward.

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
- **In-App Auto-Updates**: Powered by Sparkle 2 with Ed25519 signature verification over Cloudflare. Existing users can click **"Check for Updates…"** from the menu-bar popover or Preferences to upgrade in place.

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

## Keyboard Shortcuts & Trackpad Gestures

| Shortcut | Action |
| :---: | :--- |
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

- **Zero Typing Conflicts**: All `⌥⌘` chords work globally in any foreground app without hijacking regular typing.
- **Two-Finger Trackpad Gestures**: Hover the prompter and swipe horizontally to adjust speed (or jump cards in Cue Mode) and vertically to scrub text (or browse card bullets).
- **Hands-Free Presenter Keys**: Bare-key shortcuts (Space, arrows, `1–9` for Bluetooth clickers) are off by default and can be enabled anytime under **Workspace → Preferences → Shortcuts → Hands-Free Keys**.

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
