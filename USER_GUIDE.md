# WELL GUARDIAN — User guide

WELL GUARDIAN takes you through preparing a drilled well for controlled production and securing it during a surface emergency. Oily introduces each challenge. Aqua and Sandy represent the water and formation sand that can enter the well.

## Start the game

- **Windows build.** Extract the distribution ZIP to a folder, then open `WELL-GUARDIAN.exe`.
- **Godot source.** Extract the source ZIP, open Godot 4.7.2, and import the folder's `project.godot` file. Press **F5** to run.
- Choose **العربية** on the main menu to switch to Arabic. Choose **English** to switch back. The language and presentation preferences apply immediately.

## Choose a mode

| Mode | What you do |
| --- | --- |
| **Exhibition Mode** | Follow the guide, choose how to complete each stage, and watch the well respond. The camera frames the relevant equipment. Successful stages advance after their demonstrations. |
| **Engineering Mode** | Make the same completion decisions, inspect equipment, and compare the model's response as you change parameters. Use **Model** in the telemetry panel for pressure, water rise, flow and model inputs. |

Choose **Hint** if you want help at a decision. A wrong choice changes the well response and can reduce the score. Read the feedback, adjust your choice or inputs, and try again.

In the perforation challenge, move the interval marker vertically and watch its position relative to the oil-bearing band and the oil–water contact before testing. In the water-coning challenge, adjust **Drawdown** and watch how it affects the rise of water and the estimated test rates. At first production, watch the flow reach the surface before moving into the emergency scenario.

At the end, review the rank, scores, and achievements. **Inspect Completed Well** opens the completed well for a closer look. **Engineering Report** summarizes the run, including the production and shutdown outcomes. **Play Again** starts a fresh run.

## Controls

| Action | Control |
| --- | --- |
| Move between interface controls | **Tab** or **Shift+Tab** |
| Activate a focused button or adjust a focused slider | **Enter** for a button, arrow keys for a slider |
| Open or close the pause menu during a mission | **Esc** or the on-screen pause control |
| Toggle fullscreen | **F11** or **Fullscreen** in Settings |
| Look around in Engineering Mode or completed-well inspection | Left-drag to orbit, right-drag to pan, or scroll to zoom over the well |
| Use the interface on a touch display | Tap buttons, drag sliders, and swipe scrollable panels |

**Settings** includes language, subtitles, reduced motion, fullscreen, graphics preset, dynamic shadows, and separate volume levels for master audio, music, voice, and sound effects. The attract-screen timeout controls when the idle presentation starts on the main menu. Interact to return to the menu.

## Inspect the equipment encyclopedia

Open **Equipment Encyclopedia** from the main menu, or **Encyclopedia** from an Engineering Mode challenge. Pick a component from the list. **Beginner** shows its purpose, operating principle and failure consequences. **Engineering** adds more detail.

- Drag the 3D model with a mouse or finger to rotate it. Scroll the mouse wheel to zoom.
- Use **←**, **→**, **−**, and **+** to rotate or zoom with buttons. When the model has keyboard focus, the arrow keys rotate it and **+** and **−** zoom.
- Toggle **Cutaway** to switch between the exterior and the cross-section. Choose **Replay** to repeat the demonstration.
- Choose **Back** or press **Esc** to return to the menu or the active challenge.

## Exhibition setup

Use **Exhibition Mode** for a guided session. For a kiosk, set fullscreen, the desired language and volume, and an attract-screen timeout in **Settings**. Keep subtitles on if the venue is noisy or the audio is muted. To add an institution, supervisor, team, or approved logo, edit `resources/branding.cfg` in the source project. Use a logo file imported into the project and enter its `res://` path.

[Source and build instructions](README.md) · [Engineering model and units](ENGINEERING_MODEL.md)

---

# حارس البئر — دليل المستخدم

تعرّفك اللعبة على تجهيز بئر محفورة للإنتاج المتحكَّم به، ثم تأمينها عند حدوث طارئ سطحي. يقدّم أويلي التحديات، وتمثّل أكوا وساندي مياه التكوين ورماله.

