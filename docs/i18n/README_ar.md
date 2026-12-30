<div align="center">

# LucidShot

<div dir="rtl">

**بيئة عمل أصلية فائقة الخفة لنظامي macOS وWindows لالتقاط الشاشة، وتسجيل الشاشة بالتكبير التلقائي، والتعرّف الضوئي على النصوص (OCR) دون اتصال، والترجمة الفورية داخل الصور، ومحادثة رؤية الذكاء الاصطناعي — مبنية بالكامل بلغة Swift و.NET 8 (دون أي Electron).**

</div>

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · **العربية**

<div dir="rtl">

🔗 [**الموقع الرسمي**](https://congxiao9399.github.io/LucidShot/) · [**تنزيل نسختي macOS وWindows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**مشاهدة فيديو العرض الكامل بدقة Full HD (MP4)**](../assets/lucidshot-showcase.mp4)

</div>

<br />

<img src="../assets/lucidshot-showcase.gif" alt="جولة شاملة في مزايا LucidShot — الالتقاط، والتعليقات التوضيحية، والتجميل، والتسجيل بالتكبير التلقائي، وOCR، واستخراج الجداول، والترجمة، ورؤية الذكاء الاصطناعي، و10 لغات" width="880" />

<div dir="rtl">

*جولة شاملة على المزايا: الالتقاط الذكي و11 أداة تعليق توضيحي ← استوديو التجميل بنقرة واحدة ← تسجيل الشاشة بالتكبير التلقائي ← التعرّف الضوئي على النصوص (OCR) واستخراج الجداول دون اتصال ← ترجمة الصور ومحادثة رؤية الذكاء الاصطناعي ← مبدّل حيّ بين 10 لغات (macOS وWindows).*

</div>

</div>

---

> **جديد الإصدار v1.3.0**: **إخفاء الخصوصية الذكي دون اتصال (`Z`)** مع التحكم الفردي والمربعات اليدوية و`/Regex/`، **العلامة المائية في الزاوية**، تصدير GIF بالتكبير التلقائي بنقرة واحدة على macOS، دقة HiDPI ومشغل فيديو مدمج على Windows، وتثبيت Homebrew مع أداة `lucidshot` CLI العالمية: `brew install --cask congxiao9399/tap/lucidshot`

<div dir="rtl">

## لماذا LucidShot؟

تفرض معظم أدوات التقاط الشاشة مقايضةً مؤلمة: إمّا دفع أكثر من 80 دولارًا سنويًا عبر تطبيقات منفصلة (CleanShot X + Screen Studio + Snipaste + أداة OCR)، أو القبول بتطبيقات Electron متضخمة تستهلك أكثر من 400 ميغابايت من الذاكرة العشوائية.

**LucidShot** مجاني بالكامل 100%، ومفتوح المصدر برخصة MIT، ومبني أصليًا لكلتا منصتَي سطح المكتب:
- **نظام macOS (<code dir="ltr">Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision</code>)**: تستعيد العملية الفرعية المؤقتة <code dir="ltr">VisionWorker</code> ذاكرة تعلّم الآلة والرسوميات (ML/GPU) فور انتهاء المعالجة — ليحافظ التطبيق في وضع الخمول على استهلاك يقارب **<span dir="ltr">~15 MB</span> فقط من الذاكرة العشوائية**.
- **نظام Windows (<code dir="ltr">C# + .NET 8 WPF + Win32/DWM</code>)**: دون أي عبء من Electron، مع التقاط أصلي متعدد الشاشات بدقة HiDPI، وأيقونة في علبة النظام (System Tray)، واختصارات لوحة مفاتيح عامة، مع توفير نسخة محمولة <code dir="ltr">.zip</code> ومثبّت <code dir="ltr">Setup.exe</code>.

### مقارنة LucidShot مع البدائل

| الميزة | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| ---: | :---: | :---: | :---: | :---: | :---: |
| **نظام التشغيل** | **macOS وWindows** | macOS فقط | macOS فقط | macOS وWin | Windows فقط |
| **السعر والترخيص** | **مجاني · MIT مفتوح المصدر** | مدفوع | مدفوع | مجاني/مدفوع | مجاني · GPL |
| **المحاذاة الذكية + 11 أداة تعليق + عدسة التكبير** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **التثبيت العائم + وضع الشبح لتمرير النقرات** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **استوديو التجميل بنقرة واحدة (6 خلفيات)** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **تسجيل الشاشة بالتكبير التلقائي المتتبّع للنقرات** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR دون اتصال + استخراج الجداول إلى CSV/Excel** | ✅ | OCR فقط | ❌ | ❌ | عبر إضافة |
| **ترجمة الصور في موضعها + محادثة رؤية الذكاء الاصطناعي** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **واجهة حيّة بـ 10 لغات (بما فيها العربية RTL)** | ✅ | الإنجليزية | الإنجليزية | متعدد اللغات | متعدد اللغات |

---

## معرض المزايا الكامل

<table dir="rtl">
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="واجهة الالتقاط الذكي وأدوات التعليق وعدسة التكبير 8×" />
      <sub><b>1. الالتقاط الدقيق و11 أداة تعليق توضيحي (<code dir="ltr">⌥A</code> / <code dir="ltr">Alt+A</code>)</b><br />محاذاة ذكية للنوافذ وعناصر الواجهة، وعدسة تكبير 8× مع نسخ لون HEX، وأسهم، وأرقام الخطوات ①②، وقلم التمييز، والتمويه، والملصقات</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="استوديو التجميل بنقرة واحدة" />
      <sub><b>2. استوديو التجميل بنقرة واحدة (<code dir="ltr">U</code>)</b><br />6 خلفيات استوديو، والتحكم بالحواشي، واستدارة الزوايا، والظل المنسدل، و5 نسب أبعاد جاهزة</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="استوديو التسجيل بالتكبير التلقائي (المظهر الفاتح)" />
      <sub><b>3. استوديو التسجيل بالتكبير التلقائي — المظهر الفاتح (<code dir="ltr">⌥⇧R</code> / <code dir="ltr">Alt+Shift+R</code>)</b><br />تكبير تلقائي يتبع تجمّعات النقرات، وتنعيم حركة المؤشر، وتموّجات النقر، ومخطط ترجمة SRT، وتعليق صوتي اختياري عبر TTS</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-dark.png" alt="استوديو التسجيل بالتكبير التلقائي (المظهر الداكن)" />
      <sub><b>4. استوديو التسجيل بالتكبير التلقائي — أوبسيديان داكن</b><br />مظهر داكن متكيّف مع إعادة تصيير دون فقدان للجودة للخلفية والتكبير</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="التعرّف الضوئي على النصوص OCR دون اتصال وقراءة رموز QR" />
      <sub><b>5. التعرّف الضوئي على النصوص (OCR) دون اتصال وماسح QR/الباركود (<code dir="ltr">O</code>)</b><br />استخراج فوري للنصوص متعددة اللغات واكتشاف روابط رموز QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="الاستخراج الذكي للجداول" />
      <sub><b>6. الاستخراج الذكي للجداول (<code dir="ltr">E</code>)</b><br />إعادة بناء الجداول من لقطات الشاشة ونسخها بصيغة TSV أو Markdown أو تصديرها كملف Excel CSV</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-translate.png" alt="ترجمة الصور" />
      <sub><b>7. ترجمة الصور في موضعها وبصيغة ثنائية اللغة (<code dir="ltr">L</code>)</b><br />ترجمة لقطات الشاشة عبر 10 لغات بوضع سريع دون مفتاح API أو عبر رؤية الذكاء الاصطناعي</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-ai-vision.png" alt="محادثة رؤية الذكاء الاصطناعي متعددة الوسائط" />
      <sub><b>8. محادثة رؤية الذكاء الاصطناعي متعددة الوسائط (<code dir="ltr">A</code>)</b><br />أسئلة وأجوبة متدفّقة مع مسار الاستدلال — DeepSeek وGemini وOpenAI وOpenRouter وOllama</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/settings-light.png" />
        <img src="../assets/settings-light.png" alt="إعدادات macOS ومبدّل اللغات العشر" />
      </picture>
      <sub><b>9. إعدادات macOS ومبدّل الـ 10 لغات الفوري</b><br />يبدأ باللغة الإنجليزية افتراضيًا · يتبدّل فوريًا دون إعادة تشغيل (بما في ذلك العربية بتخطيط RTL)</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="نسخة Windows الأصلية المبنية على WPF" />
      </picture>
      <sub><b>10. نسخة Windows 10/11 الأصلية (.NET 8 WPF)</b><br />دون أي Electron · علبة النظام، واختصارات عامة، وتكافؤ كامل عبر اللغات العشر</sub>
    </td>
  </tr>
</table>

---

## القدرات الأساسية

### واجهة أصلية بـ 10 لغات (الإنجليزية افتراضيًا)
- ينطلق التطبيق باللغة **الإنجليزية** افتراضيًا، ويمكن تبديل اللغة فوريًا دون إعادة تشغيل عبر **الإعدادات ← عام ← لغة الواجهة** أو عبر **شريط القوائم / علبة النظام ← اللغة**.
- تكافؤ كامل ومُدمج عبر **10 لغات**:
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(بتخطيط كامل من اليمين إلى اليسار RTL)*

### الالتقاط الدقيق، والتعليقات التوضيحية، والمثبّتات العائمة
- **المحاذاة الذكية (<code dir="ltr">Tab</code>)**: تكتشف النوافذ وعناصر واجهة تسهيلات الاستخدام في macOS تلقائيًا؛ وتدعم التحديد المستطيل/الدائري (<code dir="ltr">X</code>)، وإعادة استخدام آخر منطقة (<code dir="ltr">Q</code>)، والمؤقّت المتأخر <code dir="ltr">3s</code> / <code dir="ltr">5s</code>، والتقاط التمرير الطويل (<code dir="ltr">W</code> على macOS)، وعدسة البكسل 8× مع نسخ رمز اللون HEX (<code dir="ltr">C</code>).
- **11 أداة تعليق توضيحي**: التحديد (<code dir="ltr">D</code>)، والمستطيل (<code dir="ltr">R</code>)، والشكل البيضاوي (<code dir="ltr">C</code>)، والسهم (<code dir="ltr">V</code>)، والفرشاة (<code dir="ltr">B</code>)، وقلم التمييز (<code dir="ltr">H</code>)، وأرقام الخطوات (<code dir="ltr">N</code>)، والنص (<code dir="ltr">T</code>)، وأكثر من 170 رمزًا تعبيريًا وملصقًا مخصصًا (<code dir="ltr">K</code>)، وفسيفساء البكسل (<code dir="ltr">M</code>)، والتمويه (<code dir="ltr">F</code>)، والتراجع (<code dir="ltr">⌘Z</code> / <code dir="ltr">Ctrl+Z</code>).
- **استوديو المثبّتات العائمة (<code dir="ltr">P</code>)**: لقطات مثبّتة دائمًا في المقدمة مع التكبير بعجلة التمرير، وتعديل الشفافية عبر <code dir="ltr">Option/Alt + Scroll</code>، والإرساء على حافة الشاشة (<code dir="ltr">M</code>)، ووضع الشبح لتمرير النقرات (<code dir="ltr">X</code> / الإنهاء العام عبر <code dir="ltr">⌥⇧X</code> أو <code dir="ltr">Alt+Shift+X</code>).

### تسجيل الشاشة بالتكبير التلقائي (<code dir="ltr">⌥⇧R</code> / <code dir="ltr">Alt+Shift+R</code>) ومسجّل GIF (<code dir="ltr">I</code>)
- **التكبير التلقائي المتتبّع للنقرات**: تجميع سلس للنقرات، وتنعيم حركة المؤشر بمنحنيات Catmull-Rom، وتموّجات النقر، وتقييد ذكي للإطار دون أي حواف سوداء، وخلفيات استوديو، وإعادة تصيير حيّة بعد انتهاء التسجيل.
- **تعليق صوتي اختياري عبر خادم HTTP TTS مخصص**: اربط أي خادم HTTP TTS مستضاف ذاتيًا لتوليد تعليق صوتي مع ملفات ترجمة <code dir="ltr">.srt</code> بترميز UTF-8 وخفض تلقائي لصوت الخلفية بمقدار <code dir="ltr">-18 dB</code> ([<code dir="ltr">docs/TTS_SERVER_API.md</code>](../TTS_SERVER_API.md)).

### الرؤية دون اتصال، والترجمة، ومحادثة الذكاء الاصطناعي، والأرشفة السحابية
- **التعرّف الضوئي على النصوص OCR دون اتصال (<code dir="ltr">O</code>) والاستخراج الذكي للجداول (<code dir="ltr">E</code>)**: استخراج النصوص ورموز QR والجداول المنظّمة بصيغ TSV وCSV وMarkdown.
- **ترجمة الصور (<code dir="ltr">L</code>) ومحادثة رؤية الذكاء الاصطناعي (<code dir="ltr">A</code>)**: ترجمة مجانية سريعة إلى جانب إعدادات مسبقة مدمجة لـ **DeepSeek** و**Google Gemini** و**OpenAI** و**OpenRouter** و**Ollama المحلي دون اتصال**.
- **سجل قابل للبحث والمزامنة مع Google Drive (<code dir="ltr">G</code>)**: سجل لقطات محلي مفهرس بتقنية OCR وأرشفة شهرية تلقائية عبر Google Drive for Desktop ضمن المجلد <code dir="ltr">LucidShot Captures/YYYY-MM/</code>.

---

## التنزيل والتثبيت

### نظام macOS (macOS 14+ بمعالجات Apple Silicon)

1. نزّل الملف **<code dir="ltr">LucidShot-&lt;version&gt;.dmg</code>** من [**إصدارات GitHub**](https://github.com/congxiao9399/LucidShot/releases/latest).
2. اسحب تطبيق **<code dir="ltr">LucidShot.app</code>** إلى مجلد **التطبيقات** (<code dir="ltr">Applications</code>).
3. نظرًا لأن إصدارات المجتمع مفتوحة المصدر تستخدم توقيعًا محليًا (ad-hoc) دون شهادة توثيق مدفوعة من Apple، شغّل الأمر التالي مرة واحدة قبل التشغيل الأول:

</div>

<div dir="ltr">

```bash
xattr -cr /Applications/LucidShot.app
```

</div>

<div dir="rtl">

4. شغّل **LucidShot** وامنحه صلاحية **تسجيل الشاشة وصوت النظام** (واختياريًا **تسهيلات الاستخدام**) من **إعدادات النظام ← الخصوصية والأمن**.

### نظام Windows (Windows 10/11 x64)

- **المثبّت (موصى به)**: نزّل **<code dir="ltr">LucidShot-&lt;version&gt;-win-x64-Setup.exe</code>** من [**إصدارات GitHub**](https://github.com/congxiao9399/LucidShot/releases/latest) وشغّل معالج التثبيت *(لا حاجة لتثبيت بيئة تشغيل .NET منفصلة)*.
- **النسخة المحمولة (Portable)**: نزّل **<code dir="ltr">LucidShot-&lt;version&gt;-win-x64-portable.zip</code>** وفك ضغطه في أي مكان ثم شغّل **<code dir="ltr">LucidShot.exe</code>**.
- **اختياري: FFmpeg (لتصدير MP4 وGIF)** و**Tesseract (للتعرّف على النصوص OCR دون اتصال)**:

</div>

<div dir="ltr">

```powershell
winget install Gyan.FFmpeg
```

</div>

<div dir="rtl">

### البناء من الشيفرة المصدرية

<details>
<summary><b>بناء نسخة macOS من الشيفرة المصدرية (Swift 5.10+)</b></summary>

<div dir="ltr">

```bash
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
bash scripts/build_app.sh --install   # or --dmg
swift test
```

</div>

</details>

<details>
<summary><b>بناء نسخة Windows من الشيفرة المصدرية (.NET 8 SDK)</b></summary>

<div dir="ltr">

```powershell
git clone https://github.com/congxiao9399/LucidShot.git
cd LucidShot
dotnet test windows/tests/LucidShot.Core.Tests/LucidShot.Core.Tests.csproj -c Release
dotnet publish windows/src/LucidShot.Windows/LucidShot.Windows.csproj -c Release -r win-x64 --self-contained true -o windows/publish/win-x64
```

</div>

</details>

---

## اختصارات لوحة المفاتيح

| الإجراء | macOS | Windows |
| ---: | :---: | :---: |
| بدء الالتقاط الذكي | <code dir="ltr">⌥ A</code> | <code dir="ltr">Alt + A</code> |
| تسجيل الشاشة بالتكبير التلقائي | <code dir="ltr">⌥ ⇧ R</code> | <code dir="ltr">Alt + Shift + R</code> |
| إنهاء وضع تمرير النقرات للمثبّتات | <code dir="ltr">⌥ ⇧ X</code> | <code dir="ltr">Alt + Shift + X</code> |
| التبديل بين محاذاة النافذة والتحديد الحر | <code dir="ltr">Tab</code> | <code dir="ltr">Tab</code> |
| إعادة استخدام آخر منطقة / نسخ لون HEX *(قبل التثبيت)* | <code dir="ltr">Q</code> / <code dir="ltr">C</code> | <code dir="ltr">Q</code> / <code dir="ltr">C</code> |
| التثبيت / التجميل / تسجيل GIF / تسجيل MP4 | <code dir="ltr">P</code> / <code dir="ltr">U</code> / <code dir="ltr">I</code> / <code dir="ltr">Y</code> | <code dir="ltr">P</code> / <code dir="ltr">U</code> / <code dir="ltr">I</code> / <code dir="ltr">Y</code> |
| OCR / استخراج جدول / ترجمة / محادثة رؤية الذكاء الاصطناعي | <code dir="ltr">O</code> / <code dir="ltr">E</code> / <code dir="ltr">L</code> / <code dir="ltr">A</code> | <code dir="ltr">O</code> / <code dir="ltr">L</code> / <code dir="ltr">A</code> |
| الحفظ في Drive / الحفظ محليًا / النسخ إلى الحافظة | <code dir="ltr">G</code> / <code dir="ltr">S</code> / <code dir="ltr">↩</code> | <code dir="ltr">G</code> / <code dir="ltr">S</code> / <code dir="ltr">Enter</code> |

---

## البيانات والخصوصية

- تُخزَّن جميع لقطات الشاشة وفهارس السجل والتسجيلات وبيانات اعتماد API **محليًا بنسبة 100%** (<code dir="ltr">~/Library/Application Support/LucidShot/</code> على macOS، و<code dir="ltr">%APPDATA%\LucidShot\</code> على Windows).
- لا يتطلب الالتقاط دون اتصال، وإضافة التعليقات التوضيحية، والتجميل، والتثبيت العائم، وتسجيل GIF/MP4، والتعرّف على النصوص OCR دون اتصال **أي اتصال بالإنترنت إطلاقًا**.
- لا تُجرى اتصالات الشبكة **إلّا** عند تشغيل محادثة رؤية الذكاء الاصطناعي، أو الترجمة عبر الإنترنت، أو نقطة نهاية TTS اختيارية مستضافة ذاتيًا بشكل صريح من قِبلك.

---

## الدعم والمساهمة

إذا وفّر لك LucidShot الوقت أو أغناك عن أدوات مدفوعة في سير عملك، نرجو منك منحه ⭐ **نجمة (Star)** على GitHub ومشاركته مع أصدقائك!

- 💬 الأسئلة والأفكار: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 الإبلاغ عن الأخطاء وطلبات المزايا: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 دليل المساهمة: [<code dir="ltr">CONTRIBUTING.md</code>](../../CONTRIBUTING.md)

## الترخيص

صادر بموجب [رخصة MIT](../../LICENSE).

</div>
---

## أبرز مستجدات الإصدار v1.2.0

- **الإخفاء التلقائي الذكي للبيانات الحساسة (`Z` · محلي 100% دون اتصال)**: يكتشف ويُخفي تلقائيًا مفاتيح API (`sk-`, `ghp_`, `AIza`, `AKIA`) ورموز JWT وعناوين البريد وأرقام الهواتف وعناوين IP وبطاقات الدفع بالفسيفساء أو التمويه أو الشريط المصمت على macOS و Windows.
- **حزمة macOS الشاملة (Apple Silicon & Intel) ومستودع Homebrew الرسمي**:
  ```bash
  brew install --cask congxiao9399/tap/lucidshot
  ```
- **قص الفيديو وسرعة التشغيل والإطارات المفتاحية للتكبير**: قص البداية والنهاية، تعديل السرعة (`0.75×`–`2.0×`) وإضافة نقاط تكبير يدوية داخل استوديو التسجيل.
- **محرك OCR مدمج في Windows دون تبعيات وحزمة Lite (~7 MB)**: استخدام `Windows.Media.Ocr` المدمج في Windows 10/11 مع استخراج الجداول (`E`)، النص (`T`)، التمويه (`F`)، التحديد الدائري (`X`)، الالتقاط بالتمرير (`W`)، تسجيل اختصارات مخصصة، شريط عنوان داكن في Windows 11 وملف `win-x64-lite.zip`.
- **أتمتة سطر الأوامر CLI على macOS وفحص التحديثات المدمج**: دعم أوامر `LucidShot capture --redact --output shot.png` و`LucidShot redact in.png out.png`.
