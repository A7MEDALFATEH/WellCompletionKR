extends RefCounted

const TOPICS := [
	[&"anatomy", "Well anatomy", "تشريح البئر", "Concentric barriers support the well and separate producing fluids from surrounding formations.", "تدعم الحواجز متحدة المركز البئر وتعزل الموائع المنتجة عن التكوينات المحيطة."],
	[&"tubulars", "Tubing and production casing", "أنبوب الإنتاج وغلاف الإنتاج", "Tubing is the production conduit. Casing and its cement sheath support the bore and contribute to zonal isolation.", "أنبوب الإنتاج هو مسار الجريان. يدعم الغلاف وغلافه الإسمنتي جدار البئر ويسهمان في العزل الطبقي."],
	[&"liner", "Liner casing", "الغلاف المعلّق", "A liner is supported from a hanger inside the preceding casing and stops below the wellhead.", "يُثبّت الغلاف المعلّق داخل الغلاف السابق بواسطة حامل وينتهي أسفل رأس البئر."],
	[&"packer", "Production packer", "عازل الإنتاج", "Slips anchor the assembly. A compressed elastomer expands radially to seal the annulus.", "تثبّت اللقم العازل ميكانيكياً، ويتمدد عنصر الإحكام المطاطي شعاعياً لعزل الفراغ الحلقي."],
	[&"sleeve", "Sliding sleeve", "الكم المنزلق", "Only aligned sleeve and housing ports establish communication between tubing and annulus.", "يتصل الأنبوب بالفراغ الحلقي عند محاذاة فتحات الكم مع فتحات الجسم."],
	[&"safety", "Subsurface safety valve", "صمام الأمان تحت السطحي", "In this representative fail-safe flapper design, control pressure holds a flow tube down. A return spring retracts it when control pressure is lost.", "في هذا المثال لصمام الأمان القلاب، يثبت ضغط التحكم أنبوب الجريان للأسفل، ويعيده نابض عند فقدان الضغط."],
	[&"check", "Check valve and downhole choke", "صمام عدم الرجوع والخانق القاعي", "Forward flow lifts the check poppet. Reverse flow seats it. A separate choke throat restricts flow.", "يرفع الجريان الأمامي سدادة صمام عدم الرجوع، بينما يغلقها الجريان المعاكس. ويحد الخانق المنفصل من الجريان."],
	[&"tree", "Wellhead and Christmas tree", "رأس البئر وشجرة الميلاد", "The wellhead supports the strings. Open master and production wing valves connect the tubing bore to the surface outlet.", "يدعم رأس البئر سلاسل الأنابيب، وتربط الصمامات الرئيسية والجناحية المفتوحة أنبوب الإنتاج بالمخرج السطحي."],
	[&"communication", "Reservoir communication", "اتصال المكمن بالبئر", "For a cased and cemented interval, perforations form communication paths across casing and cement into the reservoir.", "في المقطع المغلف والمُسمنت، تُنشئ الثقوب مسارات اتصال تعبر الغلاف والإسمنت إلى المكمن."],
	[&"compare", "Completion comparison", "مقارنة الإكمالات", "Compare how each configuration accesses formations and manages unwanted water, gas, or sand.", "قارن بين طرق الاتصال بالمكمن والتحكم في الماء والغاز والرمال."],
	[&"follow", "Follow the fluid", "تتبّع المائع", "Follow an illustrative oil particle from reservoir rock to the surface outlet.", "تتبّع جسيم نفط توضيحياً من صخور المكمن حتى المخرج السطحي."]
]

