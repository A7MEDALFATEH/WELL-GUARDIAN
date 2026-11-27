class_name CharacterGuide
extends Control

enum Pose { FLOAT, POINT, FEAR, SURPRISE, STRUGGLE, CONFUSED, RELIEF, EXCITED, PANIC, CELEBRATE }

const INK := Color("#090e14")
const RIM := Color("#c28742")
const GOLD := Color("#f3c576")
const GLOVE := Color("#f7dca0")
const EYE := Color("#fff7dd")

var _stage := 0
var _time := 0.0
var _reaction_time := 0.0
var _reaction_good := false
var _talking := false
var _reduced := false
var _squash := Vector2.ONE
var _mood := 0.65
var _arm_motion := 0.0
var _cone := 0.0
var _direct_water := false
var _sand := 0.0
var _screened := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_stage(index: int) -> void:
	_stage = index
	_reaction_time = 0.0
	queue_redraw()


func react(correct: bool) -> void:
	_reaction_good = correct
	_reaction_time = 1.6


func set_reduced(value: bool) -> void:
	_reduced = value


func set_talking(value: bool) -> void:
	_talking = value


func update_conditions(cone_height: float, direct_water: bool, sand_risk: float, screened: bool) -> void:
	_cone = clampf(cone_height, 0.0, 1.0)
	_direct_water = direct_water
	_sand = clampf(sand_risk / 100.0, 0.0, 1.0)
	_screened = screened


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fmod(_time + delta, 960.0)
	_reaction_time = maxf(0.0, _reaction_time - delta)
	var pose := _pose()
	var squash := Vector2.ONE
	if not _reduced:
		var breath := sin(_time * 3.0) * 0.022
		squash = Vector2(1.0 - breath, 1.0 + breath)
		if pose == Pose.CELEBRATE or pose == Pose.EXCITED:
			var bounce := sin(_time * 8.5) * 0.06
			squash += Vector2(bounce, -bounce)
		elif pose == Pose.PANIC or pose == Pose.STRUGGLE:
			squash.x += sin(_time * 11.0) * 0.04
	var expression := 0.7
	var arm := 0.0
	match pose:
		Pose.POINT:
			arm = 0.75
		Pose.FEAR, Pose.PANIC:
			expression = -0.7
			arm = 0.8
		Pose.STRUGGLE:
			expression = -0.42
			arm = 0.5
		Pose.CONFUSED:
			expression = -0.2
			arm = 0.25
		Pose.RELIEF:
			expression = 1.0
		Pose.SURPRISE, Pose.EXCITED, Pose.CELEBRATE:
			expression = 1.0
			arm = 1.0
	var weight := 1.0 - exp(-delta * 11.0)
	_squash = _squash.lerp(squash, weight)
	_mood = lerpf(_mood, expression, weight)
	_arm_motion = lerpf(_arm_motion, arm, weight)
	queue_redraw()


func _pose() -> Pose:
	if _reaction_time > 0.0:
		if _reaction_good:
			return Pose.RELIEF if _stage in [5, 9] else Pose.CELEBRATE
		return Pose.SURPRISE if _stage == 3 and _direct_water else Pose.CONFUSED
	match _stage:
		0: return Pose.FLOAT
		1: return Pose.FEAR
		2, 3, 7: return Pose.POINT
		4: return Pose.STRUGGLE
		5: return Pose.CONFUSED
		6: return Pose.RELIEF
		8: return Pose.EXCITED
		9: return Pose.PANIC
		10: return Pose.CELEBRATE
		_: return Pose.FLOAT


