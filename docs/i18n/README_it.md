<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="Icona dell’app LucidShot" />

# LucidShot

**Sostituisci oltre 130 $/anno di CleanShot X + Screen Studio + Snipaste + OCR con un unico studio nativo open source MIT da ~15 MB.**
*Puro Swift (macOS Universal) e .NET 8 WPF nativo (Windows 10/11) — zero Electron, oscuramento automatico PII offline (`Z`), registrazione con zoom automatico e GIF in 1 clic, e 10 lingue dal vivo.*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![Licenza: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · **Italiano** · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Sito ufficiale**](https://congxiao9399.github.io/LucidShot/) · [**Scarica per macOS e Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Guarda la demo Full HD (MP4)**](../assets/lucidshot-showcase.mp4) · [**Vota la roadmap 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Tour completo delle funzionalità di LucidShot — Cattura, Oscuramento auto PII, Abbellimento, Registrazione zoom automatico, OCR, Tabelle, Traduzione, Visione AI e 10 lingue" width="880" />

*Panoramica completa: Cattura intelligente e annotazioni vettoriali → Oscuramento automatico intelligente PII offline (`Z`) → Abbellimento e filigrana → Registrazione schermo con zoom automatico e GIF → OCR offline ed estrazione tabelle → Traduzione immagini e Visione AI → Selettore 10 lingue in tempo reale (macOS e Windows).*

</div>

> **⚡ Installazione in 10 secondi:**
> - **macOS (Homebrew — rimuove automaticamente Gatekeeper e collega la CLI globale `lucidshot`):** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 e DMG diretto:** Scarica `Setup.exe`, `~7 MB Lite ZIP`, `Portable ZIP` o `Universal .dmg` da [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)
> - ⭐ **Ti piace LucidShot?** Lascia una **Star** qui sopra — aiuta altri sviluppatori a scoprire uno strumento nativo, gratuito e senza Electron!

---

## Perché scegliere LucidShot?

La maggior parte degli strumenti di cattura impone un compromesso scomodo: spendere oltre 80 $/anno tra più app separate (CleanShot X + Screen Studio + Snipaste + strumenti OCR), oppure accontentarsi di wrapper Electron pesanti che consumano oltre 400 MB di RAM.

**LucidShot** è 100% gratuito, open source con licenza MIT e sviluppato in modo nativo su entrambe le piattaforme desktop:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: binario universale (`arm64` + `x86_64`), sottoprocesso temporaneo `VisionWorker` che rilascia immediatamente la memoria ML/GPU — mantenendo il consumo intorno a **~15 MB di RAM a riposo**, con Homebrew Tap ufficiale e CLI globale `lucidshot`.
- **Windows (`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`)**: zero overhead Electron, cattura nativa ad alta precisione multi-DPI (`125%–250%`), OCR offline integrato, riproduzione video incorporata, sottocomandi CLI, archivio portatile `.zip`, Lite ZIP da ~7 MB e installer `Setup.exe`.

### LucidShot a confronto

| Funzionalità | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Piattaforma** | **macOS Universal e Win** | Solo macOS | Solo macOS | macOS e Win | Solo Windows |
| **Prezzo e licenza** | **Gratuito · MIT OSS** | A pagamento | A pagamento | Freemium | Gratuito · GPL |
| **Oscuramento auto PII offline (`Z`) + Regex** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Aggancio + 11 annotazioni vettoriali + lente** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Finestre fissate flottanti + modalità fantasma trasparente ai clic** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Studio di abbellimento + filigrana nell’angolo** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Registrazione zoom auto + taglio, velocità e GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR offline integrato + estrazione tabelle CSV** | ✅ Entrambi gli OS | Solo OCR | ❌ | ❌ | Plugin |
| **Traduzione immagini sul posto + Chat Visione AI** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interfaccia in 10 lingue dal vivo (incluso arabo RTL)** | ✅ | Inglese | Inglese | Multilingua | Multilingua |

---

## Galleria completa delle funzionalità

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Sovrapposizione cattura intelligente, annotazioni e lente 8x" />
      <sub><b>1. Cattura di precisione e annotazioni vettoriali (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Aggancio finestre/UI, lente 8× + copia HEX, frecce vettoriali piene, blocco <code>Shift</code>, passaggi ①② e sfocatura</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="Studio di oscuramento automatico intelligente PII" />
      <sub><b>2. Oscuramento auto PII intelligente (<code>Z</code>) — 100% offline</b><br />Rileva automaticamente chiavi API, JWT, email, telefoni, IP e carte — spunte singole, riquadri manuali e regex personalizzate</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Studio di abbellimento in un clic" />
      <sub><b>3. Studio di abbellimento in un clic e filigrana (<code>U</code>)</b><br />6 sfondi da studio, margine interno, raggio angoli, ombra, 5 preset di proporzioni e filigrana nell’angolo opzionale</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Studio di registrazione schermo con zoom automatico (Chiaro)" />
      <sub><b>4. Studio di registrazione zoom auto (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom raggruppato sui clic, taglio inizio/fine, velocità 0,75×–2×, fotogrammi chiave manuali, GIF in 1 clic e TTS opzionale</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR offline e riconoscimento codici QR" />
      <sub><b>5. OCR offline integrato e scanner QR (<code>O</code>)</b><br />Apple Vision nativo (macOS) e OCR di Windows 10/11 — estrazione istantanea di testo e link QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Estrazione intelligente tabelle" />
      <sub><b>6. Estrazione intelligente tabelle (<code>E</code>)</b><br />Ricostruisci tabelle dagli screenshot su macOS e Windows — copia in TSV / Markdown o esporta in CSV Excel</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="Traduzione immagini" />
      <sub><b>7. Traduzione immagini sul posto e bilingue (<code>L</code>)</b><br />Traduci screenshot in 10 lingue con modalità rapida senza chiave o Visione AI</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="Chat Visione AI multimodale" />
      <sub><b>8. Chat Visione AI multimodale (<code>A</code>)</b><br />Domande e risposte in streaming con traccia di ragionamento — DeepSeek, Gemini, OpenAI, OpenRouter e Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="Impostazioni macOS e selettore 10 lingue" />
      </picture>
      <sub><b>9. Edizione macOS Universal e selettore 10 lingue</b><br />Apple Silicon e Intel · Homebrew Tap · CLI globale <code>lucidshot</code> e controllo aggiornamenti in-app</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Edizione nativa Windows WPF" />
      </picture>
      <sub><b>10. Edizione nativa Windows 10/11 (.NET 8 WPF)</b><br />Zero Electron · Precisione HiDPI, WinRT OCR, HUD di scorrimento, player integrato, CLI e Lite ZIP ~7 MB</sub>
    </td>
  </tr>
</table>

---

## Funzionalità principali

### Oscuramento automatico intelligente PII (`Z`) — Privacy 100% offline
- Rileva e oscura automaticamente **chiavi API** (`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), **URI di connessione a database e broker** (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), **intestazioni di chiavi private PEM**, **token JWT / Bearer**, **indirizzi email**, **numeri di telefono**, **indirizzi IPv4**, **carte di pagamento validate con Luhn**, nonché **documenti d’identità cinesi a 18 cifre e SSN statunitensi** direttamente sul dispositivo prima di condividere gli screenshot.
- Controlli granulari su **macOS** e **Windows**: passa dal vivo tra **Mosaico pixel**, **Sfocatura gaussiana** e **Barra solida privacy**, attiva o disattiva i **singoli elementi** tramite caselle di spunta, **trascina sull’anteprima** per aggiungere riquadri manuali di oscuramento (`Annulla riquadro`), aggiungi **parole chiave personalizzate o pattern `/regex/`** sicuri contro ReDoS (inclusi quantificatori con virgola come `/EMP-\d{2,6}/`) e fai clic su **Confronta originale**.

### Interfaccia nativa in 10 lingue (inglese predefinito)
- Si avvia in **inglese** per impostazione predefinita (seguendo il tema Chiaro/Scuro di sistema) e cambia lingua all’istante senza riavvio da **Impostazioni → Generali → Lingua dell’interfaccia** oppure da **Barra dei menu / Area di notifica → Lingua**.
- Parità al 100% in **10 lingue** (711 stringhe):
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(layout completo da destra a sinistra RTL)*

### Cattura di precisione, annotazioni vettoriali, filigrana e istantanee fissate flottanti
- **Aggancio intelligente (`Tab`)**: rileva automaticamente finestre ed elementi UI tramite Accessibilità di macOS; piena precisione multi-DPI mista per monitor su Windows (`125%–250%`); Rettangolo/Cerchio (`X`), Riutilizza ultima area (`Q`), ritardo `3s` / `5s`, cattura lunga a scorrimento (`W`) con **HUD flottante Ferma e unisci**, e lente pixel 8× + copia colore HEX (`C`).
- **11 strumenti di annotazione**: Seleziona (`D`), Rettangolo (`R`, `Shift` per quadrato), Ellisse (`C`, `Shift` per cerchio), Freccia vettoriale piena (`V`, `Shift` a scatti di 45°), Pennello (`B`), Evidenziatore (`H`), Numeri di passaggio (`N`), Testo (`T`), oltre 170 emoji e adesivi personalizzati (`K`), Mosaico (`M`), Sfocatura gaussiana (`F`) e Annulla (`⌘Z` / `Ctrl+Z`).
- **Studio di abbellimento (`U`) e Istantanea fissata (`P`)**: 6 sfondi da studio, 5 preset di proporzioni, **filigrana nell’angolo opzionale**, finestre fissate sempre in primo piano con zoom tramite rotellina, opacità con `Option/Alt + Scroll`, ancoraggio ai bordi (`M`) e modalità fantasma trasparente ai clic (`X` / uscita globale `⌥⇧X` o `Alt+Shift+X`).

### Registrazione schermo con zoom automatico (`⌥⇧R` / `Alt+Shift+R`) e GIF zoom auto in 1 clic
- **Zoom automatico sui clic + taglio, velocità e GIF**: raggruppamento fluido dei clic, interpolazione morbida del cursore Catmull-Rom, onde sui clic, ritaglio senza bande nere, **Taglio inizio/fine**, **Velocità di riproduzione (`0.75×`–`2.0×`)**, **Fotogrammi chiave zoom manuali**, **esportazione GIF con zoom automatico in 1 clic** su macOS e **player MP4 integrato** su Windows.
- **Narrazione HTTP TTS personalizzata (opzionale)**: collega qualsiasi server HTTP TTS self-hosted per generare voce fuori campo e sottotitoli `.srt` UTF-8 con attenuazione automatica dell’audio di sottofondo a `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Visione offline, traduzione, chat AI, CLI multipiattaforma e archiviazione cloud
- **OCR offline integrato (`O`) ed Estrazione tabelle (`E`)**: Apple Vision su macOS e **`Windows.Media.Ocr`** integrato su Windows 10/11 (zero dipendenze esterne) per estrarre testo, codici QR e tabelle strutturate in formato TSV/CSV/Markdown.
- **Traduzione immagini (`L`) e Chat Visione AI (`A`)**: traduzione rapida gratuita più preset integrati per **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** e **Ollama locale offline** su macOS e Windows.
- **Automazione CLI multipiattaforma (Raycast / Alfred / PowerShell / Shell)**:
  ```
  # macOS (symlink globale `lucidshot` installato automaticamente tramite Homebrew Cask)
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows (abilita "Add LucidShot to User PATH" in Setup.exe o esegui LucidShot.exe direttamente)
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **Cronologia ricercabile e sincronizzazione Google Drive (`G`)**: cronologia locale degli screenshot indicizzata via OCR (con sottomenu immediato Istantanee recenti nella barra dei menu macOS e nell’area di notifica Windows) e archiviazione mensile automatica tramite Google Drive per desktop (`LucidShot Captures/YYYY-MM/`).

---

## Download e installazione

### macOS (macOS 14+ Universal — Apple Silicon e Intel)
- **Homebrew (consigliato — 1 comando, rimuove automaticamente la quarantena e collega la CLI globale `lucidshot`):**
  ```
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **DMG Universal diretto:**
  1. Scarica **`LucidShot-<version>.dmg`** da [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) e trascina **`LucidShot.app`** nella cartella **`Applicazioni`** (`Applications`).
  2. Esegui una sola volta prima del primo avvio (build open source con firma ad-hoc):
     ```
     xattr -cr /Applications/LucidShot.app
     ```
  3. Avvia **LucidShot** e concedi il permesso **Registrazione schermo e audio di sistema** in **Impostazioni di Sistema → Privacy e sicurezza**.

### Windows (Windows 10/11 x64)
- **Installer (consigliato)**: scarica **`LucidShot-<version>-win-x64-Setup.exe`** da [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) *(autonomo, nessun runtime richiesto)*.
- **Versione portatile**: scarica **`LucidShot-<version>-win-x64-portable.zip`**, decomprimi dove preferisci e avvia **`LucidShot.exe`**.
- **Lite ZIP ultraleggero (~7 MB)**: scarica **`LucidShot-<version>-win-x64-lite.zip`** se hai già installato .NET 8 Desktop Runtime.
- **FFmpeg opzionale (per l’esportazione MP4/GIF)**:
  ```powershell
  winget install Gyan.FFmpeg
  ```

### Compilazione dal codice sorgente

<details>
<summary><b>Compila su macOS dal sorgente (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # oppure --dmg
swift test
```
</details>

<details>
<summary><b>Compila su Windows dal sorgente (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## Scorciatoie da tastiera

| Azione | macOS | Windows |
| :--- | :---: | :---: |
| Avvia cattura intelligente | `⌥ A` | `Alt + A` |
| Registrazione schermo con zoom automatico | `⌥ ⇧ R` | `Alt + Shift + R` |
| Esci dalle finestre fantasma trasparenti ai clic | `⌥ ⇧ X` | `Alt + Shift + X` |
| Alterna aggancio finestra / selezione libera | `Tab` | `Tab` |
| Riutilizza ultima area / Copia colore HEX *(prima del blocco)* | `Q` / `C` | `Q` / `C` |
| Fissa / Abbellisci / Oscuramento PII / GIF / MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / Tabella / Traduci / Chat Visione AI | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| Salva su Drive / Salva in locale / Copia negli Appunti | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Dati e privacy

- Tutti gli screenshot, gli indici della cronologia, le registrazioni e le credenziali API vengono salvati **100% in locale** (`~/Library/Application Support/LucidShot/` su macOS, `%APPDATA%\LucidShot\` su Windows).
- Le chiavi API in `credentials.json` sono cifrate a riposo tramite **AES-256-GCM legato al dispositivo (`0600`)** su macOS e **Windows DPAPI (`CurrentUser`)** su Windows, e vengono sempre trasmesse tramite intestazioni HTTP (mai nei parametri URL).
- Cattura offline, annotazioni, oscuramento automatico PII, abbellimento, finestre fissate, registrazione GIF/MP4 e OCR offline non richiedono **alcuna connessione a Internet**.
- Le chiamate di rete avvengono **solo** quando avvii esplicitamente la Chat Visione AI, la traduzione online o un endpoint TTS self-hosted opzionale.

---

## Supporto, community e cronologia delle Star

Se **LucidShot** ti fa risparmiare tempo o sostituisce utility a pagamento nel tuo flusso di lavoro, lascia una ⭐ **Star** su GitHub e condividilo con altri sviluppatori!

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="Condividi su X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Condividi su Reddit" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Condividi su Hacker News" /></a>
</p>

- 🗺️ Roadmap pubblica e voto funzionalità: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Segnalazione bug e richieste di funzionalità: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guida ai contributi: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Cronologia delle Star</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="Grafico della cronologia delle Star di LucidShot" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## Licenza

Rilasciato con [Licenza MIT](../../LICENSE).