const FAILURES := {
	&"anatomy": ["An annular leak creates an unintended pathway above the packer. Locate the failed barrier and evaluate isolation.", "يؤدي التسرب الحلقي إلى مسار غير مقصود فوق العازل. افحص الحاجز المتعطل وقيّم العزل."],
	&"tubulars": ["A tubing leak diverts flow into the annulus. Assess tubing integrity and isolate the source.", "يحوّل تسرب أنبوب الإنتاج الجريان إلى الفراغ الحلقي. افحص سلامة الأنبوب واعزل مصدر الخلل."],
	&"liner": ["An ineffective liner-top seal permits flow across the overlap. Verify the liner-top barrier before relying on it.", "يسمح خلل إحكام قمة الغلاف المعلّق بالجريان عبر منطقة التداخل. تحقق من سلامة العزل."],
	&"packer": ["The slips can remain anchored while a compromised elastomer leaks. Evaluate the sealing interface and differential pressure.", "يمكن أن تبقى لقم التثبيت ممسكة بينما يتسرب المائع عبر عنصر الإحكام. افحص سطح الإحكام وفرق الضغط."],
	&"sleeve": ["A sleeve stuck short of alignment restricts communication. Confirm its position and investigate obstructions.", "يحد توقف الكم قبل المحاذاة من الاتصال. تحقق من وضعه وابحث عن العوائق."],
	&"safety": ["Loss of control pressure retracts the flow tube. The spring-assisted flapper closes and isolates the flow path in this schematic.", "يؤدي فقدان ضغط التحكم إلى سحب أنبوب الجريان وإغلاق القلاب بمساعدة النابض."],
	&"check": ["A compromised seating surface can permit reverse leakage. Check the sealing interface and flow direction.", "قد يسمح تلف سطح المقعد بتسرّب الجريان المعاكس. افحص سطح الإحكام واتجاه الجريان."],
	&"tree": ["A closed production wing blocks the route to the outlet. Check the intended valve lineup and surface isolation.", "يمنع إغلاق الصمام الجناحي وصول الجريان إلى المخرج. تحقق من وضع الصمامات والعزل السطحي."],
	&"communication": ["Restricted communication redirects visible inflow to the remaining open paths. Investigate impairment before selecting a remedy.", "تؤدي قلة مسارات الاتصال إلى تركيز الجريان في المسارات المفتوحة. حدّد سبب التقييد قبل اختيار المعالجة."]
}

const PACKERS := [
	["Weight-set", "يُضبط بالوزن", "Set-down load moves the cone and compresses the packing element.", "يحرك حمل الإنزال المخروط ويضغط عنصر الإحكام."],
	["Tension-set", "يُضبط بالشد", "Upward pull moves the setting assembly against its anchor.", "يحرك الشد للأعلى مجموعة الضبط مقابل مثبتها."],
	["Hydraulic-set", "هيدروليكي", "Tubing pressure acts across a piston area to move the setting assembly.", "يؤثر ضغط الأنبوب على مساحة المكبس لتحريك مجموعة الضبط."],
	["Rotational-set", "يُضبط بالدوران", "Rotation in this schematic advances the setting assembly before the element compresses.", "يقدم الدوران مجموعة الضبط في هذا النموذج قبل انضغاط عنصر الإحكام."],
	["Electric-set overview", "نظرة على الضبط الكهربائي", "An electrical command can initiate setting in some designs. This overview shows the mandrel, anchor and seal conceptually.", "قد تبدأ بعض التصاميم الضبط بإشارة كهربائية. يوضح هذا العرض مبدأ العمود والتثبيت والإحكام."]
]

