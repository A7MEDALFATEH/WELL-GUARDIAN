extends SceneTree
## Starts the normal main scene, then drives the real menu, settings and mission controls.
## Optional WELL_GUARDIAN_CAPTURE_DIR captures rendered checkpoints on a real renderer.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const CORRECT_OPTIONS := [0, 1, 0, 0, 0, 1, 1, 0, 0, 2]
const EQUIPMENT_FOUND := [
	"casing", "cement", "perforation", "screen", "gravel", "tubing", "packer", "sssv", "tree",
]
const AUDIO_BUSES := {"master": "Master", "music": "Music", "voice": "Voice", "sfx": "Effects"}

var _game: Node
var _checks := 0
var _failures := 0
var _capture_dir := OS.get_environment("WELL_GUARDIAN_CAPTURE_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene := load(MAIN_SCENE) as PackedScene
	if not _check(scene != null, "load the normal main scene"):
		quit(1)
		return
	_game = scene.instantiate()
	root.add_child(_game)
	await process_frame
	if not _check(_game.has_method("start_game"), "main scene script initializes"):
		quit(1)
		return

	await _check_menu_and_settings()
	await _play_mode("exhibition")
	await _check_pause_and_restart()
	await _play_mode("engineering")
	await _check_final_navigation()
	await _check_attract_mode()
	var audio := _game.find_child("GameAudio", true, false) as GameAudio
	if audio != null:
		audio.shutdown()
		await create_timer(0.15).timeout
	_game.queue_free()
	await process_frame
	await process_frame
	print("Integration summary: %d checks, %d failed." % [_checks, _failures])
	quit(int(_failures > 0))


func _check_menu_and_settings() -> void:
	_check(_page() == "menu", "main menu is the startup page")
	_check(_visible_control(_game, "exhibition") != null, "exhibition entry is visible")
	_check(_visible_control(_game, "engineering") != null, "engineering entry is visible")
	await _capture("01-menu-en")
	for entry: String in ["about", "credits", "encyclopedia"]:
		if _press(_game, entry, "open %s through the menu" % entry):
			await process_frame
			_check(_page() == entry, "%s is opened" % entry)
			if entry == "encyclopedia":
				_check_encyclopedia()
				await _capture("02-encyclopedia")
			_game.call("close_page")
			await process_frame
			_check(_page() == "menu", "return from %s" % entry)

	if _press(_game, "language", "switch language through the menu"):
		await process_frame
		_check(_settings().get("language") == "ar", "language is Arabic without restarting")
		var language_button := _visible_control(_game, "language") as Button
		_check(language_button != null and language_button.text == "English", "Arabic menu exposes the English switch")
		await _capture("03-menu-ar")
		_press(_game, "language", "switch back to English")
		await process_frame
		_check(_settings().get("language") == "en", "language is English without restarting")

	if not _press(_game, "settings", "open settings through the menu"):
		return
	await process_frame
	_check(_page() == "settings", "settings is opened")
	var reduced := _visible_control(_game, "reduced_motion") as CheckButton
	if _check(reduced != null, "reduced motion control exists"):
		reduced.set_pressed_no_signal(true)
		reduced.toggled.emit(true)
		_check(_settings().get("reduced_motion") == true, "reduced motion setting takes effect")
		await process_frame
	var subtitles := _visible_control(_game, "subtitles") as CheckButton
	if _check(subtitles != null, "subtitle control exists"):
		subtitles.set_pressed_no_signal(false)
		subtitles.toggled.emit(false)
		_check(_settings().get("subtitles") == false, "subtitles can be disabled")
		await process_frame
		_game.call("change_setting", "subtitles", true)
		await process_frame
	for key: String in ["master", "music", "voice", "sfx"]:
		var slider := _game.find_child(key, true, false) as Range
		if _check(slider != null, "%s volume slider exists" % key):
			slider.value = 0.28
			await process_frame
			_check(is_equal_approx(float(_settings().get(key, -1)), 0.28), "%s volume change reaches settings" % key)
			var bus := AudioServer.get_bus_index(AUDIO_BUSES[key])
			_check(bus >= 0 and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.28),
				"%s volume change reaches the audio bus" % key)
	var quality := _visible_control(_game, "quality") as OptionButton
	if _check(quality != null, "graphics preset control exists"):
		quality.select(0)
		quality.item_selected.emit(0)
		await process_frame
		_check(_settings().get("quality") == 0, "low graphics preset applies")
		_game.call("change_setting", "quality", 1)
		await process_frame
	await _capture("04-settings")
	if _press(_game, "Back", "close settings using Back"):
		await process_frame
		_check(_page() == "menu", "settings returns to the menu")

	if DisplayServer.get_name() != "headless":
		await _check_window_sizes()


