extends Control

const Model = preload("res://experiment/model.gd")
const Lectures = preload("res://experiment/lecture_charts.gd")
const PAPER := Color("#101b28")
const LINES := Color("#26394a")
const WHITE := Color("#d9e5ee")
const MUTED := Color("#8ba4b6")
const GOLD := Color("#dfad5b")
const CYAN := Color("#54b5ed")
const GREEN := Color("#57c896")
const RED := Color("#e47a72")
const STEEL := Color("#768da1")
const DARK_STEEL := Color("#344d63")

var lab := 0
var state: Dictionary = {}
var show_chart := false
var show_baseline := false
var animate := true
var animation_enabled := true
var guide_progress := 1.0
var time := 0.0
var guide := -1.0
var travel := 0.0
var arabic := false

func _ready() -> void:
	resized.connect(queue_redraw)
	mouse_exited.connect(_clear_guide)

func _process(delta: float) -> void:
	var target := float(state.get("travel", state.get("opening", 0.0)))
	var previous := travel
	travel = move_toward(travel, target, delta * 1.35) if animation_enabled else target
	if animate and not show_chart:
		time += delta
		queue_redraw()
	elif not show_chart and not is_equal_approx(previous, travel):
		queue_redraw()
	if show_chart and guide_progress < 1.0:
		guide_progress = minf(1.0, guide_progress + delta * 1.35)
		queue_redraw()

func update_lab(index: int, result: Dictionary, chart: bool, baseline: bool) -> void:
	if chart and index in [3, 4] and bool(result.get("guided", false)):
		var input_changed: bool = result.get("chart_input") != state.get("chart_input")
		var guide_changed: bool = result.get("guided") != state.get("guided")
		if animation_enabled and (lab != index or not show_chart or input_changed or guide_changed):
			guide_progress = 0.0
		elif not animation_enabled:
			guide_progress = 1.0
	lab = index
	state = result
	show_chart = chart
	show_baseline = baseline
	mouse_default_cursor_shape = CURSOR_CROSS if chart else CURSOR_ARROW
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if show_chart and (event is InputEventMouseMotion or event is InputEventMouseButton):
		guide = clampf((event.position.x - 60.0) / maxf(1.0, size.x - 95.0), 0.0, 1.0)
		queue_redraw()
	if show_chart and event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
			guide = clampf(maxf(guide, 0.0) + (-0.02 if event.keycode == KEY_LEFT else 0.02), 0.0, 1.0)
			queue_redraw()
			accept_event()

func _clear_guide() -> void:
	guide = -1.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for x in range(0, int(size.x), 24):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(LINES, 0.43))
	for y in range(0, int(size.y), 24):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(LINES, 0.43))
	if state.is_empty():
		_label(_local("Choose values within the model domain.", "اختر قيمًا ضمن مجال النموذج."), Vector2(20, size.y * 0.5), WHITE, 17)
		return
	if show_chart:
		if lab in [3, 4]:
			_draw_lecture_chart()
		else:
			_draw_chart()
		return
	var scale_factor := minf(size.x / 600.0, size.y / 340.0)
	var drawing_size := Vector2(600, 340) * scale_factor
	draw_set_transform((size - drawing_size) / 2.0, 0.0, Vector2.ONE * scale_factor)
	match lab:
		0: _draw_packer()
		1: _draw_valve()
		2: _draw_radial()
		3, 4: _draw_interval()
		5: _draw_rates()
	draw_set_transform(Vector2.ZERO)

