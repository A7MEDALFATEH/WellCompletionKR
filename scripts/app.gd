extends Control

const UI := preload("res://scripts/visual_theme.gd")
const Identity := preload("res://scripts/academic_identity.gd")
const Academic := preload("res://scripts/academic_screen.gd")
const Menu := preload("res://scripts/main_menu.gd")
const Settings := preload("res://scripts/settings_panel.gd")
const AudioFeedback := preload("res://scripts/audio_feedback.gd")
const SAVE_PATH := "user://commander.cfg"
const MODULES := {
	"explore": "res://scripts/explore.gd",
	"experiment": "res://scripts/experiment.gd",
	"mission": "res://scripts/mission.gd"
}
const PRESENTATION := [
	["explore", 45.0, "Well anatomy", "تشريح البئر"],
	["explore", 55.0, "Production packer", "عازل الإنتاج"],
	["explore", 45.0, "Follow the fluid", "تتبّع المائع"],
	["experiment", 60.0, "Formation damage", "ضرر التكوين"],
	["experiment", 55.0, "Completion efficiency", "كفاءة الإكمال"],
	["mission", 40.0, "Completion planning", "تخطيط الإكمال"]
]

const PRESENTATION_SUBTITLES := [
	["The casing supports the wellbore. Production tubing carries reservoir fluids toward the surface.",
	 "يَدْعَم أنبوبُ التغليف جدارَ البئر، بينما ينقل أنبوبُ الإنتاج موائعَ المكمن إلى السطح."],
	["The production packer seals the space between the tubing and casing, isolating the annulus from the production flow path.",
	 "يُحْكِم عازلُ الإنتاج إغلاقَ الفراغِ الحَلَقِيِّ بين أنبوبي الإنتاج والتغليف، فيعزلُه عن مسار الجريان."],
	["Follow fluid from the reservoir through the perforations and into the production tubing.",
	 "تَتَبَّعْ جريانَ المائع من المكمن عبر فتحات التثقيب وصولًا إلى أنبوب الإنتاج."],
	["Formation damage near the wellbore increases resistance to flow. Positive skin represents that extra pressure drop.",
	 "يزيد ضررُ التكوينِ قربَ البئر مقاومةَ الجريان. ويُمَثِّل مُعَامِلُ الضرر الموجب هبوطًا إضافيًا في الضغط."],
	["Completion efficiency compares the modeled flow rate with a reference rate under the same pressure drawdown.",
	 "تُقَارِنُ كفاءةُ الإكمال معدلَ الجريان المحسوب بمعدلٍ مَرْجِعِيٍّ عند هبوط الضغط نفسه."],
	["Compare the reservoir, pressure, and sand risks before choosing a completion design and verifying its barriers.",
	 "قارِنْ خصائصَ المكمن والضغط ومخاطرَ إنتاج الرمال قبل اختيار تصميم الإكمال والتحقُّق من حواجزه."]
]


var identity := Identity.new()
var language := "en"
var engineer_mode := false
var reduced_motion := false
var advisor_enabled := true
var graphics_quality := 1
var particle_density := 0.70
var shadows_enabled := true
var effects_volume := 0.55
var ambience_volume := 0.16
var narration_volume := 0.60
var presentation_mode := false
var progress: Dictionary = {}

var _screen_host: Control
var _screen: Control
var _settings_shade: ColorRect
var _audio: AudioFeedback
var _modules := {}
var _route := "welcome"
var _presentation_bar: PanelContainer
var _presentation_clock: Label
var _presentation_pause: Button
var _presentation_step := 0
var _presentation_elapsed := 0.0
var _presentation_playing := true
var _pre_presentation_fullscreen := false
var _started := false
var _closing := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	identity.load_identity()
	_load_state()
	theme = UI.create()
	_set_layout_direction()
	get_window().min_size = Vector2i(960, 540)
	_build_background()
	_screen_host = Control.new()
	_screen_host.name = "ScreenHost"
	_screen_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_screen_host)
	_audio = AudioFeedback.new()
	_audio.update_volumes(effects_volume, ambience_volume, narration_volume)
	add_child(_audio)
	if not OS.has_feature("web") and not OS.has_feature("editor"):
		set_fullscreen(bool(_get_saved_preference("fullscreen", false)), false)
	show_welcome()


