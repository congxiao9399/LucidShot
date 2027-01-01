<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="Icône de l’application LucidShot" />

# LucidShot

**Remplacez plus de 130 $/an d’abonnements (CleanShot X + Screen Studio + Snipaste + OCR) par un seul studio natif open source sous licence MIT de ~15 Mo.**
*Swift pur (macOS Universel) et .NET 8 WPF natif (Windows 10/11) — zéro Electron, masquage automatique PII hors ligne (`Z`), enregistrement avec zoom auto et GIF en un clic, et 10 langues commutables en direct.*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![Licence : MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · **Français** · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Site officiel**](https://congxiao9399.github.io/LucidShot/) · [**Télécharger macOS & Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Voir la démo Full HD (MP4)**](../assets/lucidshot-showcase.mp4) · [**Voter sur la feuille de route 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Présentation complète de LucidShot — Capture, Masquage auto PII, Embellissement, Enregistrement zoom auto, OCR, Tableaux, Traduction, Vision IA et 10 langues" width="880" />

*Démonstration complète : Capture intelligente et annotations vectorielles → Masquage automatique intelligent PII hors ligne (`Z`) → Embellissement et filigrane → Enregistrement d’écran avec zoom auto et GIF → OCR hors ligne et tableaux intelligents → Traduction d’images et Vision IA → Sélecteur en direct de 10 langues (macOS et Windows).*

</div>

> **⚡ Installation en 10 secondes :**
> - **macOS (Homebrew — lève automatiquement Gatekeeper et installe la CLI globale `lucidshot`) :** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 et DMG direct :** Téléchargez `Setup.exe`, `~7 Mo Lite ZIP`, `Portable ZIP` ou `Universal .dmg` depuis [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)
> - ⭐ **Vous appréciez LucidShot ?** Mettez une **Star** ci-dessus — cela aide d’autres développeurs à découvrir un outil natif, gratuit et sans Electron !

---

## Pourquoi choisir LucidShot ?

La plupart des outils de capture imposent un compromis pénible : soit payer plus de 80 $/an en cumulant plusieurs applications distinctes (CleanShot X + Screen Studio + Snipaste + outil OCR), soit se contenter de wrappers Electron lourds qui consomment plus de 400 Mo de RAM.

**LucidShot** est 100 % gratuit, open source sous licence MIT et conçu nativement sur les deux plateformes desktop :
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)** : binaire universel (`arm64` + `x86_64`), sous-processus éphémère `VisionWorker` qui libère immédiatement la mémoire ML/GPU — maintenant l’empreinte autour de **~15 Mo de RAM au repos**, avec Tap Homebrew officiel et CLI globale `lucidshot`.
- **Windows (`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`)** : zéro surcoût Electron, précision native multi-DPI (`125%–250%`), OCR hors ligne intégré, lecteur vidéo embarqué, sous-commandes CLI, archive portable `.zip`, Lite ZIP de ~7 Mo et programme d’installation `Setup.exe`.

### Comparatif avec les alternatives

| Fonctionnalité | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plateforme** | **macOS Universel & Win** | macOS uniquement | macOS uniquement | macOS et Win | Windows uniquement |
| **Tarif et licence** | **Gratuit · MIT OSS** | Payant | Payant | Freemium | Gratuit · GPL |
| **Masquage auto PII hors ligne (`Z`) + Regex** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Magnétisme + 11 annotations vectorielles + loupe** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Épingles flottantes + mode fantôme clic traversant** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Studio d’embellissement + filigrane d’angle** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Enregistrement zoom auto + découpe, vitesse & GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR hors ligne intégré + tableaux intelligents CSV** | ✅ Les deux OS | OCR uniquement | ❌ | ❌ | Extension |
| **Traduction d’image sur place + discussion Vision IA** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interface temps réel en 10 langues (dont arabe RTL)** | ✅ | Anglais | Anglais | Multilingue | Multilingue |

---

