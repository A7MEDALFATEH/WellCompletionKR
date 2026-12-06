extends SceneTree

var failures: PackedStringArray = []
var checks := 0
var app: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_engineering_model()
	if "--engineering-only" in OS.get_cmdline_user_args():
		_finish()
		return
	var scene_path := str(ProjectSettings.get_setting("application/run/main_scene"))
	var scene := load(scene_path) as PackedScene
	if scene == null:
		_check(false, "main scene loads")
		_finish()
		return
	app = scene.instantiate() as Control
	root.add_child(app)
	current_scene = app
	await _settle()
	_check(_has_text("Well Completion Commander"), "welcome title")
	_check(_has_academic_content(), "welcome contains full academic roster")
	_check(_logo_count() == 2, "welcome contains both texture logos")
	_check(_balanced_roster(), "welcome roster uses two balanced unnumbered columns")
	if not await _click(["Start Simulation"]):
		app.call("start_simulation")
		await _settle()
	await _click(["Skip", "Skip intro", "Skip introduction"], false)
	_check(_button(["Explore"]) != null, "Start Simulation leads to the main menu")
	if _button(["Explore"]) == null:
		app.call("show_menu")
		await _settle()

	if await _click(["Academic Credits", "Credits"]):
		_check(_has_academic_content(), "credits contains full academic roster")
		_check(_logo_count() == 2, "credits contains both texture logos")
		_check(_balanced_roster(), "credits roster uses the same balanced unnumbered columns")
		await _return_menu()
	var routes := [
		["Explore"],
		["Experiment"],
		["Complete the Well"]
	]
	for labels in routes:
		if await _click(labels):
			_check(_button(["Home", "Main Menu", "Back to Menu"]) != null, "module opens and offers a return to menu: " + labels[0])
			match labels[0]:
				"Explore":
					await _exercise_explore()
				"Experiment":
					await _exercise_experiment()
				"Complete the Well":
					await _exercise_mission()
			await _return_menu()
	for round in 2:
		if await _click(["Academic Credits", "Credits"]):
			await _return_menu()
	_check(_button(["Explore"]) != null, "main menu reachable after repeated navigation")

	await _check_language()
	await _check_settings()
	_check_narration()
	_finish()


func _exercise_explore() -> void:
	var explore: Control = app.get("_screen")
	if not await _click(["Production packer"]):
		return
	var initial_distance: float = explore.get("_distance")
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	explore.call("_viewport_input", zoom)
	_check(float(explore.get("_distance")) < initial_distance, "Explore wheel zoom changes camera distance")
	await _click(["Reset view"])
	_check(is_equal_approx(explore.get("_distance"), initial_distance), "Reset view restores camera distance")
	var toggle := _button(["X-Ray cutaway"]) as CheckButton
	if toggle != null:
		toggle.toggled.emit(false)
		await _settle()
		_check(not bool(explore.get("see_inside")), "X-Ray cutaway can be toggled")
	else:
		_check(false, "X-Ray cutaway is reachable")
	await _click(["Set packer"])
	_check(is_equal_approx(explore.get("goal"), 1.0), "Set packer changes mechanism state")
	await _click(["Failure"])
	_check(bool(explore.get("failed")), "Failure switches packer fault state")
	await _click(["Restore"])
	await _click(["Replay"])
	_check(not bool(explore.get("failed")) and bool(explore.get("running")), "restore/replay resumes normal mechanism")
	await _click(["Follow the fluid"])
	await _click(["Begin route"])
	_check(_has_text("Follow an illustrative oil particle"), "Follow the Fluid route is reachable")


