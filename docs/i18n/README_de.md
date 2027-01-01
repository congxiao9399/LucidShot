<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="LucidShot App-Symbol" />

# LucidShot

**Ersetzen Sie CleanShot X + Screen Studio + Snipaste + OCR im Wert von über 130 $/Jahr durch ein einziges ~15 MB großes, natives MIT-Open-Source-Studio.**
*Reines Swift (macOS Universal) & natives .NET 8 WPF (Windows 10/11) – null Electron, Offline-PII-Auto-Schwärzung (`Z`), Auto-Zoom-Aufnahme & 1-Klick-GIF sowie 10 Live-Sprachen.*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · **Deutsch** · [العربية](README_ar.md)

🔗 [**Offizielle Website**](https://congxiao9399.github.io/LucidShot/) · [**Download für macOS & Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Full-HD-Demo ansehen (MP4)**](../assets/lucidshot-showcase.mp4) · [**Auf der Roadmap abstimmen 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot Komplett-Tour – Aufnahme, PII-Auto-Schwärzung, Verschönerungs-Studio, Auto-Zoom-Aufnahme, OCR, Tabellenextraktion, Übersetzung, KI-Bildanalyse & 10 Sprachen" width="880" />

*Funktionsüberblick: Intelligente Aufnahme & Vektor-Anmerkungen → Offline-PII-Auto-Schwärzung (`Z`) → Verschönern & Wasserzeichen → Auto-Zoom-Bildschirm- & GIF-Aufnahme → Offline-OCR & Intelligente Tabellenextraktion → Bildübersetzung & KI-Bildanalyse → Live-Sprachumschalter für 10 Sprachen (macOS & Windows).*

</div>

> **⚡ In 10 Sekunden installiert:**
> - **macOS (Homebrew – entfernt automatisch die Gatekeeper-Quarantäne & verknüpft die globale `lucidshot`-CLI):** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 & direkter DMG-Download:** Laden Sie `Setup.exe`, `~7 MB Lite ZIP`, `Portable ZIP` oder `Universal .dmg` von [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) herunter
> - ⭐ **Gefällt Ihnen LucidShot?** Geben Sie dem Projekt oben einen **Star** – so entdecken auch andere Entwickler dieses kostenlose, native Tool ohne Electron!

---

## Warum LucidShot?

Die meisten Screenshot- und Aufnahmetools erzwingen einen schmerzhaften Kompromiss: Entweder zahlen Sie über 80 $/Jahr für mehrere Einzellösungen (CleanShot X + Screen Studio + Snipaste + OCR-Tool), oder Sie geben sich mit aufgeblähten Electron-Wrappern zufrieden, die über 400 MB Arbeitsspeicher belegen.

**LucidShot** ist 100 % kostenlos, unter der MIT-Lizenz Open Source und auf beiden Desktop-Plattformen vollständig nativ entwickelt:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: Universal Binary (`arm64` + `x86_64`), kurzlebiger `VisionWorker`-Subprozess gibt ML-/GPU-Speicher sofort wieder frei – im Leerlauf bei **ca. 15 MB RAM** – inklusive offiziellem Homebrew Tap & globaler `lucidshot`-CLI.
- **Windows (`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`)**: Null Electron-Overhead, native Multi-DPI-Präzision (`125%–250%`), integrierte Offline-OCR, eingebettete Videowiedergabe, CLI-Unterbefehle, portables `.zip`, ~7 MB Lite ZIP & `Setup.exe`-Installer.

### LucidShot im Vergleich

| Funktion | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plattform** | **macOS Universal & Win** | Nur macOS | Nur macOS | macOS & Win | Nur Windows |
| **Preis & Lizenz** | **Kostenlos · MIT OSS** | Kostenpflichtig | Kostenpflichtig | Freemium | Kostenlos · GPL |
| **Offline-PII-Auto-Schwärzung (`Z`) + Regex** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Intelligentes Einrasten + 11 Vektor-Werkzeuge + Lupe** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Schwebende Pins + Klick-durchlässiger Geist-Modus** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Verschönerungs-Studio + Ecken-Wasserzeichen** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Auto-Zoom-Aufnahme + Schnitt, Tempo & GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **Integrierte Offline-OCR + Intelligente Tabellen-CSV** | ✅ Beide OS | Nur OCR | ❌ | ❌ | Plugin |
| **In-Place-Bildübersetzung + KI-Vision-Chat** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Live-Oberfläche in 10 Sprachen (inkl. Arabisch RTL)** | ✅ | Englisch | Englisch | Mehrsprachig | Mehrsprachig |

---

## Vollständige Funktionsgalerie

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Intelligentes Aufnahme-Overlay, Anmerkungen & 8×-Lupe" />
      <sub><b>1. Präzise Aufnahme & Vektor-Anmerkungen (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Fenster-/UI-Einrasten, 8×-Lupe + HEX-Kopie, gefüllte Vektorpfeile, <code>Shift</code>-Sperre, Schrittnummern ①② & Weichzeichner</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="Intelligentes PII-Auto-Schwärzungs-Studio" />
      <sub><b>2. Intelligente PII-Auto-Schwärzung (<code>Z</code>) – 100 % Offline</b><br />Erkennt API-Keys, JWTs, E-Mails, Telefonnummern, IPs & Karten automatisch – Einzelschalter, Ziehfelder & eigene Regex</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Ein-Klick-Verschönerungs-Studio" />
      <sub><b>3. Ein-Klick-Verschönerungs-Studio & Wasserzeichen (<code>U</code>)</b><br />6 Studio-Hintergründe, Innenabstand, Eckenradius, Schatten, 5 Seitenverhältnis-Vorlagen & optionales Ecken-Wasserzeichen</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Auto-Zoom-Aufnahmestudio (Hell)" />
      <sub><b>4. Auto-Zoom-Aufnahmestudio (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Klick-geclusterter Zoom, Start-/End-Schnitt, 0.75×–2× Tempo, manuelle Keyframes, 1-Klick-GIF & optionales TTS</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="Offline-OCR & QR-Erkennung" />
      <sub><b>5. Integrierte Offline-OCR & QR-Scanner (<code>O</code>)</b><br />Natives Apple Vision (macOS) & Windows-10/11-OCR – sofortige Texterkennung & QR-Links</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Intelligente Tabellenextraktion" />
      <sub><b>6. Intelligente Tabellenextraktion (<code>E</code>)</b><br />Rekonstruiert Tabellen aus Screenshots unter macOS & Windows – TSV / Markdown kopieren oder Excel-CSV exportieren</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="Bildübersetzung" />
      <sub><b>7. In-Place- & zweisprachige Bildübersetzung (<code>L</code>)</b><br />Übersetzt Screenshots in 10 Sprachen im schnellen Modus ohne API-Key oder per KI-Bildanalyse</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="Multimodaler KI-Vision-Chat" />
      <sub><b>8. Multimodaler KI-Vision-Chat (<code>A</code>)</b><br />Streaming-Q&A mit Denkprozess – DeepSeek, Gemini, OpenAI, OpenRouter & Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="macOS-Einstellungen & Live-Sprachumschalter für 10 Sprachen" />
      </picture>
      <sub><b>9. macOS Universal Edition & 10-Sprachen-Umschalter</b><br />Apple Silicon & Intel · Homebrew Tap · globale <code>lucidshot</code>-CLI & integrierte Update-Prüfung</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Native Windows-WPF-Edition" />
      </picture>
      <sub><b>10. Native Windows-10/11-Edition (.NET 8 WPF)</b><br />Ohne Electron · HiDPI-Präzision, WinRT-OCR, Scroll-HUD, eingebetteter Player, CLI & ~7 MB Lite ZIP</sub>
    </td>
  </tr>
</table>

---

## Kernfunktionen

### Intelligente PII-Auto-Schwärzung (`Z`) – 100 % Offline-Datenschutz
- Erkennt und schwärzt automatisch **API-Keys** (`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), **Datenbank-/Broker-Verbindungs-URIs** (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), **PEM-Private-Key-Header**, **JWT- / Bearer-Tokens**, **E-Mail-Adressen**, **Telefonnummern**, **IPv4-Adressen**, **Luhn-validierte Bankkarten** sowie **18-stellige chinesische Personalausweisnummern / US-SSNs** direkt lokal auf dem Gerät, bevor Screenshots geteilt werden.
- Feingranulare Steuerung unter **macOS** und **Windows**: Wechseln Sie live zwischen **Pixel-Mosaik**, **Gaußschem Weichzeichner** und **Schwarzem Balken**, aktivieren oder deaktivieren Sie **einzelne Einträge** per Kontrollkästchen, **ziehen Sie direkt in der Vorschau** manuelle Schwärzungsfelder auf (`Feld rückgängig`), fügen Sie ReDoS-sichere **eigene Begriffe / `/regex/`**-Muster hinzu (inklusive Komma-Quantifizierern wie `/EMP-\d{2,6}/`) und nutzen Sie **Original vergleichen**.

### Native Oberfläche in 10 Sprachen (Englisch als Standard)
- Startet standardmäßig auf **Englisch** (folgt dem hellen/dunklen Systemdesign) und wechselt live ohne Neustart über **Einstellungen → Allgemein → Oberflächensprache** oder **Menüleiste / System Tray → Sprache**.
- 100 % Parität über **10 Sprachen** (711 Zeichenketten):
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(vollständiges Rechts-nach-links-Layout / RTL)*

### Präzise Aufnahme, Vektor-Anmerkungen, Wasserzeichen & schwebende Pins
- **Intelligentes Einrasten (`Tab`)**: Erkennt automatisch Fenster sowie macOS-Bedienungshilfen-UI-Elemente; volle per-Monitor-Mixed-DPI-Präzision (`125%–250%`) unter Windows; Rechteck/Kreis (`X`), Letzten Bereich wiederverwenden (`Q`), `3s`- / `5s`-Verzögerung, Scroll-Aufnahme (`W`) mit schwebendem **Stoppen & zusammenfügen**-HUD sowie 8×-Pixellupe + HEX-Farbkopie (`C`).
- **11 Anmerkungswerkzeuge**: Auswahl (`D`), Rechteck (`R`, `Shift` für Quadrat), Ellipse (`C`, `Shift` für Kreis), Gefüllter Vektorpfeil (`V`, `Shift` für 45°), Pinsel (`B`), Textmarker (`H`), Schrittnummern (`N`), Text (`T`), über 170 Emojis & eigene Sticker (`K`), Pixel-Mosaik (`M`), Gaußscher Weichzeichner (`F`) und Widerrufen (`⌘Z` / `Ctrl+Z`).
- **Verschönerungs-Studio (`U`) & schwebende Pins (`P`)**: 6 Studio-Hintergründe, 5 Seitenverhältnis-Vorlagen, **optionales Ecken-Wasserzeichen**, immer im Vordergrund angeheftete Desktop-Pins mit Scroll-Zoom, Transparenz über `Option/Alt + Scrollen`, Andocken am Bildschirmrand (`M`) und klick-durchlässiger Geist-Modus (`X` / global beenden mit `⌥⇧X` oder `Alt+Shift+X`).

### Auto-Zoom-Bildschirmaufnahme (`⌥⇧R` / `Alt+Shift+R`) & 1-Klick-Auto-Zoom-GIF
- **Auto-Zoom mit Klickverfolgung + Schnitt, Tempo & GIF**: Flüssiges Klick-Clustering, Catmull-Rom-Mauszeigerglättung, Klick-Wellen, balkenfreies Clamping, **Start-/End-Schnitt (Trim In/Out)**, **Wiedergabegeschwindigkeit (`0.75×`–`2.0×`)**, **manuelle Zoom-Keyframes**, **1-Klick-Auto-Zoom-GIF-Export** unter macOS und **eingebetteter Inline-MP4-Player** unter Windows.
- **Optionale eigene HTTP-TTS-Vertonung**: Verbinden Sie einen beliebigen selbst gehosteten HTTP-TTS-Server, um Voiceover + UTF-8-`.srt`-Untertitel mit `-18 dB` Hintergrund-Audio-Ducking zu erzeugen ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Offline-Erkennung, Übersetzung, KI-Chat, plattformübergreifende CLI & Cloud-Archiv
- **Integrierte Offline-OCR (`O`) & Intelligente Tabellenextraktion (`E`)**: Apple Vision unter macOS und das integrierte **Windows-10/11-`Windows.Media.Ocr`** unter Windows (ohne externe Abhängigkeiten) extrahieren Text, QR-Codes sowie strukturierte TSV-/CSV-/Markdown-Tabellen.
- **Bildübersetzung (`L`) & KI-Vision-Chat (`A`)**: Kostenlose Schnellübersetzung sowie integrierte Voreinstellungen für **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** und **lokales Offline-Ollama** auf macOS und Windows.
- **Plattformübergreifende CLI-Automatisierung (Raycast / Alfred / PowerShell / Shell)**:
  ```bash
  # macOS (globaler `lucidshot`-Symlink wird automatisch per Homebrew Cask installiert)
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows (Option „Add LucidShot to User PATH“ in Setup.exe aktivieren oder LucidShot.exe direkt ausführen)
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **Durchsuchbarer Verlauf & Google-Drive-Sync (`G`)**: Lokaler, per OCR indizierter Screenshot-Verlauf (mit direktem Untermenü **Letzte Aufnahmen** in der Menüleiste & im Windows System Tray) sowie automatische monatliche Archivierung über Google Drive für Desktop (`LucidShot Captures/YYYY-MM/`).

---

## Download & Installation

### macOS (macOS 14+ Universal – Apple Silicon & Intel)
- **Homebrew (empfohlen – 1 Befehl, entfernt Quarantäne automatisch & verknüpft globale `lucidshot`-CLI):**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **Direkte Universal-DMG:**
  1. Laden Sie **`LucidShot-<version>.dmg`** von [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) herunter und ziehen Sie **`LucidShot.app`** in den Ordner **`Programme`** (`Applications`).
  2. Vor dem ersten Start einmalig ausführen (Ad-hoc-signierter Open-Source-Build):
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. Starten Sie **LucidShot** und erteilen Sie unter **Systemeinstellungen → Datenschutz & Sicherheit** die Berechtigung **Bildschirm- & Systemaudioaufnahme**.

### Windows (Windows 10/11 x64)
- **Installer (empfohlen)**: Laden Sie **`LucidShot-<version>-win-x64-Setup.exe`** von [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) herunter *(eigenständig, keine zusätzliche Runtime erforderlich)*.
- **Portabel**: Laden Sie **`LucidShot-<version>-win-x64-portable.zip`** herunter, entpacken Sie das Archiv an einem beliebigen Ort und starten Sie **`LucidShot.exe`**.
- **Ultraleichtes Lite ZIP (~7 MB)**: Laden Sie **`LucidShot-<version>-win-x64-lite.zip`** herunter, wenn die .NET 8 Desktop Runtime bereits installiert ist.
- **Optional: FFmpeg (für MP4-/GIF-Export)**:
  ```powershell
  winget install Gyan.FFmpeg
  ```

### Aus dem Quellcode erstellen

<details>
<summary><b>macOS aus dem Quellcode erstellen (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # or --dmg
swift test
```
</details>

<details>
<summary><b>Windows aus dem Quellcode erstellen (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## Tastenkürzel

| Aktion | macOS | Windows |
| :--- | :---: | :---: |
| Intelligente Aufnahme starten | `⌥ A` | `Alt + A` |
| Auto-Zoom-Bildschirmaufnahme | `⌥ ⇧ R` | `Alt + Shift + R` |
| Klick-durchlässige Geist-Pins beenden | `⌥ ⇧ X` | `Alt + Shift + X` |
| Fenster-Einrasten / Freiform umschalten | `Tab` | `Tab` |
| Letzten Bereich wiederverwenden / HEX-Farbe kopieren *(vor Bestätigung)* | `Q` / `C` | `Q` / `C` |
| Anheften / Verschönern / PII-Schwärzung / GIF / MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / Tabelle / Übersetzen / KI-Vision-Chat | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| In Drive speichern / Lokal speichern / In Zwischenablage kopieren | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Datenschutz & Privatsphäre

- Alle Screenshots, Verlaufsindizes, Aufnahmen und API-Zugangsdaten werden **zu 100 % lokal** gespeichert (`~/Library/Application Support/LucidShot/` unter macOS, `%APPDATA%\LucidShot\` unter Windows).
- API-Keys in `credentials.json` werden ruhend per **gerätegebundenem AES-256-GCM (`0600`)** unter macOS bzw. **Windows DPAPI (`CurrentUser`)** unter Windows verschlüsselt und stets ausschließlich über HTTP-Header übertragen (niemals in URL-Query-Strings).
- Offline-Aufnahme, Anmerkungen, PII-Auto-Schwärzung, Verschönerung, Anheften, GIF-/MP4-Aufnahme und Offline-OCR benötigen **keinerlei Internetverbindung**.
- Netzwerkverbindungen werden **ausschließlich** dann aufgebaut, wenn Sie ausdrücklich den KI-Vision-Chat, die Online-Übersetzung oder einen optionalen selbst gehosteten TTS-Endpunkt auslösen.

---

## Support, Community & Star History

Wenn **LucidShot** Ihnen Zeit spart oder kostenpflichtige Tools in Ihrem Arbeitsalltag ersetzt, freuen wir uns über einen ⭐ **Star** auf GitHub und eine Empfehlung an Ihre Entwickler-Kolleginnen und -Kollegen!

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="Auf X teilen" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Auf Reddit teilen" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Auf Hacker News teilen" /></a>
</p>

- 🗺️ Öffentliche Roadmap & Funktionsabstimmung: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Fehlerberichte & Funktionswünsche: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Leitfaden zum Mitwirken: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Star History</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="LucidShot Star History Diagramm" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## Lizenz

Veröffentlicht unter der [MIT-Lizenz](../../LICENSE).
