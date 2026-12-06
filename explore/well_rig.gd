extends Node3D

const STEEL := Color("#607d91")
const SILVER := Color("#b1c6d2")
const DARK_STEEL := Color("#334957")
const BRASS := Color("#dba357")
const CEMENT := Color("#92928d")
const RUBBER := Color("#9e473b")
const OIL := Color("#f3b654")
const GAS := Color("#be96dc")
const WATER := Color("#56bde7")
const FLOW_RED := Color("#ff7466")

var hotspots: Array[Dictionary] = []
var particles: Array[MeshInstance3D] = []
var flow_points := PackedVector3Array()
var fail_points := PackedVector3Array()
var active_parts: Dictionary = {}
var model: StringName
var variant := 0
var cutaway := true
var first_particle_position := Vector3.ZERO
var mechanism_progress := 0.0
var particle_density := 1.0
var _phase := 0.0
var _fluid_color := OIL
var _colors: Dictionary = {}
var _failed := false
var _built := false


static func add_stage(parent: Node3D) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0d1721")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c5d5e0")
	env.ambient_light_energy = 0.65
	world.environment = env
	parent.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -29, 8)
	key.light_color = Color("#fff0dc")
	key.light_energy = 1.25
	parent.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-21, 133, 0)
	rim.light_color = Color("#89c8f6")
	rim.light_energy = 0.9
	parent.add_child(rim)


func build(next_model: StringName, next_variant := 0, see_inside := true) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	hotspots.clear()
	particles.clear()
	active_parts.clear()
	flow_points.clear()
	fail_points.clear()
	_phase = 0.0
	_failed = false
	mechanism_progress = 0.0
	model = next_model
	variant = next_variant
	cutaway = see_inside
	match model:
		&"anatomy", &"follow":
			_full_well()
		&"tubulars":
			_tubulars()
		&"liner":
			_liner()
		&"packer":
			_packer()
		&"sleeve":
			_sleeve()
		&"safety":
			_safety()
		&"check":
			_check()
		&"tree":
			_tree(Vector3.ZERO, 1.0, true)
			flow_points = PackedVector3Array([Vector3(0, -2, 0), Vector3(0, 1.05, 0), Vector3(2.7, 1.05, 0)])
			fail_points = PackedVector3Array([Vector3(0, -2, 0), Vector3(0, 1.05, 0), Vector3(0.78, 1.05, 0)])
		&"communication":
			_communication()
		&"compare":
			_comparison()
	if model != &"anatomy" and model != &"follow":
		_grid(-3.65, 4.25, 0.5)
	for index in range(15):
		var particle := _sphere(Vector3.ZERO, 0.08 if model != &"follow" or index != 0 else 0.19, OIL, true)
		particles.append(particle)
	_built = true
	advance(0.0, 0.0, false, false)


func follow_reset() -> void:
	_phase = 0.0


func follow_progress() -> float:
	return fposmod(_phase, 1.0)


func advance(delta: float, progress: float, failed: bool, running: bool, exploded := false) -> void:
	if not _built:
		return
	mechanism_progress = clampf(progress, 0.0, 1.0)
	_failed = failed
	_animate_parts(exploded)
	if running:
		var speed := 0.060 if model == &"follow" else 0.22
		_phase += delta * speed
	var path := fail_points if failed and fail_points.size() >= 2 else flow_points
	var active := path.size() >= 2
	if model == &"sleeve":
		active = active and (mechanism_progress > 0.81 or failed)
	if model == &"safety" and (mechanism_progress < 0.80 or failed):
		path = PackedVector3Array([Vector3(0, -2.8, 0), Vector3(0, -0.05, 0)])
	if model == &"tree" and mechanism_progress < 0.78 and not failed:
		active = false
	if model == &"check" and mechanism_progress < 0.78 and not failed:
		active = false
	if model == &"packer" and not failed:
		active = mechanism_progress > 0.92
	if model == &"packer" and variant == 4:
		active = false
	for index in range(particles.size()):
		var drop := particles[index]
		var within_density := index < roundi(particle_density * particles.size())
		drop.visible = active and (within_density or (model == &"follow" and index == 0)) and (model != &"follow" or index == 0) and (not failed or index % 3 == 0)
		if drop.visible:
			var offset := 0.0 if model == &"follow" else float(index) / particles.size()
			drop.position = _path_position(path, fposmod(_phase + offset, 1.0))
			drop.material_override = _material(FLOW_RED if failed else _fluid_color, true)
			if index == 0:
				first_particle_position = drop.position


