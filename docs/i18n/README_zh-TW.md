<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="LucidShot 應用程式圖示" />

# LucidShot

**以一款 ~15 MB 原生 MIT 開源工作台，取代每年超過 $130 的 CleanShot X + Screen Studio + Snipaste + OCR 軟體組合。**
*純 Swift（macOS 通用版）與原生 .NET 8 WPF（Windows 10/11）打造 —— 零 Electron 負擔，內建離線智慧隱私自動遮蔽（`Z`）、自動縮放螢幕錄製與一鍵匯出 GIF，支援 10 國語言即時切換。*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · **繁體中文** · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**官方網站**](https://congxiao9399.github.io/LucidShot/) · [**下載 macOS 與 Windows 版本**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**觀看 Full HD 完整示範 (MP4)**](../assets/lucidshot-showcase.mp4) · [**功能路線圖投票 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 全功能產品導覽 — 截圖、智慧隱私自動遮蔽、美化、自動縮放螢幕錄製、OCR、表格擷取、譯圖、AI 視覺與 10 國語言" width="880" />

*全功能導覽：智慧截圖與向量標註 → 離線智慧隱私自動遮蔽（`Z`）→ 美化與浮水印 → 自動縮放螢幕與 GIF 錄製 → 離線 OCR 與智慧表格 → 圖片翻譯與 AI 視覺 → 10 國語言即時切換（macOS 與 Windows）。*

</div>

> **⚡ 10 秒快速安裝：**
> - **macOS（Homebrew — 自動解除 Gatekeeper 隔離並建立全域 `lucidshot` CLI 連結）：** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 與直接下載 DMG：** 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下載 `Setup.exe`、`~7 MB Lite ZIP`、`Portable ZIP` 或 `Universal .dmg`
> - ⭐ **喜歡 LucidShot 嗎？** 歡迎在上方點一顆 **Star** —— 幫助更多開發者發現免費、零 Electron 的原生好工具！

---

## 為何選擇 LucidShot？

市面上多數截圖與錄影工具都迫使使用者面臨兩難：要嘛每年花費超過 $80 同時訂閱多套獨立軟體（CleanShot X + Screen Studio + Snipaste + OCR 工具），要嘛忍受動輒佔用 400+ MB 記憶體的肥大 Electron 封裝程式。

**LucidShot** 完全免費、採用 MIT 開源授權，且在兩大桌面平台均以純原生技術打造：
- **macOS（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：通用二進位檔（`arm64` + `x86_64`），透過短生命週期 `VisionWorker` 子程序在辨識完成後立即回收 ML/GPU 記憶體，閒置常駐僅佔用約 **~15 MB 記憶體**，並提供官方 Homebrew Tap 與全域 `lucidshot` CLI。
- **Windows（`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`）**：零 Electron 負擔，支援多螢幕混合 DPI（`125%–250%`）精準擷取、內建離線 OCR、內嵌影片播放、CLI 子指令，並提供可攜版 `.zip`、~7 MB 輕量 Lite ZIP 與 `Setup.exe` 安裝程式。

### 功能橫向比較

| 功能 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **支援平台** | **macOS 通用版 & Win** | 僅 macOS | 僅 macOS | macOS & Win | 僅 Windows |
| **價格與授權** | **免費 · MIT 開源** | 付費 | 付費 | 免費增值 | 免費 · GPL |
| **離線智慧隱私自動遮蔽（`Z`）+ 正規表示式** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **智慧吸附 + 11 種向量標註 + 放大鏡** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **懸浮貼圖 + 滑鼠穿透幽靈模式** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **美化工作台 + 角落浮水印** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **自動縮放錄製 + 剪輯、變速與 GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **內建離線 OCR + 智慧表格匯出 CSV** | ✅ 雙平台內建 | 僅 OCR | ❌ | ❌ | 需外掛 |
| **原位圖片翻譯 + AI 視覺對話** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 國語言即時介面（含阿拉伯語 RTL）** | ✅ | 僅英文 | 僅英文 | 多語言 | 多語言 |

---

## 完整功能一覽

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="智慧截圖介面、向量標註與 8× 放大鏡" />
      <sub><b>1. 精準截圖與向量標註（<code>⌥A</code> / <code>Alt+A</code>）</b><br />視窗／UI 元件自動吸附、8× 放大鏡＋HEX 色碼複製、實心向量箭頭、<code>Shift</code> 鎖定、步驟編號 ①② 與模糊</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="智慧隱私自動遮蔽工作台" />
      <sub><b>2. 智慧隱私自動遮蔽（<code>Z</code>）—— 100% 離線</b><br />自動偵測 API 金鑰、JWT、電子郵件、電話、IP 與卡號 —— 支援逐項開關、拖曳手繪框選與自訂正規表示式</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="一鍵美化工作台" />
      <sub><b>3. 一鍵美化工作台與浮水印（<code>U</code>）</b><br />6 款質感背景襯底、內距、圓角半徑、陰影、5 種畫面比例預設與選用角落浮水印</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="自動縮放螢幕錄製工作台（淺色）" />
      <sub><b>4. 自動縮放錄製工作台（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />點擊分群自動縮放、起訖點剪輯、0.75×–2× 變速、手動關鍵影格、一鍵匯出 GIF 與選用 TTS</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="離線 OCR 與 QR Code 辨識" />
      <sub><b>5. 內建離線 OCR 與 QR Code 掃描（<code>O</code>）</b><br />原生 Apple Vision（macOS）與 Windows 10/11 OCR —— 即時擷取文字與 QR 連結</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="智慧表格擷取" />
      <sub><b>6. 智慧表格擷取（<code>E</code>）</b><br />在 macOS 與 Windows 上還原截圖表格結構 —— 複製 TSV／Markdown 或匯出 Excel CSV</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="圖片翻譯" />
      <sub><b>7. 原位與雙語並列圖片翻譯（<code>L</code>）</b><br />支援 10 國語言截圖翻譯，提供免 Key 極速模式或 AI 視覺直譯</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="多模態 AI 視覺對話" />
      <sub><b>8. 多模態 AI 視覺對話（<code>A</code>）</b><br />串流問答並呈現推理過程 —— 支援 DeepSeek、Google Gemini、OpenAI、OpenRouter 與 Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="macOS 設定中心與 10 國語言即時切換" />
      </picture>
      <sub><b>9. macOS 通用版與 10 國語言即時切換</b><br />Apple Silicon 與 Intel · Homebrew Tap · 全域 <code>lucidshot</code> CLI 與內建更新檢查</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows 原生 WPF 版本" />
      </picture>
      <sub><b>10. 原生 Windows 10/11 版本（.NET 8 WPF）</b><br />零 Electron · HiDPI 精準擷取、WinRT OCR、捲動 HUD、內嵌播放器、CLI 與 ~7 MB Lite ZIP</sub>
    </td>
  </tr>
</table>

---

## 核心功能

### 智慧隱私自動遮蔽（`Z`）—— 100% 離線隱私防護
- 分享截圖前直接在本機裝置上自動偵測並遮蔽 **API 金鑰**（`sk-`、`ghp_`、`AIza`、`AKIA`、`xoxb-`）、**資料庫／訊息代理連線 URI**（`postgres://`、`mysql://`、`mongodb+srv://`、`redis://`）、**PEM 私鑰標頭**、**JWT / Bearer Token**、**電子郵件地址**、**電話號碼**、**IPv4 位址**、**經 Luhn 演算法驗證的銀行卡號**，以及 **中國 18 位身分證字號／美國 SSN**。
- 在 **macOS** 與 **Windows** 上皆提供細緻控制：即時切換 **像素馬賽克**、**高斯模糊** 與 **純色隱私遮蔽條**，透過核取方塊開關**個別偵測項目**，直接在**預覽圖上拖曳**補充手動遮蔽框（`復原框選` / `Undo Box`），新增防 ReDoS 的**自訂關鍵字／`/regex/`** 規則（支援逗號量詞如 `/EMP-\d{2,6}/`），並可隨時點擊 **對比原圖**。

### 10 國語言原生介面（預設英文）
- 預設以 **English** 啟動（自動跟隨系統淺色／深色外觀），並可透過「**設定 → 一般 → 介面語言**」或「**選單列 / 系統匣 → Language**」免重新啟動即時切換。
- 完整一致涵蓋 **10 國語言**（711 組介面字串）：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *（完整由右至左 RTL 排版支援）*

### 精準截圖、向量標註、美化浮水印與懸浮貼圖
- **智慧吸附（`Tab`）**：自動偵測視窗與 macOS 輔助使用 UI 元件；完整支援 Windows 跨螢幕混合 DPI（`125%–250%`）精準擷取；支援矩形／圓形選取（`X`）、沿用上次選區（`Q`）、`3s` / `5s` 延遲截圖、搭配懸浮 **停止並拼接 HUD** 的捲動長截圖（`W`），以及 8× 像素放大鏡與 HEX 色碼複製（`C`）。
- **11 種標註工具**：選取（`D`）、矩形（`R`，按住 `Shift` 繪製正方形）、橢圓（`C`，按住 `Shift` 繪製正圓）、實心向量箭頭（`V`，按住 `Shift` 鎖定 45°）、畫筆（`B`）、螢光筆（`H`）、步驟編號（`N`）、文字（`T`）、170+ 表情符號與自訂貼紙（`K`）、馬賽克（`M`）、高斯模糊（`F`），以及還原（`⌘Z` / `Ctrl+Z`）。
- **美化工作台（`U`）與懸浮貼圖（`P`）**：6 款質感背景襯底、5 種畫面比例預設、**選用角落浮水印**；截圖永久置頂釘選於桌面，支援滾輪縮放、`Option/Alt + 滾輪` 調整透明度、收合停靠螢幕邊緣（`M`），以及滑鼠穿透幽靈模式（`X` / 全域退出 `⌥⇧X` 或 `Alt+Shift+X`）。

### 自動縮放螢幕錄製（`⌥⇧R` / `Alt+Shift+R`）與一鍵自動縮放 GIF
- **點擊追蹤自動縮放＋剪輯、變速與 GIF**：流暢點擊分群演算、Catmull-Rom 游標軌跡平滑化、點擊波紋特效、零黑邊可視區域鎖定、**起訖點剪輯**、**播放速度調整（`0.75×`–`2.0×`）**、**手動縮放關鍵影格**、macOS **一鍵自動縮放 GIF 匯出**，以及 Windows **內嵌 MP4 播放器**。
- **選用自訂 HTTP TTS 旁白配音**：可串接任何自架 HTTP TTS 伺服器，自動產生語音旁白與 UTF-8 `.srt` 字幕，並將背景音訊自動降音 `-18 dB`（詳見 [`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)）。

### 離線視覺辨識、翻譯、AI 對話、跨平台 CLI 與雲端歸檔
- **內建離線 OCR（`O`）與智慧表格（`E`）**：macOS 採用 Apple Vision、Windows 採用系統內建 **Windows 10/11 `Windows.Media.Ocr`**（零外部相依），輕鬆擷取文字、QR Code 與結構化 TSV / CSV / Markdown 表格。
- **圖片翻譯（`L`）與 AI 視覺對話（`A`）**：免費極速翻譯，並在 macOS 與 Windows 雙平台內建 **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter** 與 **本機離線 Ollama** 預設組態。
- **跨平台 CLI 自動化（Raycast / Alfred / PowerShell / Shell）**：
  ```bash
  # macOS（透過 Homebrew Cask 安裝時會自動建立全域 `lucidshot` 符號連結）
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows（於 Setup.exe 勾選「Add LucidShot to User PATH」或直接執行 LucidShot.exe）
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **可搜尋歷史紀錄與 Google Drive 同步（`G`）**：本機自動建立 OCR 索引方便全文搜圖（選單列與 Windows 系統匣均提供即時「最近截圖」子選單），並可透過 Google Drive 電腦版按月自動歸檔（`LucidShot Captures/YYYY-MM/`）。

---

## 下載與安裝

### macOS（macOS 14+ 通用版 — Apple Silicon 與 Intel）
- **Homebrew（推薦 — 一行指令自動解除隔離屬性並建立全域 `lucidshot` CLI）：**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **直接下載通用 DMG：**
  1. 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下載 **`LucidShot-<version>.dmg`**，並將 **`LucidShot.app`** 拖曳至 **`Applications`（應用程式）**。
  2. 首次啟動前請先執行一次以下指令（ad-hoc 臨時簽章之開源版本）：
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. 啟動 **LucidShot**，並在「**系統設定 → 隱私權與安全性**」中授予「**螢幕與系統音訊錄製**」權限。

### Windows（Windows 10/11 x64）
- **安裝版（推薦）**：前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下載 **`LucidShot-<version>-win-x64-Setup.exe`** *（自包含封裝，無需另外安裝執行階段）*。
- **可攜免安裝版**：下載 **`LucidShot-<version>-win-x64-portable.zip`**，解壓縮至任意位置後直接執行 **`LucidShot.exe`**。
- **超輕量 Lite ZIP（~7 MB）**：若系統已安裝 .NET 8 Desktop Runtime，可直接下載 **`LucidShot-<version>-win-x64-lite.zip`**。
- **選用 FFmpeg（供 MP4/GIF 匯出）**：
  ```powershell
  winget install Gyan.FFmpeg
  ```

### 從原始碼建置

<details>
<summary><b>從原始碼建置 macOS 版本（Swift 5.10+）</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # 或 --dmg
swift test
```
</details>

<details>
<summary><b>從原始碼建置 Windows 版本（.NET 8 SDK）</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## 鍵盤快速鍵

| 操作 | macOS | Windows |
| :--- | :---: | :---: |
| 開始智慧截圖 | `⌥ A` | `Alt + A` |
| 自動縮放螢幕錄製 | `⌥ ⇧ R` | `Alt + Shift + R` |
| 退出滑鼠穿透幽靈貼圖 | `⌥ ⇧ X` | `Alt + Shift + X` |
| 切換視窗吸附／自由框選 | `Tab` | `Tab` |
| 沿用上次選區／複製 HEX 色碼 *（鎖定選區前）* | `Q` / `C` | `Q` / `C` |
| 釘選貼圖／美化／隱私遮蔽／GIF／MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR／表格擷取／譯圖／AI 視覺對話 | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| 儲存至 Drive／儲存至本機／複製到剪貼簿 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 資料與隱私

- 所有截圖、歷史索引、錄影檔與 API 憑證皆 **100% 儲存於本機**（macOS 位於 `~/Library/Application Support/LucidShot/`，Windows 位於 `%APPDATA%\LucidShot\`）。
- 儲存於 `credentials.json` 的 API 金鑰均採用靜態加密保護：macOS 使用 **裝置繫結 AES-256-GCM（`0600`）**，Windows 使用 **Windows DPAPI（`CurrentUser`）**，且一律透過 HTTP 標頭傳送（絕不置於 URL 查詢字串中）。
- 離線截圖、標註、智慧隱私自動遮蔽、美化、貼圖、GIF/MP4 錄製與離線 OCR 均**完全不需要網際網路連線**。
- **僅在**您主動觸發 AI 視覺對話、線上翻譯或選用的自架 TTS 端點時，才會進行網路請求。

---

## 支援、社群與 Star 成長曲線

如果 **LucidShot** 幫您節省了寶貴時間，或取代了工作流程中的付費工具，歡迎在 GitHub 上點一顆 ⭐ **Star** 支持我們，並分享給身邊的開發者朋友！

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="分享至 X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="分享至 Reddit" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="分享至 Hacker News" /></a>
</p>

- 🗺️ 公開路線圖與功能投票：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 問題回報與功能許願：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 貢獻指南：[`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Star History</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="LucidShot Star History 圖表" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## 授權條款

本專案採用 [MIT License](../../LICENSE) 授權釋出。
