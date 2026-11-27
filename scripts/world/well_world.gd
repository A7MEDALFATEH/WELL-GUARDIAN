class_name WellWorld
extends Node3D
## Continuous derived view of a WellState. Gameplay never reads data back from the meshes.

const G := preload("res://scripts/world/geometry.gd")
const DIRECTOR := preload("res://scripts/world/well_camera.gd")
const STRATA := preload("res://shaders/strata.gdshader")
const WATER_SHADER := preload("res://shaders/water_section.gdshader")
const SURFACE := 0.0
const INTERVAL_TOP := -15.05
const CONTACT := -24.46
const WELL_BOTTOM := -28.5
const BORE_Z := 0.77
const BORE_HALF := 1.24
const BOUNDARIES := [
	0.0, -1.12, -3.85, -6.55, -10.6, -14.5, -17.9, CONTACT, -29.5
]
const ROCK_PALETTES := [
	["#2f5146", "#8d9671"],
	["#705442", "#b08965"],
	["#473839", "#8f6152"],
	["#5c3c36", "#b77751"],
	["#342c33", "#79564d"],
	["#3d4949", "#81857b"],
	["#613b22", "#b77a37"],
	["#163947", "#487890"],
]
const LABEL_EN := [
	["RESERVOIR", "OIL–WATER CONTACT"],
	["UNSUPPORTED WELLBORE", "FRACTURED FORMATION"],
	["STEEL CASING", "CEMENT SHEATH"],
	["OIL-BEARING INTERVAL", "OIL–WATER CONTACT"],
	["WATER CONE", "ORIGINAL CONTACT"],
	["GRAVEL PACK", "SAND SCREEN"],
	["PRODUCTION TUBING", "PACKER SEAL"],
	["HYDRAULIC CONTROL LINE", "SSSV FLAPPER"],
	["PRODUCTION TREE", "SURFACE SEPARATOR"],
	["WELL ISOLATION", "SURFACE SEPARATOR"],
	["COMPLETED WELL", "RESERVOIR"],
]
const LABEL_AR := [
	["المكمن", "سطح تماس النفط والماء"],
	["حفرة بئر غير مدعّمة", "تكوين متشقق"],
	["أنابيب التغليف", "الغلاف الأسمنتي"],
	["نطاق النفط", "سطح تماس النفط والماء"],
	["مخروط الماء", "سطح التماس الأصلي"],
	["الحشوة الحصوية", "مصفاة الرمل"],
	["أنبوب الإنتاج", "عازل الفراغ الحلقي"],
	["خط التحكم الهيدروليكي", "رفرف صمام الأمان SSSV"],
	["شجرة الإنتاج", "الفاصل السطحي"],
	["عزل البئر", "الفاصل السطحي"],
	["البئر المكتملة", "المكمن"],
]

var camera: WellCamera
var _sun: DirectionalLight3D
var _alarm: OmniLight3D
var _groups: Dictionary[String, Node3D] = {}
var _installed: Dictionary[String, bool] = {}
var _install_tweens: Dictionary[String, Tween] = {}
var _materials: Dictionary[String, StandardMaterial3D] = {}
var _water_material: ShaderMaterial
var _water_cone: MeshInstance3D
var _water_indicator: MeshInstance3D
var _fractures: Node3D
var _fault_edges: Array[MeshInstance3D] = []
var _trapped_fluid: Node3D
var _safety_indicator: MeshInstance3D
var _final_scan: MeshInstance3D
var _flapper: Node3D
var _control_line: MeshInstance3D
var _surface_master: Node3D
var _surface_wing: Node3D
var _selector: Node3D
var _callouts: Node3D
var _rocks: Array[MeshInstance3D] = []
var _oil_particles: MultiMeshInstance3D
var _water_particles: MultiMeshInstance3D
var _sand_particles: MultiMeshInstance3D
var _cement_particles: MultiMeshInstance3D
var _stage := -1
var _arabic := false
var _low_motion := false
var _time := 0.0
var _visual_delta := 0.0
var _stage_time := 0.0
var _production_clock := -1.0
var _quality := 1
var _paused := false
var _cone_last := -1.0
var _water_y_last := 0.0
var _last_callout_depth := 42.0
var _install_highlight: MeshInstance3D
var _install_guide: Tween


func _ready() -> void:
	_sun = G.lights(self)
	camera = DIRECTOR.new()
	add_child(camera)
	_prepare_materials()
	_build_grid()
	_build_geology()
	_build_surface()
	_build_completion()
	_build_visuals()
	_callouts = Node3D.new()
	add_child(_callouts)
	reset_world()


func reset_world() -> void:
	set_paused(false)
	for key in _groups:
		if _install_tweens.has(key):
			_install_tweens[key].kill()
		_groups[key].visible = false
		_groups[key].scale = Vector3.ONE
		_installed[key] = false
		_groups[key].position.y = 0.0
	_install_tweens.clear()
	_water_cone.hide()
	_water_indicator.hide()
	_selector.hide()
	_install_highlight.hide()
	if _install_guide and _install_guide.is_running():
		_install_guide.kill()
	_alarm.hide()
	_fractures.hide()
	_trapped_fluid.hide()
	_final_scan.hide()
	for rock in _rocks:
		rock.hide()
	for particles in [_oil_particles, _water_particles, _sand_particles, _cement_particles]:
		particles.multimesh.visible_instance_count = 0
	_cone_last = -1.0
	_stage_time = 0.0
	show_stage(-1, _low_motion)


func show_stage(index: int, reduced: bool = false) -> void:
	_stage = index
	_production_clock = -1.0
	_low_motion = reduced
	_stage_time = 0.0
	if camera:
		camera.show_stage(index, reduced)
	if _water_material:
		_water_material.set_shader_parameter("motion", 0.0 if reduced else 1.0)
	_update_labels(_last_callout_depth)


