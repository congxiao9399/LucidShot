# LucidShot v1.3.0 — Open-Source Growth & GitHub Star Playbook 🚀

A battle-tested, ready-to-publish multi-platform launch kit designed to maximize organic **GitHub Stars**, **GitHub Trending** momentum, and real user adoption across English & Chinese developer communities.

---

## 📦 Ready-to-Upload Media & Links

| Asset | Purpose | Path / URL |
| :--- | :--- | :--- |
| **GitHub Repo** | Primary Star destination | `https://github.com/congxiao9399/LucidShot` |
| **Official Website** | Interactive 10-language landing page | `https://congxiao9399.github.io/LucidShot/` |
| **Homebrew Tap** | macOS 1-line install + global `lucidshot` CLI | `brew install --cask congxiao9399/tap/lucidshot` |
| **Latest Releases** | macOS Universal `.dmg` + Win `Setup.exe` / `~7 MB Lite` / `Portable` | `https://github.com/congxiao9399/LucidShot/releases/latest` |
| **Roadmap Voting** | Pinned community engagement & 👍 upvotes | `https://github.com/congxiao9399/LucidShot/issues/1` |
| **16:9 HD Demo Video** | Attach natively on X, Reddit, Product Hunt, V2EX, Zhihu | `docs/assets/lucidshot-showcase.mp4` (~1.96 MB) |
| **9:16 Vertical Video** | Attach natively on 小红书, 抖音, B站竖屏, YouTube Shorts, Reels | `docs/marketing/lucidshot-vertical-9x16.mp4` |
| **4-Card Carousel (3:4)** | Ready-to-post 小红书 / 即刻 / 公众号图文卡片 | `docs/marketing/xhs-01-cover.png` ~ `xhs-04-install.png` |
| **Social Preview (1280×640)** | Upload once in GitHub **Settings → General → Social preview** | `docs/assets/social-preview.png` |

> **⚠️ High-Leverage First Step (10 seconds):**
> Open `https://github.com/congxiao9399/LucidShot/settings` → **Social preview** → upload `docs/assets/social-preview.png`. Without this, every link shared on X, Discord, Reddit, or WeChat renders GitHub's plain gray fallback card instead of a crisp visual banner.

---

## 🎯 7-Day Launch Sequence (Maximizing GitHub Trending Velocity)

GitHub Trending rewards **concentrated Star velocity inside a 24–48 hour window** rather than drizzling one post per week. Batch your strongest channels across Days 1–3:

- **Day 1 (Tue/Wed Morning CN / Evening US):**
  1. Upload GitHub Social Preview (`docs/assets/social-preview.png`).
  2. Submit **阮一峰《科技爱好者周刊》** Issue (`ruanyf/weekly`) & **HelloGitHub** Issue (`521xueweihan/HelloGitHub`).
  3. Post **V2EX (`分享创造`)** + **小红书** (4-card carousel `xhs-01`~`xhs-04` OR 9:16 vertical video) + **即刻** at **10:00 AM Beijing Time**.
- **Day 2 (Wed/Thu 8:30 AM US Eastern / 20:30 Beijing Time):**
  1. Post **Hacker News (`Show HN`)** + **X / Twitter Thread** (attach `docs/assets/lucidshot-showcase.mp4` to Tweet 1).
  2. Post **Reddit** (`r/macapps`, `r/windows`, `r/opensource`) as **native video posts** (`lucidshot-showcase.mp4`) with full details in the top comment.
  3. Open PRs to **`jaywcjlove/awesome-mac`** (122k ⭐) and **`serhii-londar/open-source-mac-os-apps`** (52k ⭐).
- **Day 3–4 (Follow-Up Wave):**
  1. Publish technical deep-dive ("Why ~15 MB Idle RAM via `VisionWorker` + Offline PII Redact") on **掘金 / 少数派 / 知乎 / Dev.to**.
  2. Launch on **Product Hunt** (12:01 AM PT) and submit to **AlternativeTo** (tagged as free open-source alternative to CleanShot X & Screen Studio), **OpenAlternative.co**, and **MacUpdate**.