func _animate_parts(exploded: bool) -> void:
	var progress := mechanism_progress
	var expansion := 1.0 if exploded else 0.0
	match model:
		&"packer":
			var p := progress if variant != 4 else 0.0
			var anchoring := smoothstep(0.08, 0.53, p)
			var sealing := smoothstep(0.49, 0.91, p)
			var direction := -1.0 if variant == 1 else 1.0
			var setting: Node3D = active_parts["setting"]
			setting.position.y = -1.5 + direction * anchoring * 0.58 - expansion * 1.25
			setting.rotation.y = p * TAU * 1.5 if variant == 3 else 0.0
			var elastomer: Node3D = active_parts["element"]
			var radial := 1.0 + sealing * (0.25 if _failed else 0.65)
			elastomer.scale = Vector3(radial, 1.0 - sealing * 0.22, radial)
			elastomer.position.y = 0.51 + expansion * 0.7
			var compression: Node3D = active_parts["upper"]
			compression.position.y = 1.27 - sealing * 0.27 + expansion * 1.15
			for slip: Node3D in active_parts["slips"]:
				var base: Vector3 = slip.get_meta("home")
				slip.position = base + Vector3(base.x, 0, base.z).normalized() * (anchoring * 0.36 + expansion * 0.72)
			for piece: MeshInstance3D in active_parts["leak"]:
				piece.visible = _failed
		&"sleeve":
			var sleeve: Node3D = active_parts["sleeve"]
			var travel := 0.53 if _failed else 1.0
			sleeve.position.y = -0.94 + progress * travel * 0.94 + expansion * 0.85
			for port: MeshInstance3D in active_parts["ports"]:
				port.material_override = _material(OIL if progress > 0.81 and not _failed else STEEL)
		&"safety":
			var open_rate := 0.0 if _failed else progress
			var flapper: Node3D = active_parts["flapper"]
			flapper.rotation.z = open_rate * 1.53
			var tube: Node3D = active_parts["tube"]
			tube.position.y = 1.22 - open_rate * 0.78 + expansion * 1.15
			var spring: Node3D = active_parts["spring"]
			spring.scale.y = 1.0 - open_rate * 0.35
		&"check":
			var poppet: Node3D = active_parts["poppet"]
			poppet.position.y = -0.04 + (progress * 0.72 if not _failed else 0.11) + expansion * 1.2
		&"tree":
			var gate: Node3D = active_parts["gate"]
			gate.position.y = 1.05 + (0.53 * progress if not _failed else 0.08)
			var handle: MeshInstance3D = active_parts["handle"]
			handle.rotation.y = progress * PI if not _failed else 0.0
		&"liner":
			var hanger: Node3D = active_parts["hanger"]
			hanger.scale = Vector3(1.0 + progress * 0.16, 1, 1.0 + progress * 0.16)
		&"tubulars":
			var tubing: Node3D = active_parts["tubing"]
			tubing.position.y = progress * 0.75 + expansion * 0.90
		&"communication":
			for ray: MeshInstance3D in active_parts["rays"]:
				var restricted := _failed and int(ray.get_meta("index")) % 3 != 0
				ray.visible = not restricted and progress > 0.20
		&"anatomy", &"follow":
			active_parts["leak"].visible = _failed


func _path_position(path: PackedVector3Array, fraction: float) -> Vector3:
	var total := 0.0
	for index in range(1, path.size()):
		total += path[index - 1].distance_to(path[index])
	var travel := total * fraction
	for index in range(1, path.size()):
		var length := path[index - 1].distance_to(path[index])
		if length >= travel:
			return path[index - 1].lerp(path[index], travel / maxf(length, 0.001))
		travel -= length
	return path[-1]


