<div align="center">

# LucidShot

**Ultraleichte native macOS- & Windows-Workbench für Screenshots, Bildschirmaufnahmen mit Auto-Zoom, Offline-OCR, In-Place-Übersetzung und KI-Bildanalyse – entwickelt in reinem Swift & .NET 8 (ohne Electron).**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · **Deutsch** · [العربية](README_ar.md)

🔗 [**Offizielle Website**](https://congxiao9399.github.io/LucidShot/) · [**Download für macOS & Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Full-HD-Demovideo ansehen (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="LucidShot Komplett-Tour – Aufnahme, Anmerkungen, Verschönerungs-Studio, Auto-Zoom-Aufnahme, OCR, Tabellenextraktion, Übersetzung, KI-Bildanalyse & 10 Sprachen" width="880" />

*Funktionsüberblick: Intelligente Aufnahme & 11 Anmerkungswerkzeuge → Ein-Klick-Verschönerungs-Studio → Auto-Zoom-Bildschirmaufnahme → Offline-OCR & Tabellenextraktion → Bildübersetzung & KI-Vision-Chat → Live-Sprachumschalter für 10 Sprachen (macOS & Windows).*

</div>

---

> **Neu in v1.3.0**: **Offline-PII-Schwärzung (`Z`)** mit Einzel-Checkboxen, manuellen Feldern & `/Regex/`, **Ecken-Wasserzeichen im Beautify-Studio**, 1-Klick-Auto-Zoom-GIF unter macOS, Windows-HiDPI-Präzision & eingebetteter Videoplayer sowie Homebrew-Installation inkl. globaler `lucidshot` CLI: `brew install --cask congxiao9399/tap/lucidshot`

## Warum LucidShot?

Die meisten Screenshot- und Aufnahmetools erzwingen einen schmerzhaften Kompromiss: Entweder zahlen Sie über 80 $/Jahr für mehrere Einzellösungen (CleanShot X + Screen Studio + Snipaste + OCR-Tool), oder Sie geben sich mit aufgeblähten Electron-Wrappern zufrieden, die über 400 MB Arbeitsspeicher belegen.

**LucidShot** ist 100 % kostenlos, unter der MIT-Lizenz Open Source und auf beiden Desktop-Plattformen vollständig nativ entwickelt:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: Der kurzlebige `VisionWorker`-Subprozess gibt ML-/GPU-Speicher sofort wieder frei – so bleibt der Speicherverbrauch im Leerlauf bei **ca. 15 MB RAM**.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)**: Null Electron-Overhead, native Multi-Monitor-HiDPI-Aufnahme, System Tray, globale Tastenkürzel sowie portables `.zip`-Archiv & `Setup.exe`-Installer.

### LucidShot im Vergleich

| Funktion | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plattform** | **macOS & Windows** | Nur macOS | Nur macOS | macOS & Win | Nur Windows |
| **Preis & Lizenz** | **Kostenlos · MIT OSS** | Kostenpflichtig | Kostenpflichtig | Freemium | Kostenlos · GPL |
| **Intelligentes Einrasten + 11 Werkzeuge + Lupe** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Schwebende Pins + Klick-durchlässiger Geist-Modus** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Ein-Klick-Verschönerungs-Studio (6 Hintergründe)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Auto-Zoom-Bildschirmaufnahme mit Klickverfolgung** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **Offline-OCR + Intelligente Tabellen (CSV/Excel)** | ✅ | Nur OCR | ❌ | ❌ | Plugin |
| **In-Place-Bildübersetzung + KI-Vision-Chat** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Live-Oberfläche in 10 Sprachen (inkl. Arabisch RTL)** | ✅ | Englisch | Englisch | Mehrsprachig | Mehrsprachig |

---

