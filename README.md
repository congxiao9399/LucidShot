<div align="center">

# LucidShot

**An ultra-lightweight, native macOS visual capture, auto-zoom screen recording, OCR, translation, and AI vision workbench — built in pure Swift.**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.10+](https://img.shields.io/badge/Swift-5.10%2B-F05138?logo=swift&logoColor=white)](https://swift.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)
[![CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)

**English** | [简体中文](README_CN.md)

</div>

---

## Why LucidShot?

Most screenshot utilities either stay minimal or consume hundreds of megabytes of RAM after loading Electron or CoreML frameworks. **LucidShot** is crafted natively with **Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision**, using an isolated transient subprocess (`VisionWorker`) for on-device OCR and barcode detection so the menu bar app stays around **~15 MB idle RAM** while packing a full visual productivity studio.

---

## Features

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
- **Offline Apple Vision OCR & QR/Barcode (`O`)**: Fast multilingual recognition (`zh-Hans`, `zh-Hant`, `en-US`, `ja-JP`, `ko-KR`) running in an isolated worker process for instant memory reclamation.
- **Smart Table Extraction (`E`)**: Extract structured tables from screenshots and export directly to CSV / Excel.
- **In-Place Image Translation (`L`)**: Adaptive edge-color sampling + WCAG-contrasting overlay text rendered directly back onto the screenshot (supports free fast mode or multimodal AI translation).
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

## Build & Install

### Requirements
- **macOS 14.0 (Sonoma)** or later
- **Swift 5.10+** (Xcode 16+ or macOS Command Line Tools)
- Optional: `brew install ffmpeg` (only required if using custom HTTP TTS narration muxing or video audio/stream tests)

### Build from Source

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot

# Build LucidShot.app in ./build/
bash scripts/build_app.sh
open build/LucidShot.app
```

### Install to `/Applications` or Package a `.dmg`

```bash
# Install directly to /Applications/LucidShot.app
bash scripts/build_app.sh --install

# Package portable DMG in ./dist/
bash scripts/build_app.sh --dmg

# Both
bash scripts/build_app.sh --all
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
├── scripts/
│   ├── build_app.sh                     # Release build, icon generation, codesign, DMG & /Applications install
│   └── generate_icon.swift              # Programmatic CoreGraphics macOS AppIcon generator
├── Sources/
│   ├── LucidShotCore/                   # Pure, AppKit-free testable core library
│   │   ├── AppSettingsCore.swift        # Settings & 0600 credentials persistence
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
│       ├── Theme/                       # Adaptive Light Frost / Obsidian Dark design tokens
│       └── UI/                          # Capture overlay, Pin manager, Beautify, Recording studio, Settings
├── Tests/LucidShotTests/                # Swift Testing regression & edge-case test suites
└── docs/TTS_SERVER_API.md               # Open HTTP specification for custom TTS narration servers
```

---

## Data & Privacy

- All screenshots, OCR indices, GIFs, recordings, custom stickers, and API credentials (`0600` file permissions) are stored **locally** under `~/Library/Application Support/LucidShot/`.
- Offline OCR, QR/barcode detection, beautification, pinning, GIF recording, and auto-zoom screen recording require **zero internet access**.
- Network requests are sent **only** when you explicitly invoke AI Vision chat, online translation, or an optional self-hosted TTS endpoint.

---

## License

Released under the [MIT License](LICENSE).