func _check_encyclopedia() -> void:
	var browser := _visible_control(_game, "EquipmentBrowser")
	if not _check(browser != null, "equipment browser has its isolated viewport"):
		return
	var components := browser.get("_component_buttons") as Dictionary
	_check(components.size() == 11, "encyclopedia lists eleven components")
	for key: String in components:
		var button := components[key] as Button
		button.pressed.emit()
		_check(browser.get("_selected_key") == key, "encyclopedia selects %s" % key)
	var viewer := browser.get("_view") as Node3D
	if _check(viewer != null, "component viewer is mounted"):
		viewer.call("orbit", Vector2(42, 0))
		viewer.call("zoom", 1.0)
		viewer.call("set_cutaway", true)
		viewer.call("replay_animation")
	browser.call("show_component", "sssv")


func _check_window_sizes() -> void:
	var original_size := root.size
	for dimensions: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = dimensions
		await process_frame
		await process_frame
		_check(root.size == dimensions, "window switches to %dx%d" % [dimensions.x, dimensions.y])
		for entry: String in ["exhibition", "engineering", "settings", "exit", "fullscreen"]:
			var button := _visible_control(_game, entry)
			_check(button != null and root.get_visible_rect().encloses(button.get_global_rect()),
				"%s fits the %dx%d viewport" % [entry, dimensions.x, dimensions.y])
		for entry: String in ["language", "fullscreen"]:
			var button := _visible_control(_game, entry)
			_check(button != null and button.size.x >= 70.0, "%s retains a readable button width" % entry)
		if dimensions.x == 1920 and root.size == dimensions:
			await _capture("05-menu-1080p")
	root.size = original_size
	await process_frame


func _play_mode(mode: String) -> void:
	if _page() != "menu":
		_game.call("show_menu")
		await process_frame
	if not _press(_game, mode, "start %s using menu controls" % mode):
		return
	await process_frame
	_check(_page() == "mission", "%s displays the mission" % mode)
	var mission := _game.get("mission") as Control
	var state: WellState = _game.get("state")
	if not _check(mission != null and state != null, "%s creates its HUD and well state" % mode):
		return
	_check(state.mode == mode, "well state is configured for %s" % mode)
	_check(state.equipment.values().all(func(installed: Variant) -> bool: return not bool(installed)), "new mission clears equipment")
	var audio := _game.find_child("GameAudio", true, false) as GameAudio
	var narrator := _game.find_child("Narrator", true, false) as AudioStreamPlayer
	var bilingual_audio := audio != null and audio.voice_duration(0, "en") > 0.0 and audio.voice_duration(0, "ar") > 0.0
	var narration_active := DisplayServer.get_name() == "headless" or narrator != null and narrator.stream != null
	_check(bilingual_audio and narration_active, "%s loads local English and Arabic narration" % mode)
	if mode == "engineering":
		await _check_live_localization(mission, state)

	for index in range(CORRECT_OPTIONS.size()):
		if not _check(state.stage == index, "%s reaches stage %02d in order" % [mode, index + 1]):
			return
		await _exercise_stage(mode, mission, state, index)
		if mode == "exhibition" and index == 1:
			_press(mission, "AdvanceButton", "skip the completed exhibition animation")
		_advance(mission, state, index, mode == "engineering")
		await process_frame

	_check(state.stage == 10, "%s reaches the final evaluation" % mode)
	_check(state.emergency == "secured", "%s secures the emergency" % mode)
	_check(state.oil_rate == 0.0 and state.water_rate == 0.0, "%s isolates reservoir-supplied production" % mode)
	_check(state.cumulative_oil > 0.0, "%s integrates first oil before shutdown" % mode)
	for key: String in EQUIPMENT_FOUND:
		_check(bool(state.equipment.get(key)), "%s preserves installed %s" % [mode, key])
	_check(state.achievements.size() >= 7, "%s records achievements" % mode)
	_check(state.rank() >= 0 and state.rank() <= 3, "%s yields a defined final rank" % mode)
	await _capture("12-final-%s" % mode)


