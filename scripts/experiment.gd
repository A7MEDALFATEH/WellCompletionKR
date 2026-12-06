extends Control

const Model = preload("res://experiment/model.gd")
const Visual = preload("res://experiment/visual.gd")
const LectureCharts = preload("res://experiment/lecture_charts.gd")
const WHITE := Color("#f1f5f9")
const MUTED := Color("#a6bccb")
const GOLD := Color("#e0af60")
const BLUE := Color("#66c1f3")
const RED := Color("#f1988e")
const GREEN := Color("#66d2a1")

const LAB_NAMES := [
	["Hydraulic Packer", "العازل الهيدروليكي"],
	["Flow Control", "التحكم بالجريان"],
	["Formation Skin", "سكين التكوين"],
	["Partial Penetration", "الاختراق الجزئي"],
	["Configuration Skin", "سكين التهيئة"],
	["Completion Efficiency", "كفاءة الإكمال"],
]
const LAB_OBJECTIVES := [
	["Find how pressure and piston area determine hydraulic setting force.", "اكتشف كيف يحدد الضغط ومساحة المكبس قوة التثبيت الهيدروليكية."],
	["Compare how the sleeve, check valve and safety valve control the fluid path.", "قارن تحكم الكم المنزلق وصمام عدم الرجوع وصمام الأمان بمسار المائع."],
	["Observe how near-wellbore permeability changes flow resistance.", "لاحظ كيف تغير النفاذية قرب البئر مقاومة الجريان."],
	["Explore how shortening the open interval concentrates inflow.", "استكشف كيف يؤدي تقصير المقطع المفتوح إلى تركيز الجريان الداخل."],
	["Convert a supplied chart skin value to the full pay-thickness basis.", "حوّل قيمة السكين المعطاة من المخطط إلى أساس السمك المنتج الكلي."],
	["Combine skin components and calculate their effect on oil production.", "اجمع مركبات السكين واحسب أثرها على إنتاج النفط."],
]
const QUESTIONS := [
	["Predict what happens to the setting force if opposing pressure rises.", "توقّع ماذا يحدث لقوة التثبيت عندما يزداد الضغط المعاكس."],
	["Predict which valve stops reverse flow without an operator command.", "توقّع أي صمام يوقف الجريان العكسي دون أمر من المشغل."],
	["Predict the sign of skin when the altered zone is less permeable.", "توقّع إشارة السكين عندما تنخفض نفاذية النطاق المتأثر."],
	["Predict where the streamlines will converge when the interval narrows.", "توقّع مكان تلاقي خطوط الجريان عندما يضيق المقطع."],
	["Predict how halving the open interval changes the corrected skin.", "توقّع كيف يؤثر تنصيف المقطع المفتوح على السكين المصحح."],
	["Predict whether a negative total skin raises or lowers flow efficiency.", "توقّع ما إذا كان السكين الكلي السالب يرفع كفاءة الجريان أم يخفضها."],
]
const ANSWERS := [
	["An increase in opposing pressure reduces differential pressure and setting force.", "ارتفاع الضغط المعاكس يقلل فرق الضغط وقوة التثبيت."],
	["An intact check valve closes under reverse pressure. A stuck or leaking mechanism can permit backflow.", "صمام عدم الرجوع السليم يغلق تحت الضغط العكسي. وقد يسمح العطل بجريان عكسي."],
	["Lower near-wellbore permeability gives positive skin and increases pressure loss near the well.", "انخفاض النفاذية قرب البئر يعطي سكينًا موجبًا ويزيد فقد الضغط قرب البئر."],
	["The same region of reservoir must feed fluid through a shorter opening, concentrating flow near that interval.", "يغذي الجزء نفسه من المكمن المائع عبر فتحة أقصر، فيتركز الجريان قرب المقطع."],
	["With the same chart value, halving the open interval doubles the corrected configuration-skin term.", "عند ثبات قيمة المخطط، يؤدي تنصيف المقطع المفتوح إلى مضاعفة مركبة سكين التهيئة المصححة."],
	["A negative skin decreases the model's resistance, so actual flow may exceed the unstimulated reference.", "السكين السالب يخفض مقاومة النموذج، لذا يمكن أن يتجاوز الجريان الفعلي الجريان المرجعي."],
]
const PRESETS := [
	[[1600.0, 400.0, 6.0], [2200.0, 400.0, 6.0], [1600.0, 1400.0, 6.0]],
	[[0, 0, 0.8], [1, 0, -0.8], [1, 2, -0.8]],
	[[100.0, 100.0, 3.0], [100.0, 250.0, 3.0], [100.0, 25.0, 3.0]],
	[[15.0, 0.0, false], [25.0, 0.0, false], [7.5, 0.0, false]],
	[[15.0, 0.0, 2, false, 0.0], [22.5, 0.0, 1, false, 5.0], [7.5, 0.0, 0, false, 0.0]],
	[[0.0, 0.0, 0.0], [-2.0, 0.0, 0.0], [3.0, 2.0, 1.0]],
]