func set_reduced_motion(value: bool) -> void:
	_low_motion = value
	camera.set_reduced_motion(value)
	_water_material.set_shader_parameter("motion", 0.0 if value else 1.0)
	if value:
		for key in _install_tweens:
			_install_tweens[key].kill()
			var assembly: Node3D = _groups[key]
			assembly.scale = Vector3.ONE
			if not key in ["perforation", "screen", "gravel"]:
				assembly.position.y = 0.0
		_install_tweens.clear()
		if _install_guide and _install_guide.is_valid():
			_install_guide.kill()
		_install_highlight.hide()


func set_paused(value: bool) -> void:
	_paused = value
	if camera:
		camera.set_process(not value)
	for tween in _install_tweens.values():
		if tween.is_valid():
			if value:
				tween.pause()
			else:
				tween.play()
	if _install_guide and _install_guide.is_valid():
		if value:
			_install_guide.pause()
		else:
			_install_guide.play()


func set_mode(engineering: bool) -> void:
	camera.manual = engineering


func set_quality(preset: int, shadows: bool = true) -> void:
	_quality = clampi(preset, 0, 2)
	_sun.shadow_enabled = shadows
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if _quality == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	get_viewport().msaa_3d = Viewport.MSAA_2X if _quality == 2 else Viewport.MSAA_DISABLED


func set_language(arabic: bool) -> void:
	_arabic = arabic
	if camera:
		camera.set_arabic(arabic)
	_update_labels(_last_callout_depth)


func orbit(delta: Vector2) -> void:
	camera.orbit(delta)


func pan(delta: Vector2) -> void:
	camera.pan(delta)


func zoom(amount: float) -> void:
	camera.zoom(amount)


func get_character_anchor() -> Vector2:
	# A 2D sibling can track the oil from reservoir to the surface in the first-oil reveal.
	var rise := clampf((_production_clock - 0.3) / 4.0, 0.0, 1.0)
	var y := lerpf(_interval_y(_last_callout_depth), 0.85, rise)
	var x := 0.0 if rise < 0.98 else clampf((_production_clock - 4.1) * 2.6, 0.0, 7.0)
	return camera.unproject_position(Vector3(x, y, BORE_Z + 0.42))


func update_well(state: WellState, delta: float) -> void:
	if _paused:
		return
	_visual_delta = delta
	_stage_time += delta
	if _stage == 8 and state.producing:
		_production_clock = maxf(0.0, _production_clock) + delta
		camera.follow_first_oil(_production_clock)
	if not _low_motion:
		_time += delta
	var actual_depth := state.perforation_depth if state.perforation_depth >= 0.0 else state.interval
	if absf(_last_callout_depth - actual_depth) > 1.0:
		_update_labels(actual_depth)
	var level := _interval_y(actual_depth)
	var selected_y := _interval_y(state.interval)
	for key in _groups:
		_sync_equipment(key, bool(state.equipment.get(key, false)), level)
	_selector.visible = _stage == 3 and not state.equipment.get("perforation", false)
	_selector.position.y = selected_y
	_update_mechanisms(state)
	_update_cone(state.cone_height, level)
	_update_rocks(state.equipment.get("casing", false))
	_update_final_scan(level)
	_update_flow(state, level)


func _prepare_materials() -> void:
	_materials = {
		"steel": G.material(G.STEEL, 0.65),
		"dark_steel": G.material(G.STEEL_DARK, 0.48),
		"graphite": G.material(Color("#1b3136"), 0.33),
		"cut": G.material(Color("#df9f4a"), 0.58),
		"gold": G.material(G.GOLD, 0.15, 0.62),
		"cyan": G.material(G.CYAN, 0.05, 0.38),
		"green": G.material(G.GREEN, 0.32, 0.25),
		"red": G.material(G.RED, 0.0, 0.60),
		"water": G.material(G.WATER, 0.0, 0.50),
		"cement": G.material(G.CEMENT),
		"sand": G.material(Color("#bf8c50")),
		"cable": G.material(Color("#367d7d"), 0.43, 0.18),
		"rubber": G.material(Color("#2e554e")),
		"rock": G.material(Color("#8f5943")),
		"grid": G.material(Color("#233e47"), 0.0, 0.20),
		"track": G.material(Color("#437078"), 0.0, 0.23),
		"base": G.material(Color("#0f252c")),
		"plate": G.material(Color("#2c4345"), 0.27),
	}


func _build_grid() -> void:
	var floor_y := -30.65
	G.box(self, Vector3(0.0, floor_y - 0.2, -3.0), Vector3(115.0, 0.20, 90.0), _materials.base)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in range(-12, 13):
		var index := float(step) * 3.0
		G.quad(tool, Vector3(index - 0.018, floor_y, -31), Vector3(index + 0.018, floor_y, -31),
			Vector3(index + 0.018, floor_y, 31), Vector3(index - 0.018, floor_y, 31))
		G.quad(tool, Vector3(-42, floor_y, index + 0.018), Vector3(42, floor_y, index + 0.018),
			Vector3(42, floor_y, index - 0.018), Vector3(-42, floor_y, index - 0.018))
	tool.generate_normals()
	_materials.grid.cull_mode = BaseMaterial3D.CULL_DISABLED
	G.mesh(self, tool.commit(), _materials.grid, Vector3.ZERO)
	G.box(self, Vector3(0.0, -29.86, -3.25), Vector3(26.8, 0.65, 8.1), _materials.graphite)
	G.box(self, Vector3(0.0, -29.69, 0.83), Vector3(26.6, 0.033, 0.035), _materials.track)