func _full_well() -> void:
	_mark("Wellhead and tree", "رأس البئر والشجرة", "Surface valves control the route from tubing to production facilities.", "تتحكم الصمامات السطحية بمسار الجريان إلى منشآت الإنتاج.", Vector3(1.55, 7.0, 0))
	_tree(Vector3(0, 6.10, 0), 0.78)
	_box(Vector3(0, 5.65, 0), Vector3(8.5, 0.35, 5.0), Color("#374045"))
	_box(Vector3(-3.1, 5.9, -0.7), Vector3(1.45, 0.35, 0.95), DARK_STEEL)
	var layers := [
		[4.1, 2.75, Color("#505257")], [1.1, 3.25, Color("#514743")],
		[-2.05, 3.0, Color("#484951")], [-4.50, 1.55, Color("#524154")],
		[-6.0, 1.45, Color("#6b5038")], [-7.66, 1.8, Color("#3b5569")]
	]
	for layer: Array in layers:
		_formation(float(layer[0]), float(layer[1]), layer[2], 4.0)
	_shell(0.0, 0.92, 2.26, 1.05, 1.20, CEMENT, true)
	_shell(0.0, 0.92, 2.26, 0.93, 1.05, STEEL, true)
	_shell(0.0, -1.01, 6.14, 0.73, 0.84, CEMENT, true)
	_shell(0.0, -1.01, 6.14, 0.61, 0.73, SILVER, true)
	_shell(0.0, -1.34, 14.1, 0.50, 0.59, CEMENT, true)
	_shell(0.0, -1.34, 14.1, 0.41, 0.50, STEEL, true)
	_shell(0.0, -0.87, 13.24, 0.17, 0.29, Color("#65b8cc"), true)
	_shell(0.0, -4.75, 0.53, 0.30, 0.43, RUBBER, true)
	_shell(0.0, -4.43, 0.23, 0.26, 0.41, BRASS, true)
	_shell(0.0, -1.95, 0.52, 0.28, 0.40, BRASS, true)
	_shell(0.0, 3.46, 0.63, 0.27, 0.42, BRASS, true)
	for height in [-6.10, -6.53, -6.97]:
		_beam(Vector3(0.40, height, 0.17), Vector3(2.60, height, 1.10), 0.035, BRASS, true)
	active_parts["leak"] = _beam(Vector3(0.37, -5.32, 0.21), Vector3(0.63, -3.52, 0.33), 0.044, FLOW_RED, true)
	_mark("Surface casing", "الغلاف السطحي", "Larger shallow casing protects and supports the near-surface section.", "يحمي الغلاف السطحي الأكبر المقطع الضحل ويدعمه.", Vector3(-1.0, 1.22, 0.0))
	_mark("Intermediate casing", "الغلاف الوسطي", "The intermediate string separates the next borehole section.", "يعزل الغلاف الوسطي مقطع الحفرة التالي.", Vector3(-0.85, -0.20, 0.0))
	_mark("Production casing", "غلاف الإنتاج", "Cemented production casing provides a pressure-containing barrier through the completion.", "يوفر غلاف الإنتاج المُسمنت حاجزاً محتوياً للضغط عبر الإكمال.", Vector3(-0.62, -3.03, 0.0))
	_mark("Cement sheath", "الغلاف الإسمنتي", "Cement fills the space outside casing where placed and supports zonal isolation.", "يملأ الإسمنت الفراغ خارج الغلاف ويسهم في عزل الطبقات.", Vector3(-0.94, -2.23, -0.20))
	_mark("Tubing and annulus", "الأنبوب والفراغ الحلقي", "The annulus is the space outside tubing and inside production casing.", "الفراغ الحلقي هو الحيز خارج أنبوب الإنتاج وداخل الغلاف.", Vector3(0.23, 0.5, 0.0))
	_mark("Production packer", "عازل الإنتاج", "A packer anchors and seals the tubing–casing annulus.", "يثبت العازل ويعزل الفراغ الحلقي بين الأنبوب والغلاف.", Vector3(0.0, -4.70, 0.08))
	_mark("Sliding sleeve", "الكم المنزلق", "Aligned ports can provide tubing–annulus communication.", "تتيح الفتحات المتحاذية الاتصال بين الأنبوب والفراغ الحلقي.", Vector3(0.12, -1.95, 0.05))
	_mark("Safety valve", "صمام الأمان", "A subsurface safety valve can isolate the tubing below the wellhead.", "يمكن لصمام الأمان تحت السطحي عزل الأنبوب أسفل رأس البئر.", Vector3(0.0, 3.46, 0.07))
	_mark("Perforated interval", "المقطع المثقب", "Communication paths cross the casing and cement into the productive interval.", "تعبر مسارات الاتصال الغلاف والإسمنت إلى المقطع المنتج.", Vector3(1.28, -6.52, 0.46))
	_mark("Gas zone", "نطاق الغاز", "Purple represents a schematic gas-bearing interval.", "يمثل البنفسجي نطاقاً تخطيطياً حاملاً للغاز.", Vector3(-2.0, -4.47, -0.4))
	_mark("Oil zone", "نطاق النفط", "Gold represents the oil-bearing target interval.", "يمثل الذهبي المقطع النفطي المستهدف.", Vector3(-2.0, -5.97, -0.4))
	_mark("Water zone", "نطاق الماء", "Blue represents a schematic water-bearing interval.", "يمثل الأزرق نطاقاً تخطيطياً حاملاً للماء.", Vector3(-2.1, -7.63, -0.4))
	flow_points = PackedVector3Array([Vector3(3.15, -6.53, 1.22), Vector3(0, -6.53, 0), Vector3(0, 6.92, 0), Vector3(2.11, 6.92, 0)])
	fail_points = PackedVector3Array([Vector3(3.15, -6.53, 1.22), Vector3(0.37, -6.53, 0.21), Vector3(0.55, -3.34, 0.30), Vector3(0.54, 4.3, 0.3)])


func _tubulars() -> void:
	_formation(-0.32, 5.86, Color("#454c53"), 2.15)
	_shell(0, -0.28, 5.6, 1.19, 1.47, CEMENT)
	_shell(0, -0.28, 5.5, 0.92, 1.19, STEEL)
	_shell(0, 2.31, 0.45, 1.12, 1.27, SILVER)
	var tubing := Node3D.new()
	add_child(tubing)
	active_parts["tubing"] = tubing
	_shell(0, 0, 5.72, 0.37, 0.60, Color("#62b5cc"), false, tubing)
	_shell(0, 1.48, 0.50, 0.56, 0.70, BRASS, false, tubing)
	_shell(0, -1.68, 0.50, 0.56, 0.70, BRASS, false, tubing)
	_mark("Production tubing", "أنبوب الإنتاج", "The inner string carries produced fluids.", "ينقل الأنبوب الداخلي الموائع المنتجة.", Vector3(0.23, 0.63, 0.28))
	_mark("Connection collar", "طوق الوصل", "The widened collar represents a connection between joints.", "يمثل الطوق الموسع وصلة بين مقاطع الأنبوب.", Vector3(0.35, 1.47, 0.33))
	_mark("Casing and cement", "الغلاف والإسمنت", "The annulus lies between tubing and the cemented casing.", "يقع الفراغ الحلقي بين أنبوب الإنتاج والغلاف المُسمنت.", Vector3(-0.95, -0.32, 0.15))
	flow_points = _vertical()
	fail_points = PackedVector3Array([Vector3(0, -2.85, 0), Vector3(0, -0.5, 0), Vector3(0.80, -0.5, 0.29), Vector3(0.80, 2.85, 0.29)])