## Galerie complète des fonctionnalités

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Superposition de capture intelligente, annotations et loupe 8x" />
      <sub><b>1. Capture de précision et annotations vectorielles (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Magnétisme fenêtres/UI, loupe 8× + copie HEX, flèches vectorielles pleines, verrou <code>Shift</code>, étapes ①② et flou</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="Studio de masquage automatique intelligent PII" />
      <sub><b>2. Masquage auto PII intelligent (<code>Z</code>) — 100 % hors ligne</b><br />Détecte automatiquement clés API, JWT, e-mails, téléphones, IP et cartes — cases individuelles, zones manuelles et regex perso</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Studio d’embellissement en un clic" />
      <sub><b>3. Studio d’embellissement en un clic et filigrane (<code>U</code>)</b><br />6 arrière-plans studio, marges, rayon des coins, ombre, 5 préréglages de proportions et filigrane d’angle facultatif</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Studio d’enregistrement d’écran avec zoom auto (Clair)" />
      <sub><b>4. Studio d’enregistrement zoom auto (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom regroupé sur les clics, découpe début/fin, vitesse 0,75×–2×, images clés manuelles, GIF en 1 clic et TTS facultatif</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR hors ligne et reconnaissance de codes QR" />
      <sub><b>5. OCR hors ligne intégré et lecteur QR (<code>O</code>)</b><br />Apple Vision natif (macOS) et OCR Windows 10/11 — extraction instantanée de texte et liens QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Extraction intelligente de tableaux" />
      <sub><b>6. Extraction intelligente de tableaux (<code>E</code>)</b><br />Reconstituez les tableaux d’une capture sur macOS et Windows — copiez en TSV / Markdown ou exportez en CSV Excel</sub>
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
      <sub><b>9. Édition macOS Universelle et sélecteur 10 langues</b><br />Apple Silicon et Intel · Tap Homebrew · CLI globale <code>lucidshot</code> et vérificateur de mises à jour intégré</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Édition native Windows WPF" />
      </picture>
      <sub><b>10. Édition native Windows 10/11 (.NET 8 WPF)</b><br />Zéro Electron · Précision HiDPI, WinRT OCR, HUD de défilement, lecteur intégré, CLI et Lite ZIP ~7 Mo</sub>
    </td>
  </tr>
</table>

---

## Fonctionnalités principales

### Masquage automatique intelligent PII (`Z`) — Confidentialité 100 % hors ligne
- Détecte et masque automatiquement les **clés API** (`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), les **URI de connexion aux bases de données et brokers** (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), les **en-têtes de clés privées PEM**, les **jetons JWT / Bearer**, les **adresses e-mail**, les **numéros de téléphone**, les **adresses IPv4**, les **cartes bancaires validées par Luhn**, ainsi que les **numéros d’identité chinois à 18 chiffres et SSN américains** directement en local avant tout partage.
- Contrôle précis sur **macOS** comme sur **Windows** : basculez en direct entre **Mosaïque de pixels**, **Flou gaussien** et **Bande opaque de confidentialité**, activez ou désactivez **chaque élément individuellement** par case à cocher, **glissez sur l’aperçu** pour tracer des zones de masquage manuelles (`Annuler zone`), ajoutez des **mots-clés personnalisés ou motifs `/regex/`** protégés contre ReDoS (y compris les quantificateurs à virgule comme `/EMP-\d{2,6}/`), et cliquez sur **Comparer l’original**.

### Interface native en 10 langues (anglais par défaut)
- Démarre en **anglais** par défaut (en suivant l’apparence claire/sombre du système) et bascule instantanément sans redémarrage via **Réglages → Général → Langue de l’interface** ou **Barre des menus / Zone de notification → Langue**.
- Parité à 100 % sur **10 langues** (711 chaînes) :
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(mise en page complète de droite à gauche RTL)*

### Capture de précision, annotations vectorielles, filigrane et épingles flottantes
- **Magnétisme intelligent (`Tab`)** : détecte automatiquement les fenêtres et les éléments d’interface d’accessibilité macOS ; précision complète en multi-DPI mixte sur Windows (`125%–250%`) ; Rectangle/Cercle (`X`), Réutiliser la dernière zone (`Q`), Délai `3s` / `5s`, Capture longue avec défilement (`W`) dotée d’un **HUD flottant Arrêter et assembler**, et Loupe pixels 8× + copie HEX (`C`).
- **11 outils d’annotation** : Sélection (`D`), Rectangle (`R`, `Shift` pour un carré), Ellipse (`C`, `Shift` pour un cercle), Flèche vectorielle pleine (`V`, `Shift` par pas de 45°), Pinceau (`B`), Surligneur (`H`), Numéros d’étape (`N`), Texte (`T`), plus de 170 émojis et autocollants personnalisés (`K`), Mosaïque (`M`), Flou gaussien (`F`) et Annuler (`⌘Z` / `Ctrl+Z`).
- **Studio d’embellissement (`U`) et Épingle flottante (`P`)** : 6 arrière-plans studio, 5 préréglages de proportions, **filigrane d’angle facultatif**, épingles toujours au premier plan avec zoom à la molette, opacité via `Option/Alt + Scroll`, ancrage au bord (`M`) et mode fantôme clic traversant (`X` / sortie globale `⌥⇧X` ou `Alt+Shift+X`).

### Enregistrement d’écran avec zoom auto (`⌥⇧R` / `Alt+Shift+R`) et GIF zoom auto en 1 clic
- **Zoom auto suivant les clics + découpe, vitesse et GIF** : regroupement fluide des clics, lissage du curseur Catmull-Rom, ondes de clic, cadrage sans bandes noires, **découpe début/fin**, **vitesse de lecture (`0.75×`–`2.0×`)**, **images clés de zoom manuelles**, **export GIF zoom auto en 1 clic** sur macOS et **lecteur MP4 intégré** sur Windows.
- **Narration HTTP TTS personnalisée (facultative)** : connectez tout serveur HTTP TTS auto-hébergé pour générer une voix off et des sous-titres `.srt` UTF-8 avec atténuation automatique de l’audio de fond à `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Vision hors ligne, traduction, discussion IA, CLI multiplateforme et archivage cloud
- **OCR hors ligne intégré (`O`) et Extraction de tableaux (`E`)** : Apple Vision sur macOS et **`Windows.Media.Ocr`** natif sur Windows 10/11 (zéro dépendance externe) pour extraire texte, codes QR et tableaux structurés en TSV/CSV/Markdown.
- **Traduction d’images (`L`) et Discussion Vision IA (`A`)** : traduction rapide gratuite plus préréglages intégrés pour **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** et **Ollama local hors ligne** sur macOS et Windows.
- **Automatisation CLI multiplateforme (Raycast / Alfred / PowerShell / Shell)** :
  ```
  # macOS (lien symbolique global `lucidshot` installé automatiquement via Homebrew Cask)
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows (cochez "Add LucidShot to User PATH" dans Setup.exe ou exécutez LucidShot.exe directement)
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **Historique interrogeable et synchronisation Google Drive (`G`)** : historique local des captures indexé par OCR (avec sous-menu instantané Captures récentes dans la barre des menus macOS et la zone de notification Windows) et archivage mensuel automatique via Google Drive pour ordinateur (`LucidShot Captures/YYYY-MM/`).

---

## Téléchargement et installation

### macOS (macOS 14+ Universel — Apple Silicon et Intel)
- **Homebrew (recommandé — 1 commande, lève automatiquement la quarantaine et crée le lien CLI global `lucidshot`) :**
  ```
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **DMG Universel direct :**
  1. Téléchargez **`LucidShot-<version>.dmg`** depuis [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) et glissez **`LucidShot.app`** dans **`Applications`**.
  2. Exécutez une seule fois avant le premier lancement (compilation open source signée ad hoc) :
     ```
     xattr -cr /Applications/LucidShot.app
     ```
  3. Lancez **LucidShot** et accordez l’autorisation **Enregistrement de l’écran et de l’audio système** dans **Réglages Système → Confidentialité et sécurité**.

### Windows (Windows 10/11 x64)
- **Programme d’installation (recommandé)** : téléchargez **`LucidShot-<version>-win-x64-Setup.exe`** depuis [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) *(autonome, aucun runtime requis)*.
- **Version portable** : téléchargez **`LucidShot-<version>-win-x64-portable.zip`**, extrayez l’archive où vous souhaitez et lancez **`LucidShot.exe`**.
- **Archive Lite ultra-légère (~7 Mo)** : téléchargez **`LucidShot-<version>-win-x64-lite.zip`** si le runtime .NET 8 Desktop est déjà installé sur votre machine.
- **FFmpeg facultatif (pour l’export MP4/GIF)** :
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
| Quitter les épingles fantômes clic traversant | `⌥ ⇧ X` | `Alt + Shift + X` |
| Basculer magnétisme fenêtre / sélection libre | `Tab` | `Tab` |
| Réutiliser la dernière zone / Copier couleur HEX *(avant verrouillage)* | `Q` / `C` | `Q` / `C` |
| Épingler / Embellir / Masquage PII / GIF / MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / Tableau / Traduire / Discussion Vision IA | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| Enregistrer Drive / Enregistrer local / Copier dans le presse-papiers | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Données et confidentialité

- Toutes les captures d’écran, les index d’historique, les enregistrements et les identifiants API sont stockés **100 % localement** (`~/Library/Application Support/LucidShot/` sur macOS, `%APPDATA%\LucidShot\` sur Windows).
- Les clés API stockées dans `credentials.json` sont chiffrées au repos via **AES-256-GCM lié à la machine (`0600`)** sur macOS et **Windows DPAPI (`CurrentUser`)** sur Windows, et sont toujours transmises via les en-têtes HTTP (jamais dans les paramètres d’URL).
- La capture hors ligne, les annotations, le masquage auto PII, l’embellissement, les épingles, l’enregistrement GIF/MP4 et l’OCR hors ligne ne nécessitent **aucun accès Internet**.
- Les appels réseau n’ont lieu **que** lorsque vous déclenchez explicitement la discussion Vision IA, la traduction en ligne ou un serveur TTS auto-hébergé facultatif.

---

## Support, communauté et historique des Stars

Si **LucidShot** vous fait gagner du temps ou remplace des utilitaires payants dans votre flux de travail, pensez à lui attribuer une ⭐ **Star** sur GitHub et à le partager avec vos collègues développeurs !

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="Partager sur X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Partager sur Reddit" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Partager sur Hacker News" /></a>
</p>

- 🗺️ Feuille de route publique et votes de fonctionnalités : [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Signalement de bugs et demandes de fonctionnalités : [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guide de contribution : [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Historique des Stars</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="Graphique de l’historique des Stars de LucidShot" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## Licence

Publié sous [licence MIT](../../LICENSE).