var app
var selected_lab := 0
var lab_values: Array = []
var completed := {}
var inspector: VBoxContainer
var controls: VBoxContainer
var result: Label
var details: Label
var lab_tabs: Array[Button] = []
var objective: Label
var prediction: Label
var visual
var chart_button: Button
var guide_button: Button
var comparison_button: CheckButton
var animation_button: Button
var question_button: Button
var answer_open := false
var comparison_open := false
var chart_open := false
var playing := true
var pending_coordinator := false
var lecture_example := false
var guided_chart := true
var presentation_snapshot := {}

func setup(application) -> void:
	app = application
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	lab_values = PRESETS.map(func(lab: Array) -> Array: return lab[0].duplicate())
	var saved: Variant = app.get("progress")
	if saved is Dictionary:
		var mask := int(saved.get("experiment_labs", 0))
		for index in range(LAB_NAMES.size()):
			if mask & (1 << index):
				completed[index] = true
	_build()
	select_lab(0)

func refresh_preferences() -> void:
	if not is_instance_valid(app):
		return
	if app.get("presentation_mode") != true and not presentation_snapshot.is_empty():
		lab_values = presentation_snapshot.values
		selected_lab = presentation_snapshot.lab
		chart_open = presentation_snapshot.chart
		playing = presentation_snapshot.playing
		lecture_example = presentation_snapshot.lecture
		pending_coordinator = presentation_snapshot.pending
		presentation_snapshot.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	lab_tabs.clear()
	_build()
	_rebuild_lab()

func select_lab(index: int) -> void:
	if index < 0 or index >= LAB_NAMES.size():
		return
	selected_lab = index
	answer_open = false
	chart_open = index == 5
	_rebuild_lab()

func presentation_focus(step: int) -> void:
	if presentation_snapshot.is_empty():
		presentation_snapshot = {
			"values": lab_values.duplicate(true),
			"lab": selected_lab,
			"chart": chart_open,
			"playing": playing,
			"lecture": lecture_example,
			"pending": pending_coordinator,
		}
	playing = true
	if step == 3:
		select_lab(2)
		_apply_preset(2)
	elif step == 4:
		select_lab(5)
		_apply_preset(2)


func set_presentation_paused(paused: bool) -> void:
	playing = not paused
	_update_result()