func _exercise_experiment() -> void:
	var lab_result := app.find_child("LabResult", true, false) as Label
	if lab_result == null:
		_check(false, "experiment result is reachable")
		return
	var initial_result := lab_result.text
	await _click(["Damaged"])
	_check(lab_result.text != initial_result, "Damaged preset updates packer result")
	await _click(["Reset"])
	_check(lab_result.text == initial_result, "experiment Reset restores the baseline")
	for label in ["Hydraulic Packer", "Flow Control", "Formation Skin", "Partial Penetration", "Configuration Skin", "Completion Efficiency"]:
		if await _click([label]):
			_check(not lab_result.text.is_empty(), "experiment produces a result: " + label)
			await _click(["Mark complete"])
	_check(int(app.progress.get("experiment", 0)) == 6, "all six completed labs update the local progress counter")
	if await _click(["Load lecture worked example"]):
		_check(lab_result.text.contains("1552.2 STB/d") and lab_result.text.contains("45.9%"), "lecture preset recalculates 1,552.2 STB/d and 45.9%")
		_check(_has_text("The lecture reports 47% efficiency"), "lecture preset identifies the original reported result")
	if await _click(["Partial Penetration"]):
		_check(lab_result.text.contains("1.73"), "partial penetration chart supplies the reconstructed reading")
		await _click(["Show chart"])
		await _click(["Guided reading"])
		_check(_button(["Manual reading"]) != null, "chart reading can switch to manual")
		await _click(["Manual reading"])
		var lab_controls := app.find_child("LabControls", true, false)
		for item in _visible_nodes(lab_controls):
			if item is SpinBox:
				item.value = 24.0
				break
		await _settle()
		_check(_has_text("Outside the digitized chart range"), "unsupported contributing fraction shows a warning")


func _exercise_mission() -> void:
	var choices := ["oil", "cased", "integrity", "correct", "targeted", "joint"]
	for choice in choices:
		var option := app.find_child("Decision_" + choice, true, false) as Button
		var next := app.find_child("NextChapter", true, false) as Button
		if option == null or next == null:
			_check(false, "mission expected decision reachable: " + choice)
			return
		option.pressed.emit()
		await _settle()
		_check(not next.disabled, "mission records decision: " + choice)
		next.pressed.emit()
		await _settle()
	_check(_has_text("Mission evaluation"), "all six mission chapters lead to evaluation")
	_check(_has_text("69.5%"), "mission result agrees with independent scenario calculation")
	var state: Dictionary = app.progress.get("mission_state", {})
	_check(state.get("complete", false), "mission completion is saved in user progress")


func _check_engineering_model() -> void:
	var model = load("res://experiment/model.gd")
	if model == null:
		_check(false, "engineering model loads")
		return
	var low_force: Dictionary = model.hydraulic(2000.0, 1000.0, 3.0)
	var high_force: Dictionary = model.hydraulic(4000.0, 1000.0, 3.0)
	_check(low_force.force_lbf == 3000.0 and high_force.force_lbf == 9000.0, "packer force follows pressure differential at fixed area")
	_check(not low_force.sealed and high_force.sealed, "illustrative packer state follows force")
	_check(model.hydraulic(2000.0, 1000.0, 0.0).is_empty(), "zero piston area rejected")
	_check(model.formation_skin(100.0, 100.0, 4.0, 0.375, 660.0).skin == 0.0, "equal permeabilities give zero skin")
	_check(model.formation_skin(100.0, 50.0, 4.0, 0.375, 660.0).skin > 0.0, "reduced permeability gives positive skin")
	_check(model.formation_skin(100.0, 150.0, 4.0, 0.375, 660.0).skin < 0.0, "increased permeability gives negative skin")
	_check(model.formation_skin(100.0, 0.0, 4.0, 0.375, 660.0).is_empty(), "nonpositive altered permeability rejected")
	var pressure_near: float = model.radial_pressure_fraction(0.375, 100.0, 50.0, 4.0, 0.375, 660.0)
	var pressure_far: float = model.radial_pressure_fraction(660.0, 100.0, 50.0, 4.0, 0.375, 660.0)
	_check(is_equal_approx(pressure_near, 0.0) and is_equal_approx(pressure_far, 1.0), "normalized pressure plot endpoints")
	_check(is_equal_approx(model.perforated_fraction(15.0, 25.0), 0.6), "contributing fraction 15/25 = 0.6")
	_check(is_nan(model.perforated_fraction(26.0, 25.0)), "contributing interval above productive thickness rejected")
	_check(is_equal_approx(model.corrected_configuration_skin(1.5, 15.0, 25.0), 2.5), "chart skin is corrected by productive fraction")
	var baseline: Dictionary = model.efficiency(0.0, 0.0, 0.0)
	var damaged: Dictionary = model.efficiency(2.0, 0.5, 0.5)
	var enhanced: Dictionary = model.efficiency(-2.0, 0.0, 0.0)
	_check(is_equal_approx(baseline.efficiency, 1.0) and is_equal_approx(baseline.skin_pressure, 0.0), "zero skin gives unity efficiency and zero skin pressure")
	_check(absf(baseline.actual - 3383.578284617801) < 0.001, "independent 0-skin radial rate agrees to 0.001 STB/d")
	_check(damaged.actual < baseline.actual and damaged.skin_pressure > 0.0, "positive skin reduces rate at fixed drawdown")
	_check(enhanced.actual > baseline.actual and enhanced.efficiency > 1.0, "valid negative skin increases rate at fixed drawdown")
	_check(model.efficiency(-10.0, 0.0, 0.0).is_empty(), "nonpositive rate denominator rejected")
	_check(model.efficiency(0.0, 0.0, 0.0, 0.0).is_empty(), "zero drawdown rejected")
	var valve_closed: Dictionary = model.flow_path(1, 0, -1.0)
	var valve_leaking: Dictionary = model.flow_path(1, 2, -1.0)
	_check(valve_closed.direction == 0.0 and valve_leaking.direction < 0.0, "check valve blocks reverse flow unless fault selected")
	var chart = load("res://experiment/lecture_charts.gd")
	if chart != null:
		_check(absf(chart.partial_skin(0.6, 25.0 / 0.375) - 1.73426) < 0.0001, "Figure 1-40 example reading independently reproduced")
		_check(is_nan(chart.partial_skin(0.6, 19.9)) and is_nan(chart.partial_skin(0.6, 200.1)), "Figure 1-40 refuses curve-ratio extrapolation")
		_check(is_nan(chart.partial_skin(0.09, 50.0)) and is_nan(chart.partial_skin(0.81, 100.0)), "Figure 1-40 refuses fraction extrapolation")
		_check(is_equal_approx(chart.configuration_skin(4, 0.0), 4.25), "Figure 1-42 reproduces the cited configuration reading")
		_check(is_nan(chart.configuration_skin(4, 16.0)) and is_nan(chart.configuration_skin(3, 5.0)), "Figure 1-42 refuses unsupported curves and depths")
	else:
		_check(false, "lecture chart data loads")
	print("Reference case STB/d at skin 0, +3, −2: %.3f, %.3f, %.3f" % [baseline.actual, damaged.actual, enhanced.actual])


