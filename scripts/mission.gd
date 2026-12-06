extends Control

const Cases = preload("res://mission/cases.gd")
const WellView = preload("res://mission/well_view.gd")
const LAST_CHAPTER := 5
const GOLD := Color("#f3bf73")
const MUTED := Color("#b0c3d3")
const TEAL := Color("#8fded4")
const AMBER := Color("#f5bc8c")
const RULE := Color("#324758")

var app
var chapter := 0
var furthest := 0
var choices: Dictionary = {}
var complete := false
var equipment_focus := 0
var reference_open := false
var presentation_snapshot: Dictionary = {}
var presentation_paused := false
var playback_paused := false
var playback_button: Button
var well_view: SubViewportContainer
var page: VBoxContainer
var step_row: HBoxContainer
var main_title: Label
var back_button: Button
var restart_button: Button
var left_note: Label
var legend: HBoxContainer
var equipment_row: HBoxContainer
var next_button: Button
var previous_button: Button
var reset_dialog: ConfirmationDialog
var details_scroll: ScrollContainer


func setup(owner_app: Control) -> void:
	app = owner_app
	_restore()
	_build()
	_render()


func refresh_preferences() -> void:
	if not is_instance_valid(page):
		return
	if not app.presentation_mode and not presentation_snapshot.is_empty():
		end_presentation()
	else:
		_render()


func presentation_focus(_step: int) -> void:
	if presentation_snapshot.is_empty():
		presentation_snapshot = {
			"chapter": chapter,
			"furthest": furthest,
			"choices": choices,
			"complete": complete,
			"equipment_focus": equipment_focus,
			"playback_paused": playback_paused,
		}
	chapter = LAST_CHAPTER
	furthest = LAST_CHAPTER
	choices = {"0": "oil", "1": "cased", "2": "integrity", "3": "correct", "4": "targeted", "5": "joint"}
	complete = true
	equipment_focus = 0
	playback_paused = false
	_render()
	well_view.guide_production()


func set_presentation_paused(paused: bool) -> void:
	presentation_paused = paused
	well_view.set_motion_paused(paused)


func end_presentation() -> void:
	if presentation_snapshot.is_empty():
		return
	chapter = presentation_snapshot["chapter"]
	furthest = presentation_snapshot["furthest"]
	choices = presentation_snapshot["choices"]
	complete = presentation_snapshot["complete"]
	equipment_focus = presentation_snapshot["equipment_focus"]
	playback_paused = presentation_snapshot["playback_paused"]
	presentation_snapshot.clear()
	set_presentation_paused(false)
	_render()


func _restore() -> void:
	var saved = app.progress.get("mission_state", {})
	if saved is not Dictionary:
		return
	furthest = clampi(int(saved.get("furthest", 0)), 0, LAST_CHAPTER)
	chapter = clampi(int(saved.get("chapter", 0)), 0, furthest)
	var selected = saved.get("choices", {})
	if selected is Dictionary:
		for index in range(furthest + 1):
			var key := str(index)
			var choice := String(selected.get(key, ""))
			if not Cases.option(index, choice).is_empty():
				choices[key] = choice
	furthest = mini(furthest, choices.size())
	chapter = mini(chapter, furthest)
	complete = bool(saved.get("complete", false)) and choices.size() == LAST_CHAPTER + 1


func _save() -> void:
	if not presentation_snapshot.is_empty():
		return
	app.progress["mission_state"] = {
		"chapter": chapter,
		"furthest": furthest,
		"choices": choices.duplicate(),
		"complete": complete,
	}
	app.record_progress("mission", choices.size())
	app.save_progress()


