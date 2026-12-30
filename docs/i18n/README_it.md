<div align="center">

# LucidShot

**Workbench nativo ultraleggero per macOS e Windows per cattura schermo, registrazione con zoom automatico, OCR offline, traduzione sul posto e visione AI — sviluppato in puro Swift e .NET 8 (zero Electron).**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![Licenza: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · **Italiano** · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Sito ufficiale**](https://congxiao9399.github.io/LucidShot/) · [**Scarica per macOS e Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Guarda il video demo Full HD (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Tour completo delle funzionalità di LucidShot — Cattura, Annotazioni, Abbellimento, Registrazione con zoom automatico, OCR, Tabelle, Traduzione, Visione AI e 10 lingue" width="880" />

*Panoramica completa: Cattura intelligente e 11 strumenti di annotazione → Studio di abbellimento in un clic → Registrazione schermo con zoom automatico → OCR offline ed estrazione tabelle → Traduzione immagini e Chat Visione AI → Selettore 10 lingue in tempo reale (macOS e Windows).*

</div>

---

> **Novità v1.3.0**: **Oscuramento PII offline (`Z`)** (spunte singole, riquadri manuali e `/regex/`), **filigrana nell'angolo su Beautify**, export GIF auto-zoom in 1 clic su macOS, precisione HiDPI e player integrato su Windows, più installazione Homebrew con CLI globale `lucidshot`: `brew install --cask congxiao9399/tap/lucidshot`

## Perché scegliere LucidShot?

La maggior parte degli strumenti di cattura impone un compromesso scomodo: spendere oltre 80 $/anno tra più app separate (CleanShot X + Screen Studio + Snipaste + strumenti OCR), oppure accontentarsi di wrapper Electron pesanti che consumano oltre 400 MB di RAM.

**LucidShot** è 100% gratuito, open source con licenza MIT e sviluppato in modo nativo su entrambe le piattaforme desktop:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: il sottoprocesso temporaneo `VisionWorker` rilascia immediatamente la memoria ML/GPU, mantenendo il consumo intorno a **~15 MB di RAM a riposo**.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)**: zero overhead Electron, cattura nativa multi-monitor HiDPI, area di notifica, scorciatoie globali, archivio portatile `.zip` e installer `Setup.exe`.

### LucidShot a confronto

| Funzionalità | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Piattaforma** | **macOS e Windows** | Solo macOS | Solo macOS | macOS e Win | Solo Windows |
| **Prezzo e licenza** | **Gratuito · MIT OSS** | A pagamento | A pagamento | Freemium | Gratuito · GPL |
| **Aggancio intelligente + 11 annotazioni + lente** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Finestre fissate flottanti + modalità fantasma trasparente ai clic** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Studio di abbellimento in un clic (6 sfondi)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Registrazione schermo con zoom automatico sui clic** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR offline + estrazione tabelle in CSV/Excel** | ✅ | Solo OCR | ❌ | ❌ | Plugin |
| **Traduzione immagini sul posto + Chat Visione AI** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interfaccia in 10 lingue dal vivo (incluso arabo RTL)** | ✅ | Inglese | Inglese | Multilingua | Multilingua |

---