func _build() -> void:
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, 28)
	for side in ["top", "bottom"]:
		page.add_theme_constant_override("margin_" + side, 18)
	add_child(page)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	page.add_child(layout)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	layout.add_child(top)
	var home := _button(top, _t("Home", "الرئيسية"), app.show_menu)
	home.name = "ExperimentHome"
	var heading := _label(top, _t("Engineering Laboratories", "المختبرات الهندسية"), 28)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(top, _t("Experiment", "التجارب"), 16, GOLD)
	var tabs := GridContainer.new()
	tabs.columns = 6
	tabs.add_theme_constant_override("h_separation", 7)
	layout.add_child(tabs)
	for index in range(LAB_NAMES.size()):
		var tab := _button(tabs, _pair(LAB_NAMES[index]), select_lab.bind(index))
		tab.name = "Lab%d" % (index + 1)
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.toggle_mode = true
		lab_tabs.append(tab)
	objective = _label(layout, "", 18, WHITE)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.size_flags_vertical = SIZE_EXPAND_FILL
	layout.add_child(content)
	var view_stack := VBoxContainer.new()
	view_stack.size_flags_horizontal = SIZE_EXPAND_FILL
	view_stack.size_flags_stretch_ratio = 2.05
	view_stack.add_theme_constant_override("separation", 8)
	content.add_child(view_stack)
	var frame := PanelContainer.new()
	frame.name = "ExperimentViewport"
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", _panel_style(Color("#101b28")))
	view_stack.add_child(frame)
	var backdrop := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		backdrop.add_theme_constant_override("margin_" + side, 2)
	frame.add_child(backdrop)
	visual = Visual.new()
	visual.name = "LabVisual"
	visual.focus_mode = FOCUS_ALL
	visual.arabic = String(app.get("language")) == "ar"
	backdrop.add_child(visual)
	var view_bar := HFlowContainer.new()
	view_bar.add_theme_constant_override("h_separation", 8)
	view_stack.add_child(view_bar)
	animation_button = _button(view_bar, "", _toggle_animation)
	chart_button = _button(view_bar, "", _toggle_chart)
	guide_button = _button(view_bar, "", _toggle_guide)
	comparison_button = CheckButton.new()
	comparison_button.text = _t("Compare baseline", "قارن بخط الأساس")
	comparison_button.toggled.connect(_compare_toggled)
	comparison_button.set_pressed_no_signal(comparison_open)
	view_bar.add_child(comparison_button)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = 350
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#162432")))
	content.add_child(panel)
	var padding := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(padding)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	padding.add_child(scroll)
	inspector = VBoxContainer.new()
	inspector.add_theme_constant_override("separation", 9)
	inspector.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(inspector)
	controls = VBoxContainer.new()
	controls.name = "LabControls"
	controls.add_theme_constant_override("separation", 6)
	inspector.add_child(controls)
	var presets := HFlowContainer.new()
	presets.add_theme_constant_override("h_separation", 5)
	inspector.add_child(presets)
	var defaults := _button(presets, _t("Reset", "إعادة ضبط"), _apply_preset.bind(0))
	defaults.name = "ResetLab"
	_button(presets, _t("Alternative", "بديل"), _apply_preset.bind(1))
	_button(presets, _t("Damaged", "متضرر"), _apply_preset.bind(2))
	result = _label(inspector, "", 16, BLUE)
	result.name = "LabResult"
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details = _label(inspector, "", 14, MUTED)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	inspector.add_child(actions)
	question_button = _button(actions, _t("Why?", "لماذا؟"), _toggle_answer)
	var complete := _button(actions, _t("Mark complete", "تحديد كمكتمل"), _complete_lab)
	complete.name = "CompleteLab"
	prediction = _label(layout, "", 15, GOLD)
	prediction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _rebuild_lab() -> void:
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	for index in range(lab_tabs.size()):
		lab_tabs[index].set_pressed_no_signal(index == selected_lab)
	objective.text = _pair(LAB_OBJECTIVES[selected_lab])
	chart_button.visible = selected_lab in [2, 3, 4, 5]
	match selected_lab:
		0:
			_range(0, _t("Internal pressure (psi)", "الضغط الداخلي (psi)"), 0, 4000, 50)
			_range(1, _t("Opposing pressure (psi)", "الضغط المعاكس (psi)"), 0, 4000, 50)
			_range(2, _t("Effective area (in²)", "المساحة الفعّالة (in²)"), 1, 15, 0.5)
		1:
			_option(0, _t("Device", "المعدة"), [
				_t("Sliding sleeve", "الكم المنزلق"), _t("Check valve", "صمام عدم الرجوع"), _t("Safety valve", "صمام الأمان")
			])
			var conditions := [_t("Open command", "أمر الفتح"), _t("Close command", "أمر الإغلاق"), _t("Stuck shut", "عالق في وضع الإغلاق")]
			if int(lab_values[selected_lab][0]) == 1:
				conditions = [_t("Operating", "سليم"), _t("Stuck shut", "عالق في وضع الإغلاق"), _t("Leaking seat", "تسرب عند المقعد")]
			elif int(lab_values[selected_lab][0]) == 2:
				conditions[2] = _t("Stuck open", "عالق في وضع الفتح")
			_option(1, _t("Condition", "الحالة"), conditions)
			_range(2, _t("Relative drive, − reverse / + forward", "الدفع النسبي، − عكسي / + أمامي"), -1.0, 1.0, 0.1)
		2:
			_range(0, _t("Original permeability (mD)", "النفاذية الأصلية (mD)"), 5, 400, 5)
			_range(1, _t("Altered permeability (mD)", "النفاذية المتأثرة (mD)"), 5, 400, 5)
			if app.engineer_mode:
				_range(2, _t("Skin-zone radius (ft)", "نصف قطر نطاق السكين (ft)"), 0.5, 15.0, 0.25, true)
		3:
			_range(0, _t("Open interval (ft), pay = 25 ft", "المقطع المفتوح (ft)، السمك المنتج = 25 ft"), 1, 25, 0.5)
			_check(2, _t("Use a manual skin reading", "استخدم قراءة يدوية للسكين"))
			if lab_values[3][2]:
				_range(1, _t("Chart Sₚₚ (dimensionless)", "مخطط Sₚₚ (بلا أبعاد)"), 0, 30, 0.01, true)
		4:
			_range(0, _t("Open interval (ft), pay = 25 ft", "المقطع المفتوح (ft)، السمك المنتج = 25 ft"), 1, 25, 0.5)
			_option(2, _t("Illustrative contacts per foot", "نقاط تواصل توضيحية لكل قدم"), [
				_t("1 contact/ft", "نقطة واحدة/ft"), _t("2 contacts/ft", "نقطتان/ft"), _t("4 contacts/ft", "أربع نقاط/ft")
			])
			_range(4, _t("Illustrative channel depth (in)", "عمق القناة التوضيحي (in)"), 0, 30, 0.5)
			_check(3, _t("Use a manual skin reading", "استخدم قراءة يدوية للسكين"))
			if lab_values[4][3]:
				_range(1, _t("Chart S_c (dimensionless)", "مخطط S_c (بلا أبعاد)"), -5, 20, 0.01, true)
		5:
			_range(0, _t("Formation skin", "سكين التكوين"), -6, 25, 0.01, true)
			_range(1, _t("Partial penetration skin", "سكين الاختراق الجزئي"), 0, 30, 0.01, true)
			_range(2, _t("Corrected configuration skin", "سكين التهيئة المصحح"), -20, 50, 0.01, true)
			_button(controls, _t("Use results from labs 3–5", "استخدم نتائج المختبرات 3–5"), _carry_results)
			_button(controls, _t("Load lecture worked example", "تحميل مثال المحاضرة"), _load_lecture_example).name = "LectureExample"
	_update_result()

