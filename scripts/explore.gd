extends Control

const Rig := preload("res://explore/well_rig.gd")
const Lessons := preload("res://explore/lesson_data.gd")
const GOLD := Color("#d6a34b")
const BLUE := Color("#63bee9")
const MUTED := Color("#a7b8c7")
const DAMAGE := Color("#ff9381")

var app: Control
var selected_topic := 0
var variant := 0
var second_variant := 1
var scenario := 0
var see_inside := true
var failed := false
var running := true
var exploded := false
var compare_enabled := true
var follow_active := true
var legend_enabled := true
var depth_enabled := true
var speed := 1.0
var operation := 1.0
var goal := 1.0
var _view_angles := Vector2(0.78, 0.22)
var _camera_center := Vector3.ZERO
var _camera_target := Vector3.ZERO
var _distance := 13.0
var _focus := -1
var _markers: Array[Button] = []
var _depth_labels: Array[Label] = []
var _topic_buttons: Array[Button] = []
var _main_stage: Dictionary
var _second_stage: Dictionary
var _main_rig: Rig
var _second_rig: Rig
var _details: VBoxContainer
var _center: VBoxContainer
var _scene_name: Label
var _overview_state: Label
var _status: Label
var _part_name: Label
var _part_description: Label
var _camera_note: Label
var _actions: HBoxContainer
var _play_button: Button
var _slow_button: Button
var _sidebar: VBoxContainer
var _body: HBoxContainer
var _root: VBoxContainer
var _caption: Label
var _model_started := false
var _orbiting := false
var _panning := false
var _comparison_large := false
var _follow_done := false
var _guided_orbit := false
var _parts_selector: OptionButton
var _operate_button: Button
var _fault_button: Button


func setup(host: Control) -> void:
	app = host
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_screen()


func refresh_preferences() -> void:
	if _root == null:
		return
	var previous_margin := _root.get_parent()
	remove_child(previous_margin)
	previous_margin.queue_free()
	_build_screen()


func select_lesson_by_id(id: StringName) -> void:
	for index in range(Lessons.TOPICS.size()):
		if Lessons.TOPICS[index][0] == id:
			_select_topic(index)
			return


func presentation_focus(step: int) -> void:
	select_lesson_by_id([&"anatomy", &"packer", &"follow"][clampi(step, 0, 2)])
	_guided_orbit = step != 2
	running = true
	if step == 1:
		operation = 0.0
		goal = 1.0
	if step == 2:
		follow_active = true
		_reset_camera()
		_replay()
	_update_action_buttons()
	_update_play_labels()


func set_presentation_paused(paused: bool) -> void:
	running = not paused
	_update_play_labels()