func _build() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	layout.add_child(top)
	back_button = _button("", "MissionHome")
	back_button.pressed.connect(_go_home)
	top.add_child(back_button)

	main_title = _label("", 24, Color("#f1f5f9"), false)
	main_title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(main_title)
	restart_button = _button("", "RestartMission")
	top.add_child(restart_button)

	step_row = HBoxContainer.new()
	step_row.add_theme_constant_override("separation", 7)
	layout.add_child(step_row)

	var content := HBoxContainer.new()
	content.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	layout.add_child(content)
	var frame := _panel(Color("#15212d"), 1, 0)
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 1.64
	content.add_child(frame)
	var visual := VBoxContainer.new()
	visual.add_theme_constant_override("separation", 0)
	frame.add_child(visual)
	well_view = WellView.new()
	well_view.name = "MissionWellView"
	well_view.size_flags_vertical = SIZE_EXPAND_FILL
	well_view.custom_minimum_size = Vector2(280, 190)
	well_view.layout_direction = Control.LAYOUT_DIRECTION_LTR
	visual.add_child(well_view)

	var caption := _panel(Color("#172531"), 0, 12)
	visual.add_child(caption)
	var caption_content := VBoxContainer.new()
	caption_content.add_theme_constant_override("separation", 7)
	caption.add_child(caption_content)
	left_note = _label("", 13, MUTED, true)
	caption_content.add_child(left_note)
	legend = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 14)
	caption_content.add_child(legend)
	equipment_row = HBoxContainer.new()
	equipment_row.add_theme_constant_override("separation", 6)
	caption_content.add_child(equipment_row)

	var sidebar := _panel(Color("#192734"), 1, 13)
	sidebar.custom_minimum_size.x = 350.0
	sidebar.size_flags_horizontal = SIZE_EXPAND_FILL
	sidebar.size_flags_stretch_ratio = 1.0
	content.add_child(sidebar)
	var sidebar_layout := VBoxContainer.new()
	sidebar_layout.add_theme_constant_override("separation", 10)
	sidebar.add_child(sidebar_layout)

	details_scroll = ScrollContainer.new()
	details_scroll.name = "MissionDetails"
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	sidebar_layout.add_child(details_scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 9)
	details_scroll.add_child(page)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	sidebar_layout.add_child(footer)
	previous_button = _button("", "PreviousChapter")
	previous_button.pressed.connect(func(): _open(chapter - 1))
	footer.add_child(previous_button)
	next_button = _button("", "NextChapter")
	next_button.size_flags_horizontal = SIZE_EXPAND_FILL
	next_button.add_theme_stylebox_override("normal", _button_style(Color("#b47c35")))
	next_button.add_theme_stylebox_override("hover", _button_style(Color("#cb964d")))
	next_button.add_theme_stylebox_override("pressed", _button_style(Color("#9e692b")))
	next_button.add_theme_color_override("font_color", Color("#111b25"))
	next_button.add_theme_color_override("font_hover_color", Color("#111b25"))
	next_button.add_theme_color_override("font_pressed_color", Color("#111b25"))
	next_button.pressed.connect(_advance)
	footer.add_child(next_button)

	reset_dialog = ConfirmationDialog.new()
	reset_dialog.name = "RestartMissionConfirm"
	reset_dialog.confirmed.connect(_restart)
	add_child(reset_dialog)
	restart_button.pressed.connect(func(): reset_dialog.popup_centered(Vector2i(360, 144)))