func _range(index: int, caption: String, from: float, to: float, step: float, spin_only := false) -> void:
	var title := _label(controls, caption, 14, WHITE)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	controls.add_child(line)
	var value: float = lab_values[selected_lab][index]
	var spin := SpinBox.new()
	spin.name = "Input%d" % (index + 1)
	spin.min_value = from
	spin.max_value = to
	spin.step = step
	spin.value = value
	spin.tooltip_text = caption
	spin.custom_minimum_size.x = 85
	var slider: HSlider
	if not spin_only:
		slider = HSlider.new()
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.min_value = from
		slider.max_value = to
		slider.step = step
		slider.value = value
		slider.tooltip_text = caption
		slider.value_changed.connect(func(next: float) -> void:
			spin.set_value_no_signal(next)
			_input_changed(index, next)
		)
		line.add_child(slider)
	else:
		spin.size_flags_horizontal = SIZE_EXPAND_FILL
	spin.value_changed.connect(func(next: float) -> void:
		if is_instance_valid(slider):
			slider.set_value_no_signal(next)
		_input_changed(index, next)
	)
	line.add_child(spin)

func _option(index: int, caption: String, options: Array) -> void:
	_label(controls, caption, 14)
	var selector := OptionButton.new()
	selector.name = "Input%d" % (index + 1)
	selector.fit_to_longest_item = false
	selector.tooltip_text = caption
	for option in options:
		selector.add_item(option)
	selector.select(int(lab_values[selected_lab][index]))
	selector.item_selected.connect(func(value: int) -> void: _input_changed(index, value))
	controls.add_child(selector)