## Vollständige Funktionsgalerie

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Intelligentes Aufnahme-Overlay, Anmerkungen & 8×-Lupe" />
      <sub><b>1. Präzise Aufnahme & 11 Anmerkungswerkzeuge (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Fenster-/UI-Einrasten, 8×-Lupe + HEX-Kopie, Pfeile, Schrittnummern ①②, Textmarker, Weichzeichner & Sticker</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Ein-Klick-Verschönerungs-Studio" />
      <sub><b>2. Ein-Klick-Verschönerungs-Studio (<code>U</code>)</b><br />6 Studio-Hintergründe, Innenabstand, Eckenradius, Schlagschatten & 5 Seitenverhältnis-Vorlagen</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Auto-Zoom-Aufnahmestudio (Hell)" />
      <sub><b>3. Auto-Zoom-Aufnahmestudio – Hell (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Klick-geclusterter Zoom, geglätteter Cursor, Klick-Wellen, SRT-Zeitleiste & optionales TTS</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="Auto-Zoom-Aufnahmestudio (Dunkel)" />
      <sub><b>4. Auto-Zoom-Aufnahmestudio – Obsidian-Dunkel</b><br />Adaptives dunkles Design mit verlustfreiem Hintergrund- & Zoom-Neurendering</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="Offline-OCR & QR-Erkennung" />
      <sub><b>5. Offline-OCR & QR-/Barcode-Scanner (<code>O</code>)</b><br />Sofortige mehrsprachige Texterkennung & Erkennung von QR-Links</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Intelligente Tabellenextraktion" />
      <sub><b>6. Intelligente Tabellenextraktion (<code>E</code>)</b><br />Rekonstruiert Tabellen aus Screenshots und kopiert TSV / Markdown oder exportiert Excel-CSV</sub>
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
      <sub><b>9. macOS-Einstellungen & Live-Sprachumschalter (10 Sprachen)</b><br />Standardmäßig Englisch · Live-Wechsel ohne Neustart (inkl. Arabisch RTL)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Native Windows-WPF-Edition" />
      </picture>
      <sub><b>10. Native Windows-10/11-Edition (.NET 8 WPF)</b><br />Ohne Electron · System Tray, globale Tastenkürzel & vollständige 10-Sprachen-Parität</sub>
    </td>
  </tr>
</table>

---

## Kernfunktionen

### Native Oberfläche in 10 Sprachen (Englisch als Standard)
- Startet standardmäßig auf **Englisch** und wechselt live ohne Neustart über **Einstellungen → Allgemein → Oberflächensprache** oder **Menüleiste / System Tray → Sprache**.
- Vollständige Parität über **10 integrierte Sprachen**:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(vollständiges Rechts-nach-links-Layout / RTL)*

### Präzise Aufnahme, Anmerkungen & schwebende Pins
- **Intelligentes Einrasten (`Tab`)**: Erkennt automatisch Fenster sowie macOS-Bedienungshilfen-UI-Elemente; unterstützt Rechteck/Kreis (`X`), Letzten Bereich wiederverwenden (`Q`), `3s`- / `5s`-Verzögerung, Scroll-Aufnahme (`W`, macOS) sowie 8×-Pixellupe + HEX-Farbkopie (`C`).
- **11 Anmerkungswerkzeuge**: Auswahl (`D`), Rechteck (`R`), Ellipse (`C`), Pfeil (`V`), Pinsel (`B`), Textmarker (`H`), Schrittnummern (`N`), Text (`T`), über 170 Emojis & eigene Sticker (`K`), Pixel-Mosaik (`M`), Weichzeichner (`F`) und Widerrufen (`⌘Z` / `Ctrl+Z`).
- **Schwebendes Pin-Studio (`P`)**: Immer im Vordergrund angeheftete Aufnahmen mit Scroll-Zoom, Transparenz über `Option/Alt + Scrollen`, Andocken am Bildschirmrand (`M`) und klick-durchlässigem Geist-Modus (`X` / global beenden mit `⌥⇧X` oder `Alt+Shift+X`).

### Auto-Zoom-Bildschirmaufnahme (`⌥⇧R` / `Alt+Shift+R`) & GIF-Rekorder (`I`)
- **Auto-Zoom mit Klickverfolgung**: Flüssiges Klick-Clustering, Catmull-Rom-Mauszeigerglättung, Klick-Wellen, balkenfreies Clamping, Studio-Hintergründe und Live-Neurendering nach der Aufnahme.
- **Optionale eigene HTTP-TTS-Vertonung**: Verbinden Sie einen beliebigen selbst gehosteten HTTP-TTS-Server, um Voiceover + UTF-8-`.srt`-Untertitel mit `-18 dB` Hintergrund-Audio-Ducking zu erzeugen ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Offline-Erkennung, Übersetzung, KI-Chat & Cloud-Archiv
- **Offline-OCR (`O`) & Intelligente Tabellenextraktion (`E`)**: Extrahiert Text, QR-Codes sowie strukturierte TSV-/CSV-/Markdown-Tabellen.
- **Bildübersetzung (`L`) & KI-Vision-Chat (`A`)**: Kostenlose Schnellübersetzung sowie integrierte Voreinstellungen für **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** und **lokales Offline-Ollama**.
- **Durchsuchbarer Verlauf & Google-Drive-Sync (`G`)**: Lokaler, per OCR indizierter Screenshot-Verlauf und automatische monatliche Archivierung über Google Drive für Desktop (`LucidShot Captures/YYYY-MM/`).

---

## Download & Installation

### macOS (macOS 14+ Apple Silicon)
1. Laden Sie **`LucidShot-<version>.dmg`** von [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) herunter.
2. Ziehen Sie **`LucidShot.app`** in den Ordner **`Programme`** (`Applications`).
3. Da Open-Source-Community-Builds per Ad-hoc-Signatur ohne kostenpflichtiges Apple-Notarisierungszertifikat signiert sind, führen Sie vor dem ersten Start einmalig folgenden Befehl aus:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Starten Sie **LucidShot** und erteilen Sie unter **Systemeinstellungen → Datenschutz & Sicherheit** die Berechtigung **Bildschirm- & Systemaudioaufnahme** (sowie optional **Bedienungshilfen**).

### Windows (Windows 10/11 x64)
- **Installer (empfohlen)**: Laden Sie **`LucidShot-<version>-win-x64-Setup.exe`** von [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) herunter und führen Sie den Installationsassistenten aus *(keine separate .NET-Runtime erforderlich)*.
- **Portabel**: Laden Sie **`LucidShot-<version>-win-x64-portable.zip`** herunter, entpacken Sie das Archiv an einem beliebigen Ort und starten Sie **`LucidShot.exe`**.
- **Optional: FFmpeg (für MP4-/GIF-Export)** & **Tesseract (Offline-OCR)**:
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
| Anheften / Verschönern / GIF- / MP4-Aufnahme | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / Tabelle / Übersetzen / KI-Vision-Chat | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| In Drive speichern / Lokal speichern / In Zwischenablage kopieren | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Datenschutz & Privatsphäre

- Alle Screenshots, Verlaufsindizes, Aufnahmen und API-Zugangsdaten werden **zu 100 % lokal** gespeichert (`~/Library/Application Support/LucidShot/` unter macOS, `%APPDATA%\LucidShot\` unter Windows).
- Offline-Aufnahme, Anmerkungen, Verschönerung, Anheften, GIF-/MP4-Aufnahme und Offline-OCR benötigen **keinerlei Internetverbindung**.
- Netzwerkverbindungen werden **ausschließlich** dann aufgebaut, wenn Sie ausdrücklich den KI-Vision-Chat, die Online-Übersetzung oder einen optionalen selbst gehosteten TTS-Endpunkt auslösen.

---

## Support & Mitwirken

Wenn LucidShot Ihnen Zeit spart oder kostenpflichtige Tools in Ihrem Arbeitsalltag ersetzt, freuen wir uns über einen ⭐ **Star** auf GitHub und eine Weiterempfehlung!

- 💬 Fragen & Ideen: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Fehlerberichte & Funktionswünsche: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Leitfaden zum Mitwirken: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## Lizenz

Veröffentlicht unter der [MIT-Lizenz](../../LICENSE).
---

## Neu in v1.2.0

- **Intelligente automatische PII-Schwärzung (`Z` · 100 % offline)**: Erkennt und schwärzt API-Schlüssel (`sk-`, `ghp_`, `AIza`, `AKIA`), JWTs, E-Mails, Telefonnummern, IPv4-Adressen und Kreditkarten per Mosaik, Weichzeichner oder Balken vor dem Teilen (macOS & Windows).
- **macOS Universal Binary (Apple Silicon & Intel) & offizieller Homebrew Tap**:
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **Aufnahme-Schnitt, Geschwindigkeit & manuelle Zoom-Keyframes**: Start/Ende trimmen, Geschwindigkeit (`0.75×`–`2.0×`) wählen und manuelle Zoom-Punkte setzen.
- **Integriertes Windows-Offline-OCR & ~7 MB Lite-Paket**: Natives `Windows.Media.Ocr` ohne externe Abhängigkeiten, Tabellen-Export (`E`), Text (`T`), Weichzeichner (`F`), Kreisauswahl (`X`), Scroll-Aufnahme (`W`), eigener Hotkey-Rekorder, dunkle Windows-11-Titelleiste und `win-x64-lite.zip`.
- **macOS CLI-Automatisierung & integrierte Update-Prüfung**: `LucidShot capture --redact --output shot.png` und `LucidShot redact in.png out.png` für Raycast, Alfred & Skripte.
