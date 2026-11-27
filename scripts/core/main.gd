extends Node

var settings: Dictionary
var world: WellWorld
var state: WellState
var mission: MissionHUD
var page_name := "menu"

var _ui: Control
var _front: FrontScreen
var _overlay: Control
var _guide: CharacterGuide
var _audio: GameAudio
var _subtitle: PanelContainer
var _subtitle_label: Label
var _subtitle_life := 0.0
var _idle := 0.0
var _attract := false
var _camera_drag := false
var _camera_pan := false
var _return_page := "menu"
var _current_mode := "exhibition"
var _last_dialogue := ""
var _pending_dialogue := false
var _first_oil_time := 0.0
var _quitting := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	settings = Preferences.load_settings()
	world = WellWorld.new()
	world.name = "WellWorld"
	add_child(world)
	_audio = GameAudio.new()
	_audio.name = "GameAudio"
	add_child(_audio)

	var layer := CanvasLayer.new()
	layer.name = "InterfaceLayer"
	add_child(layer)
	_ui = Control.new()
	_ui.name = "Interface"
	_ui.theme = UITheme.create()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_settings()
	show_menu()


func show_menu() -> void:
	_clear_overlay()
	_clear_mission()
	_idle = 0.0
	_attract = false
	_return_page = "menu"
	page_name = "menu"
	world.reset_world()
	world.set_mode(false)
	world.show_stage(-1, settings.reduced_motion)
	_audio.pause_audio(false)
	_audio.set_stage(-1)
	_set_front()


func start_game(mode: String) -> void:
	_clear_overlay()
	_clear_mission()
	_clear_front()
	_current_mode = "engineering" if mode == "engineering" else "exhibition"
	page_name = "mission"
	_return_page = "mission"
	_idle = 0.0
	_attract = false
	state = WellState.new()
	state.reset(_current_mode)
	world.reset_world()
	world.set_mode(_current_mode == "engineering")
	_audio.pause_audio(false)
	mission = MissionHUD.new()
	mission.name = "MissionHUD"
	mission.configure(state, settings)
	_mount(mission)
	_add_dialogue()
	mission.stage_changed.connect(_on_stage)
	mission.decision_result.connect(_on_decision)
	mission.dialogue_changed.connect(_on_dialogue)
	mission.requested.connect(_handle)
	mission.start()


func open_page(name: String) -> void:
	var previous := page_name
	_clear_overlay()
	_idle = 0.0
	_attract = false
	_return_page = previous if previous in ["menu", "mission", "pause"] else _return_page
	page_name = name
	if is_instance_valid(_front):
		_front.hide()
	if is_instance_valid(mission):
		mission.hide()
		world.set_paused(name != "inspect_well")
		_audio.pause_audio(true)
		_guide.hide()
		_subtitle.hide()

	match name:
		"settings":
			var preferences := SettingsPage.new()
			preferences.name = "SettingsPage"
			preferences.changed.connect(change_setting)
			preferences.closed.connect(close_page)
			_mount_overlay(preferences)
			preferences.configure(settings)
		"encyclopedia":
			var browser := EquipmentBrowser.new()
			browser.name = "EquipmentBrowser"
			browser.closed.connect(close_page)
			browser.configure(settings)
			_mount_overlay(browser)
			if is_instance_valid(mission):
				var keys := {2: "cement", 3: "perforations", 5: "screen", 6: "packer", 7: "sssv", 8: "tree"}
				if keys.has(state.stage):
					browser.show_component(keys[state.stage])
		"pause":
			_build_pause()
		"about":
			_build_about()
		"credits":
			_build_credits()
		"report":
			_build_report()
		"inspect_well":
			_build_inspection()
		_:
			close_page()


func close_page() -> void:
	var previous := page_name
	_clear_overlay()
	if not is_instance_valid(mission):
		page_name = "menu"
		_return_page = "menu"
		_front.show()
		return
	if previous != "pause" and _return_page == "pause":
		page_name = "pause"
		_return_page = "mission"
		_build_pause()
		return
	page_name = "mission"
	_return_page = "mission"
	_idle = 0.0
	world.set_paused(false)
	_audio.pause_audio(false)
	if _pending_dialogue:
		_audio.say(state.stage, settings.language, _last_dialogue)
		_pending_dialogue = false
	mission.show()
	_guide.show()
	_subtitle.visible = settings.subtitles and _subtitle_life > 0.0
	if previous == "inspect_well":
		world.set_mode(_current_mode == "engineering")
		world.show_stage(state.stage, settings.reduced_motion)