func _render() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_RTL if app.language == "ar" else Control.LAYOUT_DIRECTION_LTR
	var big: bool = app.presentation_mode
	var showing_demo := not presentation_snapshot.is_empty()
	back_button.visible = not showing_demo
	restart_button.visible = not showing_demo
	step_row.visible = not showing_demo
	previous_button.visible = not showing_demo
	next_button.visible = not showing_demo
	main_title.text = _t("Complete the Well", "أكمل البئر")
	main_title.add_theme_font_size_override("font_size", 30 if big else 24)
	back_button.text = _t("Main menu", "القائمة الرئيسية")
	restart_button.text = _t("Restart mission", "أعد المهمة")
	reset_dialog.title = _t("Restart the mission?", "هل تريد إعادة المهمة؟")
	reset_dialog.dialog_text = _t("Start again from the reservoir chapter and clear the six mission choices.", "ابدأ مجددًا من فصل المكمن وامسح اختيارات المهمة الستة.")
	reset_dialog.ok_button_text = _t("Restart mission", "أعد المهمة")
	reset_dialog.cancel_button_text = _t("Cancel", "إلغاء")
	_rebuild_steps()
	_rebuild_legend()

	_clear(page)
	var info: Dictionary = Cases.CHAPTERS[chapter]
	var choice: Dictionary = Cases.option(chapter, String(choices.get(str(chapter), "")))
	var debrief_now := complete and chapter == LAST_CHAPTER
	var production := chapter == LAST_CHAPTER and not choice.is_empty()
	var result := Cases.engineering_result(choices)
	well_view.update_well(chapter, choices, production, result["efficiency"], {
		"reduced_motion": app.reduced_motion,
		"particle_density": app.particle_density,
		"graphics_quality": app.graphics_quality,
		"shadows_enabled": app.shadows_enabled,
	})
	if equipment_focus > 0:
		_focus_view(equipment_focus)
	well_view.flow_paused = playback_paused
	well_view.set_motion_paused(showing_demo and presentation_paused)
	if showing_demo:
		_render_presentation(result)
		return

	previous_button.text = _t("Back", "رجوع")
	previous_button.disabled = chapter == 0
	if debrief_now:
		next_button.disabled = false
		next_button.text = _t("Return to main menu", "العودة إلى القائمة")
		_render_debrief(result)
		_add_lecture_panel()
		return

	next_button.disabled = choice.is_empty()
	next_button.text = _t("Next chapter", "الفصل التالي") if chapter < LAST_CHAPTER else _t("View evaluation", "عرض التقييم")
	page.add_child(_label(_pair(info["title"]), 26 if big else 22, Color("#f4f7fa"), true))
	page.add_child(_label(_pair(info["goal"]), 17 if big else 14, Color("#d9e6ee"), true))
	_add_card(page, _pair(info["facts"]), Color("#1c2e3d"), MUTED, 15 if big else 13)
	page.add_child(_label(_pair(info["question"]), 17 if big else 15, Color("#f4f7fa"), true))
	var options := ButtonGroup.new()
	for option: Dictionary in info["choices"]:
		var btn := _button(_pair(option["label"]), "Decision_" + String(option["id"]))
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT if app.language == "ar" else HORIZONTAL_ALIGNMENT_LEFT
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.tooltip_text = btn.text
		btn.add_theme_stylebox_override("normal", _button_style(Color("#172736"), RULE))
		btn.add_theme_stylebox_override("hover", _button_style(Color("#243e52"), Color("#60849d")))
		btn.add_theme_font_size_override("font_size", 16 if big else 14)
		btn.toggle_mode = true
		btn.button_group = options
		btn.button_pressed = not choice.is_empty() and choice["id"] == option["id"]
		if btn.button_pressed:
			btn.add_theme_stylebox_override("pressed", _button_style(Color("#34485a"), GOLD))
		btn.pressed.connect(_pick.bind(String(option["id"])))
		page.add_child(btn)

	if not choice.is_empty():
		var accent := TEAL if int(choice["scores"][1]) >= 85 else AMBER
		_add_card(page, _pair(choice["result"]), Color("#203340"), accent, 15 if big else 13)
	if production:
		_render_result(result)
	if app.advisor_enabled:
		_add_card(page, _t("Completion Guide", "دليل الإكمال") + "\n" + _pair(info["advisor"]), Color("#222e35"), GOLD, 15 if big else 13)
	_add_lecture_panel()


func _add_lecture_panel() -> void:
	var toggle := _button(_t("Lecture reference", "مرجع المحاضرة"), "MissionLectureReference")
	toggle.toggle_mode = true
	toggle.button_pressed = reference_open
	page.add_child(toggle)
	var panel := _panel(Color("#1c2e3d"), 0, 10)
	panel.visible = reference_open
	page.add_child(panel)
	var copy := _t("Well Completion Operations · Faaiz · 2026 course PDF", "عمليات إكمال الآبار · فائز · ملف مقرر 2026")
	panel.add_child(_label(copy + "\n" + _pair(Cases.LECTURE_LINKS[chapter]), 13, MUTED, true))
	toggle.toggled.connect(func(open: bool):
		reference_open = open
		panel.visible = open
	)


