extends SubViewportContainer

const ROCK_TOP := Color("#425061")
const GAS := Color("#9f7789")
const OIL := Color("#ac7545")
const WATER := Color("#427a96")
const STEEL := Color("#9cabb7")
const DARK_STEEL := Color("#4a6277")
const CEMENT := Color("#bab5a1")
const GOLD := Color("#ffc56d")
const TEAL := Color("#69d5d1")
const ALERT := Color("#e8796a")

var world: Node3D
var geometry: Node3D
var camera: Camera3D
var viewport: SubViewport
var key: DirectionalLight3D
var particles: Array[MeshInstance3D] = []
var motion_enabled := true
var flow_enabled := false
var flow_paused := false
var motion_paused := false
var connection_type := ""
var flow_ratio := 0.0
var contact_y := -3.0
var time := 0.0
var focus := Vector3.ZERO
var distance_val := 16.2
var yaw := 0.40
var pitch := 0.10
var transition: Tween


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	viewport = SubViewport.new()
	viewport.world_3d = World3D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)

	var background := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111c28")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d2dded")
	env.ambient_light_energy = 0.65
	background.environment = env
	world.add_child(background)

	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, -23.0, 0.0)
	key.light_color = Color("#fde1bb")
	key.light_energy = 1.22
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(20.0, 110.0, 0.0)
	fill.light_color = Color("#80b0df")
	fill.light_energy = 0.56
	world.add_child(fill)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	world.add_child(camera)
	_position_camera()


func update_well(chapter: int, choices: Dictionary, producing: bool, efficiency: float, preferences: Dictionary) -> void:
	if is_instance_valid(geometry):
		geometry.hide()
		geometry.queue_free()
	particles.clear()
	geometry = Node3D.new()
	world.add_child(geometry)
	motion_enabled = not bool(preferences.get("reduced_motion", false))
	var quality := int(preferences.get("graphics_quality", 1))
	viewport.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else (Viewport.MSAA_4X if quality == 2 else Viewport.MSAA_2X)
	key.shadow_enabled = bool(preferences.get("shadows_enabled", false))
	var count := roundi(24.0 * clampf(float(preferences.get("particle_density", 1.0)), 0.0, 1.0))
	flow_enabled = producing and count > 0
	flow_ratio = efficiency
	time = 0.0

	var rock := [
		[2.15, 5.7, ROCK_TOP],
		[-1.30, 0.98, GAS],
		[-2.93, 2.24, OIL],
		[-5.01, 1.86, WATER],
	]
	for layer: Array in rock:
		_box(Vector3(-0.12, layer[0], -2.54), Vector3(9.70, layer[1], 2.02), layer[2], 0.04)
		_add_bedding(layer[0], layer[1], layer[2])

	_box(Vector3(-0.12, 5.08, -2.44), Vector3(10.04, 0.24, 3.04), DARK_STEEL, 0.35)
	_box(Vector3(0.0, 5.08, 0.0), Vector3(2.02, 0.26, 1.95), DARK_STEEL, 0.53)
	_box(Vector3(-0.12, -6.02, -2.54), Vector3(9.95, 0.15, 2.10), DARK_STEEL, 0.35)
	_box(Vector3(-0.12, -1.80, -1.515), Vector3(9.70, 0.028, 0.038), Color("#d5acb4"), 0.02)
	_box(Vector3(-0.12, -4.07, -1.515), Vector3(9.70, 0.028, 0.038), Color("#b1d1d4"), 0.02)

	var design := String(choices.get("1", "cased"))
	var casing_bottom := -1.55 if design == "open" else -5.34
	var cutaway := chapter >= 2
	if chapter == 0:
		var guide := _cylinder(Vector3(0, -0.14, 0), 0.055, 10.4, Color("#d4e8f3"), 0.35)
		guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var cement_color := CEMENT
		if chapter >= 2 and choices.get("2", "") == "fluid_only":
			cement_color = ALERT
		_shell((4.99 + casing_bottom) * 0.5, 4.99 - casing_bottom, 0.46, 0.59, cement_color, cutaway)
		_shell((4.99 + casing_bottom) * 0.5, 4.99 - casing_bottom, 0.37, 0.46, STEEL, cutaway)
		_shell((4.99 - 1.73) * 0.5, 4.99 + 1.73, 0.145, 0.19, Color("#a9c6d8"), cutaway)
		if chapter == 2:
			_add_barriers()
		else:
			_add_tree()
		if chapter >= 3:
			_add_equipment(design, chapter == 3 and choices.get("3", "") == "correct")

	var target := String(choices.get("0", "oil"))
	match target:
		"gas":
			contact_y = -1.83
		"water":
			contact_y = -4.06
		_:
			contact_y = -2.93
	if chapter <= 2:
		var highlight := GOLD if target == "oil" else ALERT
		var target_material := _material(highlight, 0.30, 0.31)
		_box(Vector3(-0.12, contact_y, -1.45), Vector3(9.70, 0.42, 0.13), highlight, 0.30, target_material)
		for x: float in [-4.12, 3.87]:
			_box(Vector3(x, contact_y, -1.34), Vector3(0.56, 0.056, 0.09), highlight, 0.25)

	if chapter >= 4:
		connection_type = String(choices.get("4", ""))
		_add_channels(connection_type)
	if flow_enabled:
		_make_flow_particles(count)
	if chapter == 3:
		focus_equipment(0)
	else:
		_move_camera(Vector3(0.0, 0.12, -0.36), 14.6 if chapter > 0 else 14.1)


