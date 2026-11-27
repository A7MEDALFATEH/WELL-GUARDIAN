class_name EquipmentView
extends Node3D
## Isolated reusable 3D component viewer. Uses its own viewport camera and lighting.

const G := preload("res://scripts/world/geometry.gd")
const KEYS := ["casing", "cement", "perforations", "screen", "gravel", "tubing", "packer", "sssv", "wellhead", "tree", "choke"]

var camera: Camera3D
var _key := "casing"
var _cutaway := true
var _reduced := false
var _yaw := 0.32
var _pitch := 0.20
var _distance := 6.8
var _time := 0.0
var _selection: Node3D
var _animated: Node3D
var _pulse: MeshInstance3D
var _flow: MultiMeshInstance3D
var _steel: StandardMaterial3D
var _dark: StandardMaterial3D
var _cut: StandardMaterial3D
var _accent: StandardMaterial3D
var _cyan: StandardMaterial3D
var _rubber: StandardMaterial3D
var _cement: StandardMaterial3D
var _rock: StandardMaterial3D
var _gold: StandardMaterial3D


func _ready() -> void:
	G.lights(self, true)
	_setup_materials()
	_build_stand()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.2
	camera.far = 50.0
	camera.size = _distance
	camera.current = true
	add_child(camera)
	_build_component()
	_update_camera(1.0)


func show_component(key: String) -> void:
	var normalized := "perforations" if key == "perforation" else key
	_key = normalized if normalized in KEYS else "casing"
	if is_node_ready():
		_build_component()


func orbit(delta: Vector2) -> void:
	_yaw = fposmod(_yaw - delta.x * 0.007, TAU)
	_pitch = clampf(_pitch + delta.y * 0.006, -0.48, 0.80)


func zoom(amount: float) -> void:
	_distance = clampf(_distance * pow(0.89, amount), 3.25, 10.5)


func set_cutaway(value: bool) -> void:
	if value == _cutaway:
		return
	_cutaway = value
	if is_node_ready():
		_build_component()


func set_reduced_motion(value: bool) -> void:
	_reduced = value


func replay_animation() -> void:
	_time = 0.0 if not _reduced else 1.2


func _setup_materials() -> void:
	_steel = G.material(Color("#b7cdd1"), 0.70)
	_dark = G.material(Color("#426270"), 0.56)
	_cut = G.material(Color("#c28546"), 0.49)
	_accent = G.material(Color("#5db7a3"), 0.52)
	_cyan = G.material(Color("#5ee9ed"), 0.1, 0.58)
	_rubber = G.material(Color("#284847"), 0.20)
	_cement = G.material(Color("#b9b8a8"), 0.08)
	_rock = G.material(Color("#83624d"))
	_gold = G.material(G.GOLD, 0.09, 0.55)


func _build_stand() -> void:
	var floor := G.material(Color("#11282d"), 0.22)
	var seam := G.material(Color("#2d545b"), 0.0, 0.18)
	G.cylinder(self, Vector3(0, -2.48, 0), 0.26, 2.62, floor, 64)
	G.tube(self, Vector3(0, -2.35, 0), 0.027, 2.54, 2.51, seam, false)
	G.tube(self, Vector3(0, -2.348, 0), 0.026, 1.71, 1.69, seam, false)
	var quarters := 32
	for index in quarters:
		var angle := float(index) / quarters * TAU
		var radial := Vector3(sin(angle), 0.0, cos(angle))
		var y := Vector3.DOWN * 2.337
		G.line(self, radial * 2.42 + y, radial * (2.48 if index % 4 else 2.58) + y, 0.015, seam)
	G.box(self, Vector3(0, -2.70, 0), Vector3(100, 0.1, 100), G.material(Color("#0c2026")))


func _build_component() -> void:
	if _selection:
		remove_child(_selection)
		_selection.queue_free()
	_selection = Node3D.new()
	_selection.name = _key.capitalize()
	add_child(_selection)
	_animated = null
	match _key:
		"casing":
			_casing(_selection)
		"cement":
			_cement_sheath(_selection)
		"perforations":
			_perforations(_selection)
		"screen":
			_screen(_selection)
		"gravel":
			_gravel_pack(_selection)
		"tubing":
			_tubing(_selection)
		"packer":
			_packer(_selection)
		"sssv":
			_sssv(_selection)
		"wellhead":
			_wellhead(_selection)
		"tree":
			_tree(_selection)
		"choke":
			_choke(_selection)
	_add_flow_overlay()
	replay_animation()


func _casing(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.9, 1.15, 0.91, _steel, _cutaway)
	for y in [-1.84, -0.72, 1.17, 1.84]:
		G.tube(parent, Vector3.UP * y, 0.18, 1.23, 0.91, _dark, _cutaway)
	for y in [-1.59, 1.57]:
		G.tube(parent, Vector3.UP * y, 0.055, 1.21, 1.12, _cut, _cutaway)
	if _cutaway:
		G.tube(parent, Vector3.UP * -1.66, 0.05, 0.925, 0.90, _cyan)