func _check_language() -> void:
	var language := _button(["العربية", "Arabic", "العربية / English"])
	if language == null:
		var settings := _button(["Settings"])
		if settings != null:
			settings.pressed.emit()
			await _settle()
			language = _button(["العربية", "Arabic", "العربية / English"])
	if language == null:
		_check(false, "Arabic language control reachable")
		await _return_menu()
		return
	language.pressed.emit()
	await _settle()
	app.call("show_welcome")
	await _settle()
	_check(_has_text("قائد إكمال الآبار"), "Arabic title is reachable after switching language")
	_check(_has_text("جامعة كركوك"), "Arabic institution text is present")
	_check(_has_text("Maryam Kamal"), "Arabic credits retain the configured roster")
	_check(app.layout_direction == Control.LAYOUT_DIRECTION_RTL, "Arabic interface uses right-to-left direction")
	await _click(["English"])
	app.call("show_menu")
	await _settle()


func _check_settings() -> void:
	var initial_mode: Variant = app.get("engineer_mode")
	var initial_presentation: Variant = app.get("presentation_mode")
	_check(initial_mode is bool and initial_presentation is bool, "student/engineer and presentation settings are defined")
	if await _click(["Settings"]):
		var mode_options: OptionButton
		var reduced_motion: CheckButton
		for item in _visible_nodes(app):
			if item is OptionButton and item.item_count == 2 and item.get_item_text(1) == "Engineer":
				mode_options = item
			if item is CheckButton and item.accessibility_name == "Reduced motion":
				reduced_motion = item
		_check(mode_options != null, "Engineer Mode control reachable from Settings")
		_check(reduced_motion != null, "reduced motion control reachable from Settings")
		if mode_options != null:
			mode_options.select(1)
			mode_options.item_selected.emit(1)
			await _settle()
			_check(app.get("engineer_mode") == true, "Engineer Mode preference updates")
		if is_instance_valid(reduced_motion):
			reduced_motion.toggled.emit(true)
			await _settle()
			_check(app.get("reduced_motion") == true, "reduced motion preference updates")
		await _click(["Done"], false)
	app.call("show_menu")
	await _settle()
	if await _click(["Presentation Mode"]):
		_check(app.get("presentation_mode") == true, "Presentation Mode starts from main menu")
		var pause := app.find_child("PausePresentationButton", true, false) as Button
		if pause != null:
			pause.pressed.emit()
			await _settle()
			_check(pause.text == "Resume", "presentation can pause and resume")
			pause.pressed.emit()
		else:
			_check(false, "presentation pause control reachable")
		var next_step := app.find_child("NextPresentationButton", true, false) as Button
		if next_step != null:
			next_step.pressed.emit()
			await _settle()
			_check(_has_text("Production packer"), "presentation advances to the packer demonstration")
		else:
			_check(false, "presentation next control reachable")
		await _click(["End Presentation", "Exit Presentation", "Main Menu", "Home"])
		_check(app.get("presentation_mode") == false, "presentation returns to the main menu")
	if app.has_method("save_progress"):
		app.call("save_progress")
		await _settle()
		var saved := DirAccess.get_files_at("user://")
		_check(not saved.is_empty(), "save_progress writes a local file")
	else:
		_check(false, "save_progress available")