func _build_geology() -> void:
	var bedrock := Node3D.new()
	bedrock.name = "GeologicalSection"
	add_child(bedrock)
	for index in ROCK_PALETTES.size():
		var palette: Array = ROCK_PALETTES[index]
		var stone := ShaderMaterial.new()
		stone.shader = STRATA
		stone.set_shader_parameter("stone_dark", Color(palette[0]))
		stone.set_shader_parameter("stone_light", Color(palette[1]))
		stone.set_shader_parameter("seed", 1.0 + index * 4.39)
		_build_rock_layer(bedrock, index, -13.1, -BORE_HALF, stone)
		_build_rock_layer(bedrock, index, BORE_HALF, 13.1, stone)

	var shaft := G.box(bedrock, Vector3(0.0, -14.77, -0.75), Vector3(2.47, 29.55, 1.5), _materials.graphite)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var border := G.material(Color("#426978"), 0.0, 0.13)
	G.line(bedrock, Vector3(-BORE_HALF, 0.2, 0.20), Vector3(-BORE_HALF, -29.57, 0.20), 0.023, border)
	G.line(bedrock, Vector3(BORE_HALF, 0.2, 0.20), Vector3(BORE_HALF, -29.57, 0.20), 0.023, border)
	# The baseline is distinct from the animated water crest.
	for side in [-1.0, 1.0]:
		for marker in 21:
			var x: float = (1.55 + marker * 0.545) * side
			G.box(bedrock, Vector3(x, CONTACT, 0.19), Vector3(0.28, 0.032, 0.025), _materials.water)
	_add_depth_ruler(bedrock)


func _boundary_y(x: float, index: int) -> float:
	var base: float = BOUNDARIES[index]
	if index in [0, 7, 8]:
		return base
	return base + sin(x * (0.20 + index * 0.034) + index * 0.62) * 0.19 + sin(x * 0.51) * 0.08