- **Day 7+ (Once >50 Stars):**
  - Submit PR to `0PandaDEV/awesome-windows` (requires ≥50 stars) and `microsoft/winget-pkgs` using `packaging/winget/congxiao9399.LucidShot.yaml`.

---

## 1. 阮一峰《科技爱好者周刊》自荐模板（`ruanyf/weekly` — 111k ⭐）

**Issue 标题：**
> 【开源自荐】LucidShot：纯原生双端（macOS Swift 15MB + Windows .NET 8）截图、离线隐私自动打码与自动缩放录屏工具

**Issue 正文：**
> 阮老师好，自荐一个刚开源的 MIT 桌面效率工具 **LucidShot**（v1.3.0）：
>
> - **项目地址**：https://github.com/congxiao9399/LucidShot
> - **官网演示**：https://congxiao9399.github.io/LucidShot/
> - **开源协议**：MIT（支持 macOS 14+ 通用版 & Windows 10/11，零 Electron）
>
> **解决了什么痛点？**
> 平时发 Bug 截图、写文档或录产品演示，往往要同时装 CleanShot X + Screen Studio + Snipaste + OCR 多款付费软件，或者忍受 400MB+ 内存占用的 Electron 套壳工具；另外开发者发截图到 Slack / GitHub Issue 时，经常不小心漏出 API Key、邮箱、手机号或内网 IP。
>
> **核心亮点：**
> 1. **按 `Z` 一键离线隐私自动打码**：本地 OCR + 正则/Luhn 校验，零联网自动识别并打码 API Key（`sk-`/`ghp_`/`AIza`/`AKIA`）、JWT、邮箱、手机号、IPv4 与银行卡号，支持逐项勾选、手动拖拽补框、自定义关键词/`/regex/` 与 CLI 批处理。
> 2. **纯原生轻量架构**：macOS 纯 Swift 编写，通过短生命周期 `VisionWorker` 子进程跑 Apple Vision OCR，用完即退出释放 ML/GPU 内存，常驻仅约 **15 MB**；Windows 用原生 C# .NET 8 WPF（高分屏 125%–250% 精准适配，提供 7 MB 轻量包）。
> 3. **类 Screen Studio 自动缩放录屏 + 一键 GIF**：点击聚簇跟随缩放、裁剪变速（0.75×–2×）、手动关键帧，macOS 零 ffmpeg 依赖一键导出自动缩放 GIF。
> 4. **内置双端离线 OCR、智能表格导出（CSV/Markdown）、原位译图、多模态 AI 问答（支持 DeepSeek/Gemini/OpenAI/本地 Ollama）与 10 国语言热切换**。
>
> macOS 一行命令安装（含全局 `lucidshot` CLI）：`brew install --cask congxiao9399/tap/lucidshot`
>
> ![LucidShot Demo](https://raw.githubusercontent.com/congxiao9399/LucidShot/main/docs/assets/lucidshot-showcase.gif)

---

## 2. HelloGitHub 月刊自荐模板（`521xueweihan/HelloGitHub` — 199k ⭐）

- **项目地址**：`https://github.com/congxiao9399/LucidShot`
- **类别**：`Swift`
- **项目标题**（≤50字）：`纯原生双端轻量截图、离线隐私打码与自动缩放录屏工具`
- **项目描述**（32–256字）：
  > LucidShot 是一款免费 MIT 开源、零 Electron 的纯原生桌面截图与录屏工作台，提供 macOS 通用版（纯 Swift，常驻仅 ~15 MB）和 Windows 10/11 原生版（.NET 8 WPF）。它把智能窗口吸附截图、11 种矢量标注、一键离线敏感信息自动打码（API Key/JWT/手机号/邮箱/卡号）、美化加水印、悬浮穿透贴图、类 Screen Studio 点击自动缩放录屏与一键 GIF、双端离线 OCR/表格提取、10 语译图和 AI 识图问答融为一体，一行 Homebrew 命令即可安装。
- **亮点**：
  > 1. **100% 离线隐私自动脱敏（按 `Z`）**：发技术截图前本地自动检测并打码密钥、JWT、邮箱、手机、IP、银行卡，支持逐条勾选防误杀、手动画框与自定义 `/regex/`，且提供双端 CLI 批量脱敏。
  > 2. **极致内存控制**：macOS 端独创短生命周期 `VisionWorker` 子进程跑 Apple Vision，识别完立刻退出归还 CoreML/GPU 内存，菜单栏常驻仅 ~15 MB；Windows 端原生 HiDPI 适配并提供 ~7 MB 轻量版。
  > 3. **一站式替代 4 款收费软件**：免费 MIT 协议同时覆盖 CleanShot X + Screen Studio + Snipaste + OCR 核心能力，内置 10 国语言（含阿拉伯语 RTL）热切换。
- **示例代码**：
  ```bash
  # macOS 一行安装（自动清除隔离属性并软链全局 lucidshot CLI）
  brew install --cask congxiao9399/tap/lucidshot

  # 命令行一键离线脱敏截图中的敏感密钥与自定义关键词
  lucidshot redact secrets.png clean.png --style mosaic --custom "ProjectX,/EMP-\d{4}/"
  ```
- **截图或演示视频**：
  `https://raw.githubusercontent.com/congxiao9399/LucidShot/main/docs/assets/lucidshot-showcase.gif`

---

## 3. Hacker News (`Show HN`)
**Best time to post:** Tue–Thu, 8:00–10:30 AM US Eastern Time.

**Title:**
> Show HN: LucidShot – Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & OCR (zero Electron)

**Body:**
> Hi HN,
>
> I open-sourced **LucidShot v1.3** (MIT), a lightweight native desktop workbench for **macOS Universal** (pure Swift / AppKit / SwiftUI / ScreenCaptureKit / Apple Vision) and **Windows 10/11** (C# / .NET 8 WPF / HiDPI / built-in WinRT OCR) — zero Electron.
>
> I built it because I was tired of paying $130+/yr across CleanShot X + Screen Studio + Snipaste + separate OCR tools (or running Electron wrappers consuming 400+ MB RAM). A few engineering details you might find interesting:
>
> - **Offline Smart PII Auto-Redact (`Z`)**: Runs local OCR + regex/Luhn detection right on-device to automatically mosaic or blur API keys (`sk-`, `ghp_`, `AIza`, `AKIA`), JWTs, emails, phone numbers, IPv4 addresses, and card numbers before pasting screenshots into Slack or GitHub issues — plus per-item checkboxes, manual drag boxes, and custom keywords/`/regex/`.
> - **~15 MB idle RAM on macOS**: Apple Vision OCR & barcode detection run inside a short-lived transient subprocess (`VisionWorker`) that exits right after inference so CoreML/GPU memory returns to zero immediately.
> - **Auto-zoom click-tracking screen recording + 1-click GIF**: Captures cursor samples + clicks, clusters nearby clicks, applies Catmull-Rom cursor smoothing, Trim In/Out, 0.75×–2.0× speed, manual zoom keyframes, pure-Apple `ImageIO` 1-click GIF export on macOS, embedded `MediaElement` playback on Windows, and optional HTTP TTS narration & `.srt` subtitles.
> - **Zero-dependency native OCR, Smart Table & Cross-Platform CLI**: Apple Vision on macOS and built-in Windows 10/11 `Windows.Media.Ocr` on Windows — plus global `lucidshot` CLI via Homebrew (`brew install --cask congxiao9399/tap/lucidshot`) and Windows `LucidShot.exe redact`, Beautify corner watermarks, and 10 live languages (incl. Arabic RTL).
>
> Prebuilt macOS Universal `.dmg` and Windows `Setup.exe` / portable `.zip` / ~7 MB Lite `.zip` are in GitHub Releases. Happy to answer questions about the Swift / .NET architecture or take feature feedback!
>
> Repo: https://github.com/congxiao9399/LucidShot
> Website & Video Demo: https://congxiao9399.github.io/LucidShot/

---

## 4. Reddit (`r/macapps`, `r/windows`, `r/opensource`, `r/SideProject`)
*Upload `docs/assets/lucidshot-showcase.mp4` as a **native Reddit video post** (3–5× higher impressions than text posts) and paste the comment below immediately after posting.*

**Title (`r/macapps`):**
> I open-sourced LucidShot v1.3 (MIT): ~15 MB native Swift alternative to CleanShot X + Screen Studio + Snipaste with Offline PII Auto-Redact (`Z`), Auto-Zoom Recording & 1-Click GIF, Homebrew Tap & global CLI

**Title (`r/windows` / `r/opensource`):**
> LucidShot v1.3 (MIT Open Source): Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & built-in Windows OCR — zero Electron, HiDPI native, ~7 MB Lite build, 10 languages

**Top Comment:**
> Hey everyone! I just shipped **LucidShot v1.3.0** under the MIT license for **macOS 14+ Universal (Apple Silicon & Intel)** and **Windows 10/11 (native .NET 8 WPF)**.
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

## 5. X / Twitter Launch Thread (Attach `lucidshot-showcase.mp4` to Tweet 1!)

**Tweet 1 (Hook + Native Video):**
> I got tired of paying $130+/yr for 4 separate screenshot & recording apps — so I open-sourced **LucidShot v1.3** (MIT) for macOS & Windows.
>
> Pure Swift (~15 MB idle RAM) + native .NET 8 WPF. Zero Electron.
>
> • Press `Z` → 100% offline PII auto-redact (API keys, JWTs, emails, cards + custom regex)
> • Auto-zoom screen recording + Trim, Speed & 1-click GIF
> • Beautify studio + corner watermark & click-through floating pins
> • Offline OCR, Smart Table CSV & AI Vision (DeepSeek/Gemini/Ollama)
> • 10 live languages (incl. Arabic RTL)
>
> Code, Homebrew & free downloads 🧵👇
> https://github.com/congxiao9399/LucidShot

**Tweet 2 (Engineering Flex — Attach `docs/assets/showcase-pii-redact.png`):**
> My favorite feature as a dev: Offline Smart PII Auto-Redact (`Z`).
>
> Before pasting a terminal or billing screenshot into Slack or GitHub Issues, press `Z`:
> - Auto-detects `sk-`, `ghp_`, `AIza`, `AKIA`, JWTs, emails, phones, IPs & Luhn cards locally
> - Toggle individual items, drag manual blur boxes, or add `/regex/`
> - Also works from CLI: `lucidshot redact in.png out.png --custom "acme,/EMP-\d+/"`

**Tweet 3 (Zero Electron Architecture):**
> Why pure native instead of Electron?
>
> On macOS, Apple Vision OCR runs inside a transient `VisionWorker` subprocess that exits right after inference so CoreML/GPU memory returns to zero immediately → **~15 MB idle RAM**.
>
> On Windows, native .NET 8 WPF gives crisp 125%–250% HiDPI capture, built-in WinRT OCR, embedded MP4 playback, and a **~7 MB Lite ZIP**.

**Tweet 4 (1-Line Install & Star CTA):**
> Try it in 10 seconds (MIT open source, 100% free):
>
> macOS (Homebrew — links global `lucidshot` CLI):
> `brew install --cask congxiao9399/tap/lucidshot`
>
> Windows & Direct DMG:
> https://github.com/congxiao9399/LucidShot/releases/latest
>
> Interactive 10-language site: https://congxiao9399.github.io/LucidShot/
>
> If it replaces a paid app for you, a ⭐ Star on GitHub means the world!

---

## 6. V2EX（`分享创造` 节点）

**标题：**
> 开源了一个原生双端截图 + 离线隐私自动打码 + 自动缩放录屏神器 LucidShot v1.3（macOS Swift 仅 15MB / Windows .NET 8，MIT）

**正文：**
> 之前在 Mac 和 Windows 间来回切换，CleanShot X + Screen Studio + Snipaste 一套下来一年要 ¥1,000+，套壳 Electron 工具又动辄几百 MB 内存；而且写周报、发 GitHub Issue 截屏时老担心把 API Key、邮箱、手机号或内网 IP 漏出去。
>
> 干脆把自己打磨了很久的工具彻底重构独立，以 **MIT 协议** 正式开源了 **`LucidShot v1.3.0`**，同步支持 **macOS 通用版（Apple Silicon + Intel）** 与 **Windows 10/11 原生版**。
>
> - GitHub 仓库：https://github.com/congxiao9399/LucidShot
> - 10 国语言官网 & 完整演示视频：https://congxiao9399.github.io/LucidShot/
>
> **v1.3 核心亮点：**
> 1. **按 `Z` 一键离线智能隐私脱敏**：100% 本地检测并打码 `sk-`/`ghp_`/`AIza`/`AKIA` 密钥、JWT、邮箱、手机号、IPv4、银行卡号；支持逐条勾选防误杀、画布拖拽补打码、自定义关键词/`/regex/`，并支持双端 CLI 批量脱敏。
> 2. **极致轻量纯原生**：macOS 纯 Swift 编写，通过短生命周期独立 `VisionWorker` 子进程跑 Apple Vision OCR，用完即退出释放 ML/GPU 内存，常驻仅 **~15 MB**；Windows 纯 C# .NET 8 WPF（适配 125%–250% HiDPI，提供 **~7 MB 超轻 Lite 版**）。
> 3. **类 Screen Studio 自动缩放录屏 + 一键导 GIF**：点击聚簇平滑缩放、裁剪首尾、0.75×–2× 变速、手动关键帧；macOS 原生零 ffmpeg 依赖一键导 GIF，Windows 内置视频播放器回放，还支持对接自定义 HTTP TTS 配音与 `.srt` 字幕。
> 4. **全能视觉工作台**：窗口/控件吸附 + 8× 放大镜取色 + 11 种矢量标注（支持 `Shift` 锁定）+ 悬浮穿透贴图 + 6 档渐变美化与角标水印 + 双端内置离线 OCR/智能表格导出 CSV + 原位译图 + AI 识图（内置 DeepSeek / Gemini / OpenAI / OpenRouter / 本地 Ollama）+ 10 国语言热切换。
>
> **快速安装：**
> - macOS（Homebrew 一行装好，自动清隔离属性并软链全局 `lucidshot` 命令）：
>   `brew install --cask congxiao9399/tap/lucidshot`
> - Windows & 直链安装包（`Setup.exe` / 便携 ZIP / 7MB Lite ZIP / 通用 `.dmg`）：
>   https://github.com/congxiao9399/LucidShot/releases/latest
>
> v1.4 公开路线图投票已置顶在 Issues #1（Linux 支持 / 摄像头画中画 / Raycast 插件等），欢迎大家试用、提建议，觉得好用欢迎点个 ⭐ Star 支持一下！

---

## 7. 小红书 / 即刻 / B站竖屏 / 抖音 直接发布包

- **图文笔记（推荐首推！直接上传已做好的 4 张 3:4 高清卡片）**：
  - 图 1：`docs/marketing/xhs-01-cover.png`（主封面：告别每年 ¥1,000+ 订阅）
  - 图 2：`docs/marketing/xhs-02-compare.png`（横向硬核对比：1 个替代 4 款收费软件）
  - 图 3：`docs/marketing/xhs-03-pii-redact.png`（核心爆点：按 `Z` 一键离线隐私自动打码）
  - 图 4：`docs/marketing/xhs-04-install.png`（自动缩放录屏 + Homebrew/Windows 安装指南）
- **短视频笔记（B站竖屏 / 小红书视频 / 抖音 / YouTube Shorts）**：
  - 直接上传 `docs/marketing/lucidshot-vertical-9x16.mp4`（1080×1920 竖屏，20 秒完整功能实录）

**爆款标题备选（任选其一）：**
1. 《告别每年 1000+ 订阅！我把 4 款收费效率神器开源成了一个 15MB 原生工具》
2. 《打工人/程序员必装！截图按 Z 自动打码密钥手机号，免费开源无广告（Mac+Win）》
3. 《CleanShot X + Screen Studio 免费平替开源了！零 Electron 常驻仅 15MB》

**小红书 / 即刻正文文案（直接复制）：**
> 每次给同事发截图都要手动糊掉手机号、邮箱和 API 密钥？想录个自动缩放演示视频还要每年花 $89 买 Screen Studio？
>
> 把我自己一直在用的原生效率工具 **LucidShot v1.3** 彻底重构以 MIT 协议免费开源了！支持 **macOS（M芯片+Intel通用）** 和 **Windows 10/11**，全程零 Electron，Mac 常驻内存仅 **~15MB**！
>
> ✅ **截图按 `Z` 一键离线隐私打码**：自动识别密钥/JWT/邮箱/手机号/银行卡，还能逐条勾选、手动画框和自定义正则，100% 不联网！
> ✅ **类 Screen Studio 自动缩放录屏**：点击自动平滑放大、支持裁剪变速，Mac 还能一键导出自动缩放 GIF！
> ✅ **11 种矢量标注 + 悬浮穿透贴图 + 一键渐变美化加水印**
> ✅ **双端内置离线 OCR + 表格一键导 Excel CSV + 10 国语言译图 + AI 识图（支持 DeepSeek / Gemini / 本地 Ollama）**
>
> 👇 获取方式（完全免费开源）：
> 🔹 GitHub 搜索：**`congxiao9399/LucidShot`**
> 🔹 Mac 终端一行安装：`brew install --cask congxiao9399/tap/lucidshot`
> 🔹 Windows 直接在 Releases 下安装包或 7MB 轻量版！
>
> 开源维护不易，觉得好用欢迎去 GitHub 点颗 ⭐ Star 支持一下！有想加的新功能也可以直接在评论区告诉我～
>
> `#效率神器 #Mac必备软件 #Windows软件 #开源项目 #程序员效率 #截图工具 #录屏软件 #AI工具 #打工人效率`

---

## 8. Product Hunt Launch Blueprint
- **Name**: LucidShot
- **Tagline (≤60 chars)**: Free open-source CleanShot X + Screen Studio for Mac & Win
- **Topics**: Open Source, Mac, Windows, Productivity, Developer Tools, Artificial Intelligence
- **Gallery Order**:
  1. `docs/assets/lucidshot-showcase.mp4` (native demo video)
  2. `docs/assets/social-preview.png`
  3. `docs/assets/showcase-pii-redact.png`
  4. `docs/assets/showcase-capture-overlay.png`
  5. `docs/assets/recording-studio-light.png`
  6. `docs/assets/beautify-studio.png`
  7. `docs/assets/windows-settings-light.png`

---

## 9. High-ROI External Directory Submissions

| Target Directory | Audience / Stars | Status & Rules |
| :--- | :---: | :--- |
| **`521xueweihan/HelloGitHub`** | 199.6k ⭐ | Accepts self-recommendation Issue (`submit-cn.yaml`), **no star minimum** |
| **`ruanyf/weekly`** | 111.8k ⭐ | Accepts self-recommendation Issue, **no star minimum**, published Fridays |
| **`jaywcjlove/awesome-mac`** | 122.1k ⭐ | Accepts PR (sync `README.md`, `README-zh.md`, `README-ja.md`, `README-ko.md`) |
| **`serhii-londar/open-source-mac-os-apps`** | 52.7k ⭐ | Accepts PR to `applications.json` with `icon_url` & screenshots, **no star minimum** |
| **`jaywcjlove/awesome-swift-macos-apps`** | 1.9k ⭐ | Accepts PR for native Swift macOS apps |
| **AlternativeTo & OpenAlternative.co** | High Google SEO | List as free MIT open-source alternative to CleanShot X, Screen Studio & Snipaste |
| **`0PandaDEV/awesome-windows`** | 3.3k ⭐ | Submit once repo crosses **50 GitHub Stars** (explicit guideline requirement) |
| **`microsoft/winget-pkgs`** | Official WinGet | Submit `packaging/winget/congxiao9399.LucidShot.yaml` via `wingetcreate` |
