extends RefCounted
class_name Stages
## Bilingual mission content. Both modes dispatch these same option indices to WellState.

const CAMERAS := [
	"surface", "wellbore", "casing", "perforation", "water", "sand",
	"packer", "valve", "first_oil", "emergency", "full_well"
]
const CUES := [
	"intro", "rock", "cement", "perforation", "water", "sand",
	"packer", "hydraulic", "oil", "alarm", "celebrate"
]
const ACTIONS := ["", "", "", "interval", "drawdown", "", "", "", "", "", ""]

const ENGLISH := [
	{
		"title": "The mission begins", "label": "Mission briefing",
		"intro": "The drilling rig has done its job. Your mission is to bring oil to the surface safely.",
		"dialogue": "Hey, engineer! I’m Oily. Can you help me reach the surface safely?",
		"technical": "Scenario: an unstable cased-hole design with oil over water and no gas cap. Think of the well as an artery with support, a flow path and valves. The similarities are an analogy.",
		"options": ["Begin the mission"], "hint": "Look for the exposed wellbore beneath the rig.",
		"success": "Survey started.", "failure": ""
	},
	{
		"title": "The walls are moving", "label": "Wellbore stability",
		"intro": "Rock is falling into the open wellbore. How can you support its walls?",
		"dialogue": "Look out! The rock is breaking loose. How do we protect the well?",
		"technical": "The selected formation is unstable in this scenario. Suitable formations can support open-hole completions when the rock, fluids and operating conditions allow.",
		"options": ["Increase production", "Install casing and cement", "Perforate immediately"],
		"hint": "Choose a steel lining with support behind it.",
		"success": "The casing and cement program is approved.",
		"failure": "The exposed rock still has no structural support. Falling fragments continue."
	},
	{
		"title": "Build the protective layers", "label": "Casing and cement",
		"intro": "Watch steel casing descend. Cement travels down the casing and returns up the annulus.",
		"dialogue": "Steel holds the wall, and cement keeps the layers apart.",
		"technical": "The simplified cement job places slurry in the annulus between casing and formation. After setting, the cement supports the casing and contributes to zonal isolation. Casing and primary cementing are well-construction operations that prepare this design for completion.",
		"options": ["Check the reservoir"], "hint": "Follow the cement upward outside the steel.",
		"success": "The well is supported and the zones are isolated.", "failure": ""
	},
	{
		"title": "Find the oil window", "label": "Selective perforation",
		"intro": "Move the interval marker to the oil-bearing band with space above the blue water zone.",
		"dialogue": "Find the oil layer! Let’s keep our openings above the water.",
		"technical": "Perforations connect the formation through casing and cement. Depth indices 22–58 are suitable for this scenario and the oil–water contact is 70. Actual selection depends on rock, fluid contacts, completion objectives and operating conditions. This is a controlled reservoir-access preview with no surface production.",
		"options": ["Test selected interval"], "hint": "Try the middle of the oil-bearing band.",
		"success": "Oil can enter the well through the new perforation tunnels.",
		"failure": "That interval misses the suitable oil window. Try the highlighted oil-bearing band."
	},
	{
		"title": "Keep water below the openings", "label": "Water coning",
		"intro": "Strong drawdown pulls the water contact upward. Adjust the slider and choose how to limit water.",
		"dialogue": "Aqua is rising! Can we ease the pull without losing our oil flow?",
		"technical": "Drawdown is reservoir pressure minus flowing bottomhole pressure. Excess drawdown can raise the water contact near a producer. Breakthrough begins when the cone reaches the interval. Watch estimated test rates and water cut change. This preview uses the selected permeability and effective contact distance.",
		"options": ["Reduce excessive drawdown", "Increase drawdown", "Ignore the rising water"],
		"hint": "Ease the pressure difference and allow the cone time to recede.",
		"success": "The drawdown is managed and the cone can recede.",
		"failure": "The pressure difference still pulls water toward the perforations."
	},
	{
		"title": "Hold back the sand", "label": "Cased-hole gravel pack",
		"intro": "Loose grains can plug the flow path and wear out equipment. How should you protect it?",
		"dialogue": "That sand is jamming our way out! Let’s keep the grains out.",
		"technical": "Gravel surrounds the screen and is placed in the perforation tunnels. The screen retains gravel and the gravel helps retain formation grains. Oil and water can flow through the porous pack. The assembly adds a pressure loss that increases with impaired pack condition.",
		"options": ["Increase drawdown", "Install the screen and gravel pack", "Leave the sand untreated"],
		"hint": "Choose a permeable filter for the formation grains.",
		"success": "The gravel and screen retain grains while fluids keep moving.",
		"failure": "Uncontrolled grains are entering the well. Plugging and wear can increase."
	},
	{
		"title": "Give the fluids a safe path", "label": "Tubing and packer",
		"intro": "Choose the path that carries reservoir fluids to the surface.",
		"dialogue": "Which path will carry me safely past the sealed annulus?",
		"technical": "The production packer anchors and seals the space between tubing and casing above the producing interval. Tubing acts as the selected production conduit. The packer provides annular isolation.",
		"options": ["Along the upper annulus", "Inside the production tubing", "Through the surrounding rock"],
		"hint": "Follow the narrow central pipe.",
		"success": "Controlled production flow path established.",
		"failure": "Choose the conduit that crosses the packer through its center."
	},
	{
		"title": "Verify the safety barriers", "label": "SSSV and Christmas tree",
		"intro": "Which action opens the tested subsurface safety valve for controlled production?",
		"dialogue": "Hydraulic pressure holds this valve open. When pressure falls, it closes.",
		"technical": "The wellhead supports and seals the strings. Master and wing valves isolate the surface flow path. The choke regulates flow and the ESD commands shutdown. The SSSV flapper closes when control pressure is lost or released.",
		"options": ["Apply hydraulic control pressure", "Bypass the subsurface valve", "Leave control pressure released"],
		"hint": "The spring closes the flapper when the control line loses pressure.",
		"success": "The safety valve is held open. The surface isolation path is ready.",
		"failure": "Production requires a working, open safety valve and verified barriers."
	},
	{
		"title": "Bring first oil to the surface", "label": "Controlled first production",
		"intro": "The completion is ready. Start controlled flow and follow Oily to the separator.",
		"dialogue": "We’re ready! Follow me from the reservoir to the separator.",
		"technical": "Oil and water move through perforations, gravel and screen, the tubing bore, SSSV, tree, choke and surface line. Rates and cumulative oil are educational estimates derived from simulated time.",
		"options": ["Start controlled production"], "hint": "Look for each verified component in the flow path.",
		"success": "FIRST OIL ACHIEVED",
		"failure": "Check all barriers, the perforation interval and the surface production path."
	},
	{
		"title": "Secure the well", "label": "Emergency shutdown",
		"intro": "A surface equipment alarm is active. How will you isolate the well?",
		"dialogue": "There’s an alarm at the surface! Quick, secure the well!",
		"technical": "This educational ESD closes the surface isolation valves and releases SSSV control pressure. Reservoir-supplied surface flow ceases. Fluid already trapped above an isolation point may remain in place. Facility ESD design and approved procedures govern actual operations.",
		"options": ["Continue production", "Increase production", "Activate ESD"],
		"hint": "Shut down the surface flow path and let the subsurface barrier close.",
		"success": "WELL SECURED   ·   EMERGENCY SHUTDOWN SUCCESSFUL",
		"failure": "Continuing to produce leaves the emergency active and reduces your safety score."
	},
	{
		"title": "A safer well", "label": "Engineering evaluation",
		"intro": "You engineered a safer well. Review your decisions, achievements and the completed flow path.",
		"dialogue": "We made it! You engineered a safer well.",
		"technical": "Ranking weighs safety and integrity ahead of efficiency or cost. Surface rates now reflect the secured well. Cumulative oil is the integral of the prior flow rate over simulated time.",
		"options": [], "hint": "", "success": "", "failure": ""
	}
]