func _check(index: int, caption: String) -> void:
	var check := CheckButton.new()
	check.text = caption
	check.set_pressed_no_signal(bool(lab_values[selected_lab][index]))
	check.toggled.connect(func(value: bool) -> void:
		lab_values[selected_lab][index] = value
		_rebuild_lab.call_deferred()
	)
	controls.add_child(check)

func _input_changed(index: int, value: Variant) -> void:
	lab_values[selected_lab][index] = value
	if selected_lab == 5:
		lecture_example = false
	if selected_lab == 1 and index == 0:
		lab_values[selected_lab][1] = 0
		_rebuild_lab.call_deferred()
	else:
		_update_result()

func _apply_preset(index: int) -> void:
	lab_values[selected_lab] = PRESETS[selected_lab][index].duplicate()
	pending_coordinator = false
	lecture_example = false
	_rebuild_lab()

func _toggle_answer() -> void:
	answer_open = not answer_open
	_update_result()

func _toggle_animation() -> void:
	playing = not playing
	_update_result()

func _toggle_chart() -> void:
	chart_open = not chart_open
	_update_result()

func _toggle_guide() -> void:
	guided_chart = not guided_chart
	if not guided_chart:
		var index := 2 if selected_lab == 3 else 3
		lab_values[selected_lab][index] = true
		_rebuild_lab()
	else:
		_update_result()

func _compare_toggled(value: bool) -> void:
	comparison_open = value
	_update_result()

func _complete_lab() -> void:
	if app.get("presentation_mode") == true:
		return
	completed[selected_lab] = true
	var mask := 0
	for index in completed:
		mask |= 1 << int(index)
	app.record_progress("experiment_labs", mask)
	app.record_progress("experiment", completed.size())
	_update_result()

func _carry_results() -> void:
	var formation := _formation()
	var partial: Array = lab_values[3]
	var configuration: Array = lab_values[4]
	var partial_skin := float(partial[1]) if partial[2] else _partial_reading(partial[0])
	var configuration_skin := float(configuration[1]) if configuration[3] else _configuration_reading(configuration[2], configuration[4])
	var corrected := Model.corrected_configuration_skin(configuration_skin, configuration[0], Model.PAY_THICKNESS_FT)
	lab_values[5] = [formation.get("skin", 0.0), partial_skin if is_finite(partial_skin) else 0.0, corrected if is_finite(corrected) else 0.0]
	pending_coordinator = not (is_finite(partial_skin) and is_finite(corrected))
	lecture_example = false
	_rebuild_lab()

func _load_lecture_example() -> void:
	var partial_skin := _partial_reading(15.0)
	lab_values[5] = [0.0, partial_skin, Model.corrected_configuration_skin(LectureCharts.CONFIGURATION_EXAMPLE_READING, 15.0, Model.PAY_THICKNESS_FT)]
	pending_coordinator = false
	lecture_example = true
	_rebuild_lab()

func _partial_reading(interval: float) -> float:
	var fraction := Model.perforated_fraction(interval, Model.PAY_THICKNESS_FT)
	if is_equal_approx(fraction, 1.0):
		return 0.0
	return LectureCharts.partial_skin(fraction, Model.PAY_THICKNESS_FT / Model.WELL_RADIUS_FT)

func _configuration_reading(geometry: int, depth: float) -> float:
	var contacts: int = [1, 2, 4][geometry]
	return LectureCharts.configuration_skin(contacts, depth)

func _formation() -> Dictionary:
	var values: Array = lab_values[2]
	return Model.formation_skin(values[0], values[1], values[2], Model.WELL_RADIUS_FT, Model.DRAINAGE_RADIUS_FT)