func _rebuild_steps() -> void:
	_clear(step_row)
	for index in Cases.CHAPTERS.size():
		var info: Dictionary = Cases.CHAPTERS[index]
		var step := _button(_pair(info["short"]), "MissionChapter%d" % (index + 1))
		step.size_flags_horizontal = SIZE_EXPAND_FILL
		step.disabled = index > furthest
		step.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if index == chapter:
			step.add_theme_stylebox_override("normal", _button_style(Color("#354456"), GOLD))
			step.add_theme_color_override("font_color", GOLD)
		step.pressed.connect(_open.bind(index))
		step_row.add_child(step)


func _rebuild_legend() -> void:
	_clear(legend)
	_clear(equipment_row)
	var hints: Array = [
		["Drag to orbit · Scroll to zoom · Illustrative well", "اسحب للدوران · مرّر للتكبير · بئر توضيحية"],
		["Compare casing coverage and reservoir contact", "قارن امتداد التغليف والاتصال بالمكمن"],
		["Cement, casing and completion fluid protect different parts of the well", "يحمي الإسمنت والتغليف ومائع الإكمال أجزاء مختلفة من البئر"],
		["Choose a component to inspect the cutaway", "اختر مكونًا لفحص المقطع الداخلي"],
		["Lines show possible reservoir communication", "تُظهر الخطوط مسارات الاتصال المحتملة بالمكمن"],
		["Flow animation and efficiency are illustrative", "حركة الجريان والكفاءة قيم توضيحية"],
	]
	left_note.text = _pair(hints[chapter])
	var has_focus_controls := chapter == 2 or chapter == 3
	var has_flow_controls: bool = (
		chapter == LAST_CHAPTER
		and choices.has(str(chapter))
		and not app.reduced_motion
		and app.particle_density > 0.0
		and presentation_snapshot.is_empty()
	)
	equipment_row.visible = has_focus_controls or has_flow_controls
	legend.visible = not has_focus_controls
	if has_focus_controls:
		var names := [["Full view", "العرض الكامل"], ["Packer", "السدادة"], ["Safety valve", "صمام الأمان"], ["Tree", "شجرة البئر"]]
		if chapter == 2:
			names = [["Full view", "العرض الكامل"], ["Casing and cement", "التغليف والإسمنت"], ["Completion fluid", "مائع الإكمال"], ["Well control", "السيطرة على البئر"]]
		for index in names.size():
			var button := _button(_pair(names[index]), "FocusEquipment%d" % index)
			button.size_flags_horizontal = SIZE_EXPAND_FILL
			button.add_theme_font_size_override("font_size", 13)
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			button.pressed.connect(_focus.bind(index))
			equipment_row.add_child(button)
	else:
		_add_legend_item(_t("Gas", "الغاز"), Color("#b48696"))
		_add_legend_item(_t("Oil", "النفط"), Color("#c89561"))
		_add_legend_item(_t("Water", "الماء"), Color("#73afc9"))
	if has_flow_controls:
		playback_button = _button("", "MissionFlowPause")
		playback_button.add_theme_font_size_override("font_size", 13)
		playback_button.pressed.connect(_toggle_playback)
		_update_playback_caption()
		equipment_row.add_child(playback_button)
		var replay := _button(_t("Replay flow", "أعد عرض الجريان"), "MissionFlowReplay")
		replay.add_theme_font_size_override("font_size", 13)
		replay.pressed.connect(_replay_flow)
		equipment_row.add_child(replay)


func _toggle_playback() -> void:
	playback_paused = not playback_paused
	well_view.flow_paused = playback_paused
	_update_playback_caption()


func _update_playback_caption() -> void:
	playback_button.text = _t("Resume flow", "استأنف الجريان") if playback_paused else _t("Pause flow", "أوقف الجريان مؤقتًا")


func _replay_flow() -> void:
	playback_paused = false
	well_view.restart_flow()
	_update_playback_caption()