func _process(delta: float) -> void:
	if _closing or not presentation_mode or not _presentation_playing or is_instance_valid(_settings_shade):
		return
	_presentation_elapsed += delta
	var duration := float(PRESENTATION[_presentation_step][1])
	if _presentation_elapsed >= duration:
		_step_presentation(1)
	elif is_instance_valid(_presentation_clock):
		_presentation_clock.text = "%d:%02d" % [int(ceilf(duration - _presentation_elapsed)) / 60, int(ceilf(duration - _presentation_elapsed)) % 60]


func tr_text(english: String, arabic: String) -> String:
	var translation := TranslationServer.translate(english)
	if translation != english:
		return translation
	return arabic if language == "ar" else english


func make_button(caption: String, action: Callable, variant := "", node_name := "") -> Button:
	var button := Button.new()
	button.text = caption
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if not variant.is_empty():
		button.theme_type_variation = variant
	if not node_name.is_empty():
		button.name = node_name
	if language == "ar" and variant == "PrimaryButton":
		button.add_theme_font_override("font", UI.heading_font(true, false))
	elif caption == "العربية":
		button.add_theme_font_override("font", UI.body_font(true))
	button.pressed.connect(play_effect.bind("ui"))
	button.pressed.connect(action)
	return button


func show_welcome() -> void:
	var next := Academic.new()
	_show(next, "welcome")
	next.setup(self, identity, false, true)


func show_credits() -> void:
	var next := Academic.new()
	_show(next, "credits")
	next.setup(self, identity, true, true)


func start_simulation() -> void:
	if _started or reduced_motion:
		show_menu()
		return
	_started = true
	var intro_script := load("res://scripts/cinematic_intro.gd") as GDScript
	var next := intro_script.new() as Control
	_show(next, "intro")
	next.setup(self)


func show_menu() -> void:
	if presentation_mode:
		_end_presentation()
		return
	var next := Menu.new()
	_show(next, "menu")
	next.setup(self)


func open_module(section: String) -> void:
	if not MODULES.has(section):
		return
	close_settings()
	if _modules.has(section):
		_show(_modules[section], section)
		if _screen.has_method("refresh_preferences"):
			_screen.refresh_preferences()
		return
	var script := load(MODULES[section]) as GDScript
	if script == null:
		push_error("The %s module could not be loaded." % section)
		return
	var next := script.new() as Control
	_modules[section] = next
	_show(next, section)
	next.setup(self)


func toggle_language() -> void:
	set_language("ar" if language == "en" else "en")


func set_language(next: String) -> void:
	if not next in ["en", "ar"] or next == language:
		return
	language = next
	_set_layout_direction()
	save_progress()
	var should_show_settings := is_instance_valid(_settings_shade)
	close_settings()
	match _route:
		"welcome":
			show_welcome()
		"credits":
			show_credits()
		"menu":
			show_menu()
		_:
			if _screen.has_method("refresh_preferences"):
				_screen.refresh_preferences()
	if presentation_mode:
		_build_presentation_bar()
		_play_presentation_narration()
	if should_show_settings:
		show_settings()


func show_settings() -> void:
	if is_instance_valid(_settings_shade):
		return
	if presentation_mode:
		_audio.pause_narration(true)
	_settings_shade = ColorRect.new()
	_settings_shade.name = "SettingsBackdrop"
	_settings_shade.color = Color("#02080bd6")
	_settings_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_settings_shade)
	var panel := Settings.new()
	panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_settings_shade.add_child(panel)
	panel.setup(self)


func close_settings() -> void:
	if not is_instance_valid(_settings_shade):
		return
	_settings_shade.hide()
	_settings_shade.queue_free()
	_settings_shade = null
	if presentation_mode:
		_audio.pause_narration(not _presentation_playing)