func _build_rock_layer(parent: Node3D, index: int, x_min: float, x_max: float, surface: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slices := 26
	for i in slices:
		var left := lerpf(x_min, x_max, float(i) / slices)
		var right := lerpf(x_min, x_max, float(i + 1) / slices)
		var front_left := sin(left * 1.24) * 0.075
		var front_right := sin(right * 1.24) * 0.075
		var a := Vector3(left, _boundary_y(left, index), front_left)
		var b := Vector3(right, _boundary_y(right, index), front_right)
		var c := Vector3(right, _boundary_y(right, index + 1), front_right)
		var d := Vector3(left, _boundary_y(left, index + 1), front_left)
		var deep := Vector3(0.0, 0.0, -6.8)
		G.quad(tool, a, b, c, d)
		if index == 0:
			G.quad(tool, a + deep, b + deep, b, a)
		G.quad(tool, b + deep, a + deep, d + deep, c + deep)
		if i == 0:
			G.quad(tool, a + deep, a, d, d + deep)
		if i == slices - 1:
			G.quad(tool, b, b + deep, c + deep, c)
	tool.generate_normals()
	G.mesh(parent, tool.commit(), surface, Vector3.ZERO)


func _add_depth_ruler(parent: Node3D) -> void:
	var x := -3.05
	var z := 0.25
	var mark := G.material(Color("#50767d"), 0.0, 0.12)
	G.line(parent, Vector3(x, -2.1, z), Vector3(x, -28.7, z), 0.012, mark)
	for marker in 27:
		var y := -2.2 - marker
		var width := 0.30 if marker % 5 == 0 else 0.13
		G.box(parent, Vector3(x - width * 0.5, y, z), Vector3(width, 0.027, 0.032), mark)


func _build_surface() -> void:
	var field := Node3D.new()
	field.name = "SurfaceFacility"
	add_child(field)
	var slab := _materials.plate
	G.box(field, Vector3(1.75, 0.06, -1.10), Vector3(17.0, 0.13, 3.9), slab)
	G.box(field, Vector3(0.0, 0.12, 0.53), Vector3(3.45, 0.18, 2.3), _materials.graphite)
	for side in [-1.0, 1.0]:
		G.box(field, Vector3(1.75, 0.14, -1.10 + 1.7 * side), Vector3(16.7, 0.026, 0.055), _materials.track)
	for step in 22:
		G.box(field, Vector3(-4.6 + step * 0.58, 0.159, 0.02), Vector3(0.26, 0.022, 0.06), _materials.cut)

	var upright := _materials.dark_steel
	var warm := _materials.cut
	for side in [-1.0, 1.0]:
		var x: float = -6.6 + side * 0.83
		G.line(field, Vector3(x, 0.22, -2.40), Vector3(-6.6 + side * 0.31, 4.0, -2.40), 0.082, upright)
		G.line(field, Vector3(x, 0.22, -1.14), Vector3(-6.6 + side * 0.31, 4.0, -1.14), 0.082, upright)
		for rung in 5:
			var y := 0.5 + rung * 0.64
			var spread := lerpf(0.78, 0.36, y / 4.0)
			G.line(field, Vector3(-6.6 + side * spread, y, -2.4), Vector3(-6.6 + side * spread, y, -1.14), 0.048, upright)
			G.line(field, Vector3(-6.6 - spread, y, -1.14), Vector3(-6.6 + spread, y + 0.60, -1.14), 0.039, upright)
	G.box(field, Vector3(-6.6, 4.1, -1.78), Vector3(0.83, 0.20, 1.51), warm)
	G.sphere(field, Vector3(-6.6, 4.30, -1.35), 0.105, _materials.gold)

	# Horizontal separator, support saddles, catwalk and pipe.
	var separator_x := 7.7
	var separator_y := 1.50
	var separator_z := BORE_Z
	var separator_center := Vector3(separator_x, separator_y, separator_z)
	G.line(field, separator_center + Vector3(-1.20, 0, 0), separator_center + Vector3(1.20, 0, 0), 0.70, upright, 30)
	for side in [-1.0, 1.0]:
		G.sphere(field, separator_center + Vector3(side * 1.20, 0, 0), 0.697, upright, 28)
		G.box(field, Vector3(separator_x + side * 0.87, 0.47, separator_z), Vector3(0.38, 0.66, 1.20), slab)
		G.line(field, separator_center + Vector3(side * 0.92 - 0.07, 0, 0),
			separator_center + Vector3(side * 0.92 + 0.07, 0, 0), 0.729, _materials.steel)
	G.box(field, Vector3(separator_x, 1.52, separator_z + 0.70), Vector3(0.77, 0.33, 0.05), _materials.graphite)
	for indicator in 3:
		G.box(field, Vector3(separator_x - 0.24 + indicator * 0.24, 1.52, separator_z + 0.735), Vector3(0.10, 0.095, 0.025), _materials.green)
	G.line(field, Vector3(1.5, 0.86, BORE_Z), Vector3(5.7, 0.86, BORE_Z), 0.15, upright)
	G.line(field, Vector3(5.7, 0.86, BORE_Z), Vector3(6.0, 1.50, BORE_Z), 0.15, upright)
	for stand in 4:
		var x := 2.1 + float(stand)
		G.box(field, Vector3(x, 0.42, BORE_Z), Vector3(0.12, 0.58, 0.1), slab)
		G.box(field, Vector3(x, 0.18, BORE_Z), Vector3(0.47, 0.09, 0.32), slab)

	G.box(field, Vector3(2.9, 0.65, -2.6), Vector3(3.0, 1.08, 1.25), _materials.graphite)
	G.box(field, Vector3(2.9, 1.24, -2.6), Vector3(3.2, 0.15, 1.42), upright)
	for light_index in 3:
		G.box(field, Vector3(2.0 + light_index * 0.9, 0.81, -1.96), Vector3(0.50, 0.24, 0.04), _materials.cable)
	for x in [-8.5, -3.5, 4.8, 10.0]:
		G.line(field, Vector3(x, 0.12, -3.1), Vector3(x, 2.7, -3.1), 0.045, upright)
		G.box(field, Vector3(x, 2.66, -2.93), Vector3(0.24, 0.085, 0.38), upright)
		G.box(field, Vector3(x, 2.60, -2.93), Vector3(0.17, 0.02, 0.30), _materials.gold)


func _group(key: String) -> Node3D:
	var item := Node3D.new()
	item.name = key.capitalize().replace(" ", "")
	_groups[key] = item
	add_child(item)
	return item


func _build_completion() -> void:
	var axis := Vector3(0.0, 0.0, BORE_Z)
	var casing := _group("casing")
	G.tube(casing, axis + Vector3.DOWN * 14.05, 28.1, 0.94, 0.78, _materials.steel)
	for i in 7:
		G.tube(casing, axis + Vector3.DOWN * (0.45 + float(i) * 4.45), 0.20, 0.965, 0.79, _materials.dark_steel)
	var cement := _group("cement")
	G.tube(cement, axis + Vector3.DOWN * 14.13, 28.1, 1.13, 0.945, _materials.cement)
	var perf := _group("perforation")
	for side in [-1.0, 1.0]:
		for shot_index in 5:
			var y := -0.56 + 0.28 * shot_index
			var entry := Vector3(side * 0.55, y, BORE_Z + 0.15)
			var end := Vector3(side * 2.92, y - 0.17, 0.27)
			G.line(perf, entry, end, 0.071, _materials.cut)
			G.sphere(perf, end, 0.102, _materials.gold)

	var gravel := _group("gravel")
	var stones := MultiMeshInstance3D.new()
	var pebbles := MultiMesh.new()
	pebbles.transform_format = MultiMesh.TRANSFORM_3D
	var chunk := SphereMesh.new()
	chunk.radial_segments = 6
	chunk.rings = 3
	chunk.radius = 0.07
	chunk.height = 0.12
	pebbles.mesh = chunk
	pebbles.instance_count = 216
	stones.multimesh = pebbles
	stones.material_override = _materials.sand
	gravel.add_child(stones)
	for i in pebbles.instance_count:
		var r := 0.60 + fmod(float(i) * 0.08003, 0.16)
		var angle := float(i) * 2.399963
		var y := -1.21 + float(i) / pebbles.instance_count * 2.42
		var pos := Vector3(r * sin(angle), y, BORE_Z + r * cos(angle))
		pebbles.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(angle, angle, angle)), pos))

	var screen := _group("screen")
	G.tube(screen, axis, 2.65, 0.525, 0.455, _materials.dark_steel)
	for ring in 18:
		G.tube(screen, axis + Vector3.UP * (-1.26 + 0.148 * ring), 0.038, 0.58, 0.54, _materials.steel)
	for rail in [-0.52, 0.52]:
		G.box(screen, Vector3(rail, 0.0, BORE_Z + 0.15), Vector3(0.047, 2.73, 0.05), _materials.cut)
	for end in [-1.36, 1.36]:
		G.tube(screen, axis + Vector3.UP * end, 0.15, 0.59, 0.44, _materials.steel)

	var tubing := _group("tubing")
	G.tube(tubing, axis + Vector3.DOWN * 11.85, 24.8, 0.36, 0.28, _materials.steel)
	for collar in 6:
		G.tube(tubing, axis + Vector3.UP * (0.10 - collar * 4.03), 0.14, 0.40, 0.29, _materials.dark_steel)

	var packer := _group("packer")
	packer.position.z = BORE_Z
	var local_axis := Vector3.ZERO
	for sleeve in 5:
		var y := -15.74 + sleeve * 0.16
		var mat: StandardMaterial3D = _materials.rubber if sleeve in [1, 2, 3] else _materials.dark_steel
		G.tube(packer, local_axis + Vector3.UP * y, 0.16, 0.785, 0.36, mat)
	for ring in [-15.04, -15.91]:
		G.tube(packer, local_axis + Vector3.UP * ring, 0.12, 0.726, 0.36, _materials.green)
	for anchor in [-1.0, 1.0]:
		G.box(packer, Vector3(anchor * 0.72, -15.4, 0.16), Vector3(0.13, 0.90, 0.12), _materials.cut)

	var sssv := _group("sssv")
	G.tube(sssv, axis + Vector3.DOWN * 5.45, 1.63, 0.555, 0.375, _materials.dark_steel)
	for ring in [-6.27, -4.65]:
		G.tube(sssv, axis + Vector3.UP * ring, 0.22, 0.62, 0.35, _materials.steel)
	_control_line = G.line(sssv, Vector3(0.58, -5.29, BORE_Z - 0.02), Vector3(0.58, 1.38, BORE_Z - 0.02), 0.065, _materials.cable)
	G.line(sssv, Vector3(0.59, -5.26, BORE_Z), Vector3(0.36, -5.43, BORE_Z), 0.08, _materials.cyan)
	_flapper = Node3D.new()
	_flapper.position = Vector3(-0.28, -5.48, BORE_Z)
	sssv.add_child(_flapper)
	G.cylinder(_flapper, Vector3(0.28, 0.0, 0.0), 0.073, 0.30, _materials.cut)

	var tree := _group("tree")
	G.cylinder(tree, axis + Vector3.UP * 0.22, 0.48, 0.69, _materials.dark_steel)
	for ring in [0.40, 0.59, 1.27, 1.83, 2.03]:
		G.cylinder(tree, axis + Vector3.UP * ring, 0.12, 0.46, _materials.steel)
	G.cylinder(tree, axis + Vector3.UP * 1.31, 1.44, 0.29, _materials.graphite)
	G.line(tree, axis + Vector3.UP * 0.86, Vector3(1.76, 0.86, BORE_Z), 0.23, _materials.dark_steel)
	G.line(tree, Vector3(-0.91, 1.43, BORE_Z), Vector3(0.12, 1.43, BORE_Z), 0.17, _materials.dark_steel)
	_surface_master = _handwheel(tree, Vector3(0.0, 1.57, BORE_Z + 0.45), 0.28)
	_surface_wing = _handwheel(tree, Vector3(1.03, 0.90, BORE_Z + 0.31), 0.21)
	_safety_indicator = G.sphere(tree, axis + Vector3.UP * 2.19, 0.112, _materials.green)
	var choke := Vector3(1.52, 0.86, BORE_Z)
	G.line(tree, choke - Vector3.RIGHT * 0.19, choke + Vector3.RIGHT * 0.19, 0.29, _materials.steel)
	G.cylinder(tree, choke + Vector3.UP * 0.31, 0.57, 0.18, _materials.dark_steel)
	G.cylinder(tree, choke + Vector3.UP * 0.61, 0.07, 0.25, _materials.cut)
	G.box(tree, choke + Vector3(0.0, 0.06, 0.25), Vector3(0.22, 0.11, 0.028), _materials.cut)