func _draw_packer() -> void:
	_label(_local("CASING", "البطانة"), Vector2(39, 51), MUTED)
	_label(_local("PISTON", "المكبس"), Vector2(393, 123), MUTED)
	_label(_local("SEAL ELEMENT", "عنصر العزل"), Vector2(393, 232), MUTED)
	draw_line(Vector2(150, 46), Vector2(220, 57), MUTED, 1.0)
	draw_line(Vector2(380, 118), Vector2(335, 139 + travel * 42), MUTED, 1.0)
	draw_line(Vector2(380, 228), Vector2(340, 228), MUTED, 1.0)
	_tube(Rect2(212, 38, 16, 264), STEEL)
	_tube(Rect2(372, 38, 16, 264), STEEL)
	draw_rect(Rect2(228, 38, 144, 264), Color("#1e3345"), true)
	_tube(Rect2(263, 63, 74, 202), DARK_STEEL)
	var piston_y := 123.0 + travel * 43.0
	draw_rect(Rect2(263, 67, 74, piston_y - 67), Color(CYAN, 0.38), true)
	var arrow_length := clampf(absf(float(state.differential)) / 25.0, 15.0, 54.0)
	if float(state.differential) > 0.0:
		_arrow(Vector2(300, 85), Vector2(300, 85 + arrow_length), CYAN)
	elif float(state.differential) < 0.0:
		_arrow(Vector2(300, 207), Vector2(300, 207 - arrow_length), RED)
	_tube(Rect2(258, piston_y, 84, 20), STEEL)
	_tube(Rect2(289, piston_y + 20.0, 22, 73.0 - travel * 43.0), DARK_STEEL)
	var seal_width := 78.0 + 66.0 * travel
	var seal_color := GREEN if bool(state.sealed) else GOLD
	_tube(Rect2(300.0 - seal_width / 2.0, 213, seal_width, 35.0 - travel * 12.0), seal_color)
	_tube(Rect2(267, 250, 66, 15), STEEL)
	_label(_local("Hydraulic pressure", "الضغط الهيدروليكي"), Vector2(39, 311), CYAN, 14)
	_label(_local("Illustrative setting load", "حمل تثبيت توضيحي"), Vector2(393, 311), GOLD, 14)

func _draw_valve() -> void:
	var flow: float = state.direction
	var device: int = state.device
	draw_rect(Rect2(64, 110, 472, 105), Color("#18334b"), true)
	_tube(Rect2(64, 99, 472, 14), STEEL)
	_tube(Rect2(64, 214, 472, 14), STEEL)
	for x in [86, 495]:
		_tube(Rect2(x, 93, 18, 140), DARK_STEEL)
	draw_rect(Rect2(222, 82, 156, 162), WHITE, false, 2.0)
	var y := 158.0
	if device == 0:
		_tube(Rect2(223, 78, 155, 17), DARK_STEEL)
		_tube(Rect2(231 + travel * 77.0, 97, 72, 14), GOLD)
		for index in range(3):
			draw_line(Vector2(244 + index * 27, 97), Vector2(244 + index * 27, 113), PAPER, 4.0)
		if travel > 0.7 and absf(flow) > 0.01:
			_arrow(Vector2(258, 156), Vector2(258, 67), CYAN)
	elif device == 1:
		draw_circle(Vector2(300, 115), 8, STEEL, true, -1.0, true)
		var flapper := Vector2(300 + travel * 56, 206 - travel * 63)
		draw_line(Vector2(300, 115), flapper, GOLD, 11.0, true)
	else:
		var flapper := Vector2(301 + travel * 51, 124 + travel * 79)
		draw_line(Vector2(301, 208), flapper, GOLD, 11.0, true)
		draw_circle(Vector2(300, 207), 8, STEEL, true, -1.0, true)
	if absf(flow) > 0.01:
		var direction := signf(flow)
		var rate := minf(1.0, absf(flow))
		for index in range(8):
			var offset := fposmod(index * 63.0 + direction * time * (65.0 + 70.0 * rate), 420.0)
			var point := Vector2(89 + offset, y + (index % 3 - 1) * 16)
			draw_circle(point, 2.5 + 2.8 * rate, CYAN, true, -1.0, true)
		_arrow(Vector2(279 - direction * 26, 262), Vector2(279 + direction * 26, 262), CYAN)
	else:
		draw_line(Vector2(275, 263), Vector2(324, 263), RED, 4.0, true)
	_label(_local("INLET", "المدخل"), Vector2(63, 80), MUTED)
	_label(_local("OUTLET", "المخرج"), Vector2(466, 80), MUTED)
	_label(_local("Pressure direction and moving elements", "اتجاه الضغط والأجزاء المتحركة"), Vector2(63, 300), WHITE, 15)

