<div align="center">

<img src="../assets/app-icon.png" width="92" height="92" alt="أيقونة تطبيق LucidShot" />

# LucidShot

<div dir="rtl">

**استبدل باقة CleanShot X + Screen Studio + Snipaste + OCR بتكلفة تتجاوز 130 دولارًا سنويًا باستوديو أصلي واحد بحجم <span dir="ltr">~15 MB</span> ومفتوح المصدر برخصة MIT.**
*بلغة Swift الخالصة (macOS Universal) وتقنية .NET 8 WPF الأصلية (Windows 10/11) — دون أي Electron، مع الإخفاء التلقائي للبيانات الحساسة (PII) دون اتصال (<code dir="ltr">Z</code>)، والتسجيل بالتكبير التلقائي وتصدير GIF بنقرة واحدة، و10 لغات حيّة.*

</div>

[![GitHub Stars](https://img.shields.io/github/stars/congxiao9399/LucidShot?style=social)](https://github.com/congxiao9399/LucidShot/stargazers)
[![Downloads](https://img.shields.io/github/downloads/congxiao9399/LucidShot/total?color=2563EB&label=Downloads)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Release](https://img.shields.io/github/v/release/congxiao9399/LucidShot?color=22C55E&label=Download)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B_Universal-0071E3?logo=apple&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11_Native-0078D6?logo=windows&logoColor=white)](https://github.com/congxiao9399/LucidShot/releases/latest)
[![macOS CI](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/ci.yml)
[![Windows CI](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/congxiao9399/LucidShot/actions/workflows/windows-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](../../LICENSE)

🌐 [English](../../README.md) · [简体中文](../../README_CN.md) · [繁體中文](README_zh-TW.md) · [日本語](README_ja.md) · [한국어](README_ko.md) · [Español](README_es.md) · [Français](README_fr.md) · [Italiano](README_it.md) · [Deutsch](README_de.md) · **العربية**

<div dir="rtl">

🔗 [**الموقع الرسمي**](https://congxiao9399.github.io/LucidShot/) · [**تنزيل نسختي macOS وWindows**](https://github.com/congxiao9399/LucidShot/releases/latest) · [**مشاهدة العرض الكامل بدقة Full HD (MP4)**](../assets/lucidshot-showcase.mp4) · [**التصويت على خارطة الطريق 🗺️**](https://github.com/congxiao9399/LucidShot/issues/1)

</div>

<br />

<img src="../assets/lucidshot-showcase.gif" alt="جولة شاملة في مزايا LucidShot — الالتقاط، والإخفاء التلقائي للبيانات الحساسة، والتجميل، والتسجيل بالتكبير التلقائي، وOCR، واستخراج الجداول، والترجمة، ورؤية الذكاء الاصطناعي، و10 لغات" width="880" />

<div dir="rtl">

*جولة شاملة على المزايا: الالتقاط الذكي والتعليقات التوضيحية المتجهية ← الإخفاء التلقائي الذكي للبيانات الحساسة (PII) دون اتصال (<code dir="ltr">Z</code>) ← التجميل والعلامة المائية ← تسجيل الشاشة بالتكبير التلقائي وتسجيل GIF ← التعرّف الضوئي على النصوص (OCR) والاستخراج الذكي للجداول دون اتصال ← ترجمة الصور ورؤية الذكاء الاصطناعي ← مبدّل حيّ بين 10 لغات (macOS وWindows).*

</div>

</div>

<div dir="rtl">

> **⚡ التثبيت خلال 10 ثوانٍ:**
> - **نظام macOS (عبر Homebrew — يزيل قفل Gatekeeper تلقائيًا ويربط أداة سطر الأوامر العامة <code dir="ltr">lucidshot</code>):** <code dir="ltr">brew install --cask congxiao9399/tap/lucidshot</code>
> - **نظام Windows 10/11 وملف DMG المباشر:** نزّل <code dir="ltr">Setup.exe</code> أو <code dir="ltr">~7 MB Lite ZIP</code> أو <code dir="ltr">Portable ZIP</code> أو <code dir="ltr">Universal .dmg</code> من [**إصدارات GitHub**](https://github.com/congxiao9399/LucidShot/releases/latest)
> - ⭐ **هل أعجبك LucidShot؟** امنحه **نجمة (Star)** في الأعلى — فهذا يساعد المطورين الآخرين على اكتشاف أداة أصلية مجانية دون أي Electron!

---

## لماذا LucidShot؟

تفرض معظم أدوات التقاط الشاشة مقايضةً مؤلمة: إمّا دفع أكثر من 80 دولارًا سنويًا عبر تطبيقات منفصلة (CleanShot X + Screen Studio + Snipaste + أداة OCR)، أو القبول بتطبيقات Electron متضخمة تستهلك أكثر من 400 ميغابايت من الذاكرة العشوائية.

**LucidShot** مجاني بالكامل 100%، ومفتوح المصدر برخصة MIT، ومبني أصليًا لكلتا منصتَي سطح المكتب:
- **نظام macOS (<code dir="ltr">Swift + AppKit + SwiftUI + ScreenCaptureKit + Apple Vision</code>)**: حزمة شاملة Universal Binary (<code dir="ltr">arm64</code> + <code dir="ltr">x86_64</code>)، مع عملية فرعية مؤقتة <code dir="ltr">VisionWorker</code> تستعيد ذاكرة تعلّم الآلة والرسوميات (ML/GPU) فور انتهاء المعالجة — ليحافظ التطبيق في وضع الخمول على استهلاك يقارب **<span dir="ltr">~15 MB</span> من الذاكرة العشوائية**، إلى جانب مستودع Homebrew Tap الرسمي وأداة <code dir="ltr">lucidshot</code> CLI العامة.
- **نظام Windows (<code dir="ltr">C# + .NET 8 WPF + Win32/DWM + WinRT OCR</code>)**: دون أي عبء من Electron، مع دقة التقاط أصلية للشاشات متعددة مقاييس DPI (<code dir="ltr">125%–250%</code>)، ومحرك OCR مدمج دون اتصال، ومشغّل فيديو مضمّن، وأوامر فرعية لسطر الأوامر CLI، ونسخة محمولة <code dir="ltr">.zip</code>، ونسخة Lite ZIP بحجم <span dir="ltr">~7 MB</span>، ومثبّت <code dir="ltr">Setup.exe</code>.

### مقارنة LucidShot مع البدائل

| الميزة | **LucidShot** | CleanShot X | Screen Studio | Snipaste | ShareX |
| ---: | :---: | :---: | :---: | :---: | :---: |
| **نظام التشغيل** | **macOS Universal وWin** | macOS فقط | macOS فقط | macOS وWin | Windows فقط |
| **السعر والترخيص** | **مجاني · MIT مفتوح المصدر** | مدفوع | مدفوع | مجاني/مدفوع | مجاني · GPL |
| **الإخفاء التلقائي للبيانات الحساسة دون اتصال (<code dir="ltr">Z</code>) + Regex** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **المحاذاة الذكية + 11 أداة متجهية + عدسة التكبير** | ✅ | ✅ | ❌ | ✅ | ✅ |
| **التثبيت العائم + وضع الشبح لتمرير النقرات** | ✅ | ✅ | ❌ | ✅ | ❌ |
| **استوديو التجميل + علامة مائية في الزاوية** | ✅ | ✅ | ❌ | ❌ | ❌ |
| **التسجيل بالتكبير التلقائي + القص والسرعة وGIF** | ✅ | ❌ | ✅ | ❌ | ❌ |
| **OCR مدمج دون اتصال + استخراج الجداول إلى CSV** | ✅ كلا النظامين | OCR فقط | ❌ | ❌ | عبر إضافة |
| **ترجمة الصور في موضعها + محادثة رؤية الذكاء الاصطناعي** | ✅ | ❌ | ❌ | ❌ | ❌ |
| **واجهة حيّة بـ 10 لغات (بما فيها العربية RTL)** | ✅ | الإنجليزية | الإنجليزية | متعدد اللغات | متعدد اللغات |

---

## معرض المزايا الكامل

<table dir="rtl">
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-capture-overlay.png" alt="واجهة الالتقاط الذكي وأدوات التعليق وعدسة التكبير 8×" />
      <sub><b>1. الالتقاط الدقيق والتعليقات المتجهية (<code dir="ltr">⌥A</code> / <code dir="ltr">Alt+A</code>)</b><br />محاذاة ذكية للنوافذ وعناصر الواجهة، وعدسة تكبير 8× مع نسخ لون HEX، وأسهم متجهية معبّأة، وقفل <code dir="ltr">Shift</code>، وأرقام الخطوات ①②، والتمويه</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-pii-redact.png" alt="استوديو الإخفاء التلقائي الذكي للبيانات الحساسة" />
      <sub><b>2. الإخفاء التلقائي الذكي للبيانات الحساسة (<code dir="ltr">Z</code>) — 100% دون اتصال</b><br />اكتشاف تلقائي لمفاتيح API ورموز JWT والبريد الإلكتروني والهواتف وعناوين IP والبطاقات — تبديل لكل عنصر، ومربعات سحب يدوية، وتعبيرات نمطية مخصّصة</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/beautify-studio.png" alt="استوديو التجميل بنقرة واحدة" />
      <sub><b>3. استوديو التجميل والعلامة المائية بنقرة واحدة (<code dir="ltr">U</code>)</b><br />6 خلفيات استوديو، والتحكم بالحواشي، واستدارة الزوايا، والظل، و5 نسب أبعاد جاهزة، وعلامة مائية اختيارية في الزاوية</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/recording-studio-light.png" alt="استوديو التسجيل بالتكبير التلقائي (المظهر الفاتح)" />
      <sub><b>4. استوديو التسجيل بالتكبير التلقائي (<code dir="ltr">⌥⇧R</code> / <code dir="ltr">Alt+Shift+R</code>)</b><br />تكبير تلقائي يتبع تجمّعات النقرات، وقص البداية والنهاية، وسرعة <code dir="ltr">0.75×–2×</code>، وإطارات مفتاحية يدوية، وتصدير GIF بنقرة واحدة، وتعليق صوتي اختياري عبر TTS</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="../assets/showcase-ocr.png" alt="التعرّف الضوئي على النصوص OCR دون اتصال وقراءة رموز QR" />
      <sub><b>5. التعرّف الضوئي المدمج (OCR) دون اتصال وماسح QR (<code dir="ltr">O</code>)</b><br />Apple Vision الأصلي (macOS) وWindows 10/11 OCR — استخراج فوري للنصوص واكتشاف روابط QR</sub>
    </td>
    <td width="50%" align="center">
      <img src="../assets/showcase-table.png" alt="الاستخراج الذكي للجداول" />
      <sub><b>6. الاستخراج الذكي للجداول (<code dir="ltr">E</code>)</b><br />إعادة بناء الجداول من لقطات الشاشة على macOS وWindows — نسخ بصيغة TSV أو Markdown أو التصدير إلى Excel CSV</sub>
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
      <sub><b>9. نسخة macOS Universal ومبدّل الـ 10 لغات</b><br />Apple Silicon وIntel · مستودع Homebrew Tap · أداة <code dir="ltr">lucidshot</code> CLI العامة ومدقّق التحديثات داخل التطبيق</sub>
    </td>
    <td width="50%" align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="../assets/windows-settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="../assets/windows-settings-light.png" />
        <img src="../assets/windows-settings-light.png" alt="نسخة Windows الأصلية المبنية على WPF" />
      </picture>
      <sub><b>10. نسخة Windows 10/11 الأصلية (.NET 8 WPF)</b><br />دون أي Electron · دقة HiDPI، وWinRT OCR، ولوحة التمرير العائمة، ومشغّل مضمّن، وCLI، ونسخة Lite ZIP بحجم <span dir="ltr">~7 MB</span></sub>
    </td>
  </tr>
</table>

---

## القدرات الأساسية

### الإخفاء التلقائي الذكي للبيانات الحساسة (<code dir="ltr">Z</code>) — خصوصية 100% دون اتصال
- يكتشف ويُخفي تلقائيًا **مفاتيح API** (<code dir="ltr">sk-</code>، <code dir="ltr">ghp_</code>، <code dir="ltr">AIza</code>، <code dir="ltr">AKIA</code>، <code dir="ltr">xoxb-</code>)، و**روابط اتصال قواعد البيانات والوسطاء** (<code dir="ltr">postgres://</code>، <code dir="ltr">mysql://</code>، <code dir="ltr">mongodb+srv://</code>، <code dir="ltr">redis://</code>)، و**ترويسات المفاتيح الخاصة PEM**، و**رموز JWT / Bearer**، و**عناوين البريد الإلكتروني**، و**أرقام الهواتف**، و**عناوين IPv4**، و**بطاقات الدفع المصرفية المُتحقَّق منها بخوارزمية Luhn**، و**أرقام الهوية الصينية المكوّنة من 18 رقمًا وأرقام الضمان الاجتماعي الأمريكية (SSN)** مباشرةً على جهازك قبل مشاركة أي لقطة شاشة.
- تحكّم دقيق على كلٍّ من **macOS** و**Windows**: بدّل فوريًا بين **فسيفساء البكسل** و**التمويه الغاوسي** و**شريط الخصوصية المصمت**، وتحكّم في **كل عنصر على حدة** عبر مربعات الاختيار، و**اسحب على المعاينة** لإضافة مربعات إخفاء يدوية (`تراجع عن المربع`)، وأضف **كلمات مفتاحية مخصّصة / تعبيرات نمطية (<code dir="ltr">/regex/</code>)** آمنة ضد هجمات ReDoS (بما في ذلك المحددات الكمّية ذات الفواصل مثل <code dir="ltr">/EMP-\d{2,6}/</code>)، وانقر على **مقارنة بالأصل**.

### واجهة أصلية بـ 10 لغات (الإنجليزية افتراضيًا)
- ينطلق التطبيق باللغة **الإنجليزية** افتراضيًا (متّبعًا مظهر النظام الفاتح أو الداكن)، ويمكن تبديل اللغة فوريًا دون إعادة تشغيل عبر **الإعدادات ← عام ← لغة الواجهة** أو عبر **شريط القوائم / علبة النظام ← اللغة**.
- تكافؤ بنسبة 100% عبر **10 لغات** (711 عبارة نصّية):
  `English` · `简体中文` · `繁體中文` · `日本語` · `한국어` · `Español` · `Français` · `Italiano` · `Deutsch` · `العربية` *(بتخطيط كامل من اليمين إلى اليسار RTL)*

### الالتقاط الدقيق، والتعليقات المتجهية، والعلامة المائية للتجميل، والمثبّتات العائمة
- **المحاذاة الذكية (<code dir="ltr">Tab</code>)**: تكتشف النوافذ وعناصر واجهة تسهيلات الاستخدام في macOS تلقائيًا؛ ودقة كاملة للشاشات ذات مقاييس DPI المختلطة على Windows (<code dir="ltr">125%–250%</code>)؛ وتحديد مستطيل/دائري (<code dir="ltr">X</code>)، وإعادة استخدام آخر منطقة (<code dir="ltr">Q</code>)، ومؤقّت متأخر <code dir="ltr">3s</code> / <code dir="ltr">5s</code>، والتقاط التمرير الطويل (<code dir="ltr">W</code>) مع لوحة **إيقاف ودمج** العائمة (Stop & Stitch HUD)، وعدسة البكسل 8× مع نسخ رمز اللون HEX (<code dir="ltr">C</code>).
- **11 أداة تعليق توضيحي**: التحديد (<code dir="ltr">D</code>)، والمستطيل (<code dir="ltr">R</code> مع <code dir="ltr">Shift</code> للمربع)، والشكل البيضاوي (<code dir="ltr">C</code> مع <code dir="ltr">Shift</code> للدائرة)، والسهم المتجهي المعبّأ (<code dir="ltr">V</code> مع <code dir="ltr">Shift</code> لزاوية 45°)، والفرشاة (<code dir="ltr">B</code>)، وقلم التمييز (<code dir="ltr">H</code>)، وأرقام الخطوات (<code dir="ltr">N</code>)، والنص (<code dir="ltr">T</code>)، وأكثر من 170 رمزًا تعبيريًا وملصقًا مخصصًا (<code dir="ltr">K</code>)، وفسيفساء البكسل (<code dir="ltr">M</code>)، والتمويه الغاوسي (<code dir="ltr">F</code>)، والتراجع (<code dir="ltr">⌘Z</code> / <code dir="ltr">Ctrl+Z</code>).
- **استوديو التجميل (<code dir="ltr">U</code>) والمثبّتات العائمة (<code dir="ltr">P</code>)**: 6 خلفيات استوديو، و5 نسب أبعاد جاهزة، و**علامة مائية اختيارية في الزاوية**، ولقطات مثبّتة دائمًا في المقدمة مع التكبير بعجلة التمرير، وتعديل الشفافية عبر <code dir="ltr">Option/Alt + Scroll</code>، والإرساء على حافة الشاشة (<code dir="ltr">M</code>)، ووضع الشبح لتمرير النقرات (<code dir="ltr">X</code> / الإنهاء العام عبر <code dir="ltr">⌥⇧X</code> أو <code dir="ltr">Alt+Shift+X</code>).

### تسجيل الشاشة بالتكبير التلقائي (<code dir="ltr">⌥⇧R</code> / <code dir="ltr">Alt+Shift+R</code>) وتصدير GIF بالتكبير التلقائي بنقرة واحدة
- **التكبير التلقائي المتتبّع للنقرات + القص والسرعة وGIF**: تجميع سلس للنقرات، وتنعيم حركة المؤشر بمنحنيات Catmull-Rom، وتموّجات النقر، وتقييد ذكي للإطار دون أي حواف سوداء، و**قص البداية والنهاية (Trim In/Out)**، و**سرعة التشغيل (<code dir="ltr">0.75×</code>–<code dir="ltr">2.0×</code>)**، و**إطارات تكبير مفتاحية يدوية**، و**تصدير GIF بالتكبير التلقائي بنقرة واحدة** على macOS، و**مشغّل MP4 مضمّن داخل النافذة** على Windows.
- **تعليق صوتي اختياري عبر خادم HTTP TTS مخصص**: اربط أي خادم HTTP TTS مستضاف ذاتيًا لتوليد تعليق صوتي مع ملفات ترجمة <code dir="ltr">.srt</code> بترميز UTF-8 وخفض تلقائي لصوت الخلفية بمقدار <code dir="ltr">-18 dB</code> ([<code dir="ltr">docs/TTS_SERVER_API.md</code>](../TTS_SERVER_API.md)).

### الرؤية دون اتصال، والترجمة، ومحادثة الذكاء الاصطناعي، وCLI عبر الأنظمة، والأرشفة السحابية
- **التعرّف الضوئي المدمج OCR دون اتصال (<code dir="ltr">O</code>) والاستخراج الذكي للجداول (<code dir="ltr">E</code>)**: محرك Apple Vision على macOS ومحرك **<code dir="ltr">Windows.Media.Ocr</code> المدمج في Windows 10/11** (دون أي اعتماديات خارجية) لاستخراج النصوص ورموز QR والجداول المنظّمة بصيغ TSV وCSV وMarkdown.
- **ترجمة الصور (<code dir="ltr">L</code>) ومحادثة رؤية الذكاء الاصطناعي (<code dir="ltr">A</code>)**: ترجمة مجانية سريعة إلى جانب إعدادات مسبقة مدمجة لـ **DeepSeek** و**Google Gemini** و**OpenAI** و**OpenRouter** و**Ollama المحلي دون اتصال** على كلٍّ من macOS وWindows.
- **أتمتة سطر الأوامر CLI عبر الأنظمة (Raycast / Alfred / PowerShell / Shell)**:

</div>

<div dir="ltr">

```bash
# macOS (global `lucidshot` symlink installed automatically via Homebrew Cask)
lucidshot capture --redact --custom "acme-corp,/EMP-\d{2,6}/" --output shot.png
lucidshot redact secrets.png clean.png --style mosaic --custom "acme-corp,/EMP-\d{2,6}/"
lucidshot ocr screenshot.png --json

# Windows (enable "Add LucidShot to User PATH" in Setup.exe or run LucidShot.exe directly)
LucidShot.exe redact secrets.png clean.png --style blur --custom "acme-corp,/EMP-\d{2,6}/"
LucidShot.exe ocr screenshot.png --json
```

</div>

<div dir="rtl">

- **سجل قابل للبحث والمزامنة مع Google Drive (<code dir="ltr">G</code>)**: سجل لقطات محلي مفهرس بتقنية OCR (مع قائمة فرعية فورية **اللقطات الأخيرة** في شريط القوائم وعلبة النظام في Windows) وأرشفة شهرية تلقائية عبر Google Drive for Desktop ضمن المجلد <code dir="ltr">LucidShot Captures/YYYY-MM/</code>.

---

## التنزيل والتثبيت

### نظام macOS (macOS 14+ Universal — معالجات Apple Silicon وIntel)

- **Homebrew (موصى به — أمر واحد، يزيل الحجر الأمني تلقائيًا ويربط أداة <code dir="ltr">lucidshot</code> CLI العامة):**

</div>

<div dir="ltr">

```bash
brew install --cask congxiao9399/tap/lucidshot
```

</div>

<div dir="rtl">

- **ملف Universal DMG المباشر:**
  1. نزّل الملف **<code dir="ltr">LucidShot-&lt;version&gt;.dmg</code>** من [**إصدارات GitHub**](https://github.com/congxiao9399/LucidShot/releases/latest) واسحب تطبيق **<code dir="ltr">LucidShot.app</code>** إلى مجلد **التطبيقات** (<code dir="ltr">Applications</code>).
  2. شغّل الأمر التالي مرة واحدة قبل التشغيل الأول (إصدار مفتوح المصدر بتوقيع محلي ad-hoc):

</div>

<div dir="ltr">

```bash
xattr -cr /Applications/LucidShot.app
```

</div>

<div dir="rtl">

3. شغّل **LucidShot** وامنحه صلاحية **تسجيل الشاشة وصوت النظام** من **إعدادات النظام ← الخصوصية والأمن**.

### نظام Windows (Windows 10/11 x64)

- **المثبّت (موصى به)**: نزّل **<code dir="ltr">LucidShot-&lt;version&gt;-win-x64-Setup.exe</code>** من [**إصدارات GitHub**](https://github.com/congxiao9399/LucidShot/releases/latest) *(مستقل بذاته دون الحاجة إلى تثبيت بيئة تشغيل)*.
- **النسخة المحمولة (Portable)**: نزّل **<code dir="ltr">LucidShot-&lt;version&gt;-win-x64-portable.zip</code>** وفك ضغطه في أي مكان ثم شغّل **<code dir="ltr">LucidShot.exe</code>**.
- **نسخة Lite ZIP فائقة الخفة (<span dir="ltr">~7 MB</span>)**: نزّل **<code dir="ltr">LucidShot-&lt;version&gt;-win-x64-lite.zip</code>** إذا كانت بيئة التشغيل .NET 8 Desktop Runtime مثبّتة لديك مسبقًا.
- **اختياري: FFmpeg (لتصدير MP4 وGIF)**:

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
| التثبيت / التجميل / إخفاء PII / GIF / MP4 | <code dir="ltr">P</code> / <code dir="ltr">U</code> / <code dir="ltr">Z</code> / <code dir="ltr">I</code> / <code dir="ltr">Y</code> | <code dir="ltr">P</code> / <code dir="ltr">U</code> / <code dir="ltr">Z</code> / <code dir="ltr">I</code> / <code dir="ltr">Y</code> |
| OCR / استخراج جدول / ترجمة / محادثة رؤية الذكاء الاصطناعي | <code dir="ltr">O</code> / <code dir="ltr">E</code> / <code dir="ltr">L</code> / <code dir="ltr">A</code> | <code dir="ltr">O</code> / <code dir="ltr">E</code> / <code dir="ltr">L</code> / <code dir="ltr">A</code> |
| الحفظ في Drive / الحفظ محليًا / النسخ إلى الحافظة | <code dir="ltr">G</code> / <code dir="ltr">S</code> / <code dir="ltr">↩</code> | <code dir="ltr">G</code> / <code dir="ltr">S</code> / <code dir="ltr">Enter</code> |

---

## البيانات والخصوصية

- تُخزَّن جميع لقطات الشاشة وفهارس السجل والتسجيلات وبيانات اعتماد API **محليًا بنسبة 100%** (<code dir="ltr">~/Library/Application Support/LucidShot/</code> على macOS، و<code dir="ltr">%APPDATA%\LucidShot\</code> على Windows).
- تُشفَّر مفاتيح API في ملف <code dir="ltr">credentials.json</code> أثناء التخزين باستخدام **تشفير AES-256-GCM المرتبط بالجهاز (<code dir="ltr">0600</code>)** على macOS و**Windows DPAPI (<code dir="ltr">CurrentUser</code>)** على Windows، وتُرسَل دائمًا عبر ترويسات HTTP فقط (وليس أبدًا ضمن سلاسل استعلام URL).
- لا يتطلب الالتقاط دون اتصال، والتعليقات التوضيحية، والإخفاء التلقائي للبيانات الحساسة (PII)، والتجميل، والتثبيت العائم، وتسجيل GIF/MP4، والتعرّف على النصوص OCR دون اتصال **أي اتصال بالإنترنت إطلاقًا**.
- لا تُجرى اتصالات الشبكة **إلّا** عند تشغيل محادثة رؤية الذكاء الاصطناعي، أو الترجمة عبر الإنترنت، أو نقطة نهاية TTS اختيارية مستضافة ذاتيًا بشكل صريح من قِبلك.

---

## الدعم والمجتمع وتاريخ النجوم

إذا وفّر لك **LucidShot** الوقت أو أغناك عن أدوات مدفوعة في سير عملك، نرجو منك منحه ⭐ **نجمة (Star)** على GitHub ومشاركته مع أصدقائك المطورين!

<p align="right" dir="ltr">
  <a href="https://twitter.com/intent/tweet?text=LucidShot%20%E2%80%94%20Free%20MIT%20open-source%20native%20alternative%20to%20CleanShot%20X%20%2B%20Screen%20Studio%20%2B%20Snipaste%20for%20macOS%20(%7E15MB%20Swift)%20%26%20Windows%20(.NET%208)%20with%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recording!&url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot"><img src="https://img.shields.io/badge/Share%20on-X%20%2F%20Twitter-000000?style=for-the-badge&logo=x&logoColor=white" alt="مشاركة على X" /></a>
  <a href="https://www.reddit.com/submit?url=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&title=LucidShot%20%E2%80%94%20Free%20open-source%20native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20screen%20recorder"><img src="https://img.shields.io/badge/Share%20on-Reddit-FF4500?style=for-the-badge&logo=reddit&logoColor=white" alt="مشاركة على Reddit" /></a>
  <a href="https://news.ycombinator.com/submitlink?u=https%3A%2F%2Fgithub.com%2Fcongxiao9399%2FLucidShot&t=Show%20HN%3A%20LucidShot%20%E2%80%93%20Native%20macOS%20%26%20Windows%20screenshot%2C%20offline%20PII%20auto-redact%20%26%20auto-zoom%20recorder"><img src="https://img.shields.io/badge/Discuss%20on-Hacker%20News-FF6600?style=for-the-badge&logo=ycombinator&logoColor=white" alt="مشاركة على Hacker News" /></a>
</p>

- 🗺️ خارطة الطريق العامة والتصويت على المزايا: [GitHub Discussions](https://github.com/congxiao9399/LucidShot/discussions)
- 🐛 الإبلاغ عن الأخطاء وطلبات المزايا: [GitHub Issues](https://github.com/congxiao9399/LucidShot/issues)
- 🤝 دليل المساهمة: [<code dir="ltr">CONTRIBUTING.md</code>](../../CONTRIBUTING.md)

<details>
<summary><b>📈 تاريخ النجوم (Star History)</b></summary>
<br />
<div dir="ltr">
<a href="https://star-history.com/#congxiao9399/LucidShot&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" />
    <img alt="مخطط تاريخ نجوم LucidShot" src="https://api.star-history.com/svg?repos=congxiao9399/LucidShot&type=Date" width="680" />
  </picture>
</a>
</div>
</details>

## الترخيص

صادر بموجب [رخصة MIT](../../LICENSE).

</div>