func _handwheel(parent: Node3D, center: Vector3, radius: float) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = center
	parent.add_child(wheel)
	var ring := G.tube(wheel, Vector3.ZERO, 0.050, radius, radius * 0.76, _materials.cut, false)
	ring.rotation.x = PI * 0.5
	for angle in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
		var end := Vector3(sin(angle), cos(angle), 0.0) * radius * 0.82
		G.line(wheel, Vector3.ZERO, end, radius * 0.09, _materials.cut)
	return wheel


func _build_visuals() -> void:
	_water_material = ShaderMaterial.new()
	_water_material.shader = WATER_SHADER
	_water_cone = MeshInstance3D.new()
	_water_cone.material_override = _water_material
	_water_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water_cone)
	_water_indicator = G.box(self, Vector3.ZERO, Vector3(3.8, 0.085, 0.065), _materials.water)

	_selector = Node3D.new()
	_selector.name = "PerforationSelection"
	add_child(_selector)
	var cyan := _materials.cyan
	for side in [-1.0, 1.0]:
		var x: float = side * 1.49
		G.box(_selector, Vector3(x, 0.0, BORE_Z + 0.85), Vector3(0.026, 1.30, 0.032), cyan)
		for corner in [-1.0, 1.0]:
			G.box(_selector, Vector3(x - 0.25 * side, 0.65 * corner, BORE_Z + 0.85), Vector3(0.51, 0.030, 0.032), cyan)
		G.box(_selector, Vector3(0.35 * side, 0.0, BORE_Z + 0.94), Vector3(0.43, 0.028, 0.032), cyan)
	_install_highlight = G.tube(self, Vector3(0.0, 0.0, BORE_Z + 0.08), 0.16, 1.17, 1.12, cyan)
	_install_highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_final_scan = G.tube(self, Vector3(0.0, 0.0, BORE_Z + 0.05), 0.13, 1.16, 1.11, cyan)
	_final_scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_build_fractures()
	_trapped_fluid = Node3D.new()
	add_child(_trapped_fluid)
	var trapped := G.material(Color("#b38b46"), 0.0, 0.10)
	for i in 5:
		G.sphere(_trapped_fluid, Vector3(sin(i * 1.33) * 0.09, -4.92 + 0.33 * i, BORE_Z + 0.22), 0.061, trapped, 8)

	_alarm = OmniLight3D.new()
	_alarm.position = Vector3(0.65, 2.00, BORE_Z + 2.14)
	_alarm.light_color = Color("#ff3434")
	_alarm.omni_range = 11.0
	_alarm.light_energy = 3.20
	_alarm.shadow_enabled = false
	add_child(_alarm)

	var rock_shape := SphereMesh.new()
	rock_shape.radial_segments = 5
	rock_shape.rings = 3
	rock_shape.radius = 0.16
	rock_shape.height = 0.31
	for i in 24:
		var rock := G.mesh(self, rock_shape, _materials.rock, Vector3.ZERO)
		rock.scale = Vector3(1.25, 0.70, 0.66) * (0.65 + 0.5 * fmod(i * 0.64, 1.0))
		_rocks.append(rock)
	_oil_particles = _make_particles(_materials.gold, 88, 0.092)
	_water_particles = _make_particles(_materials.water, 50, 0.072)
	_sand_particles = _make_particles(_materials.sand, 42, 0.084)
	_cement_particles = _make_particles(_materials.cement, 38, 0.082)


