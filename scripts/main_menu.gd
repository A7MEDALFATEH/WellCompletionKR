extends ScrollContainer

const UI := preload("res://scripts/visual_theme.gd")
const Diagram := preload("res://scripts/module_diagram.gd")

var _app: Control
var _arabic := false


func setup(app: Control) -> void:
	_app = app
	_arabic = app.language == "ar"
	name = "MainMenu"
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	var centering := CenterContainer.new()
	centering.size_flags_horizontal = SIZE_EXPAND_FILL
	centering.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(centering)
	var margins := UI.margin(35, 28)
	centering.add_child(margins)
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = 1050
	page.add_theme_constant_override("separation", 27)
	margins.add_child(page)

	var toolbar := HBoxContainer.new()
	page.add_child(toolbar)
	var institution := UI.label(app.identity.institution("department", _arabic), 16, UI.MUTED)
	toolbar.add_child(institution)
	toolbar.add_child(UI.spacer())
	toolbar.add_child(app.make_button(_t("Academic Credits", "البيانات الأكاديمية"), app.show_credits, "QuietButton", "AcademicCreditsButton"))
	toolbar.add_child(app.make_button(_t("العربية", "English"), app.toggle_language, "QuietButton", "LanguageButton"))
	toolbar.add_child(app.make_button(_t("Settings", "الإعدادات"), app.show_settings, "QuietButton", "SettingsButton"))

	var identity := VBoxContainer.new()
	identity.add_theme_constant_override("separation", 3)
	page.add_child(identity)
	identity.add_child(UI.label(app.identity.title(_arabic), 60 if not _arabic else 48, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, UI.heading_font(_arabic)))
	identity.add_child(UI.label(app.identity.subtitle(_arabic), 19, UI.MUTED))

	var modules := HBoxContainer.new()
	modules.add_theme_constant_override("separation", 15)
	page.add_child(modules)
	_card(modules, "explore", _t("Explore", "استكشاف"),
		_t("Inspect the well and see how completion equipment operates.", "افحص البئر وشاهد كيفية تشغيل معدات الإكمال."), 8)
	_card(modules, "experiment", _t("Experiment", "تجارب"),
		_t("Change inputs and measure their effects in six engineering labs.", "غيّر المدخلات وقِس تأثيرها في ست تجارب هندسية."), 6)
	_card(modules, "mission", _t("Complete the Well", "أكمل البئر"),
		_t("Plan a completion and evaluate your decisions from reservoir to production.", "خطط لإكمال البئر وقيّم قراراتك من المكمن إلى الإنتاج."), 6)

	var bottom := HBoxContainer.new()
	page.add_child(bottom)
	var notice := UI.label(_t("For educational use", "للاستخدام التعليمي"), 14, UI.MUTED)
	bottom.add_child(notice)
	bottom.add_child(UI.spacer())
	bottom.add_child(app.make_button(_t("Presentation Mode", "وضع العرض"), app.start_presentation, "QuietButton", "PresentationButton"))
	if not OS.has_feature("web"):
		bottom.add_child(app.make_button(_t("Exit", "خروج"), app.close_application, "QuietButton", "ExitButton"))


func _card(parent: HBoxContainer, section: String, title: String, description: String, total: int) -> void:
	var button: Button = _app.make_button("", _app.open_module.bind(section), "", section.capitalize() + "ModuleButton")
	button.tooltip_text = title
	button.accessibility_name = title
	button.custom_minimum_size = Vector2(338, 270)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", UI.box(Color("#142334f5"), UI.BORDER, 7, 0, 0))
	button.add_theme_stylebox_override("hover", UI.box(Color("#20384b"), UI.BLUE, 7, 0, 0))
	button.add_theme_stylebox_override("pressed", UI.box(Color("#1a2e3c"), UI.GOLD, 7, 0, 0))
	parent.add_child(button)
	var margins := UI.margin(15, 14)
	margins.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margins.mouse_filter = MOUSE_FILTER_IGNORE
	button.add_child(margins)
	margins.minimum_size_changed.connect(func() -> void:
		button.custom_minimum_size.y = maxf(270.0, margins.get_combined_minimum_size().y)
	)
	var content := VBoxContainer.new()
	content.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 8)
	margins.add_child(content)
	var art := Diagram.new()
	art.section = section
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.custom_minimum_size.y = 113
	content.add_child(art)

	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_child(row)
	var heading := UI.label(title, 30, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, UI.heading_font(_arabic))
	row.add_child(heading)
	row.add_child(UI.spacer())
	var arrow := UI.label("‹" if _arabic else "›", 28, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	row.add_child(arrow)

	var body := UI.label(description, 15, UI.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(body)
	var complete := mini(int(_app.progress.get(section, 0)), total)
	var progress_label := UI.label(_t("%d of %d completed" % [complete, total], "اكتمل %d من %d" % [complete, total]), 13, UI.BLUE)
	content.add_child(progress_label)


func _t(english: String, arabic: String) -> String:
	return _app.tr_text(english, arabic)