func _check_live_localization(mission: Control, state: WellState) -> void:
	if not _press(mission, "SettingsButton", "open settings during the engineering mission"):
		return
	await process_frame
	var choice := _visible_control(_game, "language") as OptionButton
	if not _check(choice != null, "in-mission language selector is visible"):
		_game.call("close_page")
		return
	choice.select(1)
	choice.item_selected.emit(1)
	await process_frame
	_game.call("close_page")
	await process_frame
	_check(_page() == "mission" and state.stage == 0, "language change preserves the mission and current stage")
	_check(mission.is_layout_rtl(), "mission layout mirrors in Arabic")
	await _capture("05-engineering-ar")
	_game.call("change_setting", "language", "en")
	await process_frame
	_check(not mission.is_layout_rtl(), "mission layout restores left-to-right English")


func _exercise_stage(mode: String, mission: Control, state: WellState, index: int) -> void:
	var engineering := mode == "engineering"
	if engineering and index == 1:
		_try_wrong(mission, state, 0, "increasing production cannot stabilize the well")
		await _capture("06-unstable-en")
	elif index == 3:
		var interval := _visible_control(mission, "IntervalSlider") as Range
		if _check(interval != null, "%s exposes perforation selection" % mode):
			if engineering:
				interval.value = 15.0
				_try_wrong(mission, state, 0, "completion into water must be corrected")
				_check(state.direct_water and state.oil_rate == 0.0 and state.water_rate == 0.0,
					"direct water is visible without premature surface production")
				await _capture("07-direct-water")
				interval = _visible_control(mission, "IntervalSlider") as Range
			if interval != null:
				interval.value = 57.0
	elif index == 4:
		if engineering:
			_check_model_inputs(mission, state)
		var drawdown := _visible_control(mission, "DrawdownSlider") as Range
		if _check(drawdown != null, "%s exposes drawdown" % mode):
			drawdown.value = 1400.0
			_tick_mission(mission, 38)
			if engineering:
				_check(state.cone_height > 0.0 and not state.direct_water, "drawdown forms a cone independently of direct water")
				await _capture("08-water-cone")
			drawdown.value = 600.0
	elif engineering and index == 5:
		_try_wrong(mission, state, 2, "untreated sand requires another decision")
	elif engineering and index == 7:
		await _capture("09-safety-valve")
	elif index == 9:
		_check(state.emergency == "active", "%s raises the emergency after first oil" % mode)
		if engineering:
			_try_wrong(mission, state, 0, "continuing production leaves the emergency active")
			_check(state.emergency == "active" and state.rank() < 3, "active emergency blocks the top rank")
			await _capture("11-emergency")

	if state.stage == index and (engineering or index != 2):
		_press(mission, "MissionChoice%d" % int(CORRECT_OPTIONS[index]), "select correct %s stage %02d action" % [mode, index + 1])
		if engineering and index == 8:
			_tick_mission(mission, 16)
			_check(state.producing and state.oil_rate > 0.0, "first oil opens the completed production path")
			_check_valve_input(mission, state)
			await _capture("10-first-oil")


func _check_model_inputs(mission: Control, state: WellState) -> void:
	if not _press(mission, "ModelTab", "open the engineering model parameters"):
		return
	var pressure := _visible_control(mission, "ReservoirSlider") as Range
	if _check(pressure != null, "reservoir pressure parameter exists"):
		var initial: float = pressure.value
		pressure.value = 3100.0
		_tick_mission(mission, 1)
		_check(state.reservoir_pressure == 3100.0 and state.pwf == state.reservoir_pressure - state.drawdown,
			"engineering input updates the pressure relationship")
		pressure.value = initial
	_press(mission, "DashboardTab", "return to the engineering dashboard")