func _build_fractures() -> void:
	_fractures = Node3D.new()
	add_child(_fractures)
	var fault := G.material(Color("#291c1f"))
	var dust := G.material(Color("#a7795c"))
	for side in [-1.0, 1.0]:
		for i in 5:
			var y := -4.35 - i * 2.34
			var edge := Vector3(side * BORE_HALF, y, 0.24)
			var elbow := Vector3(side * 1.82, y + 0.60, 0.24)
			var end := Vector3(side * (2.59 + 0.31 * sin(i)), y + 0.29, 0.24)
			G.line(_fractures, edge, elbow, 0.040, fault)
			G.line(_fractures, elbow, end, 0.026, fault)
			G.line(_fractures, elbow, elbow + Vector3(side * 0.42, 0.62, 0.0), 0.021, fault)
			if i in [1, 2, 3]:
				var ledge := G.box(_fractures, Vector3(side * 1.25, y - 0.37, BORE_Z), Vector3(0.86, 0.27, 0.77), dust)
				ledge.rotation.z = -0.32 * side
				_fault_edges.append(ledge)


func _make_particles(surface: Material, count: int, radius: float) -> MultiMeshInstance3D:
	var particles := MultiMeshInstance3D.new()
	var multimesh := MultiMesh.new()
	var shape := SphereMesh.new()
	shape.radial_segments = 7
	shape.rings = 4
	shape.radius = radius
	shape.height = radius * 1.75
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shape
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0
	particles.multimesh = multimesh
	particles.material_override = surface
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.custom_aabb = AABB(Vector3(-15, -29, -2), Vector3(30, 34, 8))
	add_child(particles)
	return particles


func _interval_y(interval: float) -> float:
	return INTERVAL_TOP - interval * ((INTERVAL_TOP - CONTACT) / 70.0)


func _sync_equipment(key: String, installed: bool, level: float) -> void:
	var assembly: Node3D = _groups[key]
	if key in ["perforation", "screen", "gravel"]:
		assembly.position.y = level
	if _installed.get(key, false) == installed:
		return
	_installed[key] = installed
	assembly.visible = installed
	if not installed or _low_motion:
		return

	var duration := 1.95 if key in ["casing", "cement", "tubing"] else 0.80
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_install_tweens[key] = tween
	match key:
		"casing", "tubing":
			assembly.scale.y = 0.05
			tween.tween_property(assembly, "scale:y", 1.0, duration)
			_run_install_guide(0.0, -27.8 if key == "casing" else -23.0, duration)
		"cement":
			assembly.scale.y = 0.02
			assembly.position.y = -27.68
			tween.tween_interval(0.44)
			tween.tween_property(assembly, "scale:y", 1.0, duration)
			tween.parallel().tween_property(assembly, "position:y", 0.0, duration)
		"packer":
			assembly.scale = Vector3(0.48, 1.0, 0.48)
			tween.tween_property(assembly, "scale", Vector3.ONE, duration)
		"screen", "gravel", "perforation":
			assembly.scale.x = 0.05
			tween.tween_property(assembly, "scale:x", 1.0, duration)
		_:
			assembly.position.y = 0.75
			tween.tween_property(assembly, "position:y", 0.0, duration)


func _run_install_guide(start_y: float, end_y: float, duration: float) -> void:
	if _install_guide and _install_guide.is_running():
		_install_guide.kill()
	_install_highlight.show()
	_install_highlight.position.y = start_y
	_install_guide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_install_guide.tween_property(_install_highlight, "position:y", end_y, duration)
	_install_guide.tween_callback(_install_highlight.hide)


func _update_mechanisms(state: WellState) -> void:
	var weight := 1.0 if _low_motion else 1.0 - exp(-6.0 * _visual_delta)
	var preview_open := _stage == 7 and fmod(_stage_time, 5.0) < 2.2 and not _low_motion
	var open := state.valve_open or preview_open
	_control_line.material_override = _materials.cyan if open else _materials.cable
	_flapper.rotation.z = lerpf(_flapper.rotation.z, PI * 0.53 if open else 0.0, weight)
	_surface_master.rotation.z = lerpf(_surface_master.rotation.z, PI * 1.5 if state.master_open else 0.0, weight)
	_surface_wing.rotation.z = lerpf(_surface_wing.rotation.z, -PI * 1.5 if state.wing_open else 0.0, weight)
	_alarm.visible = state.emergency == "active"
	var secured := state.emergency == "secured"
	_safety_indicator.material_override = _materials.red if _alarm.visible else _materials.green
	_trapped_fluid.visible = secured and _stage == 9
	_alarm.light_energy = 2.6 if _low_motion else 2.0 + 1.35 * (sin(_time * 5.5) + 1.0)


