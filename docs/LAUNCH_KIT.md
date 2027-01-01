# LucidShot v1.3.1 — Open-Source Growth & GitHub Star Playbook 🚀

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
| **PII Auto-Redact Screenshot** | Attach to X Tweet 2, 掘金 & 知乎 technical breakdown | `docs/assets/showcase-pii-redact.png` |
| **Social Preview (1280×640)** | Product Hunt / 掘金 / Dev.to cover image | `docs/assets/social-preview.png` |

---

## 🎯 7-Day Launch Sequence (Maximizing GitHub Trending Velocity)

GitHub Trending rewards **concentrated Star velocity inside a 24–48 hour window** rather than drizzling one post per week. Batch your strongest channels across Days 1–3:

- **Day 1 (Tue/Wed 10:00 AM Beijing Time):**
  1. Submit **GitHubDaily** Issue (`GitHubDaily/GitHubDaily`, 48.8k ⭐) & **iCHAIT/awesome-macOS** PR (19.6k ⭐). *(Already submitted: `ruanyf/weekly#16631`, `521xueweihan/HelloGitHub#5599`, `awesome-mac#7090`, `open-source-mac-os-apps#3405`, and merged `awesome-swift-macos-apps#517`!)*
  2. Post **V2EX (`分享创造`)** + **小红书** (4-card carousel `xhs-01`~`xhs-04` OR 9:16 vertical video) + **即刻** at **10:00 AM Beijing Time**.
- **Day 2 (Wed/Thu 8:30 AM US Eastern / 20:30 Beijing Time):**
  1. Post **Hacker News (`Show HN`)** + **X / Twitter Thread** (attach `docs/assets/lucidshot-showcase.mp4` to Tweet 1).
  2. Post **Reddit** (`r/macapps`, `r/windows`, `r/opensource`) as **native video posts** (`lucidshot-showcase.mp4`) with full details in the top comment.
- **Day 3–4 (Follow-Up Wave):**
  1. Publish technical deep-dive ("Why ~15 MB Idle RAM via `VisionWorker` + Offline PII Auto-Redact & AES-GCM/DPAPI Encryption") on **掘金 / 少数派 / 知乎 / Dev.to**.
  2. Launch on **Product Hunt** (12:01 AM PT) and submit to **AlternativeTo** (tagged as free open-source alternative to CleanShot X & Screen Studio) and **OpenAlternative.co**.
- **Day 7+ (Once >50 Stars):**
  - Submit PR to `0PandaDEV/awesome-windows` (requires ≥50 stars) and `microsoft/winget-pkgs` using `packaging/winget/congxiao9399.LucidShot.yaml`.

---

## 1. GitHubDaily 开源自荐模板（`GitHubDaily/GitHubDaily` — 48.8k ⭐）

**Issue 标题：**
> 【开源自荐】LucidShot：纯原生双端（macOS Swift 15MB + Windows .NET 8）截图、离线隐私自动打码与自动缩放录屏工具