func _build_screen() -> void:
	_markers.clear()
	_depth_labels.clear()
	_topic_buttons.clear()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 18 if edge in ["left", "right"] else 12)
	add_child(margin)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 12)
	margin.add_child(_root)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	_root.add_child(header)
	var home := _button(_tr("Main menu", "القائمة الرئيسية"), app.show_menu)
	home.tooltip_text = _tr("Return to the three main modules", "العودة إلى الوحدات الرئيسية الثلاث")
	header.add_child(home)
	var heading := _label(_tr("Explore", "استكشف"), 33)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var student := _tr("Engineer Mode", "وضع المهندس") if app.engineer_mode else _tr("Student Mode", "وضع الطالب")
	var mode := _label(student, 15, BLUE)
	mode.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(mode)

	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(_body)
	var topics := VBoxContainer.new()
	topics.add_theme_constant_override("separation", 5)
	var side_panel := _panel(topics, 11, "#111d29")
	side_panel.custom_minimum_size.x = 198
	_body.add_child(side_panel)
	topics.add_child(_label(_tr("Lessons", "الدروس"), 16, GOLD))
	for index in range(Lessons.TOPICS.size()):
		var lesson: Array = Lessons.TOPICS[index]
		var item := _button(_tr(lesson[1], lesson[2]), _select_topic.bind(index))
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT if app.language == "en" else HORIZONTAL_ALIGNMENT_RIGHT
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.toggle_mode = true
		item.custom_minimum_size.y = 36
		item.add_theme_font_size_override("font_size", 14)
		topics.add_child(item)
		_topic_buttons.append(item)
	side_panel.visible = not app.presentation_mode

	_center = VBoxContainer.new()
	_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_center.add_theme_constant_override("separation", 7)
	_body.add_child(_center)
	var scene_bar := HBoxContainer.new()
	_center.add_child(scene_bar)
	_scene_name = _label("", 21)
	_scene_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_bar.add_child(_scene_name)
	_overview_state = _label("", 14, GOLD)
	_overview_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scene_bar.add_child(_overview_state)
	var views := HBoxContainer.new()
	views.size_flags_vertical = Control.SIZE_EXPAND_FILL
	views.add_theme_constant_override("separation", 7)
	_center.add_child(views)
	_main_stage = _make_stage(false)
	_second_stage = _make_stage(true)
	views.add_child(_main_stage["frame"])
	views.add_child(_second_stage["frame"])
	_main_rig = _main_stage["rig"]
	_second_rig = _second_stage["rig"]
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 6)
	_center.add_child(_actions)
	_play_button = _button("", _toggle_play)
	_actions.add_child(_play_button)
	_actions.add_child(_button(_tr("Replay", "إعادة"), _replay))
	_slow_button = _button("", _toggle_speed)
	_actions.add_child(_slow_button)
	_actions.add_child(_button(_tr("Reset view", "إعادة العرض"), _reset_camera))
	_camera_note = _label(_tr("Drag to orbit  /  Shift-drag or right-drag to pan  /  Scroll to zoom", "اسحب للدوران  /  Shift أو الزر الأيمن للتحريك  /  عجلة الفأرة للتكبير"), 13, MUTED)
	_camera_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_center.add_child(_camera_note)

	var sidebar_outer := ScrollContainer.new()
	sidebar_outer.custom_minimum_size.x = 272
	sidebar_outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar_outer.follow_focus = true
	_sidebar = VBoxContainer.new()
	_sidebar.add_theme_constant_override("separation", 10)
	_sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar_outer.add_child(_sidebar)
	_body.add_child(_panel(sidebar_outer, 10, "#111d29"))
	_caption = _label("", 13, MUTED)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_caption)
	_update_lesson(true)


func _make_stage(second: bool) -> Dictionary:
	var viewport_frame := Control.new()
	viewport_frame.clip_contents = true
	viewport_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var viewport_box := SubViewportContainer.new()
	viewport_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_box.stretch = true
	viewport_box.stretch_shrink = 2 if app.graphics_quality == 0 else 1
	viewport_box.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_box.gui_input.connect(_viewport_input)
	viewport_box.focus_mode = Control.FOCUS_ALL
	viewport_frame.add_child(viewport_box)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 480)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	if app.graphics_quality == 2:
		viewport.msaa_3d = Viewport.MSAA_2X
	viewport_box.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	Rig.add_stage(stage)
	var rig := Rig.new()
	rig.particle_density = app.particle_density
	stage.add_child(rig)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 47.0
	camera.near = 0.1
	camera.far = 90.0
	stage.add_child(camera)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_frame.add_child(overlay)
	var header := _label("", 14, Color("#dce7ef"))
	header.add_theme_constant_override("outline_size", 5)
	header.add_theme_color_override("font_outline_color", Color("#0d1721"))
	header.position = Vector2(13, 9)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(header)
	var hints := Control.new()
	hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(hints)
	return {
		"frame": viewport_frame, "viewport": viewport, "viewport_box": viewport_box,
		"camera": camera, "rig": rig, "header": header, "hints": hints, "second": second
	}


func _select_topic(index: int) -> void:
	if index == selected_topic and _model_started:
		_topic_buttons[index].set_pressed_no_signal(true)
		return
	selected_topic = index
	variant = 0
	see_inside = true
	failed = false
	exploded = false
	follow_active = true
	_follow_done = false
	running = true
	_focus = -1
	_model_started = false
	_update_lesson(true)
	if not app.presentation_mode and index >= 1 and index <= 8:
		var completed: Array = app.progress.get("explore_items", [])
		var id := String(_topic_id())
		if id not in completed:
			completed.append(id)
			app.progress["explore_items"] = completed
			app.record_progress("explore", completed.size())
	app.play_effect()