func _cement_sheath(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.78, 1.73, 1.31, _rock, _cutaway)
	G.tube(parent, Vector3.ZERO, 3.90, 1.32, 0.95, _cement, _cutaway)
	G.tube(parent, Vector3.ZERO, 4.04, 0.95, 0.77, _steel, _cutaway)
	for y in [-1.81, 1.81]:
		G.tube(parent, Vector3.UP * y, 0.10, 0.99, 0.78, _dark, _cutaway)
	_animated = Node3D.new()
	parent.add_child(_animated)
	G.tube(_animated, Vector3.ZERO, 0.085, 1.35, 0.96, _cyan, _cutaway)


func _perforations(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.95, 1.04, 0.80, _steel, _cutaway)
	G.tube(parent, Vector3.ZERO, 3.42, 1.32, 1.042, _cement, _cutaway)
	for y in [-1.85, 1.85]:
		G.tube(parent, Vector3.UP * y, 0.15, 1.15, 0.81, _dark, _cutaway)
	for i in 8:
		var angle := float(i) * PI * 0.62 + 0.38
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var y := Vector3.UP * (-1.37 + 0.39 * i)
		G.line(parent, y + dir * 0.62, y + dir * 1.92, 0.106, _cut)
		G.sphere(parent, y + dir * 1.93, 0.13, _gold)


func _screen(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.80, 0.78, 0.63, _dark, _cutaway)
	for i in 25:
		G.tube(parent, Vector3.UP * (-1.64 + 0.138 * i), 0.045, 1.03, 0.85, _steel, _cutaway)
	for angle in _visible_angles(10):
		var v := _radial(angle, 0.86)
		G.line(parent, v + Vector3.DOWN * 1.73, v + Vector3.UP * 1.73, 0.046, _accent)
	for y in [-1.88, 1.88]:
		G.tube(parent, Vector3.UP * y, 0.26, 1.12, 0.62, _cut, _cutaway)


func _gravel_pack(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.85, 1.68, 1.53, _steel, _cutaway)
	G.tube(parent, Vector3.ZERO, 3.96, 0.86, 0.67, _dark, _cutaway)
	for y in [-1.75, -1.57, 1.57, 1.75]:
		G.tube(parent, Vector3.UP * y, 0.10, 1.58, 0.65, _cut, _cutaway)
	for ring in 23:
		var y := -1.44 + 0.13 * ring
		G.tube(parent, Vector3.UP * y, 0.032, 0.92, 0.85, _steel, _cutaway)
	var stones := MultiMeshInstance3D.new()
	var gravel := MultiMesh.new()
	gravel.transform_format = MultiMesh.TRANSFORM_3D
	var pebble := SphereMesh.new()
	pebble.radius = 0.12
	pebble.height = 0.17
	pebble.radial_segments = 6
	pebble.rings = 3
	gravel.mesh = pebble
	gravel.instance_count = 260
	stones.multimesh = gravel
	stones.material_override = G.material(Color("#ae8052"))
	parent.add_child(stones)
	for i in gravel.instance_count:
		var angle := PI * 0.47 + fmod(i * 0.618033, 1.0) * (PI * 1.1 if _cutaway else TAU)
		var pos := _radial(angle, 1.02 + fmod(i * 0.73, 1.0) * 0.44)
		pos.y = -1.46 + fmod(i * 0.087, 1.0) * 2.92
		gravel.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 0.31, angle)), pos))


func _tubing(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 4.15, 0.76, 0.61, _steel, _cutaway)
	for y in [-1.94, -0.16, 1.75]:
		G.tube(parent, Vector3.UP * y, 0.31, 0.91, 0.61, _dark, _cutaway)
	for y in [-1.61, 0.13, 1.46]:
		G.tube(parent, Vector3.UP * y, 0.055, 0.79, 0.76, _cut, _cutaway)


func _packer(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 4.12, 0.64, 0.49, _steel, _cutaway)
	for y in [-1.77, 1.60]:
		G.tube(parent, Vector3.UP * y, 0.52, 1.02, 0.50, _dark, _cutaway)
	G.tube(parent, Vector3.ZERO, 2.25, 0.91, 0.65, _dark, _cutaway)
	_animated = Node3D.new()
	parent.add_child(_animated)
	for i in 5:
		var y := Vector3.UP * (-0.72 + 0.36 * i)
		G.tube(_animated, y, 0.31, 1.35, 0.89, _rubber, _cutaway)
		G.tube(_animated, y, 0.10, 1.385, 1.34, _accent, _cutaway)
	for y in [-1.00, 1.00]:
		G.tube(parent, Vector3.UP * y, 0.22, 1.37, 0.81, _cut, _cutaway)
	for i in _visible_angles(8):
		var pos := _radial(i, 1.02)
		pos.y = -1.36
		var slip := G.box(parent, pos, Vector3(0.18, 0.43, 0.22), _cut)
		slip.rotation.y = i


