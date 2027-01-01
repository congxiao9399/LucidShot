# Changelog

All notable changes to **LucidShot** are documented here.

## [v1.3.1] - 2027-01-01
### Security, Reliability & Cross-Platform Parity
- **Encrypted API Credentials at Rest (macOS & Windows)**: Upgraded `credentials.json` to machine-bound **AES-256-GCM** (`0600`) on macOS (`CryptoKit` + `IOPlatformUUID`) and **Windows DPAPI (`CurrentUser`)** on Windows (`crypt32.dll`), with seamless automatic migration from legacy plaintext keys. Windows Gemini Vision requests now also send API keys exclusively via the `x-goog-api-key` HTTP header instead of URL query strings.
- **Expanded Offline PII Auto-Redact & ReDoS Guard**: Added offline detection for **Database/Broker Connection URIs** (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`, `amqp://`), **PEM Private Key headers**, **Chinese 18-digit Resident IDs** (with ISO 7064:1983 MOD 11-2 checksum verification), and **US SSNs**. Fixed custom pattern parsing to preserve commas inside `/regex/` quantifiers (e.g. `/EMP-\d{2,6}/`) and added nested-quantifier ReDoS protection.
- **Cross-Platform `ocr` CLI & `capture --redact --custom`**: Added `lucidshot ocr <in.png> [--json]` (macOS) and `LucidShot.exe ocr <in.png> [--json]` (Windows) for scriptable 100% offline OCR, plus `--custom` pattern forwarding in macOS `lucidshot capture --redact`.
- **Windows Mixed-DPI Multi-Monitor Precision, Tray History & Upgraded Installer**:
  - Fixed mixed-DPI multi-monitor capture placement using `MonitorFromPoint`, `GetDpiForMonitor`, and `SetWindowPos`.
  - Added **Screenshot History & Recent Captures** directly to the Windows System Tray menu, **OpenRouter** AI preset (6/6 parity with macOS), and top-level crash guards for async tray actions.
  - Upgraded `LucidShot.iss` (`Setup.exe`) with single-instance mutex upgrades, multilingual installer UI, optional **Launch on Windows startup**, and optional **Add `LucidShot.exe` to User PATH**.
- **Global Hotkey Conflict Alerts & Follow-System Default**: Both macOS and Windows now detect and immediately report global shortcut conflicts via HUD Toast / BalloonTip instead of failing silently, and default fresh installs to **Follow System** appearance (`System`).
- **10-Language & CI Polish**: Synced all **711 UI strings** across 10 languages with 100% key/placeholder parity, updated all 10 READMEs, and added `paths-ignore` to macOS/Windows CI workflows so documentation updates never trigger redundant builds.

## [v1.3.0] - 2026-12-30
### Added & Improved
- **Smart PII Auto-Redact Fine-Grained Controls (`Z`, macOS & Windows)**: Toggle individual detected items via per-item checkboxes, drag directly on the preview canvas to add manual redaction boxes (`Undo Box`), and filter custom sensitive keywords or `/regex/` patterns offline on cached OCR spans.
- **1-Click Auto-Zoom GIF Export (macOS)**: Export trimmed, sped-up, auto-zoomed recordings directly to animated GIF right inside Recording Studio using pure Apple `AVAssetImageGenerator` + `ImageIO` (zero external dependencies).
- **Beautify Studio Corner Watermark (macOS & Windows)**: Add an optional signature watermark (e.g., `@yourhandle · LucidShot`) rendered cleanly in the corner backdrop with full multilingual Unicode support via CoreText (macOS) and WPF `DrawingVisual` (Windows).
- **Windows HiDPI Capture Precision, Scroll HUD & Vector Arrows**: Fixed multi-DPI scaling (`125%–250%`) coordinate conversion in `CaptureOverlayWindow` with native full-resolution exports; added `SetCursorPos` targeting + floating **`ScrollCaptureHudWindow`** with live frame counter and **Stop & Stitch**; upgraded arrows (`V`) to crisp filled vector arrowheads; added `Shift` lock for squares, circles, and 45° arrows.
- **Embedded Windows Video Player (`MediaElement`)**: Recording Studio on Windows now plays recorded MP4s inline with auto-looping and Play/Pause controls (with automatic poster fallback).
- **Global `lucidshot` CLI via Homebrew + Windows CLI Subcommands**: Homebrew Cask now symlinks `lucidshot` directly onto `PATH`; both macOS `lucidshot` and Windows `LucidShot.exe` support `--version`, `--help`, and `redact <in.png> <out.png> [--style mosaic|blur|solid] [--custom kw1,/regex/]`.
- **Full-Site 10-Language Website & Showcase Refresh**: Upgraded the GitHub Pages site so all 10 languages dynamically translate 100% of the page (including all 9 showcase tabs, captions, 6 feature cards, and comparison table), rebuilt the `v1.3.0` product tour video, ~3.5 MB fast-loading GIF, and social banner.
- **UI & Copy Polish**: Synced all 706 UI strings across 10 languages with 100% placeholder parity, added `Z` (Redact) & `M` (Mosaic) to the macOS Settings shortcut legend, removed `"macOS"` copy leak on Windows Settings, and fixed showcase overlay alignment.

## [v1.2.0] - 2026-12-30
### Added
- **Smart PII Auto-Redact (`Z`) — macOS & Windows**: 100% offline detection and one-click redaction for API Keys (`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), JWT/Bearer tokens, email addresses, phone numbers, IPv4 addresses (skipping semantic versions like `v1.2.0`), and Luhn-validated bank cards with Pixel Mosaic, Gaussian Blur, and Solid Privacy Bar styles + per-category toggles + Compare Original.
- **Official Homebrew Tap & macOS Universal Binary (`arm64` + `x86_64`)**: One-command install on Apple Silicon and Intel Macs via `brew install --cask congxiao9399/tap/lucidshot` (auto-clears `xattr -cr` in `postflight`).
- **Recording Studio Trim, Playback Speed & Manual Zoom Keyframes**: Trim In/Out range, adjust speed (`0.75×` / `1.0×` / `1.25×` / `1.5×` / `2.0×`), and drop custom zoom keyframes on macOS & Windows.
- **macOS CLI Subcommands**: `--version`, `--help`, `redact <in.png> <out.png> [--style mosaic|blur|solid]`, and `capture [--redact] [--ocr] [--output <path.png>]` for Raycast, Alfred, and shell scripts.
- **Windows Built-in Native Offline OCR & Feature Parity**: Upgraded to `net8.0-windows10.0.19041.0` for zero-dependency Windows 10/11 `Windows.Media.Ocr` with word bounding boxes, Smart Table Extraction (`E`), Text (`T`), Gaussian Blur (`F`), Circular Selection (`X`), Scrolling Long Capture (`W`), Custom Global Hotkey Recorder, Windows 11 Dark Titlebar (`DwmSetWindowAttribute`), and an ultra-lightweight ~3 MB **Lite ZIP** package.
- **Zero-Dependency In-App Update Checker**: Check for new GitHub Releases directly from the Menu Bar / System Tray and Settings on both macOS and Windows.
- **100% 10-Language UI Parity**: Synced all 689 UI strings across English, 简体中文, 繁體中文, 日本語, 한국어, Español, Français, Italiano, Deutsch, and العربية (RTL).
- **Website Upgrade**: Added live GitHub Star count, live release tag badge, one-click `brew install --cask` copy bar, and Smart PII Auto-Redact preview tab.

## [v1.1.0] - 2026-12-30
### Added
- **Native Windows 10/11 Edition (.NET 8 WPF)**: Zero-Electron native Windows desktop app with System Tray, global Win32 hotkeys (`Alt+A`, `Alt+Shift+R`, `Alt+Shift+X`), smart DWM window snapping, 8× pixel magnifier + HEX picker, live annotations, always-on-top Pin Studio with click-through Ghost mode, Beautify Studio (6 backdrops), Auto-Zoom Screen Recording & GIF export, OCR/Translation/AI Vision chat, Google Drive auto-sync, portable `.zip`, and Inno Setup `Setup.exe` installer.
- **Full-Feature Showcase Video & GIF**: Real macOS & Windows rendered UI walkthrough (`docs/assets/lucidshot-showcase.mp4` and `docs/assets/lucidshot-showcase.gif`).
- **10-Language Documentation**: Complete README guides in English, 简体中文, 繁體中文, 日本語, 한국어, Español, Français, Italiano, Deutsch, and العربية (RTL).
- **Official Project Website**: Interactive GitHub Pages landing site with 10-language switcher and direct macOS/Windows downloads.
- **Community & Packaging**: Issue/PR templates, Code of Conduct, Homebrew Cask formula, Winget manifest, and Open-Source Launch Kit.

## [v1.0.0] - 2026-12-30
### Added
- Initial public MIT open-source release of **LucidShot** for macOS 14+ (pure Swift, AppKit, SwiftUI, ScreenCaptureKit, Apple Vision).
- English default UI with live 10-language switching (`en`, `zh-Hans`, `zh-Hant`, `ja`, `ko`, `es`, `fr`, `it`, `de`, `ar` RTL).
- Smart capture overlay, 11 annotation tools, floating Pin Studio, 6-backdrop Beautify Studio, Auto-Zoom Screen Recording with optional HTTP TTS narration & SRT export, offline Apple Vision OCR & Smart Table extraction, in-place translation, streaming multimodal AI Vision chat, OCR-indexed history gallery, and Google Drive sync.
- Automated `macos-15` CI and prebuilt `LucidShot-1.0.0.dmg` GitHub Release.
