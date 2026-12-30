<div align="center">

# LucidShot

**An ultra-lightweight, native macOS visual capture, auto-zoom screen recording, OCR, translation, and AI vision workbench — built in pure Swift.**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.10+](https://img.shields.io/badge/Swift-5.10%2B-F05138?logo=swift&logoColor=white)](https://swift.org/)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=0071E3&label=Download%20DMG)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)
[![CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)

**English** | [简体中文](README_CN.md)

<br />

<img src="docs/assets/auto-zoom-demo.gif" alt="LucidShot Auto-Zoom Screen Recording Demo" width="840" />

*Smooth click-clustered auto-zoom, vector cursor tracking, click ripples, and studio backdrop framing — rendered natively in Swift + CoreImage.*

</div>

---

## Visual Tour

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-light.png" alt="Auto-Zoom Recording Studio (Light Frost)" />
      <sub><b>Auto-Zoom Recording Studio — Light Frost</b><br />Live zoom/backdrop re-rendering, SRT timeline & optional TTS voiceover</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-dark.png" alt="Auto-Zoom Recording Studio (Obsidian Dark)" />
      <sub><b>Auto-Zoom Recording Studio — Obsidian Dark</b><br />Adaptive dark theme with zero-latency studio preview</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/beautify-studio.png" alt="Beautify Screenshot Studio" />
      <sub><b>One-Click Beautify Studio (<code>U</code>)</b><br />6 studio backdrops, padding, corner radius, shadow & aspect presets</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/settings-light.png" />
        <img src="docs/assets/settings-light.png" alt="LucidShot Settings & 10-Language Switcher" />
      </picture>
      <sub><b>Settings & 10-Language Live Switcher</b><br />Defaults to English with instant switching (including Arabic RTL)</sub>
    </td>
  </tr>
</table>

---

## Why LucidShot?

Most screenshot utilities either stay minimal or consume hundreds of megabytes of RAM after loading Electron or CoreML frameworks. **LucidShot** is crafted natively with **Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision**, using an isolated transient subprocess (`VisionWorker`) for on-device OCR and barcode detection so the menu bar app stays around **~15 MB idle RAM** while packing a full visual productivity studio.

---

## Features

### 10-Language Native Interface (English Default)
- Defaults to **English** out of the box and supports **instant live switching** without restarting — via **Settings → General → Interface Language** or **Menu Bar → Language**.
- Built-in translations for **10 languages**:
  - `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(with full right-to-left RTL layout support)*

### Precision Capture & Annotation
- **Smart Window & UI Element Snapping (`Tab`)**: Auto-detects visible windows and fine-grained macOS Accessibility UI elements (cards, toolbars, sidebars, image blocks), plus magnetic edge snapping, rectangular/circular selection (`X`), reuse last region (`Q`), delayed capture (`3s` / `5s`), and an 8× pixel magnifier with HEX color copy (`C`).
- **Scrolling Long Screenshot (`W`)**: Capture tall webpages, documents, and chats with automatic vertical stitching.
- **Rich Annotation Engine**: Select/move (`D`), rectangle (`R`), ellipse (`C`), arrow (`V`), freehand brush (`B`), highlighter (`H`), step numbers (`N`), text (`T`), 170+ emojis & custom PNG stickers (`K`), pixel mosaic (`M`), Gaussian blur (`F`), and `⌘Z` undo.
- **One-Click Screenshot Beautify (`U`)**: Studio gradient backdrops, padding, corner radius, drop shadow, macOS traffic-light window chrome, and 5 aspect ratio presets.

### Floating Pin Studio (`P`)
- Pin multiple screenshots on top across all macOS Spaces.
- Scroll to zoom, `Option + Scroll` to adjust opacity, double-click or `Esc` to dismiss.
- Collapse pins into docked edge dots (`M`), enable click-through ghost mode (`X` / global exit `⌥⇧X`), auto-tile pins, and re-annotate directly on pinned images.

### Auto-Zoom Screen Recording (`⌥⇧R` / `Y`) & GIF Recorder (`I`)
- **Screen Studio-style Auto-Zoom MP4 Recording**: Powered by `ScreenCaptureKit` (30 / 60 fps, system audio + macOS 15 microphone), automatic mouse-click clustering, Catmull-Rom smoothed vector cursor, click ripples, zero-letterbox viewport clamping, and post-recording live preview & re-rendering with gradient backdrops.
- **Zero-Dependency GIF Recording (`I`)**: Native ImageIO encoder with static-frame merging to keep file sizes small.
- **Optional Custom HTTP TTS Narration**: Connect any self-hosted local/LAN HTTP TTS service to generate narration audio + UTF-8 `.srt` subtitles and mux them into MP4 with automatic `-18 dB` background audio ducking (see [`docs/TTS_SERVER_API.md`](docs/TTS_SERVER_API.md)).

### Offline Vision, Translation & Multimodal AI
- **Offline Apple Vision OCR & QR/Barcode (`O`)**: Fast multilingual recognition running in an isolated worker process for instant memory reclamation.
- **Smart Table Extraction (`E`)**: Extract structured tables from screenshots and export directly to CSV / Excel.
- **In-Place Image Translation (`L`)**: Adaptive edge-color sampling + WCAG-contrasting overlay text rendered directly back onto the screenshot across 10 target languages (supports free fast mode or multimodal AI translation).
- **Multimodal AI Vision Chat (`A`)**: Streaming multi-turn Q&A with reasoning-chain display (`reasoning_content`) and built-in presets for **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter**, and **offline local Ollama**.

### Local Searchable Gallery & Cloud Archive
- **OCR-Indexed History Gallery**: Local screenshot history with automatic background offline OCR indexing and multi-keyword instant search.
- **One-Click Google Drive Sync (`G`)**: Auto-detects mounted Google Drive for Desktop folders (`LucidShot Captures/YYYY-MM/`), with optional monthly sub-folders and AI semantic filename generation.

---

## Keyboard Shortcuts

### Global Shortcuts
| Action | Default Shortcut |
| :--- | :--- |
| Start Smart Capture | `⌥ A` *(customizable in Settings)* |
| Auto-Zoom Screen Recording | `⌥ ⇧ R` |
| Exit Click-Through Ghost Mode *(active only when ghost pins exist)* | `⌥ ⇧ X` |

### Inside Capture Overlay
| Context | Key | Action |
| :--- | :---: | :--- |
| **Anytime** | `Tab` | Switch Window / UI Element / Freeform snap mode |
| **Anytime** | `X` | Toggle Rectangle / Circle selection |
| **Before Selection** | `Q` | Reuse last capture region |
| **Before Selection** | `C` | Copy cursor HEX color |
| **After Selection** | `P` / `U` / `W` | Pin / Beautify / Scrolling Capture |
| **After Selection** | `I` / `Y` | Record GIF / Auto-Zoom Screen Recording (MP4) |
| **After Selection** | `O` / `E` / `L` / `A` | OCR / Extract Table / Translate / AI Vision Chat |
| **After Selection** | `G` / `S` / `↩` | Save to Google Drive / Save Locally / Copy to Clipboard |
| **Annotation Tools** | `D` `R` `C` `V` `B` `H` `N` `T` `K` `M` `F` | Select · Rect · Ellipse · Arrow · Brush · Highlighter · Step · Text · Sticker · Mosaic · Blur |

---

## Download & Install

### Option 1: Download Prebuilt `.dmg` (Recommended)

1. Grab the latest **`LucidShot-<version>.dmg`** from [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) *(built for macOS 14+ Apple Silicon)*.
2. Open the DMG and drag **`LucidShot.app`** into **`Applications`**.
3. Because community open-source builds are ad-hoc signed without a paid Apple Developer notarization certificate, clear the quarantine attribute once before first launch:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Launch **LucidShot** from Applications!

### Option 2: Build from Source

#### Requirements
- **macOS 14.0 (Sonoma)** or later
- **Swift 5.10+** (Xcode 16+ or macOS Command Line Tools)
- Optional: `brew install ffmpeg` (only required if using custom HTTP TTS narration muxing or video audio/stream tests)

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot

# Build LucidShot.app in ./build/
bash scripts/build_app.sh
open build/LucidShot.app

# Or install directly to /Applications/LucidShot.app
bash scripts/build_app.sh --install

# Or build a portable .dmg in ./dist/
bash scripts/build_app.sh --dmg
```

> **Tip (Persistent macOS Permissions):** macOS binds Screen Recording permissions to the app's code signature. To keep permissions across rebuilds, create a local self-signed Code Signing certificate in Keychain Access and build with:
> ```bash
> LUCIDSHOT_SIGN_IDENTITY="Your Local Dev Cert" bash scripts/build_app.sh --install
> ```

### Run Tests

```bash
swift test
```

---

## First-Launch Permissions

Open **System Settings → Privacy & Security** and grant:
1. **Screen & System Audio Recording** *(Required)* — for Retina screen capture, scrolling capture, GIF, and MP4 recording.
2. **Accessibility** *(Recommended)* — unlocks fine-grained UI element snapping.
3. **Microphone** *(Optional)* — only needed if recording voiceover on macOS 15+.

---

## Architecture Overview

```text
LucidShot/
├── Package.swift                        # Pure SwiftPM manifest (LucidShotCore + LucidShot + LucidShotTests)
├── Resources/Info.plist                 # Isolated bundle config (io.github.congxiao9399.LucidShot)
├── .github/workflows/
│   ├── ci.yml                           # macOS 15 build, 16-test suite, bundle verify & showcase renderer
│   └── release.yml                      # Automated tag-triggered macOS DMG build & GitHub Release
├── scripts/
│   ├── build_app.sh                     # Release build, icon generation, locales bundle, codesign & DMG
│   └── generate_icon.swift              # Programmatic CoreGraphics macOS AppIcon generator
├── Sources/
│   ├── LucidShotCore/                   # Pure, AppKit-free testable core library
│   │   ├── Localization.swift           # 10-language crash-proof runtime i18n engine (RTL-aware)
│   │   ├── Resources/Locales/           # en, zh-Hans, zh-Hant, ja, ko, es, fr, it, de, ar JSON catalogs
│   │   ├── AppSettingsCore.swift        # Settings, language & 0600 credentials persistence
│   │   ├── BeautifyCore.swift           # Studio gradient backdrop & ratio renderer
│   │   ├── CaptureShortcutCatalog.swift # Conflict-checked 25-key shortcut registry
│   │   ├── HistoryQueryCore.swift       # Multi-token OCR history search & index codec
│   │   ├── HotKeyCore.swift             # Carbon hotkey formatter & action definitions
│   │   ├── RecordingModels.swift        # Recording metadata & SRT cue models
│   │   ├── ScreenRecordingCompositor.swift # H.264 + AAC 48kHz auto-zoom video compositor
│   │   ├── TTSNarrationClient.swift     # Optional HTTP TTS narration & ffmpeg mux client
│   │   └── ZoomTrajectoryEngine.swift   # Click clustering, Catmull-Rom smoothing & viewport clamping
│   └── LucidShot/                       # Native AppKit & SwiftUI macOS menu bar application
│       ├── App/                         # Entry point (worker mode routing) & Menu Bar AppDelegate
│       ├── Models/                      # Observable SwiftUI settings bridge
│       ├── Services/                    # ScreenCaptureKit, VisionWorker, OCR, AI, Translate, Drive, History
│       ├── Theme/                       # Adaptive Light Frost / Obsidian Dark design tokens & RTL container
│       └── UI/                          # Capture overlay, Pin manager, Beautify, Recording studio, Settings
├── Tests/LucidShotTests/                # Swift Testing regression, localization & edge-case test suites
└── docs/
    ├── assets/                          # Real macOS screenshots & animated Auto-Zoom demo GIF
    └── TTS_SERVER_API.md                # Open HTTP specification for custom TTS narration servers
```

---

## Data & Privacy

- All screenshots, OCR indices, GIFs, recordings, custom stickers, and API credentials (`0600` file permissions) are stored **locally** under `~/Library/Application Support/LucidShot/`.
- Offline OCR, QR/barcode detection, beautification, pinning, GIF recording, and auto-zoom screen recording require **zero internet access**.
- Network requests are sent **only** when you explicitly invoke AI Vision chat, online translation, or an optional self-hosted TTS endpoint.

---

## License

Released under the [MIT License](LICENSE).