func _liner() -> void:
	_shell(0, 1.17, 3.65, 1.04, 1.25, STEEL)
	_shell(0, -0.94, 4.3, 0.60, 0.80, SILVER)
	_shell(0, 2.80, 0.35, 1.24, 1.42, BRASS)
	_shell(0, -2.81, 0.37, 0.78, 0.95, BRASS)
	_shell(0, -1.78, 2.48, 0.81, 1.0, CEMENT)
	var hanger := Node3D.new()
	add_child(hanger)
	active_parts["hanger"] = hanger
	_shell(0, 0.55, 0.34, 0.77, 0.96, BRASS, false, hanger)
	_shell(0, 0.95, 0.30, 0.78, 0.98, RUBBER, false, hanger)
	_teeth(hanger, 0.89, 0.50, 8, 0.21, BRASS)
	_mark("Preceding casing", "الغلاف السابق", "The outer string carries the liner through its overlap and hanger.", "يحمل الغلاف الخارجي الغلاف المعلّق عبر منطقة التداخل والحامل.", Vector3(-0.91, 2.0, 0))
	_mark("Liner hanger", "حامل الغلاف المعلّق", "The hanger transfers liner weight to the preceding casing.", "ينقل الحامل وزن الغلاف المعلّق إلى الغلاف السابق.", Vector3(0.73, 0.55, 0.20))
	_mark("Liner-top seal", "إحكام قمة الغلاف", "This barrier closes the flow path across the overlap.", "يغلق هذا الحاجز مسار الجريان عبر منطقة التداخل.", Vector3(0.63, 0.95, 0.28))
	_mark("Liner shoe", "حذاء الغلاف", "The shoe is the lower end of the liner string.", "الحذاء هو الطرف السفلي لسلسلة الغلاف المعلّق.", Vector3(0.55, -2.84, 0.21))
	flow_points = _vertical()
	fail_points = PackedVector3Array([Vector3(0.89, -2.60, 0.19), Vector3(0.89, 0.70, 0.19), Vector3(0.55, 1.3, 0.11), Vector3(0.55, 2.9, 0.10)])


func _packer() -> void:
	_shell(0, -0.05, 5.5, 1.38, 1.54, STEEL)
	_shell(0, 0, 5.85, 0.27, 0.54, SILVER)
	var element := Node3D.new()
	add_child(element)
	_shell(0, 0, 0.66, 0.54, 0.84, RUBBER, false, element)
	for local_y in [-0.34, 0.34]:
		_shell(0, local_y, 0.13, 0.54, 0.89, BRASS, false, element)
	var setting := Node3D.new()
	add_child(setting)
	_shell(0, 0.24, 0.90, 0.55, 0.95, BRASS, false, setting, 0.67)
	if variant == 2:
		_shell(0, -0.57, 0.62, 0.55, 0.88, STEEL, false, setting)
		_shell(0, -0.91, 0.14, 0.55, 0.92, RUBBER, false, setting)
	elif variant == 3:
		_spring(setting, 0.72, -0.74, 0.64, 4, 0.06, SILVER)
	elif variant != 4:
		_teeth(setting, 0.73, -0.72, 8, 0.41, DARK_STEEL)
	var upper := Node3D.new()
	add_child(upper)
	_shell(0, 0, 0.31, 0.55, 0.91, SILVER, false, upper)
	active_parts["element"] = element
	active_parts["setting"] = setting
	active_parts["upper"] = upper
	active_parts["slips"] = _teeth(self, 0.86, -0.76, 7, 0.48, BRASS)
	var leak_a := _beam(Vector3(1.10, -1.60, 0.19), Vector3(1.28, 0.34, 0.26), 0.029, FLOW_RED, true)
	var leak_b := _beam(Vector3(1.28, 0.34, 0.26), Vector3(1.15, 1.58, 0.38), 0.029, FLOW_RED, true)
	active_parts["leak"] = [leak_a, leak_b]
	_mark("Mandrel", "العمود المركزي", "The central bore remains open for tubing flow.", "يبقى المجرى المركزي مفتوحاً لجريان أنبوب الإنتاج.", Vector3(0.29, 2.18, 0.05))
	_mark("Packing element", "عنصر الإحكام", "The elastomer spreads against casing to isolate the annulus.", "يتمدد العنصر المطاطي نحو الغلاف لعزل الفراغ الحلقي.", Vector3(0.54, 0.57, 0.45))
	_mark("Anchoring slips", "لقم التثبيت", "The tapered cone drives the slips outward against the casing.", "يدفع المخروط اللقم للخارج باتجاه الغلاف.", Vector3(0.73, -0.75, 0.32))
	_mark("Setting mechanism", "آلية الضبط", "The setting assembly transfers axial motion to the cone and element.", "تنقل مجموعة الضبط الحركة المحورية إلى المخروط وعنصر الإحكام.", Vector3(0.54, -1.62, 0.37))
	flow_points = _vertical()
	fail_points = PackedVector3Array([Vector3(1.13, -2.83, 0.30), Vector3(1.29, 0.44, 0.26), Vector3(1.14, 2.75, 0.30)])


