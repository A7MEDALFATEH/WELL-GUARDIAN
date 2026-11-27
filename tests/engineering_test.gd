extends SceneTree

const StateModel = preload("res://scripts/engineering/well_state.gd")
const MissionContent = preload("res://scripts/gameplay/stages.gd")

var failures: int = 0
var assertions: int = 0


func _initialize() -> void:
	var model_script: GDScript = StateModel
	var stage_script: GDScript = MissionContent
	if not model_script.can_instantiate() or not stage_script.can_instantiate():
		push_error("Engineering model or stage content failed to compile.")
		quit(1)
		return
	_check_content()
	_check_clean_mission()
	_check_retry_and_emergency()
	_check_pressure_and_isolation()
	print("Engineering model: %d checks, %d failures." % [assertions, failures])
	quit(1 if failures else 0)


func _check_content() -> void:
	for index in range(11):
		var en := MissionContent.get_stage(index, false, true)
		var ar := MissionContent.get_stage(index, true, false)
		var expected: int = StateModel.OPTION_COUNTS[index] if index < 10 else 0
		_expect(en["options"].size() == expected and ar["options"].size() == expected, "localized choice count stage %d" % index)
		_expect(not en["dialogue"].is_empty() and not ar["dialogue"].is_empty(), "bilingual dialogue stage %d" % index)
		_expect(not en["detail"].is_empty() and ar["detail"].is_empty(), "mode-specific technical detail stage %d" % index)


func _check_clean_mission() -> void:
	var well := StateModel.new()
	var decisions: Array[int] = []
	well.decision_made.connect(func(index: int, _choice: int, _success: bool, _code: String): decisions.append(index))
	_expect(not well.begin_stage(3), "cannot bypass casing")
	_expect(not well.choose(1, 1), "cannot make out-of-order decisions")
	_proceed(well, 0, 0)
	_proceed(well, 1, 1)
	_expect(well.equipment["casing"] and well.equipment["cement"], "casing and cement persist")
	_proceed(well, 2, 0)
	_proceed(well, 3, 0)
	_expect(well.preview_oil_rate > 0.0 and well.oil_rate == 0.0, "oil access and surface flow are separate")
	_expect(well.perforation_depth == 40.0, "test stores selected interval")
	well.tick(0.6)
	_expect(well.cone_height > 0.0 and well.cone_height < 1.0, "cone evolves gradually")
	well.tick(5.0)
	_expect(well.has_breakthrough and well.preview_water_rate > 0.0 and not well.direct_water, "high drawdown causes breakthrough with correct perforations")
	var preview_total := well.preview_oil_rate + well.preview_water_rate
	_expect(is_equal_approx(well.preview_water_cut, 100.0 * well.preview_water_rate / preview_total), "preview water-cut calculation")
	_proceed(well, 4, 0)
	well.tick(8.0)
	_expect(well.cone_height < 1.0 and not well.has_breakthrough and well.preview_water_rate == 0.0, "lower drawdown permits coning to recede")
	var untreated_risk := well.sand_risk
	_proceed(well, 5, 1)
	_expect(well.sand_risk < untreated_risk and well.pressure_loss > 0.0, "gravel and screen reduce solids risk and add pressure loss")
	_expect(well.preview_oil_rate > 0.0, "fluids pass through a gravel pack")
	_proceed(well, 6, 1)
	_expect(well.annulus_sealed and well.equipment["tubing"], "packer seals upper annulus and tubing remains available")
	_expect(well.equipment["sssv"] and not well.valve_open, "installed safety valve starts fail-safe closed")
	_proceed(well, 7, 0)
	_expect(well.production_path_open() and not well.producing and well.oil_rate == 0.0, "verified path alone does not initiate flow")
	_expect(well.choose(8, 0) and well.oil_rate > 0.0, "first oil begins only on command")
	var rate := well.oil_rate
	var time_before := well.elapsed
	well.tick(0.01)
	_expect(is_equal_approx(well.elapsed, time_before + 0.01 * StateModel.TIME_SCALE), "explicit simulated clock")
	_expect(absf(well.cumulative_oil - rate * 0.01 * StateModel.TIME_SCALE / 86400.0) < 0.0001, "oil volume integrates the live rate over time")
	_expect(well.begin_stage(9) and well.emergency == "active", "surface emergency occurs after first oil")
	_proceed(well, 9, 2)
	_expect(well.emergency == "secured" and not well.valve_open and not well.master_open and not well.wing_open, "ESD secures all isolation valves")
	_expect(well.control_pressure == 0.0 and well.total_rate == 0.0 and well.water_cut == 0.0, "ESD vents control pressure and zeros flow and its water cut")
	_expect(well.rank() == 3 and "master" in well.achievements, "clean mission earns Well Guardian")
	well.equipment["sssv"] = false
	well.tick(0.0)
	_expect(well.rank() == 0, "missing critical barrier blocks final ranking")
	well.equipment["sssv"] = true
	well.tick(0.0)
	_expect(decisions.size() == 10 and well.history.size() == 10, "all choices logged and signalled")
	_expect(is_equal_approx(well.cost, StateModel.BASE_INSTALL_COST_KUSD), "baseline installed cost")
	well.reset("engineering")
	_expect(well.stage == 0 and well.mode == "engineering" and well.history.is_empty(), "restart clears stage and decision history")
	_expect(not well.equipment["casing"] and not well.equipment["tree"] and well.cost == 0.0, "restart clears installed equipment and cost")
	_expect(well.elapsed == 0.0 and well.cumulative_oil == 0.0 and well.achievements.is_empty(), "restart clears elapsed time, volumes and achievements")


