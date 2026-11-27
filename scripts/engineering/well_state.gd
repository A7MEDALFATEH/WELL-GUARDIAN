extends RefCounted
class_name WellState
## One well and one completion plan per session. Preview flow and live surface flow
## share an inflow estimate, but have separate output fields and integration rules.

signal stage_started(stage_index: int)
signal decision_made(stage_index: int, choice_index: int, success: bool, error_code: String)
signal achievement_unlocked(id: String)

const CONTACT_DEPTH := 70.0
const OIL_WINDOW_TOP := 22.0
const OIL_WINDOW_BOTTOM := 58.0
const TIME_SCALE := 120.0
const SECONDS_PER_DAY := 86400.0
const SSSV_OPEN_PRESSURE := 1550.0
const CONTROL_PRESSURE_NORMAL := 3000.0
const REQUIRED_EQUIPMENT := [
	"casing", "cement", "perforation", "screen", "gravel", "tubing", "packer", "sssv", "tree"
]
const INSTALL_COST_KUSD := {
	"casing": 180.0, "cement": 70.0, "perforation": 45.0, "screen": 78.0,
	"gravel": 64.0, "tubing": 105.0, "packer": 47.0, "sssv": 55.0, "tree": 86.0
}
const BASE_INSTALL_COST_KUSD := 730.0
const CORRECT_CHOICES := [0, 1, 0, 0, 0, 1, 1, 0, 0, 2]
const OPTION_COUNTS := [1, 3, 1, 1, 3, 3, 3, 3, 1, 3]

var mode: String = "exhibition"
var stage: int = 0
var equipment: Dictionary = {}
var interval: float = 40.0
var perforation_depth: float = -1.0
var reservoir_pressure: float = 3400.0
var drawdown: float = 600.0
var pwf: float = 2800.0
var contact_distance: float = 35.0
var permeability: float = 180.0
var productivity_index: float = 0.74
var gravel_condition: float = 1.0
var cone_height: float = 0.0
var direct_water: bool = false
var has_breakthrough: bool = false
var sand_risk: float = 0.0
var sand_plugging: float = 0.0
var pressure_loss: float = 0.0
var preview_oil_rate: float = 0.0
var preview_water_rate: float = 0.0
var preview_water_cut: float = 0.0
var oil_rate: float = 0.0
var water_rate: float = 0.0
var total_rate: float = 0.0
var water_cut: float = 0.0
var elapsed: float = 0.0
var cumulative_oil: float = 0.0
var annulus_sealed: bool = false
var valve_open: bool = false
var master_open: bool = false
var wing_open: bool = false
var control_pressure: float = 0.0
var producing: bool = false
var emergency: String = "clear"
var integrity: float = 35.0
var efficiency: float = 0.0
var safety: float = 50.0
var cost: float = 0.0
var mistakes: int = 0
var retries: int = 0
var achievements: Array[String] = []
var history: Array[Dictionary] = []
var decision_attempted: bool = false
var stage_completed: bool = false
var last_error: String = ""

var _cone_extent: float = 0.0
var _integrity_penalty: float = 0.0
var _safety_penalty: float = 0.0
var _rework_cost: float = 0.0
var _barriers_verified: bool = false


func _init() -> void:
	reset()


func reset(next_mode: String = "exhibition") -> void:
	mode = "engineering" if next_mode == "engineering" else "exhibition"
	stage = 0
	equipment.clear()
	for part: String in REQUIRED_EQUIPMENT:
		equipment[part] = false
	interval = 40.0
	perforation_depth = -1.0
	reservoir_pressure = 3400.0
	drawdown = 600.0
	contact_distance = 35.0
	permeability = 180.0
	gravel_condition = 1.0
	cone_height = 0.0
	_cone_extent = 0.0
	direct_water = false
	has_breakthrough = false
	sand_risk = 0.0
	sand_plugging = 0.0
	elapsed = 0.0
	cumulative_oil = 0.0
	annulus_sealed = false
	master_open = false
	wing_open = false
	control_pressure = 0.0
	producing = false
	emergency = "clear"
	_integrity_penalty = 0.0
	_safety_penalty = 0.0
	_rework_cost = 0.0
	_barriers_verified = false
	efficiency = 0.0
	mistakes = 0
	retries = 0
	achievements.clear()
	history.clear()
	decision_attempted = false
	stage_completed = false
	last_error = ""
	tick(0.0)
	stage_started.emit(stage)


