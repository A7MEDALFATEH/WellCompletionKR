extends RefCounted

# Each content pair is English followed by Arabic. Option scores are
# educational weights for this scenario, independent of the calculation.
const CHAPTERS := [
	{
		"short": ["Reservoir", "المكمن"],
		"title": ["Understand the reservoir", "افهم المكمن"],
		"goal": [
			"Your team aims for stable oil production and selective access where gas and water are close to the target.",
			"يسعى فريقك إلى إنتاج نفط مستقر مع انتقاء منطقة الاتصال لقرب الغاز والماء من الهدف."
		],
		"facts": [
			"Illustrative well data\nGas–oil contact   2,420 m TVD\nWater–oil contact   2,456 m TVD\nOil permeability   120 mD\nCandidate interval   2,432–2,444 m TVD",
			"بيانات البئر التوضيحية\nتماس الغاز والنفط   2420 م عموديًا\nتماس الماء والنفط   2456 م عموديًا\nنفاذية النفط   120 ملي دارسي\nالمقطع المرشح   2432–2444 م عموديًا"
		],
		"question": ["Which interval meets the production objective?", "أي مقطع يحقق هدف الإنتاج؟"],
		"advisor": ["Start with the fluid contacts. Rock quality and fluid type both matter.", "ابدأ بمواقع تماس الموائع. جودة الصخر ونوع المائع عاملان مهمان."],
		"choices": [
			{"id": "oil", "label": ["Central oil interval", "المقطع النفطي الأوسط"], "result": ["The interval stays inside the oil zone with space between the two contacts.", "يبقى المقطع داخل نطاق النفط مع هامش يفصله عن سطحي التماس."], "scores": [100, 100, 100, 100]},
			{"id": "gas", "label": ["Near the gas–oil contact", "قرب تماس الغاز والنفط"], "result": ["The gas contact is close to the selected interval, raising the possibility of unwanted gas entry.", "تماس الغاز قريب من المقطع المختار، ما يزيد احتمال دخول غاز غير مرغوب فيه."], "scores": [50, 50, 65, 70]},
			{"id": "water", "label": ["Near the water–oil contact", "قرب تماس الماء والنفط"], "result": ["The water contact is close to the selected interval, raising the possibility of unwanted water entry.", "تماس الماء قريب من المقطع المختار، ما يزيد احتمال دخول ماء غير مرغوب فيه."], "scores": [50, 50, 65, 70]}
		]
	},
	{
		"short": ["Design", "التصميم"],
		"title": ["Choose the completion", "اختر إكمال البئر"],
		"goal": ["Choose a design for this well. Gas and water contacts make zonal control valuable even when it adds equipment and cost.", "اختر تصميمًا لهذه البئر. قرب تماسي الغاز والماء يجعل التحكم المناطقي مهمًا حتى مع زيادة المعدات والكلفة."],
		"facts": ["Open hole offers broad contact and fewer components. A cased design can target chosen intervals. A selective multi-zone system adds independent control and complexity.", "يتيح الإكمال المفتوح اتصالًا واسعًا ومكونات أقل. تتيح البئر المغلفة استهداف مقاطع محددة. يضيف الإكمال الانتقائي متعدد المناطق تحكمًا مستقلًا وتعقيدًا."],
		"question": ["Which design balances this well’s requirements?", "أي تصميم يوازن متطلبات هذه البئر؟"],
		"advisor": ["Use a design that can isolate unwanted zones. Independent control pays off when several zones are planned for production.", "اختر تصميمًا يعزل النطاقات غير المرغوبة. تزداد فائدة التحكم المستقل عند التخطيط لإنتاج عدة مناطق."],
		"choices": [
			{"id": "open", "label": ["Open hole", "بئر مفتوحة"], "result": ["Fewer components lower relative cost. The exposed section gives the team less selective control close to the contacts.", "قلة المكونات تخفض الكلفة النسبية. الجزء المكشوف يحدّ من التحكم الانتقائي قرب سطحي التماس."], "scores": [75, 50, 60, 75]},
			{"id": "cased", "label": ["Cased, single-zone completion", "إكمال مغلّف أحادي المنطقة"], "result": ["Casing and selective reservoir access suit a single target zone. Equipment complexity remains moderate.", "التغليف والاتصال الانتقائي بالمكمن يناسبان منطقة مستهدفة واحدة مع تعقيد متوسط للمعدات."], "scores": [100, 100, 100, 100]},
			{"id": "selective", "label": ["Selective multi-zone completion", "إكمال انتقائي متعدد المناطق"], "result": ["Independent zones could support future flexibility. This one-zone objective incurs additional equipment and relative cost.", "التحكم المستقل بالمناطق يوفر مرونة مستقبلية، لكن هدف المنطقة الواحدة يتحمل معدات وكلفة نسبية إضافية."], "scores": [90, 85, 95, 65]}
		]
	},
	{
		"short": ["Preparation", "التحضير"],
		"title": ["Prepare the well", "حضّر البئر"],
		"goal": ["The team must demonstrate readiness to expose the target. Review the purpose of the preparation and barrier checks.", "على الفريق إثبات الجاهزية لكشف المقطع المستهدف. راجع الغرض من التحضير وفحص الحواجز."],
		"facts": ["Casing supports the bore; cement isolates zones. Bond evaluation helps assess cement condition. Well-control equipment manages pressure. Wellbore preparation and compatible completion fluid help protect the well and formation. Integrity and stability checks inform readiness.", "يدعم التغليف حفرة البئر ويعزل الإسمنت المناطق. يساعد تقييم الرابطة الإسمنتية في معرفة حالة العزل. تضبط معدات السيطرة ضغط البئر. يحمي تجهيز الحفرة ومائع الإكمال المتوافق البئر والتكوين. تحدد فحوص السلامة والاستقرار الجاهزية."],
		"question": ["What decision supports readiness?", "أي قرار يدعم الجاهزية؟"],
		"advisor": ["Consider evidence for both barriers and fluid compatibility before advancing.", "تحقّق من شواهد سلامة الحواجز وتوافق المائع قبل المتابعة."],
		"choices": [
			{"id": "integrity", "label": ["Review barriers, fluid and checks", "راجع الحواجز والمائع والفحوص"], "result": ["The team considers zonal isolation, pressure control and formation compatibility before proceeding.", "يراجع الفريق العزل المناطقي والسيطرة على الضغط وتوافق التكوين قبل المتابعة."], "scores": [100, 100, 100, 100]},
			{"id": "fluid_only", "label": ["Review fluid compatibility alone", "راجع توافق المائع فقط"], "result": ["Compatible fluid helps protect the formation. The team still needs evidence about barriers, well control and integrity.", "يساعد المائع المتوافق في حماية التكوين، ويظل الفريق بحاجة إلى شواهد تخص الحواجز والسيطرة والسلامة."], "scores": [65, 55, 50, 70]},
			{"id": "barriers_only", "label": ["Review barrier information alone", "راجع معلومات الحواجز فقط"], "result": ["Barrier evidence supports isolation. Formation compatibility and stabilization still affect readiness.", "تدعم شواهد الحواجز قرار العزل، ويظل توافق التكوين واستقراره مؤثرين في الجاهزية."], "scores": [70, 60, 60, 70]}
		]
	},
	{
		"short": ["Equipment", "المعدات"],
		"title": ["Understand the equipment", "افهم معدات الإكمال"],
		"goal": ["Follow the flow path and inspect two separate jobs: sealing the tubing–casing annulus and shutting in the tubing flow.", "تتبّع مسار الجريان وافحص وظيفتين منفصلتين: عزل الفراغ الحلقي بين التغليف والأنبوب وإيقاف الجريان داخل الأنبوب."],
		"facts": ["Tubing carries production. The packer seals the annulus. The subsurface safety valve can shut the tubing path. The surface tree provides flow-control and isolation points.", "ينقل أنبوب الإنتاج الموائع. تعزل السدادة الفراغ الحلقي. يمكن لصمام الأمان تحت السطحي إغلاق مسار الأنبوب. توفّر شجرة البئر السطحية نقاطًا للتحكم بالجريان والعزل."],
		"question": ["Which equipment pairing fulfills both jobs?", "أي اقتران من المعدات يحقق الوظيفتين؟"],
		"advisor": ["Select the equipment labels below the view to inspect the packer, safety valve and tree.", "اختر أسماء المعدات أسفل العرض لفحص السدادة وصمام الأمان وشجرة البئر."],
		"choices": [
			{"id": "correct", "label": ["Packer seals · safety valve shuts", "السدادة تعزل · صمام الأمان يغلق"], "result": ["Correct. The packer separates the annulus while the closed safety valve interrupts the tubing path.", "صحيح. تعزل السدادة الفراغ الحلقي بينما يقطع صمام الأمان المغلق مسار أنبوب الإنتاج."], "scores": [100, 100, 100, 100]},
			{"id": "swapped", "label": ["Safety valve seals · packer shuts", "صمام الأمان يعزل · السدادة تغلق"], "result": ["The packer seals outside the tubing. The safety valve closes inside the tubing.", "تعزل السدادة خارج أنبوب الإنتاج، ويغلق صمام الأمان داخله."], "scores": [30, 40, 45, 75]},
			{"id": "surface_only", "label": ["Use the surface tree for both", "استخدم شجرة البئر للوظيفتين"], "result": ["The tree can control surface flow. Annular isolation and subsurface closure require their own downhole components.", "تتحكم الشجرة بالجريان السطحي. يتطلب العزل الحلقي والإغلاق تحت السطح مكونات خاصة داخل البئر."], "scores": [55, 50, 45, 70]}
		]
	},
	{
		"short": ["Connection", "الاتصال"],
		"title": ["Connect the reservoir", "صِل البئر بالمكمن"],
		"goal": ["Compare simplified connections between the well and reservoir. Preserve oil-zone access while managing cross-zone communication.", "قارن اتصالات مبسطة بين البئر والمكمن. حافظ على الوصول إلى نطاق النفط مع ضبط الاتصال عبر المناطق."],
		"facts": ["Cased completions use selected intervals to establish communication. In an open hole, the exposed interval determines access. Here, short lines represent communication paths, and their lengths are schematic.", "تستخدم الآبار المغلفة مقاطع منتقاة لربط البئر بالمكمن. في البئر المفتوحة يحدد الجزء المكشوف الاتصال. تمثل الخطوط القصيرة مسارات اتصال وأطوالها تخطيطية."],
		"question": ["How much of the reservoir should this well access?", "ما القدر الذي تحتاج البئر إلى الوصول إليه من المكمن؟"],
		"advisor": ["Watch both channel coverage and proximity to gas and water. A productive connection can still miss the oil objective.", "راقب تغطية المسارات وقربها من الغاز والماء. قد يكون الاتصال قويًا دون أن يحقق هدف إنتاج النفط."],
		"choices": [
			{"id": "targeted", "label": ["Access the selected oil interval", "اتصل بمقطع النفط المختار"], "result": ["This balances access and selectivity when the reservoir target itself is appropriate.", "يوازن هذا الخيار بين الاتصال والانتقائية عندما تكون منطقة المكمن المستهدفة مناسبة."], "scores": [100, 100, 100, 100]},
			{"id": "broad", "label": ["Extend access across the contacts", "وسّع الاتصال عبر سطحي التماس"], "result": ["A broad connection adds contact, but gas or water may enter along with oil. The single-phase efficiency model leaves that effect outside the calculation.", "يزيد الاتصال الواسع مساحة التماس لكن قد يدخل الغاز أو الماء مع النفط. تترك كفاءة الجريان أحادي الطور هذا الأثر خارج الحساب."], "scores": [65, 55, 65, 65]},
			{"id": "restricted", "label": ["Use a narrow, restricted connection", "استخدم اتصالًا ضيقًا ومقيّدًا"], "result": ["Fewer communication paths restrict inflow and increase the model’s positive connection skin.", "تقيّد مسارات الاتصال الأقل الجريان الوارد وتزيد تلف الاتصال الموجب في النموذج."], "scores": [75, 60, 85, 75]}
		]
	},
	{
		"short": ["Evaluation", "التقييم"],
		"title": ["Production and evaluation", "الإنتاج والتقييم"],
		"goal": ["Run the illustrative production model and decide how the team should interpret calculated efficiency alongside the well’s integrity and selectivity.", "شغّل نموذج الإنتاج التوضيحي وحدد كيف يفسر الفريق الكفاءة المحسوبة إلى جانب سلامة البئر وانتقائيتها."],
		"facts": ["The efficiency compares radial flow at equal drawdown with a zero-skin reference. The diagram displays connections from the earlier choices.", "تقارن الكفاءة الجريان الشعاعي عند هبوط ضغط متساوٍ بمرجع عديم التلف. يعرض الرسم الاتصالات الناتجة عن الخيارات السابقة."],
		"question": ["What evidence belongs in the recommendation?", "ما الشواهد التي ينبغي تضمينها في التوصية؟"],
		"advisor": ["Use the flow result with the contact and integrity findings. The decision score is an educational review.", "استخدم نتيجة الجريان مع معطيات التماس والسلامة. درجة الاختيارات تقييم تعليمي."],
		"choices": [
			{"id": "joint", "label": ["Evaluate efficiency, access and barriers together", "قيّم الكفاءة والاتصال والحواجز معًا"], "result": ["The recommendation combines reservoir access, integrity and the calculated oil-only result.", "تجمع التوصية بين الوصول إلى المكمن والسلامة ونتيجة الجريان المحسوبة للنفط وحده."], "scores": [100, 100, 100, 100]},
			{"id": "rate_only", "label": ["Judge the design by flow efficiency alone", "احكم على التصميم بكفاءة الجريان فقط"], "result": ["Efficiency describes modeled flow resistance. Add the qualitative contact and integrity findings before a decision.", "تصف الكفاءة مقاومة الجريان المحسوبة. أضف نتائج التماس والسلامة النوعية قبل اتخاذ قرار."], "scores": [55, 55, 45, 65]},
			{"id": "cost_only", "label": ["Choose the least equipment regardless of access", "اختر أقل معدات دون مراعاة الاتصال"], "result": ["Fewer components can reduce installation cost. Selective access and adequate barriers still matter for the objective.", "قد تخفض قلة المكونات كلفة التركيب. يبقى الاتصال الانتقائي والحواجز الكافية مهمين لهدف البئر."], "scores": [60, 45, 45, 45]}
		]
	}
]

