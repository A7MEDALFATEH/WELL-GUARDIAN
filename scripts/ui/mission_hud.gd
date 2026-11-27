class_name MissionHUD
extends Control

signal stage_changed(index: int)
signal dialogue_changed(text: String, index: int)
signal decision_result(correct: bool)
signal requested(action: String)

const INK := Color("#eef5ee")
const MUTED := Color("#9fb9bd")
const AMBER := Color("#e3b263")
const MINT := Color("#67dfc1")
const DANGER := Color("#ff8877")
const PANEL := Color(0.047, 0.095, 0.117, 0.96)
const EDGE := Color("#2d4952")
const OIL_ZONE := Color("#90633d")
const WATER_ZONE := Color("#345e7d")

const STAGE_DURATIONS: Array[float] = [2.5, 2.0, 4.8, 3.3, 3.5, 4.0, 4.0, 4.6, 7.0, 4.4]
const COMPONENTS := [
	["casing", "Casing", "التغليف"],
	["cement", "Cement sheath", "غلاف الإسمنت"],
	["perforation", "Perforations", "ثقوب الإنتاج"],
	["screen", "Sand screen", "مصفاة الرمل"],
	["gravel", "Gravel pack", "حشوة الحصى"],
	["tubing", "Production tubing", "أنابيب الإنتاج"],
	["packer", "Production packer", "عازل الإنتاج"],
	["sssv", "Safety valve (SSSV)", "صمام أمان العمق (SSSV)"],
	["tree", "Christmas tree", "شجرة الصمامات"],
]

var state: WellState
var settings: Dictionary
var _stage_data: Dictionary
var _started := false
var _passed := false
var _animation_time := 0.0
var _has_attempt := false
var _hint_open := false
var _model_open := false
var _paused := false
var _new_achievements: Array[String] = []
var _mission: VBoxContainer
var _telemetry: VBoxContainer
var _status: Label
var _progress: ProgressBar
var _stage_badge: Label
var _equipment_labels := {}
var _metric_labels := {}
var _gauge_bars := {}
var _right_tabs: HBoxContainer
var _hint_label: Label
var _phase_button: Button
var _interval_readout: Label
var _interval_indicator: ColorRect
var _drawdown_slider: HSlider
var _drawdown_label: Label
var _regular_font: FontVariation
var _bold_font: FontVariation


func configure(well: WellState, current_settings: Dictionary) -> void:
	state = well
	settings = current_settings


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func start() -> void:
	if state == null:
		return
	_started = true
	_paused = false
	_model_open = false
	_build_frame()
	_enter_stage(0)


func stop() -> void:
	_started = false


func set_paused(paused: bool) -> void:
	_paused = paused


func dialogue_text() -> String:
	return String(_stage_data.get("dialogue", ""))


func refresh_locale() -> void:
	if not _started:
		return
	_stage_data = Stages.get_stage(state.stage, _ar(), _engineering())
	_build_frame()
	_render_mission()
	_render_telemetry()
	dialogue_changed.emit(dialogue_text(), state.stage)


func tick(delta: float) -> void:
	if not _started or _paused or not is_visible_in_tree():
		return
	# A suspended or backgrounded window must not skip a challenge.
	var frame_time := minf(delta, 0.15)
	state.tick(frame_time)
	if _passed and _animation_time > 0.0:
		_animation_time = maxf(0.0, _animation_time - frame_time)
		_update_advance_button()
		if _animation_time <= 0.0 and not _engineering():
			_continue_stage()
	_update_readouts(frame_time)


func _enter_stage(index: int) -> void:
	state.begin_stage(index)
	_passed = false
	_animation_time = 0.0
	_has_attempt = false
	_hint_open = false
	_new_achievements.clear()
	_stage_data = Stages.get_stage(index, _ar(), _engineering())
	_render_mission()
	_render_telemetry()
	_update_readouts(1.0)
	if not bool(settings.get("reduced_motion", false)):
		_mission.modulate.a = 0.0
		create_tween().tween_property(_mission, "modulate:a", 1.0, 0.26)
	stage_changed.emit(index)
	dialogue_changed.emit(dialogue_text(), index)
	# The exhibition version presents cementing as a short hands-free sequence.
	if index == 2 and not _engineering():
		_choose(0)