func begin_stage(index: int) -> bool:
	if index == stage:
		return true
	if index != stage + 1 or index > CORRECT_CHOICES.size() or not stage_completed:
		return false

	stage = index
	stage_completed = false
	decision_attempted = false
	last_error = ""
	match stage:
		4:
			drawdown = maxf(drawdown, 1150.0)
		7:
			_install("sssv")
			_install("tree")
		9:
			emergency = "active"
		10:
			if rank() == 3:
				_award("master")
	tick(0.0)
	stage_started.emit(stage)
	return true


func choose(index: int, choice_index: int) -> bool:
	if index != stage or index < 0 or index >= CORRECT_CHOICES.size() or stage_completed:
		return false
	if choice_index < 0 or choice_index >= OPTION_COUNTS[index]:
		return false
	if decision_attempted:
		retries += 1
	decision_attempted = true

	last_error = "incorrect_choice" if choice_index != CORRECT_CHOICES[index] else ""
	if last_error.is_empty():
		last_error = _apply_correct_choice(index)
	else:
		_apply_incorrect_choice(index, choice_index)

	stage_completed = last_error.is_empty()
	if not stage_completed:
		mistakes += 1
	var entry := {
		"stage": index, "choice": choice_index, "success": stage_completed, "code": last_error
	}
	history.append(entry)
	tick(0.0)
	decision_made.emit(index, choice_index, stage_completed, last_error)
	return stage_completed


func tick(real_delta: float) -> void:
	var dt := maxf(0.0, real_delta)
	reservoir_pressure = clampf(reservoir_pressure, 1800.0, 4500.0)
	drawdown = clampf(drawdown, 100.0, minf(2000.0, reservoir_pressure))
	pwf = reservoir_pressure - drawdown
	interval = clampf(interval, 0.0, 100.0)
	contact_distance = clampf(contact_distance, 12.0, 60.0)
	permeability = clampf(permeability, 60.0, 420.0)
	gravel_condition = clampf(gravel_condition, 0.35, 1.0)
	productivity_index = 0.74 * permeability / 180.0
	annulus_sealed = equipment["tubing"] and equipment["packer"]
	valve_open = equipment["sssv"] and control_pressure >= SSSV_OPEN_PRESSURE

	var flow_available := producing and production_path_open()
	var measurable_inflow: bool = (equipment["perforation"] or direct_water) and (stage < 8 or flow_available)
	_update_formation(dt, measurable_inflow)
	var inflow := productivity_index * maxf(0.0, drawdown - pressure_loss) if measurable_inflow else 0.0
	var water_fraction := _water_fraction()
	var inflow_water := inflow * water_fraction
	var inflow_oil := inflow - inflow_water

	var preview := stage >= 3 and stage < 8
	preview_oil_rate = inflow_oil if preview else 0.0
	preview_water_rate = inflow_water if preview else 0.0
	preview_water_cut = _water_cut(preview_oil_rate, preview_water_rate)
	oil_rate = inflow_oil if flow_available else 0.0
	water_rate = inflow_water if flow_available else 0.0
	total_rate = oil_rate + water_rate
	water_cut = _water_cut(oil_rate, water_rate)

	var simulated_delta := dt * TIME_SCALE
	elapsed += simulated_delta
	cumulative_oil += oil_rate * simulated_delta / SECONDS_PER_DAY
	_update_performance(inflow_oil, water_fraction)


func production_path_open() -> bool:
	if emergency == "secured" or direct_water or not _barriers_verified:
		return false
	return _completion_installed() and valve_open and master_open and wing_open


