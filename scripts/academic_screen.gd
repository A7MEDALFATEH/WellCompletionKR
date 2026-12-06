extends ScrollContainer

const UI := preload("res://scripts/visual_theme.gd")
const AcademicIdentity := preload("res://scripts/academic_identity.gd")

var _app: Control
var _arabic := false
var _motion := false
var _centering: CenterContainer
var _stages: Array[Control] = []


func setup(app: Control, identity: AcademicIdentity, credits: bool, animate: bool) -> void:
	_app = app
	_arabic = app.language == "ar"
	_motion = animate and not app.reduced_motion
	name = "AcademicCredits" if credits else "AcademicWelcome"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true

	_centering = CenterContainer.new()
	_centering.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centering.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_centering)

	var edges := UI.margin(34, 22)
	_centering.add_child(edges)
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = 970
	page.add_theme_constant_override("separation", 10)
	page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edges.add_child(page)

	var masthead := HBoxContainer.new()
	masthead.layout_direction = Control.LAYOUT_DIRECTION_LTR
	masthead.add_theme_constant_override("separation", 26)
	page.add_child(masthead)
	var university_logo := _emblem(identity.logo("university_logo"), identity.institution("university", _arabic), "UniversityLogo")
	masthead.add_child(university_logo)
	var institution := VBoxContainer.new()
	institution.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	institution.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	institution.add_theme_constant_override("separation", 2)
	masthead.add_child(institution)
	institution.add_child(_center_label(identity.institution("university", _arabic), 28, UI.TEXT, true))
	institution.add_child(_center_label(identity.institution("college", _arabic), 19, UI.MUTED))
	institution.add_child(_center_label(identity.institution("department", _arabic), 16, UI.MUTED))
	var college_logo := _emblem(identity.logo("college_logo"), identity.institution("college", _arabic), "CollegeLogo")
	masthead.add_child(college_logo)
	_stages.assign([university_logo, college_logo, institution])

	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 0)
	page.add_child(heading)
	if credits:
		heading.add_child(_center_label(app.tr_text("Academic Credits", "البيانات الأكاديمية"), 20, UI.GOLD, true))
	heading.add_child(_center_label(identity.title(_arabic), 60 if not _arabic else 48, UI.TEXT, true, true))
	heading.add_child(_center_label(identity.subtitle(_arabic), 18, UI.MUTED))
	_stages.append(heading)

	var plaque := PanelContainer.new()
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plaque.custom_minimum_size.x = 602
	plaque.add_theme_stylebox_override("panel", UI.box(Color("#122031ee"), Color("#415669"), 8, 32, 15))
	page.add_child(plaque)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 6)
	plaque.add_child(details)

	var professor := HBoxContainer.new()
	professor.alignment = BoxContainer.ALIGNMENT_CENTER
	professor.add_theme_constant_override("separation", 9)
	details.add_child(professor)
	professor.add_child(UI.label(app.tr_text("Presented to:", "إشراف:"), 15, UI.MUTED))
	professor.add_child(UI.label(identity.presenter(_arabic), 19, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, UI.heading_font(_arabic, false)))

	var line := HSeparator.new()
	line.add_theme_stylebox_override("separator", UI.box(Color("#375063"), Color.TRANSPARENT, 0, 0, 0, 0))
	details.add_child(line)
	details.add_child(_center_label(app.tr_text("Presented by", "إعداد الطلبة"), 14, UI.MUTED, true))
	var roster := HBoxContainer.new()
	roster.add_theme_constant_override("separation", 36)
	details.add_child(roster)
	var names := identity.students(_arabic)
	_append_students(roster, names)
	_stages.append(plaque)

	var year := HBoxContainer.new()
	year.alignment = BoxContainer.ALIGNMENT_CENTER
	year.add_theme_constant_override("separation", 10)
	page.add_child(year)
	year.add_child(UI.label(app.tr_text("Academic Year", "السنة الدراسية"), 14, UI.MUTED))
	var calendar := _center_label(identity.academic_year(), 15, UI.GOLD, true)
	calendar.text_direction = Control.TEXT_DIRECTION_LTR
	year.add_child(calendar)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	page.add_child(actions)
	var main_action: Button
	if credits:
		main_action = app.make_button(app.tr_text("Main Menu", "القائمة الرئيسية"), app.show_menu, "PrimaryButton")
		main_action.name = "BackToMenuButton"
	else:
		main_action = app.make_button(app.tr_text("Start Simulation", "بدء المحاكاة"), app.start_simulation, "PrimaryButton")
		main_action.name = "StartSimulationButton"
	main_action.custom_minimum_size = Vector2(228, 47)
	main_action.add_theme_font_size_override("font_size", 18)
	actions.add_child(main_action)

	var locale := app.make_button(app.tr_text("العربية", "English"), app.toggle_language, "QuietButton") as Button
	locale.name = "LanguageButton"
	locale.custom_minimum_size.y = 47
	actions.add_child(locale)
	_stages.append(year)
	_stages.append(actions)
	_play_entrance()
	if not credits:
		main_action.grab_focus.call_deferred()


func _center_label(value: String, size_px: int, color: Color, bold := false, condensed := false) -> Label:
	var font: Font
	if bold:
		font = UI.heading_font(_arabic, condensed)
	return UI.label(value, size_px, color, HORIZONTAL_ALIGNMENT_CENTER, font)


func _emblem(texture: Texture2D, display_name: String, node_name: String) -> Control:
	var mount := PanelContainer.new()
	mount.name = node_name
	mount.custom_minimum_size = Vector2(106, 106)
	mount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mount.tooltip_text = display_name
	mount.add_theme_stylebox_override("panel", UI.box(Color("#fbfbfa"), Color("#acc1cc"), 8, 8, 8))
	var logo := TextureRect.new()
	logo.texture = texture
	logo.accessibility_name = display_name
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.add_child(logo)
	if texture == null:
		var fallback := UI.label(display_name, 12, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		fallback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mount.add_child(fallback)
	return mount


func _append_students(roster: HBoxContainer, names: PackedStringArray) -> void:
	var first_column_size := ceili(names.size() / 2.0)
	var columns: Array[VBoxContainer] = []
	for column_index in 2:
		var column := VBoxContainer.new()
		column.name = "StudentColumn%d" % (column_index + 1)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 1)
		roster.add_child(column)
		columns.append(column)
	for index in names.size():
		var column_index := int(index >= first_column_size)
		var student := _center_label(names[index], 16, UI.TEXT)
		student.name = "Student%d" % (index + 1)
		columns[column_index].add_child(student)


func _play_entrance() -> void:
	if not _motion:
		return
	for index in _stages.size():
		var element := _stages[index]
		element.modulate.a = 0.0
		var motion := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		motion.tween_interval(float(maxi(0, index - 1)) * 0.09)
		motion.tween_property(element, "modulate:a", 1.0, 0.50)