func _update_lesson(reset_camera: bool) -> void:
	var id := _topic_id()
	var topic: Array = Lessons.TOPICS[selected_topic]
	for index in range(_topic_buttons.size()):
		_topic_buttons[index].set_pressed_no_signal(index == selected_topic)
	_scene_name.text = _tr(topic[1], topic[2])
	_comparison_large = id == &"compare" and compare_enabled
	_second_stage["frame"].visible = _comparison_large
	_main_stage["header"].text = _tr(Lessons.CONFIGURATIONS[variant][0], Lessons.CONFIGURATIONS[variant][1]) if id == &"compare" else ""
	_second_stage["header"].text = _tr(Lessons.CONFIGURATIONS[second_variant][0], Lessons.CONFIGURATIONS[second_variant][1])
	if not _model_started:
		goal = 1.0 if id in [&"anatomy", &"follow", &"compare", &"communication"] else 0.0
		operation = goal
		_model_started = true
		reset_camera = true
	_main_rig.build(id, variant, see_inside)
	_main_rig.advance(0.0, operation, failed, running, exploded)
	if _comparison_large:
		_second_rig.build(&"compare", second_variant, see_inside)
	_clear(_sidebar)
	_operate_button = null
	_fault_button = null
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 8)
	_sidebar.add_child(_details)
	if id == &"packer":
		_details.add_child(_label(_tr("Setting mechanism", "آلية الضبط"), 16, GOLD))
		_details.add_child(_select(Lessons.PACKERS, variant, _change_variant))
		_text_into(_details, _tr(Lessons.PACKERS[variant][2], Lessons.PACKERS[variant][3]))
	elif id == &"compare":
		_details.add_child(_label(_tr("Completion A", "الإكمال أ"), 16, GOLD))
		_details.add_child(_select(Lessons.CONFIGURATIONS, variant, _change_variant))
		var compare_toggle := _toggle(_tr("Side-by-side comparison", "عرض المقارنة جنباً إلى جنب"), compare_enabled, _toggle_comparison)
		_details.add_child(compare_toggle)
		if _comparison_large:
			_details.add_child(_label(_tr("Completion B", "الإكمال ب"), 15, GOLD))
			_details.add_child(_select(Lessons.CONFIGURATIONS, second_variant, _change_second))
		_details.add_child(_label(_tr("Reservoir scenario", "حالة المكمن"), 15, GOLD))
		_details.add_child(_select(Lessons.SCENARIOS, scenario, _change_scenario))
		_text_into(_details, _tr(Lessons.SCENARIOS[scenario][2], Lessons.SCENARIOS[scenario][3]))
		_text_into(_details, _tr(Lessons.CONFIGURATIONS[variant][2], Lessons.CONFIGURATIONS[variant][3]))
		if _comparison_large:
			_text_into(_details, _tr(Lessons.CONFIGURATIONS[second_variant][2], Lessons.CONFIGURATIONS[second_variant][3]))
	else:
		_details.add_child(_label(_tr("What you are seeing", "ماذا ترى؟"), 16, GOLD))
		_text_into(_details, _tr(topic[3], topic[4]))
	if id in [&"anatomy", &"follow"]:
		_details.add_child(_toggle(_tr("Depth scale", "مقياس العمق"), depth_enabled, _toggle_depth))
		_details.add_child(_toggle(_tr("Fluid legend", "مفتاح الموائع"), legend_enabled, _toggle_legend))
		if legend_enabled:
			var legend := HBoxContainer.new()
			legend.add_theme_constant_override("separation", 9)
			_details.add_child(legend)
			legend.add_child(_label("● " + _tr("Oil", "نفط"), 14, Rig.OIL))
			legend.add_child(_label("● " + _tr("Gas", "غاز"), 14, Rig.GAS))
			legend.add_child(_label("● " + _tr("Water", "ماء"), 14, Rig.WATER))
	if id == &"follow":
		_details.add_child(_toggle(_tr("Follow with camera", "المتابعة بالكاميرا"), follow_active, _toggle_follow))
		_details.add_child(_button(_tr("Begin route", "بدء الرحلة"), _replay))
	elif id != &"compare":
		if id != &"anatomy":
			_details.add_child(_toggle(_tr("X-Ray cutaway", "مقطع الأشعة"), see_inside, _toggle_cutaway))
		var controls := HBoxContainer.new()
		controls.add_theme_constant_override("separation", 7)
		_details.add_child(controls)
		if id != &"anatomy" and not (id == &"packer" and variant == 4):
			_operate_button = _button(_operation_label(), _operate)
			_operate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			controls.add_child(_operate_button)
		if Lessons.FAILURES.has(id) and not (id == &"packer" and variant == 4):
			_fault_button = _button("", _toggle_failure)
			_fault_button.tooltip_text = _tr("Compare a representative fault to normal conditions", "قارن حالة عطل تمثيلية بالحالة الطبيعية")
			controls.add_child(_fault_button)
		if id in [&"packer", &"tubulars", &"sleeve", &"safety", &"check"] and not (id == &"packer" and variant == 4):
			_details.add_child(_toggle(_tr("Exploded view", "عرض تفكيكي"), exploded, _toggle_exploded))
	_status = _label("", 14, DAMAGE)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(_status)
	_update_action_buttons()
	if not _main_rig.hotspots.is_empty():
		_details.add_child(_label(_tr("Inspect components", "افحص المكوّنات"), 16, GOLD))
		_parts_selector = OptionButton.new()
		_parts_selector.fit_to_longest_item = false
		_parts_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for item in _main_rig.hotspots:
			_parts_selector.add_item(_tr(item["en"], item["ar"]))
		_parts_selector.select(maxi(0, _focus))
		_parts_selector.item_selected.connect(_focus_part)
		_details.add_child(_parts_selector)
		_part_name = _label("", 15, BLUE)
		_part_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_details.add_child(_part_name)
		_part_description = _text_into(_details, "")
		_show_part_description()
	if id == &"anatomy" or id == &"follow":
		var specs := _toggle(_tr("Well dimensions", "أبعاد البئر"), app.engineer_mode, _toggle_specs)
		_details.add_child(specs)
		var dimensions := _text_into(_details, _tr(Lessons.ANATOMY_DIMENSIONS[0], Lessons.ANATOMY_DIMENSIONS[1]))
		dimensions.name = "Dimensions"
		dimensions.visible = app.engineer_mode
	if app.advisor_enabled:
		_details.add_child(_label(_tr("Completion Guide", "دليل الإكمال"), 15, BLUE))
		_text_into(_details, _advisor_tip(id))
	if app.engineer_mode:
		var pages: String = Lessons.LECTURE_PAGES[id]
		_details.add_child(_label(_tr("Lecture reference", "مرجع المحاضرة"), 15, GOLD))
		_text_into(_details, _tr("Well Completion Operations, PDF pp. %s. Original teaching geometry." % pages, "عمليات إكمال الآبار، صفحات PDF \u200f%s. الأشكال التخطيطية تعليمية." % pages))
	_caption.text = _tr("Educational schematic · Geometry and particle motion are illustrative", "مخطط تعليمي · الأشكال وحركة الجسيمات لأغراض التوضيح")
	if id in [&"anatomy", &"follow"]:
		_caption.text += "  ·  " + _tr("Depth compressed and radial dimensions exaggerated", "الأعماق مضغوطة بصرياً والأقطار مبالغ فيها")
	_build_markers()
	_update_play_labels()
	if reset_camera:
		_reset_camera()