func change_setting(key: String, value: Variant) -> void:
	if not settings.has(key):
		return
	settings[key] = value
	Preferences.save(settings)
	_apply_settings()
	if key == "language":
		if is_instance_valid(_front):
			_set_front()
		if is_instance_valid(mission):
			mission.refresh_locale()
		if page_name == "settings":
			open_page("settings")
	elif key == "reduced_motion":
		world.set_reduced_motion(settings.reduced_motion)


func _apply_settings() -> void:
	var mode := Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
	if not DisplayServer.get_name() == "headless" and get_window().mode != mode:
		get_window().mode = mode
	_audio.apply_settings(settings)
	world.set_language(_arabic())
	world.set_quality(settings.quality, settings.shadows)
	if is_instance_valid(_guide):
		_guide.set_reduced(settings.reduced_motion)
		_subtitle.visible = page_name == "mission" and settings.subtitles and _subtitle_life > 0.0


func _process(delta: float) -> void:
	_idle += delta
	if page_name == "mission" and is_instance_valid(mission):
		mission.tick(delta)
		if is_instance_valid(mission):
			world.update_well(state, delta)
			_guide.update_conditions(state.cone_height, state.direct_water, state.sand_risk, bool(state.equipment.get("screen", false)))
			_update_oily(delta)
		_subtitle_life = maxf(0.0, _subtitle_life - delta)
		if _subtitle_life == 0.0:
			_subtitle.hide()
	elif page_name == "menu" and is_instance_valid(_front):
		_front.visible = not _attract
	var may_attract: bool = not is_instance_valid(mission) or page_name == "mission" and state.stage == 10
	if not _attract and may_attract and settings.attract_seconds > 0 and _idle >= settings.attract_seconds:
		_enter_attract()


func _enter_attract() -> void:
	show_menu()
	_attract = true
	_front.hide()
	_build_attract()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event.is_pressed():
		_idle = 0.0
	if _attract and event.is_pressed():
		_attract = false
		_clear_overlay()
		_front.show()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			change_setting("fullscreen", not settings.fullscreen)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and page_name != "menu":
			if page_name == "mission":
				open_page("pause")
			else:
				close_page()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_camera_drag = false
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_camera_pan = false


func _unhandled_input(event: InputEvent) -> void:
	var engineering_camera := page_name == "inspect_well" or page_name == "mission" and _current_mode == "engineering"
	if not engineering_camera:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_camera_drag = true
			MOUSE_BUTTON_RIGHT:
				_camera_pan = true
			MOUSE_BUTTON_WHEEL_UP:
				world.zoom(1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				world.zoom(-1.0)
	elif event is InputEventMouseMotion:
		if _camera_drag:
			world.orbit(event.relative)
		elif _camera_pan:
			world.pan(event.relative)


func _handle(action: String) -> void:
	match action:
		"exhibition", "engineering":
			start_game(action)
		"menu", "change_mode":
			show_menu()
		"restart":
			start_game(_current_mode)
		"settings", "encyclopedia", "credits", "about", "report", "inspect_well", "pause":
			open_page(action)
		"fullscreen":
			change_setting("fullscreen", not settings.fullscreen)
		"language":
			change_setting("language", "en" if _arabic() else "ar")
		"exit":
			_quit()
		_:
			pass


func _on_stage(index: int) -> void:
	_first_oil_time = 0.0
	_place_guide()
	world.show_stage(index, settings.reduced_motion)
	_guide.show_stage(index)
	_audio.set_stage(index)


func _on_decision(correct: bool) -> void:
	_guide.react(correct)
	_audio.play_feedback(correct)
	if correct and state.stage == 8:
		_first_oil_time = 0.001


func _on_dialogue(text: String, index: int) -> void:
	_last_dialogue = text
	_subtitle_label.text = text
	_subtitle_life = 0.0
	if not text.is_empty():
		_subtitle_life = maxf(_audio.voice_duration(index, settings.language) + 0.35, clampf(text.length() * 0.056, 4.0, 12.0))
	_subtitle.visible = page_name == "mission" and settings.subtitles and _subtitle_life > 0.0
	if page_name == "mission":
		_audio.say(index, settings.language, text)
	else:
		_pending_dialogue = true


func _add_dialogue() -> void:
	_guide = CharacterGuide.new()
	_guide.name = "CharacterGuide"
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_guide)
	_place_guide()
	_guide.set_reduced(settings.reduced_motion)
	_audio.speaking_changed.connect(_guide.set_talking)

	_subtitle = PanelContainer.new()
	_subtitle.name = "Subtitles"
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.add_theme_stylebox_override("panel", UITheme.box(Color(0.035, 0.10, 0.13, 0.90), UITheme.BORDER, 10, 8))
	_ui.add_child(_subtitle)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.offset_left = -254
	_subtitle.offset_right = 254
	_subtitle.offset_top = -79
	_subtitle.offset_bottom = -25
	_subtitle_label = UITheme.wrap(UITheme.label("", 15, UITheme.TEXT, true))
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_child(_subtitle_label)
	_subtitle.hide()


