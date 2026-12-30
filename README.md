<div align="center">

# LucidShot

**Ultra-lightweight native macOS & Windows screenshot, auto-zoom screen recording, offline OCR, in-place translation, and AI vision workbench — built in pure Swift & .NET 8 (zero Electron).**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)

🌐 **English** · [简体中文](README_CN.md) · [繁體中文](docs/i18n/README_zh-TW.md) · [日本語](docs/i18n/README_ja.md) · [한국어](docs/i18n/README_ko.md) · [Español](docs/i18n/README_es.md) · [Français](docs/i18n/README_fr.md) · [Italiano](docs/i18n/README_it.md) · [Deutsch](docs/i18n/README_de.md) · [العربية](docs/i18n/README_ar.md)

🔗 [**Official Website**](https://congxiao9399.github.io/LucidShot/) · [**Download macOS & Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Watch Full HD Demo Video (MP4)**](docs/assets/lucidshot-showcase.mp4)

<br />

<img src="docs/assets/lucidshot-showcase.gif" alt="LucidShot Full-Feature Product Tour — Capture, Annotate, Beautify, Auto-Zoom Recording, OCR, Table, Translate, AI Vision & 10 Languages" width="880" />

*Full-feature walkthrough: Smart Capture & 11 Annotation Tools → One-Click Beautify Studio → Auto-Zoom Screen Recording → Offline OCR & Table Extraction → Image Translation & AI Vision Chat → 10-Language Live Switcher (macOS & Windows).*

</div>

---

## Why LucidShot?

Most capture tools force a painful trade-off: either pay $80+/year across separate apps (CleanShot X + Screen Studio + Snipaste + OCR tool), or settle for bloated Electron wrappers eating 400+ MB RAM.

**LucidShot** is 100% free, MIT open-source, and built natively on both desktop platforms:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: Transient `VisionWorker` subprocess reclaims ML/GPU memory immediately — staying around **~15 MB idle RAM**.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)**: Zero Electron overhead, native multi-monitor HiDPI capture, system tray, global hotkeys, portable `.zip` & `Setup.exe` installer.

### How LucidShot Compares

| Feature | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Platform** | **macOS & Windows** | macOS only | macOS only | macOS & Win | Windows only |
| **Price & License** | **Free · MIT OSS** | Paid | Paid | Freemium | Free · GPL |
| **Smart Snap + 11 Annotations + Magnifier** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Floating Pin + Click-Through Ghost Mode** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **One-Click Studio Beautify (6 Backdrops)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Auto-Zoom Click-Tracking Screen Recording** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **Offline OCR + Smart Table to CSV/Excel** | ✅ | OCR only | ❌ | ❌ | Plugin |
| **In-Place Image Translation + AI Vision Chat** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10-Language Live UI (incl. Arabic RTL)** | ✅ | English | English | Multi | Multi |

---