func _draw() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var s := minf(minf(size.x / 184.0, size.y / 162.0), 2.0)
	var origin := size * 0.5 + Vector2(0.0, 7.0) * s
	var pose := _pose()
	var bounce := 0.0
	var tilt := 0.0
	var drift := 0.0
	if not _reduced:
		bounce = sin(_time * 2.65) * 3.0
		match pose:
			Pose.EXCITED, Pose.CELEBRATE:
				bounce -= absf(sin(_time * 4.5)) * 12.0
				tilt = sin(_time * 5.0) * 0.07
			Pose.FEAR, Pose.PANIC, Pose.STRUGGLE:
				tilt = sin(_time * 8.0) * 0.08
				drift = sin(_time * 5.0) * 4.0
			_:
				tilt = sin(_time * 2.0) * 0.028

	draw_set_transform(origin + Vector2(0.0, 55.0) * s, 0.0, Vector2(s, s * 0.25))
	draw_circle(Vector2.ZERO, 47.0, Color(0.02, 0.05, 0.07, 0.25), true, -1.0, true)
	draw_arc(Vector2.ZERO, 49.0, PI * 0.18, PI * 0.92, 34, Color(0.99, 0.71, 0.33, 0.32), 1.4, true)

	if (_stage == 3 and _direct_water) or _stage == 4 or _stage == 10:
		var aqua_bob := 0.0 if _reduced else sin(_time * (4.0 + _cone * 4.0)) * (4.0 + _cone * 5.0)
		var lift := -16.0 * _cone if _stage == 4 else 0.0
		draw_set_transform(origin + Vector2(65.0, 21.0 + aqua_bob + lift) * s, 0.20, Vector2.ONE * 0.47 * s)
		_draw_aqua()
	if _stage == 5 or _stage == 10:
		var sandy_bob := 0.0 if _reduced else sin(_time * (4.0 + _sand * 4.0)) * (2.5 + _sand * 5.0)
		draw_set_transform(origin + Vector2(-63.0, 27.0 + sandy_bob) * s, -0.12, Vector2.ONE * 0.55 * s)
		_draw_sandy()

	draw_set_transform(origin + Vector2(drift, bounce) * s, tilt, _squash * s)
	_draw_oily(pose)
	if pose == Pose.CELEBRATE or pose == Pose.EXCITED:
		_spark(Vector2(-63.0, -31.0), 7.0)
		_spark(Vector2(62.0, -46.0), 10.0)
		_spark(Vector2(56.0, 1.0), 5.0)
	elif pose == Pose.FEAR or pose == Pose.PANIC:
		draw_line(Vector2(56.0, -38.0), Vector2(62.0, -48.0), GOLD, 3.0, true)
		draw_line(Vector2(64.0, -34.0), Vector2(74.0, -36.0), GOLD, 3.0, true)

	draw_set_transform(Vector2.ZERO)


func _draw_oily(pose: Pose) -> void:
	var left := Vector2(-50.0, 10.0 - _arm_motion * 22.0)
	var right := Vector2(54.0, 9.0 - _arm_motion * 27.0)
	if not _reduced:
		var gesture := sin(_time * 7.0) * (2.0 + _arm_motion * 4.0)
		left.y += gesture
		right.y -= gesture
	if pose == Pose.POINT:
		right += Vector2(9.0, -1.0)
	if pose == Pose.CONFUSED:
		left.y += 6.0
	_arm(Vector2(-28.0, 16.0), Vector2(-43.0, 25.0), left, false)
	_arm(Vector2(31.0, 16.0), Vector2(43.0, 27.0), right, pose == Pose.POINT)

	var shape := _drop()
	_fill(shape, INK, 1.10, Vector2(0.0, 2.0))
	_fill(shape, RIM, 1.045)
	_fill(shape, Color("#251d1c"), 1.0)
	_fill(shape, Color("#151720"), 0.955, Vector2(-0.6, -1.5))
	_fill(shape, Color("#232632"), 0.84, Vector2(-4.0, -6.0))
	_fill(shape, Color("#292c38"), 0.69, Vector2(-6.4, -9.4))

	var glint := _curve_points([
		Vector2(1, -49), Vector2(-2, -33), Vector2(-23, -18), Vector2(-27, -4),
		Vector2(-30, -20), Vector2(-10, -36), Vector2(1, -49)
	])
	draw_colored_polygon(glint, GOLD)
	draw_circle(Vector2(-28.0, 2.0), 2.3, Color("#d5954b"), true, -1.0, true)
	var rim_glint := _curve_points([
		Vector2(37, 10), Vector2(38, 28), Vector2(17, 41), Vector2(-3, 42),
		Vector2(18, 38), Vector2(35, 25), Vector2(37, 10)
	])
	draw_colored_polygon(rim_glint, Color("#865827"))
	draw_arc(Vector2(20.0, 21.0), 21.0, 0.52, 1.31, 16, Color("#e4a353"), 1.2, true)

	var blink := 1.0
	if not _reduced:
		var phase := fmod(_time + 0.45, 3.72)
		if phase < 0.23:
			blink = 1.0 - 0.94 * sin(phase / 0.23 * PI)
	_eye(Vector2(-11.7, 3.0), 12.7, 14.5, blink, pose, -1.0)
	_eye(Vector2(14.8, 3.0), 11.5, 14.0, blink, pose, 1.0)
	draw_circle(Vector2(-24.0, 17.0), 4.2, Color(0.91, 0.49, 0.25, 0.18), true, -1.0, true)
	draw_circle(Vector2(27.0, 16.0), 3.5, Color(0.91, 0.49, 0.25, 0.22), true, -1.0, true)
	_mouth(pose)


