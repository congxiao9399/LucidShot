<div align="center">

# LucidShot

**Atelier natif ultra-léger pour macOS et Windows : capture d’écran, enregistrement d’écran avec zoom automatique, OCR hors ligne, traduction sur place et vision IA — développé en Swift pur et .NET 8 (zéro Electron).**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![Licence : MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · **Français** · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Site officiel**](https://congxiao9399.github.io/LucidShot/) · [**Télécharger macOS & Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Voir la vidéo de démonstration Full HD (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Présentation complète de LucidShot — Capture, Annotation, Embellissement, Enregistrement avec zoom auto, OCR, Tableaux, Traduction, Vision IA et 10 langues" width="880" />

*Démonstration complète : Capture intelligente et 11 outils d’annotation → Studio d’embellissement en un clic → Enregistrement d’écran avec zoom automatique → OCR hors ligne et extraction de tableaux → Traduction d’images et discussion Vision IA → Sélecteur en direct de 10 langues (macOS et Windows).*

</div>

---

> **Nouveautés v1.3.0** : **Masquage PII hors ligne (`Z`)** (cases individuelles, zones manuelles & `/regex/`), **filigrane d'angle Beautify**, export GIF auto-zoom en 1 clic sur macOS, précision HiDPI & lecteur intégré sur Windows, plus installation Homebrew avec CLI global `lucidshot` : `brew install --cask congxiao9399/tap/lucidshot`

## Pourquoi choisir LucidShot ?

La plupart des outils de capture imposent un compromis pénible : soit payer plus de 80 $/an en cumulant plusieurs applications distinctes (CleanShot X + Screen Studio + Snipaste + outil OCR), soit se contenter de wrappers Electron lourds qui consomment plus de 400 Mo de RAM.

**LucidShot** est 100 % gratuit, open source sous licence MIT, et conçu nativement sur les deux plateformes desktop :
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)** : le sous-processus éphémère `VisionWorker` libère immédiatement la mémoire ML/GPU, maintenant l’empreinte autour de **~15 Mo de RAM au repos**.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)** : zéro surcoût Electron, capture multi-écrans HiDPI native, zone de notification, raccourcis globaux, archive portable `.zip` et programme d’installation `Setup.exe`.

### Comparatif avec les alternatives

| Fonctionnalité | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plateforme** | **macOS et Windows** | macOS uniquement | macOS uniquement | macOS et Win | Windows uniquement |
| **Tarif et licence** | **Gratuit · MIT OSS** | Payant | Payant | Freemium | Gratuit · GPL |
| **Magnétisme intelligent + 11 annotations + loupe** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Épingles flottantes + mode fantôme clic traversant** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Studio d’embellissement en un clic (6 arrière-plans)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Enregistrement d’écran avec zoom auto sur les clics** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR hors ligne + tableaux intelligents vers CSV/Excel** | ✅ | OCR uniquement | ❌ | ❌ | Extension |
| **Traduction d’image sur place + discussion Vision IA** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interface temps réel en 10 langues (dont arabe RTL)** | ✅ | Anglais | Anglais | Multilingue | Multilingue |

---