func _set_front() -> void:
	_clear_front()
	_front = FrontScreen.new()
	_front.name = "FrontScreen"
	_front.requested.connect(_handle)
	_ui.add_child(_front)
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.build(_arabic())
	_front.visible = page_name == "menu"
	if is_instance_valid(_overlay):
		_ui.move_child(_front, 0)
	if not settings.reduced_motion:
		_front.modulate.a = 0.0
		_front.create_tween().tween_property(_front, "modulate:a", 1.0, 0.28)


func _clear_front() -> void:
	if is_instance_valid(_front):
		_dispose(_front)
		_front = null


func _clear_mission() -> void:
	_pending_dialogue = false
	if is_instance_valid(mission):
		_dispose(mission)
		_dispose(_guide)
		_dispose(_subtitle)
		mission = null
		_guide = null
		_subtitle = null
	state = null


func _clear_overlay() -> void:
	if is_instance_valid(_overlay):
		_dispose(_overlay)
		_overlay = null


func _dispose(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


func _mount(view: Control) -> void:
	_ui.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _mount_overlay(view: Control) -> void:
	_overlay = view
	_mount(view)


func _arabic() -> bool:
	return settings.language == "ar"


func _tr(english: String, arabic: String) -> String:
	return arabic if _arabic() else english


func _dialog_panel(node_name: String, title: String, caption: String, width: float = 520.0) -> VBoxContainer:
	var view := Control.new()
	view.name = node_name
	view.layout_direction = Control.LAYOUT_DIRECTION_RTL if _arabic() else Control.LAYOUT_DIRECTION_LTR
	_mount_overlay(view)
	var veil := ColorRect.new()
	veil.color = Color(0.016, 0.045, 0.056, 0.81)
	view.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	view.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.BORDER, 16, 22))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	if not caption.is_empty():
		column.add_child(UITheme.label(caption, 12, UITheme.MINT, true))
	column.add_child(UITheme.label(title, 28, UITheme.TEXT, true))
	return column


func _paragraph(parent: Control, value: String, color: Color = UITheme.MUTED) -> void:
	var paragraph := UITheme.wrap(UITheme.label(value, 15, color))
	paragraph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(paragraph)


func _dialog_button(parent: Control, label: String, action: Callable, primary := false) -> Button:
	var button := UITheme.button(label, primary)
	button.pressed.connect(action)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button


func _build_pause() -> void:
	var column := _dialog_panel("PausePage", _tr("Mission paused", "المهمة متوقفة مؤقتًا"),
		_tr("WELL GUARDIAN", "حارس البئر"), 400)
	var resume := _dialog_button(column, _tr("Resume", "استئناف"), close_page, true)
	resume.name = "Resume"
	resume.call_deferred("grab_focus")
	_dialog_button(column, _tr("Settings", "الإعدادات"), open_page.bind("settings")).name = "Settings"
	_dialog_button(column, _tr("Inspect equipment", "فحص المعدات"), open_page.bind("encyclopedia")).name = "Equipment"
	_dialog_button(column, _tr("Restart mission", "إعادة المهمة"), start_game.bind(_current_mode)).name = "Restart"
	_dialog_button(column, _tr("Main menu", "القائمة الرئيسية"), show_menu).name = "Menu"