func _update_result() -> void:
	prediction.text = _pair(ANSWERS[selected_lab]) if answer_open else _pair(QUESTIONS[selected_lab])
	question_button.text = _t("Prediction", "التوقّع") if answer_open else _t("Why?", "لماذا؟")
	var complete := inspector.find_child("CompleteLab", true, false) as Button
	complete.text = _t("Completed", "مكتمل") if completed.has(selected_lab) else _t("Mark complete", "تحديد كمكتمل")
	complete.disabled = completed.has(selected_lab) or app.get("presentation_mode") == true
	chart_button.text = _t("Show diagram", "عرض المخطط التوضيحي") if chart_open else _t("Show chart", "عرض المنحنى")
	guide_button.visible = chart_open and selected_lab in [3, 4]
	guide_button.text = _t("Guided reading", "قراءة موجهة") if guided_chart else _t("Manual reading", "قراءة يدوية")
	guide_button.tooltip_text = _t("Switch between guided and manual chart reading", "التبديل بين القراءة الموجهة واليدوية للمخطط")
	visual.animation_enabled = not bool(app.get("reduced_motion"))
	visual.animate = playing and visual.animation_enabled
	animation_button.text = _t("Pause motion", "إيقاف الحركة") if visual.animate else _t("Play motion", "تشغيل الحركة")
	animation_button.disabled = not visual.animation_enabled
	animation_button.visible = not chart_open and selected_lab != 5
	var values: Array = lab_values[selected_lab]
	var model: Dictionary
	var outputs := ""
	var explanation := ""
	var engineering := ""
	match selected_lab:
		0:
			model = Model.hydraulic(values[0], values[1], values[2])
			if not model.is_empty():
				outputs = "ΔP = %+.0f psi\nF = %+.0f lbf  (%+.1f kN)\n" % [model.differential, model.force_lbf, model.force_kn]
				outputs += _t("Illustrative seal set", "تم تثبيت العازل توضيحيًا") if model.sealed else _t("Illustrative seal not set", "العازل غير مثبت توضيحيًا")
			explanation = _t("The piston moves when internal pressure exceeds opposing pressure. The example seal threshold is 8,000 lbf.", "يتحرك المكبس عندما يتجاوز الضغط الداخلي الضغط المعاكس. حمل تثبيت العازل في المثال 8000 lbf.")
			engineering = "F = (Pᵢ − Pₒ) × Aₑ\n" + _t("1 lbf = 4.44822 N. The illustrative threshold has no equipment rating.", "1 lbf = 4.44822 N. العتبة التوضيحية لا تمثل تصنيف المعدة.")
			if comparison_open:
				outputs += "\n" + _t("Normal baseline: 7,200 lbf", "خط الأساس العادي: 7200 lbf")
		1:
			model = Model.flow_path(values[0], values[1], values[2])
			if not model.is_empty():
				model["device"] = values[0]
				var directions := [
					_t("Reverse path active", "مسار الجريان العكسي نشط"),
					_t("No through flow", "لا يوجد جريان عابر"),
					_t("Forward path active", "مسار الجريان الأمامي نشط"),
				]
				outputs = directions[int(signf(model.direction)) + 1]
				if int(values[0]) == 1 and int(values[1]) == 2 and float(values[2]) < 0.0:
					outputs = _t("Reverse leakage through the seat", "تسرب عكسي عبر المقعد")
			var notes := [
				_t("The sleeve shifts to expose or cover lateral ports connecting the tubing and annulus.", "يتحرك الكم ليكشف أو يغطي الفتحات الجانبية بين الأنبوب والحيز الحلقي."),
				_t("Forward drive lifts the check valve. Reverse drive pushes an intact valve against its seat.", "يفتح الدفع الأمامي صمام عدم الرجوع. ويضغط الدفع العكسي الصمام السليم على مقعده."),
				_t("Holding the safety valve open allows through flow. A closure command isolates the tubing unless the valve is stuck open.", "إبقاء صمام الأمان مفتوحًا يسمح بالجريان. أمر الإغلاق يعزل الأنبوب ما لم يعلق الصمام مفتوحًا."),
			]
			explanation = notes[int(values[0])]
			engineering = _t("Qualitative states. The drive slider indicates direction and the particle speed is illustrative.", "حالات نوعية. يوضح المنزلق الاتجاه وسرعة الجسيمات توضيحية.")
			if comparison_open:
				outputs += "\n" + _t("Normal baseline: open sleeve, forward drive", "خط الأساس العادي: كم مفتوح ودفع أمامي")
		2:
			model = _formation()
			if not model.is_empty():
				model.merge({"skin_radius": values[2], "k_original": values[0], "k_altered": values[1]})
				outputs = "Sᶠᵐ = %+.3f\n" % model.skin
				var categories := [_t("Improved near-wellbore permeability", "نفاذية محسنة قرب البئر"), _t("Unaltered equivalent", "مكافئ للحالة غير المتأثرة"), _t("Formation damage", "ضرر التكوين")]
				outputs += categories[1 if is_zero_approx(model.skin) else int(signf(model.skin)) + 1]
			explanation = _t("A lower permeability zone uses more of the pressure drop close to the well at a fixed drawdown. Open the chart to see where.", "يستهلك النطاق الأقل نفاذية جزءًا أكبر من فرق الضغط قرب البئر عند ثبات فرق الضغط الكلي. افتح المنحنى لرؤية الموقع.")
			engineering = "Sᶠᵐ = (k / kₛ − 1) × ln(rₛ / r_w)\n" + _t("Two concentric regions with steady single-phase flow. Radius is logarithmic on the chart.", "نطاقان متحدا المركز مع جريان أحادي الطور مستقر. محور نصف القطر لوغاريتمي.")
			if comparison_open:
				outputs += "\n" + _t("Unaltered baseline: Sᶠᵐ = 0", "خط الأساس غير المتأثر: Sᶠᵐ = 0")
		3, 4:
			var fraction := Model.perforated_fraction(values[0], Model.PAY_THICKNESS_FT)
			var is_partial := selected_lab == 3
			var chart_input: float = fraction if is_partial else values[4]
			var digitized := _partial_reading(values[0]) if is_partial else _configuration_reading(values[2], chart_input)
			var entered := bool(values[2] if is_partial else values[3])
			var skin: float = values[1] if entered else digitized
			var show_reading := guided_chart or not chart_open
			model = {
				"fraction": fraction,
				"geometry": 0 if is_partial else values[2],
				"chart_input": chart_input,
				"chart_value": digitized,
				"guided": guided_chart,
			}
			outputs = "b = %.3f  (%.0f%%)\n" % [fraction, fraction * 100.0]
			if is_finite(skin) and (entered or show_reading):
				if is_partial:
					outputs += "Sₚₚ ≈ %.2f" % skin
				else:
					outputs += "S_c,chart ≈ %+.2f\nS_c,corrected ≈ %+.2f" % [skin, Model.corrected_configuration_skin(skin, values[0], Model.PAY_THICKNESS_FT)]
				if entered:
					outputs += "\n" + _t("Manual reading", "قراءة يدوية")
			if not is_finite(digitized):
				outputs = outputs.strip_edges() + "\n" + _t("Outside the digitized chart range", "خارج نطاق المخطط المرقمن")
			if entered and is_finite(digitized) and guided_chart:
				outputs += "\n" + _t("Digitized reading ≈ %.2f", "القراءة المرقمنة ≈ %.2f") % digitized
			if is_partial:
				explanation = _t("A shorter interval concentrates inflow and can add resistance. Interval selection may also help manage water or gas entry.", "يزيد المقطع الأقصر تركيز الجريان وقد يزيد المقاومة. قد يساعد اختيار المقطع في التحكم بدخول الماء أو الغاز.")
				engineering = "b = hₚ / hₜ\n" + _t("Fig. 1-40, PDF p. 92. The plotted case uses hₜ/r_w = 66.67. The prose labels this ratio differently from the chart's worked geometry.", "الشكل 1-40، صفحة PDF 92. تستخدم الحالة المرسومة hₜ/r_w = 66.67. يختلف تعريف النسبة في النص عن هندسة المخطط.")
			else:
				explanation = _t("Configuration skin is corrected by total thickness divided by the communicating thickness. The drawing shows abstract channels.", "يُصحح سكين التهيئة بقسمة السمك الكلي على سمك المقطع المتصل. يوضح الرسم قنوات مجردة.")
				engineering = "S_c,corrected = S_c,chart × hₜ / hₚ\n" + _t("Fig. 1-42, PDF pp. 106 and 131. Digitized positive one-sided curves; other conditions need an independent chart reading.", "الشكل 1-42، صفحات PDF 106 و131. منحنيات موجبة مرقمنة من جهة واحدة؛ تتطلب الحالات الأخرى قراءة مستقلة.")
			if comparison_open:
				outputs += "\n" + _t("Full interval baseline: b = 1.000", "خط أساس المقطع الكامل: b = 1.000")
		5:
			model = Model.efficiency(values[0], values[1], values[2])
			if not model.is_empty():
				outputs = "Sₜ = %+.3f\nqᵢ = %.1f STB/d\nqₐ = %.1f STB/d\nFE = %.1f%%\nΔPₛ = %+.1f psi" % [model.skin, model.ideal, model.actual, model.efficiency * 100.0, model.skin_pressure]
			explanation = _t("Positive skin reduces flow. Negative skin raises modeled flow when the radial denominator stays positive.", "السكين الموجب يخفض الجريان. السكين السالب يرفع الجريان المحسوب إذا بقي مقام معادلة الجريان الشعاعي موجبًا.")
			if pending_coordinator:
				explanation += "\n" + _t("Missing chart components are excluded by setting them to zero for this run.", "استبعدت مركبات المخطط غير المدخلة بجعلها صفرًا في هذه التجربة.")
			if lecture_example:
				explanation += "\n\n" + _t("Lecture example, PDF pp. 116–134. The chart reconstruction assumes Sᶠᵐ = 0, uses Fig. 1-40 at b = 0.60 and hₜ/r_w = 66.67, then computes 4.25 × 25/15 = 7.083 for corrected configuration skin. The lecture reports 47% efficiency.", "مثال المحاضرة، صفحات PDF 116–134. تفترض إعادة الحساب Sᶠᵐ = 0، وتستخدم الشكل 1-40 عند b = 0.60 و hₜ/r_w = 66.67، ثم تحسب 4.25 × 25/15 = 7.083 لسكين التهيئة المصحح. تُبلغ المحاضرة عن كفاءة 47٪.")
			engineering = "Sₜ = Sᶠᵐ + Sₚₚ + S_c,corr\nq = 0.00708 k h ΔP / [μ B (ln(rₑ / r_w) + Sₜ)]\nFE = qₐ / qᵢ\nΔPₛ = qₐ μ B Sₜ / (0.00708 k h)\n"
			engineering += _t("Illustrative steady-state run: k = 100 mD, h = 25 ft, ΔP = 1,000 psi, μ = 0.5 cP, B = 1.4 RB/STB, rₑ = 660 ft, r_w = 0.375 ft.", "مثال مستقر توضيحي: k = 100 mD، h = 25 ft، ΔP = 1000 psi، μ = 0.5 cP، B = 1.4 RB/STB، rₑ = 660 ft، r_w = 0.375 ft.")
			if comparison_open:
				outputs += "\n" + _t("No-skin baseline: FE = 100%", "خط أساس بلا سكين: FE = 100%")
	result.modulate = BLUE if not model.is_empty() else RED
	result.text = outputs if not model.is_empty() else _t("Outside model range. Check the selected values.", "خارج نطاق النموذج. تحقق من القيم المحددة.")
	details.text = explanation + ("\n\n" + engineering if app.engineer_mode else "")
	visual.update_lab(selected_lab, model, chart_open, comparison_open)

func _label(parent: Control, message: String, font_size: int, ink := WHITE) -> Label:
	var line := Label.new()
	line.text = message
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", ink)
	parent.add_child(line)
	return line

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.text = caption
	button.custom_minimum_size.y = 34
	if app.has_method("play_effect"):
		button.pressed.connect(app.play_effect.bind("ui"))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _panel_style(ink: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = ink
	style.border_color = Color("#304659")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style

func _t(english: String, arabic: String) -> String:
	return app.tr_text(english, arabic)

func _pair(translation: Array) -> String:
	return _t(translation[0], translation[1])