func _sleeve() -> void:
	_shell(0, 1.15, 2.89, 0.75, 1.06, STEEL)
	_shell(0, -1.72, 1.8, 0.75, 1.06, STEEL)
	_shell(0, 0, 0.14, 0.74, 1.05, SILVER)
	var sleeve := Node3D.new()
	add_child(sleeve)
	_shell(0, 0.90, 1.65, 0.42, 0.73, BRASS, false, sleeve)
	_shell(0, -1.04, 1.59, 0.42, 0.73, BRASS, false, sleeve)
	_shell(0, 1.83, 0.16, 0.73, 0.94, RUBBER, false, sleeve)
	_shell(0, -1.93, 0.14, 0.73, 0.94, RUBBER, false, sleeve)
	active_parts["sleeve"] = sleeve
	var ports: Array[MeshInstance3D] = []
	for angle in [0.18, 0.78, 2.58, 3.34, 4.04, 4.81, 5.45]:
		var x := cos(float(angle))
		var z := sin(float(angle))
		var bar := _box(Vector3(x, -0.53, z), Vector3(0.31, 0.41, 0.12), STEEL)
		bar.rotation.y = -float(angle)
		ports.append(bar)
	active_parts["ports"] = ports
	_mark("Sliding inner sleeve", "الكم الداخلي المنزلق", "Axial movement aligns, masks or partially covers the ports.", "تحاذي الحركة المحورية الفتحات أو تسدها كلياً أو جزئياً.", Vector3(0.49, 1.07, 0.27))
	_mark("Circulation ports", "فتحات الدوران", "Communication opens when sleeve and housing windows coincide.", "ينفتح الاتصال عند تطابق نوافذ الكم مع الجسم.", Vector3(0.83, -0.48, 0.28))
	_mark("Seal stacks", "مجموعات الإحكام", "The seals flank the communication openings.", "تقع موانع التسرب على جانبي فتحات الاتصال.", Vector3(-0.55, -1.88, 0.30))
	flow_points = PackedVector3Array([Vector3(0, -2.47, 0), Vector3(0, -0.53, 0), Vector3(2.54, -0.53, 0.55)])
	fail_points = PackedVector3Array([Vector3(0, -2.45, 0), Vector3(0, -0.53, 0), Vector3(1.35, -0.53, 0.30)])


func _safety() -> void:
	_shell(0, 0, 5.58, 0.78, 1.06, STEEL)
	_shell(0, -0.20, 0.18, 0.52, 0.81, BRASS)
	var pivot := Node3D.new()
	pivot.position = Vector3(-0.54, -0.06, 0)
	add_child(pivot)
	_cylinder(Vector3(0.54, 0, 0), 0.56, 0.12, BRASS, pivot)
	_cylinder(Vector3(0.0, 0, 0), 0.11, 0.26, DARK_STEEL, pivot).rotation.x = PI / 2
	active_parts["flapper"] = pivot
	var tube := Node3D.new()
	add_child(tube)
	_shell(0, 0.30, 1.92, 0.44, 0.60, SILVER, false, tube)
	_shell(0, 0.72, 0.24, 0.60, 0.83, BRASS, false, tube)
	active_parts["tube"] = tube
	var spring_holder := Node3D.new()
	spring_holder.position.y = 0.43
	add_child(spring_holder)
	_spring(spring_holder, 0.69, 0.0, 1.22, 7, 0.032, BRASS)
	active_parts["spring"] = spring_holder
	_beam(Vector3(1.38, 2.7, 0.11), Vector3(1.38, 0.71, 0.11), 0.052, WATER)
	_beam(Vector3(1.38, 0.71, 0.11), Vector3(0.86, 0.71, 0.11), 0.052, WATER)
	_mark("Flapper and seat", "القلاب والمقعد", "The hinged flapper lands on the seat to block tubing flow.", "يستقر القلاب المفصلي على المقعد ليغلق جريان الأنبوب.", Vector3(0.07, -0.15, 0.24))
	_mark("Flow tube", "أنبوب الجريان", "The translated tube holds the flapper off the seat while open.", "يبقي الأنبوب المتحرك القلاب بعيداً عن المقعد عند الفتح.", Vector3(0.44, 1.2, 0.23))
	_mark("Return spring", "نابض الإرجاع", "Stored spring force assists retraction after loss of control pressure.", "تساعد قوة النابض المخزنة في السحب عند فقدان ضغط التحكم.", Vector3(-0.54, 0.69, 0.24))
	_mark("Control line", "خط التحكم", "The blue line represents a hydraulic control connection.", "يمثل الخط الأزرق وصلة تحكم هيدروليكية.", Vector3(1.38, 1.54, 0.11))
	flow_points = _vertical()