func set_hydraulics(pressure_psi: float) -> void:
	control_pressure = clampf(pressure_psi, 0.0, CONTROL_PRESSURE_NORMAL)
	if not equipment["sssv"] or emergency == "secured":
		control_pressure = 0.0
	tick(0.0)


func set_surface_valves(master: bool, wing: bool) -> void:
	var available: bool = equipment["tree"] and emergency != "secured"
	master_open = master and available
	wing_open = wing and available
	tick(0.0)


func critical_drawdown() -> float:
	var distance_factor := pow(clampf(contact_distance, 12.0, 60.0) / 35.0, 0.65)
	var permeability_factor := pow(180.0 / clampf(permeability, 60.0, 420.0), 0.35)
	return clampf(750.0 * distance_factor * permeability_factor, 350.0, 1450.0)


func score() -> float:
	var cost_score := clampf(100.0 - 100.0 * (cost - BASE_INSTALL_COST_KUSD) / 250.0, 0.0, 100.0)
	return 0.45 * safety + 0.35 * integrity + 0.15 * efficiency + 0.05 * cost_score


func rank() -> int:
	var performance := score()
	if stage < 9 or not _barriers_verified or not _completion_installed():
		return 0
	if emergency != "secured" or valve_open or master_open or wing_open or producing:
		return 0
	if safety >= 90.0 and integrity >= 90.0 and performance >= 88.0 and mistakes <= 2:
		return 3
	if safety >= 74.0 and integrity >= 76.0 and performance >= 74.0:
		return 2
	if safety >= 55.0 and integrity >= 65.0:
		return 1
	return 0


func _apply_correct_choice(index: int) -> String:
	match index:
		1:
			_install("casing")
			_install("cement")
			_award("wellbore")
		2:
			if not (equipment["casing"] and equipment["cement"]):
				return "completion_missing"
			_award("isolation")
		3:
			return _test_perforation()
		4:
			drawdown = minf(drawdown, critical_drawdown() * 0.80)
			_award("water")
		5:
			if not equipment["perforation"]:
				return "completion_missing"
			_install("screen")
			_install("gravel")
			if mode == "exhibition":
				drawdown = minf(drawdown, critical_drawdown() * 0.80)
			_award("sand")
		6:
			if not (equipment["screen"] and equipment["gravel"]):
				return "completion_missing"
			_install("tubing")
			_install("packer")
			_award("conduit")
		7:
			if not (annulus_sealed and equipment["sssv"] and equipment["tree"]):
				return "completion_missing"
			_barriers_verified = true
			set_hydraulics(CONTROL_PRESSURE_NORMAL)
			set_surface_valves(true, true)
			_award("safety")
		8:
			if not production_path_open():
				return "completion_missing"
			producing = true
			tick(0.0)
			if oil_rate <= 0.0:
				producing = false
				return "no_first_oil"
			_award("first_oil")
		9:
			if emergency != "active":
				return "no_emergency"
			producing = false
			emergency = "secured"
			set_surface_valves(false, false)
			set_hydraulics(0.0)
			_award("emergency")
	return ""


func _completion_installed() -> bool:
	if not annulus_sealed:
		return false
	for part: String in REQUIRED_EQUIPMENT:
		if not equipment[part]:
			return false
	return true


func _apply_incorrect_choice(index: int, choice_index: int) -> void:
	match index:
		1:
			_integrity_penalty += 5.0
			if choice_index == 2:
				_rework_cost += 12.0
		4:
			if choice_index == 1:
				drawdown = maxf(1450.0, drawdown + 300.0)
		5:
			_integrity_penalty += 3.0
			if choice_index == 0:
				drawdown = maxf(1100.0, drawdown + 300.0)
			sand_plugging = minf(1.0, sand_plugging + 0.12)
		6:
			_integrity_penalty += 4.0
		7:
			_safety_penalty += 7.0
		9:
			_safety_penalty += 13.0
			if choice_index == 1:
				drawdown = maxf(1450.0, drawdown + 350.0)