func _draw_radial() -> void:
	var center := Vector2(270, 167)
	var skin: float = state.skin
	var zone_radius := clampf(37.0 + log(float(state.skin_radius) / Model.WELL_RADIUS_FT) * 15.0, 37.0, 102.0)
	var zone_color := GOLD if skin > 0.001 else GREEN
	draw_circle(center, 126, Color("#294556"), true, -1.0, true)
	draw_circle(center, zone_radius, Color(zone_color, 0.24), true, -1.0, true)
	draw_arc(center, zone_radius, 0, TAU, 120, zone_color, 2.0, true)
	draw_arc(center, 126, 0, TAU, 120, LINES, 2.0, true)
	draw_arc(center, 112, 0, TAU, 120, Color(MUTED, 0.4), 1.0, true)
	var particle_speed := clampf(1.0 / pow(float(state.resistance_ratio), 0.42), 0.35, 2.0)
	for index in range(12):
		var direction := Vector2.from_angle(TAU * float(index) / 12.0)
		draw_line(center + direction * 26, center + direction * 120, Color(MUTED, 0.42), 1.0, true)
		for particle in range(3):
			var distance := 115.0 - fposmod(time * 44.0 * particle_speed + particle * 34.0 + index * 13.0, 101.0)
			draw_circle(center + direction * distance, 3.1, CYAN, true, -1.0, true)
	draw_circle(center, 22.0, STEEL, true, -1.0, true)
	draw_circle(center, 14.0, PAPER, true, -1.0, true)
	_label(_local("Skin zone", "النطاق المتأثر"), Vector2(415, 121), zone_color)
	_label(_local("Wellbore", "حفرة البئر"), Vector2(415, 180), WHITE)
	draw_line(Vector2(400, 119), center + Vector2(0.75, -0.66) * zone_radius, zone_color, 1.0, true)
	draw_line(Vector2(400, 174), center + Vector2(20, 8), MUTED, 1.0, true)
	_label(_local("Schematic top view", "مسقط أفقي تخطيطي"), Vector2(58, 318), MUTED, 14)

func _draw_interval() -> void:
	var pay := Rect2(64, 82, 471, 166)
	var porous := Color("#4b4437")
	draw_rect(pay, porous)
	for index in range(11):
		var y := 88.0 + index * 15.0
		draw_line(Vector2(64, y), Vector2(535, y), Color(GOLD, 0.16), 1.0)
	draw_rect(Rect2(64, 64, 471, 18), DARK_STEEL)
	draw_rect(Rect2(64, 248, 471, 23), DARK_STEEL)
	var interval := pay.size.y * float(state.fraction)
	var top := pay.get_center().y - interval / 2.0
	draw_rect(Rect2(65, top, 470, interval), Color(CYAN, 0.12))
	_tube(Rect2(274, 53, 52, 230), STEEL)
	draw_rect(Rect2(284, 54, 32, 229), Color("#19354b"))
	var channels := 4
	if lab == 4:
		channels = int(state.get("geometry", 0)) + 3
	for index in range(channels):
		var y := top + interval * (index + 0.5) / channels
		draw_line(Vector2(250, y), Vector2(288, y), CYAN, 3.5, true)
		draw_line(Vector2(312, y), Vector2(350, y), CYAN, 3.5, true)
	for index in range(8):
		var y := 93 + index * 21.0
		var end_y := clampf(y, top + 1.0, top + interval - 1.0)
		for side in [-1.0, 1.0]:
			var start := Vector2(300 + side * 213.0, y)
			var end := Vector2(300 + side * 49.0, end_y)
			var middle := Vector2(300 + side * 150.0, lerpf(y, end_y, 0.3))
			draw_polyline(PackedVector2Array([start, middle, end]), Color(CYAN, 0.32), 1.4, true)
			var share := fposmod(time * 0.68 + index * 0.17, 1.0)
			var point := start.lerp(middle, share * 2.0) if share < 0.5 else middle.lerp(end, (share - 0.5) * 2.0)
			draw_circle(point, 3.0, CYAN, true, -1.0, true)
	draw_line(Vector2(548, pay.position.y), Vector2(548, pay.end.y), MUTED, 1.5, true)
	draw_line(Vector2(562, top), Vector2(562, top + interval), CYAN, 1.5, true)
	_label("hₜ", Vector2(536, 69), MUTED, 15)
	_label("hₚ", Vector2(561, 69), CYAN, 15)
	_label(_local("Formation contact", "التواصل مع المكمن"), Vector2(65, 313), CYAN, 15)
	_label(_local("Abstract channels", "قنوات تخطيطية"), Vector2(400, 313), MUTED, 15)

