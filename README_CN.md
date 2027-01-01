<div align="center">

<img src="docs/assets/app-icon.png" width="92" height="92" alt="LucidShot 图标" />

# LucidShot

**1 个免费开源的原生工具，替代每年 ¥1,000+ 的 CleanShot X + Screen Studio + Snipaste + OCR 组合。**
*纯 Swift（macOS 通用版，常驻 ~15 MB）与原生 .NET 8 WPF（Windows 10/11，零 Electron）打造 —— 内置一键离线隐私自动打码（`Z`）、自动缩放录屏与一键 GIF、10 国语言热切换。*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=总下载量)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=下载安装包)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_通用版-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_原生版-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)

🌐 [English](README.md) · **简体中文** · [繁體中文](docs/i18n/README_zh-TW.md) · [日本語](docs/i18n/README_ja.md) · [한국어](docs/i18n/README_ko.md) · [Español](docs/i18n/README_es.md) · [Français](docs/i18n/README_fr.md) · [Italiano](docs/i18n/README_it.md) · [Deutsch](docs/i18n/README_de.md) · [العربية](docs/i18n/README_ar.md)

🔗 [**项目官网**](https://congxiao9399.github.io/LucidShot/) · [**下载 macOS / Windows 安装包**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**观看高清完整演示视频 (MP4)**](docs/assets/lucidshot-showcase.mp4) · [**新功能投票 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="docs/assets/lucidshot-showcase.gif" alt="LucidShot 全功能完整展示 — 截图、隐私脱敏、美化水印、自动缩放录屏、OCR、表格提取、译图、AI 识图与 10 国语言" width="880" />

*全功能演示：智能截图与矢量标注 → 一键离线智能隐私脱敏（`Z`）→ 美化工作室与签名水印 → 自动缩放录屏与一键导 GIF → 离线 OCR 与智能表格 → 原位译图与 AI 问答 → 10 国语言热切换（macOS & Windows）。*

</div>

> **⚡ 10 秒快速安装体验：**
> - **macOS（Homebrew 一行命令，自动放行隔离属性并软链全局 `lucidshot` CLI）：** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 与直链安装包：** 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载 `Setup.exe`、`~7 MB 轻量 Lite ZIP`、`便携 ZIP` 或 `macOS 通用 .dmg`
> - ⭐ **觉得好用的话，欢迎点亮右上角 Star** —— 让更多开发者告别高价订阅与臃肿 Electron 工具！

---

## 为什么选择 LucidShot？

市面上的截图录屏工具往往让你两难：要么花几百美元同时订阅多款闭源付费软件（CleanShot X + Screen Studio + Snipaste + OCR），要么忍受动辄占用 400+ MB 内存的 Electron 套壳工具。

**LucidShot** 完全免费、MIT 开源，且在两大桌面平台均采用**纯原生架构**：
- **macOS 版（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：通用二进制（Apple Silicon & Intel），独创短生命周期 `VisionWorker` 子进程，识别完即刻释放 ML/GPU 内存，主菜单栏常驻仅 **~15 MB 内存**，附官方 Homebrew Tap 与全局 `lucidshot` CLI。
- **Windows 版（`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`）**：零 Electron 负担，支持多屏高 DPI（125%–250%）精准截图、系统内置离线 OCR、内置视频播放、CLI 子命令、便携 `.zip`、~7 MB 轻量 Lite 包与 `Setup.exe` 安装包。

### 横向功能对比

| 核心能力 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **支持平台** | **macOS 通用版 & Win** | 仅 macOS | 仅 macOS | macOS & Win | 仅 Windows |
| **价格与协议** | **免费 · MIT 开源** | 付费订阅 | 付费订阅 | 免费/收费 | 免费 · GPL |
| **离线智能隐私脱敏（`Z`）+ 自定义正则** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **智能吸附 + 11 种矢量标注 + 放大镜** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **悬浮置顶贴图 + 鼠标穿透幽灵模式** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **美化工作室 + 右下角签名水印** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **自动缩放录屏 + 裁剪变速与一键 GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **系统自带离线 OCR + 表格导出 CSV** | ✅ 双端内置 | 仅 OCR | ❌ | ❌ | 需插件 |
| **原位译图 + 多模态 AI 识图流式问答** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 国语言热切换（含阿拉伯语 RTL）** | ✅ | 仅英文 | 仅英文 | 多语言 | 多语言 |

---

## 全功能界面一览

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-capture-overlay.png" alt="智能截图与 11 种矢量标注工具" />
      <sub><b>1. 智能截图与矢量标注工具（<code>⌥A</code> / <code>Alt+A</code>）</b><br />窗口/控件吸附、8× 像素放大镜与 HEX 取色、填充矢量箭头、<code>Shift</code> 正形锁定、序号 ①② 与模糊</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-pii-redact.png" alt="一键智能隐私自动脱敏" />
      <sub><b>2. 智能隐私自动脱敏（<code>Z</code>）—— 100% 本地离线</b><br />自动检测密钥/JWT/邮箱/手机/IP/卡号，支持逐项勾选、手动框选与自定义关键词/正则</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/beautify-studio.png" alt="一键截图美化工作室" />
      <sub><b>3. 美化工作室与角落水印（<code>U</code>）</b><br />6 档高级渐变背景、圆角、阴影、5 种画幅比例与可选右下角个人/品牌签名水印</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-light.png" alt="自动缩放录屏工作室" />
      <sub><b>4. 自动缩放录屏工作室（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />点击自动缩放、裁剪、0.75×–2× 变速、手动关键帧、一键导出 GIF 与可选 TTS 配音</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-ocr.png" alt="离线 OCR 与二维码识别" />
      <sub><b>5. 系统内置离线 OCR 与扫码识别（<code>O</code>）</b><br />macOS Apple Vision 与 Windows 10/11 原生 OCR，零外挂依赖</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-table.png" alt="智能表格提取" />
      <sub><b>6. 智能表格提取（<code>E</code>）</b><br />macOS 与 Windows 双端还原表格结构，一键复制 TSV / Markdown 或导出 Excel CSV</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-translate.png" alt="原位与双语对照译图" />
      <sub><b>7. 原位与双语对照译图（<code>L</code>）</b><br />支持 10 种目标语言，免 Key 极速模式或 AI 视觉大模型直译</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-ai-vision.png" alt="多模态 AI 识图问答" />
      <sub><b>8. 多模态 AI 识图问答（<code>A</code>）</b><br />流式思考过程展示，内置 DeepSeek / Gemini / OpenAI / OpenRouter / 本地 Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/settings-light.png" />
        <img src="docs/assets/settings-light.png" alt="macOS 偏好设置与 10 国语言实时切换" />
      </picture>
      <sub><b>9. macOS 通用版与 10 国语言热切换</b><br />Apple Silicon &amp; Intel 通用二进制 · Homebrew 一键装 · 全局 <code>lucidshot</code> CLI 与内置更新检查</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/windows-settings-light.png" />
        <img src="docs/assets/windows-settings-light.png" alt="Windows 原生 WPF 版本" />
      </picture>
      <sub><b>10. 原生 Windows 10/11 版（.NET 8 WPF）</b><br />零 Electron · 高 DPI 精准适配、WinRT 离线 OCR、滚动浮窗 HUD、内置视频播放与 ~7 MB 轻量包</sub>
    </td>
  </tr>
</table>

---

## 核心功能亮点

### 智能隐私自动脱敏（`Z`）—— 100% 本地离线
- 截图分享到微信、飞书、Slack、GitHub Issue 前一键按 **`Z`**，本地自动识别 **API 密钥**（`sk-`、`ghp_`、`AIza`、`AKIA`、`xoxb-`）、**数据库连接串**（`postgres://`、`mysql://`、`mongodb+srv://`、`redis://`）、**PEM 私钥头**、**JWT 令牌**、**邮箱**、**手机号**、**IPv4 地址**、**Luhn 校验银行卡号**以及 **18 位中国身份证号（ISO 7064 校验）/ 美国 SSN**。
- macOS 与 Windows 双端精细控制：**像素马赛克 / 高斯模糊 / 纯色遮挡条** 实时切换、**逐条检测项单独勾选**（误报秒取消）、**预览图直接拖拽手动画框补打码**（支持撤销框选）、带 ReDoS 防护的**自定义敏感词 / `/正则/`**（完整支持 `/EMP-\d{2,6}/` 等带逗号量词）以及一键对比原图。

### 10 国语言原生界面（默认英文 · 跟随系统深浅色 · 实时热切换）
- 首次启动默认为 **English** 并跟随系统明暗主题，随时可在「**偏好设置 → 通用 → 界面语言**」或「**菜单栏 / 系统托盘 → Language**」中免重启实时切换。
- 完整覆盖 **10 种主流语言**（711 条词条 100% 翻译覆盖）：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية`（完整支持阿拉伯语从右向左 RTL 布局）

### 精准截图、矢量标注、美化水印与悬浮贴图
- **智能吸附（`Tab`）与 Windows 混合高 DPI 适配**：自动吸附窗口与 macOS UI 控件；Windows 多屏不同缩放比（125%–250%）逐屏精准定位零偏移；支持矩形/圆形选区（`X`）、复用上次选区（`Q`）、延时截图、带实时页数与「停止并拼接」浮窗 HUD 的滚动长截图（`W`），以及 8× 放大镜取色（`C`）。
- **11 种矢量标注工具**：点选（`D`）、矩形（`R`，按住 `Shift` 画正方形）、椭圆（`C`，按住 `Shift` 画正圆）、填充矢量箭头（`V`，按住 `Shift` 锁 45°）、画笔（`B`）、荧光笔（`H`）、序号（`N`）、文字（`T`）、170+ 贴纸（`K`）、马赛克（`M`）、高斯模糊（`F`）及撤销（`⌘Z` / `Ctrl+Z`）。
- **美化工作室（`U`）与悬浮贴图（`P`）**：6 档渐变背景、5 种画幅比例、**可选右下角签名水印**、置顶贴图滚轮缩放、透明调节、缩点边缘停靠（`M`）以及鼠标穿透幽灵模式（`X` / 全局退出 `⌥⇧X` 或 `Alt+Shift+X`）。

### 自动缩放录屏（`⌥⇧R` / `Alt+Shift+R`）与一键导出自动缩放 GIF
- **类 Screen Studio 自动缩放 + 剪辑变速**：点击自动聚簇、Catmull-Rom 光标平滑、点击波纹、**头尾裁剪（In/Out）**、**倍速调节（`0.75×`–`2.0×`）**、**手动缩放关键帧**、macOS 录屏工作室**纯原生一键导出自动缩放 GIF**，以及 Windows **内置 `MediaElement` 视频循环播放**。
- **可选自定义 HTTP TTS 解说配音**：支持对接任意自建本地/局域网 HTTP TTS 服务，生成配音与 UTF-8 `.srt` 字幕并以原声 `-18 dB` 自动闪避混流（[`docs/TTS_SERVER_API.md`](docs/TTS_SERVER_API.md)）。

### 离线 Vision 识别、原位翻译、AI 问答、双端 CLI 与云盘归档
- **双端系统内置离线 OCR（`O`）与智能表格提取（`E`）**：macOS 使用 Apple Vision，Windows 直接调用系统内置 `Windows.Media.Ocr`（零外挂依赖），支持文字提取、扫码与 Excel CSV / TSV / Markdown 导出。
- **原位译图（`L`）与多模态 AI 问答（`A`）**：免 Key 极速翻译 + macOS/Windows 双端内置 **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter** 与 **本地离线 Ollama** 预设。
- **双端 CLI 自动化（无缝接入 Raycast / Alfred / PowerShell / 脚本）**：
  ```bash
  # macOS（通过 Homebrew 安装后全局自带 lucidshot 命令）
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows（安装版可选自动加入 User PATH，或直接运行 LucidShot.exe）
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **离线全文检索画廊与 Google Drive 同步（`G`）**：本地自动 OCR 索引搜图（菜单栏与 Windows 系统托盘均支持一键查看最近截图），自动探测本机 Google Drive 目录按月归档（`LucidShot Captures/YYYY-MM/`）。

---

## 下载与安装

### macOS（macOS 14+ 通用二进制 — 同时支持 Apple Silicon & Intel）
- **Homebrew 一键安装（推荐，自动清理 quarantine 属性并注册全局 `lucidshot` 命令）：**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **手动下载通用 DMG：**
  1. 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载 **`LucidShot-<version>.dmg`** 并拖入 **`Applications`（应用程序）**。
  2. 开源社区版采用 ad-hoc 自签名，首次启动前执行一次命令移除隔离属性：
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. 启动 **LucidShot** 并在「系统设置 → 隐私与安全性」中开启「录屏与系统录音」。

### Windows（Windows 10/11 x64）
- **安装版（推荐）**：前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载 **`LucidShot-<version>-win-x64-Setup.exe`** 双击安装（自包含运行环境，无需装 .NET）。
- **绿色便携版**：下载 **`LucidShot-<version>-win-x64-portable.zip`**，解压后直接运行 **`LucidShot.exe`**。
- **超轻 Lite 版（~7 MB）**：若电脑已安装 .NET 8 Desktop Runtime，可直接下载 **`LucidShot-<version>-win-x64-lite.zip`**。
- **可选安装 FFmpeg（用于 MP4/GIF 导出）**：
  ```powershell
  winget install Gyan.FFmpeg
  ```

### 从源码构建

<details>
<summary><b>从源码构建 macOS 版（Swift 5.10+）</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # 或 --dmg
swift test
```
</details>

<details>
<summary><b>从源码构建 Windows 版（.NET 8 SDK）</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## 快捷键速查

| 功能 | macOS | Windows |
| :--- | :---: | :---: |
| 开始智能截图 | `⌥ A` | `Alt + A` |
| 全局自动缩放录屏 | `⌥ ⇧ R` | `Alt + Shift + R` |
| 退出全部鼠标穿透贴图 | `⌥ ⇧ X` | `Alt + Shift + X` |
| 切换窗口吸附 / 自由框选 | `Tab` | `Tab` |
| 复用上次选区 / 复制 HEX 色号（选区前） | `Q` / `C` | `Q` / `C` |
| 置顶贴图 / 美化 / 隐私脱敏 / 录 GIF / 自动缩放 MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / 提表格 / 译图 / AI 识图问答 | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| 存 Google Drive / 存本地 / 复制到剪贴板 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 隐私与本地存储

- 所有历史截图、OCR 索引、录屏与 API 密钥均 **100% 纯本地保存**（macOS 位于 `~/Library/Application Support/LucidShot/`，Windows 位于 `%APPDATA%\LucidShot\`）。
- 本地 `credentials.json` 中的 API 密钥采用 **macOS 硬件绑定 AES-256-GCM（`0600` 权限）** 与 **Windows 原生 DPAPI（`CurrentUser`）** 加密落盘，且所有 API 请求均通过 HTTP Header 传递（绝不拼接到 URL 查询参数）。
- 截图、标注、智能隐私脱敏、美化、贴图、GIF/MP4 录屏与离线 OCR 均**无需联网**。
- 仅在你主动发起 AI 识图、在线翻译或自建 TTS 请求时才会访问网络。

---

## 支持、社区与 Star 趋势

如果 **LucidShot** 帮到了你或为你省下了昂贵的付费软件订阅费，欢迎点亮右上角 ⭐ **Star** 支持我们，也欢迎转发给身边的开发者朋友！

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=%E6%8E%A8%E8%8D%90%E4%B8%80%E4%B8%AA%E5%85%8D%E8%B4%B9%E5%BC%80%E6%BA%90%E7%9A%84%E5%8E%9F%E7%94%9F%E5%8F%8C%E7%AB%AF%E6%88%AA%E5%9B%BE%2B%E8%87%AA%E5%8A%A8%E7%BC%A9%E6%94%BE%E5%BD%95%E5%B1%8F%E7%A5%9E%E5%99%A8%20LucidShot%EF%BC%88macOS%20Swift%20%E4%BB%85%2015MB%20%2B%20Windows%20.NET%208%EF%BC%89%EF%BC%8C%E5%86%85%E7%BD%AE%E4%B8%80%E9%94%AE%E7%A6%BB%E7%BA%BF%E9%9A%90%E7%A7%81%E8%87%AA%E5%8A%A8%E6%89%93%E7%A0%81%EF%BC%81&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/%E5%88%86%E4%BA%AB%E5%88%B0-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="分享到 X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/%E5%88%86%E4%BA%AB%E5%88%B0-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="分享到 Reddit" /></a>
</p>

- 🗺️ 公开路线图与新功能投票：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 问题反馈与新需求：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 贡献指南：[`CONTRIBUTING.md`](CONTRIBUTING.md)

<details>
<summary><b>📈 Star 增长曲线（Star History）</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="LucidShot Star History" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