func _choose(option: int) -> void:
	if _passed or state.stage >= 10 or _paused:
		return
	var unlocked := state.achievements.size()
	var correct := state.choose(state.stage, option)
	_has_attempt = true
	if correct:
		_passed = true
		_animation_time = STAGE_DURATIONS[state.stage]
		for i in range(unlocked, state.achievements.size()):
			_new_achievements.append(state.achievements[i])
	_render_mission()
	_update_readouts(0.1)
	decision_result.emit(correct)


func _continue_stage() -> void:
	if _passed and state.stage < 10 and not _paused and not _observing_first_flow():
		_enter_stage(state.stage + 1)


func _build_frame() -> void:
	_clear(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL if _ar() else Control.LAYOUT_DIRECTION_LTR
	_regular_font = _compact_font(UITheme.REGULAR, UITheme.ARABIC)
	_bold_font = _compact_font(UITheme.BOLD, UITheme.ARABIC_BOLD)
	var header_panel := _panel(self, 0.0, 0.0, 1.0, 0.0, Vector4(15, 12, -15, 62), 5)
	header_panel.name = "MissionHeader"
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 13)
	header_panel.add_child(header)
	header.add_child(_label("WELL GUARDIAN", 15, AMBER, false, true))
	header.add_child(VSeparator.new())
	_stage_badge = _label("", 13, INK, false)
	header.add_child(_stage_badge)
	_progress = _meter(MINT)
	_progress.max_value = 11.0
	_progress.custom_minimum_size = Vector2(64, 4)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_progress)
	var utility := HBoxContainer.new()
	utility.add_theme_constant_override("separation", 6)
	header.add_child(utility)
	var pause_button := _button(_line("Pause", "إيقاف مؤقت"), false, 92.0)
	pause_button.name = "PauseButton"
	pause_button.custom_minimum_size.y = 30.0
	pause_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	pause_button.tooltip_text = _line("Pause the scenario · Esc", "إيقاف السيناريو مؤقتًا · Esc")
	pause_button.pressed.connect(func() -> void: requested.emit("pause"))
	utility.add_child(pause_button)
	var settings_button := _button(_line("Settings", "الإعدادات"), false, 78.0)
	settings_button.name = "SettingsButton"
	settings_button.custom_minimum_size.y = 30.0
	settings_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	settings_button.pressed.connect(func() -> void: requested.emit("settings"))
	utility.add_child(settings_button)
	var menu_button := _button(_line("Menu", "القائمة"), false, 72.0)
	menu_button.name = "MenuButton"
	menu_button.custom_minimum_size.y = 30.0
	menu_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	menu_button.pressed.connect(func() -> void: requested.emit("menu"))
	utility.add_child(menu_button)

	var mission_panel := _panel(self, 0.0, 0.0, 0.245, 1.0, Vector4(15, 73, 0, -17))
	mission_panel.name = "MissionPanel"
	var status_panel := _panel(self, 0.795, 0.0, 1.0, 1.0, Vector4(0, 73, -15, -17))
	status_panel.name = "DashboardPanel"
	_mission = _column(_scroll(mission_panel), 9)
	_telemetry = _column(_scroll(status_panel), 7)