func _build_about() -> void:
	var column := _dialog_panel("AboutPage", _tr("About WELL GUARDIAN", "عن حارس البئر"),
		_tr("GAMIFIED WELL COMPLETION SIMULATION", "محاكاة تعليمية لإكمال الآبار"))
	_paragraph(column, _tr(
		"Prepare a drilled oil well for controlled production. Stabilize the bore, choose where the reservoir enters the well, and establish an isolated flow path from the reservoir to the surface.",
		"جهّز بئرًا نفطيًا محفورًا للإنتاج المنضبط. ادعم جدار البئر، واختر موضع دخول موائع المكمن، وأنشئ مسار تدفق معزولًا من المكمن إلى السطح."
	))
	_paragraph(column, _tr(
		"Think of a well like an artery: both need support and controlled flow. The analogy is a learning aid. The well also needs solids control and mechanical safety barriers.",
		"تخيّل البئر مثل الشريان، فكلاهما يحتاج إلى دعم وتدفق منضبط. هذا تشبيه تعليمي. ويحتاج البئر أيضًا إلى التحكم في الرمال وحواجز أمان ميكانيكية."
	))
	_paragraph(column, _tr(
		"The model uses one oil reservoir over formation water, without a gas cap. Calculated rates and equipment responses represent an educational scenario.",
		"يمثّل النموذج مكمنًا نفطيًا واحدًا فوق مياه التكوين دون غطاء غازي. معدلات الإنتاج واستجابات المعدات محسوبة لسيناريو تعليمي."
	))
	_dialog_button(column, _tr("Back", "رجوع"), close_page, true).call_deferred("grab_focus")


func _build_credits() -> void:
	var column := _dialog_panel("CreditsPage", _tr("Project credits", "فريق العمل"),
		_tr("WELL GUARDIAN", "حارس البئر"))
	var branding := ConfigFile.new()
	if branding.load(FrontScreen.BRANDING_PATH) == OK:
		var labels := {
			"university": _tr("University", "الجامعة"),
			"college": _tr("College", "الكلية"),
			"department": _tr("Department", "القسم"),
			"supervisor": _tr("Supervisor", "المشرف"),
			"team_members": _tr("Team", "الفريق"),
		}
		for key: String in labels:
			var detail := str(branding.get_value("identity", key, ""))
			if not detail.is_empty():
				column.add_child(UITheme.label(labels[key], 12, UITheme.MINT, true))
				_paragraph(column, detail, UITheme.TEXT)
	_paragraph(column, _tr("Built with Godot Engine. Fonts are Open Sans and Noto Sans Arabic.", "طُوِّر باستخدام محرك Godot. الخطوط Open Sans وNoto Sans Arabic."))
	_paragraph(column, _tr("Project artwork, models and sound were made for this simulation. See ASSET_CREDITS.md for details.", "أُعدّت رسوم المشروع ونماذجه وأصواته لهذه المحاكاة. للتفاصيل، راجع ملف ASSET_CREDITS.md."))
	_dialog_button(column, _tr("Back", "رجوع"), close_page, true).call_deferred("grab_focus")


func _build_report() -> void:
	var column := _dialog_panel("EngineeringReport", _tr("Engineering report", "التقرير الهندسي"),
		_tr("MISSION RESULTS", "نتائج المهمة"), 610)
	var metrics := GridContainer.new()
	metrics.columns = 3
	metrics.add_theme_constant_override("h_separation", 11)
	metrics.add_theme_constant_override("v_separation", 8)
	column.add_child(metrics)

	_metric(metrics, _tr("Well integrity", "سلامة البئر"), "%d / 100" % roundi(state.integrity))
	_metric(metrics, _tr("Safety", "الأمان"), "%d / 100" % roundi(state.safety))
	_metric(metrics, _tr("Production efficiency", "كفاءة الإنتاج"), "%d / 100" % roundi(state.efficiency))
	_metric(metrics, _tr("Cumulative oil", "النفط التراكمي"), "%.2f bbl" % state.cumulative_oil)
	_metric(metrics, _tr("Simulated elapsed time", "الزمن المحاكى"), "%.2f h" % (state.elapsed / 3600.0))
	_metric(metrics, _tr("Current liquid rate", "معدل السوائل الحالي"), "%.1f bbl/d" % (state.oil_rate + state.water_rate))
	_metric(metrics, _tr("Mistakes", "الأخطاء"), str(state.mistakes))
	_metric(metrics, _tr("Retries", "إعادات المحاولة"), str(state.retries))
	_metric(metrics, _tr("Achievements", "الإنجازات"), str(state.achievements.size()))
	_paragraph(column, _tr(
		"Scores are game points. Cumulative oil is integrated over simulated production time. Current rates reflect the valve state.",
		"هذه الدرجات نقاط في اللعبة. يُحسب النفط التراكمي على مدى زمن الإنتاج المحاكى. وتعكس المعدلات الحالية وضع الصمامات."
	))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 9)
	column.add_child(bar)
	_dialog_button(bar, _tr("Back to results", "العودة إلى النتائج"), close_page, true).call_deferred("grab_focus")
	_dialog_button(bar, _tr("Inspect well", "فحص البئر"), open_page.bind("inspect_well"))