func _test_perforation() -> String:
	if not (equipment["casing"] and equipment["cement"]):
		return "completion_missing"
	perforation_depth = clampf(interval, 0.0, 100.0)
	direct_water = perforation_depth >= CONTACT_DEPTH
	_cone_extent = 0.0
	if direct_water:
		_rework_cost += 18.0
		return "direct_water"
	if perforation_depth < OIL_WINDOW_TOP or perforation_depth > OIL_WINDOW_BOTTOM:
		_rework_cost += 6.0
		return "unsuitable_interval"

	contact_distance = clampf((CONTACT_DEPTH - perforation_depth) * 1.17, 12.0, 60.0)
	_install("perforation")
	_award("perforation")
	return ""


func _update_formation(dt: float, measurable_inflow: bool) -> void:
	var cone_target := 0.0
	if measurable_inflow and not direct_water and stage >= 4:
		cone_target = clampf(0.50 * pow(drawdown / critical_drawdown(), 2.0), 0.0, 1.45)
	var response_time := 1.25 if cone_target > _cone_extent else 2.4
	_cone_extent = lerpf(_cone_extent, cone_target, 1.0 - exp(-dt / response_time))
	cone_height = minf(_cone_extent, 1.0)
	has_breakthrough = measurable_inflow and not direct_water and _cone_extent >= 1.0

	var packed: bool = equipment["screen"] and equipment["gravel"]
	var retention := 0.87 * gravel_condition if packed else 0.0
	sand_risk = 0.0
	if measurable_inflow and stage >= 5:
		sand_risk = clampf(95.0 * drawdown / 1450.0 * (1.0 - retention), 0.0, 100.0)
	if stage < 8 or measurable_inflow:
		sand_plugging = lerpf(sand_plugging, sand_risk / 100.0, 1.0 - exp(-dt / 3.2))
	pressure_loss = 150.0 * sand_plugging
	if packed:
		pressure_loss += 45.0 + 220.0 * (1.0 - gravel_condition)


func _update_performance(inflow_oil: float, water_fraction: float) -> void:
	cost = _rework_cost
	for key: String in REQUIRED_EQUIPMENT:
		if equipment[key]:
			cost += INSTALL_COST_KUSD[key]

	integrity = 35.0 - _integrity_penalty
	integrity += 27.0 if equipment["casing"] else 0.0
	integrity += 13.0 if equipment["cement"] else 0.0
	integrity += 5.0 if equipment["tubing"] else 0.0
	integrity += 15.0 if annulus_sealed else 0.0
	integrity += 5.0 if equipment["gravel"] else 0.0
	integrity = clampf(integrity, 0.0, 100.0)

	safety = 50.0 - _safety_penalty
	safety += 10.0 if annulus_sealed else 0.0
	safety += 20.0 if _barriers_verified else 0.0
	safety += 20.0 if emergency == "secured" else 0.0
	safety -= 20.0 if emergency == "active" else 0.0
	safety = clampf(safety, 0.0, 100.0)

	if stage >= 3 and stage <= 8:
		var useful_rate := clampf(inflow_oil / (productivity_index * 570.0), 0.0, 1.0)
		efficiency = clampf(100.0 * (0.65 * useful_rate + 0.35 * (1.0 - water_fraction))
			- 0.28 * sand_risk, 0.0, 100.0) if inflow_oil > 0.0 else 0.0


func _water_fraction() -> float:
	if direct_water:
		return 1.0
	return clampf((_cone_extent - 1.0) * 1.72, 0.0, 0.78)


func _water_cut(oil: float, water: float) -> float:
	return 100.0 * water / (oil + water) if oil + water > 0.0 else 0.0


func _install(part: String) -> void:
	equipment[part] = true


func _award(id: String) -> void:
	if id not in achievements:
		achievements.append(id)
		achievement_unlocked.emit(id)