func _draw_rates() -> void:
	var largest := maxf(float(state.ideal), float(state.actual))
	_label(_local("No skin", "من دون سكين"), Vector2(65, 78), WHITE, 17)
	_label(_local("With skin", "مع تأثير السكين"), Vector2(65, 168), WHITE, 17)
	draw_rect(Rect2(65, 91, 460, 25), Color("#1f3242"))
	draw_rect(Rect2(65, 181, 460, 25), Color("#1f3242"))
	draw_rect(Rect2(65, 91, 460.0 * float(state.ideal) / largest, 25.0), CYAN)
	var actual_color := GREEN if float(state.skin) <= 0.0 else GOLD
	draw_rect(Rect2(65, 181, 460.0 * float(state.actual) / largest, 25.0), actual_color)
	_label("%.0f STB/d" % state.ideal, Vector2(431, 79), CYAN, 16)
	_label("%.0f STB/d" % state.actual, Vector2(431, 169), actual_color, 16)
	_label(_local("Skin contribution to drawdown", "مساهمة السكين في فرق الضغط"), Vector2(65, 261), WHITE, 16)
	var loss: float = state.skin_pressure
	var loss_share := clampf(absf(loss) / Model.DRAWDOWN_PSI, 0.0, 1.0)
	draw_line(Vector2(65, 277), Vector2(525, 277), MUTED, 3.0, true)
	if loss_share > 0.005:
		_arrow(Vector2(65 if loss >= 0.0 else 525, 277), Vector2(65 + 460.0 * loss_share if loss >= 0.0 else 525 - 460.0 * loss_share, 277), actual_color)
	_label("%+.1f psi" % loss, Vector2(65, 306), actual_color, 15)