func _sssv(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 4.1, 1.02, 0.72, _dark, _cutaway)
	for y in [-1.72, 1.70]:
		G.tube(parent, Vector3.UP * y, 0.32, 1.18, 0.69, _steel, _cutaway)
	G.tube(parent, Vector3.UP * 0.83, 1.33, 0.79, 0.65, _steel, _cutaway)
	G.tube(parent, Vector3.DOWN * 0.30, 0.12, 0.86, 0.60, _cut, _cutaway)
	G.line(parent, Vector3(1.09, 1.90, -0.08), Vector3(1.09, 0.28, -0.08), 0.070, _cyan)
	G.line(parent, Vector3(1.09, 0.28, -0.08), Vector3(0.87, 0.28, -0.08), 0.070, _cyan)
	_animated = Node3D.new()
	_animated.position = Vector3(-0.60, -0.29, 0.0)
	parent.add_child(_animated)
	G.cylinder(_animated, Vector3(0.60, 0.0, 0.0), 0.11, 0.64, _cut)
	G.line(_animated, Vector3(0.0, 0.0, -0.43), Vector3(0.0, 0.0, 0.43), 0.10, _steel)


func _wellhead(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 2.42, 1.32, 0.99, _dark, _cutaway)
	for y in [-1.28, -0.54, 0.70, 1.28]:
		_flange(parent, Vector3.UP * y, 1.48, 0.98, _steel)
	G.tube(parent, Vector3.UP * 0.07, 3.82, 0.56, 0.40, _steel, _cutaway)
	G.tube(parent, Vector3.DOWN * 0.31, 1.56, 0.95, 0.61, _accent, _cutaway)
	G.tube(parent, Vector3.UP * 0.55, 0.26, 1.14, 0.54, _cut, _cutaway)
	G.line(parent, Vector3(0.96, 0.27, 0), Vector3(2.0, 0.27, 0), 0.225, _dark)
	_flange(parent, Vector3(1.93, 0.27, 0.0), 0.39, 0.16, _steel).rotation.z = PI * 0.5


func _tree(parent: Node3D) -> void:
	G.tube(parent, Vector3.ZERO, 3.82, 0.68, 0.40, _dark, _cutaway)
	for y in [-1.75, -1.04, 0.14, 1.03, 1.70]:
		_flange(parent, Vector3.UP * y, 0.93, 0.41, _steel)
	var branch := G.tube(parent, Vector3(1.02, 0.67, 0), 1.96, 0.40, 0.24, _dark, _cutaway)
	branch.rotation.z = PI * 0.5
	var other := G.tube(parent, Vector3(-0.74, 0.67, 0), 1.38, 0.37, 0.22, _dark, _cutaway)
	other.rotation.z = PI * 0.5
	_flange(parent, Vector3(1.92, 0.67, 0.0), 0.53, 0.23, _steel).rotation.z = PI * 0.5
	_flange(parent, Vector3(-1.37, 0.67, 0.0), 0.49, 0.20, _steel).rotation.z = PI * 0.5
	_animated = _wheel(parent, Vector3(0.0, -0.62, 1.04), 0.47)
	_wheel(parent, Vector3(1.07, 0.67, 0.62), 0.44)
	G.sphere(parent, Vector3(0.0, 2.02, 0.0), 0.145, _cyan)


func _choke(parent: Node3D) -> void:
	var body := G.tube(parent, Vector3.ZERO, 2.96, 0.86, 0.47, _dark, _cutaway)
	body.rotation.z = PI * 0.5
	for x in [-1.39, 1.39]:
		_flange(parent, Vector3(x, 0.0, 0.0), 1.05, 0.46, _steel).rotation.z = PI * 0.5
	G.tube(parent, Vector3.UP * 0.89, 1.77, 0.65, 0.40, _steel, _cutaway)
	_flange(parent, Vector3.UP * 1.75, 0.73, 0.37, _dark)
	_animated = Node3D.new()
	parent.add_child(_animated)
	G.line(_animated, Vector3(0, -0.16, 0), Vector3(0, 2.00, 0), 0.18, _cut)
	var seat := G.cylinder(_animated, Vector3.UP * 0.07, 0.42, 0.29, _cut)
	seat.scale = Vector3(1.16, 1.0, 0.85)
	var disk := _wheel(_animated, Vector3.UP * 2.02, 0.59)
	disk.rotation.x = PI * 0.5


