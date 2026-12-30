# Contributing to LucidShot

Thank you for your interest in contributing to **LucidShot**!

## Development Requirements

- **macOS 14.0 (Sonoma)** or newer
- **Swift 5.10+** (Xcode 16+ or macOS Command Line Tools)
- Optional: **ffmpeg** (`brew install ffmpeg`) for running video/audio narration muxing tests

## Quick Start

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot

# Run core unit tests
swift test

# Build Release bundle
bash scripts/build_app.sh
open build/LucidShot.app
```

## Preserving macOS Permissions Across Rebuilds

macOS ties Screen Recording and Accessibility permissions to the app's code signature. For local development, you can create a self-signed Code Signing certificate in **Keychain Access** (e.g., `LucidShot Local Dev`) and build with:

```bash
LUCIDSHOT_SIGN_IDENTITY="LucidShot Local Dev" bash scripts/build_app.sh --install
```

## Pull Request Guidelines

1. Keep `LucidShotCore` pure and testable without AppKit UI dependencies whenever possible.
2. Add or update unit tests in `Tests/LucidShotTests/` for core logic changes.
3. Never commit personal API keys, local file paths, private IPs, or binary build outputs (`build/`, `dist/`, `.build/`).
4. Ensure `swift build` and `swift test` pass cleanly before opening a PR.