func _check_narration() -> void:
	var playable := 0
	for language in ["en", "ar"]:
		for step in range(6):
			var stream := load("res://assets/audio/narration/%s-%d.ogg" % [language, step]) as AudioStreamOggVorbis
			if stream != null and stream.get_length() > 0.0 and not stream.loop:
				playable += 1
	_check(playable == 12, "all twelve English/Arabic narration clips are playable offline")


func _return_menu() -> void:
	if not await _click(["Home", "Main Menu", "Back to Menu", "Return to Main Menu", "Back"], false):
		app.call("show_menu")
		await _settle()


func _click(labels: Array, required: bool = true) -> bool:
	var button := _button(labels)
	if button == null:
		if required:
			_check(false, "button reachable: " + str(labels))
		return false
	button.pressed.emit()
	await _settle()
	return true


func _button(labels: Array) -> BaseButton:
	for item in _visible_nodes(app):
		if item is BaseButton and not item.disabled and "text" in item:
			var caption := String(item.text if not item.text.is_empty() else item.accessibility_name).strip_edges().to_lower()
			for label in labels:
				var expected := String(label).to_lower()
				if caption == expected or caption.begins_with(expected + "\n") or caption.ends_with(" " + expected):
					return item
	return null


func _has_academic_content() -> bool:
	for expected in [
		"University of Kirkuk", "College of Engineering", "Department of Petroleum Engineering",
		"Dr. Faaiz", "2026–2027", "Issa Majid", "Saud Khalaf", "Ali Ibrahim", "Ayman Saadoun",
		"Abdullah Mahmoud", "Saba Alaa", "Farah Mohammed", "Maryam Kamal"
	]:
		if not _has_text(expected):
			print("Missing academic text: ", expected)
			return false
	return true


func _balanced_roster() -> bool:
	var first := app.find_child("StudentColumn1", true, false)
	var second := app.find_child("StudentColumn2", true, false)
	if first == null or second == null:
		return false
	if first.get_child_count() != 4 or second.get_child_count() != 4:
		return false
	for column in [first, second]:
		for label in column.get_children():
			if not label is Label or label.text.is_empty() or label.text[0].is_valid_int():
				return false
	return true


func _logo_count() -> int:
	var count := 0
	for item in _visible_nodes(app):
		if item is TextureRect and item.texture != null:
			var asset_path := String(item.texture.resource_path)
			if asset_path.contains("university-of-kirkuk") or asset_path.contains("college-of-engineering"):
				count += 1
	return count


func _has_text(expected: String) -> bool:
	for item in _visible_nodes(app):
		if item is Label or item is RichTextLabel or item is Button:
			if String(item.text).to_lower().contains(expected.to_lower()):
				return true
	return false


func _visible_nodes(node: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	if node is CanvasItem and not node.is_visible_in_tree():
		return nodes
	nodes.append(node)
	for child in node.get_children():
		nodes.append_array(_visible_nodes(child))
	return nodes


func _settle() -> void:
	for frame in 3:
		await process_frame


func _check(result: bool, message: String) -> void:
	checks += 1
	if result:
		print("PASS ", message)
	else:
		failures.append(message)
		print("FAIL ", message)


func _finish() -> void:
	print("Smoke and engineering verification: ", checks - failures.size(), "/", checks, " checks passed")
	var result := 0 if failures.is_empty() else 1
	if is_instance_valid(app):
		app.call("close_application", result)
	else:
		quit(result)