func _draw_lecture_chart() -> void:
	var graph := Rect2(60, 53, maxf(25, size.x - 95), maxf(30, size.y - 111))
	var partial := lab == 3
	var limits := Vector2(0.10, 0.80) if partial else Vector2(0.0, 30.0)
	var output_ticks := [0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 30.0]
	_label(_local("Fig. 1-40  /  Partial penetration skin", "الشكل 1-40  /  سكين الاختراق الجزئي") if partial else _local("Fig. 1-42  /  Configuration skin", "الشكل 1-42  /  سكين التهيئة"), Vector2(15, 24), WHITE, 15)
	for value in output_ticks:
		var y := _lecture_point(graph, limits, limits.x, value).y
		draw_line(Vector2(graph.position.x, y), Vector2(graph.end.x, y), LINES, 1.0)
		_label(("%.1f" if value < 1.0 else "%.0f") % value, Vector2(16, y + 4), MUTED, 12)
	var tick_count := 7 if partial else 6
	for index in range(tick_count + 1):
		var share := float(index) / tick_count
		var x := graph.position.x + graph.size.x * share
		var input := lerpf(limits.x, limits.y, share)
		draw_line(Vector2(x, graph.position.y), Vector2(x, graph.end.y), LINES, 1.0)
		_label(("%.1f" if partial else "%.0f") % input, Vector2(x - 10, graph.end.y + 17), MUTED, 12)
	draw_line(graph.position, Vector2(graph.position.x, graph.end.y), MUTED, 1.4)
	draw_line(Vector2(graph.position.x, graph.end.y), graph.end, MUTED, 1.4)
	var axis_label := _local("Penetration fraction b", "نسبة الاختراق b") if partial else _local("Formation channel depth (in)", "عمق قناة التكوين (in)")
	_label(axis_label + "  ·  " + _local("Logarithmic skin scale", "مقياس سكين لوغاريتمي"), Vector2(graph.position.x, graph.end.y + 41), WHITE, 13)
	var curves := Lectures.PARTIAL_CURVES if partial else Lectures.CONFIGURATION_CURVES
	var active_contacts: int = [1, 2, 4][int(state.geometry)]
	for key in curves:
		var data: Array = curves[key]
		var active: bool = not partial and key == active_contacts
		var points := PackedVector2Array()
		for point in data:
			points.append(_lecture_point(graph, limits, point[0], point[1]))
		if points.size() > 1:
			var curve_color := CYAN if active else Color(MUTED, 0.56)
			draw_polyline(points, curve_color, 2.4 if active else 1.35, true)
			var offset := Vector2(-31, -7) if partial else Vector2(-7, -8)
			_label(str(key), points[-1] + offset, curve_color, 12)
	if partial:
		var picked := PackedVector2Array()
		for index in range(71):
			var input := lerpf(limits.x, limits.y, index / 70.0)
			var output := Lectures.partial_skin(input, Model.PAY_THICKNESS_FT / Model.WELL_RADIUS_FT)
			if is_finite(output):
				picked.append(_lecture_point(graph, limits, input, output))
		if picked.size() > 1:
			draw_polyline(picked, CYAN, 2.5, true)
			var near_middle := picked[20] + Vector2(-19, -8)
			_label("66.7", near_middle, CYAN, 13)
	var input: float = state.chart_input
	if not bool(state.guided) and guide >= 0.0:
		input = lerpf(limits.x, limits.y, guide)
	var bottom := _lecture_point(graph, limits, input, 0.1)
	if input < limits.x or input > limits.y:
		return
	var output: float = state.chart_value
	if not bool(state.guided) or not is_finite(output) or output <= 0.0:
		draw_dashed_line(bottom, Vector2(bottom.x, graph.position.y), GOLD, 1.2, 5.0, true)
		_label("%.2f" % input, bottom + Vector2(5, -7), GOLD, 14)
		return
	var intersection := _lecture_point(graph, limits, input, output)
	var vertical := bottom.lerp(intersection, minf(1.0, guide_progress * 1.9))
	draw_dashed_line(bottom, vertical, GOLD, 1.35, 5.0, true)
	if guide_progress > 0.53:
		var horizontal := intersection.lerp(Vector2(graph.position.x, intersection.y), inverse_lerp(0.53, 1.0, guide_progress))
		draw_dashed_line(intersection, horizontal, GOLD, 1.35, 5.0, true)
		draw_circle(intersection, 4.8, GREEN, true, -1, true)
	if guide_progress >= 1.0:
		_label("≈ %.2f" % output, intersection + Vector2(8, -8), WHITE, 15)

func _lecture_point(graph: Rect2, limits: Vector2, input: float, output: float) -> Vector2:
	var x := graph.position.x + graph.size.x * inverse_lerp(limits.x, limits.y, input)
	var y := graph.end.y - graph.size.y * inverse_lerp(log(0.1), log(30.0), log(output))
	return Vector2(x, y)

