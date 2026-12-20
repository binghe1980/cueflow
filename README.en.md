<div align="center">

<img src="assets/icon.png?v=20260622" alt="CueFlow" width="120" />

# CueFlow · 随读

**A Mac teleprompter that hugs the notch — and *listens* as you read, scrolling to follow you**

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/version-v1.2.1-3b82f6.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/macOS-14%2B-111827.svg?logo=apple&logoColor=white)](#requirements)
[![Chip](https://img.shields.io/badge/Apple%20Silicon-supported-f59e0b.svg)](#requirements)
[![Website](https://img.shields.io/badge/Website-cueflow.flowlab.im-16a34a.svg)](https://cueflow.flowlab.im/)

**Official site · [cueflow.flowlab.im](https://cueflow.flowlab.im/)** &nbsp;|&nbsp; [简体中文](README.md) &nbsp;·&nbsp; **English**

</div>

---

> CueFlow (Chinese name **随读**, "read-along") is a menu-bar macOS teleprompter. It places the prompt right next to your camera/notch so you can **look at the lens** while reading — and it can use on-device speech recognition to **scroll exactly to where you are reading**, instead of guessing a constant speed.

## Features

### Prompting & reading

- **Notch-adjacent prompting** — the overlay sits near the camera, so your eyes barely leave the lens.
- **Three reading modes**
  - **Auto-scroll** — constant speed with adjustable speed / font size / width / height / countdown.
  - **Voice-follow** — on-device speech recognition scrolls to where you are reading; supports Chinese, English, and mixed zh+en.
  - **Cue mode (outline cards)** — for speaking off-script: attach data, examples, quotes, and reminders to each outline point and hop between them with hotkeys.
- **Mini prompter in the notch** (v1.1) — collapse the notch to a single line that shows the **current sentence**, auto-advancing by speed, with long sentences panning horizontally. A quick glance is enough — far less "reading off a prompter".
- **AI Script Studio** (v1.2) — six scenario templates: short video, livestream opening, product pitch, course/knowledge, podcast opening, and interview intro. Pick a scenario, fill a few key fields, and a cloud LLM stream-generates a prompter-ready structured script following each craft's playbook (3-second hooks, FAB selling points, STAR stories…). Import TXT / Word / PDF documents as material. The API key and prompts live only on the cloud gateway — nothing sensitive ships in the app; your content is used to generate and never stored.

### Control & efficiency

- **Trackpad gestures** (v1.1) — hover the overlay and use two fingers: in normal mode swipe sideways to change speed, vertically to scroll; in cue mode swipe sideways to change outline point, vertically to browse materials.
- **Timer & rehearsal stats** (v1.1) — a built-in timer (count up / count down / estimated remaining) plus a menu-bar "Rehearsal Stats" view that records each session's duration, word count, average pace, and completion — all stored locally, never uploaded.
- **Global hotkeys** — start/pause, change speed, and jump without switching windows.

### Interface & privacy

- **Visual settings center** (v1.1) — a categorized sidebar with grouped cards, a live appearance preview, and selectable motion styles.
- **Screen-share privacy** — hide the prompter from your audience while recording or sharing your screen (best-effort, app-dependent).
- **Draggable floating window** — place and size the prompt wherever you like.
- **Bilingual UI (中/EN)**, lives quietly in the menu bar.

## Screenshots

> Screenshots coming soon — try it out and share your setup in an Issue.

<!-- Drop 1–2 real screenshots or a demo GIF here, e.g.:
![CueFlow overlay](assets/screenshot-main.png)
![Voice-follow demo](assets/voice-follow.gif)
-->

## Requirements

- **macOS 14.0 (Sonoma) or later**
- The published installer targets **Apple Silicon**; it does not include an Intel binary.
- **Voice-follow**:
  - "Chinese / English" mode uses the built-in macOS speech recognizer (subject to recognition availability on your system);
  - "Mixed zh+en (WhisperKit)" runs fully on-device and is **recommended on Apple Silicon** for best speed and accuracy.

## Download & Install

1. Open the [Releases page](https://github.com/binghe1980/cueflow/releases) and download the latest `CueFlow-v1.2.1-macos.dmg`.
2. Open the DMG and drag **CueFlow** into your **Applications** folder.
3. Launch CueFlow from Launchpad/Applications — its icon appears in the menu bar.

> The download is ~135 MB because the offline speech model is bundled, so the **WhisperKit local mixed-language mode works offline**. Apple recognition may require a network connection depending on system availability.
>
> Released builds support **in-app auto-update**: when a new version is available, CueFlow offers to upgrade in one click.

### First launch

CueFlow is **signed with an Apple Developer ID** and **notarized by Apple**, so it **opens with a normal double-click** — no "unidentified developer" or "damaged" prompts.

> Want to confirm the download is intact? Compare the SHA-256 listed on each Release page.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌥⌘P` | Start / Pause scrolling |
| `⌥⌘R` | Reset to top |
| `⌥⌘J` | Jump back 5 seconds |
| `⌥⌘O` | Show / Hide the prompter window |
| `⌥⌘H` | Toggle screen-share privacy mode |
| `⌥⌘=` / `⌥⌘-` | Speed up / down |
| `⌥⌘G` | Enter / Exit cue mode |
| `⌥⌘.` / `⌥⌘,` | Cue mode: next / previous outline point |
| `⌥⌘L` | Cue mode: outline overview / return |
| `⌥⌘]` / `⌥⌘[` | Switch to next / previous script |

> The `⌥⌘` chords above always work and never interfere with typing in other apps.
>
> Bare-key controls (Space, arrows, number keys `1–9` for pause / speed / jumping) are part of the presenting-oriented **hands-free keys**, which are **off by default**. Enable them in **Settings → Shortcuts** when needed. Once on, those keys are captured globally, so use them only while recording / presenting.

## Privacy

CueFlow keeps your reading on your own machine as much as possible:

- **WhisperKit mixed zh+en mode is 100% on-device offline** — audio never leaves your Mac.
- **Chinese / English mode** prefers the **on-device** macOS recognizer; if your Mac lacks on-device recognition for the selected language, macOS may **fall back to Apple's speech servers** (the UI shows "cloud" in that case), governed by **Apple's speech & privacy policy**.
- **Rehearsal stats** and other usage data are stored locally and never uploaded.
- **CueFlow itself never uploads, stores, or forwards your audio, and contains no third-party analytics, tracking, or ad SDKs.**
- The app's network entitlement is used only to download the speech model from Hugging Face on demand when no bundled model is present (release builds already include the model, so this normally isn't needed), to check for software updates, and to generate or refine scripts when you use AI Script Studio.

## Build from Source

```bash
git clone https://github.com/binghe1980/cueflow.git
cd cueflow

# Fetch the offline speech model (~144MB, not stored in Git)
./scripts/fetch_whisper_model.sh base

# Open in Xcode
open notchprompt.xcodeproj
```

Build a local DMG from the command line (ad-hoc signed, for your own testing):

```bash
./scripts/build_release_zip.sh v1.2.1
# Output: dist/CueFlow-v1.2.1-macos.dmg
```

The official release is built with Developer ID signing + Apple notarization (requires a certificate and notary credentials):

```bash
./scripts/sign_notarize_release.sh v1.2.1
```

## Verify the file (optional)

After downloading, check the SHA-256 to confirm the file is intact and untampered:

```bash
shasum -a 256 ~/Downloads/CueFlow-v1.2.1-macos.dmg
```

> Each Release lists the official SHA-256 — if it matches, you're good to install.

## Credits & License

CueFlow is built on top of these open-source projects — thank you:

- **[NotchPrompt](https://github.com/saif0200/notchprompt)** by Saif — the base project, MIT.
- **[WhisperKit](https://github.com/argmaxinc/WhisperKit)** by Argmax — on-device speech recognition, MIT.
- **[swift-transformers](https://github.com/huggingface/swift-transformers)** by Hugging Face — Apache-2.0.
- **[swift-argument-parser](https://github.com/apple/swift-argument-parser)** by Apple — Apache-2.0.
- **[Whisper](https://github.com/openai/whisper)** by OpenAI — the bundled offline model, MIT.

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the full third-party license list.

Original work is licensed under [MITNC-1.0](./LICENSE), which permits use, modification, distribution and commercial use subject to its terms. Third-party materials retain their own licenses.

Anthropic, PBC, its affiliates and those acting on their behalf receive no rights, including for scraping, retention, training or evaluation. Independent users may still choose Claude, Claude Code or other tools for their own permitted uses.

---

<div align="center">
<sub>CueFlow · 随读 — v1.2.1 · Built for creators</sub>
</div>

## Public source scope

This repository distributes the macOS client. The hosted AI backend, server prompts and operational configuration are maintained separately. Released apps continue to use the same service.