const CONFIGURATIONS := [
	["Open hole", "حفرة مفتوحة", "The interval is exposed directly. A continuous open section offers limited selectivity after completion.", "المقطع مكشوف مباشرةً، لذا تكون الانتقائية بعد الإكمال محدودة."],
	["Cased hole", "حفرة مغلفة", "Cemented casing with selected perforations provides discrete reservoir entry intervals.", "يوفر الغلاف المُسمنت مع التثقيب الانتقائي مداخل محددة للمكمن."],
	["Screen and liner", "مصفاة وغلاف معلّق", "A screened interval can retain suitable solids when sized for the formation. An open screen alone does not isolate water or gas.", "تحجز المصفاة المناسبة بعض الحبيبات، لكنها وحدها لا تعزل الماء أو الغاز."],
	["Perforated liner", "غلاف معلّق مثقّب", "A lower liner reduces full-length steel and can isolate strata when it is cemented and properly sealed.", "يقلل الغلاف السفلي طول الفولاذ ويمكنه عزل الطبقات عند الإسمنت والإحكام المناسبين."],
	["Single zone", "نطاق واحد", "One target interval feeds a single production string. The unselected interval is kept behind a barrier.", "يغذي نطاق مستهدف واحد أنبوب إنتاج واحداً ويُعزل النطاق غير المختار."],
	["Dual zone", "نطاقان", "Two isolated producing intervals feed separate schematic conduits. A failed barrier can connect the intervals.", "يغذي نطاقان معزولان مسارين تخطيطيين مستقلين، وقد يتسبب فشل العزل في اتصال النطاقين."],
	["Triple zone reference", "مرجع لثلاثة نطاقات", "Three selected intervals need separate inflow and isolation provisions. This model illustrates the intervals and barriers.", "تحتاج ثلاثة نطاقات منتقاة إلى مداخل وعزل منفصلين. يوضح النموذج النطاقات والحواجز."]
]

const SCENARIOS := [
	["Competent formation", "تكوين متماسك", "If the interval remains stable and selective isolation is unnecessary, direct communication can be considered.", "إذا كان المقطع مستقراً ولم يلزم عزل انتقائي فيمكن دراسة الاتصال المباشر."],
	["Unconsolidated sand", "رمال غير متماسكة", "Evaluate sand retention and inflow restriction together. An exposed interval or simple perforation alone provides no sand-retention design.", "قيّم حجز الرمال ومقاومة الجريان معاً. لا يوفّر المقطع المكشوف أو التثقيب وحده تصميماً لحجز الرمال."],
	["Nearby water or gas", "ماء أو غاز مجاور", "Selective reservoir entry and verified barriers help limit communication with undesired intervals.", "يساعد اختيار مداخل المكمن والتحقق من الحواجز في الحد من الاتصال بالنطاقات غير المرغوبة."]
]

const DEPTHS := [
	["Surface", "السطح"],
	["230 m", "٢٣٠ م"],
	["1,200 m", "١٬٢٠٠ م"],
	["2,340 m", "٢٬٣٤٠ م"],
	["2,480 m", "٢٬٤٨٠ م"]
]

const ANATOMY_DIMENSIONS := [
	"Representative vertical well · depth compressed · radial dimensions exaggerated. Surface bore 17½ in, casing OD/ID 13⅜ / 12.415 in to 230 m. Intermediate bore 12¼ in, casing 9⅝ / 8.535 in to 1,200 m. Production bore 8½ in, casing 7 / 6.276 in to 2,480 m. Tubing 3½ / 2.992 in OD/ID. Perforations 2,340–2,420 m. Figures are illustrative.",
	"بئر عمودي تمثيلي بأعماق مضغوطة وأقطار مبالغ فيها بصرياً. الحفرة السطحية ١٧½ بوصة وغلافها ١٣⅜ / ١٢٫٤١٥ بوصة حتى ٢٣٠ م. الحفرة الوسطية ١٢¼ بوصة وغلافها ٩⅝ / ٨٫٥٣٥ بوصة حتى ١٬٢٠٠ م. حفرة الإنتاج ٨½ بوصة وغلافها ٧ / ٦٫٢٧٦ بوصة حتى ٢٬٤٨٠ م. أنبوب الإنتاج ٣½ / ٢٫٩٩٢ بوصة. الثقوب بين ٢٬٣٤٠ و٢٬٤٢٠ م."
]


const LECTURE_PAGES := {
	&"anatomy": "25, 34–55",
	&"tubulars": "35–38",
	&"liner": "39",
	&"packer": "40–48",
	&"sleeve": "49",
	&"safety": "50–51",
	&"check": "52–53",
	&"tree": "54–55",
	&"communication": "62–64, 75–79",
	&"compare": "17–33",
	&"follow": "25, 40–41, 49–55, 63–64"
}