func set_preference(key: String, value: Variant) -> void:
	set(key, value)
	_audio.update_volumes(effects_volume, ambience_volume, narration_volume)
	save_progress()
	if key not in ["effects_volume", "ambience_volume", "narration_volume"] and _screen.has_method("refresh_preferences"):
		_screen.refresh_preferences()


func set_fullscreen(enabled: bool, remember := true) -> void:
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED
	if remember:
		progress["fullscreen"] = enabled
		save_progress()


func is_fullscreen() -> bool:
	return get_window().mode == Window.MODE_FULLSCREEN


func record_progress(section: String, value: int) -> void:
	var previous := int(progress.get(section, 0))
	if value > previous:
		progress[section] = value
		save_progress()


func save_progress() -> void:
	var state := ConfigFile.new()
	for key in ["language", "engineer_mode", "reduced_motion", "advisor_enabled", "graphics_quality",
			"particle_density", "shadows_enabled", "effects_volume", "ambience_volume", "narration_volume"]:
		state.set_value("preferences", key, get(key))
	state.set_value("learning", "progress", progress)
	var temporary := SAVE_PATH + ".tmp"
	var result := state.save(temporary)
	if result == OK:
		result = DirAccess.rename_absolute(temporary, SAVE_PATH)
	if result != OK:
		push_warning("Progress could not be saved (%s)." % error_string(result))


func play_effect(kind := "ui") -> void:
	if not _closing:
		_audio.effect(kind)


func close_application(exit_code := 0) -> void:
	if _closing:
		return
	_closing = true
	save_progress()
	_audio.stop_all()
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.12).timeout
	get_tree().quit(exit_code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		close_application()


func start_presentation() -> void:
	if presentation_mode:
		return
	presentation_mode = true
	_pre_presentation_fullscreen = is_fullscreen()
	set_fullscreen(true, false)
	_screen_host.offset_bottom = -86
	_presentation_step = 0
	_presentation_playing = true
	_open_presentation_step()


func _show(next: Control, route: String) -> void:
	close_settings()
	if is_instance_valid(_screen) and next != _screen:
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _screen.is_ancestor_of(focused):
			focused.release_focus()
		_screen.hide()
		_screen.process_mode = PROCESS_MODE_DISABLED
		if not _modules.values().has(_screen):
			_screen.queue_free()
	_screen = next
	_route = route
	if next.get_parent() == null:
		next.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_screen_host.add_child(next)
	next.process_mode = PROCESS_MODE_INHERIT
	next.show()


func _build_background() -> void:
	var base := ColorRect.new()
	base.color = UI.INK
	base.mouse_filter = MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(base)
	var image := TextureRect.new()
	image.texture = preload("res://assets/images/derrick-at-dusk.jpg")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(image)
	var shade := ColorRect.new()
	shade.color = Color("#07111bb8")
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)


func _load_state() -> void:
	var state := ConfigFile.new()
	if state.load(SAVE_PATH) != OK:
		return
	for key in ["language", "engineer_mode", "reduced_motion", "advisor_enabled", "graphics_quality",
			"particle_density", "shadows_enabled", "effects_volume", "ambience_volume", "narration_volume"]:
		var value: Variant = state.get_value("preferences", key, get(key))
		if typeof(value) == typeof(get(key)):
			set(key, value)
	if not language in ["en", "ar"]:
		language = "en"
	var stored: Variant = state.get_value("learning", "progress", {})
	if stored is Dictionary:
		progress = stored


func _get_saved_preference(key: String, fallback: Variant) -> Variant:
	return progress.get(key, fallback)


func _set_layout_direction() -> void:
	TranslationServer.set_locale(language)
	theme.default_font = UI.body_font(language == "ar")
	get_window().title = identity.title(language == "ar")
	layout_direction = LAYOUT_DIRECTION_RTL if language == "ar" else LAYOUT_DIRECTION_LTR