func guide_production() -> void:
	if not motion_enabled:
		return
	if is_instance_valid(transition):
		transition.kill()
	var initial := Vector4(focus.x, focus.y, focus.z, distance_val)
	var oil_zone := Vector4(0.0, -2.85, 0.0, 7.4)
	var wellhead := Vector4(0.0, 5.25, 0.0, 7.4)
	var whole_well := Vector4(0.0, 0.12, -0.36, 14.6)
	transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transition.tween_method(_set_camera_state, initial, oil_zone, 2.8)
	transition.tween_interval(2.0)
	transition.tween_method(_set_camera_state, oil_zone, wellhead, 8.0)
	transition.tween_interval(2.0)
	transition.tween_method(_set_camera_state, wellhead, whole_well, 3.0)
	if motion_paused:
		transition.pause()


func set_motion_paused(paused: bool) -> void:
	motion_paused = paused
	if not is_instance_valid(transition):
		return
	if paused:
		transition.pause()
	else:
		transition.play()


func restart_flow() -> void:
	time = 0.0
	flow_paused = false
	_place_flow_particles()


func focus_preparation(index: int) -> void:
	match index:
		1:
			_move_camera(Vector3(0.0, -0.54, 0.0), 4.8)
		2:
			_move_camera(Vector3(0.0, 1.62, 0.0), 4.8)
		3:
			_move_camera(Vector3(0.0, 5.43, 0.0), 4.8)
		_:
			_move_camera(Vector3(0.0, 0.12, -0.36), 14.6)


func focus_equipment(index: int) -> void:
	match index:
		1:
			_move_camera(Vector3(0.0, -1.28, 0.0), 4.6)
		2:
			_move_camera(Vector3(0.0, 2.37, 0.0), 4.6)
		3:
			_move_camera(Vector3(0.1, 5.11, 0.0), 4.20)
		_:
			_move_camera(Vector3(0.0, 0.12, -0.36), 14.6)


func _add_bedding(midpoint: float, height: float, base_color: Color) -> void:
	for index in range(8):
		var step := float(index) / 8.0
		var shade := base_color.lightened(0.14) if index % 2 == 0 else base_color.darkened(0.18)
		var width := 4.15 + float(index % 3) * 1.36
		var offset := -0.9 + float(index % 4) * 0.36
		_box(Vector3(offset, midpoint - height * 0.48 + step * height, -1.52), Vector3(width, 0.012 + float(index % 2) * 0.014, 0.019), shade, 0.05)


func _add_tree() -> void:
	_cylinder(Vector3(0.0, 5.35, 0.0), 0.39, 0.22, STEEL, 0.72)
	_cylinder(Vector3(0.0, 5.72, 0.0), 0.21, 0.78, STEEL, 0.68)
	_cylinder(Vector3(0.0, 6.13, 0.0), 0.29, 0.16, GOLD, 0.66)
	_tube(Vector3(-0.2, 5.73, 0.0), Vector3(1.42, 5.73, 0.0), 0.13, STEEL)
	_box(Vector3(0.61, 5.73, 0.0), Vector3(0.34, 0.38, 0.36), DARK_STEEL, 0.67)
	_box(Vector3(0.60, 5.99, 0.0), Vector3(0.46, 0.10, 0.30), GOLD, 0.62)
	_cylinder(Vector3(0.0, 5.48, 0.0), 0.27, 0.19, DARK_STEEL, 0.60)