func _metric(grid: GridContainer, name_label: String, value: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.box(Color("#142e35"), UITheme.BORDER, 9, 9))
	grid.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	card.add_child(stack)
	stack.add_child(UITheme.label(name_label, 12, UITheme.MUTED))
	stack.add_child(UITheme.label(value, 18, UITheme.TEXT, true))


func _build_inspection() -> void:
	mission.hide()
	world.set_mode(true)
	world.show_stage(10, settings.reduced_motion)
	var panel := PanelContainer.new()
	panel.name = "WellInspection"
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.BORDER, 12, 10))
	_overlay = panel
	_ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = 14
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	panel.add_child(toolbar)
	var title := UITheme.label(_tr("Completed well", "البئر المكتمل"), 17, UITheme.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(title)
	_dialog_button(toolbar, "−", world.zoom.bind(-1.0)).tooltip_text = _tr("Zoom out", "تصغير")
	_dialog_button(toolbar, "+", world.zoom.bind(1.0)).tooltip_text = _tr("Zoom in", "تكبير")
	_dialog_button(toolbar, _tr("Equipment", "المعدات"), open_page.bind("encyclopedia"))
	_dialog_button(toolbar, _tr("Back", "رجوع"), close_page, true).call_deferred("grab_focus")


func _build_attract() -> void:
	var column := _dialog_panel("AttractScreen", _tr("WELL GUARDIAN", "حارس البئر"),
		_tr("GAMIFIED WELL COMPLETION SIMULATION", "محاكاة تعليمية لإكمال الآبار"), 485)
	_paragraph(column, _tr("Complete the well. Protect the environment. Deliver the oil.",
		"أكمل البئر. احمِ البيئة. أوصل النفط إلى السطح."))
	_dialog_button(column, _tr("Tap or press any key to begin", "المس الشاشة أو اضغط أي مفتاح للبدء"), func() -> void:
		_attract = false
		_clear_overlay()
		_front.show()
	, true)


func _place_guide() -> void:
	_guide.set_anchor(SIDE_LEFT, 0.36)
	_guide.set_anchor(SIDE_RIGHT, 0.36)
	_guide.set_anchor(SIDE_TOP, 0.79)
	_guide.set_anchor(SIDE_BOTTOM, 0.79)
	_guide.offset_left = -88
	_guide.offset_right = 104
	_guide.offset_top = -96
	_guide.offset_bottom = 62
	_guide.scale = Vector2.ONE


func _update_oily(delta: float) -> void:
	if _first_oil_time == 0.0 or settings.reduced_motion or state.stage != 8:
		return
	_first_oil_time += delta
	if _first_oil_time < 5.75:
		var center := world.get_character_anchor() * _ui.size / get_viewport().get_visible_rect().size
		var size_limit := Vector2(300, 100)
		center = center.clamp(size_limit, _ui.size - Vector2(257, 102))
		var destination := center + Vector2(-50, -97)
		_guide.position = _guide.position.lerp(destination, 1.0 - exp(-8.0 * delta))
		_guide.scale = _guide.scale.lerp(Vector2(0.62, 0.62), 1.0 - exp(-6.0 * delta))
	else:
		_first_oil_time = 0.0
		_place_guide()


func _quit() -> void:
	if _quitting:
		return
	_quitting = true
	_audio.shutdown()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(_audio):
		_quit()