## Galleria completa delle funzionalità

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Sovrapposizione cattura intelligente, annotazioni e lente 8x" />
      <sub><b>1. Cattura di precisione e 11 strumenti di annotazione (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Aggancio finestre/UI, lente 8× + copia HEX, frecce, passaggi ①②, evidenziatore, sfocatura e adesivi</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Studio di abbellimento in un clic" />
      <sub><b>2. Studio di abbellimento in un clic (<code>U</code>)</b><br />6 sfondi da studio, margine interno, raggio angoli, ombra e 5 preset di proporzioni</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Studio di registrazione schermo con zoom automatico (Chiaro)" />
      <sub><b>3. Studio di registrazione zoom auto — Chiaro (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom raggruppato sui clic, cursore fluido, onde al clic, timeline SRT e TTS opzionale</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="Studio di registrazione schermo con zoom automatico (Scuro)" />
      <sub><b>4. Studio di registrazione zoom auto — Ossidiana scuro</b><br />Tema scuro adattivo con rirendering lossless di sfondo e zoom</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR offline e riconoscimento codici QR" />
      <sub><b>5. OCR offline e scanner QR/codici a barre (<code>O</code>)</b><br />Estrazione istantanea di testo multilingue e link da codici QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Estrazione intelligente tabelle" />
      <sub><b>6. Estrazione intelligente tabelle (<code>E</code>)</b><br />Ricostruisci tabelle dagli screenshot e copia in TSV / Markdown o esporta in CSV Excel</sub>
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
      <sub><b>9. Impostazioni macOS e selettore 10 lingue dal vivo</b><br />Inglese predefinito · cambio immediato senza riavvio (incluso arabo RTL)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Edizione nativa Windows WPF" />
      </picture>
      <sub><b>10. Edizione nativa Windows 10/11 (.NET 8 WPF)</b><br />Zero Electron · Area di notifica, scorciatoie globali e piena parità in 10 lingue</sub>
    </td>
  </tr>
</table>

---

## Funzionalità principali

### Interfaccia nativa in 10 lingue (inglese predefinito)
- Si avvia in **inglese** per impostazione predefinita e cambia lingua all’istante senza riavvio da **Impostazioni → Generali → Lingua dell’interfaccia** oppure da **Barra dei menu / Area di notifica → Lingua**.
- Parità nativa su **10 lingue**:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(layout completo da destra a sinistra RTL)*

### Cattura di precisione, annotazioni e istantanee fissate flottanti
- **Aggancio intelligente (`Tab`)**: rileva automaticamente finestre ed elementi UI tramite Accessibilità di macOS; supporta Rettangolo/Cerchio (`X`), Riutilizza ultima area (`Q`), ritardo `3s` / `5s`, cattura lunga a scorrimento (`W`, macOS) e lente pixel 8× + copia colore HEX (`C`).
- **11 strumenti di annotazione**: Seleziona (`D`), Rettangolo (`R`), Ellisse (`C`), Freccia (`V`), Pennello (`B`), Evidenziatore (`H`), Numeri di passaggio (`N`), Testo (`T`), oltre 170 emoji e adesivi personalizzati (`K`), Mosaico (`M`), Sfocatura (`F`) e Annulla (`⌘Z` / `Ctrl+Z`).
- **Studio istantanee fissate flottanti (`P`)**: catture fissate sempre in primo piano con zoom tramite rotellina, opacità con `Option/Alt + Scroll`, ancoraggio ai bordi (`M`) e modalità fantasma trasparente ai clic (`X` / uscita globale `⌥⇧X` o `Alt+Shift+X`).

### Registrazione schermo con zoom automatico (`⌥⇧R` / `Alt+Shift+R`) e registratore GIF (`I`)
- **Zoom automatico con tracciamento dei clic**: raggruppamento fluido dei clic, interpolazione morbida del cursore Catmull-Rom, onde sui clic, ritaglio senza bande nere, sfondi da studio e rirendering dal vivo dopo la registrazione.
- **Narrazione HTTP TTS personalizzata (opzionale)**: collega qualsiasi server HTTP TTS self-hosted per generare voce fuori campo e sottotitoli `.srt` UTF-8 con attenuazione automatica dell’audio di sottofondo a `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Visione offline, traduzione, chat AI e archiviazione cloud
- **OCR offline (`O`) ed Estrazione tabelle (`E`)**: estrai testo, codici QR e tabelle strutturate in formato TSV/CSV/Markdown.
- **Traduzione immagini (`L`) e Chat Visione AI (`A`)**: traduzione rapida gratuita più preset integrati per **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** e **Ollama locale offline**.
- **Cronologia ricercabile e sincronizzazione Google Drive (`G`)**: cronologia locale degli screenshot indicizzata via OCR e archiviazione mensile automatica tramite Google Drive per desktop (`LucidShot Captures/YYYY-MM/`).

---

## Download e installazione

### macOS (macOS 14+ Apple Silicon)
1. Scarica **`LucidShot-<version>.dmg`** da [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest).
2. Trascina **`LucidShot.app`** nella cartella **`Applicazioni`** (`Applications`).
3. Poiché le build open source della community utilizzano una firma ad-hoc senza certificato di notarizzazione Apple a pagamento, esegui una sola volta prima del primo avvio:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Avvia **LucidShot** e concedi il permesso **Registrazione schermo e audio di sistema** (e facoltativamente **Accessibilità**) in **Impostazioni di Sistema → Privacy e sicurezza**.

### Windows (Windows 10/11 x64)
- **Installer (consigliato)**: scarica **`LucidShot-<version>-win-x64-Setup.exe`** da [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) ed esegui la procedura guidata *(non richiede un runtime .NET separato)*.
- **Versione portatile**: scarica **`LucidShot-<version>-win-x64-portable.zip`**, decomprimi dove preferisci e avvia **`LucidShot.exe`**.
- **FFmpeg opzionale (per l’esportazione MP4/GIF)** e **Tesseract (OCR offline)**:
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
| Fissa / Abbellisci / Registrazione GIF / MP4 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / Tabella / Traduci / Chat Visione AI | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Salva su Drive / Salva in locale / Copia negli Appunti | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Dati e privacy

- Tutti gli screenshot, gli indici della cronologia, le registrazioni e le credenziali API vengono salvati **100% in locale** (`~/Library/Application Support/LucidShot/` su macOS, `%APPDATA%\LucidShot\` su Windows).
- Cattura offline, annotazioni, abbellimento, finestre fissate, registrazione GIF/MP4 e OCR offline non richiedono **alcuna connessione a Internet**.
- Le chiamate di rete avvengono **solo** quando avvii esplicitamente la Chat Visione AI, la traduzione online o un endpoint TTS self-hosted opzionale.

---

## Supporto e contributi

Se LucidShot ti fa risparmiare tempo o sostituisce utility a pagamento nel tuo flusso di lavoro, lascia una ⭐ **Star** su GitHub e condividilo con i tuoi contatti!

- 💬 Domande e idee: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Segnalazione bug e nuove funzionalità: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guida ai contributi: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## Licenza

Rilasciato con [Licenza MIT](../../LICENSE).
---

## Novità in v1.2.0

- **Oscuramento automatico intelligente PII (`Z` · 100% offline)**: Rileva e oscura automaticamente chiavi API (`sk-`, `ghp_`, `AIza`, `AKIA`), token JWT, email, numeri di telefono, IP e carte di credito con mosaico, sfocatura o barra solida (macOS e Windows).
- **Binario Universale macOS (Apple Silicon & Intel) e Homebrew Tap ufficiale**:
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **Taglio, velocità e fotogrammi zoom manuali**: Taglia inizio/fine, imposta la velocità (`0.75×`–`2.0×`) e aggiungi punti di zoom manuali nelle registrazioni.
- **OCR nativo integrato su Windows e pacchetto Lite (~7 MB)**: `Windows.Media.Ocr` senza dipendenze esterne, estrazione tabelle (`E`), testo (`T`), sfocatura (`F`), selezione circolare (`X`), cattura a scorrimento (`W`), scorciatoia personalizzabile, barra del titolo scura di Windows 11 e `win-x64-lite.zip`.
- **Automazione CLI su macOS e controllo aggiornamenti integrato**: Usa `LucidShot capture --redact --output shot.png` o `LucidShot redact in.png out.png` da Raycast, Alfred o terminale.
