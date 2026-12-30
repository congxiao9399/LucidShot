# LucidShot — Open-Source Launch & Growth Kit 🚀

Ready-to-publish announcements, community submission checklists, and shareable assets designed to maximize GitHub Stars and organic user adoption across English & Chinese developer communities.

**Key Links to Share**
- GitHub Repo: `https://github.com/congxiao9399/LucidShot`
- Official Website: `https://congxiao9399.github.io/LucidShot/`
- Homebrew Tap (macOS 1-line install + global `lucidshot` CLI): `brew install --cask congxiao9399/tap/lucidshot` (`https://github.com/congxiao9399/homebrew-tap`)
- Latest Downloads (macOS Universal `.dmg` + Windows `Setup.exe` / `.zip` / ~7 MB Lite `.zip`): `https://github.com/congxiao9399/LucidShot/releases/latest`
- Demo Video (attach directly as native video on X/Reddit/Xiaohongshu for 3–5× higher reach): `docs/assets/lucidshot-showcase.mp4`
- Demo GIF (~3.5 MB fast-loading GitHub loop): `docs/assets/lucidshot-showcase.gif`
- Smart PII Auto-Redact Shot (great viral lead visual for developers!): `docs/assets/showcase-pii-redact.png`
- Social Preview Banner (1280×640): `docs/assets/social-preview.png` (also upload in GitHub **Settings → General → Social preview**!)

---

## 1. Hacker News (`Show HN`)
**Best time to post**: Tue–Thu, 8:00–10:30 AM US Eastern Time.

**Title:**
> Show HN: LucidShot – Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & OCR (zero Electron)

