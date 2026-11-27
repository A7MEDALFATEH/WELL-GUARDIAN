class_name WellGeometry
extends RefCounted
## Primitive builders shared by the playable cutaway and the equipment viewer.

const STEEL := Color("#a9c3ca")
const STEEL_DARK := Color("#456273")
const CYAN := Color("#5ce4e4")
const GOLD := Color("#ffbd56")
const COPPER := Color("#b88653")
const GREEN := Color("#45c7a2")
const RED := Color("#ff5d61")
const WATER := Color("#319bde")
const CEMENT := Color("#b4b9a7")
const BACKGROUND := Color("#09171d")


static func material(color: Color, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metal
	result.roughness = 0.44 if metal > 0.0 else 0.76
	if glow > 0.0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = glow
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return result


static func mesh(parent: Node3D, shape: Mesh, surface: Material, center: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = surface
	item.position = center
	parent.add_child(item)
	return item


static func box(parent: Node3D, center: Vector3, size: Vector3, surface: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, surface, center)


static func sphere(parent: Node3D, center: Vector3, radius: float, surface: Material, sides: int = 12) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = sides
	shape.rings = maxi(3, sides / 2)
	return mesh(parent, shape, surface, center)


static func cylinder(parent: Node3D, center: Vector3, height: float, radius: float, surface: Material, sides: int = 20) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = sides
	return mesh(parent, shape, surface, center)


static func line(parent: Node3D, a: Vector3, b: Vector3, radius: float, surface: Material, sides: int = 10) -> MeshInstance3D:
	var vector := b - a
	var item := cylinder(parent, (a + b) * 0.5, vector.length(), radius, surface, sides)
	item.quaternion = Quaternion(Vector3.UP, vector.normalized())
	return item


static func tube(parent: Node3D, center: Vector3, height: float, outer: float, inner: float, surface: Material, cut: bool = true) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := PI * 0.46 if cut else 0.0
	var sweep := TAU - PI * 0.84 if cut else TAU
	var segments := 28
	for segment in segments:
		var a := start + sweep * float(segment) / segments
		var b := start + sweep * float(segment + 1) / segments
		var p := Vector3(sin(a), 0.0, cos(a))
		var q := Vector3(sin(b), 0.0, cos(b))
		var high := Vector3.UP * height * 0.5
		var low := -high
		# Outside, inside, and the two annular end faces.
		quad(tool, p * outer + low, q * outer + low, q * outer + high, p * outer + high)
		quad(tool, q * inner + low, p * inner + low, p * inner + high, q * inner + high)
		quad(tool, p * outer + high, q * outer + high, q * inner + high, p * inner + high)
		quad(tool, q * outer + low, p * outer + low, p * inner + low, q * inner + low)
	if cut:
		for angle in [start, start + sweep]:
			var p := Vector3(sin(angle), 0.0, cos(angle))
			quad(tool, p * inner - Vector3.UP * height * 0.5,
				p * outer - Vector3.UP * height * 0.5,
				p * outer + Vector3.UP * height * 0.5,
				p * inner + Vector3.UP * height * 0.5)
	tool.generate_normals()
	# The section faces are intentionally double sided for inspection from both sides.
	if surface is StandardMaterial3D:
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mesh(parent, tool.commit(), surface, center)


static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		tool.add_vertex(point)


static func label(parent: Node3D, value: String, center: Vector3, color: Color, pixel_size: float = 0.025) -> Label3D:
	var item := Label3D.new()
	item.text = value
	item.position = center
	item.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	item.no_depth_test = true
	item.shaded = false
	item.font_size = 41
	item.outline_size = 4
	item.modulate = color
	item.outline_modulate = Color("#101923")
	item.pixel_size = pixel_size
	parent.add_child(item)
	return item


static func lights(parent: Node3D, inspector: bool = false) -> DirectionalLight3D:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0a1d24") if inspector else BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9ecbe8")
	environment.ambient_light_energy = 0.50 if inspector else 0.55
	world.environment = environment
	parent.add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, -33, -8)
	key.light_color = Color("#fff0db")
	key.light_energy = 1.08 if inspector else 0.85
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 76.0
	parent.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-13, 38, 16)
	fill.light_color = Color("#88d6ff")
	fill.light_energy = 0.80 if inspector else 0.66
	parent.add_child(fill)
	return key