func _build_markers() -> void:
	var overlay: Control = _main_stage["hints"]
	_clear(overlay)
	_markers.clear()
	_depth_labels.clear()
	for index in range(_main_rig.hotspots.size()):
		var item := _main_rig.hotspots[index]
		var marker := _button(str(index + 1), _focus_part.bind(index))
		marker.tooltip_text = _tr(item["en"], item["ar"])
		marker.add_theme_font_size_override("font_size", 12)
		marker.custom_minimum_size = Vector2(26, 26)
		marker.size = marker.custom_minimum_size
		overlay.add_child(marker)
		_markers.append(marker)
	if _topic_id() in [&"anatomy", &"follow"]:
		for depth in Lessons.DEPTHS:
			var label := _label(_tr(depth[0], depth[1]), 13, MUTED)
			label.add_theme_constant_override("outline_size", 5)
			label.add_theme_color_override("font_outline_color", Color("#0d1721"))
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			overlay.add_child(label)
			_depth_labels.append(label)


func _process(delta: float) -> void:
	if app == null or not is_visible_in_tree() or _main_rig == null:
		return
	var animation_time := delta * speed if running else 0.0
	if app.reduced_motion:
		operation = goal
	else:
		operation = move_toward(operation, goal, animation_time * 0.58)
	var id := _topic_id()
	if app.presentation_mode and _guided_orbit and running and not app.reduced_motion:
		_view_angles.x += delta * 0.055
	if id == &"follow" and running and _main_rig.follow_progress() > 0.985:
		running = false
		_follow_done = true
		_update_play_labels()
	_main_rig.advance(animation_time, operation, failed, running, exploded)
	if _comparison_large:
		_second_rig.advance(animation_time, 1.0, false, running)
	if id == &"follow" and follow_active and not app.reduced_motion:
		_camera_target = _main_rig.first_particle_position
	_camera_center = _camera_target if app.reduced_motion else _camera_center.lerp(_camera_target, 1.0 - exp(-4.0 * delta))
	_pose(_main_stage, _camera_center)
	if _comparison_large:
		_pose(_second_stage, _camera_center)
	_update_markers()
	_update_state()