## بدء اللعب

- **إصدار ويندوز.** فك ضغط حزمة التوزيع في مجلد واحد، ثم شغّل ملف `WELL-GUARDIAN.exe`.
- **مشروع Godot.** فك ضغط ملفات المصدر واستورد ملف `project.godot` في Godot 4.7.2. اضغط **F5** للتشغيل.
- اختر **العربية** من القائمة الرئيسية لتبديل اللغة فورًا. للعودة، اختر **English**.

## أنماط اللعب

- **نمط المعرض.** اتبع الإرشادات واختر الإجراء المناسب في كل مرحلة وشاهد استجابة البئر. تركّز الكاميرا تلقائيًا على موضع التحدي، وتنتقل الجولة بعد عرض نتيجة الاختيار الصحيح.
- **نمط الهندسة.** اتخذ قرارات الإكمال وافحص المعدات وقارن استجابة النموذج عند تغيير المعلمات. افتح تبويب **النموذج** لقراءة الضغط وارتفاع الماء ومعدلات التدفق.

اضغط **تلميح** للحصول على مساعدة. عند حدوث خطأ، راجع تفسير النتيجة واضبط المعلمات أو غيّر القرار ثم أعد المحاولة. في تحدّي التثقيب، حرّك مؤشر النطاق رأسيًا وراقب موقعه بالنسبة إلى المكمن النفطي وتماس النفط والماء. وفي تحدّي المخروط المائي، جرّب تغيير فرق الضغط وراقب ارتفاع الماء ومعدلات الاختبار. بعد بدء الإنتاج، تابع جريان الموائع حتى السطح قبل الانتقال إلى تحدّي الإيقاف الطارئ.

في نهاية المهمة تظهر الرتبة والدرجات والإنجازات. اختر **افحص البئر المكتملة** لاستكشاف البئر أو **التقرير الهندسي** لمراجعة نتيجة جولتك. اختر **العب مجددًا** لبدء جولة جديدة.

## التحكّم والموسوعة

- استخدم **Tab** و**Shift+Tab** للتنقّل بين عناصر الواجهة. اضغط **Enter** لتفعيل الزر، أو استخدم الأسهم لضبط المنزلق المحدد.
- اضغط **Esc** لإيقاف المهمة مؤقتًا أو استئنافها، و**F11** للتبديل بين عرض النافذة وملء الشاشة.
- في نمط الهندسة وفحص البئر المكتملة، اسحب بزر الفأرة الأيسر لتدوير المنظور، وبالأيمن لتحريكه، واستخدم العجلة للتقريب والإبعاد.
- افتح **موسوعة المعدات** واختر قطعة من القائمة. تعرض صفحة **مبسّط** وظيفتها وآلية عملها وأثر العطل. وتضيف صفحة **هندسي** الشرح الفني.
- دوّر نموذج القطعة بالسحب بالفأرة أو اللمس، وكبّره بالعجلة أو بزر **+** وصغّره بزر **−**. استخدم زري الأسهم، أو مفاتيح الأسهم عندما يكون النموذج محددًا بلوحة المفاتيح.
- استخدم زر **مقطع داخلي** للتبديل بين المنظر الخارجي والمقطع، وزر **إعادة العرض** لمشاهدة العرض مجددًا. اختر **رجوع** أو اضغط **Esc** للعودة.

تضم **الإعدادات** اللغة والترجمة النصية وتقليل الحركة وملء الشاشة وجودة الرسومات والظلال ومستويات الصوت. يمكن ضبط مهلة شاشة العرض عند ترك القائمة دون تفاعل. لإضافة بيانات الجهة التعليمية أو فريق العمل أو شعار معتمد، عدّل ملف `resources/branding.cfg` في مشروع المصدر.

[تعليمات المصدر والتشغيل](README.md) · [النموذج الهندسي ووحداته](ENGINEERING_MODEL.md)
