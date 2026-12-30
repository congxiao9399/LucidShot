# Changelog

All notable changes to **LucidShot** are documented here.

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