func _eye(center: Vector2, width: float, height: float, blink: float, pose: Pose, side: float) -> void:
	var anxious := (1.0 - _mood) * 0.5
	var brow_y := center.y - height - 5.5 - anxious * 4.0
	var brow := _curve_points([
		Vector2(center.x - width * 0.7, brow_y + 2.2 + side * anxious * 1.8),
		Vector2(center.x - width * 0.15, brow_y - 3.2),
		Vector2(center.x + width * 0.2, brow_y - 3.2),
		Vector2(center.x + width * 0.68, brow_y + 1.9 - side * anxious * 2.6)
	])
	draw_polyline(brow, Color("#e7ac61"), 2.8, true)
	if blink < 0.22:
		draw_line(center - Vector2(width * 0.82, -1.0), center + Vector2(width * 0.82, 1.0), GOLD, 2.1, true)
		return
	_ellipse(center, Vector2(width + 1.65, (height + 1.5) * blink), INK)
	_ellipse(center, Vector2(width, height * blink), Color("#d9c8a7"))
	_ellipse(center - Vector2(0.45, 1.2 * blink), Vector2(width * 0.91, height * blink * 0.88), EYE)
	var pupil_x := 1.0
	if pose == Pose.POINT:
		pupil_x = 4.1
	elif pose == Pose.PANIC or pose == Pose.FEAR:
		pupil_x = -2.0
	var pupil := center + Vector2(pupil_x, 1.0 * blink)
	_ellipse(pupil, Vector2(width * 0.52, height * blink * 0.57), Color("#534734"))
	_ellipse(pupil + Vector2(0.5, 0.35), Vector2(width * 0.41, height * blink * 0.46), INK)
	draw_circle(pupil + Vector2(-1.3, -2.8 * blink), 2.25 * blink, Color.WHITE, true, -1.0, true)
	draw_circle(pupil + Vector2(2.7, 2.2 * blink), 0.8 * blink, Color("#f3cf83"), true, -1.0, true)


func _mouth(pose: Pose) -> void:
	var mouth_open := _talking and (_reduced or sin(_time * 19.0) > -0.48)
	if mouth_open or pose == Pose.FEAR or pose == Pose.PANIC:
		var h := 5.5
		if mouth_open and not _reduced:
			h += maxf(0.0, sin(_time * 24.0)) * 4.0
		var width := 10.6 if _mood > 0.0 else 6.9
		_ellipse(Vector2(2.0, 27.0), Vector2(width + 1.5, h + 1.3), Color("#79503a"))
		_ellipse(Vector2(2.0, 27.0), Vector2(width, h), INK)
		_ellipse(Vector2(2.8, 29.0 + h * 0.25), Vector2(width * 0.48, h * 0.23), Color("#d88774"))
		_ellipse(Vector2(2.0, 25.0 - h * 0.28), Vector2(width * 0.62, h * 0.2), EYE)
		return
	var direction := clampf(_mood, -1.0, 1.0)
	var smile := _curve_points([
		Vector2(-9.0, 24.0),
		Vector2(-3.0, 24.0 + direction * 12.0),
		Vector2(7.0, 24.0 + direction * 10.0),
		Vector2(13.0, 22.0)
	])
	draw_polyline(smile, Color("#edaf62"), 2.65, true)


func _arm(start: Vector2, elbow: Vector2, palm: Vector2, point: bool) -> void:
	var points := _curve_points([start, elbow, elbow.lerp(palm, 0.35), palm], 9)
	draw_polyline(points, INK, 9.5, true)
	draw_polyline(points, Color("#996637"), 5.2, true)
	draw_circle(palm, 9.0, INK, true, -1.0, true)
	draw_circle(palm, 7.0, GOLD, true, -1.0, true)
	draw_circle(palm + Vector2(-1.0, -1.5), 5.1, GLOVE, true, -1.0, true)
	if point:
		var tip := palm + Vector2(12.0, -6.0)
		draw_line(palm, tip, INK, 7.5, true)
		draw_line(palm, tip, GLOVE, 4.5, true)
		draw_circle(tip, 2.25, GLOVE, true, -1.0, true)
	else:
		draw_circle(palm + Vector2(3.5, -4.0), 3.6, GLOVE, true, -1.0, true)