func _check_valve_input(mission: Control, state: WellState) -> void:
	if not _press(mission, "ModelTab", "open the valve inspection controls"):
		return
	var control := _visible_control(mission, "ControlPressureSlider") as Range
	if _check(control != null, "hydraulic control setting is available during first oil"):
		var initial: float = control.value
		control.value = 0.0
		_check(not state.valve_open and state.oil_rate == 0.0 and state.water_rate == 0.0,
			"loss of control pressure closes the SSSV and isolates reservoir flow")
		control.value = initial
		_check(state.valve_open and state.oil_rate > 0.0, "restoring pressure reopens the model during authorized production")
	_press(mission, "DashboardTab", "close the hydraulic inspection controls")


func _try_wrong(mission: Control, state: WellState, choice: int, description: String) -> void:
	var old_stage := state.stage
	var old_mistakes := state.mistakes
	if _press(mission, "MissionChoice%d" % choice, description):
		_check(state.stage == old_stage and state.mistakes == old_mistakes + 1, "wrong decisions are tracked and recoverable")


func _advance(mission: Control, state: WellState, index: int, engineering: bool) -> void:
	var ticks := 0
	while state.stage == index and ticks < 240:
		mission.call("tick", 0.125)
		if engineering:
			var next := _visible_control(mission, "AdvanceButton") as Button
			if next != null and not next.disabled:
				next.pressed.emit()
		ticks += 1


func _check_pause_and_restart() -> void:
	var mission := _game.get("mission") as Control
	var state: WellState = _game.get("state")
	if mission == null or state == null:
		return
	if _press(mission, "FinalRestart", "restart from final evaluation"):
		await process_frame
		mission = _game.get("mission") as Control
		state = _game.get("state")
		_check(state.stage == 0 and state.cumulative_oil == 0.0, "restart restores the opening condition")
		_check(state.equipment.values().all(func(installed: Variant) -> bool: return not bool(installed)), "restart clears installed equipment")
	if _press(mission, "PauseButton", "pause using the mission toolbar"):
		await process_frame
		_check(_page() == "pause", "pause overlay opens")
		var elapsed := state.elapsed
		await create_timer(0.1).timeout
		_check(is_equal_approx(state.elapsed, elapsed), "pause prevents well simulation time from advancing")
		await _capture("13-pause")
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		root.push_input(escape)
		await process_frame
		_check(_page() == "mission", "closing pause resumes mission")
	_game.call("show_menu")
	await process_frame


func _check_final_navigation() -> void:
	var mission := _game.get("mission") as Control
	if mission == null:
		return
	for entry: Array in [["FinalInspect", "inspect_well"], ["FinalReport", "report"]]:
		if _press(mission, entry[0], "open %s from the evaluation" % entry[1]):
			await process_frame
			_check(_page() == entry[1], "evaluation opens %s" % entry[1])
			await _capture("14-%s" % entry[1])
			_game.call("close_page")
			await process_frame
			_check(_page() == "mission", "return from evaluation %s" % entry[1])


func _check_attract_mode() -> void:
	_game.call("show_menu")
	_game.call("change_setting", "attract_seconds", 1)
	await create_timer(1.12).timeout
	_check(bool(_game.get("_attract")), "configured inactivity opens the attract presentation")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	await process_frame
	_check(not bool(_game.get("_attract")) and _visible_control(_game, "exhibition") != null,
		"a keyboard action returns from the attract presentation")
	_game.call("change_setting", "attract_seconds", 90)


func _page() -> String:
	return str(_game.get("page_name"))


func _settings() -> Dictionary:
	return _game.get("settings") as Dictionary


func _tick_mission(mission: Control, count: int) -> void:
	for tick: int in range(count):
		mission.call("tick", 0.125)


func _visible_control(scope: Node, control_name: String) -> Control:
	for node: Node in scope.find_children(control_name, "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _press(scope: Node, control_name: String, description: String) -> bool:
	var button := _visible_control(scope, control_name) as BaseButton
	if not _check(button != null and not button.disabled, description):
		return false
	button.pressed.emit()
	return true


func _capture(name: String) -> void:
	if _capture_dir.is_empty():
		return
	await create_timer(0.32).timeout
	await RenderingServer.frame_post_draw
	var destination := _capture_dir.path_join(name + ".png")
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty():
		_check(image.save_png(destination) == OK, "capture %s" % name)


func _check(condition: bool, description: String) -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAILED: " + description)
	return condition
