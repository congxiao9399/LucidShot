<div align="center">

# LucidShot

**原生 Swift 打造的超轻量 macOS 全能截图、自动缩放录屏、离线 OCR、原位译图与 AI 识图工作台。**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.10+](https://img.shields.io/badge/Swift-5.10%2B-F05138?logo=swift&logoColor=white)](https://swift.org/)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=0071E3&label=下载%20DMG)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)
[![CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)

[English](README.md) | **简体中文**

<br />

<img src="docs/assets/auto-zoom-demo.gif" alt="LucidShot 自动缩放录屏效果演示" width="840" />

*点击自动聚簇缩放、Catmull-Rom 丝滑矢量光标、点击波纹动画与渐变画布衬底 —— 纯 Swift + CoreImage 原生渲染。*

</div>

---

## 界面预览

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-light.png" alt="自动缩放录屏工作室（浅色磨砂）" />
      <sub><b>自动缩放录屏工作室 — 浅色磨砂</b><br />录后无损更换背景/圆角重渲染、SRT 字幕时间轴与可选 TTS 配音</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/recording-studio-dark.png" alt="自动缩放录屏工作室（暗夜极客）" />
      <sub><b>自动缩放录屏工作室 — 暗夜极客</b><br />自适应深色主题与零卡顿实时预览</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/beautify-studio.png" alt="一键截图美化工作室" />
      <sub><b>一键截图美化工作室（<code>U</code>）</b><br />6 档渐变背景、圆角、边距、阴影与 5 种输出比例预设</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/assets/settings-light.png" />
        <img src="docs/assets/settings-light.png" alt="LucidShot 设置中心与 10 国语言实时切换" />
      </picture>
      <sub><b>偏好设置与 10 国语言实时切换</b><br />默认英文界面，支持免重启一键切换 10 种语言（含阿拉伯语 RTL 布局）</sub>
    </td>
  </tr>
</table>

---

## 为什么选择 LucidShot？

**LucidShot** 完全采用 **Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision** 原生构建，无 Electron、无冗余依赖。通过独创的短生命周期独立子进程（`VisionWorker`）执行 Apple Vision OCR 与二维码识别，识别完即刻释放全部 ML/GPU 内存，让主菜单栏进程长期保持在 **~15 MB 超轻占用**，同时集成了完整的视觉效率工作流。

---

## 核心功能

### 10 国主流语言界面（默认英文 · 实时热切换）
- 首次启动默认为 **English**，可在「**偏好设置 → 通用 → 界面语言**」或「**菜单栏 → Language**」中**免重启实时切换**。
- 完整内置 **10 种主流语言**：
  - `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية`（完整支持阿拉伯语从右向左 RTL 布局）

### 精准截图与标注
- **窗口与 UI 子控件智能吸附（`Tab` 切换）**：自动识别所有可见窗口及前置应用的按钮、卡片、侧边栏等细粒度 UI 控件；支持矩形/圆形选区切换（`X`）、一键复用上次选区（`Q`）、3 秒 / 5 秒延时截图、8 倍像素放大镜与 HEX 取色（`C`）。
- **滚动长截图（`W`）**：自动纵向拼接网页、长文档与聊天记录。
- **完整标注引擎**：点选移动（`D`）、矩形（`R`）、圆形/椭圆（`C`）、箭头（`V`）、画笔（`B`）、荧光笔（`H`）、序号标记（`N`）、文字（`T`）、170+ 表情与自定义 PNG 贴纸（`K`）、像素马赛克（`M`）、高斯模糊（`F`）及 `⌘Z` 撤销。
- **一键美化出图（`U`）**：6 档渐变背景衬底、圆角、边距、阴影、macOS 红绿灯窗口栏与 5 种输出比例预设。

### 悬浮置顶贴图工作室（`P`）
- 支持同时置顶多张截图并跨桌面空间常驻；滚轮缩放、`Option + 滚轮` 调透明度、双击或 `Esc` 关闭。
- 支持 **缩点边缘停靠（`M`）**、**鼠标穿透模式（`X` / 全局恢复 `⌥⇧X`）**、多图一键整齐平铺，以及在贴图上直接二次标注、OCR、翻译或问 AI。

### 自动缩放录屏（`⌥⇧R` / `Y`）与 GIF 录制（`I`）
- **类 Screen Studio 自动缩放高清录屏**：基于 `ScreenCaptureKit`（30 / 60 fps，支持系统音频与 macOS 15+ 麦克风），内置鼠标点击自动聚簇缩放、Catmull-Rom 丝滑矢量光标、点击波纹动画、边缘零黑边视口夹紧，支持录后实时预览与无损更换背景/圆角重渲染。
- **零外部依赖 GIF 录制（`I`）**：原生 ImageIO 编码，自动合并静止帧时长以压缩体积。
- **可选自定义 HTTP TTS 解说配音**：支持对接任意自建本地/局域网 HTTP TTS 服务，按行批量生成解说音轨与 UTF-8 `.srt` 字幕，并通过 `ffmpeg` 以原声 `-18 dB` 自动闪避混流封装进 MP4（开放协议详见 [`docs/TTS_SERVER_API.md`](docs/TTS_SERVER_API.md)）。

### 离线 Vision 识别、原位翻译与多模态 AI
- **离线高精度 OCR 与扫码（`O`）**：基于 Apple Vision 秒出多语种文字与二维码/条形码结果。
- **智能表格提取（`E`）**：自动还原截图中的表格结构，支持一键导出 CSV / Excel。
- **原位识图翻译（`L`）**：自动采样文字外缘背景色并以高对比度将译文直接覆盖渲染回原图（支持 10 种目标语言、免 Key 极速模式与 AI 大模型直译）。
- **多模态 AI 识图问答（`A`）**：流式多轮对话，支持思考过程（`reasoning_content`）展示，内置 **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter** 与 **本地离线 Ollama** 预设。

### 本地搜图画廊与云盘归档
- **离线全文检索画廊**：自动后台为历史截图建立本地离线 OCR 索引，支持多关键词瞬间搜图。
- **一键直存 Google Drive（`G`）**：自动探测本机挂载的 Google Drive 桌面端目录（默认 `LucidShot Captures/YYYY-MM/`），可选按月归档及 AI 自动语义命名。

---

## 快捷键一览

### 全局快捷键
| 功能 | 默认快捷键 |
| :--- | :--- |
| 开始智能截图 | `⌥ A`（可在偏好设置中自定义） |
| 全局自动缩放录屏 | `⌥ ⇧ R` |
| 退出全部贴图鼠标穿透（仅存在穿透贴图时激活） | `⌥ ⇧ X` |

### 截图浮层单键
| 上下文 | 按键 | 功能 |
| :--- | :---: | :--- |
| **浮层内通用** | `Tab` | 切换窗口 / UI 控件 / 自由吸附模式 |
| **浮层内通用** | `X` | 切换矩形 / 圆形选区 |
| **未选区时** | `Q` | 一键复用上一次选区 |
| **未选区时** | `C` | 复制指针处 HEX 色号 |
| **选区后功能** | `P` / `U` / `W` | 置顶贴图 / 一键美化 / 滚动长图 |
| **选区后功能** | `I` / `Y` | 录制 GIF / 自动缩放录屏（MP4） |
| **选区后功能** | `O` / `E` / `L` / `A` | OCR 提字 / 提取表格 / 识图翻译 / AI 识图问答 |
| **选区后功能** | `G` / `S` / `↩` | 存 Google Drive / 存本地 / 复制到剪贴板 |
| **标注工具** | `D` `R` `C` `V` `B` `H` `N` `T` `K` `M` `F` | 点选 · 矩形 · 圆形 · 箭头 · 画笔 · 荧光笔 · 序号 · 文字 · 贴纸 · 马赛克 · 模糊 |

---

## 下载与安装

### 方式一：直接下载预编译 `.dmg`（推荐）

1. 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下载最新的 **`LucidShot-<version>.dmg`**（适用于 macOS 14+ Apple Silicon）。
2. 双击打开 DMG，将 **`LucidShot.app`** 拖入 **`Applications`（应用程序）** 文件夹。
3. 由于开源社区版采用 ad-hoc 自签名（未经付费 Apple Developer 公证），首次启动前请在终端执行一次命令移除隔离属性：
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. 打开 **LucidShot** 即可使用（默认英文界面，可随时在菜单栏 `Language` 或设置中切换为简体中文等 10 种语言）。

### 方式二：从源码编译构建

#### 环境要求
- **macOS 14.0 (Sonoma)** 及以上
- **Swift 5.10+**（Xcode 16+ 或 macOS Command Line Tools）
- 可选：`brew install ffmpeg`（仅在使用自定义 HTTP TTS 配音混音或运行音视频测试时需要）

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot

# 编译生成 ./build/LucidShot.app
bash scripts/build_app.sh
open build/LucidShot.app

# 或编译并直接安装到 /Applications/LucidShot.app
bash scripts/build_app.sh --install

# 或打包便携安装镜像至 ./dist/
bash scripts/build_app.sh --dmg
```

> **提示（重编保留系统权限）**：macOS 会将录屏权限绑定到应用的代码签名。本地开发时可在「钥匙串访问」中创建一个自签名代码签名证书，并通过环境变量指定签名，重编后无需重复授权：
> ```bash
> LUCIDSHOT_SIGN_IDENTITY="你的本地证书名" bash scripts/build_app.sh --install
> ```

### 运行单元测试

```bash
swift test
```

---

## 首次使用权限

请在「**系统设置 → 隐私与安全性**」中开启：
1. **录屏与系统录音**（必需）：用于捕获高清截图、滚动长图、GIF 与 MP4 录屏。
2. **辅助功能**（推荐）：开启后解锁 UI 子控件级精细吸附。
3. **麦克风**（可选）：仅在 macOS 15+ 录屏需要录入人声旁白时开启。

---

## 数据存储与隐私说明

- 所有历史截图、OCR 索引、GIF、录屏文件、自定义贴纸与 API 密钥（`0600` 权限）均**纯本地保存**在 `~/Library/Application Support/LucidShot/`。
- 离线 OCR、扫码、美化出图、贴图、GIF 与自动缩放录屏均无需联网。
- 仅在你主动使用 AI 识图、在线翻译或自行配置的 TTS 服务时才会发起网络请求。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