func _draw_aqua() -> void:
	var shape := _drop()
	_fill(shape, Color("#0b293d"), 1.03)
	_fill(shape, Color("#6be1e8"), 0.96)
	_fill(shape, Color("#1878b3"), 0.88, Vector2(1, 2))
	_fill(shape, Color("#38c3dd"), 0.71, Vector2(-3, -6))
	_ellipse(Vector2(-13, -14), Vector2(4, 12), Color("#aaf3ed"))
	_side_face(Color("#fff9ef"), Color("#0c334b"))


func _draw_sandy() -> void:
	var shape := PackedVector2Array([
		Vector2(-33, -12), Vector2(-22, -29), Vector2(2, -35), Vector2(25, -24),
		Vector2(35, -5), Vector2(31, 17), Vector2(12, 30), Vector2(-15, 26), Vector2(-31, 15)
	])
	_fill(shape, Color("#442e23"), 1.13, Vector2(0, 2))
	_fill(shape, Color("#dba55e"), 1.0)
	_fill(shape, Color("#f1cc82"), 0.74, Vector2(-3, -5))
	draw_colored_polygon(PackedVector2Array([Vector2(17, -22), Vector2(35, -5),
		Vector2(31, 17), Vector2(12, 30), Vector2(15, 12)]), Color("#ba773d"))
	for i in 14:
		var a := float(i) * 2.399
		var r := fmod(float(i) * 13.0, 25.0) + 4.0
		var position_on_grain := Vector2(cos(a), sin(a)) * r + Vector2(-2.0, -2.0)
		draw_circle(position_on_grain, 1.2 + fmod(float(i) * 0.3, 1.7), Color("#b78854"))
	_side_face(Color("#fff3d4"), Color("#39291f"), _screened and _stage == 5)


func _side_face(white: Color, dark: Color, frown: bool = false) -> void:
	for x: float in [-8.0, 10.0]:
		_ellipse(Vector2(x, 1.0), Vector2(6.8, 7.8), white)
		_ellipse(Vector2(x - 1.0, 2.3), Vector2(3.8, 4.8), dark)
		draw_circle(Vector2(x - 2.3, 0.7), 1.3, Color.WHITE, true, -1.0, true)
	if frown:
		draw_arc(Vector2(0, 19), 6.0, PI + 0.21, TAU - 0.21, 12, dark, 3.2, true)
	else:
		draw_arc(Vector2(0, 13), 6.0, 0.21, PI - 0.21, 12, dark, 3.2, true)


func _drop() -> PackedVector2Array:
	return _curve_points([
		Vector2(5, -57), Vector2(14, -32), Vector2(40, -19), Vector2(41, 9),
		Vector2(43, 29), Vector2(26, 44), Vector2(0, 45),
		Vector2(-31, 46), Vector2(-43, 28), Vector2(-40, 7),
		Vector2(-38, -17), Vector2(-9, -35), Vector2(5, -57)
	])


func _curve_points(controls: Array[Vector2], detail: int = 12) -> PackedVector2Array:
	var result := PackedVector2Array([controls[0]])
	for section in range(0, controls.size() - 1, 3):
		var a := controls[section]
		var b := controls[section + 1]
		var c := controls[section + 2]
		var d := controls[section + 3]
		for step in range(1, detail + 1):
			result.append(a.bezier_interpolate(b, c, d, float(step) / float(detail)))
	# Closed curve input starts and ends at the same point. Canvas triangulation
	# expects each outer vertex once.
	if result[0].is_equal_approx(result[-1]):
		result.remove_at(result.size() - 1)
	return result


func _fill(points: PackedVector2Array, color: Color, factor: float, offset: Vector2 = Vector2.ZERO) -> void:
	var vertices := PackedVector2Array()
	vertices.resize(points.size())
	for i in points.size():
		vertices[i] = points[i] * factor + offset
	draw_colored_polygon(vertices, color)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		points.append(center + Vector2(cos(a), sin(a)) * radii)
	draw_colored_polygon(points, color)


func _spark(at: Vector2, radius: float) -> void:
	var glow := 0.65 if _reduced else 0.55 + sin(_time * 5.0 + at.x) * 0.23
	var points := PackedVector2Array([
		at + Vector2(0, -radius), at + Vector2(radius * 0.21, -radius * 0.21),
		at + Vector2(radius, 0), at + Vector2(radius * 0.21, radius * 0.21),
		at + Vector2(0, radius), at + Vector2(-radius * 0.21, radius * 0.21),
		at + Vector2(-radius, 0), at + Vector2(-radius * 0.21, -radius * 0.21)
	])
	draw_colored_polygon(points, Color(GOLD, glow))
