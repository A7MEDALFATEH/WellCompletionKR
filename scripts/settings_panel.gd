extends CenterContainer

const UI := preload("res://scripts/visual_theme.gd")

var _app: Control
var _body: VBoxContainer


func setup(app: Control) -> void:
	_app = app
	name = "SettingsPanel"
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 552
	panel.add_theme_stylebox_override("panel", UI.box(Color("#152434"), Color("#52708a"), 8, 25, 19))
	add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 9)
	panel.add_child(_body)

	var title := _row(_t("Settings", "الإعدادات"), 26)
	var close: Button = app.make_button(_t("Done", "تم"), app.close_settings, "QuietButton", "DoneButton")
	title.add_child(close)

	var options := _row(_t("Interface language", "لغة الواجهة"))
	var languages := OptionButton.new()
	languages.add_item("English")
	languages.add_item("العربية")
	languages.add_theme_font_override("font", UI.body_font(true))
	languages.get_popup().add_theme_font_override("font", UI.body_font(true))
	languages.select(int(app.language == "ar"))
	languages.item_selected.connect(func(index: int) -> void: app.set_language("ar" if index == 1 else "en"))
	options.add_child(languages)

	var mode := OptionButton.new()
	mode.add_item(_t("Student", "طالب"))
	mode.add_item(_t("Engineer", "مهندس"))
	mode.select(int(app.engineer_mode))
	mode.item_selected.connect(func(index: int) -> void: app.set_preference("engineer_mode", index == 1))
	_row(_t("Technical detail", "مستوى التفاصيل")).add_child(mode)

	var graphics := OptionButton.new()
	for item in [_t("Low", "منخفضة"), _t("Medium", "متوسطة"), _t("High", "عالية")]:
		graphics.add_item(item)
	graphics.select(app.graphics_quality)
	graphics.item_selected.connect(func(index: int) -> void: app.set_preference("graphics_quality", index))
	_row(_t("Graphics quality", "جودة الرسوم")).add_child(graphics)

	_toggle(_t("Fullscreen", "ملء الشاشة"), app.is_fullscreen(), app.set_fullscreen)
	_toggle(_t("Reduced motion", "تقليل الحركة"), app.reduced_motion, func(active: bool) -> void: app.set_preference("reduced_motion", active))
	_toggle(_t("Completion Guide", "دليل الإكمال"), app.advisor_enabled, func(active: bool) -> void: app.set_preference("advisor_enabled", active))
	_toggle(_t("Shadows", "الظلال"), app.shadows_enabled, func(active: bool) -> void: app.set_preference("shadows_enabled", active))
	_slider(_t("Flow particles", "جسيمات الجريان"), app.particle_density, "particle_density")
	_slider(_t("Sound effects", "المؤثرات الصوتية"), app.effects_volume, "effects_volume")
	_slider(_t("Ambient sound", "الصوت المحيطي"), app.ambience_volume, "ambience_volume")
	_slider(_t("Narration", "التعليق الصوتي"), app.narration_volume, "narration_volume")
	close.grab_focus.call_deferred()


func _row(title: String, font_size := 16) -> HBoxContainer:
	var row := HBoxContainer.new()
	_body.add_child(row)
	row.add_child(UI.label(title, font_size, UI.TEXT))
	row.add_child(UI.spacer())
	return row


func _toggle(title: String, value: bool, method: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.accessibility_name = title
	toggle.toggled.connect(method)
	_row(title).add_child(toggle)


func _slider(title: String, value: float, key: String) -> void:
	var slider := HSlider.new()
	slider.custom_minimum_size.x = 145
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.accessibility_name = title
	slider.value_changed.connect(func(next: float) -> void: _app.set_preference(key, next))
	_row(title).add_child(slider)


func _t(english: String, arabic: String) -> String:
	return _app.tr_text(english, arabic)