func _add_legend_item(caption: String, color: Color) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 5)
	legend.add_child(item)
	var swatch := ColorRect.new()
	swatch.color = color
	swatch.custom_minimum_size = Vector2(10, 10)
	swatch.size_flags_vertical = SIZE_SHRINK_CENTER
	item.add_child(swatch)
	item.add_child(_label(caption, 13, MUTED, false))


func _render_result(result: Dictionary) -> void:
	var ef := float(result["efficiency"]) * 100.0
	var text := _t("Modeled completion efficiency", "كفاءة الإكمال المحسوبة") + "\n%.1f%%" % ef
	_add_card(page, text, Color("#213644"), TEAL, 17)
	if app.engineer_mode:
		var equation := "FE = D / (D + S)\nD = ln(250 m / 0.10 m) − 0.75 = %.3f\nS = %.1f + %.1f + %.1f = %.1f" % [
			result["reference"], result["formation"], result["configuration"], result["connection"], result["skin"],
		]
		var meaning := _t(
			"Skin terms represent formation, configuration and connection. Inputs are illustrative. Oil-only radial flow assumes equal drawdown and constant properties.",
			"تمثل حدود التلف التكوين ونوع الإكمال والاتصال. المدخلات توضيحية. يفترض الجريان الشعاعي للنفط وحده تساوي هبوط الضغط وثبات الخواص."
		)
		var calculation := _label(equation, 14, MUTED, true)
		calculation.text_direction = Control.TEXT_DIRECTION_LTR
		page.add_child(calculation)
		page.add_child(_label(meaning, 13, MUTED, true))


func _render_presentation(result: Dictionary) -> void:
	page.add_child(_label(_t("Production and evaluation", "الإنتاج والتقييم"), 29, Color("#f4f7fa"), true))
	page.add_child(_label(_t(
		"Follow the gold markers from the selected oil interval to the wellhead. Casing and cement separate the surrounding gas and water zones.",
		"تتبّع الجسيمات الذهبية من مقطع النفط المحدد إلى رأس البئر. يفصل التغليف والإسمنت نطاقي الغاز والماء المحيطين."
	), 17, MUTED, true))
	_render_result(result)
	var alternative := choices.duplicate()
	alternative["4"] = "restricted"
	var restricted := Cases.engineering_result(alternative)
	_add_card(page, _t(
		"Narrowing the connection increases flow resistance. The modeled efficiency drops to %.1f%% at the same drawdown.",
		"يزيد تضييق الاتصال مقاومة الجريان. تنخفض الكفاءة المحسوبة إلى %.1f%% عند هبوط الضغط نفسه."
	) % (restricted["efficiency"] * 100.0), Color("#21313c"), GOLD, 16)
	_add_lecture_panel()


func _render_debrief(result: Dictionary) -> void:
	page.add_child(_label(_t("Mission evaluation", "تقييم المهمة"), 25, Color("#f4f7fa"), true))
	_render_result(result)
	var has_contact_risk: bool = choices.get("0", "") != "oil" or choices.get("4", "") == "broad" or choices.get("1", "") == "open"
	if has_contact_risk:
		_add_card(page, _t(
			"The selected access can admit unwanted gas or water. That possibility falls outside this oil-only calculation.",
			"قد يسمح الاتصال المختار بدخول غاز أو ماء غير مرغوب فيه. يقع ذلك خارج حساب النفط أحادي الطور."
		), Color("#322e31"), AMBER, 13)
	page.add_child(_label(_t("Decision review", "مراجعة الاختيارات"), 17, Color("#f4f7fa"), false))
	page.add_child(_label(_t("Educational scores for this scenario. Each category is out of 100.", "درجات تعليمية لهذه الحالة. كل فئة من 100."), 13, MUTED, true))
	var totals := [0, 0, 0, 0]
	var improvements: Array[String] = []
	for index in Cases.CHAPTERS.size():
		var option: Dictionary = Cases.option(index, String(choices.get(str(index), "")))
		if option.is_empty():
			continue
		for category in totals.size():
			totals[category] += int(option["scores"][category])
		if int(option["scores"][1]) < 90:
			improvements.append(_pair(Cases.SUGGESTIONS[index]))
	for category in totals.size():
		_add_score(_pair(Cases.SCORE_LABELS[category]), roundi(float(totals[category]) / Cases.CHAPTERS.size()))
	var design: String = choices.get("1", "")
	var cost := _t("Moderate equipment complexity", "تعقيد متوسط للمعدات")
	match design:
		"open":
			cost = _t("Fewer completion components", "مكونات إكمال أقل")
		"selective":
			cost = _t("More components for independent control", "مكونات إضافية للتحكم المستقل")
	_add_card(page, _t("Relative equipment cost indicator", "مؤشر الكلفة النسبية للمعدات") + "\n" + cost, Color("#1e3040"), MUTED, 13)
	if improvements.is_empty():
		improvements.append(_t("Compare an alternative configuration or a restricted connection and explain how the results change.", "قارن تصميمًا بديلًا أو اتصالًا مقيّدًا واشرح كيف تتغير النتائج."))
	page.add_child(_label(_t("For your next run", "للمحاولة التالية"), 17, Color("#f4f7fa"), true))
	for tip: String in improvements:
		page.add_child(_label("• " + tip, 13, MUTED, true))