func _update_cone(height: float, perforation_y: float) -> void:
	_water_cone.visible = height > 0.01 and _stage >= 4
	if not _water_cone.visible:
		return
	if absf(height - _cone_last) < 0.008 and absf(perforation_y - _water_y_last) < 0.01:
		return
	_cone_last = height
	_water_y_last = perforation_y
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 6.8
	var rise := maxf(0.0, perforation_y - CONTACT) * height
	for side in [-1.0, 1.0]:
		for segment in 22:
			var a := float(segment) / 22.0
			var b := float(segment + 1) / 22.0
			var xa: float = (BORE_HALF + a * width) * side
			var xb: float = (BORE_HALF + b * width) * side
			var ya := CONTACT + rise * exp(-8.0 * pow(a, 1.85))
			var yb := CONTACT + rise * exp(-8.0 * pow(b, 1.85))
			var low_a := Vector3(xa, CONTACT, 0.145)
			var low_b := Vector3(xb, CONTACT, 0.145)
			var high_a := Vector3(xa, ya, 0.145)
			var high_b := Vector3(xb, yb, 0.145)
			for pair in [[low_a, Vector2(a, 0)], [low_b, Vector2(b, 0)], [high_b, Vector2(b, 1)],
				[low_a, Vector2(a, 0)], [high_b, Vector2(b, 1)], [high_a, Vector2(a, 1)]]:
				tool.set_uv(pair[1])
				tool.add_vertex(pair[0])
	tool.generate_normals()
	_water_cone.mesh = tool.commit()


func _update_rocks(casing_installed: bool) -> void:
	_fractures.visible = not casing_installed and _stage == 1
	if _fractures.visible:
		for ledge in _fault_edges:
			ledge.position.x = signf(ledge.position.x) * (1.28 - 0.23 * smoothstep(0.0, 3.3, _stage_time))
	for i in _rocks.size():
		var rock: MeshInstance3D = _rocks[i]
		var show: bool = not casing_installed and _stage == 1 and i < [9, 16, 24][_quality]
		rock.visible = show
		if show:
			var progress := fmod(_time * (0.44 if not _low_motion else 0.0) + i * 0.207, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			rock.position = Vector3(side * (1.45 - progress * 1.17), -4.8 - progress * progress * 10.0, BORE_Z + 0.67 - 0.48 * progress)
			rock.rotation = Vector3(progress * 4.0, i * 0.13 + progress * 5.0, progress * 2.0)


func _update_final_scan(level: float) -> void:
	_final_scan.visible = _stage == 10 and _stage_time < 7.0 and not _low_motion
	if _final_scan.visible:
		var positions := [level, -15.39, -10.1, -5.45, 1.1]
		_final_scan.position.y = positions[mini(4, floori(_stage_time / 1.4))]
		var pulse := fmod(_stage_time, 1.4) / 1.4
		_final_scan.scale = Vector3.ONE * (1.00 + 0.10 * sin(pulse * PI))


func _update_flow(state: WellState, level: float) -> void:
	var production := state.producing and state.total_rate > 0.0
	var preview: bool = _stage in [3, 4, 5, 6] and (state.equipment.get("perforation", false) or state.direct_water)
	var oil := state.oil_rate if production else state.preview_oil_rate if preview else 0.0
	var water := state.water_rate if production else state.preview_water_rate if preview else 0.0
	_water_indicator.visible = state.direct_water and _stage == 3
	_water_indicator.position = Vector3(0.0, level, BORE_Z + 0.60)
	var oil_progress := clampf((_production_clock - 0.15) / 4.3, 0.0, 1.0) if _stage == 8 else 1.0
	if _low_motion:
		oil_progress = 1.0
	_flow_particles(_oil_particles, oil, level, production, oil_progress, 0.28)
	_flow_particles(_water_particles, water, level, production, oil_progress, 0.35)
	_sand_flow(state, level)
	_cement_flow()


func _flow_particles(particles: MultiMeshInstance3D, rate: float, level: float, surface: bool, reveal: float, speed: float) -> void:
	var flow := particles.multimesh
	var cap: float = [0.50, 0.75, 1.0][_quality]
	var count := 0 if rate <= 0.01 else clampi(roundi(14.0 + sqrt(rate) * 2.3 * cap), 12, floori(flow.instance_count * cap))
	flow.visible_instance_count = count
	for i in count:
		var phase := fmod(float(i) / count + _time * speed * (1.04 + i % 3 * 0.03), 1.0) * reveal
		var side := 1.0 if i % 2 == 0 else -1.0
		var wiggle := sin(i * 0.71 + _time * 3.2) * 0.10
		var pos := Vector3.ZERO
		if not surface or phase < 0.25:
			var p := phase * 4.0 if surface else phase
			pos = Vector3(side * lerpf(3.7, 0.13, p),
				level + sin(i * 1.54) * 0.58 * (1.0 - p) + wiggle,
				lerpf(0.24, BORE_Z + 0.28, p))
		elif phase < 0.81:
			var p := (phase - 0.25) / 0.56
			pos = Vector3(wiggle, lerpf(level, 0.88, p), BORE_Z + 0.39)
		else:
			var p := (phase - 0.81) / 0.19
			pos = Vector3(lerpf(0.0, 6.0, p), 0.88 + clampf((p - 0.92) * 8.0, 0.0, 0.67), BORE_Z + 0.22)
		flow.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))


func _sand_flow(state: WellState, level: float) -> void:
	var grain := _sand_particles.multimesh
	var count := 0
	if _stage == 5:
		count = clampi(roundi(10.0 + state.sand_risk * 0.32), 10, [15, 26, 42][_quality])
	grain.visible_instance_count = count
	var screened := bool(state.equipment.get("screen", false))
	for i in count:
		var p := fmod(float(i) / count + _time * 0.44, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var stop := 0.70 if screened else 0.10
		var jitter := sin(i * 1.5 + _time * 5.0) * 0.10
		var displacement := 0.34 * smoothstep(0.83, 1.0, p) if screened else 0.0
		var pos := Vector3(side * (lerpf(3.85, stop, p) + displacement),
			level + sin(i) * 0.63 + jitter - displacement, lerpf(0.25, BORE_Z + 0.60, p))
		grain.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))


func _cement_flow() -> void:
	var cement := _cement_particles.multimesh
	var active := _stage == 2 and _stage_time < 3.7
	cement.visible_instance_count = [16, 28, 38][_quality] if active else 0
	for i in cement.visible_instance_count:
		# Down the central casing, then back upward through the annulus.
		var p := fmod(float(i) / cement.visible_instance_count + (0.0 if _low_motion else _stage_time * 0.39), 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (0.15 if p < 0.5 else 0.99)
		var y := -28.0 * (1.0 - absf(2.0 * p - 1.0))
		cement.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, y, BORE_Z + 0.47)))


