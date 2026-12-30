<div align="center">

# LucidShot

**純粋な Swift と .NET 8 で構築された、超軽量・ネイティブ設計の macOS / Windows 向けスクリーンショット、自動ズーム画面収録、オフライン OCR、インプレース翻訳、AI ビジョンワークベンチ（Electron 完全不使用）。**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · **日本語** · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**公式サイト**](https://congxiao9399.github.io/LucidShot/) · [**macOS / Windows 版をダウンロード**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**フル HD デモ動画を見る (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 全機能プロダクトツアー — キャプチャ、注釈、装飾、自動ズーム画面収録、OCR、表抽出、翻訳、AI ビジョン、10 言語対応" width="880" />

*全機能ウォークスルー：スマートキャプチャ＆ 11 種類の注釈ツール → ワンクリック装飾スタジオ → 自動ズーム画面収録 → オフライン OCR ＆スマート表抽出 → 画像翻訳＆ AI ビジョンチャット → 10 言語リアルタイム切替（macOS / Windows）。*

</div>

---

> **v1.3.0 新機能**：オフライン **スマート機密自動マスク（`Z`）**（項目別ON/OFF・手動ドラッグ枠・カスタム`/正規表現/`対応）、美化スタジオの**コーナー透かし**、macOS ワンクリック自動ズーム GIF 書き出し、Windows HiDPI 対応＆内蔵プレーヤー、さらに Homebrew 一発インストール＆グローバル `lucidshot` CLI：`brew install --cask congxiao9399/tap/lucidshot`

## なぜ LucidShot なのか？

従来のキャプチャツールの多くは厳しい妥協を強います。複数の個別アプリ（CleanShot X + Screen Studio + Snipaste + OCR ツール）に年間 $80 以上を払い続けるか、400 MB 以上のメモリを消費する肥大化した Electron 製ラッパーで我慢するかの二択になりがちです。

**LucidShot** は完全無料・MIT オープンソースであり、両デスクトッププラットフォーム向けに完全ネイティブで実装されています。
- **macOS 版（`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`）**：短命な `VisionWorker` サブプロセスが処理完了と同時に ML / GPU メモリを即座に解放し、**アイドル時のメモリ消費量を約 15 MB** に抑えます。
- **Windows 版（`C# + .NET 8 WPF + Win32/DWM`）**：Electron のオーバーヘッドを一切排除し、ネイティブのマルチモニター HiDPI キャプチャ、システムトレイ常駐、グローバルホットキーに対応。ポータブル版 `.zip` と `Setup.exe` インストーラーの両方を提供しています。

### 機能比較

| 機能 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **対応プラットフォーム** | **macOS & Windows** | macOS のみ | macOS のみ | macOS & Win | Windows のみ |
| **価格・ライセンス** | **無料 · MIT OSS** | 有料 | 有料 | フリーミアム | 無料 · GPL |
| **スマートスナップ + 11 種の注釈 + 拡大鏡** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **フローティングピン留め + クリックスルーモード** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **ワンクリック装飾スタジオ（6 種の背景）** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **クリック追従の自動ズーム画面収録** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **オフライン OCR + スマート表抽出（CSV / Excel）** | ✅ | OCR のみ | ❌ | ❌ | プラグイン |
| **インプレース画像翻訳 + AI ビジョンチャット** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10 言語ライブ UI（アラビア語 RTL 対応）** | ✅ | 英語のみ | 英語のみ | 多言語 | 多言語 |

---

## 全機能ギャラリー

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="スマートキャプチャオーバーレイ、注釈ツールと 8 倍拡大鏡" />
      <sub><b>1. 高精度キャプチャ＆ 11 種の注釈ツール（<code>⌥A</code> / <code>Alt+A</code>）</b><br />ウィンドウ／UI 要素スナップ、8 倍拡大鏡＋HEX コピー、矢印、ステップ番号 ①②、蛍光ペン、ぼかし、ステッカー</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="ワンクリック装飾スタジオ" />
      <sub><b>2. ワンクリック装飾スタジオ（<code>U</code>）</b><br />6 種類のスタジオ背景、余白、角丸、ドロップシャドウ、5 種類のアスペクト比プリセット</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="自動ズーム画面収録スタジオ（ライト）" />
      <sub><b>3. 自動ズーム画面収録スタジオ — ライト（<code>⌥⇧R</code> / <code>Alt+Shift+R</code>）</b><br />クリッククラスタリング自動ズーム、滑らかなカーソル補間、クリック波紋、SRT タイムライン、オプション TTS</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="自動ズーム画面収録スタジオ（ダーク）" />
      <sub><b>4. 自動ズーム画面収録スタジオ — オブシディアンダーク</b><br />アダプティブダークテーマ、収録後のロスレス背景変更・ズーム再レンダリングに対応</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="オフライン OCR と QR コード認識" />
      <sub><b>5. オフライン OCR ＆ QR / バーコードスキャナー（<code>O</code>）</b><br />多言語テキストの高速抽出と QR ペイロードリンクの即時検出</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="スマート表抽出" />
      <sub><b>6. スマート表抽出（<code>E</code>）</b><br />スクリーンショット内の表構造を復元し、TSV / Markdown コピーまたは Excel 用 CSV で書き出し</sub>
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
      <sub><b>9. macOS 設定＆ 10 言語リアルタイム切替</b><br />デフォルト英語 · アプリ再起動なしで即座に切替（アラビア語 RTL レイアウト対応）</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows ネイティブ WPF 版" />
      </picture>
      <sub><b>10. ネイティブ Windows 10/11 版（.NET 8 WPF）</b><br />Electron 不使用 · システムトレイ、グローバルホットキー、完全 10 言語対応</sub>
    </td>
  </tr>
</table>

---

## 主な機能

### 10 言語ネイティブ UI（デフォルト：英語）
- 初回起動時は **English** で起動し、**設定 → 一般 → 表示言語** または **メニューバー / システムトレイ → Language** から再起動なしで即座に切り替えられます。
- **10 言語**で完全同一の UI 体験を標準搭載：
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *（完全な右から左への RTL レイアウトに対応）*

### 高精度キャプチャ・注釈・フローティングピン留め
- **スマートスナップ（`Tab`）**：ウィンドウおよび macOS アクセシビリティ UI 要素を自動検出。矩形／円形切替（`X`）、前回範囲の再利用（`Q`）、`3s` / `5s` タイマーキャプチャ、スクロール長尺キャプチャ（`W`、macOS）、8 倍ピクセル拡大鏡＋HEX カラーコピー（`C`）に対応。
- **11 種類の注釈ツール**：選択（`D`）、矩形（`R`）、楕円（`C`）、矢印（`V`）、ブラシ（`B`）、蛍光ペン（`H`）、ステップ番号（`N`）、テキスト（`T`）、170 種類以上の絵文字＆カスタムステッカー（`K`）、モザイク（`M`）、ぼかし（`F`）、取り消す（`⌘Z` / `Ctrl+Z`）。
- **フローティングピン留めスタジオ（`P`）**：キャプチャ画像を常に最前面に表示。スクロールによる拡大縮小、`Option/Alt + スクロール` での不透明度調整、画面端へのドット収納（`M`）、クリックスルー・ゴーストモード（`X` / グローバル解除 `⌥⇧X` または `Alt+Shift+X`）を備えています。

### 自動ズーム画面収録（`⌥⇧R` / `Alt+Shift+R`）＆ GIF 収録（`I`）
- **クリック追従自動ズーム**：滑らかなクリッククラスタリング、Catmull-Rom カーソル補間、クリック波紋エフェクト、黒帯ゼロのビューポート固定、スタジオ背景、収録後のリアルタイム再レンダリングをサポート。
- **オプションのカスタム HTTP TTS ナレーション**：任意のセルフホスト HTTP TTS サーバーと連携し、音声ナレーションと UTF-8 `.srt` 字幕を生成。BGM・システム音声を `-18 dB` で自動ダッキング合成します（[`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)）。

### オフライン Vision・翻訳・AI チャット・クラウドアーカイブ
- **オフライン OCR（`O`）＆スマート表抽出（`E`）**：テキストや QR コードを瞬時に抽出し、構造化された TSV / CSV / Markdown の表として出力。
- **画像翻訳（`L`）＆ AI ビジョンチャット（`A`）**：無料の高速翻訳に加え、**DeepSeek**、**Google Gemini**、**OpenAI**、**OpenRouter**、**ローカルオフライン Ollama** のプリセットを標準内蔵。
- **検索可能な履歴＆ Google Drive 同期（`G`）**：ローカルでの OCR 全文検索インデックスと、Google Drive デスクトップ版への月別自動アーカイブ（`LucidShot Captures/YYYY-MM/`）に対応。

---

## ダウンロードとインストール

### macOS（macOS 14+ Apple Silicon）
1. [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) から **`LucidShot-<version>.dmg`** をダウンロードします。
2. **`LucidShot.app`** を **`Applications`（アプリケーション）** フォルダへドラッグします。
3. オープンソースコミュニティ向けビルドは有料の Apple 公証証明書を使用しないアドホック署名となっているため、初回起動前に一度だけ以下を実行してください：
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. **LucidShot** を起動し、**システム設定 → プライバシーとセキュリティ** で **画面収録とシステムオーディオ録音**（および任意で **アクセシビリティ**）を許可します。

### Windows（Windows 10/11 x64）
- **インストーラー版（推奨）**：[**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) から **`LucidShot-<version>-win-x64-Setup.exe`** をダウンロードし、ウィザードに従ってインストールします *（別途 .NET ランタイムのインストールは不要です）*。
- **ポータブル版**：**`LucidShot-<version>-win-x64-portable.zip`** をダウンロードして任意のフォルダに展開し、**`LucidShot.exe`** を起動します。
- **オプション：FFmpeg（MP4/GIF 書き出し用）** ＆ **Tesseract（オフライン OCR 用）**：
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
| ピン留め／装飾／GIF 収録／MP4 収録 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR／表抽出／翻訳／AI ビジョンチャット | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Drive に保存／ローカルに保存／クリップボードにコピー | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## データとプライバシー

- すべてのスクリーンショット、履歴インデックス、収録ファイル、および API 認証情報は **100% ローカルに保存**されます（macOS：`~/Library/Application Support/LucidShot/`、Windows：`%APPDATA%\LucidShot\`）。
- オフラインキャプチャ、注釈、装飾、ピン留め、GIF/MP4 収録、およびオフライン OCR には**インターネット接続を一切必要としません**。
- ネットワーク通信は、ユーザーが明示的に AI ビジョンチャット、オンライン翻訳、または任意のセルフホスト TTS エンドポイントを実行した場合**のみ**発生します。

---

## サポートとコントリビューション

LucidShot が作業時間の短縮や有料ユーティリティの置き換えに役立った場合は、ぜひ GitHub で ⭐ **Star** を付けて応援・シェアしていただけると励みになります！

- 💬 質問・アイデア：[GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 バグ報告・機能要望：[GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 コントリビューションガイド：[`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## ライセンス

[MIT License](../../LICENSE) のもとで公開されています。
---

## v1.2.0 の主な新機能

- **スマート個人情報自動モザイク（`Z` · 100% オフライン）**：共有前に API キー（`sk-`, `ghp_`, `AIza`, `AKIA`）、JWT、メールアドレス、電話番号、IPv4、カード番号を自動検出し、モザイク／ぼかし／黒塗りバーで一括保護（macOS & Windows 対応）。
- **macOS ユニバーサルバイナリ（Apple Silicon & Intel）＆公式 Homebrew Tap**：
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **録画スタジオのトリミング・倍速・手動ズームキーフレーム**：開始／終了トリミング、`0.75×`–`2.0×` 再生速度、手動ズームポイント追加に対応。
- **Windows ネイティブ内蔵オフライン OCR ＆ 約 3 MB Lite 版**：Windows 10/11 標準の `Windows.Media.Ocr`（外部依存なし）による文字・表抽出（`E`）、テキスト（`T`）、ぼかし（`F`）、円形選択（`X`）、スクロール長図（`W`）、カスタムショートカット録音、Windows 11 ダークタイトルバー、軽量 `win-x64-lite.zip` を追加。
- **macOS CLI 自動化＆アプリ内アップデート確認**：`LucidShot capture --redact --output shot.png` や `LucidShot redact in.png out.png` で Raycast / Alfred 連携に対応。
