<div align="center">

# LucidShot

**Banco de trabajo nativo y ultraligero para macOS y Windows: capturas de pantalla, grabación con zoom automático, OCR sin conexión, traducción sobre la imagen y visión con IA — desarrollado en Swift puro y .NET 8 (cero Electron).**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · **Español** · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · [العربية](README_ar.md)

🔗 [**Sitio web oficial**](https://congxiao9399.github.io/LucidShot/) · [**Descargar para macOS y Windows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**Ver vídeo de demostración Full HD (MP4)**](../assets/lucidshot-showcase.mp4)

<br />

<img src="../assets/lucidshot-showcase.gif" alt="Recorrido completo de LucidShot — Captura, anotación, embellecimiento, grabación con zoom automático, OCR, tablas, traducción, visión con IA y 10 idiomas" width="880" />

*Recorrido completo de funciones: Captura inteligente y 11 herramientas de anotación → Estudio de embellecimiento en un clic → Grabación de pantalla con zoom automático → OCR sin conexión y extracción de tablas → Traducción de imágenes y chat de visión con IA → Cambio de idioma en vivo en 10 idiomas (macOS y Windows).*

</div>

---

> **Novedades de v1.3.0**: **Censura PII offline (`Z`)** con casillas individuales, recuadros manuales y `/regex/`, **marca de agua en Beautify Studio**, exportación GIF auto-zoom en 1 clic en macOS, precisión HiDPI y reproductor integrado en Windows, más instalación Homebrew con CLI global `lucidshot`: `brew install --cask congxiao9399/tap/lucidshot`

## ¿Por qué LucidShot?

La mayoría de las herramientas de captura imponen un dilema incómodo: pagar más de $80 al año por varias aplicaciones independientes (CleanShot X + Screen Studio + Snipaste + herramienta de OCR) o conformarse con pesados envoltorios de Electron que consumen más de 400 MB de RAM.

**LucidShot** es 100 % gratuito, de código abierto bajo licencia MIT y está desarrollado de forma completamente nativa en ambas plataformas de escritorio:
- **macOS (`Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision`)**: el subproceso efímero `VisionWorker` libera de inmediato la memoria de ML/GPU, manteniendo el consumo en reposo en torno a **~15 MB de RAM**.
- **Windows (`C# + .NET 8 WPF + Win32/DWM`)**: cero sobrecarga de Electron, captura nativa multimonitor HiDPI, bandeja del sistema, atajos globales, paquete portable `.zip` e instalador `Setup.exe`.

### Comparativa de funciones

| Característica | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Plataforma** | **macOS y Windows** | Solo macOS | Solo macOS | macOS y Win | Solo Windows |
| **Precio y licencia** | **Gratis · MIT OSS** | De pago | De pago | Freemium | Gratis · GPL |
| **Ajuste inteligente + 11 anotaciones + lupa** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Ventanas fijadas + modo fantasma paso de clics** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **Embellecimiento de estudio en un clic (6 fondos)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Grabación de pantalla con zoom automático en clics** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR sin conexión + tablas inteligentes a CSV/Excel** | ✅ | Solo OCR | ❌ | ❌ | Complemento |
| **Traducción sobre la imagen + chat de visión con IA** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Interfaz en vivo en 10 idiomas (incl. árabe RTL)** | ✅ | Inglés | Inglés | Varios | Varios |

---

## Galería completa de funciones

<table>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="Captura inteligente, anotaciones y lupa 8x" />
      <sub><b>1. Captura de precisión y 11 herramientas de anotación (<code>⌥A</code> / <code>Alt+A</code>)</b><br />Ajuste a ventanas/UI, lupa 8× + copia de HEX, flechas, pasos ①②, resaltador, desenfoque y pegatinas</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="Estudio de embellecimiento en un clic" />
      <sub><b>2. Estudio de embellecimiento en un clic (<code>U</code>)</b><br />6 fondos de estudio, relleno, radio de esquina, sombra paralela y 5 relaciones de aspecto</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="Estudio de grabación con zoom automático (claro)" />
      <sub><b>3. Estudio de grabación con zoom automático — Claro (<code>⌥⇧R</code> / <code>Alt+Shift+R</code>)</b><br />Zoom agrupado por clics, cursor suavizado, ondas de clic, línea de tiempo SRT y TTS opcional</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="Estudio de grabación con zoom automático (oscuro)" />
      <sub><b>4. Estudio de grabación con zoom automático — Obsidiana oscura</b><br />Tema oscuro adaptativo con rerrenderizado sin pérdida de fondo y zoom</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="OCR sin conexión y reconocimiento de QR" />
      <sub><b>5. OCR sin conexión y escáner de QR/códigos de barras (<code>O</code>)</b><br />Extracción instantánea de texto multilingüe y enlaces desde códigos QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="Extracción inteligente de tablas" />
      <sub><b>6. Extracción inteligente de tablas (<code>E</code>)</b><br />Reconstruye tablas desde capturas y copia en TSV / Markdown o exporta CSV para Excel</sub>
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
      <sub><b>9. Ajustes de macOS y cambio de idioma en vivo (10 idiomas)</b><br />Inglés por defecto · cambia al instante sin reiniciar (incluido árabe RTL)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="Edición nativa de Windows WPF" />
      </picture>
      <sub><b>10. Edición nativa para Windows 10/11 (.NET 8 WPF)</b><br />Cero Electron · Bandeja del sistema, atajos globales y paridad completa en 10 idiomas</sub>
    </td>
  </tr>
</table>

---

## Capacidades principales

### Interfaz nativa en 10 idiomas (inglés por defecto)
- Se inicia en **inglés (English)** por defecto y cambia en vivo sin reiniciar desde **Ajustes → General → Idioma de la interfaz** o **Barra de menús / Bandeja del sistema → Idioma (Language)**.
- Paridad integrada en **10 idiomas**:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(diseño completo de derecha a izquierda RTL)*

### Captura de precisión, anotaciones y ventanas fijadas
- **Ajuste inteligente (`Tab`)**: detecta automáticamente ventanas y elementos de interfaz de Accesibilidad en macOS; admite selección rectangular/circular (`X`), reutilizar la última región (`Q`), retraso de `3s` / `5s`, captura larga con desplazamiento (`W`, macOS) y lupa de píxeles 8× con copia de color HEX (`C`).
- **11 herramientas de anotación**: Seleccionar (`D`), Rectángulo (`R`), Elipse (`C`), Flecha (`V`), Pincel (`B`), Resaltador (`H`), Números de paso (`N`), Texto (`T`), más de 170 emojis y pegatinas personalizadas (`K`), Mosaico (`M`), Desenfoque (`F`) y Deshacer (`⌘Z` / `Ctrl+Z`).
- **Estudio de ventanas fijadas (`P`)**: capturas flotantes siempre visibles con zoom mediante rueda de desplazamiento, opacidad con `Option/Alt + Scroll`, acoplamiento al borde (`M`) y modo fantasma con paso de clics (`X` / salida global `⌥⇧X` o `Alt+Shift+X`).

### Grabación de pantalla con zoom automático (`⌥⇧R` / `Alt+Shift+R`) y grabador de GIF (`I`)
- **Zoom automático con seguimiento de clics**: agrupación suave de clics, suavizado de cursor Catmull-Rom, ondas de clic, encuadre sin bandas negras (zero-letterbox), fondos de estudio y rerrenderizado en vivo tras la grabación.
- **Narración HTTP TTS personalizada (opcional)**: conecta cualquier servidor HTTP TTS autohospedado para generar locución y subtítulos `.srt` en UTF-8 con atenuación automática del audio de fondo a `-18 dB` ([`docs/TTS_SERVER_API.md`](../TTS_SERVER_API.md)).

### Visión sin conexión, traducción, chat con IA y archivo en la nube
- **OCR sin conexión (`O`) y tablas inteligentes (`E`)**: extrae texto, códigos QR y tablas estructuradas en TSV/CSV/Markdown.
- **Traducción de imágenes (`L`) y chat de visión con IA (`A`)**: traducción rápida gratuita sin clave, además de perfiles preconfigurados para **DeepSeek**, **Google Gemini**, **OpenAI**, **OpenRouter** y **Ollama local sin conexión**.
- **Historial buscable y sincronización con Google Drive (`G`)**: historial local de capturas indexado con OCR y archivado mensual automático mediante Google Drive para ordenadores (`LucidShot Captures/YYYY-MM/`).

---

## Descarga e instalación

### macOS (macOS 14+ Apple Silicon)
1. Descarga **`LucidShot-<version>.dmg`** desde [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest).
2. Arrastra **`LucidShot.app`** a la carpeta **`Applications`**.
3. Como las compilaciones comunitarias de código abierto utilizan firma ad-hoc sin un certificado de notarización de pago de Apple, ejecuta este comando una vez antes del primer inicio:
   ```bash
   xattr -cr /Applications/LucidShot.app
   ```
4. Abre **LucidShot** y concede el permiso de **Grabación de pantalla y audio del sistema** (y opcionalmente **Accesibilidad**) en **Ajustes del Sistema → Privacidad y seguridad**.

### Windows (Windows 10/11 x64)
- **Instalador (recomendado)**: descarga **`LucidShot-<version>-win-x64-Setup.exe`** desde [**GitHub Releases**](https://github.com/congxiao9399/LucidShot/releases/latest) y ejecuta el asistente *(no requiere instalar un runtime de .NET adicional)*.
- **Portable**: descarga **`LucidShot-<version>-win-x64-portable.zip`**, descomprímelo en cualquier carpeta y ejecuta **`LucidShot.exe`**.
- **FFmpeg opcional (para exportar MP4/GIF)** y **Tesseract (OCR sin conexión)**:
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
| Fijar / Embellecer / Grabar GIF / Grabar MP4 | `P` / `U` / `I` / `Y` | `P` / `U` / `I` / `Y` |
| OCR / Tabla / Traducir / Chat de visión con IA | `O` / `E` / `L` / `A` | `O` / `L` / `A` |
| Guardar en Drive / Guardar local / Copiar al portapapeles | `G` / `S` / `↩` | `G` / `S` / `Enter` |

---

## Datos y privacidad

- Todas las capturas, índices del historial, grabaciones y credenciales de API se almacenan **100 % de forma local** (`~/Library/Application Support/LucidShot/` en macOS y `%APPDATA%\LucidShot\` en Windows).
- La captura sin conexión, las anotaciones, el embellecimiento, las ventanas fijadas, la grabación en GIF/MP4 y el OCR sin conexión requieren **cero acceso a internet**.
- Las solicitudes de red se realizan **únicamente** cuando activas de forma explícita el chat de visión con IA, la traducción en línea o un servidor HTTP TTS autohospedado opcional.

---

## Soporte y contribuciones

Si LucidShot te ahorra tiempo o sustituye utilidades de pago en tu flujo de trabajo, considera darle una ⭐ **Star** en GitHub y compartirlo con otras personas.

- 💬 Preguntas e ideas: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 Reporte de errores y funciones: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 Guía de contribución: [`CONTRIBUTING.md`](../../CONTRIBUTING.md)

## Licencia

Distribuido bajo la [Licencia MIT](../../LICENSE).
---

## Novedades en v1.2.0

- **Censura inteligente automática PII (`Z` · 100 % sin conexión)**: Detecta y oculta automáticamente claves API (`sk-`, `ghp_`, `AIza`, `AKIA`), tokens JWT, correos, teléfonos, IPs y tarjetas con mosaico, desenfoque o barra sólida antes de compartir (macOS y Windows).
- **Binario Universal para macOS (Apple Silicon e Intel) y Homebrew Tap oficial**:
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **Recorte, velocidad y fotogramas clave de zoom**: Recorta inicio/fin, ajusta velocidad (`0.75×`–`2.0×`) y añade puntos de zoom manuales en tus grabaciones.
- **OCR nativo integrado en Windows y paquete Lite (~7 MB)**: `Windows.Media.Ocr` sin dependencias externas, extracción de tablas (`E`), texto (`T`), desenfoque (`F`), selección circular (`X`), captura con desplazamiento (`W`), grabador de atajos personalizados, barra de título oscura de Windows 11 y `win-x64-lite.zip`.
- **Automatización CLI en macOS y comprobador de actualizaciones**: Ejecuta `LucidShot capture --redact --output shot.png` o `LucidShot redact in.png out.png` desde Raycast, Alfred o terminal.