func _update_labels(depth: float) -> void:
	_last_callout_depth = depth
	if not _callouts:
		return
	for child in _callouts.get_children():
		_callouts.remove_child(child)
		child.queue_free()
	var texts: Array = LABEL_AR[_stage] if _arabic and _stage >= 0 else LABEL_EN[_stage] if _stage >= 0 else []
	if _stage < 0:
		var strata_name := "نطاق النفط" if _arabic else "OIL RESERVOIR"
		_callout(strata_name, Vector3(3.9, -20.6, 1.65), Vector3(7.8, -21.8, 1.65), G.GOLD, 0.0152)
		var water_name := "المياه التكوينية" if _arabic else "FORMATION WATER"
		_callout(water_name, Vector3(3.9, -25.0, 1.65), Vector3(7.5, -26.7, 1.65), G.CYAN, 0.0152)
		return
	var level := _interval_y(depth)
	var pixel := 0.0078
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var endpoint_a := Vector3.ZERO
	var endpoint_b := Vector3.ZERO
	match _stage:
		0:
			pixel = 0.0107
			a = Vector3(-6.2, -17.2, 1.98)
			b = Vector3(6.6, -25.7, 1.98)
			endpoint_a = Vector3(-3.1, -20.3, 1.7)
			endpoint_b = Vector3(3.2, CONTACT, 1.7)
		1:
			a = Vector3(-3.95, -5.8, 2.03)
			b = Vector3(3.55, -9.8, 2.03)
			endpoint_a = Vector3(-1.1, -8.4, 1.75)
			endpoint_b = Vector3(1.32, -8.4, 1.75)
		2:
			a = Vector3(-4.15, -9.0, 2.03)
			b = Vector3(3.8, -14.8, 2.03)
			endpoint_a = Vector3(-0.68, -10.8, 1.75)
			endpoint_b = Vector3(1.07, -13.5, 1.75)
		3:
			a = Vector3(-3.45, level + 1.65, 2.03)
			b = Vector3(3.6, CONTACT - 0.70, 2.03)
			endpoint_a = Vector3(-2.7, level + 0.42, 1.75)
			endpoint_b = Vector3(1.8, CONTACT, 1.75)
		4:
			a = Vector3(-3.7, level + 0.85, 2.03)
			b = Vector3(3.6, CONTACT - 1.17, 2.03)
			endpoint_a = Vector3(-1.56, level - 1.37, 1.75)
			endpoint_b = Vector3(1.81, CONTACT, 1.75)
		5:
			a = Vector3(-3.4, level + 1.32, 2.03)
			b = Vector3(3.1, level - 1.65, 2.03)
			endpoint_a = Vector3(-0.82, level + 0.37, 1.75)
			endpoint_b = Vector3(0.57, level - 0.52, 1.75)
		6:
			a = Vector3(-3.8, -12.1, 2.03)
			b = Vector3(3.3, -16.85, 2.03)
			endpoint_a = Vector3(-0.35, -13.5, 1.75)
			endpoint_b = Vector3(0.76, -15.42, 1.75)
		7:
			a = Vector3(-3.5, -3.45, 2.03)
			b = Vector3(3.4, -6.53, 2.03)
			endpoint_a = Vector3(0.54, -4.15, 1.75)
			endpoint_b = Vector3(0.18, -5.49, 1.75)
		8, 9:
			pixel = 0.0084
			a = Vector3(-2.95, 2.63, 2.03)
			b = Vector3(6.45, 3.04, 2.03)
			endpoint_a = Vector3(0.12, 1.48, 1.90)
			endpoint_b = Vector3(6.6, 1.8, 1.75)
		10:
			pixel = 0.0153
			a = Vector3(-6.4, -9.5, 2.03)
			b = Vector3(6.6, -24.0, 2.03)
			endpoint_a = Vector3(-0.75, -12.1, 1.75)
			endpoint_b = Vector3(3.4, -22.5, 1.75)
	var first_color := G.RED if _stage == 9 and _alarm.visible else G.CYAN
	_callout(texts[0], endpoint_a, a, first_color, pixel)
	_callout(texts[1], endpoint_b, b, G.CYAN if _stage in [0, 3, 4] else G.GOLD, pixel)


func _callout(value: String, pointer: Vector3, text_position: Vector3, color: Color, pixel: float) -> void:
	var matte := G.material(color, 0.0, 0.42)
	var label: Label3D = G.label(_callouts, value, text_position, Color("#f5fbfb"), pixel)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.text_direction = TextServer.DIRECTION_RTL if _arabic else TextServer.DIRECTION_LTR
	# The pill gives the small technical annotation consistent contrast across all strata.
	var caption_font: Font = ThemeDB.fallback_font
	var text_width := caption_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * pixel
	var text_height := caption_font.get_height(label.font_size) * pixel
	var plate := QuadMesh.new()
	plate.size = Vector2(text_width + 0.30, text_height + 0.11)
	var back := G.material(Color(0.023, 0.069, 0.078, 0.96))
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back.no_depth_test = true
	back.render_priority = -2
	var panel_center := text_position + Vector3(0.0, text_height * 0.52, -0.02)
	var panel := G.mesh(_callouts, plate, back, panel_center)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var elbow := Vector3(lerpf(pointer.x, text_position.x, 0.56), text_position.y - 0.055, text_position.z)
	G.line(_callouts, pointer, elbow, 0.022, matte)
	G.line(_callouts, elbow, text_position + Vector3(0.58 * signf(text_position.x - pointer.x), -0.055, 0), 0.021, matte)
	G.sphere(_callouts, pointer, 0.062, matte, 8)
