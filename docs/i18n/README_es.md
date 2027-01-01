<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="Icono de la aplicación LucidShot" />

# LucidShot

**Sustituye más de $130/año en CleanShot X + Screen Studio + Snipaste + OCR por un único estudio nativo de código abierto MIT de ~15 MB.**
*Swift puro (macOS Universal) y .NET 8 WPF nativo (Windows 10/11) — cero Electron, censura automática de PII sin conexión (`Z`), grabación con zoom automático y GIF en 1 clic, y 10 idiomas en vivo.*

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · **Español** · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Sitio web oficial**](https://congxiao9399.github.io/LucidShot/) · [**Descargar para macOS y Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Ver demostración Full HD (MP4)**](../assets/lucidshot-showcase.mp4) · [**Votar en la hoja de ruta 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Recorrido completo de LucidShot — Captura, censura automática de PII, embellecimiento, grabación con zoom automático, OCR, tablas, traducción, visión con IA y 10 idiomas" width="880" />

*Recorrido completo de funciones: Captura inteligente y anotaciones vectoriales → Censura inteligente automática de PII sin conexión (`Z`) → Embellecimiento y marca de agua → Grabación de pantalla y GIF con zoom automático → OCR sin conexión y tablas inteligentes → Traducción de imágenes y visión con IA → Cambio de idioma en vivo en 10 idiomas (macOS y Windows).*

</div>

> **⚡ Instalación en 10 segundos:**
> - **macOS (Homebrew — elimina Gatekeeper automáticamente y enlaza la CLI global `lucidshot`):** `brew install --cask congxiao9399/tap/lucidshot`
> - **Windows 10/11 y DMG directo:** Descarga `Setup.exe`, `Lite ZIP (~7 MB)`, `Portable ZIP` o `Universal .dmg` desde [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest)
> - ⭐ **¿Te gusta LucidShot?** Dale una **Star** arriba: ¡ayuda a que más desarrolladores descubran una herramienta nativa, gratuita y sin Electron!

---

## ¿Por qué LucidShot?

La mayoría de las herramientas de captura imponen un dilema incómodo: pagar más de $80 al año por varias aplicaciones independientes (CleanShot X + Screen Studio + Snipaste + herramienta de OCR) o conformarse con pesados envoltorios de Electron que consumen más de 400 MB de RAM.

**LucidShot** es 100 % gratuito, de código abierto bajo licencia MIT y está desarrollado de forma completamente nativa en ambas plataformas de escritorio:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: binario universal (`arm64` + `x86_64`), con un subproceso efímero `VisionWorker` que libera de inmediato la memoria de ML/GPU para mantenerse en torno a **~15 MB de RAM en reposo**, además de Homebrew Tap oficial y CLI global `lucidshot`.
- **Windows (`C# + .NET 8 WPF + Win32/DWM + WinRT OCR`)**: cero sobrecarga de Electron, precisión nativa en configuraciones multi-DPI (`125%–250%`), OCR sin conexión integrado, reproductor de vídeo incorporado, subcomandos CLI, paquete portable `.zip`, Lite ZIP de ~7 MB e instalador `Setup.exe`.

### Comparativa de funciones

| Característica | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plataforma** | **macOS Universal y Win** | Solo macOS | Solo macOS | macOS y Win | Solo Windows |
| **Precio y licencia** | **Gratis · MIT OSS** | De pago | De pago | Freemium | Gratis · GPL |
| **Censura inteligente PII sin conexión (`Z`) + Regex** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Ajuste inteligente + 11 anotaciones vectoriales + lupa** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Ventanas fijadas + modo fantasma paso de clics** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Estudio de embellecimiento + marca de agua en esquina** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Grabación con zoom automático + recorte, velocidad y GIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR sin conexión integrado + tablas inteligentes CSV** | ✅ Ambos SO | Solo OCR | ❌ | ❌ | Complemento |
| **Traducción sobre la imagen + chat de visión con IA** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interfaz en vivo en 10 idiomas (incl. árabe RTL)** | ✅ | Inglés | Inglés | Varios | Varios |

---

## Galería completa de funciones

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Captura inteligente, anotaciones vectoriales y lupa 8x" />
      <sub><b>1. Captura de precisión y anotaciones vectoriales (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Ajuste a ventanas/UI, lupa 8× + copia de HEX, flechas vectoriales rellenas, bloqueo con <code>Shift</code>, pasos ①② y desenfoque</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="Estudio de censura inteligente automática de PII" />
      <sub><b>2. Censura inteligente automática de PII (<code>Z</code>) — 100 % sin conexión</b><br />Detecta claves API, JWT, correos, teléfonos, IP y tarjetas — interruptores por elemento, recuadros manuales y regex personalizados</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Estudio de embellecimiento en un clic" />
      <sub><b>3. Estudio de embellecimiento en un clic y marca de agua (<code>U</code>)</b><br />6 fondos de estudio, relleno, radio de esquina, sombra, 5 relaciones de aspecto y marca de agua en esquina opcional</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Estudio de grabación con zoom automático (claro)" />
      <sub><b>4. Estudio de grabación con zoom automático (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom agrupado por clics, recorte inicio/fin, velocidad 0.75×–2×, fotogramas clave manuales, GIF en 1 clic y TTS opcional</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR sin conexión y reconocimiento de QR" />
      <sub><b>5. OCR sin conexión integrado y escáner QR (<code>O</code>)</b><br />Apple Vision nativo (macOS) y OCR de Windows 10/11 — extracción instantánea de texto y enlaces QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Extracción inteligente de tablas" />
      <sub><b>6. Extracción inteligente de tablas (<code>E</code>)</b><br />Reconstruye tablas desde capturas en macOS y Windows — copia en TSV / Markdown o exporta CSV para Excel</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="Traducción de imágenes" />
      <sub><b>7. Traducción de imágenes en el lugar y bilingüe (<code>L</code>)</b><br />Traduce capturas en 10 idiomas con modo rápido sin clave o mediante visión con IA</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="Chat multimodal de visión con IA" />
      <sub><b>8. Chat multimodal de visión con IA (<code>A</code>)</b><br />Preguntas y respuestas en streaming con traza de razonamiento — DeepSeek, Gemini, OpenAI, OpenRouter y Ollama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="Ajustes de macOS y selector de 10 idiomas" />
      </picture>
      <sub><b>9. Edición macOS Universal y selector de 10 idiomas</b><br />Apple Silicon e Intel · Homebrew Tap · CLI global <code>lucidshot</code> y comprobador de actualizaciones integrado</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Edición nativa de Windows WPF" />
      </picture>
      <sub><b>10. Edición nativa para Windows 10/11 (.NET 8 WPF)</b><br />Cero Electron · Precisión HiDPI, WinRT OCR, HUD de desplazamiento, reproductor integrado, CLI y Lite ZIP de ~7 MB</sub>
    </td>
  </tr>
</table>

---

## Capacidades principales

### Censura inteligente automática de PII (`Z`) — Privacidad 100 % sin conexión
- Detecta y censura automáticamente en el propio dispositivo, antes de compartir cualquier captura: **claves API** (`sk-`, `ghp_`, `AIza`, `AKIA`, `xoxb-`), **URI de conexión a bases de datos y brókeres** (`postgres://`, `mysql://`, `mongodb+srv://`, `redis://`), **encabezados de claves privadas PEM**, **tokens JWT / Bearer**, **direcciones de correo electrónico**, **números de teléfono**, **direcciones IPv4**, **tarjetas bancarias validadas con algoritmo de Luhn** y **documentos de identidad chinos de 18 dígitos / SSN de EE. UU.**
- Control detallado tanto en **macOS** como en **Windows**: alterna en tiempo real entre **Mosaico de píxeles**, **Desenfoque gaussiano** y **Barra sólida de privacidad**, activa o desactiva **elementos individuales** mediante casillas, **arrastra sobre la vista previa** para añadir recuadros manuales de censura (`Deshacer recuadro` / `Undo Box`), agrega **palabras clave personalizadas o patrones `/regex/`** protegidos contra ReDoS (incluidos cuantificadores con coma como `/EMP-\d{2,6}/`) y pulsa **Comparar original**.

### Interfaz nativa en 10 idiomas (inglés por defecto)
- Se inicia en **inglés (English)** por defecto (siguiendo el tema claro/oscuro del sistema) y cambia en vivo sin reiniciar desde **Ajustes → General → Idioma de la interfaz** o **Barra de menús / Bandeja del sistema → Idioma (Language)**.
- Paridad del 100 % en **10 idiomas** (711 cadenas):
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(diseño completo de derecha a izquierda RTL)*

### Captura de precisión, anotaciones vectoriales, marca de agua y ventanas fijadas
- **Ajuste inteligente (`Tab`)**: detecta automáticamente ventanas y elementos de interfaz de Accesibilidad en macOS; precisión total en Windows con DPI mixto por monitor (`125%–250%`); selección rectangular/circular (`X`), reutilizar la última región (`Q`), retraso de `3s` / `5s`, captura larga con desplazamiento (`W`) con HUD flotante **Detener y unir (Stop & Stitch)** y lupa de píxeles 8× con copia de color HEX (`C`).
- **11 herramientas de anotación**: Seleccionar (`D`), Rectángulo (`R`, `Shift` para cuadrado), Elipse (`C`, `Shift` para círculo), Flecha vectorial rellena (`V`, `Shift` para 45°), Pincel (`B`), Resaltador (`H`), Números de paso (`N`), Texto (`T`), más de 170 emojis y pegatinas personalizadas (`K`), Mosaico (`M`), Desenfoque gaussiano (`F`) y Deshacer (`⌘Z` / `Ctrl+Z`).
- **Estudio de embellecimiento (`U`) y ventanas fijadas (`P`)**: 6 fondos de estudio, 5 relaciones de aspecto, **marca de agua en esquina opcional**, ventanas fijadas siempre visibles con zoom mediante rueda de desplazamiento, opacidad con `Option/Alt + Scroll`, acoplamiento al borde (`M`) y modo fantasma con paso de clics (`X` / salida global `⌥⇧X` o `Alt+Shift+X`).

### Grabación de pantalla con zoom automático (`⌥⇧R` / `Alt+Shift+R`) y GIF con zoom en 1 clic
- **Zoom automático con seguimiento de clics + recorte, velocidad y GIF**: agrupación suave de clics, suavizado de cursor Catmull-Rom, ondas de clic, encuadre sin bandas negras (zero-letterbox), **recorte de inicio y fin (Trim In/Out)**, **velocidad de reproducción (`0.75×`–`2.0×`)**, **fotogramas clave de zoom manuales**, **exportación de GIF con zoom automático en 1 clic** en macOS y **reproductor MP4 integrado** en Windows.
- **Narración HTTP TTS personalizada (opcional)**: conecta cualquier servidor HTTP TTS autohospedado para generar locución y subtítulos `.srt` en UTF-8 con atenuación automática del audio de fondo a `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Visión sin conexión, traducción, chat con IA, CLI multiplataforma y archivo en la nube
- **OCR sin conexión integrado (`O`) y tablas inteligentes (`E`)**: Apple Vision en macOS y **`Windows.Media.Ocr`** integrado en Windows 10/11 (cero dependencias externas) para extraer texto, códigos QR y tablas estructuradas en TSV/CSV/Markdown.
- **Traducción de imágenes (`L`) y chat de visión con IA (`A`)**: traducción rápida gratuita sin clave, además de perfiles preconfigurados para **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** y **Ollama local sin conexión** tanto en macOS como en Windows.
- **Automatización CLI multiplataforma (Raycast / Alfred / PowerShell / Shell)**:
  ```bash
  # macOS (enlace simbólico global `lucidshot` instalado automáticamente con Homebrew Cask)
  lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
  lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
  lucidshot ocr screenshot.png --json

  # Windows (activa "Add LucidShot to User PATH" en Setup.exe o ejecuta LucidShot.exe directamente)
  LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
  LucidShot.exe ocr screenshot.png --json
  ```
- **Historial buscable y sincronización con Google Drive (`G`)**: historial local de capturas indexado con OCR (con submenú instantáneo de **Capturas recientes** en la barra de menús y en la bandeja del sistema de Windows) y archivado mensual automático mediante Google Drive para ordenadores (`LucidShot Captures/YYYY-MM/`).

---

## Descarga e instalación

### macOS (macOS 14+ Universal — Apple Silicon e Intel)
- **Homebrew (recomendado — 1 comando, elimina la cuarentena automáticamente y enlaza la CLI global `lucidshot`):**
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **DMG universal directo:**
  1. Descarga **`LucidShot-<version>.dmg`** desde [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) y arrastra **`LucidShot.app`** a **`Applications`**.
  2. Ejecuta este comando una vez antes del primer inicio (compilación de código abierto con firma ad-hoc):
     ```bash
     xattr -cr /Applications/LucidShot.app
     ```
  3. Abre **LucidShot** y concede el permiso de **Grabación de pantalla y audio del sistema** en **Ajustes del Sistema → Privacidad y seguridad**.

### Windows (Windows 10/11 x64)
- **Instalador (recomendado)**: descarga **`LucidShot-<version>-win-x64-Setup.exe`** desde [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) *(autocontenido, no requiere instalar ningún runtime)*.
- **Portable**: descarga **`LucidShot-<version>-win-x64-portable.zip`**, descomprímelo en cualquier carpeta y ejecuta **`LucidShot.exe`**.
- **Lite ZIP ultraligero (~7 MB)**: descarga **`LucidShot-<version>-win-x64-lite.zip`** si ya tienes instalado .NET 8 Desktop Runtime.
- **FFmpeg opcional (para exportar MP4/GIF)**:
  ```powershell
  winget install Gyan.FFmpeg
  ```

### Compilar desde el código fuente

<details>
<summary><b>Compilar macOS desde el código fuente (Swift 5.10+)</b></summary>

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # or --dmg
swift test
```
</details>

<details>
<summary><b>Compilar Windows desde el código fuente (.NET 8 SDK)</b></summary>

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```
</details>

---

## Atajos de teclado

| Acción | macOS | Windows |
| :--- | :---: | :---: |
| Iniciar captura inteligente | `⌥ A` | `Alt + A` |
| Grabación de pantalla con zoom automático | `⌥ ⇧ R` | `Alt + Shift + R` |
| Salir del modo fantasma paso de clics en ventanas fijadas | `⌥ ⇧ X` | `Alt + Shift + X` |
| Alternar ajuste a ventanas / selección libre | `Tab` | `Tab` |
| Reutilizar última región / Copiar color HEX *(antes de fijar)* | `Q` / `C` | `Q` / `C` |
| Fijar / Embellecer / Censurar PII / GIF / MP4 | `P` / `U` / `Z` / `I` / `Y` | `P` / `U` / `Z` / `I` / `Y` |
| OCR / Tabla / Traducir / Chat de visión con IA | `O` / `E` / `L` / `A` | `O` / `E` / `L` / `A` |
| Guardar en Drive / Guardar local / Copiar al portapapeles | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Datos y privacidad

- Todas las capturas, índices del historial, grabaciones y credenciales de API se almacenan **100 % de forma local** (`~/Library/Application Support/LucidShot/` en macOS y `%APPDATA%\LucidShot\` en Windows).
- Las claves API guardadas en `credentials.json` se cifran en reposo mediante **AES-256-GCM vinculado al equipo (`0600`)** en macOS y **Windows DPAPI (`CurrentUser`)** en Windows, y siempre se transmiten mediante encabezados HTTP (nunca en parámetros de consulta URL).
- La captura sin conexión, las anotaciones, la censura automática de PII, el embellecimiento, las ventanas fijadas, la grabación en GIF/MP4 y el OCR sin conexión requieren **cero acceso a internet**.
- Las solicitudes de red se realizan **únicamente** cuando activas de forma explícita el chat de visión con IA, la traducción en línea o un servidor HTTP TTS autohospedado opcional.

---

## Soporte, comunidad e historial de estrellas

Si **LucidShot** te ahorra tiempo o sustituye utilidades de pago en tu flujo de trabajo, considera darle una ⭐ **Star** en GitHub y compartirlo con tus colegas desarrolladores.

<p align="left">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="Compartir en X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="Compartir en Reddit" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="Debatir en Hacker News" /></a>
</p>

- 🗺️ Hoja de ruta pública y votación de funciones: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Reporte de errores y solicitudes de funciones: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guía de contribución: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

<details>
<summary><b>📈 Historial de estrellas (Star History)</b></summary>
<br />
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="Gráfico de Star History de LucidShot" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</details>

## Licencia

Distribuido bajo la [Licencia MIT](../../LICENSE).
