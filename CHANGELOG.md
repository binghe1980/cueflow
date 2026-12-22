# Changelog

All notable changes to Cueflow are documented here.
This project adheres to [Semantic Versioning](https://semver.org/).

## v1.3.0 — 2026-12-22

All-Mac floating window overhaul, faster & smarter voice-follow with oral markup, unified Cueflow Workspace, webcam eye-line calibration, and Cloudflare auto-updates.

### Added

- **Hardware-Adaptive Dual Form Factors** — automatically detects notched MacBooks vs. non-notch displays (Mac mini, Mac Studio, iMac, external monitors), defaulting to a free-dragging camera-zone Floating Window on non-notch screens with magnetic top-edge snapping (Top Center / Left / Right) on release and 4 backdrop opacity presets (`100% / 88% / 72% / 55%`).
- **Oral Script Markup (`**emphasis**` & `【stage cues】`)** — highlights `**key words**` in warm amber-gold and renders `【pause / smile / slide】` stage reminders in soft cyan while automatically skipping stage cues during speech alignment.
- **Click-Any-Line Voice Seek** — click any sentence directly inside the prompter window to seek the voice-follow cursor immediately during retakes.
- **Eye-Contact Optics & Studio Rig Support** — added narrow anti-eye-scan reading column presets (`440pt / 640pt / 840pt`), a live local **Webcam Eye-Line Calibration** preview (never recorded, screen-share-safe), and **Horizontal Mirror Flip** for optical beam-splitter teleprompter glass.
- **Unified Cueflow Workspace & Spoken Editor** — consolidated Scripts, AI Script Studio, Rehearsal Stats (with `Swift Charts` recent pace trend), and Preferences into one native toolbar window; added **Smart Breath-Line Breaking** (`智能口播断句`), WYSIWYG prompter-width wrapping, script search/pin/duplicate, and Launch at Login.
- **Control-Center Menu Bar Popover & Welcome Guide** — left-click card popover for instant mode/display/script control (right-click preserves classic menu), live listening status icon, and a 3-step onboarding guide.
- **Cloudflare Auto-Update Pipeline** — migrated Sparkle Ed25519 update feed to Cloudflare Pages (`https://cueflow.flowlab.im/updates/appcast.xml`) and installer hosting to Cloudflare R2, with quiet post-launch update checks, persistent update banners, and manual Check for Updates entry points.

### Improved

- **Voice-Follow Responsiveness & Accuracy** — fixed global-ambiguous short-circuit freezes on repeated phrases, added spoken percentage/ordinal/4-digit-year/unit tokenization and fuzzy phonetic matching, tuned rolling WhisperKit windowing (`5.5s` window / `220ms` step) with warm cached instances, and added a `180ms` acoustic VAD breath brake.
- **Brand & Privacy Prompts** — unified product branding to **Cueflow** across app bundles, menus, and docs, and streamlined localized macOS TCC permission descriptions.

## v1.2.1 — 2026-09-10

Privacy maintenance release. Application behavior, service endpoints and
recognition settings are unchanged.

- Remove internal backend sources and operational notes from public history.
- Replace personal contact details in build documentation with generic examples.
- Map build-machine paths to neutral paths in distributable binaries.
- Retire older GitHub installer downloads; use this notarized maintenance build.

## v1.2.0 — 2026-09-08

AI Script Studio and voice-follow improvements.

### Added

- **AI Script Studio (模板生成)** — pick one of six scenario templates (short
  video, livestream opening, product pitch, course/knowledge, podcast opening,
  interview intro), fill a few key fields, and stream-generate a prompter-ready
  script. Each template encodes its craft: hooks & retention beats for short
  video, FAB selling points and ad-law-safe wording for product pitches, STAR
  stories with follow-up drills for interviews, and more.
- Generated scripts follow the CueFlow Markdown convention (`##` sections with
  time budgets, `>` reminders), so one draft works across auto-scroll,
  voice-follow, and cue mode out of the box.
- **Import a document as material** — feed TXT / Markdown / Word / PDF content
  into the generation form via the existing import pipeline.
- Entry points: menu bar → "Generate from Template…", the scripts submenu, and
  the ✨ button in the Script Editor sidebar.

### Voice follow

- Keep upcoming lines visible using actual wrapped-text layout, with smoother
  follow motion and protection against unintended backwards movement.
- Improve recognition of deliberate jumps, nearby continuation and Chinese
  quantities such as `1万` / `一万`, preserving the original script display.
- Prevent a misrecognized Chinese sentence ending from advancing into the next
  paragraph through overly broad phonetic matching.
- Update the experimental local Whisper path to bounded audio windows and
  completed, time-aligned results; cancel stale results on stop or restart.
- Default recognition selection is unchanged. Local Whisper remains experimental:
  jump following improved in a short synthetic-audio comparison, but initial
  acquisition was slower. Responsiveness still varies with speech and system
  recognition; this release does not promise immediate tracking in every case.

### Privacy & security

- The language-model API key and all prompt templates live only on a Cloudflare
  Workers gateway — nothing sensitive ships in the app. Requests are rate-limited
  per anonymous device ID and IP with a global daily circuit breaker. Your field
  content is forwarded to generate the script and never stored; the app explains this in its privacy information.

## v1.1.0 — 2026-06-27

Experience upgrade: a visual settings center, timing & rehearsal stats, trackpad
gestures, and a single-line mini prompter in the notch.

### Added

- **Visual settings center** — a categorized sidebar with grouped cards, a live
  appearance preview, and selectable motion styles (Standard / Brisk / Minimal,
  honoring the system "Reduce Motion" setting).
- **Timer** — an in-overlay timer with count-up, count-down (to a target), and
  estimated-remaining modes. The target alert is visual + haptic only (no sound),
  so it is safe while recording.
- **Rehearsal stats** — a menu-bar "Rehearsal Stats" window recording each
  session's duration, word count, average pace, and completion. Stored locally;
  never uploaded. A per-session summary card shows after finishing (toggleable).
- **Trackpad gesture paging** — hover the overlay and use two fingers: normal
  mode swipes change speed (horizontal) and scroll (vertical); cue mode swipes
  change outline point (horizontal) and browse materials (vertical). Toggleable.
- **Mini prompter in the notch** — collapse the notch to one line showing the
  current sentence, auto-advancing by speed, with long sentences panning
  horizontally.

### Fixed

- The app no longer captures bare keys (Space / arrows / number keys) globally by
  default, which previously could block typing in other apps while CueFlow was
  open. These presenting-oriented keys now live behind a **"hands-free keys"**
  toggle (off by default) in Settings → Shortcuts. The `⌥⌘` chords are unaffected.
- The timer "time's up" indicator is now translucent so it no longer obscures the
  scrolling text behind it.

### Notes

- Signed with an Apple Developer ID and notarized by Apple. Existing v1.0.1 users
  receive this update automatically via Sparkle.

## v1.0.1 — 2026-06-25

✨ **Adds in-app auto-update.**

- **In-app updates via Sparkle** — CueFlow now checks for new versions and can
  install them in place. A **"Check for Updates…"** item is in the menu-bar menu,
  and scheduled background checks are on by default. Updates are EdDSA-signed and
  served over HTTPS.
- Signed with an Apple Developer ID and notarized by Apple (same as v1.0.0).
- No feature changes otherwise — this is the baseline that enables automatic
  updates going forward (versions released after it will update automatically).

## v1.0.0 — 2026-06-21

🎉 **First public release of CueFlow (随读).**

CueFlow is a notch-adjacent macOS teleprompter, built on the open-source
[NotchPrompt](https://github.com/saif0200/notchprompt) (MIT) and extended with a
voice-follow engine, a cue (off-script) mode, and a rebuilt script library.

### Added

- **Voice-follow auto-scroll** — on-device speech recognition scrolls the prompt
  to where you are actually reading. Supports Chinese, English, and mixed zh+en
  (the latter via bundled offline WhisperKit). Includes fuzzy/phonetic alignment,
  pixel-smooth scrolling, and an adjustable notch-follow height.
- **Cue mode (随讲)** — outline-driven, off-script presenting: attach data,
  examples, quotes, and reminders to each outline point and jump between them
  with hotkeys (`1–9`, `⌥⌘.` / `⌥⌘,`).
- **Rebuilt script library** — one document, multiple reading modes; manage and
  switch between scripts (`⌥⌘]` / `⌥⌘[`), import/export plain text.
- **Bilingual UI** — Simplified Chinese and English, switchable at runtime.
- **Screen-share privacy mode** (`⌥⌘H`) — hide the prompter from your audience
  while recording or sharing (best-effort, app-dependent).
- **Draggable floating overlay** with independent position and size.
- **Bundled offline speech model** so voice-follow works with no internet.

### Carried over from NotchPrompt

- Auto-scroll with adjustable speed/font/width/height and optional countdown.
- Global hotkeys via Carbon system hotkeys (reliable across apps).
- Multi-display handling with sensible defaults and fallback.

### Notes

- This build is **signed with an Apple Developer ID and notarized by Apple**, so
  it opens with a normal double-click (no Gatekeeper prompt).
- Requires **macOS 14.0+**. The WhisperKit mixed-language mode is best on
  Apple Silicon.