func _open_presentation_step() -> void:
	_presentation_elapsed = 0.0
	var next: Array = PRESENTATION[_presentation_step]
	open_module(next[0])
	if _screen.has_method("presentation_focus"):
		_screen.presentation_focus(_presentation_step)
	elif _screen.has_method("select_lab"):
		_screen.select_lab(2 if _presentation_step == 3 else 5)
	_build_presentation_bar()
	_play_presentation_narration()


func _play_presentation_narration() -> void:
	var path := "res://assets/audio/narration/%s-%d.ogg" % [language, _presentation_step]
	var stream: AudioStream
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_audio.narrate(stream, not _presentation_playing)


func _build_presentation_bar() -> void:
	if is_instance_valid(_presentation_bar):
		_presentation_bar.hide()
		_presentation_bar.queue_free()
	_presentation_bar = PanelContainer.new()
	_presentation_bar.name = "PresentationControls"
	_presentation_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_presentation_bar.offset_top = -86
	_presentation_bar.offset_bottom = 0
	_presentation_bar.add_theme_stylebox_override("panel", UI.box(Color("#112233"), UI.BORDER, 0, 16, 6))
	add_child(_presentation_bar)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 2)
	_presentation_bar.add_child(controls)
	var transcript: Array = PRESENTATION_SUBTITLES[_presentation_step]
	var subtitle := UI.label(tr_text(transcript[0], transcript[1]), 16, UI.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(subtitle)
	var bar := HBoxContainer.new()
	controls.add_child(bar)
	var next: Array = PRESENTATION[_presentation_step]
	bar.add_child(UI.label(tr_text(next[2], next[3]), 19, UI.TEXT))
	_presentation_clock = UI.label("", 15, UI.GOLD)
	_presentation_clock.custom_minimum_size.x = 49
	bar.add_child(_presentation_clock)
	bar.add_child(UI.spacer())
	var previous := make_button(tr_text("Previous", "السابق"), _step_presentation.bind(-1), "QuietButton")
	previous.disabled = _presentation_step == 0
	bar.add_child(previous)
	_presentation_pause = make_button("", _toggle_presentation_playing, "QuietButton", "PausePresentationButton")
	bar.add_child(_presentation_pause)
	_update_presentation_pause()
	bar.add_child(make_button(tr_text("Next", "التالي"), _step_presentation.bind(1), "QuietButton", "NextPresentationButton"))
	bar.add_child(make_button(tr_text("End presentation", "إنهاء العرض"), _end_presentation, "QuietButton", "EndPresentationButton"))


func _step_presentation(change: int) -> void:
	if _presentation_step + change >= PRESENTATION.size():
		_end_presentation()
		return
	_presentation_step = maxi(0, _presentation_step + change)
	_open_presentation_step()


func _toggle_presentation_playing() -> void:
	_presentation_playing = not _presentation_playing
	_update_presentation_pause()


func _update_presentation_pause() -> void:
	_audio.pause_narration(not _presentation_playing)
	_presentation_pause.text = tr_text("Pause", "إيقاف مؤقت") if _presentation_playing else tr_text("Resume", "استئناف")
	if _screen.has_method("set_presentation_paused"):
		_screen.set_presentation_paused(not _presentation_playing)


func _end_presentation() -> void:
	_audio.narrate(null, false)
	presentation_mode = false
	for module in _modules.values():
		if module.has_method("end_presentation"):
			module.end_presentation()
	_presentation_bar.hide()
	_presentation_bar.queue_free()
	_presentation_bar = null
	_screen_host.offset_bottom = 0
	set_fullscreen(_pre_presentation_fullscreen, false)
	show_menu()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			if is_instance_valid(_settings_shade):
				close_settings()
			elif _route != "welcome" and _route != "menu":
				show_menu()
			else:
				return
		KEY_F1:
			show_settings()
		KEY_F11:
			set_fullscreen(not is_fullscreen(), not presentation_mode)
		KEY_P:
			if not presentation_mode:
				return
			_toggle_presentation_playing()
		_:
			return
	get_viewport().set_input_as_handled()