const ARABIC := [
	{
		"title": "بداية المهمة", "label": "موجز المهمة",
		"intro": "أنهت الحفارة عملها. مهمتك إيصال النفط إلى السطح بأمان.",
		"dialogue": "مرحبًا يا مهندس! أنا أويلي. هل تساعدني في الوصول إلى السطح بأمان؟",
		"technical": "يفترض السيناريو بئرًا غير مستقرة تُستكمل بالتغليف، ومكمنًا نفطيًا فوق الماء دون غطاء غازي. تخيّل البئر كشريان يحتاج إلى دعامة ومسار للجريان وصمامات. هذا تشبيه تعليمي.",
		"options": ["ابدأ المهمة"], "hint": "انظر إلى الجزء المكشوف من البئر تحت الحفارة.",
		"success": "بدأت معاينة البئر.", "failure": ""
	},
	{
		"title": "جدار البئر يتحرّك", "label": "استقرار جدار البئر",
		"intro": "تتساقط الصخور داخل البئر المفتوحة. كيف تدعم جدارها؟",
		"dialogue": "انتبه! الصخور تنهار. كيف نحمي البئر؟",
		"technical": "التكوين الصخري المختار غير مستقر في هذا السيناريو. يمكن إكمال بعض الآبار دون تغليف عندما تسمح خصائص الصخور والموائع وظروف التشغيل بذلك.",
		"options": ["زيادة الإنتاج", "تركيب التغليف والإسمنت", "تثقيب التكوين فورًا"],
		"hint": "اختر بطانة فولاذية تدعمها طبقة خارجية.",
		"success": "تم اعتماد خطة التغليف والإسمنت.",
		"failure": "الصخور المكشوفة تفتقر إلى الدعم الميكانيكي وتواصل التساقط."
	},
	{
		"title": "ركّب طبقات الحماية", "label": "التغليف والإسمنت",
		"intro": "راقب نزول أنابيب التغليف. يهبط الإسمنت داخلها ثم يصعد في الفراغ الحلقي.",
		"dialogue": "الفولاذ يدعم الجدار، والإسمنت يعزل الطبقات عن بعضها.",
		"technical": "يبين النموذج وضع ملاط الإسمنت في الفراغ الحلقي بين التغليف والتكوين. بعد التصلب، يدعم الإسمنت التغليف ويسهم في عزل الطبقات. التغليف والإسمنت الأولي من عمليات إنشاء البئر التي تمهّد لإكمالها.",
		"options": ["عاين المكمن"], "hint": "تابع صعود الإسمنت خارج أنابيب التغليف.",
		"success": "أصبح جدار البئر مدعومًا والطبقات معزولة.", "failure": ""
	},
	{
		"title": "حدّد النطاق النفطي", "label": "التثقيب الانتقائي",
		"intro": "حرّك مؤشر العمق إلى الطبقة النفطية واترك مسافة فوق منطقة الماء الزرقاء.",
		"dialogue": "ابحث عن طبقة النفط! لنجعل فتحاتنا فوق الماء.",
		"technical": "تصل قنوات التثقيب التكوين بالبئر عبر الغلاف والإسمنت. نطاق العمق 22 إلى 58 مناسب لهذا السيناريو، والسطح الفاصل بين النفط والماء عند 70. يعتمد الاختيار الفعلي على خصائص الصخور والموائع وأهداف الإكمال وظروف التشغيل. هذه معاينة للجريان من المكمن دون إنتاج على السطح.",
		"options": ["اختبر النطاق المحدّد"], "hint": "جرّب وسط النطاق النفطي.",
		"success": "يمكن للنفط دخول البئر عبر قنوات التثقيب الجديدة.",
		"failure": "النطاق المختار خارج المنطقة النفطية المناسبة. جرّب الطبقة المحدّدة."
	},
	{
		"title": "أبقِ الماء تحت الفتحات", "label": "التخروط المائي",
		"intro": "يرفع فرق الضغط الكبير سطح الماء. اضبط المؤشر واختر كيفية الحد من ارتفاع الماء.",
		"dialogue": "أكوا ترتفع! هل نخفّف السحب دون أن نفقد جريان النفط؟",
		"technical": "فرق ضغط السحب هو ضغط المكمن مطروحًا منه ضغط قاع البئر أثناء الجريان. قد يرفع السحب المفرط سطح الماء قرب البئر. يبدأ الاختراق عند وصول المخروط إلى الفتحات. راقب معدلات الاختبار التقديرية ونسبة الماء. تستخدم المعاينة النفاذية والمسافة الفعالة المختارتين.",
		"options": ["خفّض فرق ضغط السحب", "زِد فرق ضغط السحب", "تجاهل ارتفاع الماء"],
		"hint": "قلّل فرق الضغط واترك للمخروط وقتًا ليتراجع.",
		"success": "أصبح فرق الضغط مضبوطًا ويمكن للمخروط أن يتراجع.",
		"failure": "لا يزال فرق الضغط يسحب الماء باتجاه قنوات التثقيب."
	},
	{
		"title": "امنع دخول الرمال", "label": "حشوة الحصى في بئر مغلّفة",
		"intro": "قد تسد حبيبات الرمل مسار الجريان وتتلف المعدّات. كيف تحميها؟",
		"dialogue": "الرمل يسدّ طريقنا! لنمنع الحبيبات من الدخول.",
		"technical": "يُوضع الحصى حول المصفاة وفي قنوات التثقيب. تحتجز المصفاة الحصى، ويساعد الحصى في احتجاز حبيبات التكوين. يمر النفط والماء عبر المسام. يزداد فقد الضغط عند تدهور حالة الحشوة.",
		"options": ["زِد فرق ضغط السحب", "ركّب مصفاة وحشوة حصوية", "اترك الرمل يدخل"],
		"hint": "اختر مرشحًا مساميًا يحجز حبيبات التكوين.",
		"success": "تحتجز الحشوة والمصفاة الحبيبات وتسمحان بمرور الموائع.",
		"failure": "تدخل الرمال إلى البئر. قد يتزايد الانسداد وتآكل المعدات."
	},
	{
		"title": "وفّر مسارًا آمنًا للموائع", "label": "أنبوب الإنتاج وحابس الفراغ الحلقي",
		"intro": "اختر المسار الذي ينقل موائع المكمن إلى السطح.",
		"dialogue": "أي مسار يحملني بأمان عبر الجزء المعزول؟",
		"technical": "يثبّت حابس الإنتاج مجموعة الإكمال ويعزل الفراغ الحلقي بين أنبوب الإنتاج والغلاف فوق المنطقة المنتجة. يمر الجريان المقصود داخل أنبوب الإنتاج.",
		"options": ["عبر الفراغ الحلقي العلوي", "داخل أنبوب الإنتاج", "عبر الصخور المحيطة"],
		"hint": "اتبع الأنبوب الضيق في المنتصف.",
		"success": "أصبح مسار جريان الإنتاج جاهزًا.",
		"failure": "اختر الأنبوب الذي يعبر مركز حابس الإنتاج."
	},
	{
		"title": "تحقّق من حواجز السلامة", "label": "صمام الأمان SSSV وشجرة الصمامات",
		"intro": "ما الإجراء الذي يفتح صمام الأمان تحت السطحي بعد اختباره؟",
		"dialogue": "يبقي الضغط الهيدروليكي الصمام مفتوحًا. وعندما ينخفض، ينغلق الصمام.",
		"technical": "يدعم رأس البئر الأنابيب ويحكم إغلاقها. يعزل الصمام الرئيسي والجانبي مسار الجريان السطحي، ويضبط الخانق الجريان. يبدأ نظام ESD الإغلاق. ينغلق صمام SSSV عند فقد ضغط التحكم أو تحريره.",
		"options": ["طبّق ضغط التحكم الهيدروليكي", "تجاوز صمام الأمان", "اترك ضغط التحكم محرّرًا"],
		"hint": "يغلق النابض صمام الأمان عند فقد ضغط التحكم.",
		"success": "صمام الأمان مفتوح بضغط التحكم. حواجز العزل السطحي جاهزة.",
		"failure": "يتطلب الإنتاج صمام أمان عاملًا ومفتوحًا وحواجز تم التحقق منها."
	},
	{
		"title": "أوصل أول نفط إلى السطح", "label": "بدء الإنتاج المتحكَّم به",
		"intro": "أصبح الإكمال جاهزًا. ابدأ تدفقًا مضبوطًا وتابع أويلي حتى الفاصل.",
		"dialogue": "نحن جاهزون! اتبعني من المكمن إلى الفاصل.",
		"technical": "يمر النفط والماء عبر التثقيب والحصى والمصفاة وأنبوب الإنتاج وصمام الأمان SSSV وشجرة الصمامات والخانق وخط الإنتاج. المعدلات وكميات النفط التراكمية تقديرات تعليمية تعتمد الزمن المُحاكى.",
		"options": ["ابدأ الإنتاج المتحكَّم به"], "hint": "تتبّع المعدّات على امتداد مسار الجريان.",
		"success": "وصل أول نفط إلى السطح",
		"failure": "تحقّق من الحواجز ونطاق التثقيب ومسار الإنتاج السطحي."
	},
	{
		"title": "أمّن البئر", "label": "الإغلاق الطارئ ESD",
		"intro": "انطلق إنذار في المعدّات السطحية. كيف تعزل البئر؟",
		"dialogue": "هناك إنذار على السطح! أسرع، أمّن البئر!",
		"technical": "يغلق نظام ESD التعليمي صمامات العزل السطحية ويحرّر ضغط التحكم بصمام SSSV، فيتوقف تدفّق الموائع من المكمن إلى السطح. قد تبقى موائع محصورة فوق نقطة العزل. تتبع العمليات الفعلية تصميم المنشأة وإجراءاتها المعتمدة.",
		"options": ["واصل الإنتاج", "زِد الإنتاج", "فعّل نظام ESD"],
		"hint": "اعزل مسار الجريان السطحي ودع صمام الأمان تحت السطحي يغلق.",
		"success": "البئر مؤمَّنة   ·   نجح الإغلاق الطارئ",
		"failure": "استمرار الإنتاج يبقي الطوارئ قائمة ويخفض درجة السلامة."
	},
	{
		"title": "بئر أكثر أمانًا", "label": "التقييم الهندسي",
		"intro": "أكملت بئرًا أكثر أمانًا. راجع قراراتك وإنجازاتك ومسار الجريان النهائي.",
		"dialogue": "لقد نجحنا! أنجزت بئرًا أكثر أمانًا.",
		"technical": "تعطي الرتبة الأولوية للسلامة وسلامة البئر قبل الكفاءة والتكلفة. تعرض المعدلات السطحية الآن حالة البئر المعزولة. الكمية التراكمية هي تكامل معدل إنتاج النفط السابق على الزمن المحاكى.",
		"options": [], "hint": "", "success": "", "failure": ""
	}
]