func _pose(view: Dictionary, at: Vector3) -> void:
	var camera: Camera3D = view["camera"]
	var orbit := Vector3(sin(_view_angles.x) * cos(_view_angles.y), sin(_view_angles.y), cos(_view_angles.x) * cos(_view_angles.y))
	camera.position = at + orbit * _distance
	camera.look_at(at)


func _update_markers() -> void:
	var cam: Camera3D = _main_stage["camera"]
	var viewport: SubViewport = _main_stage["viewport"]
	var frame: Control = _main_stage["frame"]
	var ratio := frame.size / Vector2(viewport.size)
	var shown: Array[Vector2] = []
	for index in range(_markers.size()):
		var marker := _markers[index]
		var point: Vector3 = _main_rig.hotspots[index]["position"]
		var screen_point := cam.unproject_position(point) * ratio
		var overlays := false
		for other in shown:
			overlays = overlays or screen_point.distance_to(other) < 29.0
		marker.visible = (not overlays or _focus == index) and not cam.is_position_behind(point) and Rect2(Vector2(10, 30), frame.size - Vector2(20, 42)).has_point(screen_point)
		marker.position = screen_point - marker.size * 0.5
		marker.modulate = Color("#f4d69b") if _focus == index else Color("#d4e1ea")
		if marker.visible:
			shown.append(screen_point)
	for index in range(_depth_labels.size()):
		var label := _depth_labels[index]
		var y: float = [5.71, 2.05, -1.57, -6.05, -8.32][index]
		var screen_point := cam.unproject_position(Vector3(0, y, 0)) * ratio
		label.position = Vector2(12, clampf(screen_point.y - 9, 32, frame.size.y - 22))
		label.visible = depth_enabled and screen_point.y > 28 and screen_point.y < frame.size.y - 16 and (_topic_id() != &"follow" or not follow_active)


func _update_state() -> void:
	var id := _topic_id()
	var message := ""
	if failed:
		message = _tr("Control pressure lost", "فقدان ضغط التحكم") if id == &"safety" else _tr("Fault active", "عطل نشط")
	elif id == &"packer" and variant != 4:
		if operation < 0.03:
			message = _tr("Unset", "غير مضبوط")
		elif operation < 0.52:
			message = _tr("Setting", "جارٍ الضبط")
		elif operation < 0.92:
			message = _tr("Anchored", "مثبّت")
		else:
			message = _tr("Sealed", "مُحكم")
	elif id in [&"sleeve", &"safety", &"tree"]:
		if operation < 0.10:
			message = _tr("Closed", "مغلق")
		elif operation > 0.90:
			message = _tr("Open", "مفتوح")
		else:
			message = _tr("Moving", "يتحرك")
	elif id == &"check":
		message = _tr("Forward flow", "جريان أمامي") if operation > 0.80 else _tr("Reverse flow blocked", "الجريان المعاكس مسدود")
	elif id == &"follow":
		message = _follow_stage()
	_overview_state.text = message
	_overview_state.add_theme_color_override("font_color", DAMAGE if failed else GOLD)


func _follow_stage() -> String:
	if _follow_done:
		return _tr("Surface outlet", "المخرج السطحي")
	var position := _main_rig.first_particle_position
	if position.x > 0.55 and position.y < -5.0:
		return _tr("Reservoir", "المكمن")
	if position.y < -6.29:
		return _tr("Perforated interval", "المقطع المثقب")
	if position.y < 3.35:
		return _tr("Production tubing", "أنبوب الإنتاج")
	if position.y < 4.00:
		return _tr("Safety valve", "صمام الأمان")
	if position.x < 1.0:
		return _tr("Christmas tree", "شجرة الميلاد")
	return _tr("Surface outlet", "المخرج السطحي")


