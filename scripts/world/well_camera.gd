class_name WellCamera
extends Camera3D
## Orthographic camera director. Every focus is placed in the same well.
const FOCUS := [
	Vector4(0.3, -0.2, 0.0, 16.5), # Surface View
	Vector4(0.0, -8.6, 0.7, 16.0), # Wellbore Cross-Section
	Vector4(0.0, -12.4, 0.6, 19.0), # Casing and Cement
	Vector4(0.0, -21.2, 0.8, 13.2), # Perforation Close-Up
	Vector4(0.0, -22.7, 0.8, 14.6), # Water Coning
	Vector4(0.0, -20.8, 0.8, 12.5), # Sand Screen Close-Up
	Vector4(0.0, -16.0, 0.6, 14.8), # Packer Inspection
	Vector4(0.0, -5.4, 0.6, 13.4), # Safety Valve Internal View
	Vector4(0.6, -14.0, 0.5, 38.5), # First Oil Cinematic View
	Vector4(1.2, -0.5, 0.4, 17.0), # Emergency Response
	Vector4(-0.7, -12.9, 0.0, 37.5), # Full Well View
]
const MENU_FOCUS := Vector4(-9.9, -12.9, -0.3, 39.6)
const RESERVOIR_FOCUS := Vector4(0.0, -19.0, 0.5, 25.0)

var stage := -1
var reduced := false
var manual := false
var _target := Vector3.ZERO
var _base_size := 37.0
var _focus := Vector3.ZERO
var _pan_offset := Vector3.ZERO
var _zoom_factor := 1.0
var _yaw := 0.0
var _pitch := 0.0
var _screen_yaw := 0.0
var _screen_pitch := 0.0
var _clock := 0.0
var _initialized := false
var _arabic := false


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	near = 0.4
	far = 130.0
	current = true
	show_stage(-1)
	_apply(1.0)


func show_stage(index: int, motion_reduced: bool = false) -> void:
	stage = clampi(index, -1, FOCUS.size() - 1)
	reduced = motion_reduced
	_clock = 0.0
	_pan_offset = Vector3.ZERO
	_zoom_factor = 1.0
	_yaw = 0.0
	_pitch = 0.0
	var frame: Vector4 = _menu_frame() if stage < 0 else FOCUS[stage]
	if stage == 0 and reduced:
		frame = RESERVOIR_FOCUS
	_select(frame)
	if reduced or not _initialized:
		_apply(1.0)
	_initialized = true


func set_arabic(value: bool) -> void:
	_arabic = value
	if stage < 0:
		_select(_menu_frame())


func follow_first_oil(production_clock: float) -> void:
	if stage == 8 and production_clock > 4.15:
		_select(Vector4(1.0, -1.2, 0.5, 16.5))


func _menu_frame() -> Vector4:
	var frame := MENU_FOCUS
	if _arabic:
		frame.x = -frame.x + 0.5
	return frame


func set_reduced_motion(value: bool) -> void:
	reduced = value
	if reduced:
		_apply(1.0)


func orbit(delta: Vector2) -> void:
	if manual:
		_yaw = clampf(_yaw - delta.x * 0.004, -0.28, 0.30)
		_pitch = clampf(_pitch + delta.y * 0.004, -0.12, 0.24)


func pan(delta: Vector2) -> void:
	if manual:
		_pan_offset.x = clampf(_pan_offset.x - delta.x * _base_size / 1050.0, -3.5, 3.5)
		_pan_offset.y = clampf(_pan_offset.y + delta.y * _base_size / 1050.0, -3.0, 3.0)


func zoom(amount: float) -> void:
	if manual:
		_zoom_factor = clampf(_zoom_factor * pow(0.90, amount), 0.64, 1.55)


func _select(frame: Vector4) -> void:
	_target = Vector3(frame.x, frame.y, frame.z)
	_base_size = frame.w


func _process(delta: float) -> void:
	_clock += delta
	if stage == 0 and _clock > 1.2:
		_select(RESERVOIR_FOCUS)
	_apply(1.0 if reduced else 1.0 - exp(-4.4 * delta))


func _apply(weight: float) -> void:
	_focus = _focus.lerp(_target + _pan_offset, weight)
	size = lerpf(size, _base_size * _zoom_factor, weight)
	var staged_yaw := 0.22
	var staged_pitch := 0.14
	if stage < 0:
		staged_yaw = 0.26 + (0.048 * sin(_clock * 0.28) if not reduced else 0.0)
		staged_pitch = 0.20
	elif stage in [0, 8, 9] and _target.y > -4.0:
		staged_yaw = 0.22
		staged_pitch = 0.32
	elif stage in [1, 2, 3, 4, 5, 6, 7]:
		staged_yaw = 0.085
		staged_pitch = 0.075
	_screen_yaw = lerpf(_screen_yaw, staged_yaw + _yaw, weight)
	_screen_pitch = lerpf(_screen_pitch, staged_pitch + _pitch, weight)
	var direction := Vector3(sin(_screen_yaw), _screen_pitch, cos(_screen_yaw)).normalized()
	var shake := Vector3.ZERO
	if stage == 1 and not reduced and _clock < 3.8:
		shake = Vector3(sin(_clock * 35.0), cos(_clock * 29.0) * 0.7, 0.0) * 0.06 * (1.0 - _clock / 3.8)
	position = _focus + direction * 43.0 + shake
	look_at(_focus + shake * 0.78)