func _render_mission() -> void:
	_clear(_mission)
	_phase_button = null
	_hint_label = null
	_interval_readout = null
	_interval_indicator = null
	var index := state.stage
	_stage_badge.text = _line("Stage %02d of 11", "المرحلة %02d من 11") % (index + 1)
	_progress.value = index + 1
	_progress.tooltip_text = _line("Overall progress", "التقدم الكلي")
	_mission.add_child(_label(
		_line("ENGINEERING MODE", "الوضع الهندسي") if _engineering()
		else _line("EXHIBITION MODE", "وضع المعرض"), 12, MINT
	))
	if index == 10:
		_render_final()
		return

	_mission.add_child(_label(String(_stage_data.get("title", "")), 23, INK, true, true))
	_mission.add_child(_label(String(_stage_data.get("label", "")), 13, AMBER))
	_mission.add_child(HSeparator.new())
	if _passed:
		_mission.add_child(_label(String(_stage_data.get("success", "")), 15, MINT))
		for id: String in _new_achievements:
			_mission.add_child(_label("✓  " + Stages.get_achievement(id, _ar()), 13, AMBER))
		if _engineering():
			_mission.add_child(_label(String(_stage_data.get("technical", "")), 13, MUTED))
		_phase_button = _button(_advance_label(), true)
		_phase_button.name = "AdvanceButton"
		_phase_button.pressed.connect(_continue_stage)
		_mission.add_child(_phase_button)
		_update_advance_button()
		return

	_mission.add_child(_label(String(_stage_data.get("intro", "")), 15, INK))
	if _has_attempt:
		_mission.add_child(_label(Stages.get_failure(index, state.last_error, _ar()), 13, DANGER))

	if String(_stage_data.get("action", "")) == "interval":
		_add_interval_control()
	elif String(_stage_data.get("action", "")) == "drawdown":
		_add_slider(
			_mission, "drawdown", _line("Drawdown", "فرق الضغط"), "psi", 100, 2000, 50,
			state.drawdown, func(value: float) -> void: state.drawdown = value
		)

	var options: Array = _stage_data.get("options", [])
	for i in range(options.size()):
		var choice := _button(String(options[i]), options.size() == 1)
		choice.name = "MissionChoice%d" % i
		choice.pressed.connect(_choose.bind(i))
		_mission.add_child(choice)

	var tools_row := HBoxContainer.new()
	tools_row.add_theme_constant_override("separation", 6)
	_mission.add_child(tools_row)
	if not String(_stage_data.get("hint", "")).is_empty():
		var hint := _button(_line("Hint", "تلميح"), false)
		hint.name = "HintButton"
		hint.custom_minimum_size.y = 31.0
		hint.toggle_mode = true
		hint.button_pressed = _hint_open
		hint.toggled.connect(_toggle_hint)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools_row.add_child(hint)
	if _engineering():
		var inspection_button := _button(_line("Encyclopedia", "الموسوعة"), false)
		inspection_button.custom_minimum_size.y = 31.0
		inspection_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inspection_button.pressed.connect(func() -> void: requested.emit("encyclopedia"))
		tools_row.add_child(inspection_button)
	var hint_text := String(_stage_data.get("hint", ""))
	if _engineering():
		var technical_text := String(_stage_data.get("technical", ""))
		if not technical_text.is_empty():
			hint_text += ("

" if not hint_text.is_empty() else "") + technical_text
	_hint_label = _label(hint_text, 13, MUTED)
	_hint_label.visible = _hint_open
	_mission.add_child(_hint_label)


func _render_final() -> void:
	_mission.add_child(_label(Stages.get_rank(state.rank(), _ar()), 28, AMBER, true, true))
	_mission.add_child(_label(
		_line("You engineered a safer well.", "لقد صمّمت بئرًا أكثر أمانًا."), 16, INK
	))
	_mission.add_child(HSeparator.new())
	_mission.add_child(_label(
		_line("%d correct · %d mistakes · %d retries", "%d صحيحة · %d أخطاء · %d إعادات")
			% [state.history.size() - state.mistakes, state.mistakes, state.retries], 13, MUTED
	))
	_mission.add_child(_label(
		_line("%d achievements unlocked", "الإنجازات المحقّقة %d") % state.achievements.size(),
		13, MINT
	))
	for entry in [
		[_line("Play Again", "العب مجددًا"), "restart", "FinalRestart"],
		[_line("Inspect Completed Well", "افحص البئر المكتملة"), "inspect_well", "FinalInspect"],
		[_line("Engineering Report", "التقرير الهندسي"), "report", "FinalReport"],
		[_line("Change Game Mode", "غيّر وضع اللعب"), "change_mode", "FinalMode"],
		[_line("Return to Main Menu", "القائمة الرئيسية"), "menu", "FinalMenu"],
	]:
		var action: String = entry[1]
		var button := _button(entry[0], action == "restart")
		button.name = entry[2]
		button.pressed.connect(func() -> void: requested.emit(action))
		_mission.add_child(button)


func _toggle_hint(value: bool) -> void:
	_hint_open = value
	if is_instance_valid(_hint_label):
		_hint_label.visible = value


func _advance_label() -> String:
	if _observing_first_flow():
		return _line("Observe commissioned flow", "راقب تدفق الإنتاج")
	if _animation_time > 0.0:
		return _line("Skip animation", "تخطَّ الحركة")
	return _line("Continue", "تابع")


func _observing_first_flow() -> bool:
	return state.stage == 8 and _animation_time > STAGE_DURATIONS[8] - 2.2


func _update_advance_button() -> void:
	if is_instance_valid(_phase_button):
		_phase_button.text = _advance_label()
		_phase_button.disabled = _observing_first_flow()


func _add_interval_control() -> void:
	_interval_readout = _label("", 13, AMBER)
	_mission.add_child(_interval_readout)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_mission.add_child(row)
	var slider := VSlider.new()
	slider.name = "IntervalSlider"
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = 100.0 - state.interval
	slider.custom_minimum_size = Vector2(28.0, 130.0)
	slider.tooltip_text = _line("Move the interval up or down", "حرّك نطاق التثقيب نحو الأعلى أو الأسفل")
	_style_slider(slider)
	slider.value_changed.connect(func(value: float) -> void:
		state.interval = int(100.0 - value)
		_update_interval()
	)
	row.add_child(slider)

	var zones := Control.new()
	zones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zones.custom_minimum_size.y = 130.0
	zones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(zones)
	_add_zone(zones, _line("Caprock", "صخر الغطاء"), Color("#49616b"), 0.0, WellState.OIL_WINDOW_TOP / 100.0)
	_add_zone(zones, _line("Oil-bearing window", "نطاق التثقيب النفطي"), OIL_ZONE,
		WellState.OIL_WINDOW_TOP / 100.0, WellState.OIL_WINDOW_BOTTOM / 100.0)
	_add_zone(zones, "", Color("#594b3a"), WellState.OIL_WINDOW_BOTTOM / 100.0, WellState.CONTACT_DEPTH / 100.0)
	_add_zone(zones, _line("Formation water", "مياه التكوين"), WATER_ZONE, WellState.CONTACT_DEPTH / 100.0, 1.0)
	var contact := _interval_line(zones, Color("#69c1e2"))
	_position_interval_line(contact, WellState.CONTACT_DEPTH)
	_interval_indicator = _interval_line(zones, Color("#f5cd89"))
	_update_interval()


func _update_interval() -> void:
	if is_instance_valid(_interval_readout):
		_interval_readout.text = _line("Interval depth · %d%%", "عمق النطاق · %d%%") % state.interval
	if is_instance_valid(_interval_indicator):
		_position_interval_line(_interval_indicator, state.interval)


func _add_zone(parent: Control, caption: String, color: Color, top: float, bottom: float) -> void:
	var strip := ColorRect.new()
	strip.color = color
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(strip)
	strip.anchor_top = top
	strip.anchor_bottom = bottom
	strip.anchor_right = 1.0
	if caption.is_empty():
		return
	var title := _label(caption, 12, INK, false)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_left = 5.0
	title.offset_right = -5.0


func _interval_line(parent: Control, color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	line.anchor_right = 1.0
	return line


func _position_interval_line(line: ColorRect, depth: float) -> void:
	line.anchor_top = depth / 100.0
	line.anchor_bottom = depth / 100.0
	line.offset_top = -1.0
	line.offset_bottom = 1.0


func _render_telemetry() -> void:
	_clear(_telemetry)
	_metric_labels.clear()
	_gauge_bars.clear()
	_equipment_labels.clear()
	_status = null
	_telemetry.add_child(_label(
		_line("COMPLETION REVIEW", "مراجعة الإكمال") if state.stage == 10
		else _line("WELL STATUS", "حالة البئر"), 12, MINT
	))
	_status = _label("", 16, INK)
	_telemetry.add_child(_status)
	if _engineering() and state.stage < 10:
		_right_tabs = HBoxContainer.new()
		_right_tabs.add_theme_constant_override("separation", 5)
		_telemetry.add_child(_right_tabs)
		_add_tab(_line("Dashboard", "المؤشرات"), false)
		_add_tab(_line("Model", "النموذج"), true)

	_telemetry.add_child(HSeparator.new())
	if _model_open and _engineering() and state.stage < 10:
		_render_model()
	else:
		_render_dashboard()
	_update_readouts(1.0)


func _add_tab(caption: String, model: bool) -> void:
	var tab := _button(caption, _model_open == model)
	tab.name = "ModelTab" if model else "DashboardTab"
	tab.custom_minimum_size.y = 30.0
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.pressed.connect(func() -> void:
		_model_open = model
		_render_telemetry()
	)
	_right_tabs.add_child(tab)


func _render_dashboard() -> void:
	_telemetry.add_child(_label(_line("GAME SCORES", "درجات اللعب"), 12, MUTED))
	_add_score("integrity", _line("Well integrity", "سلامة البئر"), MINT)
	_add_score("safety", _line("Safety", "الأمان"), MINT)
	if _engineering() or state.stage == 10:
		_add_score("efficiency", _line("Production efficiency", "كفاءة الإنتاج"), AMBER)
	_telemetry.add_child(HSeparator.new())
	var estimate_caption := _line("ILLUSTRATIVE ESTIMATES", "القيم التقديرية")
	if state.stage >= 8:
		estimate_caption = _line("SURFACE ESTIMATES", "تقديرات الإنتاج السطحي")
	elif state.stage >= 3:
		estimate_caption = _line("RESERVOIR TEST PREVIEW", "معاينة اختبار المكمن")
	_telemetry.add_child(_label(estimate_caption, 12, MUTED))
	_metric_row(_telemetry, "oil", _line("Oil rate", "معدل النفط"), MINT)
	if _engineering() or state.stage in [3, 4, 8, 9, 10]:
		_metric_row(_telemetry, "water", _line("Water rate", "معدل الماء"))
		_metric_row(_telemetry, "cut", _line("Water cut", "نسبة الماء"))
	if _engineering() or state.stage in [5, 6]:
		_metric_row(_telemetry, "sand", _line("Sand risk", "خطر الرمل"))
	if _engineering() or state.stage >= 8:
		_metric_row(_telemetry, "cumulative", _line("Cumulative oil", "النفط التراكمي"), MINT)
	if _engineering() or state.stage == 10:
		_metric_row(_telemetry, "cost", _line("Completion cost", "تكلفة الإكمال"), AMBER)

	_telemetry.add_child(HSeparator.new())
	if state.stage == 10:
		_telemetry.add_child(_label(_line("ACHIEVEMENTS", "الإنجازات"), 12, MUTED))
		for achievement: String in state.achievements:
			_telemetry.add_child(_label("✓  " + Stages.get_achievement(achievement, _ar()), 13, AMBER))
		return

	var equipment_summary := _column(_telemetry, 4)
	equipment_summary.add_child(_label(_line("INSTALLED EQUIPMENT", "المعدات المركّبة"), 12, MUTED))
	if _engineering():
		for component: Array in COMPONENTS:
			var name_label := _label(_line(component[1], component[2]), 12, MUTED)
			_equipment_labels[component[0]] = name_label
			equipment_summary.add_child(name_label)
	else:
		_metric_row(equipment_summary, "equipment_count", _line("Commissioning progress", "تقدّم أعمال الإكمال"))


func _render_model() -> void:
	_telemetry.add_child(_label(_line(
		"Oil above water · No gas cap", "النفط فوق الماء · من دون قبّة غازية"
	), 13, AMBER))
	_metric_row(_telemetry, "reservoir", _line("Reservoir pressure", "ضغط المكمن"))
	_metric_row(_telemetry, "pwf", _line("Flowing bottomhole (Pwf)", "ضغط القاع الجاري (Pwf)"))
	_metric_row(_telemetry, "drawdown", _line("Drawdown (ΔP)", "فرق الضغط (ΔP)"))
	_metric_row(_telemetry, "productivity", _line("Productivity index (J)", "معامل الإنتاجية (J)"))
	_metric_row(_telemetry, "loss", _line("Sand-control pressure loss", "فقد الضغط عند مصفاة الرمل"))
	_metric_row(_telemetry, "cone", _line("Water rise at the well", "ارتفاع الماء قرب البئر"))
	_metric_row(_telemetry, "liquid", _line("Total liquid", "إجمالي السوائل"))
	_metric_row(_telemetry, "elapsed", _line("Simulated time", "الزمن المحاكى"))
	_metric_row(_telemetry, "cumulative", _line("Cumulative oil", "النفط التراكمي"), MINT)

	_telemetry.add_child(HSeparator.new())
	_telemetry.add_child(_label(_line("MODEL PARAMETERS", "معاملات النموذج"), 12, MUTED))
	_add_slider(_telemetry, "reservoir", _line("Reservoir pressure", "ضغط المكمن"), "psi", 1800, 4500, 50,
		state.reservoir_pressure, func(value: float) -> void: state.reservoir_pressure = value)
	_add_slider(_telemetry, "permeability", _line("Permeability", "النفاذية"), "mD", 60, 420, 10,
		state.permeability, func(value: float) -> void: state.permeability = value)
	if state.stage >= 4:
		_add_slider(_telemetry, "contact_distance", _line("Initial contact separation", "مسافة تماس الماء"), "ft", 12, 60, 1,
			state.contact_distance, func(value: float) -> void: state.contact_distance = value)
		_metric_row(_telemetry, "drawdown_limit", _line("Illustrative coning threshold", "عتبة تشكّل المخروط التقديرية"))
	if state.stage >= 5:
		_add_slider(_telemetry, "gravel_condition", _line("Gravel pack condition", "حالة حشوة الحصى"), "%", 35, 100, 5,
			state.gravel_condition * 100.0, func(value: float) -> void: state.gravel_condition = value / 100.0)
	if state.stage >= 5 and state.emergency == "clear":
		_add_slider(_telemetry, "drawdown", _line("Drawdown", "فرق الضغط"), "psi", 100, 2000, 50,
			state.drawdown, func(value: float) -> void: state.drawdown = value)
	if state.stage >= 7:
		_metric_row(_telemetry, "hydraulics", _line("SSSV control pressure", "ضغط تحكّم SSSV"))
		_metric_row(_telemetry, "sssv_status", _line("SSSV flapper", "بوابة SSSV"))
		if state.emergency == "clear":
			_add_slider(_telemetry, "control_pressure", _line("Inspect valve response", "اختبر استجابة الصمام"),
				"psi", 0, WellState.CONTROL_PRESSURE_NORMAL, 50, state.control_pressure,
				func(value: float) -> void: state.set_hydraulics(value))
	var back := _button(_line("Restore model inputs", "استعد قيم النموذج"), false)
	back.pressed.connect(_restore_model)
	_telemetry.add_child(back)


func _restore_model() -> void:
	state.reservoir_pressure = 3400.0
	state.permeability = 180.0
	state.contact_distance = 35.0
	state.gravel_condition = 1.0
	_render_telemetry()


func _add_score(key: String, caption: String, color: Color) -> void:
	_metric_row(_telemetry, key, caption)
	var meter := _meter(color)
	meter.value = float(state.get(key))
	meter.tooltip_text = _line("Game points out of 100", "نقاط اللعب من 100")
	_gauge_bars[key] = meter
	_telemetry.add_child(meter)


func _metric_row(parent: Control, key: String, caption: String, color: Color = INK) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	var descriptor := _label(caption, 12, MUTED)
	descriptor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(descriptor)
	var value := _label("—", 12, color, false)
	value.layout_direction = Control.LAYOUT_DIRECTION_LTR
	value.text_direction = Control.TEXT_DIRECTION_LTR
	_metric_labels[key] = value
	row.add_child(value)


func _add_slider(parent: Control, key: String, caption: String, unit: String, lower: float, upper: float,
		step: float, current: float, setter: Callable) -> void:
	var value_label := _label("%s · %.0f %s" % [caption, current, unit], 12, AMBER)
	parent.add_child(value_label)
	var slider := HSlider.new()
	slider.name = key.to_pascal_case() + "Slider"
	slider.min_value = lower
	slider.max_value = upper
	slider.step = step
	slider.value = current
	slider.custom_minimum_size.y = 20
	slider.tooltip_text = caption
	_style_slider(slider)
	slider.value_changed.connect(func(value: float) -> void:
		setter.call(value)
		value_label.text = "%s · %.0f %s" % [caption, value, unit]
	)
	parent.add_child(slider)
	if key == "drawdown":
		_drawdown_slider = slider
		_drawdown_label = value_label


func _update_readouts(delta: float) -> void:
	if not is_instance_valid(_status):
		return
	_update_status()
	if is_instance_valid(_drawdown_slider) and _drawdown_slider.is_inside_tree():
		var max_drawdown := minf(2000.0, state.reservoir_pressure)
		if _drawdown_slider.max_value != max_drawdown:
			_drawdown_slider.max_value = max_drawdown
		if absf(_drawdown_slider.value - state.drawdown) >= _drawdown_slider.step:
			_drawdown_slider.set_value_no_signal(state.drawdown)
		_drawdown_label.text = _line("Drawdown · %.0f psi", "فرق الضغط · %.0f psi") % state.drawdown

	for key: String in _gauge_bars:
		var bar: ProgressBar = _gauge_bars[key]
		var points := float(state.get(key))
		bar.value = lerpf(bar.value, points, minf(delta * 8.0, 1.0))
		_set_readout(key, "%.0f / 100" % points)

	var preview: bool = state.stage >= 3 and state.stage < 8
	var oil: float = state.preview_oil_rate if preview else state.oil_rate
	var water: float = state.preview_water_rate if preview else state.water_rate
	var cut: float = state.preview_water_cut if preview else state.water_cut
	_set_readout("oil", "%.0f bbl/d" % oil)
	_set_readout("water", "%.0f bbl/d" % water)
	_set_readout("cut", "%.1f%%" % cut)
	_set_readout("sand", "%.0f / 100" % state.sand_risk)
	_set_readout("cost", "USD %.0fk" % state.cost)
	_set_readout("cumulative", "%.2f bbl" % state.cumulative_oil)
	_set_readout("reservoir", "%.0f psi" % state.reservoir_pressure)
	_set_readout("pwf", "%.0f psi" % state.pwf)
	_set_readout("drawdown", "%.0f psi" % state.drawdown)
	_set_readout("drawdown_limit", "%.0f psi" % state.critical_drawdown())
	_set_readout("productivity", "%.2f bbl/d/psi" % state.productivity_index)
	_set_readout("loss", "%.0f psi" % state.pressure_loss)
	_set_readout("cone", "%.0f%%" % (state.cone_height * 100.0))
	_set_readout("liquid", "%.0f bbl/d" % (oil + water))
	_set_readout("elapsed", "%.1f min" % (state.elapsed / 60.0))
	_set_readout("hydraulics", "%.0f psi" % state.control_pressure)
	_set_readout("sssv_status", _line("Open", "مفتوحة") if state.valve_open else _line("Closed", "مغلقة"))
	var installed := 0
	for component: Array in COMPONENTS:
		var key: String = component[0]
		var present: bool = state.equipment.get(key, false)
		if present:
			installed += 1
		if _equipment_labels.has(key):
			var label: Label = _equipment_labels[key]
			var caption := ("✓  " if present else "○  ") + _line(component[1], component[2])
			if label.text != caption:
				label.text = caption
				label.add_theme_color_override("font_color", MINT if present else MUTED)
	_set_readout("equipment_count", "%d / %d" % [installed, COMPONENTS.size()])


func _update_status() -> void:
	var caption := _line("Completion in progress", "أعمال الإكمال جارية")
	var color := INK
	var preview := state.stage >= 3 and state.stage < 8
	if state.emergency == "active":
		caption = _line("Emergency active", "حالة طوارئ")
		color = DANGER
	elif state.emergency == "secured":
		caption = _line("Well secured", "البئر مؤمّنة")
		color = MINT
	elif state.producing and state.production_path_open():
		caption = _line("Controlled production", "إنتاج خاضع للتحكّم")
		color = MINT
	elif state.producing:
		caption = _line("Flow path isolated", "مسار التدفق معزول")
		color = AMBER
	elif state.stage == 1 and not state.equipment["casing"]:
		caption = _line("Wellbore instability", "جدار البئر غير مستقر")
		color = AMBER
	elif preview and state.direct_water:
		caption = _line("Direct water entry", "دخول مياه مباشر")
		color = DANGER
	elif preview and state.has_breakthrough:
		caption = _line("Water breakthrough", "وصول الماء إلى الثقوب")
		color = DANGER
	elif preview:
		caption = _line("Reservoir test preview", "معاينة اختبار المكمن")
		color = AMBER
	if _status.text != caption:
		_status.text = caption
		_status.add_theme_color_override("font_color", color)


func _set_readout(key: String, value: String) -> void:
	if _metric_labels.has(key):
		var label: Label = _metric_labels[key]
		label.text = value


func _line(en: String, ar: String) -> String:
	return ar if _ar() else en


func _ar() -> bool:
	return String(settings.get("language", "en")) == "ar"


func _engineering() -> bool:
	return state != null and state.mode == "engineering"


func _panel(parent: Control, left: float, top: float, right: float, bottom: float,
		offsets: Vector4, padding: int = 13) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	panel.offset_left = offsets.x
	panel.offset_top = offsets.y
	panel.offset_right = offsets.z
	panel.offset_bottom = offsets.w
	panel.add_theme_stylebox_override("panel", _box(PANEL, EDGE, 1, padding, 6))
	return panel


func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	var scrollbar := scroll.get_v_scroll_bar()
	scrollbar.add_theme_stylebox_override("scroll", _box(Color("#172a33"), EDGE, 0, 2, 3))
	scrollbar.add_theme_stylebox_override("grabber", _box(Color("#46636e"), EDGE, 0, 2, 3))
	scrollbar.add_theme_stylebox_override("grabber_highlight", _box(Color("#658791"), EDGE, 0, 2, 3))
	scrollbar.add_theme_stylebox_override("grabber_pressed", _box(MINT, EDGE, 0, 2, 3))
	parent.add_child(scroll)
	return scroll


func _column(parent: Control, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", separation)
	parent.add_child(column)
	return column


func _meter(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5.0
	bar.add_theme_stylebox_override("background", _box(Color("#233d47"), Color.TRANSPARENT, 0, 0, 3))
	bar.add_theme_stylebox_override("fill", _box(color, Color.TRANSPARENT, 0, 0, 3))
	return bar


func _label(caption: String, size: int, color: Color, wrap: bool = true, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = caption
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _bold_font if bold else _regular_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(caption: String, primary: bool = false, width: float = 0.0) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(width, 42.0)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font", _bold_font if primary else _regular_font)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#181c1c") if primary else INK)
	button.add_theme_color_override("font_hover_color", Color("#12191b") if primary else INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_focus_color", Color("#12191b") if primary else INK)
	button.add_theme_stylebox_override("normal", _box(AMBER if primary else Color("#182c35"), AMBER if primary else EDGE, 1, 8, 4))
	button.add_theme_stylebox_override("hover", _box(Color("#f5c67b") if primary else Color("#263f48"), AMBER, 1, 8, 4))
	button.add_theme_stylebox_override("pressed", _box(Color("#304c55"), MINT, 1, 8, 4))
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, MINT, 2, 8, 4))
	return button


func _style_slider(slider: Slider) -> void:
	slider.add_theme_stylebox_override("slider", _box(Color("#25404a"), EDGE, 1, 3, 3))
	slider.add_theme_stylebox_override("grabber_area", _box(Color("#b38449"), Color.TRANSPARENT, 0, 3, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", _box(AMBER, Color.TRANSPARENT, 0, 3, 3))


func _compact_font(latin: Font, arabic: Font) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = arabic if _ar() else latin
	variation.spacing_top = -5
	variation.spacing_bottom = -5
	if _ar():
		var fallback := FontVariation.new()
		fallback.base_font = latin
		fallback.spacing_top = -5
		fallback.spacing_bottom = -5
		variation.fallbacks = [fallback]
	return variation


func _box(color: Color, border: Color, border_width: int, padding: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