func _check() -> void:
	_shell(0, 0.22, 4.66, 0.79, 1.08, STEEL)
	_shell(0, -0.19, 0.22, 0.39, 0.84, BRASS)
	var poppet := Node3D.new()
	add_child(poppet)
	_cylinder(Vector3.ZERO, 0.57, 0.33, BRASS, poppet, 0.27)
	_beam(Vector3.ZERO, Vector3(0, 1.18, 0), 0.11, SILVER, false, poppet)
	active_parts["poppet"] = poppet
	_spring(self, 0.50, 0.55, 1.26, 6, 0.038, SILVER)
	_shell(0, -2.26, 0.64, 0.27, 0.84, BRASS, false, self, 0.84)
	_shell(0, -2.60, 0.19, 0.42, 0.98, SILVER)
	_mark("Check poppet", "سدادة عدم الرجوع", "Positive forward differential lifts the poppet away from the seat.", "يرفع فرق الضغط الأمامي السدادة بعيداً عن المقعد.", Vector3(0.35, 0.21, 0.17))
	_mark("Check seat", "مقعد الصمام", "Reverse differential and spring force move the poppet toward the seat.", "يدفع فرق الضغط العكسي وقوة النابض السدادة نحو المقعد.", Vector3(-0.59, -0.20, 0.20))
	_mark("Choke throat", "عنق الخانق", "A separate constriction restricts flow. This illustration gives no quantitative choke model.", "يحد تضيق منفصل من الجريان. لا يقدم الرسم نموذجاً كمياً للخانق.", Vector3(0.29, -2.28, 0.28))
	flow_points = _vertical()
	fail_points = PackedVector3Array([Vector3(0, 2.68, 0), Vector3(0, -0.18, 0), Vector3(0, -2.64, 0)])


func _tree(origin: Vector3, size: float, detail := false) -> void:
	var assembly := Node3D.new()
	add_child(assembly)
	assembly.position = origin
	assembly.scale = Vector3.ONE * size
	_cylinder(Vector3(0, -1.5 if detail else -0.24, 0), 1.05, 0.29, DARK_STEEL, assembly)
	var stem_bottom := -1.95 if detail else -0.45
	_shell(0, (stem_bottom + 2.12) * 0.5, 2.12 - stem_bottom, 0.30, 0.49, STEEL, false, assembly)
	for y in [0.0, 1.05, 2.05]:
		_box(Vector3(0, y, 0), Vector3(1.21, 0.54, 0.91), DARK_STEEL, assembly)
		_cylinder(Vector3(0.0, y + 0.36, 0), 0.63, 0.13, BRASS, assembly)
	_beam(Vector3(0.3, 1.05, 0), Vector3(2.69, 1.05, 0), 0.27, STEEL, false, assembly)
	_beam(Vector3(0, 1.05, 0), Vector3(-1.52, 1.05, 0), 0.19, STEEL, false, assembly)
	_box(Vector3(1.27, 1.05, 0), Vector3(0.65, 0.82, 0.72), STEEL, assembly)
	_beam(Vector3(2.64, 1.05, 0), Vector3(2.78, 1.05, 0), 0.39, SILVER, false, assembly)
	_box(Vector3(-1.47, 1.05, 0), Vector3(0.20, 0.64, 0.67), BRASS, assembly)
	_beam(Vector3(1.25, 1.4, 0), Vector3(1.25, 2.04, 0), 0.09, SILVER, false, assembly)
	var wheel := _torus(Vector3(1.25, 2.04, 0), 0.34, 0.43, BRASS, assembly)
	_beam(Vector3(1.25, 2.04, -0.30), Vector3(1.25, 2.04, 0.30), 0.036, BRASS, false, assembly)
	_beam(Vector3(0.91, 2.04, 0), Vector3(1.59, 2.04, 0), 0.036, BRASS, false, assembly)
	var gate := _box(Vector3(1.26, 1.05, 0.18), Vector3(0.15, 0.45, 0.46), BRASS, assembly)
	if detail:
		if cutaway:
			for y in [0.0, 1.05, 2.05]:
				_box(Vector3(0, y, 0.49), Vector3(0.54, 0.24, 0.10), WATER, assembly)
			_box(Vector3(1.84, 1.05, 0.28), Vector3(1.21, 0.10, 0.08), WATER, assembly)
		active_parts["gate"] = gate
		active_parts["handle"] = wheel
		_mark("Tubing head", "رأس أنبوب الإنتاج", "The head supports the tubing string and connects it to the tree.", "يدعم الرأس أنبوب الإنتاج ويربطه بالشجرة.", Vector3(-0.56, -1.48, 0.15))
		_mark("Master valve", "الصمام الرئيسي", "The master valve controls the main vertical bore.", "يتحكم الصمام الرئيسي بالمجرى الرأسي الأساسي.", Vector3(0.0, 0.03, 0.47))
		_mark("Wing valve", "الصمام الجناحي", "The wing valve controls the route toward the production outlet.", "يتحكم الصمام الجناحي بالمسار نحو مخرج الإنتاج.", Vector3(1.38, 1.29, 0.27))
		_mark("Production outlet", "مخرج الإنتاج", "The outlet represents the route to surface handling facilities.", "يمثل المخرج المسار نحو منشآت المعالجة السطحية.", Vector3(2.65, 1.04, 0.18))