func _draw_chart() -> void:
	var graph := Rect2(60, 48, maxf(25, size.x - 95), maxf(30, size.y - 99))
	var max_value := Model.DRAWDOWN_PSI
	if lab == 5:
		max_value = maxf(float(state.actual), float(state.ideal)) * 2.0
	_label(_local("Pressure above wellbore (psi)", "الضغط فوق ضغط البئر (psi)") if lab == 2 else _local("Oil rate (STB/d)", "معدل النفط (STB/d)"), Vector2(graph.position.x, 24), WHITE, 14)
	for index in range(5):
		var horizontal := graph.position.y + graph.size.y * index / 4.0
		draw_line(Vector2(graph.position.x, horizontal), Vector2(graph.end.x, horizontal), LINES, 1.0)
		_label("%.0f" % (max_value * (1.0 - index / 4.0)), Vector2(9, horizontal + 4), MUTED, 11)
	for index in range(5):
		var x := graph.position.x + graph.size.x * index / 4.0
		draw_line(Vector2(x, graph.position.y), Vector2(x, graph.end.y), LINES, 1.0)
		_label("%.2f" % _chart_input(index / 4.0), Vector2(x - 12, graph.end.y + 18), MUTED, 11)
	_label(_local("Radius (ft), logarithmic", "نصف القطر (ft)، لوغاريتمي") if lab == 2 else _local("Total skin", "السكين الكلي"), Vector2(graph.position.x, graph.end.y + 42), WHITE, 14)
	draw_line(graph.position, Vector2(graph.position.x, graph.end.y), MUTED, 1.5)
	draw_line(Vector2(graph.position.x, graph.end.y), graph.end, MUTED, 1.5)
	if show_baseline:
		draw_polyline(_curve(graph, max_value, true), Color(GOLD, 0.7), 1.7, true)
	draw_polyline(_curve(graph, max_value, false), CYAN, 2.6, true)
	if guide >= 0.0:
		var input := _chart_input(guide)
		var output := _chart_output(guide, false)
		var point := Vector2(graph.position.x + graph.size.x * guide, graph.end.y - graph.size.y * output / max_value)
		draw_dashed_line(Vector2(point.x, graph.end.y), point, MUTED, 1.2, 5.0, true)
		draw_dashed_line(Vector2(graph.position.x, point.y), point, MUTED, 1.2, 5.0, true)
		draw_circle(point, 5, GREEN, true, -1, true)
		_label("%.2f  /  %.1f" % [input, output], Vector2(clampf(point.x + 11, 64, size.x - 125), maxf(graph.position.y + 13, point.y - 10)), WHITE, 13)

func _curve(graph: Rect2, maximum: float, baseline: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(101):
		var fraction := index / 100.0
		var rate := _chart_output(fraction, baseline)
		points.append(Vector2(graph.position.x + graph.size.x * fraction, graph.end.y - graph.size.y * clampf(rate / maximum, 0.0, 1.0)))
	return points

func _chart_input(fraction: float) -> float:
	if lab == 2:
		return clampf(Model.WELL_RADIUS_FT * pow(Model.DRAINAGE_RADIUS_FT / Model.WELL_RADIUS_FT, fraction), Model.WELL_RADIUS_FT, Model.DRAINAGE_RADIUS_FT)
	var low := maxf(-6.0, minf(-1.0, float(state.skin) - 0.1))
	return lerpf(low, maxf(12.0, float(state.skin) + 0.5), fraction)

func _chart_output(fraction: float, baseline: bool) -> float:
	var input := _chart_input(fraction)
	if lab == 2:
		var reference_k: float = state.k_original
		var altered_k: float = state.k_altered if not baseline else reference_k
		return Model.radial_pressure_fraction(input, reference_k, altered_k, state.skin_radius, Model.WELL_RADIUS_FT, Model.DRAINAGE_RADIUS_FT) * Model.DRAWDOWN_PSI
	if baseline:
		return state.ideal
	return Model.efficiency(input, 0.0, 0.0).get("actual", 0.0)

func _tube(rect: Rect2, part_color: Color) -> void:
	draw_rect(rect, part_color, true)
	draw_rect(Rect2(rect.position, Vector2(maxf(1.0, rect.size.x * 0.16), rect.size.y)), part_color.lightened(0.23), true)
	draw_rect(Rect2(Vector2(rect.end.x - maxf(1.0, rect.size.x * 0.2), rect.position.y), Vector2(maxf(1.0, rect.size.x * 0.2), rect.size.y)), part_color.darkened(0.27), true)
	draw_rect(rect, part_color.lightened(0.36), false, 1.0)

func _arrow(start: Vector2, end: Vector2, ink: Color) -> void:
	var direction := start.direction_to(end)
	var normal := direction.orthogonal()
	draw_line(start, end, ink, 2.6, true)
	draw_colored_polygon(PackedVector2Array([end, end - direction * 12.0 + normal * 5.0, end - direction * 12.0 - normal * 5.0]), ink)

func _label(message: String, point: Vector2, ink: Color, font_size: int = 13) -> void:
	var line := TextLine.new()
	line.add_string(message, get_theme_default_font(), font_size)
	line.draw(get_canvas_item(), point - Vector2(0, line.get_line_ascent()), ink)

func _local(english: String, translation: String) -> String:
	return translation if arabic else english
