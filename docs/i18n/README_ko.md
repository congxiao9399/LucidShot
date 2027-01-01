<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="LucidShot 앱 아이콘" />

# LucidShot

**연간 $130+ 상당의 CleanShot X + Screen Studio + Snipaste + OCR 조합을 약 ~15 MB 네이티브 MIT 오픈소스 스튜디오 하나로 대체하세요.**
*순수 Swift(macOS 유니버설)와 네이티브 .NET 8 WPF(Windows 10/11)로 구현 — Electron 제로, 오프라인 개인정보(PII) 자동 가리기(`Z`), 자동 확대 녹화 및 원클릭 GIF, 10개 언어 실시간 전환을 지원합니다.*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · **한국어** · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**공식 웹사이트**](https://congxiao9399.github.io/LucidShot/) · [**macOS & Windows 다운로드**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Full HD 데모 보기 (MP4)**](../assets/lucidshot-showcase.mp4) · [**로드맵 투표 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot 전체 기능 투어 — 캡처, 개인정보(PII) 자동 가리기, 꾸미기, 자동 확대 녹화, OCR, 표 추출, 번역, AI 비전 및 10개 언어" width="880" />

*전체 기능 둘러보기: 스마트 캡처 및 벡터 주석 → 오프라인 스마트 개인정보(PII) 자동 가리기(`Z`) → 꾸미기 및 워터마크 → 자동 확대 화면 및 GIF 녹화 → 오프라인 OCR 및 스마트 표 추출 → 이미지 번역 및 AI 비전 → 10개 언어 실시간 전환 (macOS & Windows).*

</div>

> **⚡ 10초 만에 설치하기:**
> - **macOS (Homebrew — Gatekeeper 자동 해제 및 전역 `lucidshot` CLI 연결):** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 및 직접 DMG 설치:** [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)에서 `Setup.exe`, `~7 MB Lite ZIP`, `Portable ZIP` 또는 `Universal .dmg` 다운로드
> - ⭐ **LucidShot이 마음에 드셨나요?** 상단의 **Star**를 눌러 주시면 더 많은 개발자가 무료, Electron 제로 네이티브 도구를 발견하는 데 큰 도움이 됩니다!

---

## 왜 LucidShot인가요?

대부분의 화면 캡처 도구는 불편한 양자택일을 강요합니다. 여러 유료 앱(CleanShot X + Screen Studio + Snipaste + OCR 도구)을 따로 구독하며 매년 $80 이상을 지출하거나, RAM을 400 MB 이상 차지하는 무거운 Electron 래퍼 앱을 감수해야 합니다.

**LucidShot**은 100% 무료 MIT 오픈소스 프로젝트이며, 두 데스크톱 플랫폼 모두에서 완전한 네이티브로 개발되었습니다:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: 유니버설 바이너리(`arm64` + `x86_64`)를 제공하며, 단기 실행되는 `VisionWorker` 서브프로세스가 작업 후 ML/GPU 메모리를 즉시 회수해 **유휴 시 약 ~15 MB RAM** 수준을 유지합니다. 공식 Homebrew Tap과 전역 `lucidshot` CLI도 기본 포함됩니다.
- **Windows (`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`)**: Electron 오버헤드가 전혀 없으며, 네이티브 다중 DPI(`125%–250%`) 정밀 캡처, 내장 오프라인 OCR, 내장 비디오 플레이어, CLI 하위 명령, 포터블 `.zip`, ~7 MB Lite ZIP 및 `Setup.exe` 설치 프로그램을 지원합니다.

### 주요 도구 비교

| 기능 | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **지원 플랫폼** | **macOS 유니버설 & Win** | macOS 전용 | macOS 전용 | macOS & Win | Windows 전용 |
| **가격 및 라이선스** | **무료 · MIT OSS** | 유료 | 유료 | 부분 유료 | 무료 · GPL |
| **오프라인 스마트 PII 자동 가리기 (`Z`) + 정규식** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **스마트 스냅 + 11가지 벡터 주석 + 돋보기** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **화면 고정(플로팅 핀) + 클릭 통과 고스트 모드** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **꾸미기 스튜디오 + 모서리 워터마크** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **자동 확대 녹화 + 구간 자르기, 배속 및 GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **내장 오프라인 OCR + 스마트 표 CSV 추출** | ✅ 양쪽 OS | OCR 전용 | ❌ | ❌ | 플러그인 필요 |
| **원본 위치 이미지 번역 + AI 비전 대화** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **10개 언어 실시간 UI (아랍어 RTL 포함)** | ✅ | 영어 전용 | 영어 전용 | 다국어 | 다국어 |

---

## 전체 기능 갤러리

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="스마트 캡처 오버레이, 벡터 주석 및 8배 돋보기" />
      <sub><b>1. 정밀 캡처 및 벡터 주석 (<code>⌥A</code> / <code>Alt+A</code>)</b><br />창/UI 자동 스냅, 8× 돋보기 + HEX 복사, 채워진 벡터 화살표, <code>Shift</code> 각도 고정, 단계 번호 ①② 및 흐림 효과</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="스마트 개인정보(PII) 자동 가리기 스튜디오" />
      <sub><b>2. 스마트 개인정보(PII) 자동 가리기 (<code>Z</code>) — 100% 오프라인</b><br />API 키, JWT, 이메일, 전화번호, IP 및 카드 번호 자동 감지 — 항목별 토글, 드래그 영역 지정 및 사용자 지정 정규식</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="원클릭 꾸미기 스튜디오" />
      <sub><b>3. 원클릭 꾸미기 스튜디오 및 워터마크 (<code>U</code>)</b><br />스튜디오 배경 6종, 여백, 모서리 반경, 그림자, 화면 비율 프리셋 5종 및 선택 사항 모서리 워터마크</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="자동 확대 화면 녹화 스튜디오 (라이트)" />
      <sub><b>4. 자동 확대 녹화 스튜디오 (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />클릭 클러스터링 확대, 구간 자르기(In/Out), 0.75×–2× 배속, 수동 키프레임, 원클릭 GIF 및 선택 사항 TTS</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="오프라인 OCR 및 QR 코드 인식" />
      <sub><b>5. 내장 오프라인 OCR 및 QR 스캐너 (<code>O</code>)</b><br />네이티브 Apple Vision(macOS) 및 Windows 10/11 OCR — 즉각적인 텍스트 추출 및 QR 링크 인식</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="스마트 표 추출" />
      <sub><b>6. 스마트 표 추출 (<code>E</code>)</b><br />macOS 및 Windows에서 스크린샷의 표를 복원 — TSV / Markdown 복사 또는 Excel CSV 내보내기</sub>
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
      <sub><b>9. macOS 유니버설 에디션 및 10개 언어 전환</b><br />Apple Silicon & Intel · Homebrew Tap · 전역 <code>lucidshot</code> CLI 및 앱 내 업데이트 확인</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Windows 네이티브 WPF 에디션" />
      </picture>
      <sub><b>10. 네이티브 Windows 10/11 에디션 (.NET 8 WPF)</b><br />Electron 제로 · HiDPI 정밀 캡처, WinRT OCR, 스크롤 HUD, 내장 플레이어, CLI 및 ~7 MB Lite ZIP</sub>
    </td>
  </tr>
</table>

---

## 핵심 기능

### 스마트 개인정보(PII) 자동 가리기 (`Z`) — 100% 오프라인 프라이버시
- 스크린샷을 공유하기 전에 기기 내부에서 **API 키**(`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), **데이터베이스/브로커 연결 URI**(`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), **PEM 개인 키 헤더**, **JWT / Bearer 토큰**, **이메일 주소**, **전화번호**, **IPv4 주소**, **Luhn 검증 은행 카드 번호**, **중국 18자리 주민등록번호 / 미국 SSN**을 자동으로 감지해 가립니다.
- **macOS**와 **Windows** 모두에서 세밀한 제어를 제공합니다. **픽셀 모자이크**, **가우시안 흐림 효과**, **단색 가림막** 스타일을 실시간으로 전환하고, 체크박스로 **개별 항목**을 켜고 끌 수 있으며, **미리보기에서 직접 드래그**해 수동 가리기 영역을 추가(`수동 영역 취소` / `Undo Box`)하거나 ReDoS로부터 안전한 **사용자 지정 키워드 / `/regex/`** 패턴(예: `/EMP-\d{2,6}/` 같은 쉼표 수량자 포함)을 등록하고 **원본과 비교**로 결과를 즉시 확인할 수 있습니다.

### 10개 언어 네이티브 인터페이스 (기본값: 영어)
- 기본적으로 **영어**(English)로 실행되며(시스템 라이트/다크 테마 자동 연동) **환경설정 → 일반 → 인터페이스 언어** 또는 **메뉴 막대 / 시스템 트레이 → 언어**에서 재시작 없이 실시간으로 전환할 수 있습니다.
- **10개 언어**의 100% UI 동등성 기본 내장 (711개 문자열):
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(완전한 오른쪽-왼쪽 RTL 레이아웃)*

### 정밀 캡처, 벡터 주석, 꾸미기 워터마크 및 화면 고정 (플로팅 핀)
- **스마트 스냅 (`Tab`)**: 창과 macOS 손쉬운 사용(Accessibility) UI 요소를 자동 감지하며, Windows 모니터별 혼합 DPI(`125%–250%`) 환경에서도 픽셀 단위로 정확하게 동작합니다. 사각형/원형 전환 (`X`), 이전 선택 영역 재사용 (`Q`), `3초` / `5초` 지연 캡처, 플로팅 **중지 및 이어붙이기(Stop & Stitch) HUD**가 포함된 스크롤 긴 스크린샷 (`W`), 8배 픽셀 돋보기 + HEX 색상 복사 (`C`)를 지원합니다.
- **11가지 주석 도구**: 선택 (`D`), 사각형 (`R`, `Shift`로 정사각형), 타원 (`C`, `Shift`로 정원), 채워진 벡터 화살표 (`V`, `Shift`로 45° 고정), 브러시 (`B`), 형광펜 (`H`), 단계 번호 (`N`), 텍스트 (`T`), 170+종 이모지 및 사용자 지정 스티커 (`K`), 모자이크 (`M`), 가우시안 흐림 효과 (`F`), 실행 취소 (`⌘Z` / `Ctrl+Z`).
- **꾸미기 스튜디오 (`U`) 및 화면 고정 (`P`)**: 스튜디오 배경 6종, 화면 비율 프리셋 5종, **선택 사항 모서리 워터마크**, 스크롤 확대/축소와 `Option/Alt + 스크롤` 투명도 조절이 가능한 항상 위 플로팅 핀, 화면 가장자리 도킹 (`M`), 클릭 통과 고스트 모드 (`X` / 전역 종료 `⌥⇧X` 또는 `Alt+Shift+X`)를 제공합니다.

### 자동 확대 화면 녹화 (`⌥⇧R` / `Alt+Shift+R`) 및 원클릭 자동 확대 GIF
- **클릭 추적 자동 확대 + 구간 자르기, 배속 및 GIF**: 부드러운 클릭 클러스터링, Catmull-Rom 커서 스무딩, 클릭 파동 효과, 레터박스 없는 화면 클램핑, **구간 자르기(Trim In/Out)**, **재생 속도 (`0.75×`–`2.0×`)**, **수동 줌 키프레임**, macOS **원클릭 자동 확대 GIF 내보내기**, Windows **내장 인라인 MP4 플레이어**를 제공합니다.
- **선택 사항 사용자 지정 HTTP TTS 내레이션**: 자체 호스팅 HTTP TTS 서버를 연결해 `-18 dB` 배경 오디오 자동 줄이기(덕킹)가 적용된 음성 내레이션과 UTF-8 `.srt` 자막을 생성할 수 있습니다([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### 오프라인 비전, 번역, AI 대화, 크로스 플랫폼 CLI 및 클라우드 아카이브
- **내장 오프라인 OCR (`O`) 및 스마트 표 추출 (`E`)**: macOS에서는 Apple Vision, Windows에서는 내장 **Windows 10/11 `Windows.Media.Ocr`**(외부 종속성 제로)을 사용해 텍스트, QR 코드 및 구조화된 TSV/CSV/Markdown 표를 오프라인으로 추출합니다.
- **이미지 번역 (`L`) 및 AI 비전 대화 (`A`)**: API 키 없는 무료 빠른 번역에 더해 macOS와 Windows 양쪽 모두에서 **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** 및 **오프라인 로컬 Ollama** 기본 프리셋을 제공합니다.
- **크로스 플랫폼 CLI 자동화 (Raycast / Alfred / PowerShell / Shell)**:
  ```bash
  # macOS (Homebrew Cask 설치 시 전역 `lucidshot` 심볼릭 링크 자동 등록)
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows (Setup.exe에서 "Add LucidShot to User PATH"를 활성화하거나 LucidShot.exe 직접 실행)
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **검색 가능한 기록 및 Google Drive 동기화 (`G`)**: 로컬 OCR 색인 기반 스크린샷 기록 검색(메뉴 막대 및 Windows 시스템 트레이의 즉시 열기 **최근 캡처** 하위 메뉴 포함)과 Google Drive 데스크톱 월별 자동 아카이빙(`LucidShot Captures/YYYY-MM/`)을 지원합니다.

---

## 다운로드 및 설치

### macOS (macOS 14+ 유니버설 — Apple Silicon & Intel)
- **Homebrew (권장 — 명령 한 줄로 격리 속성 자동 해제 및 전역 `lucidshot` CLI 연결):**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **유니버설 DMG 직접 설치:**
  1. [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)에서 **`LucidShot-<version>.dmg`** 파일을 다운로드하고 **`LucidShot.app`** 앱을 **`Applications`** 폴더로 드래그합니다.
  2. 최초 실행 전에 터미널에서 다음 명령을 한 번 실행하세요 (애드혹 서명된 오픈소스 빌드):
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. **LucidShot**을 실행한 뒤 **시스템 설정 → 개인정보 보호 및 보안**에서 **화면 및 시스템 오디오 녹음** 권한을 허용합니다.

### Windows (Windows 10/11 x64)
- **설치 프로그램 (권장)**: [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)에서 **`LucidShot-<version>-win-x64-Setup.exe`** 파일을 다운로드해 설치하세요 *(자체 포함 빌드로 별도 런타임 불필요)*.
- **포터블 (무설치)**: **`LucidShot-<version>-win-x64-portable.zip`** 압축 파일을 다운로드해 원하는 폴더에 압축을 풀고 **`LucidShot.exe`** 파일을 실행하세요.
- **초경량 Lite ZIP (~7 MB)**: 이미 .NET 8 Desktop Runtime이 설치되어 있다면 **`LucidShot-<version>-win-x64-lite.zip`** 파일을 다운로드해 더욱 가볍게 사용할 수 있습니다.
- **선택 사항 FFmpeg (MP4/GIF 내보내기용)**:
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
| 화면 고정 / 꾸미기 / PII 가리기 / GIF / MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / 표 추출 / 번역 / AI 비전 대화 | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| Drive 저장 / 로컬 저장 / 클립보드에 복사 | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## 데이터 및 개인정보 보호

- 모든 스크린샷, 기록 색인, 녹화 영상 및 API 자격 증명은 **100% 로컬에 저장**됩니다(macOS: `~/Library/Application Support/LucidShot/`, Windows: `%APPDATA%\LucidShot\`).
- `credentials.json` 내의 API 키는 저장 시 macOS에서는 **기기 바인딩 AES-256-GCM (`0600`)**, Windows에서는 **Windows DPAPI (`CurrentUser`)** 방식으로 암호화되며, 항상 HTTP 헤더를 통해서만 전송됩니다(URL 쿼리 문자열에는 절대 포함되지 않음).
- 오프라인 캡처, 주석, 개인정보(PII) 자동 가리기, 꾸미기, 화면 고정, GIF/MP4 녹화 및 오프라인 OCR은 **인터넷 연결 없이** 완전히 동작합니다.
- 네트워크 요청은 사용자가 명시적으로 AI 비전 대화, 온라인 번역 또는 선택 사항인 자체 호스팅 TTS 엔드포인트를 호출할 때**만** 발생합니다.

---

## 지원, 커뮤니티 및 Star 히스토리

**LucidShot**이 작업 시간을 줄여 주었거나 유료 유틸리티를 대체하는 데 도움이 되었다면, GitHub에서 ⭐ **Star**를 눌러 주시고 동료 개발자분들과도 공유해 주세요!

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="X에 공유하기" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Reddit에 공유하기" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Hacker News에서 토론하기" /></a>
</p>

- 🗺️ 공개 로드맵 및 기능 투표: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 버그 제보 및 기능 요청: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 기여 가이드: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Star 히스토리</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="LucidShot Star 히스토리 차트" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## 라이선스

[MIT 라이선스](../../LICENSE)로 배포됩니다.