func _communication() -> void:
	_formation(0, 5.81, Color("#5c4939"), 3.22)
	_shell(0, 0, 5.8, 0.65, 0.90, CEMENT)
	_shell(0, 0, 5.8, 0.43, 0.65, STEEL)
	var rays: Array[MeshInstance3D] = []
	var index := 0
	for y in [-1.61, -0.78, 0.08, 0.92, 1.76]:
		for angle in [0.21, 1.40, 2.5, 3.8]:
			var direction := Vector3(cos(float(angle)), 0, sin(float(angle)))
			var point := Vector3(0, float(y), 0)
			var passage := _beam(point + direction * 0.42, point + direction * 2.89, 0.05, OIL, true)
			passage.set_meta("index", index)
			rays.append(passage)
			index += 1
	active_parts["rays"] = rays
	_mark("Reservoir rock", "صخر المكمن", "Reservoir fluid flows through connected pore space.", "يجري مائع المكمن عبر المسام المتصلة.", Vector3(-1.86, 0.9, 0.18))
	_mark("Cased and cemented bore", "حفرة مغلفة ومُسمنتة", "Casing and cement isolate intervals without engineered communication paths.", "يعزل الغلاف والإسمنت المقاطع ما لم توجد مسارات اتصال هندسية.", Vector3(-0.70, 2.17, 0.20))
	_mark("Communication paths", "مسارات الاتصال", "The schematic shows fluid entry paths through the completed barrier.", "يوضح الرسم مسارات دخول المائع عبر حاجز الإكمال.", Vector3(1.52, -0.76, 0.41))
	flow_points = PackedVector3Array([Vector3(2.92, -0.78, 0.64), Vector3(0, -0.78, 0), Vector3(0, 2.6, 0)])
	fail_points = PackedVector3Array([Vector3(2.92, 0.92, 0.64), Vector3(0, 0.92, 0), Vector3(0, 2.6, 0)])


func _comparison() -> void:
	_formation(2.02, 1.64, Color("#414553"), 2.4)
	_formation(0.05, 2.24, Color("#63503d"), 2.4)
	_formation(-2.24, 2.21, Color("#384c5f"), 2.4)
	_shell(0, 1.88, 1.76, 0.66, 0.97, STEEL)
	_shell(0, 0.45, 4.46, 0.16, 0.32, SILVER)
	_shell(0, 1.10, 0.26, 0.31, 0.72, RUBBER)
	var interval_rows: Array[float] = [0.35, -0.33]
	match variant:
		0:
			interval_rows = [0.4, -0.48, -1.60, -2.50]
		1, 4:
			_shell(0, -1.11, 4.01, 0.62, 0.88, CEMENT)
			_shell(0, -1.11, 4.01, 0.48, 0.68, STEEL)
		2:
			_shell(0, -1.20, 4.02, 0.48, 0.61, BRASS)
			for row in range(17):
				_shell(0, -2.82 + float(row) * 0.205, 0.05, 0.61, 0.72, SILVER)
			interval_rows = [0.5, -0.32, -1.19, -2.15]
		3:
			_shell(0, -1.04, 3.78, 0.54, 0.70, CEMENT)
			_shell(0, -1.04, 3.78, 0.39, 0.55, BRASS)
			_shell(0, 0.79, 0.22, 0.55, 0.72, RUBBER)
		5, 6:
			_shell(0, -1.06, 3.93, 0.56, 0.73, STEEL)
			_shell(0, -0.88, 0.21, 0.31, 0.69, RUBBER)
			_beam(Vector3(0.23, -2.47, 0.32), Vector3(0.23, 2.70, 0.32), 0.11, WATER)
			interval_rows = [0.31, -0.29, -1.58, -2.12]
			if variant == 6:
				_shell(0, 0.09, 0.18, 0.31, 0.67, RUBBER)
				interval_rows = [0.65, 0.31, -0.28, -0.53, -1.58, -2.12]
	for y in interval_rows:
		var c := WATER if y < -1.0 else OIL
		_beam(Vector3(2.18, y, 0.86), Vector3(0.18, y, 0.07), 0.046, c, true)
		_beam(Vector3(-1.97, y, -0.66), Vector3(-0.18, y, -0.07), 0.046, c, true)
	_mark("Entry interval", "مقطع الدخول", "The bright paths represent where fluids can enter the well architecture.", "توضح المسارات الساطعة مكان دخول الموائع إلى البئر.", Vector3(1.35, 0.39, 0.42))
	_mark("Isolation barrier", "حاجز العزل", "Sealing and casing features can limit flow between selected intervals.", "يمكن لعناصر الإحكام والغلاف الحد من الاتصال بين المقاطع.", Vector3(0.47, 1.11, 0.10))
	flow_points = PackedVector3Array([Vector3(2.18, 0.35, 0.86), Vector3(0, 0.35, 0), Vector3(0, 2.67, 0)])


func _vertical() -> PackedVector3Array:
	return PackedVector3Array([Vector3(0, -2.8, 0), Vector3(0, 2.8, 0)])


func _mark(en: String, ar: String, details_en: String, details_ar: String, at: Vector3) -> void:
	hotspots.append({"en": en, "ar": ar, "details_en": details_en, "details_ar": details_ar, "position": at})


