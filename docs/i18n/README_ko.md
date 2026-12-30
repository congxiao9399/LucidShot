<div align="center">

# LucidShot

**순수 Swift와 .NET 8로 구현한 초경량 네이티브 macOS & Windows 스크린샷, 자동 확대 화면 녹화, 오프라인 OCR, 원본 위치 번역 및 AI 비전 워크벤치 — Electron 제로.**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · **한국어** · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**공식 웹사이트**](https://congxiao9399.github.io/LucidShot/) · [**macOS & Windows 다운로드**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Full HD 데모 영상 보기 (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 전체 기능 투어 — 캡처, 주석, 꾸미기, 자동 확대 녹화, OCR, 표 추출, 번역, AI 비전 및 10개 언어" width="880" />

*전체 기능 둘러보기: 스마트 캡처 및 11가지 주석 도구 → 원클릭 꾸미기 스튜디오 → 자동 확대 화면 녹화 → 오프라인 OCR 및 표 추출 → 이미지 번역 및 AI 비전 대화 → 10개 언어 실시간 전환 (macOS & Windows).*

</div>

---

> **v1.3.0 주요 업데이트**: 오프라인 **스마트 PII 자동 가리기(`Z`)**(항목별 체크박스·수동 드래그·사용자 `/정규식/`), 꾸미기 스튜디오 **모서리 워터마크**, macOS 원클릭 자동 줌 GIF 내보내기, Windows HiDPI 정밀 지원 및 내장 플레이어, Homebrew 원클릭 설치 및 전역 `lucidshot` CLI: `brew install --cask congxiao9399/tap/lucidshot`

## 왜 LucidShot인가요?

대부분의 화면 캡처 도구는 불편한 양자택일을 강요합니다. 여러 유료 앱(CleanShot X + Screen Studio + Snipaste + OCR 도구)을 따로 구독하며 매년 $80 이상을 지출하거나, RAM을 400 MB 이상 차지하는 무거운 Electron 래퍼 앱을 감수해야 합니다.

**LucidShot**은 100% 무료 MIT 오픈소스 프로젝트이며, 두 데스크톱 플랫폼 모두에서 완전한 네이티브로 개발되었습니다:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: 단기 실행되는 `VisionWorker` 서브프로세스가 작업 후 ML/GPU 메모리를 즉시 회수하여 **유휴 시 약 ~15 MB RAM** 수준을 유지합니다.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)**: Electron 오버헤드가 전혀 없으며, 네이티브 다중 모니터 HiDPI 캡처, 시스템 트레이, 전역 단축키, 포터블 `.zip` 및 `Setup.exe` 설치 프로그램을 지원합니다.

### 주요 도구 비교

| 기능 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **지원 플랫폼** | **macOS & Windows** | macOS 전용 | macOS 전용 | macOS & Win | Windows 전용 |
| **가격 및 라이선스** | **무료 · MIT OSS** | 유료 | 유료 | 부분 유료 | 무료 · GPL |
| **스마트 스냅 + 11가지 주석 + 돋보기** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **화면 고정(플로팅 핀) + 클릭 통과 고스트 모드** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **원클릭 스튜디오 꾸미기 (배경 6종)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **클릭 추적 자동 확대 화면 녹화** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **오프라인 OCR + 스마트 표 CSV/Excel 추출** | ✅ | OCR 전용 | ❌ | ❌ | 플러그인 필요 |
| **원본 위치 이미지 번역 + AI 비전 대화** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10개 언어 실시간 UI (아랍어 RTL 포함)** | ✅ | 영어 전용 | 영어 전용 | 다국어 | 다국어 |

---