## Galerie complète des fonctionnalités

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Superposition de capture intelligente, annotations et loupe 8x" />
      <sub><b>1. Capture de précision et 11 outils d’annotation (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Magnétisme fenêtres/UI, loupe 8× + copie HEX, flèches, étapes ①②, surligneur, flou et autocollants</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Studio d’embellissement en un clic" />
      <sub><b>2. Studio d’embellissement en un clic (<code>U</code>)</b><br />6 arrière-plans studio, marges, rayon des coins, ombre portée et 5 préréglages de proportions</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Studio d’enregistrement d’écran avec zoom auto (Clair)" />
      <sub><b>3. Studio d’enregistrement zoom auto — Clair (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom regroupé sur les clics, curseur lissé, ondes de clic, piste SRT et TTS facultatif</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="Studio d’enregistrement d’écran avec zoom auto (Sombre)" />
      <sub><b>4. Studio d’enregistrement zoom auto — Obsidienne sombre</b><br />Thème sombre adaptatif avec recalcul sans perte de l’arrière-plan et du zoom</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR hors ligne et reconnaissance de codes QR" />
      <sub><b>5. OCR hors ligne et lecteur QR/codes-barres (<code>O</code>)</b><br />Extraction instantanée de texte multilingue et liens de codes QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Extraction intelligente de tableaux" />
      <sub><b>6. Extraction intelligente de tableaux (<code>E</code>)</b><br />Reconstituez les tableaux d’une capture et copiez en TSV / Markdown ou exportez en CSV Excel</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="Traduction d’images" />
      <sub><b>7. Traduction d’images sur place et bilingue (<code>L</code>)</b><br />Traduisez vos captures dans 10 langues en mode rapide sans clé ou via Vision IA</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="Discussion Vision IA multimodale" />
      <sub><b>8. Discussion Vision IA multimodale (<code>A</code>)</b><br />Questions-réponses en streaming avec trace de raisonnement — DeepSeek, Gemini, OpenAI, OpenRouter et Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="Réglages macOS et sélecteur de 10 langues" />
      </picture>
      <sub><b>9. Réglages macOS et changement de langue en direct (10 langues)</b><br />Anglais par défaut · bascule en direct sans redémarrage (arabe RTL inclus)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Édition native Windows WPF" />
      </picture>
      <sub><b>10. Édition native Windows 10/11 (.NET 8 WPF)</b><br />Zéro Electron · Zone de notification, raccourcis globaux et parité complète sur 10 langues</sub>
    </td>
  </tr>
</table>

---

## Fonctionnalités principales

### Interface native en 10 langues (anglais par défaut)
- Démarre en **anglais** par défaut et bascule instantanément sans redémarrage via **Réglages → Général → Langue de l’interface** ou **Barre des menus / Zone de notification → Langue**.
- Parité native sur **10 langues** :
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(mise en page complète de droite à gauche RTL)*

### Capture de précision, annotations et épingles flottantes
- **Magnétisme intelligent (`Tab`)** : détecte automatiquement les fenêtres et les éléments d’interface d’accessibilité macOS ; prend en charge Rectangle/Cercle (`X`), Réutiliser la dernière zone (`Q`), Délai `3s` / `5s`, Capture longue avec défilement (`W`, macOS) et Loupe pixels 8× + copie HEX (`C`).
- **11 outils d’annotation** : Sélection (`D`), Rectangle (`R`), Ellipse (`C`), Flèche (`V`), Pinceau (`B`), Surligneur (`H`), Numéros d’étape (`N`), Texte (`T`), plus de 170 émojis et autocollants personnalisés (`K`), Mosaïque (`M`), Flou (`F`) et Annuler (`⌘Z` / `Ctrl+Z`).
- **Studio d’épingles flottantes (`P`)** : captures épinglées toujours au premier plan avec zoom à la molette, opacité via `Option/Alt + Scroll`, ancrage au bord (`M`) et mode fantôme clic traversant (`X` / sortie globale `⌥⇧X` ou `Alt+Shift+X`).

### Enregistrement d’écran avec zoom auto (`⌥⇧R` / `Alt+Shift+R`) et enregistreur GIF (`I`)
- **Zoom automatique suivant les clics** : regroupement fluide des clics, lissage du curseur par courbe Catmull-Rom, ondes de clic, cadrage sans bandes noires, arrière-plans studio et recalcul en direct après l’enregistrement.
- **Narration HTTP TTS personnalisée (facultative)** : connectez tout serveur HTTP TTS auto-hébergé pour générer une voix off et des sous-titres `.srt` UTF-8 avec atténuation automatique de l’audio de fond à `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Vision hors ligne, traduction, discussion IA et archivage cloud
- **OCR hors ligne (`O`) et Extraction de tableaux (`E`)** : extrayez du texte, des codes QR et des tableaux structurés aux formats TSV/CSV/Markdown.
- **Traduction d’images (`L`) et Discussion Vision IA (`A`)** : traduction rapide gratuite plus préréglages intégrés pour **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** et **Ollama local hors ligne**.
- **Historique interrogeable et synchronisation Google Drive (`G`)** : historique local des captures indexé par OCR et archivage mensuel automatique via Google Drive pour ordinateur (`LucidShot Captures/YYYY-MM/`).

---

## Téléchargement et installation

### macOS (macOS 14+ Apple Silicon)
1. Téléchargez **`LucidShot-<version>.dmg`** depuis [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest).
2. Glissez **`LucidShot.app`** dans **`Applications`**.
3. Comme les compilations open source communautaires utilisent une signature ad hoc sans certificat de notarisation Apple payant, exécutez une seule fois avant le premier lancement :
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Lancez **LucidShot** et accordez l’autorisation **Enregistrement de l’écran et de l’audio système** (et éventuellement **Accessibilité**) dans **Réglages Système → Confidentialité et sécurité**.

### Windows (Windows 10/11 x64)
- **Programme d’installation (recommandé)** : téléchargez **`LucidShot-<version>-win-x64-Setup.exe`** depuis [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) et suivez l’assistant *(aucun runtime .NET séparé requis)*.
- **Version portable** : téléchargez **`LucidShot-<version>-win-x64-portable.zip`**, extrayez l’archive où vous voulez et lancez **`LucidShot.exe`**.
- **FFmpeg facultatif (pour l’export MP4/GIF)** et **Tesseract (OCR hors ligne)** :
  ```powershell
  winget install Gyan.FFmpeg
  ```

### Compiler depuis les sources

<details>
<summary><b>Compiler macOS depuis les sources (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # ou --dmg
swift test
```
</details>

<details>
<summary><b>Compiler Windows depuis les sources (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## Raccourcis clavier

| Action | macOS | Windows |
| :--- | :---: | :---: |
| Démarrer la capture intelligente | `⌥ A` | `Alt + A` |
| Enregistrement d’écran avec zoom automatique | `⌥ ⇧ R` | `Alt + Shift + R` |
| Quitter le mode fantôme clic traversant | `⌥ ⇧ X` | `Alt + Shift + X` |
| Basculer magnétisme fenêtre / sélection libre | `Tab` | `Tab` |
| Réutiliser la dernière zone / Copier couleur HEX *(avant verrouillage)* | `Q` / `C` | `Q` / `C` |
| Épingler / Embellir / Enregistrement GIF / MP4 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / Tableau / Traduire / Discussion Vision IA | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Enregistrer Drive / Enregistrer local / Copier dans le presse-papiers | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Données et confidentialité

- Toutes les captures d’écran, les index d’historique, les enregistrements et les identifiants API sont stockés **100 % localement** (`~/Library/Application Support/LucidShot/` sur macOS, `%APPDATA%\LucidShot\` sur Windows).
- La capture hors ligne, les annotations, l’embellissement, l’épinglage, l’enregistrement GIF/MP4 et l’OCR hors ligne ne nécessitent **aucun accès Internet**.
- Les appels réseau n’ont lieu **que** lorsque vous déclenchez explicitement la discussion Vision IA, la traduction en ligne ou un serveur TTS auto-hébergé facultatif.

---

## Support et contribution

Si LucidShot vous fait gagner du temps ou remplace des utilitaires payants dans votre flux de travail, pensez à lui attribuer une ⭐ **Star** sur GitHub et à le partager autour de vous !

- 💬 Questions et idées : [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Signalement de bugs et suggestions : [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guide de contribution : [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## Licence

Publié sous [licence MIT](../../LICENSE).
---

## Nouveautés de la v1.2.0

- **Masquage automatique intelligent PII (`Z` · 100 % hors ligne)** : Détecte et masque automatiquement clés API (`sk-`, `ghp_`, `AIza`, `AKIA`), jetons JWT, e-mails, téléphones, adresses IP et cartes bancaires en mosaïque, flou ou bande opaque (macOS & Windows).
- **Binaire universel macOS (Apple Silicon & Intel) & Homebrew Tap officiel** :
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **Découpe, vitesse et images clés zoom** : Coupez début/fin, réglez la vitesse (`0.75×`–`2.0×`) et ajoutez des points de zoom manuels dans le studio d’enregistrement.
- **OCR natif Windows intégré & archive Lite (~3 Mo)** : `Windows.Media.Ocr` sans dépendance externe, extraction de tableaux (`E`), texte (`T`), flou (`F`), sélection circulaire (`X`), capture défilante (`W`), raccourci global personnalisable, barre de titre sombre Windows 11 et `win-x64-lite.zip`.
- **CLI macOS & vérification des mises à jour intégrée** : Automatisez via `LucidShot capture --redact --output shot.png` ou `LucidShot redact in.png out.png`.