const ACHIEVEMENTS := {
	"wellbore": ["Wellbore Protector", "حامي جدار البئر"],
	"isolation": ["Zonal Isolation Specialist", "اختصاصي عزل الطبقات"],
	"perforation": ["Perforation Master", "خبير التثقيب"],
	"water": ["Water Coning Controller", "متحكّم بالتخروط المائي"],
	"sand": ["Sand Control Specialist", "اختصاصي التحكم بالرمال"],
	"conduit": ["Flow Path Engineer", "مهندس مسار الجريان"],
	"safety": ["Safety Champion", "بطل السلامة"],
	"first_oil": ["First Oil Achieved", "وصول أول نفط"],
	"emergency": ["Emergency Guardian", "حارس الطوارئ"],
	"master": ["Master Completion Engineer", "خبير إكمال الآبار"]
}
const RANKS := [
	["Completion Trainee", "متدرّب في إكمال الآبار"],
	["Well Completion Engineer", "مهندس إكمال الآبار"],
	["Senior Completion Engineer", "مهندس إكمال آبار أقدم"],
	["Well Guardian", "حارس البئر"]
]
const DIRECT_WATER := [
	"Direct water production. The chosen openings connect straight to the water zone.",
	"إنتاج مباشر للماء. الفتحات المختارة تتصل مباشرة بمنطقة الماء."
]


static func get_stage(index: int, ar: bool, engineering: bool) -> Dictionary:
	var stage_index := clampi(index, 0, ENGLISH.size() - 1)
	var localized: Array = ARABIC if ar else ENGLISH
	var entry: Dictionary = localized[stage_index].duplicate()
	entry["options"] = Array(entry["options"], TYPE_STRING, &"", null)
	entry["action"] = ACTIONS[stage_index]
	entry["camera"] = CAMERAS[stage_index]
	entry["event"] = CUES[stage_index]
	entry["detail"] = entry["technical"] if engineering else ""
	return entry


static func get_achievement(id: String, ar: bool) -> String:
	var labels: Array = ACHIEVEMENTS.get(id, [id, id])
	return labels[int(ar)]


static func get_rank(index: int, ar: bool) -> String:
	return RANKS[clampi(index, 0, RANKS.size() - 1)][int(ar)]


static func get_failure(index: int, code: String, ar: bool) -> String:
	if code == "direct_water":
		return DIRECT_WATER[int(ar)]
	return get_stage(index, ar, false)["failure"]
