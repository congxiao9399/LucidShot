<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="LucidShot アプリアイコン" />

# LucidShot

**年間 $130 以上の CleanShot X + Screen Studio + Snipaste + OCR を、約 15 MB のネイティブ MIT オープンソーススタジオ 1 本で置き換え。**
*純粋な Swift（macOS ユニバーサル）＆ネイティブ .NET 8 WPF（Windows 10/11）製 — Electron 完全不使用、オフライン PII 自動モザイク（`Z`）、自動ズーム画面収録＆ワンクリック GIF、10 言語リアルタイム切替を搭載。*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · **日本語** · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**公式サイト**](https://congxiao9399.github.io/LucidShot/) · [**macOS / Windows 版をダウンロード**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**フル HD デモ動画を見る (MP4)**](../assets/lucidshot-showcase.mp4) · [**ロードマップに投票 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 全機能プロダクトツアー — キャプチャ、PII 自動モザイク、装飾、自動ズーム画面収録、OCR、表抽出、翻訳、AI ビジョン、10 言語対応" width="880" />

*全機能ウォークスルー：スマートキャプチャ＆ベクター注釈 → オフライン スマート個人情報自動モザイク（`Z`）→ 装飾＆透かし → 自動ズーム画面＆ GIF 収録 → オフライン OCR ＆スマート表抽出 → 画像翻訳＆ AI ビジョン → 10 言語リアルタイム切替（macOS / Windows）。*

</div>

> **⚡ 10 秒でクイックインストール：**
> - **macOS（Homebrew — Gatekeeper 隔離属性を自動解除＆グローバル `lucidshot` CLI をリンク）：** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 ＆直接 DMG ダウンロード：** [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) から `Setup.exe`、`~7 MB Lite ZIP`、`Portable ZIP`、または `Universal .dmg` を入手
> - ⭐ **LucidShot を気に入っていただけましたか？** 上部の **Star** をぜひ押してください — 無料かつ Electron 不使用のネイティブツールを他の開発者にも届ける力になります！

---

## なぜ LucidShot なのか？

従来のキャプチャツールの多くは厳しい妥協を強います。複数の個別アプリ（CleanShot X + Screen Studio + Snipaste + OCR ツール）に年間 $80 以上を払い続けるか、400 MB 以上のメモリを消費する肥大化した Electron 製ラッパーで我慢するかの二択になりがちです。

**LucidShot** は完全無料・MIT オープンソースであり、両デスクトッププラットフォーム向けに完全ネイティブで実装されています。
- **macOS 版（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：ユニバーサルバイナリ（`arm64` + `x86_64`）。短命な `VisionWorker` サブプロセスが処理完了と同時に ML / GPU メモリを即座に解放し、**アイドル時のメモリ消費量を約 15 MB** に抑制。公式 Homebrew Tap とグローバル `lucidshot` CLI を備えています。
- **Windows 版（`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`）**：Electron のオーバーヘッドを一切排除し、ネイティブのマルチ DPI（`125%–250%`）高精度キャプチャ、標準内蔵のオフライン OCR、埋め込み動画プレーヤー、CLI サブコマンドに対応。ポータブル `.zip`、約 7 MB の Lite ZIP、`Setup.exe` インストーラーを提供しています。

### 機能比較

| 機能 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **対応プラットフォーム** | **macOS ユニバーサル & Win** | macOS のみ | macOS のみ | macOS & Win | Windows のみ |
| **価格・ライセンス** | **無料 · MIT OSS** | 有料 | 有料 | フリーミアム | 無料 · GPL |
| **オフライン スマート PII 自動モザイク（`Z`）+ 正規表現** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **スマートスナップ + 11 種のベクター注釈 + 拡大鏡** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **フローティングピン留め + クリックスルーモード** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **装飾スタジオ + コーナー透かし** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **自動ズーム収録 + トリミング・倍速・GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **標準内蔵オフライン OCR + スマート表 CSV 出力** | ✅ 両 OS 対応 | OCR のみ | ❌ | ❌ | プラグイン |
| **インプレース画像翻訳 + AI ビジョンチャット** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 言語ライブ UI（アラビア語 RTL 対応）** | ✅ | 英語のみ | 英語のみ | 多言語 | 多言語 |

---

## 全機能ギャラリー

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="スマートキャプチャオーバーレイ、ベクター注釈と 8 倍拡大鏡" />
      <sub><b>1. 高精度キャプチャ＆ベクター注釈（<code>⌥A</code> / <code>Alt+A</code>）</b><br />ウィンドウ／UI 要素スナップ、8 倍拡大鏡＋HEX コピー、塗りつぶしベクター矢印、<code>Shift</code> 固定、ステップ番号 ①②、ぼかし</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="スマート個人情報自動モザイクスタジオ" />
      <sub><b>2. スマート PII 自動モザイク（<code>Z</code>）— 100% オフライン</b><br />API キー、JWT、メールアドレス、電話番号、IP、カード番号を自動検出 — 項目ごとの切替、ドラッグ枠追加、カスタム正規表現に対応</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="ワンクリック装飾スタジオ" />
      <sub><b>3. ワンクリック装飾スタジオ＆透かし（<code>U</code>）</b><br />6 種類のスタジオ背景、余白、角丸、ドロップシャドウ、5 種類のアスペクト比プリセット、任意のコーナー透かし</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="自動ズーム画面収録スタジオ（ライト）" />
      <sub><b>4. 自動ズーム画面収録スタジオ（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />クリッククラスタリング自動ズーム、開始／終了トリミング、0.75×–2× 倍速、手動キーフレーム、ワンクリック GIF、オプション TTS</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="オフライン OCR と QR コード認識" />
      <sub><b>5. 標準内蔵オフライン OCR ＆ QR スキャナー（<code>O</code>）</b><br />ネイティブ Apple Vision（macOS）＆ Windows 10/11 OCR — テキスト抽出と QR リンクを即時認識</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="スマート表抽出" />
      <sub><b>6. スマート表抽出（<code>E</code>）</b><br />macOS / Windows 両対応で表構造を復元 — TSV / Markdown コピーまたは Excel 用 CSV で書き出し</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="画像翻訳" />
      <sub><b>7. インプレース＆バイリンガル画像翻訳（<code>L</code>）</b><br />API キー不要の高速モードまたは AI ビジョンで 10 言語のスクリーンショット翻訳に対応</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="マルチモーダル AI ビジョンチャット" />
      <sub><b>8. マルチモーダル AI ビジョンチャット（<code>A</code>）</b><br />推論プロセス付きストリーミング Q&A — DeepSeek、Google Gemini、OpenAI、OpenRouter、Ollama に対応</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="macOS 設定画面と 10 言語リアルタイム切替" />
      </picture>
      <sub><b>9. macOS ユニバーサル版＆ 10 言語切替</b><br />Apple Silicon & Intel · Homebrew Tap · グローバル <code>lucidshot</code> CLI ＆アプリ内アップデート確認</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows ネイティブ WPF 版" />
      </picture>
      <sub><b>10. ネイティブ Windows 10/11 版（.NET 8 WPF）</b><br />Electron 不使用 · HiDPI 高精度、WinRT OCR、スクロール HUD、埋め込みプレーヤー、CLI ＆約 7 MB Lite ZIP</sub>
    </td>
  </tr>
</table>

---

## 主な機能

### スマート PII 自動モザイク（`Z`）— 100% オフラインのプライバシー保護
- スクリーンショットを共有する前に、**API キー**（`sk-`、`ghp_`、`AIza`、`AKIA`、`xoxb-`）、**データベース／ブローカー接続 URI**（`postgres://`、`mysql://`、`mongodb+srv://`、`redis://`）、**PEM 秘密鍵ヘッダー**、**JWT / Bearer トークン**、**メールアドレス**、**電話番号**、**IPv4 アドレス**、**Luhn チェック対応のクレジットカード番号**、**中国 18 桁居民身分証番号／米国 SSN** をデバイス上で直接自動検出・マスクします。
- **macOS** と **Windows** の両方で細かな制御が可能：**ピクセルモザイク**・**ガウスぼかし**・**黒塗りバー**をリアルタイム切替、チェックボックスによる**個別項目のオン／オフ**、**プレビュー上のドラッグ**による手動マスク枠の追加（`手動枠を戻す` / `Undo Box`）、ReDoS 耐性のある**カスタムキーワード／`/regex/`** パターン（`/EMP-\d{2,6}/` などのカンマ量指定子に対応）、**元画像と比較**を備えています。

### 10 言語ネイティブ UI（デフォルト：英語）
- 初回起動時は **English**（システムのライト／ダーク外観に追従）で起動し、**設定 → 一般 → 表示言語** または **メニューバー / システムトレイ → Language** から再起動なしで即座に切り替えられます。
- **10 言語**すべてで完全同一の UI 体験（711 個の文字列）：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *（完全な右から左への RTL レイアウトに対応）*

### 高精度キャプチャ・ベクター注釈・装飾透かし・フローティングピン留め
- **スマートスナップ（`Tab`）**：ウィンドウおよび macOS アクセシビリティ UI 要素を自動検出。Windows のマルチモニター混在 DPI（`125%–250%`）に完全対応し、矩形／円形切替（`X`）、前回範囲の再利用（`Q`）、`3s` / `5s` タイマーキャプチャ、フローティング **停止して結合 HUD** 付きスクロール長尺キャプチャ（`W`）、8 倍ピクセル拡大鏡＋HEX カラーコピー（`C`）を搭載。
- **11 種類の注釈ツール**：選択（`D`）、矩形（`R`、`Shift` で正方形）、楕円（`C`、`Shift` で正円）、塗りつぶしベクター矢印（`V`、`Shift` で 45° 固定）、ブラシ（`B`）、蛍光ペン（`H`）、ステップ番号（`N`）、テキスト（`T`）、170 種類以上の絵文字＆カスタムステッカー（`K`）、モザイク（`M`）、ガウスぼかし（`F`）、取り消す（`⌘Z` / `Ctrl+Z`）。
- **装飾スタジオ（`U`）＆フローティングピン留め（`P`）**：6 種類のスタジオ背景、5 種類のアスペクト比プリセット、**任意のコーナー透かし**、最前面ピン留め表示（スクロール拡大縮小、`Option/Alt + スクロール` 不透明度調整、画面端ドット収納 `M`、クリックスルー・ゴーストモード `X` / グローバル解除 `⌥⇧X` または `Alt+Shift+X`）。

### 自動ズーム画面収録（`⌥⇧R` / `Alt+Shift+R`）＆ワンクリック自動ズーム GIF
- **クリック追従自動ズーム＋トリミング・倍速・GIF**：滑らかなクリッククラスタリング、Catmull-Rom カーソル補間、クリック波紋エフェクト、黒帯ゼロのビューポート固定、**開始／終了トリミング**、**再生速度変更（`0.75×`–`2.0×`）**、**手動ズームキーフレーム**、macOS での **ワンクリック自動ズーム GIF 書き出し**、Windows での **インライン埋め込み MP4 プレーヤー**に対応。
- **オプションのカスタム HTTP TTS ナレーション**：任意のセルフホスト HTTP TTS サーバーと連携し、音声ナレーションと UTF-8 `.srt` 字幕を生成。背景音声を `-18 dB` で自動ダッキング合成します（[`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)）。

### オフライン Vision・翻訳・AI チャット・クロスプラットフォーム CLI・クラウドアーカイブ
- **標準内蔵オフライン OCR（`O`）＆スマート表抽出（`E`）**：macOS の Apple Vision と Windows 10/11 標準搭載の **`Windows.Media.Ocr`**（外部依存ゼロ）により、テキスト、QR コード、構造化された TSV / CSV / Markdown の表を抽出。
- **画像翻訳（`L`）＆ AI ビジョンチャット（`A`）**：無料の高速翻訳に加え、macOS / Windows 両方で **DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter**、**ローカルオフライン Ollama** のプリセットを標準内蔵。
- **クロスプラットフォーム CLI 自動化（Raycast / Alfred / PowerShell / Shell）**：
  ```bash
  # macOS（Homebrew Cask でグローバル `lucidshot` シンボリックリンクを自動インストール）
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows（Setup.exe で「Add LucidShot to User PATH」を有効化、または LucidShot.exe を直接実行）
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **検索可能な履歴＆ Google Drive 同期（`G`）**：ローカル OCR 全文検索インデックス（メニューバー＆ Windows システムトレイから即座にアクセスできる「最近のキャプチャ」サブメニュー付き）と、Google Drive デスクトップ版への月別自動アーカイブ（`LucidShot Captures/YYYY-MM/`）に対応。

---

## ダウンロードとインストール

### macOS（macOS 14+ ユニバーサル — Apple Silicon & Intel）
- **Homebrew（推奨 — コマンド 1 行で隔離属性を自動解除＆グローバル `lucidshot` CLI をリンク）：**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **ユニバーサル DMG を直接ダウンロード：**
  1. [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) から **`LucidShot-<version>.dmg`** をダウンロードし、**`LucidShot.app`** を **`Applications`（アプリケーション）** フォルダへドラッグします。
  2. 初回起動前に一度だけ以下を実行してください（アドホック署名のオープンソースビルドのため）：
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. **LucidShot** を起動し、**システム設定 → プライバシーとセキュリティ** で **画面収録とシステムオーディオ録音** を許可します。

### Windows（Windows 10/11 x64）
- **インストーラー版（推奨）**：[**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) から **`LucidShot-<version>-win-x64-Setup.exe`** をダウンロード *（自己完結型のため別途ランタイム不要）*。
- **ポータブル版**：**`LucidShot-<version>-win-x64-portable.zip`** をダウンロードして任意のフォルダに展開し、**`LucidShot.exe`** を起動します。
- **超軽量 Lite ZIP（約 7 MB）**：すでに .NET 8 Desktop Runtime をインストール済みの場合は **`LucidShot-<version>-win-x64-lite.zip`** を利用できます。
- **オプション：FFmpeg（MP4/GIF 書き出し用）**：
  ```powershell
  winget install Gyan.FFmpeg
  ```

### ソースからのビルド

<details>
<summary><b>macOS 版をソースからビルド（Swift 5.10+）</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # または --dmg
swift test
```
</details>

<details>
<summary><b>Windows 版をソースからビルド（.NET 8 SDK）</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## キーボードショートカット

| 操作 | macOS | Windows |
| :--- | :---: | :---: |
| スマートキャプチャを開始 | `⌥ A` | `Alt + A` |
| 自動ズーム画面収録 | `⌥ ⇧ R` | `Alt + Shift + R` |
| クリックスルー状態のピン留めをすべて解除 | `⌥ ⇧ X` | `Alt + Shift + X` |
| ウィンドウスナップ／フリー選択を切替 | `Tab` | `Tab` |
| 前回の範囲を再利用／HEX カラーをコピー *（範囲確定前）* | `Q` / `C` | `Q` / `C` |
| ピン留め／装飾／PII 墨消し／GIF／MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR／表抽出／翻訳／AI ビジョンチャット | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| Drive に保存／ローカルに保存／クリップボードにコピー | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## データとプライバシー

- すべてのスクリーンショット、履歴インデックス、収録ファイル、および API 認証情報は **100% ローカルに保存**されます（macOS：`~/Library/Application Support/LucidShot/`、Windows：`%APPDATA%\LucidShot\`）。
- `credentials.json` 内の API キーは、macOS では **マシン固有の AES-256-GCM（`0600`）**、Windows では **Windows DPAPI（`CurrentUser`）** によって保存時に暗号化され、送信時も常に HTTP ヘッダー経由で行われます（URL クエリ文字列には一切含めません）。
- オフラインキャプチャ、注釈、PII 自動モザイク、装飾、ピン留め、GIF/MP4 収録、およびオフライン OCR には**インターネット接続を一切必要としません**。
- ネットワーク通信は、ユーザーが明示的に AI ビジョンチャット、オンライン翻訳、または任意のセルフホスト TTS エンドポイントを実行した場合**のみ**発生します。

---

## サポート・コミュニティ・Star 推移

**LucidShot** が作業時間の短縮や有料ユーティリティの置き換えに役立った場合は、ぜひ GitHub で ⭐ **Star** を付けて開発者仲間にもシェアしていただけると励みになります！

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="X でシェア" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Reddit でシェア" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Hacker News でシェア" /></a>
</p>

- 🗺️ 公開ロードマップ＆機能投票：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 バグ報告・機能要望：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 コントリビューションガイド：[`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Star History</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="LucidShot Star History チャート" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## ライセンス

[MIT License](../../LICENSE) のもとで公開されています。
