extends Control

const UI := preload("res://scripts/visual_theme.gd")
const Rig := preload("res://explore/well_rig.gd")
const LENGTH := 15.0
const POSITIONS := [
	Vector3(8.4, 9.1, 10.5), Vector3(4.7, 6.9, 6.7), Vector3(7.7, 0.1, 11.4),
	Vector3(7.8, -4.8, 12.8), Vector3(11.0, 3.0, 19.0)
]
const TARGETS := [
	Vector3(0, 6.1, 0), Vector3(0, 5.9, 0), Vector3(0, -1.0, 0),
	Vector3(0, -6.5, 0), Vector3(0, -0.35, 0)
]

var _app: Control
var _rig: Node3D
var _camera: Camera3D
var _label: Label
var _elapsed := 0.0
var _captions: PackedStringArray


func setup(app: Control) -> void:
	_app = app
	name = "CinematicIntroduction"
	_captions = PackedStringArray([
		app.tr_text("Surface wellhead", "رأس البئر السطحي"),
		app.tr_text("Casing, cement and production tubing", "الغلاف والإسمنت وأنابيب الإنتاج"),
		app.tr_text("Reservoir communication", "اتصال المكمن بالبئر"),
		app.identity.title(app.language == "ar")
	])
	if DisplayServer.get_name() != "headless":
		_build_view()

	var overlay := UI.margin(42, 29)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(overlay)
	var stack := VBoxContainer.new()
	stack.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.add_child(stack)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	stack.add_child(top)
	top.add_child(UI.spacer())
	top.add_child(app.make_button(app.tr_text("Skip Intro", "تخطي المقدمة"), app.show_menu, "QuietButton", "SkipIntroButton"))
	stack.add_child(UI.spacer(true))
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = SIZE_SHRINK_BEGIN
	plate.add_theme_stylebox_override("panel", UI.box(Color("#0c1926df"), UI.BORDER, 6, 20, 13))
	stack.add_child(plate)
	_label = UI.label(_captions[0], 31, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, UI.heading_font(app.language == "ar"))
	plate.add_child(_label)
	app.play_effect("flow")


func _build_view() -> void:
	var display := SubViewportContainer.new()
	display.mouse_filter = MOUSE_FILTER_IGNORE
	display.stretch = true
	display.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(display)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	display.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	Rig.add_stage(stage)
	_rig = Rig.new()
	stage.add_child(_rig)
	_rig.build(&"anatomy", 0, true)
	_camera = Camera3D.new()
	_camera.fov = 48
	_camera.near = 0.15
	_camera.far = 85
	stage.add_child(_camera)
	_camera.position = POSITIONS[0]
	_camera.look_at(TARGETS[0])
	_camera.current = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LENGTH:
		_app.show_menu()
		return
	var phase := _elapsed * 4.0 / LENGTH
	var segment := int(phase)
	var blend := smoothstep(0.0, 1.0, fmod(phase, 1.0))
	_label.text = _captions[segment]
	if _camera != null:
		_camera.position = POSITIONS[segment].lerp(POSITIONS[segment + 1], blend)
		_camera.look_at(TARGETS[segment].lerp(TARGETS[segment + 1], blend))
		_rig.advance(delta, 1.0, false, true)