func _flange(parent: Node3D, pos: Vector3, outside: float, inside: float, surface: Material) -> Node3D:
	var ring := Node3D.new()
	ring.position = pos
	parent.add_child(ring)
	G.tube(ring, Vector3.ZERO, 0.18, outside, inside, surface, _cutaway)
	for angle in _visible_angles(10):
		var pos_bolt := _radial(angle, outside * 0.88) + Vector3.UP * 0.105
		G.cylinder(ring, pos_bolt, 0.09, outside * 0.072, _cut, 6)
	return ring


func _wheel(parent: Node3D, pos: Vector3, radius: float) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = pos
	parent.add_child(wheel)
	var ring := G.tube(wheel, Vector3.ZERO, 0.105, radius, radius * 0.79, _cut, false)
	ring.rotation.x = PI * 0.5
	for angle in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
		G.line(wheel, Vector3.ZERO, Vector3(cos(angle), sin(angle), 0.0) * (radius * 0.86), 0.033, _cut)
	G.sphere(wheel, Vector3.ZERO, 0.11, _dark)
	return wheel


func _radial(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle)) * radius


func _visible_angles(count: int) -> Array[float]:
	var angles: Array[float] = []
	for i in count:
		angles.append(PI * 0.48 + float(i) / maxf(count - 1, 1) * PI * 1.10 if _cutaway else TAU * float(i) / count)
	return angles


func _add_flow_overlay() -> void:
	_pulse = G.tube(_selection, Vector3.ZERO, 0.045, 1.09, 1.075, _cyan, _cutaway)
	_pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flow = MultiMeshInstance3D.new()
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	var bead := SphereMesh.new()
	bead.radius = 0.047
	bead.height = 0.082
	bead.radial_segments = 8
	bead.rings = 4
	items.mesh = bead
	items.instance_count = 20
	_flow.multimesh = items
	_flow.material_override = _gold
	_flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_selection.add_child(_flow)


func _process(delta: float) -> void:
	if not _reduced:
		_time += delta
	var weight := 1.0 if _reduced else 1.0 - exp(-12.0 * delta)
	_update_camera(weight)
	_animate()


func _update_camera(weight: float) -> void:
	if not camera:
		return
	var axis := Vector3(sin(_yaw), _pitch, cos(_yaw)).normalized()
	camera.position = camera.position.lerp(axis * 11.0, weight)
	camera.size = lerpf(camera.size, _distance, weight)
	camera.look_at(Vector3(0, -0.11, 0))


func _animate() -> void:
	var t := 1.20 if _reduced else _time
	var cycle := fmod(t, 4.4)
	var pulse := 0.5 - 0.5 * cos(cycle * TAU / 4.4)
	var opened := smoothstep(0.30, 0.85, cycle) * (1.0 - smoothstep(2.25, 3.0, cycle))
	if _animated:
		match _key:
			"cement":
				_animated.position.y = -1.85 + pulse * 3.70
			"packer":
				var expansion := 0.76 + opened * 0.24
				_animated.scale = Vector3(expansion, 1.0, expansion)
			"sssv":
				_animated.rotation.z = opened * PI * 0.54
			"tree":
				_animated.rotation.z = opened * PI
			"choke":
				_animated.position.y = opened * 0.36
				_animated.rotation.y = opened * PI
	_pulse.visible = _key in ["casing", "wellhead"] and _cutaway
	_pulse.position.y = -1.65 + 3.35 * pulse
	var particles := _flow.multimesh
	var uses_flow := _cutaway and _key in ["perforations", "screen", "gravel", "tubing", "packer", "sssv", "tree", "choke"]
	particles.visible_instance_count = 20 if uses_flow else 0
	for i in particles.visible_instance_count:
		var p := fmod(float(i) / particles.instance_count + t * 0.44, 1.0)
		var angle := PI * 0.64 + i * PI * 0.74
		var pos := Vector3.ZERO
		match _key:
			"perforations", "screen", "gravel":
				pos = _radial(angle, lerpf(1.83, 0.38, p))
				pos.y = -1.19 + (i % 8) * 0.32
			"sssv":
				var travel := p if opened > 0.72 else p * 0.42
				pos = Vector3(sin(i) * 0.20, lerpf(-1.85, 1.85, travel), cos(i) * 0.24)
			"tree":
				pos = Vector3(0.0, lerpf(-1.74, 0.67, p * 2.0), 0.14) if p < 0.50 else Vector3((p - 0.50) * 3.76, 0.67, 0.14)
			"choke":
				var travel := p if opened > 0.20 else p * 0.44
				pos = Vector3(lerpf(-1.64, 1.65, travel), sin(i) * 0.17 - 0.12, cos(i) * 0.18)
			_:
				pos = Vector3(sin(i) * 0.19, lerpf(-1.91, 1.91, p), cos(i) * 0.17)
		particles.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