func _check_retry_and_emergency() -> void:
	var well := StateModel.new()
	well.reset("engineering")
	_proceed(well, 0, 0)
	_expect(not well.choose(1, 0) and not well.equipment["casing"], "unsupported flow attempt remains recoverable")
	_proceed(well, 1, 1)
	_proceed(well, 2, 0)
	well.interval = 80.0
	_expect(not well.choose(3, 0) and well.last_error == "direct_water", "water-zone interval explicitly reports direct water")
	_expect(well.direct_water and not well.has_breakthrough and well.preview_water_cut == 100.0, "direct water has a distinct mechanism and pure water test inflow")
	_expect(well.oil_rate == 0.0 and well.water_rate == 0.0, "test inflow never reaches the unfinished surface")
	well.interval = 63.0
	_expect(not well.choose(3, 0) and well.last_error == "unsuitable_interval", "unsuitable buffer differs from direct water")
	well.interval = 42.0
	_proceed(well, 3, 0)
	_expect(not well.direct_water and well.preview_water_cut == 0.0, "successful recompletion clears direct water")
	_proceed(well, 4, 0)
	_proceed(well, 5, 1)
	var clean_loss := well.pressure_loss
	well.gravel_condition = 0.35
	well.tick(0.0)
	_expect(well.pressure_loss > clean_loss and well.preview_oil_rate > 0.0, "a degraded pack impedes but still permits flow")
	_proceed(well, 6, 1)
	_proceed(well, 7, 0)
	_proceed(well, 8, 0)
	_expect(well.rank() == 0 and well.emergency == "active", "unsecured ESD prevents any final rank")
	var safe_score := well.safety
	_expect(not well.choose(9, 1) and well.emergency == "active" and well.safety < safe_score, "increasing production during emergency penalizes safety")
	_proceed(well, 9, 2)
	_expect(well.rank() < 3 and well.mistakes == 4 and well.retries == 4, "recovered errors remain in the final score and report")
	_expect(well.cost > StateModel.BASE_INSTALL_COST_KUSD, "reworking intervals adds cost")


func _check_pressure_and_isolation() -> void:
	var well := StateModel.new()
	for index in range(8):
		_proceed(well, index, StateModel.CORRECT_CHOICES[index])
	well.reservoir_pressure = 3100.0
	well.drawdown = 500.0
	well.tick(0.0)
	_expect(well.pwf == 2600.0, "bottomhole pressure equals Pr minus drawdown")
	well.set_surface_valves(true, false)
	_expect(not well.choose(8, 0) and well.total_rate == 0.0, "closed wing valve blocks first oil")
	well.set_surface_valves(true, true)
	_expect(well.choose(8, 0) and well.total_rate > 0.0, "opening the wing restores a valid path")
	well.set_hydraulics(0.0)
	_expect(not well.valve_open and well.total_rate == 0.0, "loss of control pressure stops reservoir-supplied flow")
	well.set_hydraulics(3000.0)
	_expect(well.valve_open and well.total_rate > 0.0, "restored hydraulics allow the simulated flow command")
	well.equipment["packer"] = false
	well.tick(0.0)
	_expect(not well.annulus_sealed and well.total_rate == 0.0, "missing packer disables designed production path")
	well.equipment["packer"] = true
	well.tick(0.0)
	well.set_surface_valves(false, true)
	_expect(well.total_rate == 0.0, "master valve isolates surface flow")
	well.set_surface_valves(true, true)
	well.begin_stage(9)
	_proceed(well, 9, 2)
	var final_oil := well.cumulative_oil
	well.set_hydraulics(3000.0)
	well.set_surface_valves(true, true)
	well.tick(10.0)
	_expect(well.total_rate == 0.0 and well.cumulative_oil == final_oil, "secured ESD blocks reopening and further oil accumulation")


func _proceed(well: StateModel, index: int, choice: int) -> void:
	_expect(well.choose(index, choice), "correct choice at stage %d" % (index + 1))
	_expect(well.begin_stage(index + 1), "advance after stage %d" % (index + 1))


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		push_error(message)
