<div align="center">

# LucidShot

**原生 Swift（macOS）与 .NET 8 WPF（Windows）打造的超轻量全能截图、自动缩放录屏、离线 OCR、原位译图与 AI 识图工作台 —— 零 Electron 膨胀，内置 10 国语言。**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=下载安装包)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)

🌐 [English](README.md) · **简体中文** · [繁體中文](docs/i18n/README_zh-TW.md) · [日本語](docs/i18n/README_ja.md) · [한국어](docs/i18n/README_ko.md) · [Español](docs/i18n/README_es.md) · [Français](docs/i18n/README_fr.md) · [Italiano](docs/i18n/README_it.md) · [Deutsch](docs/i18n/README_de.md) · [العربية](docs/i18n/README_ar.md)

🔗 [**项目官网**](https://congxiao9399.github.io/LucidShot/) · [**下载 macOS / Windows 安装包**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**观看高清完整演示视频 (MP4)**](docs/assets/lucidshot-showcase.mp4)

<br />

<img src="docs/assets/lucidshot-showcase.gif" alt="LucidShot 全功能完整展示 — 截图、标注、美化、自动缩放录屏、OCR、表格提取、译图、AI 识图与 10 国语言" width="880" />

*全功能演示：智能截图与 11 种标注工具 → 一键美化工作室 → 自动缩放录屏与 SRT 字幕 → 离线 OCR 与智能表格提取 → 原位译图与 AI 多模态问答 → 10 国语言免重启切换（macOS & Windows）。*

</div>

---

## 为什么选择 LucidShot？

市面上的截图录屏工具往往让你两难：要么花几百美元同时订阅多款闭源付费软件（CleanShot X + Screen Studio + Snipaste + OCR），要么忍受动辄占用 400+ MB 内存的 Electron 套壳工具。

**LucidShot** 完全免费、MIT 开源，且在两大桌面平台均采用**纯原生架构**：
- **macOS 版（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：独创短生命周期 `VisionWorker` 子进程，识别完即刻释放 ML/GPU 内存，主菜单栏常驻仅 **~15 MB 内存**。
- **Windows 版（`C# + .NET 8 WPF + Win32/DWM`）**：零 Electron 负担，支持多屏高 DPI 截图、系统托盘、全局热键，提供免安装便携 `.zip` 与向导式 `Setup.exe` 安装包。

### 横向功能对比

| 核心能力 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **支持平台** | **macOS & Windows** | 仅 macOS | 仅 macOS | macOS & Win | 仅 Windows |
| **价格与协议** | **免费 · MIT 开源** | 付费订阅 | 付费订阅 | 免费/收费 | 免费 · GPL |
| **智能吸附 + 11 种标注 + 放大镜取色** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **悬浮置顶贴图 + 鼠标穿透幽灵模式** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **一键美化工作室（6 档渐变背景）** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **点击自动缩放高清录屏（类 Screen Studio）** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **离线 OCR + 表格提取导出 CSV/Excel** | ✅ | 仅 OCR | ❌ | ❌ | 需插件 |
| **原位译图 + 多模态 AI 识图流式问答** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 国语言热切换（含阿拉伯语 RTL）** | ✅ | 仅英文 | 仅英文 | 多语言 | 多语言 |

---

## 全功能界面一览

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-capture-overlay.png" alt="智能截图与 11 种标注工具" />
      <sub><b>1. 智能截图与 11 种标注工具（<code>⌥A</code> / <code>Alt+A</code>）</b><br />窗口/控件吸附、8× 像素放大镜与 HEX 取色、箭头、序号 ①②、荧光笔、马赛克与贴纸</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/beautify-studio.png" alt="一键截图美化工作室" />
      <sub><b>2. 一键美化工作室（<code>U</code>）</b><br />6 档高级渐变背景、圆角、边距、阴影与 5 种常用比例预设</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-light.png" alt="自动缩放录屏工作室（浅色）" />
      <sub><b>3. 自动缩放录屏工作室 — 浅色磨砂（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />点击自动聚簇缩放、丝滑矢量光标、点击波纹、SRT 字幕轴与可选 TTS 配音</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-dark.png" alt="自动缩放录屏工作室（暗夜）" />
      <sub><b>4. 自动缩放录屏工作室 — 暗夜极客</b><br />自适应深色主题，录后无损更换背景/缩放重渲染</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-ocr.png" alt="离线 OCR 与二维码识别" />
      <sub><b>5. 离线 OCR 与扫码识别（<code>O</code>）</b><br />毫秒级离线多语种文字提取与二维码直达链接</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/showcase-table.png" alt="智能表格提取" />
      <sub><b>6. 智能表格提取（<code>E</code>）</b><br />一键还原截图表格结构，复制 TSV / Markdown 或导出 Excel CSV</sub>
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
      <sub><b>9. macOS 设置中心与 10 国语言热切换</b><br />默认英文，免重启秒切 10 国语言（含阿拉伯语 RTL 布局）</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/windows-settings-light.png" />
        <img src="docs/assets/windows-settings-light.png" alt="Windows 原生 WPF 版本" />
      </picture>
      <sub><b>10. 原生 Windows 10/11 版（.NET 8 WPF）</b><br />零 Electron · 系统托盘、全局热键与完整 10 国语言体验</sub>
    </td>
  </tr>
</table>

---

## 核心功能亮点

### 10 国语言原生界面（默认英文 · 实时热切换）
- 首次启动默认为 **English**，随时可在「**偏好设置 → 通用 → 界面语言**」或「**菜单栏 / 系统托盘 → Language**」中免重启实时切换。
- 完整覆盖 **10 种主流语言**：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية`（完整支持阿拉伯语从右向左 RTL 布局）

### 精准截图、标注与悬浮贴图
- **智能吸附（`Tab`）**：自动吸附窗口与 macOS UI 控件；支持矩形/圆形选区（`X`）、复用上次选区（`Q`）、3 秒 / 5 秒延时截图、滚动长截图（`W`，macOS）、8× 像素放大镜与 HEX 取色（`C`）。
- **11 种标注工具**：点选移动（`D`）、矩形（`R`）、椭圆（`C`）、箭头（`V`）、画笔（`B`）、荧光笔（`H`）、序号标记（`N`）、文字（`T`）、170+ 表情与自定义贴纸（`K`）、像素马赛克（`M`）、高斯模糊（`F`）及撤销（`⌘Z` / `Ctrl+Z`）。
- **悬浮置顶贴图（`P`）**：滚轮缩放、`Option/Alt + 滚轮` 调透明度、缩点边缘停靠（`M`）以及鼠标穿透幽灵模式（`X` / 全局退出 `⌥⇧X` 或 `Alt+Shift+X`）。

### 自动缩放录屏（`⌥⇧R` / `Alt+Shift+R`）与 GIF 录制（`I`）
- **类 Screen Studio 自动缩放**：点击自动聚簇、Catmull-Rom 丝滑光标平滑、点击波纹、零黑边视口夹紧、渐变画布衬底与录后无损重渲染。
- **可选自定义 HTTP TTS 解说配音**：支持对接任意自建本地/局域网 HTTP TTS 服务，生成配音与 UTF-8 `.srt` 字幕并以原声 `-18 dB` 自动闪避混流（[`docs/TTS_SERVER_API.md`](docs/TTS_SERVER_API.md)）。

### 离线 Vision 识别、原位翻译、AI 问答与云盘归档
- **离线 OCR（`O`）与智能表格提取（`E`）**：快速提取文字、二维码并导出 TSV / CSV / Markdown 表格。
- **原位译图（`L`）与多模态 AI 问答（`A`）**：免 Key 极速翻译 + 内置 **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter** 与 **本地离线 Ollama** 预设。
- **离线全文检索画廊与 Google Drive 同步（`G`）**：本地自动 OCR 索引搜图，自动探测本机 Google Drive 目录按月归档（`LucidShot Captures/YYYY-MM/`）。

---

## 下载与安装

### macOS（macOS 14+ Apple Silicon）
1. 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载 **`LucidShot-<version>.dmg`**。
2. 将 **`LucidShot.app`** 拖入 **`Applications`（应用程序）**。
3. 开源社区版采用 ad-hoc 自签名，首次启动前请执行一次命令移除隔离属性：
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. 启动 **LucidShot** 并在「系统设置 → 隐私与安全性」中开启「录屏与系统录音」（建议同时开启「辅助功能」）。

### Windows（Windows 10/11 x64）
- **安装版（推荐）**：前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载 **`LucidShot-<version>-win-x64-Setup.exe`** 双击安装（已自包含运行环境，无需额外装 .NET）。
- **绿色便携版**：下载 **`LucidShot-<version>-win-x64-portable.zip`**，解压后直接双击 **`LucidShot.exe`**。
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
| 置顶贴图 / 美化 / 录 GIF / 自动缩放 MP4 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / 提表格 / 译图 / AI 识图问答 | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| 存 Google Drive / 存本地 / 复制到剪贴板 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 隐私与本地存储

- 所有历史截图、OCR 索引、录屏与 API 密钥均 **100% 纯本地保存**（macOS 位于 `~/Library/Application Support/LucidShot/`，Windows 位于 `%APPDATA%\LucidShot\`）。
- 截图、标注、美化、贴图、GIF/MP4 录屏与离线 OCR 均**无需联网**。
- 仅在你主动发起 AI 识图、在线翻译或自建 TTS 请求时才会访问网络。

---

## 支持与参与贡献

如果 LucidShot 帮到了你或为你省下了昂贵的付费软件订阅费，欢迎点亮右上角 ⭐ **Star** 支持我们，也欢迎分享给身边的开发者朋友！

- 💬 讨论与建议：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 问题反馈与新需求：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 贡献指南：[`CONTRIBUTING.md`](CONTRIBUTING.md)

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