**Body:**
> Hi HN,
>
> I open-sourced **LucidShot v1.3** (MIT), a lightweight native desktop workbench for **macOS Universal** (pure Swift / AppKit / SwiftUI / ScreenCaptureKit / Apple Vision) and **Windows 10/11** (C# / .NET 8 WPF / HiDPI / built-in WinRT OCR) — zero Electron.
>
> I built it because I was tired of juggling CleanShot X + Screen Studio + Snipaste + separate OCR tools (or Electron apps consuming 400+ MB RAM). A few engineering details you might find interesting:
>
> - **Offline Smart PII Auto-Redact (`Z`)**: Runs local OCR + regex/Luhn detection right on-device to automatically mosaic or blur API keys (`sk-`, `ghp_`, `AIza`, `AKIA`), JWTs, emails, phone numbers, IPv4 addresses, and card numbers before pasting screenshots into Slack or GitHub issues — plus per-item checkboxes, manual drag boxes, and custom keywords/`/regex/`.
> - **~15 MB idle RAM on macOS**: Apple Vision OCR & barcode detection run inside a short-lived transient subprocess (`VisionWorker`) that exits right after inference so CoreML/GPU memory returns to zero immediately.
> - **Auto-zoom click-tracking screen recording + 1-click GIF**: Captures cursor samples + clicks, clusters nearby clicks, applies Catmull-Rom cursor smoothing, Trim In/Out, 0.75×–2.0× playback speed, manual zoom keyframes, pure-Apple `ImageIO` 1-click GIF export on macOS, embedded `MediaElement` playback on Windows, and optional HTTP TTS narration & `.srt` subtitles.
> - **Zero-dependency native OCR, Smart Table & Cross-Platform CLI**: Apple Vision on macOS and built-in Windows 10/11 `Windows.Media.Ocr` on Windows — plus global `lucidshot` CLI via Homebrew (`brew install --cask congxiao9399/tap/lucidshot`) and Windows `LucidShot.exe redact`, Beautify corner watermarks, and 10 live languages (incl. Arabic RTL).
>
> Prebuilt macOS Universal `.dmg` and Windows `Setup.exe` / portable `.zip` / ~7 MB Lite `.zip` are in GitHub Releases. Happy to answer questions about the Swift / .NET architecture or take feature feedback!
>
> Repo: https://github.com/congxiao9399/LucidShot
> Website & Video Demo: https://congxiao9399.github.io/LucidShot/

---

## 2. Reddit (`r/macapps`, `r/windows`, `r/opensource`, `r/SideProject`)
*Tip: Upload `docs/assets/lucidshot-showcase.mp4` as a native Reddit video post and paste the text below as the top comment!*

**Title (`r/macapps`):**
> I open-sourced LucidShot v1.3 (MIT): ~15 MB native Swift alternative to CleanShot X + Screen Studio + Snipaste with Offline PII Auto-Redact (regex + manual boxes), Auto-Zoom Recording & 1-Click GIF, Homebrew Tap & global CLI

**Title (`r/windows` / `r/opensource`):**
> LucidShot v1.3 (MIT Open Source): Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & built-in Windows OCR — zero Electron, HiDPI native, ~7 MB Lite build, 10 languages

**Comment:**
> Hey everyone! I just released **LucidShot v1.3.0** under the MIT license for **macOS 14+ Universal (Apple Silicon & Intel)** and **Windows 10/11 (native .NET 8 WPF)**.
>
> Highlights:
> - **One-click Offline PII Auto-Redact (`Z`)**: Auto-mosaics API keys, JWTs, emails, phone numbers, IPs & cards — with per-item checkboxes, drag-to-redact manual boxes, and custom keywords/`/regex/`
> - Smart window snapping + Windows HiDPI precision + 8× magnifier + HEX picker + 11 vector annotation tools (`Shift` lock) + scrolling capture HUD
> - Floating pins with scroll zoom, opacity & click-through Ghost mode
> - One-click Beautify Studio (6 backdrops, shadows, aspect ratios & optional corner watermark)
> - Screen Studio-style Auto-Zoom recording + Trim In/Out + 0.75×–2.0× speed + manual zoom keyframes + 1-click Auto-Zoom GIF export + embedded Windows player + optional TTS subtitles
> - Built-in Offline OCR & Smart Table extraction (Excel CSV/TSV) on BOTH macOS and Windows + 10-language image translation + streaming AI Vision chat (BYO key or offline Ollama)
> - Install on macOS in 1 line (includes global `lucidshot` CLI): `brew install --cask congxiao9399/tap/lucidshot`
>
> Free downloads (Universal `.dmg`, Windows `Setup.exe`, portable `.zip`, ~7 MB Lite `.zip`): https://github.com/congxiao9399/LucidShot/releases/latest
> Source code: https://github.com/congxiao9399/LucidShot

---

## 3. Product Hunt
- **Name**: LucidShot
- **Tagline (≤60 chars)**: Free open-source CleanShot X + Screen Studio for Mac & Win
- **Topics**: Open Source, Mac, Windows, Productivity, Developer Tools, Artificial Intelligence
- **Media**: Upload `docs/assets/lucidshot-showcase.mp4` + `social-preview.png` + `showcase-capture-overlay.png` + `recording-studio-light.png` + `beautify-studio.png` + `showcase-ai-vision.png` + `windows-settings-light.png`.

---

## 4. X / Twitter Launch Thread (Attach `lucidshot-showcase.mp4` to Tweet 1!)

**Tweet 1:**
> I got tired of paying for 4 separate screenshot & screen recording apps — so I open-sourced **LucidShot** (MIT) for macOS & Windows.
>
> Pure Swift (~15 MB RAM) + native .NET 8 WPF. Zero Electron.
>
> • Smart capture & 11 annotations
> • Auto-zoom screen recording
> • Beautify studio & floating pins
> • Offline OCR, table export & AI vision
> • 10 live languages (incl. Arabic RTL)
>
> Free download & code 🧵👇
> https://github.com/congxiao9399/LucidShot

**Tweet 2:**
> Why pure native instead of Electron?
> On macOS, Apple Vision OCR runs in a short-lived worker process that immediately returns ML/GPU memory to the OS. Result: ~15 MB idle RAM in your menu bar.
> On Windows, native .NET 8 WPF gives crisp HiDPI capture, system tray & instant startup.

**Tweet 3:**
> Bring your own AI — or stay 100% offline.
> Capture, annotate, pin, beautify, record auto-zoom MP4/GIF, and OCR all work completely offline.
> When you want AI Vision chat, pick DeepSeek, Gemini, OpenAI, OpenRouter, or local Ollama in one click.
>
> Download macOS `.dmg` & Windows `.exe`:
> https://github.com/congxiao9399/LucidShot/releases/latest

---

## 5. V2EX（`分享创造` 节点）
**标题：**
> 开源了一个原生双端截图 + 自动缩放录屏 + 离线 OCR + AI 识图工具 LucidShot（macOS Swift 仅 ~15MB / Windows .NET 8，MIT 协议）

**正文：**
> 平时一直在折腾截图和录屏工具，Mac 上 CleanShot X + Screen Studio + Snipaste 一套订阅下来太贵，套壳工具又动辄几百 MB 内存。索性把自己打磨了很久的工具彻底重构独立、开源出来，顺手补齐了 **Windows 原生版** 和 **10 国语言**。
>
> 仓库地址：https://github.com/congxiao9399/LucidShot
> 官网预览与完整演示视频：https://congxiao9399.github.io/LucidShot/
>
> 主要特性：
> 1. **纯原生超轻占用**：macOS 用纯 Swift + AppKit + SwiftUI + ScreenCaptureKit 编写，通过短生命周期独立 `VisionWorker` 子进程跑 Apple Vision OCR，识别完立刻释放内存，常驻仅约 15 MB；Windows 用原生 C# .NET 8 WPF（零 Electron）。
> 2. **一站式视觉工作台**：窗口/控件吸附 + 8× 放大镜取色 + 11 种标注 + 悬浮贴图（滚轮缩放、透明、鼠标穿透幽灵模式）+ 6 档渐变一键美化。
> 3. **类 Screen Studio 自动缩放录屏**：点击自动聚簇平滑缩放、矢量光标与点击波纹、录后无损换背景重渲染，还支持对接自定义 HTTP TTS 服务自动生成配音 + SRT 字幕。
> 4. **离线 OCR / 表格提取 / 原位译图 / AI 识图**：表格可直接导出 Excel CSV / TSV / Markdown；AI 内置 DeepSeek / Gemini / OpenAI / OpenRouter / 本地离线 Ollama 预设。
> 5. **10 国语言免重启切换**：默认英文，支持简中/繁中/日/韩/西/法/意/德/阿拉伯语（含 RTL）。
>
> Releases 里已经打好了 `macOS .dmg`、`Windows Setup.exe` 和免安装便携 `.zip`，欢迎试用和提 Issue，觉得有用欢迎点个 Star 支持一下！

---

## 6. 掘金 / 少数派 / 知乎 / 小红书 推广短文案
**标题备选：**
- 《免费开源！我把 CleanShot X + Screen Studio + Snipaste + AI 识图做成了一个 15MB 的原生工具（Mac + Win）》
- 《告别付费订阅！零 Electron 原生双端截图录屏神器 LucidShot 开源了》

**小红书配图建议**：直接上传 `docs/assets/lucidshot-showcase.mp4` 作为 20 秒演示视频，封面用 `docs/assets/social-preview.png`，标签：`#效率神器 #Mac必备软件 #Windows软件 #开源项目 #程序员效率 #录屏软件 #截图工具 #AI工具`

---

## 7. High-ROI Distribution Checklist (GitHub Stars Multipliers)
1. **Upload GitHub Social Preview**: Go to `https://github.com/congxiao9399/LucidShot/settings` → **Social preview** → upload `docs/assets/social-preview.png` so every shared URL on X/Reddit/Discord/WeChat renders a crisp custom card.
2. **Submit PRs to Awesome Lists** (huge evergreen traffic!):
   - `jaywcjlove/awesome-mac` (Screenshot & Screen Recording category)
   - `serhii-londar/open-source-mac-os-apps`
   - `Awesome-Windows/Awesome`
   - `matteocrippa/awesome-swift`
3. **Submit to Package Managers** (manifests already generated in `packaging/`!):
   - **Homebrew Cask**: Use `packaging/homebrew/lucidshot.rb` (update `sha256` from `SHA256SUMS.txt` on the latest release) or host your own `homebrew-tap` repo so users install via `brew install --cask congxiao9399/tap/lucidshot`.
   - **Winget**: Submit `packaging/winget/congxiao9399.LucidShot.yaml` via `wingetcreate` to `microsoft/winget-pkgs` so Windows users install via `winget install congxiao9399.LucidShot`.
4. **Submit to Open-Source Directories**: AlternativeTo (list as free open-source alternative to CleanShot X & Screen Studio), OpenAlternative.co, MacUpdate, HelloGitHub (`521xueweihan/HelloGitHub` — massive Chinese GitHub star driver!).
