<div align="center">

# LucidShot

**超輕量原生 macOS 與 Windows 截圖、自動縮放螢幕錄製、離線 OCR、原位圖片翻譯與 AI 視覺工作台 —— 純 Swift 與 .NET 8 打造（零 Electron 負擔）。**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · **繁體中文** · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**官方網站**](https://congxiao9399.github.io/LucidShot/) · [**下載 macOS 與 Windows 版本**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**觀看 Full HD 完整示範影片 (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 全功能產品導覽 — 截圖、標註、美化、自動縮放螢幕錄製、OCR、表格擷取、譯圖、AI 視覺與 10 國語言" width="880" />

*全功能導覽：智慧截圖與 11 種標註工具 → 一鍵美化工作台 → 自動縮放螢幕錄製 → 離線 OCR 與表格擷取 → 圖片翻譯與 AI 視覺對話 → 10 國語言即時切換（macOS 與 Windows）。*

</div>

---

> **v1.3.0 重大更新**：新增離線 **智慧隱私自動遮蔽（`Z`）**（支援逐項勾選、手動框選與自訂 `/正則/`）、美化工作室**角落簽名浮水印**、macOS 一鍵匯出自動縮放 GIF、Windows 高 DPI 精準適配與內建影片播放，以及官方 Homebrew 一鍵安裝與全域 `lucidshot` CLI：`brew install --cask congxiao9399/tap/lucidshot`

## 為何選擇 LucidShot？

市面上多數截圖與錄影工具都迫使使用者面臨兩難：要嘛每年花費超過 $80 同時訂閱多套獨立軟體（CleanShot X + Screen Studio + Snipaste + OCR 工具），要嘛忍受動輒佔用 400+ MB 記憶體的肥大 Electron 封裝程式。

**LucidShot** 完全免費、採用 MIT 開源授權，且在兩大桌面平台均以純原生技術打造：
- **macOS（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：透過短生命週期 `VisionWorker` 子程序在辨識完成後立即回收 ML/GPU 記憶體，閒置常駐僅佔用約 **~15 MB 記憶體**。
- **Windows（`C# + .NET 8 WPF + Win32/DWM`）**：零 Electron 負擔，支援原生多螢幕 HiDPI 擷取、系統匣常駐、全域快速鍵，並提供可攜版 `.zip` 與 `Setup.exe` 安裝程式。

### 功能橫向比較

| 功能 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **支援平台** | **macOS & Windows** | 僅 macOS | 僅 macOS | macOS & Win | 僅 Windows |
| **價格與授權** | **免費 · MIT 開源** | 付費 | 付費 | 免費增值 | 免費 · GPL |
| **智慧吸附 + 11 種標註 + 放大鏡** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **懸浮貼圖 + 滑鼠穿透幽靈模式** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **一鍵美化工作台（6 款背景襯底）** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **點擊追蹤自動縮放螢幕錄製** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **離線 OCR + 智慧表格匯出 CSV/Excel** | ✅ | 僅 OCR | ❌ | ❌ | 需外掛 |
| **原位圖片翻譯 + AI 視覺對話** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 國語言即時介面（含阿拉伯語 RTL）** | ✅ | 僅英文 | 僅英文 | 多語言 | 多語言 |

---

## 完整功能一覽

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="智慧截圖介面、標註工具與 8× 放大鏡" />
      <sub><b>1. 精準截圖與 11 種標註工具（<code>⌥A</code> / <code>Alt+A</code>）</b><br />視窗／UI 元件自動吸附、8× 像素放大鏡＋HEX 色碼複製、箭頭、步驟編號 ①②、螢光筆、模糊與貼紙</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="一鍵美化工作台" />
      <sub><b>2. 一鍵美化工作台（<code>U</code>）</b><br />6 款質感背景襯底、內距、圓角半徑、陰影與 5 種常用畫面比例預設</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="自動縮放螢幕錄製工作台（淺色）" />
      <sub><b>3. 自動縮放錄製工作台 — 淺色（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />點擊分群自動縮放、平滑游標軌跡、點擊波紋、SRT 字幕時間軸與選用 TTS 旁白</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="自動縮放螢幕錄製工作台（深色）" />
      <sub><b>4. 自動縮放錄製工作台 — 深邃曜石</b><br />自適應深色主題，錄製完成後仍可無損更換背景與縮放重新渲染</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="離線 OCR 與 QR Code 辨識" />
      <sub><b>5. 離線 OCR 與 QR Code／條碼掃描（<code>O</code>）</b><br />即時多語系文字擷取與 QR Code 連結直達</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="智慧表格擷取" />
      <sub><b>6. 智慧表格擷取（<code>E</code>）</b><br />精準還原截圖中的表格結構，一鍵複製 TSV／Markdown 或匯出 Excel CSV</sub>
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
      <sub><b>9. macOS 設定與 10 國語言即時切換</b><br />預設英文介面 · 免重新啟動即可即時切換（含阿拉伯語 RTL 排版）</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows 原生 WPF 版本" />
      </picture>
      <sub><b>10. 原生 Windows 10/11 版本（.NET 8 WPF）</b><br />零 Electron · 系統匣常駐、全域快速鍵與完整 10 國語言體驗</sub>
    </td>
  </tr>
</table>

---

## 核心功能

### 10 國語言原生介面（預設英文）
- 預設以 **English** 啟動，並可透過「**設定 → 一般 → 介面語言**」或「**選單列 / 系統匣 → Language**」免重新啟動即時切換。
- 內建 **10 國語言**完整一致的介面體驗：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *（完整由右至左 RTL 排版支援）*

### 精準截圖、標註與懸浮貼圖
- **智慧吸附（`Tab`）**：自動偵測視窗與 macOS 輔助使用 UI 元件；支援矩形／圓形選取（`X`）、沿用上次選區（`Q`）、`3s` / `5s` 延遲截圖、捲動長截圖（`W`，macOS），以及 8× 像素放大鏡與 HEX 色碼複製（`C`）。
- **11 種標註工具**：選取（`D`）、矩形（`R`）、橢圓（`C`）、箭頭（`V`）、畫筆（`B`）、螢光筆（`H`）、步驟編號（`N`）、文字（`T`）、170+ 表情符號與自訂貼紙（`K`）、馬賽克（`M`）、模糊（`F`），以及還原（`⌘Z` / `Ctrl+Z`）。
- **懸浮貼圖工作台（`P`）**：截圖永久置頂釘選於螢幕上，支援滾輪縮放、`Option/Alt + 滾輪` 調整透明度、收合停靠螢幕邊緣（`M`），以及滑鼠穿透幽靈模式（`X` / 全域退出 `⌥⇧X` 或 `Alt+Shift+X`）。

### 自動縮放螢幕錄製（`⌥⇧R` / `Alt+Shift+R`）與 GIF 錄製（`I`）
- **點擊追蹤自動縮放**：流暢點擊分群演算、Catmull-Rom 游標軌跡平滑化、點擊波紋特效、零黑邊可視區域鎖定、質感背景襯底，以及錄製後即時重新渲染。
- **選用自訂 HTTP TTS 旁白配音**：可串接任何自架 HTTP TTS 伺服器，自動產生語音旁白與 UTF-8 `.srt` 字幕，並將背景音訊自動降音 `-18 dB`（詳見 [`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)）。

### 離線視覺辨識、翻譯、AI 對話與雲端歸檔
- **離線 OCR（`O`）與智慧表格擷取（`E`）**：快速擷取文字、QR Code，並輸出結構化 TSV / CSV / Markdown 表格。
- **圖片翻譯（`L`）與 AI 視覺對話（`A`）**：內建免費極速翻譯，並提供 **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter** 與 **本機離線 Ollama** 預設組態。
- **可搜尋歷史紀錄與 Google Drive 同步（`G`）**：本機自動建立 OCR 索引方便全文搜圖，並可透過 Google Drive 電腦版按月自動歸檔（`LucidShot Captures/YYYY-MM/`）。

---

## 下載與安裝

### macOS（macOS 14+ Apple Silicon）
1. 前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下載 **`LucidShot-<version>.dmg`**。
2. 將 **`LucidShot.app`** 拖曳至 **`Applications`（應用程式）** 資料夾。
3. 由於開源社群版本採用 ad-hoc 臨時簽章（未使用付費 Apple 公證憑證），首次啟動前請先執行一次以下指令：
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. 啟動 **LucidShot**，並在「**系統設定 → 隱私權與安全性**」中授予「**螢幕與系統音訊錄製**」權限（建議一併開啟「**輔助使用**」）。

### Windows（Windows 10/11 x64）
- **安裝版（推薦）**：前往 [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) 下載 **`LucidShot-<version>-win-x64-Setup.exe`** 並執行安裝精靈 *（無需另外安裝 .NET 執行階段）*。
- **可攜免安裝版**：下載 **`LucidShot-<version>-win-x64-portable.zip`**，解壓縮至任意資料夾後直接執行 **`LucidShot.exe`**。
- **選用 FFmpeg（供 MP4/GIF 匯出）** 與 **Tesseract（離線 OCR）**：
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
| 釘選貼圖／美化／錄製 GIF／錄製 MP4 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR／表格擷取／譯圖／AI 視覺對話 | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| 儲存至 Drive／儲存至本機／複製到剪貼簿 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 資料與隱私

- 所有截圖、歷史索引、錄影檔與 API 憑證皆 **100% 儲存於本機**（macOS 位於 `~/Library/Application Support/LucidShot/`，Windows 位於 `%APPDATA%\LucidShot\`）。
- 離線截圖、標註、美化、貼圖、GIF/MP4 錄製與離線 OCR 均**完全不需要網際網路連線**。
- **僅在**您主動觸發 AI 視覺對話、線上翻譯或選用的自架 TTS 端點時，才會進行網路請求。

---

## 支援與參與貢獻

如果 LucidShot 幫您節省了寶貴時間，或取代了工作流程中的付費工具，歡迎在 GitHub 上點一顆 ⭐ **Star** 支持我們，並分享給身邊的朋友！

- 💬 問題討論與想法交流：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 問題回報與功能許願：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 貢獻指南：[`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## 授權條款

本專案採用 [MIT License](../../LICENSE) 授權釋出。
---

## v1.2.0 重大升級亮點

- **一鍵智慧隱私自動遮蔽（`Z` · 100% 本機離線）**：分享截圖前自動偵測 API 金鑰（`sk-`、`ghp_`、`AIza`、`AKIA`）、JWT 權杖、電子郵件、手機號碼、IPv4 與銀行卡號，支援像素馬賽克 / 高斯模糊 / 純色遮蔽條即時切換（macOS & Windows 雙端支援）。
- **macOS 通用二進位（Apple Silicon & Intel）＋ 官方 Homebrew Tap**：
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **錄影剪輯與倍速**：自動縮放錄影工作室新增頭尾剪裁（In/Out）、`0.75×`–`2.0×` 播放倍速與手動縮放關鍵影格。
- **Windows 原生內建離線 OCR ＋ ~7 MB 輕量包**：直接呼叫 Windows 10/11 系統內建 `Windows.Media.Ocr`（免外掛），補齊智慧表格提取（`E`）、文字（`T`）、模糊（`F`）、圓形選區（`X`）、捲動長截圖（`W`）、自訂全域快捷鍵錄製、Windows 11 深色標題列與超輕 `win-x64-lite.zip`。
- **macOS CLI 自動化與內建更新檢查**：支援 `LucidShot capture --redact --output shot.png`、`LucidShot redact in.png out.png` 與應用程式內檢查 GitHub Releases 更新。