func _viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_orbiting = event.pressed and not event.shift_pressed
			_panning = event.pressed and event.shift_pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var multiplier := 0.91 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.10
			_distance = clampf(_distance * multiplier, 2.8, 28.0)
			accept_event()
	elif event is InputEventMouseMotion:
		if _panning:
			_stop_follow_camera()
			var camera: Camera3D = _main_stage["camera"]
			var relative: Vector2 = event.relative
			_camera_target += (-camera.transform.basis.x * relative.x + camera.transform.basis.y * relative.y) * _distance * 0.0019
		elif _orbiting:
			var relative: Vector2 = event.relative
			_view_angles.x -= relative.x * 0.008
			_view_angles.y = clampf(_view_angles.y + relative.y * 0.008, -0.92, 1.26)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT:
				_view_angles.x += 0.12
			KEY_RIGHT:
				_view_angles.x -= 0.12
			KEY_UP:
				_view_angles.y = clampf(_view_angles.y + 0.12, -0.92, 1.26)
			KEY_DOWN:
				_view_angles.y = clampf(_view_angles.y - 0.12, -0.92, 1.26)
			KEY_EQUAL:
				_distance = maxf(_distance * 0.9, 2.8)
			KEY_MINUS:
				_distance = minf(_distance * 1.1, 28.0)
			KEY_HOME:
				_reset_camera()
			KEY_SPACE:
				_toggle_play()
			_:
				return
		accept_event()


func _focus_part(index: int) -> void:
	if index < 0 or index >= _main_rig.hotspots.size():
		return
	_focus = index
	_parts_selector.select(index)
	_stop_follow_camera()
	_camera_target = _main_rig.hotspots[index]["position"]
	_distance = 9.0 if _topic_id() in [&"anatomy", &"follow"] else 7.0
	_show_part_description()
	app.play_effect()


func _show_part_description() -> void:
	if _main_rig.hotspots.is_empty() or not is_instance_valid(_part_name) or not is_instance_valid(_part_description):
		return
	var index := clampi(_focus, 0, _main_rig.hotspots.size() - 1)
	var part := _main_rig.hotspots[index]
	_part_name.text = _tr(part["en"], part["ar"])
	_part_description.text = _tr(part["details_en"], part["details_ar"])


func _reset_camera() -> void:
	var id := _topic_id()
	_focus = -1
	_view_angles = Vector2(0.79, 0.19)
	_camera_target = Vector3(0, -0.35 if id in [&"anatomy", &"follow"] else -0.12, 0)
	_distance = 20.0 if id in [&"anatomy", &"follow"] else 10.35
	if id == &"follow" and follow_active and not app.reduced_motion:
		_distance = 7.2
	if id == &"tree":
		_camera_target = Vector3(0.34, 0.14, 0)
	_camera_center = _camera_target
	_pose(_main_stage, _camera_center)
	if _comparison_large:
		_pose(_second_stage, _camera_center)
	_show_part_description()


func _stop_follow_camera() -> void:
	if follow_active and _topic_id() == &"follow":
		follow_active = false
		var check := _details.get_node_or_null("FollowCamera") as CheckButton
		if check != null:
			check.set_pressed_no_signal(false)


func _operate() -> void:
	goal = 0.0 if goal > 0.5 else 1.0
	if failed:
		goal = 1.0
		failed = false
	running = true
	app.play_effect("confirm")
	_update_action_buttons()
	_update_play_labels()


func _operation_label() -> String:
	var id := _topic_id()
	if id == &"packer":
		return _tr("Release", "حرّر") if goal > 0.5 else _tr("Set packer", "اضبط العازل")
	if id == &"check":
		return _tr("Reverse flow", "اعكس الجريان") if goal > 0.5 else _tr("Forward flow", "جريان أمامي")
	if id == &"tubulars":
		return _tr("Lower tubing", "أنزل الأنبوب") if goal > 0.5 else _tr("Lift tubing", "ارفع الأنبوب")
	if id == &"liner":
		return _tr("Release hanger", "حرّر الحامل") if goal > 0.5 else _tr("Set hanger", "اضبط الحامل")
	if id == &"communication":
		return _tr("Hide entry", "أخفِ المسارات") if goal > 0.5 else _tr("Show entry", "أظهر المسارات")
	return _tr("Close", "أغلق") if goal > 0.5 else _tr("Open", "افتح")


func _toggle_failure() -> void:
	failed = not failed
	goal = 1.0
	running = true
	app.play_effect("warning" if failed else "confirm")
	_update_action_buttons()
	_update_play_labels()