## Complete Feature Gallery

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-capture-overlay.png" alt="Smart Capture Overlay, Annotations & 8x Magnifier" />
      <sub><b>1. Precision Capture & 11 Annotation Tools (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Window/UI snapping, 8× magnifier + HEX copy, arrows, steps ①②, highlight, blur & stickers</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/beautify-studio.png" alt="One-Click Beautify Studio" />
      <sub><b>2. One-Click Beautify Studio (<code>U</code>)</b><br />6 studio backdrops, padding, corner radius, drop shadow & 5 aspect presets</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-light.png" alt="Auto-Zoom Screen Recording Studio (Light)" />
      <sub><b>3. Auto-Zoom Recording Studio — Light (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Click-clustered zoom, smoothed cursor, click ripples, SRT timeline & optional TTS</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-dark.png" alt="Auto-Zoom Screen Recording Studio (Dark)" />
      <sub><b>4. Auto-Zoom Recording Studio — Obsidian Dark</b><br />Adaptive dark theme with lossless backdrop & zoom re-rendering</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-ocr.png" alt="Offline OCR & QR Recognition" />
      <sub><b>5. Offline OCR & QR/Barcode Scanner (<code>O</code>)</b><br />Instant multilingual text extraction & QR payload links</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-table.png" alt="Smart Table Extraction" />
      <sub><b>6. Smart Table Extraction (<code>E</code>)</b><br />Reconstruct screenshot tables and copy TSV / Markdown or export Excel CSV</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-translate.png" alt="Image Translation" />
      <sub><b>7. In-Place & Bilingual Image Translation (<code>L</code>)</b><br />Translate screenshots across 10 languages with fast no-key mode or AI Vision</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-ai-vision.png" alt="Multimodal AI Vision Chat" />
      <sub><b>8. Multimodal AI Vision Chat (<code>A</code>)</b><br />Streaming Q&A with reasoning trace — DeepSeek, Gemini, OpenAI, OpenRouter & Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/settings-light.png" />
        <img src="docs/assets/settings-light.png" alt="macOS Settings & 10-Language Switcher" />
      </picture>
      <sub><b>9. macOS Settings & 10-Language Live Switcher</b><br />Defaults to English · switches live without restart (including Arabic RTL)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/windows-settings-light.png" />
        <img src="docs/assets/windows-settings-light.png" alt="Windows Native WPF Edition" />
      </picture>
      <sub><b>10. Native Windows 10/11 Edition (.NET 8 WPF)</b><br />Zero Electron · System Tray, global hotkeys & full 10-language parity</sub>
    </td>
  </tr>
</table>

---

## Core Capabilities

### 10-Language Native Interface (English Default)
- Launches in **English** by default and switches live without restart via **Settings → General → Interface Language** or **Menu Bar / System Tray → Language**.
- Built-in parity across **10 languages**:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(full Right-to-Left RTL layout)*

### Precision Capture, Annotations & Floating Pins
- **Smart Snapping (`Tab`)**: Auto-detects windows and macOS Accessibility UI elements; supports Rectangle/Circle (`X`), Reuse Last Region (`Q`), `3s` / `5s` Delay, Scrolling Long Screenshot (`W`, macOS), and 8× Pixel Magnifier + HEX copy (`C`).
- **11 Annotation Tools**: Select (`D`), Rectangle (`R`), Ellipse (`C`), Arrow (`V`), Brush (`B`), Highlighter (`H`), Step Numbers (`N`), Text (`T`), 170+ Emojis & Custom Stickers (`K`), Mosaic (`M`), Blur (`F`), and Undo (`⌘Z` / `Ctrl+Z`).
- **Floating Pin Studio (`P`)**: Always-on-top pinned captures with scroll-to-zoom, `Option/Alt + Scroll` opacity, edge-docking (`M`), and Click-Through Ghost Mode (`X` / global exit `⌥⇧X` or `Alt+Shift+X`).

### Auto-Zoom Screen Recording (`⌥⇧R` / `Alt+Shift+R`) & GIF Recorder (`I`)
- **Click-Tracking Auto-Zoom**: Smooth click clustering, Catmull-Rom cursor smoothing, click ripples, zero-letterbox clamping, studio backdrops, and live post-recording re-rendering.
- **Optional Custom HTTP TTS Narration**: Connect any self-hosted HTTP TTS server to generate voiceover + UTF-8 `.srt` subtitles with `-18 dB` background audio ducking ([`docs/TTS_SERVER_API.md`](docs/TTS_SERVER_API.md)).

### Offline Vision, Translation, AI Chat & Cloud Archive
- **Offline OCR (`O`) & Smart Table (`E`)**: Extract text, QR codes, and structured TSV/CSV/Markdown tables.
- **Image Translation (`L`) & AI Vision Chat (`A`)**: Free fast translation plus built-in presets for **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter**, and **offline local Ollama**.
- **Searchable History & Google Drive Sync (`G`)**: Local OCR-indexed screenshot history and automatic Google Drive for Desktop monthly archiving (`LucidShot Captures/YYYY-MM/`).

---

## Download & Install

### macOS (macOS 14+ Apple Silicon)
1. Download **`LucidShot-<version>.dmg`** from [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest).
2. Drag **`LucidShot.app`** into **`Applications`**.
3. Because open-source community builds use ad-hoc signing without a paid Apple notarization certificate, run once before first launch:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Launch **LucidShot** and grant **Screen & System Audio Recording** (and optionally **Accessibility**) in **System Settings → Privacy & Security**.

### Windows (Windows 10/11 x64)
- **Installer (Recommended)**: Download **`LucidShot-<version>-win-x64-Setup.exe`** from [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) and run the wizard *(no separate .NET runtime needed)*.
- **Portable**: Download **`LucidShot-<version>-win-x64-portable.zip`**, unzip anywhere, and run **`LucidShot.exe`**.
- **Optional FFmpeg (for MP4/GIF export)** & **Tesseract (offline OCR)**:
  ```powershell
  winget install Gyan.FFmpeg
  ```

### Build from Source

<details>
<summary><b>Build macOS from Source (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # or --dmg
swift test
```
</details>

<details>
<summary><b>Build Windows from Source (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## Keyboard Shortcuts

| Action | macOS | Windows |
| :--- | :---: | :---: |
| Start Smart Capture | `⌥ A` | `Alt + A` |
| Auto-Zoom Screen Recording | `⌥ ⇧ R` | `Alt + Shift + R` |
| Exit Click-Through Ghost Pins | `⌥ ⇧ X` | `Alt + Shift + X` |
| Toggle Window Snap / Freeform | `Tab` | `Tab` |
| Reuse Last Region / Copy HEX Color *(before lock)* | `Q` / `C` | `Q` / `C` |
| Pin / Beautify / GIF / MP4 Recording | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / Table / Translate / AI Vision Chat | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Save Drive / Save Local / Copy to Clipboard | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Data & Privacy

- All screenshots, history indices, recordings, and API credentials are stored **100% locally** (`~/Library/Application Support/LucidShot/` on macOS, `%APPDATA%\LucidShot\` on Windows).
- Offline capture, annotation, beautify, pinning, GIF/MP4 recording, and offline OCR require **zero internet access**.
- Network calls occur **only** when you explicitly trigger AI Vision chat, online translation, or an optional self-hosted TTS endpoint.

---

## Support & Contributing

If LucidShot saves you time or replaces paid utilities in your workflow, please consider giving it a ⭐ **Star** on GitHub and sharing it with friends!

- 💬 Questions & Ideas: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Bug Reports & Features: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Contributing Guide: [`CONTRIBUTING.md`](CONTRIBUTING.md)

## License

Released under the [MIT License](LICENSE).