const LECTURE_LINKS := [
	["Pages 7–15, 56 and 78–79
The well objective, fluids and reservoir properties inform interval selection. The program also calls for equipment and contingency planning.", "ص 7–15 و56 و78–79
تحدد أهداف البئر والموائع وخواص المكمن اختيار المقطع. يتناول البرنامج تخطيط المعدات والطوارئ أيضًا."],
	["Pages 18–21, 27–32 and 56
Compare open-hole, cased and zonal completion concepts. The lecture program follows a cased example; the mission compares alternatives for its illustrative well.", "ص 18–21 و27–32 و56
قارن مفاهيم الإكمال المفتوح والمغلّف والمناطقي. يتناول برنامج المحاضرة مثالًا مغلّفًا وتقارن المهمة بدائل لبئرها التوضيحية."],
	["Pages 57–58
The program covers production casing and cement, blowout preventers, wellbore cleaning and depth confirmation, cement-bond evaluation, completion-fluid displacement, leak observation and stability checks. This chapter considers why each item matters.", "ص 57–58
يشمل البرنامج تغليف الإنتاج والإسمنت ومانعات الاندفاع وتنظيف الحفرة وتأكيد عمقها وتقييم الرابطة الإسمنتية وإزاحة الموائع ومراقبة التسريب وفحوص الاستقرار. يعرض الفصل سبب أهمية كل بند."],
	["Pages 35–38, 40–51 and 54–59
Tubing and packer isolate different flow spaces. Inspect the downhole safety valve and the surface wellhead, tubing-head spool and valve assembly. The program considers barrier changes and tree pressure-test readiness.", "ص 35–38 و40–51 و54–59
يعمل أنبوب الإنتاج والسدادة على مساحات جريان مختلفة. افحص صمام الأمان تحت السطحي ورأس البئر وبكرة رأس الأنبوب ومجموعة الصمامات. يتناول البرنامج تغيّر الحواجز وجاهزية اختبار ضغط الشجرة."],
	["Pages 60, 63–64 and 78–79
Concepts include pressure control while connecting the reservoir, locating target depths and casing collars, and returning the well to a controlled state after the connection. The view represents only the resulting flow channels and well response.", "ص 60 و63–64 و78–79
تشمل المفاهيم ضبط الضغط أثناء اتصال البئر بالمكمن وتحديد أعماق المقاطع ووصلات التغليف وإعادة البئر إلى حالة مضبوطة بعد الاتصال. يعرض المشهد مسارات الجريان الناتجة واستجابة البئر فقط."],
	["Pages 61, 80–83 and 115–119
The lecture connects surface flow management, cleanout, stabilization and evaluation readiness. The mission uses independent inputs to illustrate the lecture’s flow-efficiency concept.", "ص 61 و80–83 و115–119
تربط المحاضرة إدارة الجريان السطحي والتنظيف والاستقرار والجاهزية للتقييم. تستخدم المهمة مدخلات مستقلة لشرح مفهوم كفاءة الجريان."]
]


const SCORE_LABELS := [
	["Conceptual understanding", "الفهم المفاهيمي"],
	["Engineering decisions", "القرارات الهندسية"],
	["Safety awareness", "الوعي بالسلامة"],
	["Relative cost awareness", "الوعي بالكلفة النسبية"]
]

const SUGGESTIONS := [
	["Keep the target away from fluid contacts when the reservoir objective allows it.", "أبعد المقطع المستهدف عن سطوح تماس الموائع عندما يسمح هدف المكمن بذلك."],
	["Balance zonal control and equipment complexity for the intended production objective.", "وازن بين التحكم المناطقي وتعقيد المعدات وفق هدف الإنتاج."],
	["Review well-control, barrier and fluid-compatibility evidence together.", "راجع معًا شواهد السيطرة على البئر والحواجز وتوافق المائع."],
	["Distinguish annular isolation by the packer from shut-in by the safety valve.", "ميّز بين العزل الحلقي بالسدادة والإغلاق بصمام الأمان."],
	["Compare communication and selectivity before expanding or restricting access.", "قارن جودة الاتصال والانتقائية قبل توسيع الوصول أو تقييده."],
	["Interpret calculated flow alongside well integrity and unwanted fluid entry.", "فسّر الجريان المحسوب مع سلامة البئر ودخول الموائع غير المرغوبة."]
]


static func option(chapter: int, option_id: String) -> Dictionary:
	for candidate: Dictionary in CHAPTERS[chapter]["choices"]:
		if candidate["id"] == option_id:
			return candidate
	return {}


static func engineering_result(choices: Dictionary) -> Dictionary:
	# Positive illustrative skin terms are teaching inputs. They are independent
	# from the pedagogical scores and carry no production forecast.
	var formation_skin := 2.0
	var configuration_skin := 0.3
	match String(choices.get("1", "")):
		"open":
			configuration_skin = 0.0
		"selective":
			configuration_skin = 0.6
	if choices.get("2", "") == "barriers_only":
		formation_skin = 3.0
	var connection_skin := 0.8
	match String(choices.get("4", "")):
		"broad":
			connection_skin = 0.2
		"restricted":
			connection_skin = 4.5
	var skin := formation_skin + configuration_skin + connection_skin
	var reference_term := log(250.0 / 0.10) - 0.75
	return {
		"formation": formation_skin,
		"configuration": configuration_skin,
		"connection": connection_skin,
		"skin": skin,
		"reference": reference_term,
		"efficiency": reference_term / (reference_term + skin),
	}