func _toggle_play() -> void:
	if _follow_done:
		_replay()
		return
	running = not running
	_update_play_labels()


func _toggle_speed() -> void:
	speed = 0.35 if speed > 0.9 else 1.0
	_update_play_labels()


func _update_play_labels() -> void:
	_play_button.text = _tr("Pause", "إيقاف مؤقت") if running else _tr("Play", "تشغيل")
	_slow_button.text = _tr("Slow · 0.35×", "بطيء · ٠٫٣٥×") if speed < 0.9 else _tr("Speed · 1×", "السرعة · ١×")


func _replay() -> void:
	_follow_done = false
	_main_rig.follow_reset()
	_second_rig.follow_reset()
	operation = 0.0
	running = true
	_update_play_labels()


func _toggle_cutaway(value: bool) -> void:
	see_inside = value
	_update_lesson(false)


func _toggle_exploded(value: bool) -> void:
	exploded = value


func _toggle_legend(value: bool) -> void:
	legend_enabled = value
	_update_lesson(false)


func _toggle_depth(value: bool) -> void:
	depth_enabled = value


func _toggle_follow(value: bool) -> void:
	follow_active = value
	if value:
		_distance = 7.2


func _toggle_comparison(value: bool) -> void:
	compare_enabled = value
	_update_lesson(false)


func _toggle_specs(toggled: bool) -> void:
	var dimensions := _details.get_node_or_null("Dimensions") as Label
	if dimensions != null:
		dimensions.visible = toggled


func _change_variant(index: int) -> void:
	variant = index
	failed = false
	_focus = -1
	if _topic_id() == &"packer":
		goal = 0.0
		operation = 0.0
	_update_lesson(false)


func _change_second(index: int) -> void:
	second_variant = index
	_update_lesson(false)


func _change_scenario(index: int) -> void:
	scenario = index
	_update_lesson(false)


func _update_action_buttons() -> void:
	if _operate_button != null:
		_operate_button.text = _operation_label()
	if _fault_button != null:
		_fault_button.text = _tr("Restore", "استعد") if failed else _tr("Failure", "عطل")
	if _status != null:
		_status.visible = failed and Lessons.FAILURES.has(_topic_id())
		if _status.visible:
			var fault_data: Array = Lessons.FAILURES[_topic_id()]
			_status.text = _tr(fault_data[0], fault_data[1])


func _advisor_tip(id: StringName) -> String:
	match id:
		&"packer":
			return _tr("Watch the slips reach the casing before the packing element seals the annulus.", "راقب وصول لقم التثبيت إلى الغلاف قبل أن يعزل عنصر الإحكام الفراغ الحلقي.")
		&"compare":
			return _tr("Change the scenario and compare selectivity, sand control, and isolation.", "غيّر الحالة وقارن الانتقائية والتحكم في الرمال والعزل.")
		&"safety":
			return _tr("Open the flapper first, then simulate loss of control pressure.", "افتح القلاب أولاً ثم حاكِ فقدان ضغط التحكم.")
		&"follow":
			return _tr("Pause near an equipment item to inspect its role in the flow path.", "أوقف العرض قرب أحد المكونات لتفحص دوره في مسار الجريان.")
		_:
			return _tr("Choose a component to inspect its place and purpose in the completion.", "اختر مكوناً لتفحص موقعه ودوره في الإكمال.")


func _topic_id() -> StringName:
	return Lessons.TOPICS[selected_topic][0]


func _tr(en: String, ar: String) -> String:
	return app.tr_text(en, ar)


func _text_into(parent: Control, content: String) -> Label:
	var text := _label(content, 14, Color("#bdcbd6"))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(text)
	return text


func _label(content: String, points: int, color := Color("#edf2f6")) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	return label


func _button(content: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.pressed.connect(callback)
	return button


func _toggle(content: String, checked: bool, callback: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = content
	button.set_pressed_no_signal(checked)
	button.toggled.connect(callback)
	if callback == _toggle_follow:
		button.name = "FollowCamera"
	return button


func _select(items: Array, selected: int, callback: Callable) -> OptionButton:
	var button := OptionButton.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.fit_to_longest_item = false
	for item in items:
		button.add_item(_tr(item[0], item[1]))
	button.select(selected)
	button.item_selected.connect(callback)
	return button


func _panel(content: Control, padding: int, color: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.border_color = Color("#2a3d50")
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(content)
	return panel


func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