func _formation(y: float, height: float, color: Color, radius: float) -> void:
	var small_radius := 0.86 if model == &"compare" else 1.10
	_shell(0, y, height, small_radius, radius, color, true)
	for line in range(1, 4):
		var contour_y := y - height * 0.5 + float(line) * height * 0.25
		_shell(0, contour_y, 0.021, small_radius + 0.008, radius + 0.008, color.lightened(0.11), true)


func _grid(y: float, radius: float, step: float) -> void:
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES, _material(Color("#233445"), true))
	var count := int(radius / step)
	for index in range(-count, count + 1):
		var coordinate := float(index) * step
		lines.surface_add_vertex(Vector3(coordinate, y, -radius))
		lines.surface_add_vertex(Vector3(coordinate, y, radius))
		lines.surface_add_vertex(Vector3(-radius, y, coordinate))
		lines.surface_add_vertex(Vector3(radius, y, coordinate))
	lines.surface_end()
	_mesh(lines, Vector3.ZERO, null, self)


func _teeth(parent: Node3D, radius: float, y: float, count: int, height: float, color: Color) -> Array[MeshInstance3D]:
	var teeth: Array[MeshInstance3D] = []
	for index in range(count):
		var angle := float(index) * TAU / count
		var at := Vector3(cos(angle) * radius, y, sin(angle) * radius)
		var slip := _box(at, Vector3(0.22, height, 0.32), color, parent)
		slip.rotation.y = -angle
		slip.rotation.z = -0.14
		slip.set_meta("home", at)
		teeth.append(slip)
	return teeth


func _spring(parent: Node3D, radius: float, start_y: float, height: float, turns: int, thickness: float, color: Color) -> void:
	var points := turns * 12
	for index in range(points):
		var a := float(index) / points
		var b := float(index + 1) / points
		var first := Vector3(cos(a * TAU * turns) * radius, start_y + a * height, sin(a * TAU * turns) * radius)
		var last := Vector3(cos(b * TAU * turns) * radius, start_y + b * height, sin(b * TAU * turns) * radius)
		_beam(first, last, thickness, color, false, parent)


func _shell(x: float, y: float, height: float, inner: float, outer: float, color: Color, always_section := false, parent: Node3D = self, top_outer := 0.0) -> MeshInstance3D:
	var start := 2.12 if cutaway or always_section else 0.0
	var end := TAU + 0.14 if cutaway or always_section else TAU
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := height * 0.5
	var top_radius := top_outer if top_outer > 0.0 else outer
	var slices := 32
	for index in range(slices):
		var a := Vector2.from_angle(lerpf(start, end, float(index) / slices))
		var b := Vector2.from_angle(lerpf(start, end, float(index + 1) / slices))
		var iat := Vector3(a.x * inner, top, a.y * inner)
		var ibt := Vector3(b.x * inner, top, b.y * inner)
		var iab := Vector3(a.x * inner, -top, a.y * inner)
		var ibb := Vector3(b.x * inner, -top, b.y * inner)
		var oat := Vector3(a.x * top_radius, top, a.y * top_radius)
		var obt := Vector3(b.x * top_radius, top, b.y * top_radius)
		var oab := Vector3(a.x * outer, -top, a.y * outer)
		var obb := Vector3(b.x * outer, -top, b.y * outer)
		_quad(builder, oat, obt, obb, oab)
		_quad(builder, ibt, iat, iab, ibb)
		_quad(builder, iat, ibt, obt, oat)
		_quad(builder, oab, obb, ibb, iab)
		if index == 0 and end - start < TAU:
			_quad(builder, oat, oab, iab, iat)
		if index == slices - 1 and end - start < TAU:
			_quad(builder, obt, ibt, ibb, obb)
	builder.generate_normals()
	return _mesh(builder.commit(), Vector3(x, y, 0), _material(color), parent)


func _quad(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		builder.add_vertex(point)


func _beam(a: Vector3, b: Vector3, radius: float, color: Color, glow := false, parent: Node3D = self) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = a.distance_to(b)
	shape.radial_segments = 8
	shape.rings = 0
	var segment := _mesh(shape, (a + b) * 0.5, _material(color, glow), parent)
	segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return segment


func _cylinder(at: Vector3, radius: float, height: float, color: Color, parent: Node3D, bottom_radius := 0.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = bottom_radius if bottom_radius > 0.0 else radius
	shape.height = height
	shape.radial_segments = 24
	shape.rings = 0
	return _mesh(shape, at, _material(color), parent)


func _box(at: Vector3, dimensions: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dimensions
	return _mesh(shape, at, _material(color), parent)


func _sphere(at: Vector3, radius: float, color: Color, glow := false) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 8
	shape.rings = 4
	return _mesh(shape, at, _material(color, glow), self)


func _torus(at: Vector3, inner: float, outer: float, color: Color, parent: Node3D) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 22
	shape.ring_segments = 8
	return _mesh(shape, at, _material(color), parent)


func _mesh(shape: Mesh, at: Vector3, material: Material, parent: Node3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


func _material(color: Color, glow := false) -> StandardMaterial3D:
	var key := Vector2i(color.to_rgba32(), int(glow))
	if _colors.has(key):
		return _colors[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.49
	material.metallic = 0.36 if color in [STEEL, SILVER, DARK_STEEL, BRASS] else 0.07
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_colors[key] = material
	return material