func _add_score(caption: String, score: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	var label := _label(caption, 13, MUTED, true)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(_label("%d / 100" % score, 14, GOLD, false))


func _pick(option_id: String) -> void:
	if choices.get(str(chapter), "") == option_id:
		return
	choices[str(chapter)] = option_id
	playback_paused = false
	complete = false
	_save()
	_render()
	var option := Cases.option(chapter, option_id)
	var effect := "flow" if chapter == LAST_CHAPTER else ("warning" if int(option["scores"][1]) < 65 else "ui")
	app.play_effect(effect)
	var option_button := page.get_node_or_null("Decision_" + option_id) as Button
	if option_button != null:
		option_button.grab_focus()


func _advance() -> void:
	if complete and chapter == LAST_CHAPTER:
		_go_home()
		return
	if not choices.has(str(chapter)):
		return
	if chapter == LAST_CHAPTER:
		complete = true
		_save()
		_render()
		details_scroll.scroll_vertical = 0
		app.play_effect("confirm")
		return
	furthest = maxi(furthest, chapter + 1)
	_open(chapter + 1)


func _open(index: int) -> void:
	if index < 0 or index > furthest or index == chapter:
		return
	chapter = index
	equipment_focus = 0
	playback_paused = false
	_save()
	_render()
	details_scroll.scroll_vertical = 0
	app.play_effect("ui")


func _focus(index: int) -> void:
	equipment_focus = index
	_focus_view(index)
	app.play_effect("mechanical")


func _focus_view(index: int) -> void:
	if chapter == 2:
		well_view.focus_preparation(index)
	else:
		well_view.focus_equipment(index)


func _go_home() -> void:
	_save()
	app.show_menu()


func _restart() -> void:
	chapter = 0
	furthest = 0
	choices.clear()
	complete = false
	equipment_focus = 0
	playback_paused = false
	_save()
	_render()
	details_scroll.scroll_vertical = 0
	app.play_effect("ui")


func _add_card(parent: Control, text: String, background: Color, foreground: Color, font_size: int) -> void:
	var panel := _panel(background, 0, 10)
	parent.add_child(panel)
	panel.add_child(_label(text, font_size, foreground, true))


func _panel(background: Color, border: int, padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = RULE
	style.set_border_width_all(border)
	style.set_corner_radius_all(7)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _button_style(background: Color, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _button(caption: String, node_name: String) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.name = node_name
	btn.custom_minimum_size.y = 35
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


func _label(caption: String, font_size: int, color: Color, wrap: bool) -> Label:
	var label := Label.new()
	label.text = caption
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _clear(parent: Node) -> void:
	for node: Node in parent.get_children():
		parent.remove_child(node)
		node.queue_free()


func _pair(translation: Array) -> String:
	return _t(String(translation[0]), String(translation[1]))


func _t(en: String, ar: String) -> String:
	return app.tr_text(en, ar)