## 전체 기능 갤러리

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="스마트 캡처 오버레이, 주석 도구 및 8배 돋보기" />
      <sub><b>1. 정밀 캡처 및 11가지 주석 도구 (<code>⌥A</code> / <code>Alt+A</code>)</b><br />창/UI 자동 스냅, 8× 돋보기 + HEX 복사, 화살표, 단계 번호 ①②, 형광펜, 흐림 효과 및 스티커</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="원클릭 꾸미기 스튜디오" />
      <sub><b>2. 원클릭 꾸미기 스튜디오 (<code>U</code>)</b><br />스튜디오 배경 6종, 여백, 모서리 반경, 그림자 및 화면 비율 프리셋 5종</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="자동 확대 화면 녹화 스튜디오 (라이트)" />
      <sub><b>3. 자동 확대 녹화 스튜디오 — 라이트 (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />클릭 클러스터링 확대, 커서 스무딩, 클릭 파동 효과, SRT 타임라인 및 선택 사항 TTS</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="자동 확대 화면 녹화 스튜디오 (다크)" />
      <sub><b>4. 자동 확대 녹화 스튜디오 — 옵시디언 다크</b><br />무손실 배경 및 확대 재렌더링을 지원하는 적응형 다크 테마</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="오프라인 OCR 및 QR 코드 인식" />
      <sub><b>5. 오프라인 OCR 및 QR/바코드 스캐너 (<code>O</code>)</b><br />즉각적인 다국어 텍스트 추출 및 QR 페이로드 링크 인식</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="스마트 표 추출" />
      <sub><b>6. 스마트 표 추출 (<code>E</code>)</b><br />스크린샷의 표 구조를 복원하여 TSV / Markdown 복사 또는 Excel CSV로 내보내기</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="이미지 번역" />
      <sub><b>7. 원본 위치 및 이중 언어 이미지 번역 (<code>L</code>)</b><br />API 키 없는 빠른 모드 또는 AI 비전으로 스크린샷을 10개 언어로 번역</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="멀티모달 AI 비전 대화" />
      <sub><b>8. 멀티모달 AI 비전 대화 (<code>A</code>)</b><br />추론 과정(reasoning trace)을 포함한 스트리밍 Q&A — DeepSeek, Gemini, OpenAI, OpenRouter & Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="macOS 환경설정 및 10개 언어 전환기" />
      </picture>
      <sub><b>9. macOS 환경설정 및 10개 언어 실시간 전환</b><br />기본값 영어 · 재시작 없이 즉시 전환 (아랍어 RTL 레이아웃 포함)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows 네이티브 WPF 에디션" />
      </picture>
      <sub><b>10. 네이티브 Windows 10/11 에디션 (.NET 8 WPF)</b><br />Electron 제로 · 시스템 트레이, 전역 단축키 및 10개 언어 완벽 지원</sub>
    </td>
  </tr>
</table>

---

## 핵심 기능

### 10개 언어 네이티브 인터페이스 (기본값: 영어)
- 기본적으로 **영어**(English)로 실행되며 **환경설정 → 일반 → 인터페이스 언어** 또는 **메뉴 막대 / 시스템 트레이 → 언어**에서 재시작 없이 실시간으로 전환할 수 있습니다.
- **10개 언어**의 완전한 UI 동등성 기본 내장:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(완전한 오른쪽-왼쪽 RTL 레이아웃)*

### 정밀 캡처, 주석 및 화면 고정 (플로팅 핀)
- **스마트 스냅 (`Tab`)**: 창과 macOS 손쉬운 사용(Accessibility) UI 요소를 자동 감지합니다. 사각형/원형 전환 (`X`), 이전 선택 영역 재사용 (`Q`), `3초` / `5초` 지연 캡처, 스크롤 긴 스크린샷 (`W`, macOS), 8배 픽셀 돋보기 + HEX 색상 복사 (`C`)를 지원합니다.
- **11가지 주석 도구**: 선택 (`D`), 사각형 (`R`), 타원 (`C`), 화살표 (`V`), 브러시 (`B`), 형광펜 (`H`), 단계 번호 (`N`), 텍스트 (`T`), 170+종 이모지 및 사용자 지정 스티커 (`K`), 모자이크 (`M`), 흐림 효과 (`F`), 실행 취소 (`⌘Z` / `Ctrl+Z`).
- **플로팅 핀 스튜디오 (`P`)**: 캡처 이미지를 항상 위에 고정하고 스크롤 확대/축소, `Option/Alt + 스크롤` 투명도 조절, 화면 가장자리 도킹 (`M`), 클릭 통과 고스트 모드 (`X` / 전역 종료 `⌥⇧X` 또는 `Alt+Shift+X`)를 사용할 수 있습니다.

### 자동 확대 화면 녹화 (`⌥⇧R` / `Alt+Shift+R`) 및 GIF 녹화 (`I`)
- **클릭 추적 자동 확대**: 부드러운 클릭 클러스터링, Catmull-Rom 커서 스무딩, 클릭 파동 효과, 레터박스 없는 화면 클램핑, 스튜디오 배경 및 녹화 후 실시간 재렌더링을 제공합니다.
- **선택 사항 사용자 지정 HTTP TTS 내레이션**: 자체 호스팅 HTTP TTS 서버를 연결해 `-18 dB` 배경 오디오 자동 줄이기(덕킹)가 적용된 음성 내레이션과 UTF-8 `.srt` 자막을 생성할 수 있습니다([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### 오프라인 비전, 번역, AI 대화 및 클라우드 아카이브
- **오프라인 OCR (`O`) 및 스마트 표 추출 (`E`)**: 텍스트, QR 코드 및 구조화된 TSV/CSV/Markdown 표를 오프라인으로 추출합니다.
- **이미지 번역 (`L`) 및 AI 비전 대화 (`A`)**: API 키 없는 무료 빠른 번역에 더해 **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** 및 **오프라인 로컬 Ollama**용 기본 프리셋을 제공합니다.
- **검색 가능한 기록 및 Google Drive 동기화 (`G`)**: 로컬 OCR 색인 기반 스크린샷 기록 검색과 Google Drive 데스크톱 월별 자동 아카이빙(`LucidShot Captures/YYYY-MM/`)을 지원합니다.

---

## 다운로드 및 설치

### macOS (macOS 14+ Apple Silicon)
1. [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)에서 **`LucidShot-<version>.dmg`** 파일을 다운로드합니다.
2. **`LucidShot.app`** 앱을 **`Applications`** 폴더로 드래그합니다.
3. 오픈소스 커뮤니티 빌드는 유료 Apple 공증 인증서 대신 애드혹(ad-hoc) 서명을 사용하므로, 최초 실행 전에 터미널에서 다음 명령을 한 번 실행하세요:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. **LucidShot**을 실행한 뒤 **시스템 설정 → 개인정보 보호 및 보안**에서 **화면 및 시스템 오디오 녹음**(선택 사항으로 **손쉬운 사용**) 권한을 허용합니다.

### Windows (Windows 10/11 x64)
- **설치 프로그램 (권장)**: [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)에서 **`LucidShot-<version>-win-x64-Setup.exe`** 파일을 다운로드하여 설치 마법사를 실행하세요 *(별도의 .NET 런타임 불필요)*.
- **포터블 (무설치)**: **`LucidShot-<version>-win-x64-portable.zip`** 압축 파일을 다운로드해 원하는 폴더에 압축을 풀고 **`LucidShot.exe`** 파일을 실행하세요.
- **선택 사항 FFmpeg (MP4/GIF 내보내기용)** 및 **Tesseract (오프라인 OCR용)**:
  ```powershell
  winget install Gyan.FFmpeg
  ```

### 소스에서 직접 빌드

<details>
<summary><b>macOS 소스에서 빌드하기 (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # or --dmg
swift test
```
</details>

<details>
<summary><b>Windows 소스에서 빌드하기 (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## 키보드 단축키

| 동작 | macOS | Windows |
| :--- | :---: | :---: |
| 스마트 캡처 시작 | `⌥ A` | `Alt + A` |
| 자동 확대 화면 녹화 | `⌥ ⇧ R` | `Alt + Shift + R` |
| 모든 고정 창 클릭 통과 고스트 모드 종료 | `⌥ ⇧ X` | `Alt + Shift + X` |
| 창 스냅 / 자유 선택 전환 | `Tab` | `Tab` |
| 이전 선택 영역 재사용 / HEX 색상 복사 *(영역 고정 전)* | `Q` / `C` | `Q` / `C` |
| 화면 고정 / 꾸미기 / GIF / MP4 녹화 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / 표 추출 / 번역 / AI 비전 대화 | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Drive 저장 / 로컬 저장 / 클립보드에 복사 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 데이터 및 개인정보 보호

- 모든 스크린샷, 기록 색인, 녹화 영상 및 API 자격 증명은 **100% 로컬에 저장**됩니다(macOS: `~/Library/Application Support/LucidShot/`, Windows: `%APPDATA%\LucidShot\`).
- 오프라인 캡처, 주석, 꾸미기, 화면 고정, GIF/MP4 녹화 및 오프라인 OCR은 **인터넷 연결 없이** 완전히 동작합니다.
- 네트워크 요청은 사용자가 명시적으로 AI 비전 대화, 온라인 번역 또는 선택 사항인 자체 호스팅 TTS 엔드포인트를 호출할 때**만** 발생합니다.

---

## 지원 및 기여

LucidShot이 작업 시간을 줄여 주었거나 유료 유틸리티를 대체하는 데 도움이 되었다면, GitHub에서 ⭐ **Star**를 눌러 주시고 주변에도 공유해 주세요!

- 💬 질문 및 아이디어: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 버그 제보 및 기능 요청: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 기여 가이드: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## 라이선스

[MIT 라이선스](../../LICENSE)로 배포됩니다.
---

## v1.2.0 주요 업그레이드

- **스마트 개인정보 자동 가리기 (`Z` · 100% 오프라인)** : 스크린샷 공유 전 API 키(`sk-`, `ghp_`, `AIza`, `AKIA`), JWT, 이메일, 전화번호, IPv4, 카드 번호를 자동 감지하여 모자이크 / 블러 / 단색 바로 즉시 보호합니다 (macOS & Windows 지원).
- **macOS 유니버설 바이너리 (Apple Silicon & Intel) & 공식 Homebrew Tap**:
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **녹화 스튜디오 자르기 · 배속 · 수동 줌 키프레임**: 시작/종료 구간 자르기, `0.75×`–`2.0×` 재생 속도, 타임라인 수동 줌 키프레임 추가 지원.
- **Windows 내장 네이티브 오프라인 OCR & ~7 MB Lite 패키지**: Windows 10/11 기본 `Windows.Media.Ocr`(외부 설치 불필요) 기반 스마트 표 추출(`E`), 텍스트(`T`), 블러(`F`), 원형 선택(`X`), 스크롤 캡처(`W`), 사용자 지정 단축키 녹화, Windows 11 다크 타이틀바 및 초경량 `win-x64-lite.zip` 지원.
- **macOS CLI 자동화 & 앱 내 업데이트 확인**: Raycast / Alfred / 셸 스크립트에서 `LucidShot capture --redact --output shot.png` 실행 가능.