func _add_barriers() -> void:
	var fluid := _material(Color("#57a5c6"), 0.0, 0.65)
	var volume := CylinderMesh.new()
	volume.top_radius = 0.131
	volume.bottom_radius = 0.131
	volume.height = 9.4
	_mesh(volume, Vector3(0.0, 0.08, 0.0), fluid)
	_cylinder(Vector3(0.0, 5.63, 0.0), 0.23, 1.02, DARK_STEEL, 0.62)
	for level: float in [5.34, 5.72, 6.10]:
		_cylinder(Vector3(0.0, level, 0.0), 0.41, 0.18, STEEL, 0.68)
	_box(Vector3(0.0, 5.49, 0.0), Vector3(1.11, 0.30, 0.52), Color("#9b5b52"), 0.48)
	_box(Vector3(0.0, 5.88, 0.0), Vector3(1.11, 0.30, 0.52), Color("#9b5b52"), 0.48)


func _add_equipment(design: String, valve_closed: bool) -> void:
	_shell(-1.30, 0.43, 0.19, 0.38, GOLD, true)
	_shell(-1.56, 0.07, 0.19, 0.34, STEEL, true)
	_shell(-1.04, 0.07, 0.19, 0.34, STEEL, true)
	_shell(2.37, 0.61, 0.145, 0.28, TEAL, true)
	_shell(2.72, 0.10, 0.15, 0.23, STEEL, true)
	var flap_location := Vector3(0.0, 2.30, 0.025) if valve_closed else Vector3(0.12, 2.30, 0.065)
	var flap := _cylinder(flap_location, 0.129, 0.037, TEAL, 0.60)
	flap.rotation_degrees.z = 0.0 if valve_closed else 87.0
	if design == "selective":
		_shell(-3.55, 0.38, 0.19, 0.38, GOLD, true)
		_shell(-2.63, 0.28, 0.17, 0.29, TEAL, true)


func _add_channels(connection: String) -> void:
	if connection.is_empty():
		_add_connection_rows([contact_y], TEAL, 0.71)
		return
	match connection:
		"broad":
			_add_connection_rows([-1.17, -1.54], GAS.lightened(0.45), 1.49)
			_add_connection_rows([-2.23, -2.66, -3.14, -3.55], GOLD, 1.40)
			_add_connection_rows([-4.36, -4.74], TEAL, 1.34)
		"restricted":
			_add_connection_rows([contact_y], GOLD, 0.72)
		_:
			var color := GOLD if is_equal_approx(contact_y, -2.93) else ALERT
			_add_connection_rows([contact_y - 0.29, contact_y, contact_y + 0.29], color, 1.25)


func _add_connection_rows(rows: Array, color: Color, reach: float) -> void:
	for i in rows.size():
		var row: float = rows[i]
		for side: float in [-1.0, 1.0]:
			var end := Vector3(side * reach, row + 0.1 * pow(-1.0, i), -0.55)
			_tube(Vector3(side * 0.30, row, 0.025), end, 0.035, color)
			_cylinder(end, 0.053, 0.072, color, 0.12)


func _make_flow_particles(count: int) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.066
	sphere.height = 0.132
	sphere.radial_segments = 8
	sphere.rings = 4
	var material := _material(GOLD.lightened(0.12), 0.30)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in count:
		var droplet := MeshInstance3D.new()
		droplet.mesh = sphere
		droplet.material_override = material
		geometry.add_child(droplet)
		particles.append(droplet)
	_place_flow_particles()


func _place_flow_particles() -> void:
	for i in particles.size():
		var phase := fposmod(time + float(i) / particles.size(), 1.0)
		var point := Vector3.ZERO
		var entry_y := contact_y
		var reach := 1.25
		match connection_type:
			"restricted":
				reach = 0.72
			"broad":
				reach = 1.40
				entry_y = -3.14
		if phase < 0.17:
			var entry := Vector3(reach if i % 2 == 0 else -reach, entry_y, -0.55)
			point = entry.lerp(Vector3(0.0, entry_y, 0.13), phase / 0.17)
		elif phase < 0.90:
			point = Vector3(0.0, lerpf(entry_y, 5.73, (phase - 0.17) / 0.73), 0.13)
		else:
			point = Vector3(lerpf(0.0, 1.43, (phase - 0.90) / 0.10), 5.73, 0.13)
		particles[i].position = point


func _process(delta: float) -> void:
	if flow_enabled and motion_enabled and not flow_paused and not motion_paused and not particles.is_empty():
		time = fposmod(time + delta * lerpf(0.11, 0.29, clampf(flow_ratio, 0.0, 1.0)), 1.0)
		_place_flow_particles()