**Issue 正文：**
> - 项目名称：LucidShot
> - 项目地址：https://github.com/congxiao9399/LucidShot
> - 官网演示：https://congxiao9399.github.io/LucidShot/
> - 开源协议：MIT（支持 macOS 14+ 通用版 & Windows 10/11 原生版，零 Electron）
> - 项目简介：免费开源的纯原生桌面截图、离线隐私自动脱敏、自动缩放录屏、离线 OCR 与 AI 识图工作台。
>   - **按 `Z` 一键离线隐私自动打码**：本地检测并打码 API Key（`sk-`/`ghp_`/`AIza`/`AKIA`）、数据库连接串（`postgres://`/`mysql://`/`redis://`）、PEM 私钥头、JWT、邮箱、手机号、IPv4、Luhn 银行卡号及 18 位中国身份证号/美国 SSN，支持逐项勾选、手动拖拽框选与 ReDoS 防护自定义 `/regex/`。
>   - **极致轻量纯原生**：macOS 纯 Swift + 短生命周期 `VisionWorker` 子进程释放 ML 内存，常驻仅 **~15 MB**；Windows 原生 .NET 8 WPF，多屏混合 DPI 精准适配，提供 **~7 MB 超轻 Lite 包**与多语言 `Setup.exe`。
>   - **类 Screen Studio 自动缩放录屏 + 一键导 GIF**：支持点击自动放大、裁剪、0.75×–2× 变速、手动关键帧与可选 HTTP TTS 字幕混流。
>   - **加密存储与双端 CLI**：本地 API 密钥采用 macOS AES-256-GCM / Windows DPAPI 加密；支持 `brew install --cask congxiao9399/tap/lucidshot` 一行安装及双端 `redact` / `ocr --json` 命令行自动化。
> - 项目演示：
>
> ![LucidShot Demo](https://raw.githubusercontent.com/congxiao9399/LucidShot/main/docs/assets/lucidshot-showcase.gif)

---

## 2. Hacker News (`Show HN`)
**Best time to post:** Tue–Thu, 8:00–10:30 AM US Eastern Time.

**Title:**
> Show HN: LucidShot – Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & OCR (zero Electron)

**Body:**
> Hi HN,
>
> I open-sourced **LucidShot v1.3.1** (MIT), a lightweight native desktop workbench for **macOS Universal** (pure Swift / AppKit / SwiftUI / ScreenCaptureKit / Apple Vision) and **Windows 10/11** (C# / .NET 8 WPF / per-monitor mixed-DPI / built-in WinRT OCR) — zero Electron.
>
> I built it because I was tired of paying $130+/yr across CleanShot X + Screen Studio + Snipaste + separate OCR tools (or running Electron wrappers consuming 400+ MB RAM). A few engineering details you might find interesting:
>
> - **Offline Smart PII Auto-Redact (`Z`)**: Runs local OCR + regex/checksum detection right on-device to automatically mosaic or blur API keys (`sk-`, `ghp_`, `AIza`, `AKIA`), DB/broker connection URIs (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), PEM private key headers, JWTs, emails, phone numbers, IPv4 addresses, Luhn cards, and Chinese 18-digit IDs / US SSNs before pasting screenshots into Slack or GitHub issues — plus per-item checkboxes, manual drag boxes, and ReDoS-guarded custom keywords/`/regex/` (including comma quantifiers like `/EMP-\d{2,6}/`).
> - **~15 MB idle RAM on macOS & Encrypted Credentials at Rest**: Apple Vision OCR & barcode detection run inside a short-lived transient subprocess (`VisionWorker`) that exits right after inference so CoreML/GPU memory returns to zero immediately. Optional AI API keys are encrypted at rest via machine-bound AES-256-GCM (`0600`) on macOS and Windows DPAPI (`CurrentUser`) on Windows.
> - **Auto-zoom click-tracking screen recording + 1-click GIF**: Captures cursor samples + clicks, clusters nearby clicks, applies Catmull-Rom cursor smoothing, Trim In/Out, 0.75×–2.0× speed, manual zoom keyframes, pure-Apple `ImageIO` 1-click GIF export on macOS, embedded `MediaElement` playback on Windows, and optional HTTP TTS narration & `.srt` subtitles.
> - **Zero-dependency native OCR, Smart Table & Cross-Platform CLI**: Apple Vision on macOS and built-in Windows 10/11 `Windows.Media.Ocr` on Windows — plus global `lucidshot` CLI via Homebrew (`brew install --cask congxiao9399/tap/lucidshot`) and Windows `LucidShot.exe` supporting both `redact` and `ocr <in.png> [--json]`, Beautify corner watermarks, and 10 live languages (incl. Arabic RTL).
>
> Prebuilt macOS Universal `.dmg` (~6.9 MB) and Windows `Setup.exe` / portable `.zip` / ~6.9 MB Lite `.zip` are in GitHub Releases. Happy to answer questions about the Swift / .NET architecture or take feature feedback!
>
> Repo: https://github.com/congxiao9399/LucidShot
> Website & Video Demo: https://congxiao9399.github.io/LucidShot/

---

## 3. Reddit (`r/macapps`, `r/windows`, `r/opensource`, `r/SideProject`)
*Upload `docs/assets/lucidshot-showcase.mp4` as a **native Reddit video post** (3–5× higher impressions than text posts) and paste the comment below immediately after posting.*

**Title (`r/macapps`):**
> I open-sourced LucidShot v1.3.1 (MIT): ~15 MB native Swift alternative to CleanShot X + Screen Studio + Snipaste with Offline PII Auto-Redact (`Z`), Auto-Zoom Recording & 1-Click GIF, Homebrew Tap & global OCR/Redact CLI

**Title (`r/windows` / `r/opensource`):**
> LucidShot v1.3.1 (MIT Open Source): Native macOS & Windows screenshot, offline PII auto-redact, auto-zoom recorder & built-in Windows OCR — zero Electron, mixed-DPI native, ~7 MB Lite build, 10 languages

**Top Comment:**
> Hey everyone! I just shipped **LucidShot v1.3.1** under the MIT license for **macOS 14+ Universal (Apple Silicon & Intel)** and **Windows 10/11 (native .NET 8 WPF)**.
>
> Highlights:
> - **One-click Offline PII Auto-Redact (`Z`)**: Auto-mosaics API keys, DB connection URIs (`postgres://`/`redis://`), PEM headers, JWTs, emails, phone numbers, IPs, Luhn cards & ID/SSNs — with per-item checkboxes, drag-to-redact manual boxes, and ReDoS-safe custom keywords/`/regex/`
> - **Local-first & Encrypted at Rest**: Core tools work 100% offline; optional AI keys are encrypted with AES-256-GCM (macOS) / Windows DPAPI (Windows)
> - Smart window snapping + mixed-DPI multi-monitor precision + 8× magnifier + HEX picker + 11 vector annotation tools (`Shift` lock) + scrolling capture HUD
> - Floating pins with scroll zoom, opacity & click-through Ghost mode
> - One-click Beautify Studio (6 backdrops, shadows, aspect ratios & optional corner watermark)
> - Screen Studio-style Auto-Zoom recording + Trim In/Out + 0.75×–2.0× speed + manual zoom keyframes + 1-click Auto-Zoom GIF export + embedded Windows player + optional TTS subtitles
> - Built-in Offline OCR & Smart Table extraction (Excel CSV/TSV) + cross-platform `ocr` & `redact` CLI (`lucidshot ocr shot.png --json`) + 10-language image translation + streaming AI Vision chat (DeepSeek/Gemini/OpenAI/OpenRouter/offline Ollama)
> - Install on macOS in 1 line (includes global `lucidshot` CLI): `brew install --cask congxiao9399/tap/lucidshot`
>
> Free downloads (Universal `.dmg`, multilingual Windows `Setup.exe`, portable `.zip`, ~7 MB Lite `.zip`): https://github.com/congxiao9399/LucidShot/releases/latest
> Source code: https://github.com/congxiao9399/LucidShot

---

## 4. X / Twitter Launch Thread (Attach `lucidshot-showcase.mp4` to Tweet 1!)

**Tweet 1 (Hook + Native Video):**
> I got tired of paying $130+/yr for 4 separate screenshot & recording apps — so I open-sourced LucidShot v1.3.1 (MIT) for macOS & Windows.
>
> Pure Swift (~15 MB idle RAM) + native .NET 8 WPF. Zero Electron.
>
> • Press Z → 100% offline PII auto-redact (API keys, DB URIs, PEM, JWTs, cards, IDs)
> • Auto-zoom screen recording + Trim, Speed & 1-click GIF
> • Beautify studio + watermark & click-through pins
> • Offline OCR CLI, Smart Table CSV & AI Vision
> • 10 live languages
>
> Code, Homebrew & free downloads 🧵👇
> https://github.com/congxiao9399/LucidShot

**Tweet 2 (Engineering Flex — Attach `docs/assets/showcase-pii-redact.png`):**
> My favorite feature as a dev: Offline Smart PII Auto-Redact (`Z`).
>
> Before pasting a terminal, DB config, or billing screenshot into Slack or GitHub Issues, press `Z`:
> - Auto-detects `sk-`, `ghp_`, `postgres://`, PEM keys, JWTs, emails, phones, IPs, Luhn cards & SSN/IDs locally
> - Toggle individual items, drag manual blur boxes, or add `/EMP-\d{2,6}/` regex
> - Also works from CLI: `lucidshot redact in.png out.png` & `lucidshot ocr in.png --json`

**Tweet 3 (Zero Electron Architecture):**
> Why pure native instead of Electron?
>
> On macOS, Apple Vision OCR runs inside a transient `VisionWorker` subprocess that exits right after inference so CoreML/GPU memory returns to zero immediately → **~15 MB idle RAM**, with AES-256-GCM encrypted local credentials.
>
> On Windows, native .NET 8 WPF gives mixed-DPI precision, built-in WinRT OCR, DPAPI-encrypted keys, embedded MP4 playback, and a **~7 MB Lite ZIP**.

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

## 5. V2EX（`分享创造` 节点）

**标题：**
> 开源了一个原生双端截图 + 离线隐私自动打码 + 自动缩放录屏神器 LucidShot v1.3.1（macOS Swift 仅 15MB / Windows .NET 8，MIT）

**正文：**
> 之前在 Mac 和 Windows 间来回切换，CleanShot X + Screen Studio + Snipaste 一套下来一年要 ¥1,000+，套壳 Electron 工具又动辄几百 MB 内存；而且写周报、发 GitHub Issue 截屏时老担心把 API Key、数据库连接串、私钥、手机号或内网 IP 漏出去。
>
> 干脆把自己打磨了很久的工具彻底重构独立，以 **MIT 协议** 正式开源了 **`LucidShot v1.3.1`**，同步支持 **macOS 通用版（Apple Silicon + Intel）** 与 **Windows 10/11 原生版**。
>
> - GitHub 仓库：https://github.com/congxiao9399/LucidShot
> - 10 国语言官网 & 完整演示视频：https://congxiao9399.github.io/LucidShot/
>
> **v1.3.1 核心亮点：**
> 1. **按 `Z` 一键离线智能隐私脱敏**：100% 本地检测并打码 `sk-`/`ghp_`/`AIza`/`AKIA` 密钥、数据库连接串（`postgres://`/`mysql://`/`redis://`）、PEM 私钥头、JWT、邮箱、手机号、IPv4、银行卡号及 18 位身份证号/SSN；支持逐条勾选防误杀、画布拖拽补打码、带 ReDoS 防护的自定义 `/regex/`，以及双端 CLI 批量脱敏与离线 `ocr --json`。
> 2. **极致轻量纯原生 + 加密存储**：macOS 纯 Swift 编写，通过短生命周期独立 `VisionWorker` 子进程跑 Apple Vision OCR，用完即退出释放 ML/GPU 内存，常驻仅 **~15 MB**；Windows 纯 C# .NET 8 WPF（多屏混合 DPI 精准适配，提供 **~7 MB 超轻 Lite 版**与多语言 `Setup.exe`）。本地可选 API 密钥采用 macOS AES-256-GCM / Windows DPAPI 加密落盘。
> 3. **类 Screen Studio 自动缩放录屏 + 一键导 GIF**：点击聚簇平滑缩放、裁剪首尾、0.75×–2× 变速、手动关键帧；macOS 原生零 ffmpeg 依赖一键导 GIF，Windows 内置视频播放器回放，还支持对接自定义 HTTP TTS 配音与 `.srt` 字幕。
> 4. **全能视觉工作台**：窗口/控件吸附 + 8× 放大镜取色 + 11 种矢量标注（支持 `Shift` 锁定）+ 悬浮穿透贴图 + 6 档渐变美化与角标水印 + 双端内置离线 OCR/智能表格导出 CSV + 原位译图 + AI 识图（内置 DeepSeek / Gemini / OpenAI / OpenRouter / 本地 Ollama）+ 10 国语言热切换。
>
> **快速安装：**
> - macOS（Homebrew 一行装好，自动清隔离属性并软链全局 `lucidshot` 命令）：
>   `brew install --cask congxiao9399/tap/lucidshot`
> - Windows & 直链安装包（支持自动加 PATH 的 `Setup.exe` / 便携 ZIP / 7MB Lite ZIP / 通用 `.dmg`）：
>   https://github.com/congxiao9399/LucidShot/releases/latest
>
> v1.4 公开路线图投票已置顶在 Issues #1（Linux 支持 / 摄像头画中画 / Raycast 插件等），欢迎大家试用、提建议，觉得好用欢迎点个 ⭐ Star 支持一下！

---

## 6. 小红书 / 即刻 / B站竖屏 / 抖音 直接发布包

- **图文笔记（推荐首推！直接上传已做好的 4 张 3:4 高清卡片）**：
  - 图 1：`docs/marketing/xhs-01-cover.png`（主封面：告别每年 ¥1,000+ 订阅）
  - 图 2：`docs/marketing/xhs-02-compare.png`（横向硬核对比：1 个替代 4 款收费软件）
  - 图 3：`docs/marketing/xhs-03-pii-redact.png`（核心爆点：按 `Z` 一键离线隐私自动打码）
  - 图 4：`docs/marketing/xhs-04-install.png`（自动缩放录屏 + Homebrew/Windows 安装指南）
- **短视频笔记（B站竖屏 / 小红书视频 / 抖音 / YouTube Shorts）**：
  - 直接上传 `docs/marketing/lucidshot-vertical-9x16.mp4`（1080×1920 竖屏，20 秒完整功能实录）

**爆款标题备选（任选其一）：**
1. 《告别每年 1000+ 订阅！我把 4 款收费效率神器开源成了一个 15MB 原生工具》
2. 《打工人/程序员必装！截图按 Z 自动打码密钥手机号身份证，免费开源无广告（Mac+Win）》
3. 《CleanShot X + Screen Studio 免费平替开源了！零 Electron 常驻仅 15MB》

**小红书 / 即刻正文文案（直接复制）：**
> 每次给同事发截图都要手动糊掉手机号、身份证、数据库密码和 API 密钥？想录个自动缩放演示视频还要每年花 $89 买 Screen Studio？
>
> 把我自己一直在用的原生效率工具 **LucidShot v1.3.1** 彻底重构以 MIT 协议免费开源了！支持 **macOS（M芯片+Intel通用）** 和 **Windows 10/11**，全程零 Electron，Mac 常驻内存仅 **~15MB**！
>
> ✅ **截图按 `Z` 一键离线隐私打码**：自动识别 API 密钥 / 数据库连接串 / 邮箱 / 手机号 / 银行卡 / 身份证，还能逐条勾选、手动画框和自定义正则，100% 不联网！
> ✅ **类 Screen Studio 自动缩放录屏**：点击自动平滑放大、支持裁剪变速，Mac 还能一键导出自动缩放 GIF！
> ✅ **11 种矢量标注 + 悬浮穿透贴图 + 一键渐变美化加水印**
> ✅ **双端内置离线 OCR + 表格一键导 Excel CSV + 10 国语言译图 + AI 识图（DeepSeek / Gemini / 本地 Ollama，密钥本地加密保存）**
>
> 👇 获取方式（完全免费开源）：
> 🔹 GitHub 搜索：**`congxiao9399/LucidShot`**
> 🔹 Mac 终端一行安装：`brew install --cask congxiao9399/tap/lucidshot`
> 🔹 Windows 直接在 Releases 下安装版或 7MB 轻量版！
>
> 开源维护不易，觉得好用欢迎去 GitHub 点颗 ⭐ Star 支持一下！有想加的新功能也可以直接在评论区告诉我～
>
> `#效率神器 #Mac必备软件 #Windows软件 #开源项目 #程序员效率 #截图工具 #录屏软件 #AI工具 #打工人效率`

---

## 7. 掘金 / 知乎 / 少数派 / Dev.to 技术深挖文章模板

**标题：**
> 《为什么我放弃 Electron，用纯 Swift + .NET 8 开源了仅 15MB 的截图、离线隐私打码与自动缩放录屏工具 LucidShot》

**正文（可直接发布）：**
> 做开发和写技术文档的人，桌面常驻最久的往往是截图、贴图、录屏和 OCR 工具。但一直有个很难受的取舍：要么花 ¥1,000+/年 同时订阅 CleanShot X + Screen Studio + Snipaste，要么忍受动辄吃掉 400MB 内存的 Electron 套壳。
>
> 最近我把自用的工具彻底重构，以 MIT 协议开源了 **`LucidShot v1.3.1`**（macOS Universal + Windows 10/11 原生版）：
> - GitHub：https://github.com/congxiao9399/LucidShot
> - 官网演示：https://congxiao9399.github.io/LucidShot/
>
> 分享 4 个在工程落地中特别有意思的设计细节：
>
> ### 1. 为什么 macOS 跑 Apple Vision OCR 后常驻仍只有 ~15 MB？
> 很多原生 macOS App 一旦在主进程调用一次 `VNRecognizeTextRequest`，CoreML/ANE 模型常驻就会把 RSS 内存永久推高到 250–400 MB。LucidShot 把 Apple Vision 识别隔离开，放进短生命周期子进程 `VisionWorker` 中执行，识别完成返回归一化文本框后立即退出，操作系统 100% 回收 ML/GPU 显存，菜单栏常驻稳定在 ~15 MB。
>
> ### 2. 发截图前按 `Z` 一键离线隐私自动打码（含防误报与 ReDoS 防护）
> 本地 OCR 拿到每个词块的归一化坐标后，离线流水线依次匹配：PEM 私钥头、数据库连接串（`postgres://` / `mysql://` / `mongodb+srv://` / `redis://`）、JWT、常见云/AI API Key（`sk-` / `ghp_` / `AIza` / `AKIA`）、邮箱、18 位中国身份证（ISO 7064:1983 MOD 11-2 校验）、美国 SSN、Luhn 校验银行卡号、IPv4（自动跳过 `v1.3.1` 版本号）及手机号；并支持用户自定义关键词和 `/EMP-\d{2,6}/` 正则（内置嵌套量词 ReDoS 拦截）。
>
> ### 3. 零弹窗的本地加密密钥管理
> ad-hoc 自签名的开源 macOS App 如果把 API Key 存进系统 Keychain，每次 `brew upgrade` 都会因为 CDHash 变化疯狂弹窗要求输入密码。LucidShot v1.3.1 在 macOS 采用硬件 `IOPlatformUUID` 绑定的 `CryptoKit` AES-256-GCM 加密 `0600` 文件，在 Windows 采用零依赖原生 `crypt32.dll` DPAPI（`CurrentUser`），兼顾安全性与零弹窗体验。
>
> ### 4. 双端原生 CLI 自动化（无缝接入 Raycast / Alfred / PowerShell）
> ```bash
> # macOS 一行安装（自动清除隔离属性并软链全局 lucidshot 命令）
> brew install --cask congxiao9399/tap/lucidshot
>
> # 命令行直接跑离线脱敏或离线 OCR JSON 提取
> lucidshot redact secrets.png clean.png --style mosaic --custom "acme,/EMP-\d{2,6}/"
> lucidshot ocr invoice.png --json
> ```
>
> 项目完全开源免费（MIT），欢迎试用、提 PR 或点颗 ⭐ Star 支持！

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

## 9. High-ROI External Directory Status

| Target Directory | Audience / Stars | Status & Rules |
| :--- | :---: | :--- |
| **`jaywcjlove/awesome-swift-macos-apps`** | 1.9k ⭐ | ✅ **MERGED** (`#517`) |
| **`521xueweihan/HelloGitHub`** | 199.6k ⭐ | 🟡 **OPEN** (`#5599`) |
| **`jaywcjlove/awesome-mac`** | 122.1k ⭐ | 🟡 **OPEN** (`#7090`) |
| **`ruanyf/weekly`** | 111.8k ⭐ | 🟡 **OPEN** (`#16631`) |
| **`serhii-londar/open-source-mac-os-apps`** | 52.7k ⭐ | 🟡 **OPEN** (`#3405`) |
| **`GitHubDaily/GitHubDaily`** | 48.8k ⭐ | ⚡ 1-click Issue ready in Launch Center |
| **`iCHAIT/awesome-macOS`** | 19.6k ⭐ | ⚡ Branch `add-lucidshot` pushed — 1-click PR ready |
| **AlternativeTo & OpenAlternative.co** | High Google SEO | List as free MIT alternative to CleanShot X, Screen Studio & Snipaste |
| **`0PandaDEV/awesome-windows`** | 3.3k ⭐ | Submit once repo crosses **50 GitHub Stars** |
| **`microsoft/winget-pkgs`** | Official WinGet | Submit `packaging/winget/congxiao9399.LucidShot.yaml` |