func _move_camera(next_focus: Vector3, next_size: float) -> void:
	if is_instance_valid(transition):
		transition.kill()
	if not motion_enabled:
		_set_camera_state(Vector4(next_focus.x, next_focus.y, next_focus.z, next_size))
		return
	var from := Vector4(focus.x, focus.y, focus.z, distance_val)
	var to := Vector4(next_focus.x, next_focus.y, next_focus.z, next_size)
	transition = create_tween()
	transition.tween_method(_set_camera_state, from, to, 0.43).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_camera_state(state: Vector4) -> void:
	focus = Vector3(state.x, state.y, state.z)
	distance_val = state.w
	_position_camera()


func _position_camera() -> void:
	camera.size = distance_val
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 19.0
	camera.look_at_from_position(focus + offset, focus)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw = clampf(yaw - event.relative.x * 0.009, -0.77, 0.77)
		pitch = clampf(pitch + event.relative.y * 0.006, -0.25, 0.41)
		_position_camera()
		accept_event()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				distance_val = clampf(distance_val * 0.91, 2.0, 20.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				distance_val = clampf(distance_val * 1.10, 2.0, 20.0)
			MOUSE_BUTTON_LEFT:
				grab_focus()
				return
			_:
				return
		_position_camera()
		accept_event()
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT:
				yaw = clampf(yaw - 0.11, -0.77, 0.77)
			KEY_RIGHT:
				yaw = clampf(yaw + 0.11, -0.77, 0.77)
			KEY_UP:
				pitch = clampf(pitch + 0.08, -0.25, 0.41)
			KEY_DOWN:
				pitch = clampf(pitch - 0.08, -0.25, 0.41)
			KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
				distance_val = clampf(distance_val * 0.91, 2.0, 20.0)
			KEY_MINUS, KEY_KP_SUBTRACT:
				distance_val = clampf(distance_val * 1.10, 2.0, 20.0)
			_:
				return
		_position_camera()
		accept_event()


func _material(color: Color, metallic: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.metallic = metallic
	material.roughness = 0.54
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _mesh(mesh: Mesh, center: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	geometry.add_child(instance)
	return instance


func _box(center: Vector3, size_3d: Vector3, color: Color, metallic: float, material: StandardMaterial3D = null) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size_3d
	var surface := material if material != null else _material(color, metallic)
	return _mesh(box, center, surface)


func _cylinder(center: Vector3, radius: float, height: float, color: Color, metallic: float) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 20
	return _mesh(cylinder, center, _material(color, metallic))


func _tube(start: Vector3, end: Vector3, radius: float, color: Color) -> void:
	var direction := end - start
	var cylinder := _cylinder((start + end) * 0.5, radius, direction.length(), color, 0.40)
	cylinder.quaternion = Quaternion(Vector3.UP, direction.normalized())


func _shell(center_y: float, height: float, inside: float, outside: float, color: Color, cutaway: bool) -> void:
	var geometry_builder := SurfaceTool.new()
	geometry_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_height := height * 0.5
	var angle_start := PI * 0.96 if cutaway else 0.0
	var angle_end := TAU + PI * 0.04 if cutaway else TAU
	var steps := 24
	for i in steps:
		var a := lerpf(angle_start, angle_end, float(i) / steps)
		var b := lerpf(angle_start, angle_end, float(i + 1) / steps)
		var o1 := Vector3(cos(a) * outside, 0.0, sin(a) * outside)
		var o2 := Vector3(cos(b) * outside, 0.0, sin(b) * outside)
		var i1 := o1.normalized() * inside
		var i2 := o2.normalized() * inside
		var up := Vector3.UP * half_height
		_quad(geometry_builder, o1 - up, o1 + up, o2 + up, o2 - up)
		_quad(geometry_builder, i2 - up, i2 + up, i1 + up, i1 - up)
		_quad(geometry_builder, o1 + up, i1 + up, i2 + up, o2 + up)
		_quad(geometry_builder, o2 - up, i2 - up, i1 - up, o1 - up)
		if cutaway and i == 0:
			_quad(geometry_builder, i1 - up, i1 + up, o1 + up, o1 - up)
		if cutaway and i == steps - 1:
			_quad(geometry_builder, o2 - up, o2 + up, i2 + up, i2 - up)
	geometry_builder.generate_normals()
	var material := _material(color, 0.54)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(geometry_builder.commit(), Vector3(0.0, center_y, 0.0), material)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(point)
