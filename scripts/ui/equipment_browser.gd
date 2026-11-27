class_name EquipmentBrowser
extends Control

signal closed

const CATALOG := preload("res://resources/equipment_catalog.tres")
const BACKGROUND := Color("071418")
const SURFACE_RAISED := Color("183238")
const SECTION_TITLES := {
	"function": ["What it does", "الوظيفة"],
	"operation": ["How it works", "آلية العمل"],
	"failure": ["If it fails", "أثر العطل"],
	"technical": ["Engineering detail", "التفاصيل الهندسية"],
}

var _settings: Dictionary = {}
var _selected_key := "casing"
var _component_buttons: Dictionary = {}
var _section_values: Dictionary = {}
var _localized_text: Dictionary = {}
var _localized_tooltips: Dictionary = {}
var _component_group := ButtonGroup.new()
var _component_title: Label
var _detail_scroll: ScrollContainer
var _technical_section: VBoxContainer
var _viewport_container: SubViewportContainer
var _view: EquipmentView
var _dragging := false
var _active_touch := -1
var _arabic := false


func configure(settings: Dictionary) -> void:
	_settings = settings
	if is_node_ready():
		refresh_locale()


func refresh_locale() -> void:
	if not is_node_ready():
		return
	_arabic = _settings.get("language", "en") == "ar"
	layout_direction = LAYOUT_DIRECTION_RTL if _arabic else LAYOUT_DIRECTION_LTR
	for control: Control in _localized_text:
		control.text = _translate(_localized_text[control])
	for control: Control in _localized_tooltips:
		control.tooltip_text = _translate(_localized_tooltips[control])
	for key: String in _component_buttons:
		var button: Button = _component_buttons[key]
		var entry: Dictionary = CATALOG.components[key]
		button.text = _translate(entry.get("short_name", entry["name"]))
		button.tooltip_text = _translate(entry["name"])
	_view.set_reduced_motion(bool(_settings.get("reduced_motion", false)))
	_refresh_information()


func show_component(key: String) -> void:
	if key == "perforation":
		key = "perforations"
	if not CATALOG.components.has(key):
		return
	_selected_key = key
	if not is_node_ready():
		return
	_view.show_component(key)
	_refresh_information()
	_detail_scroll.scroll_vertical = 0


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = BACKGROUND
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 28)
	margins.add_theme_constant_override("margin_right", 28)
	margins.add_theme_constant_override("margin_top", 22)
	margins.add_theme_constant_override("margin_bottom", 22)
	add_child(margins)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 15)
	margins.add_child(page)
	_build_header(page)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 13)
	page.add_child(columns)
	_build_component_list(columns)
	_build_viewer(columns)
	_build_information(columns)

	refresh_locale()
	show_component(_selected_key)


func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	parent.add_child(header)

	var title := UITheme.label("", 30, UITheme.TEXT, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	_localized_text[title] = ["Equipment encyclopedia", "موسوعة المعدات"]

	var back := _button("", Vector2(115, 43))
	header.add_child(back)
	_localized_text[back] = ["Back", "رجوع"]
	back.pressed.connect(func() -> void: closed.emit())
	back.grab_focus.call_deferred()


func _build_component_list(parent: HBoxContainer) -> void:
	var panel := _panel(Vector2(226, 0), 9)
	parent.add_child(panel)

	var scrolling := ScrollContainer.new()
	scrolling.follow_focus = true
	scrolling.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scrolling)

	var components := VBoxContainer.new()
	components.size_flags_horizontal = SIZE_EXPAND_FILL
	components.add_theme_constant_override("separation", 4)
	scrolling.add_child(components)
	for key: String in CATALOG.components:
		var button := _button("", Vector2(0, 42))
		button.toggle_mode = true
		button.button_group = _component_group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(show_component.bind(key))
		components.add_child(button)
		_component_buttons[key] = button


func _build_viewer(parent: HBoxContainer) -> void:
	var panel := _panel(Vector2(335, 0), 9)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.4
	parent.add_child(panel)

	var viewer_panel := VBoxContainer.new()
	viewer_panel.add_theme_constant_override("separation", 8)
	panel.add_child(viewer_panel)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.focus_mode = FOCUS_ALL
	_viewport_container.size_flags_vertical = SIZE_EXPAND_FILL
	_viewport_container.gui_input.connect(_on_viewer_input)
	_localized_tooltips[_viewport_container] = [
		"Drag to rotate. Scroll to zoom. Use the arrow keys while the model has keyboard focus.",
		"اسحب لتدوير النموذج ومرّر للتقريب. استخدم مفاتيح الأسهم عندما يكون التركيز على النموذج.",
	]
	viewer_panel.add_child(_viewport_container)

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport_container.add_child(viewport)

	_view = EquipmentView.new()
	viewport.add_child(_view)

	var camera_controls := HBoxContainer.new()
	camera_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	camera_controls.layout_direction = LAYOUT_DIRECTION_LTR
	camera_controls.add_theme_constant_override("separation", 6)
	viewer_panel.add_child(camera_controls)
	_viewer_button(camera_controls, "←", ["Rotate left", "تدوير لليسار"], _view.orbit.bind(Vector2(-42, 0)))
	_viewer_button(camera_controls, "→", ["Rotate right", "تدوير لليمين"], _view.orbit.bind(Vector2(42, 0)))
	_viewer_button(camera_controls, "−", ["Zoom out", "تصغير"], _view.zoom.bind(-1.0))
	_viewer_button(camera_controls, "+", ["Zoom in", "تكبير"], _view.zoom.bind(1.0))

	var cutaway := _button("", Vector2(100, 42))
	cutaway.toggle_mode = true
	cutaway.button_pressed = true
	cutaway.toggled.connect(_view.set_cutaway)
	camera_controls.add_child(cutaway)
	_localized_text[cutaway] = ["Cutaway", "مقطع داخلي"]

	var replay := _button("", Vector2(100, 42))
	replay.pressed.connect(_view.replay_animation)
	camera_controls.add_child(replay)
	_localized_text[replay] = ["Replay", "إعادة العرض"]

	var hint := UITheme.label("", 13, UITheme.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	viewer_panel.add_child(hint)
	_localized_text[hint] = ["Drag to rotate · Scroll to zoom", "اسحب للتدوير · مرّر للتقريب"]


func _build_information(parent: HBoxContainer) -> void:
	var panel := _panel(Vector2(340, 0), 16)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(panel)

	var information := VBoxContainer.new()
	information.add_theme_constant_override("separation", 12)
	panel.add_child(information)

	_component_title = UITheme.label("", 22, UITheme.TEXT, true)
	_component_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_component_title.add_theme_constant_override("line_spacing", -10)
	information.add_child(_component_title)

	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", 5)
	information.add_child(levels)
	var level_group := ButtonGroup.new()
	for engineering: bool in [false, true]:
		var option := _button("", Vector2(0, 40))
		option.size_flags_horizontal = SIZE_EXPAND_FILL
		option.toggle_mode = true
		option.button_group = level_group
		option.set_pressed_no_signal(not engineering)
		option.pressed.connect(_set_engineering_detail.bind(engineering))
		levels.add_child(option)
		_localized_text[option] = ["Engineering", "هندسي"] if engineering else ["Beginner", "مبسّط"]

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	information.add_child(_detail_scroll)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 13)
	_detail_scroll.add_child(details)
	for key: String in SECTION_TITLES:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 4)
		details.add_child(section)

		var heading := UITheme.label("", 15, UITheme.GOLD, true)
		section.add_child(heading)
		_localized_text[heading] = SECTION_TITLES[key]

		var value := UITheme.label("", 16, UITheme.TEXT)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.add_theme_constant_override("line_spacing", -8)
		section.add_child(value)
		_section_values[key] = value

		if key == "technical":
			_technical_section = section
			section.hide()


func _set_engineering_detail(engineering: bool) -> void:
	_technical_section.visible = engineering
	if not engineering:
		_detail_scroll.scroll_vertical = 0


func _refresh_information() -> void:
	var entry: Dictionary = CATALOG.components[_selected_key]
	_component_title.text = _translate(entry["name"])
	for key: String in _section_values:
		var value: Label = _section_values[key]
		value.text = _translate(entry[key])
	var button: Button = _component_buttons[_selected_key]
	button.button_pressed = true


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_viewer_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = event.pressed
				if event.pressed:
					_viewport_container.grab_focus()
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_view.zoom(1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_view.zoom(-1.0)
			_:
				return
	elif event is InputEventMouseMotion and _dragging:
		_view.orbit(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed and _active_touch < 0:
			_active_touch = event.index
		elif not event.pressed and event.index == _active_touch:
			_active_touch = -1
	elif event is InputEventScreenDrag and event.index == _active_touch:
		_view.orbit(event.relative)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT:
				_view.orbit(Vector2(-28, 0))
			KEY_RIGHT:
				_view.orbit(Vector2(28, 0))
			KEY_UP:
				_view.orbit(Vector2(0, -28))
			KEY_DOWN:
				_view.orbit(Vector2(0, 28))
			KEY_EQUAL, KEY_KP_ADD, KEY_PLUS:
				_view.zoom(1.0)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_view.zoom(-1.0)
			_:
				return
	else:
		return
	_viewport_container.accept_event()


func _panel(minimum: Vector2, padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.BORDER, 10, padding))
	return panel


func _viewer_button(parent: HBoxContainer, caption: String, description: Array, action: Callable) -> void:
	var button := _button(caption, Vector2(44, 42))
	button.add_theme_font_size_override("font_size", 19)
	_localized_tooltips[button] = description
	button.pressed.connect(action)
	parent.add_child(button)


func _button(caption: String, minimum: Vector2) -> Button:
	var button := UITheme.button(caption)
	button.custom_minimum_size = minimum
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_pressed_color", UITheme.GOLD)
	button.add_theme_stylebox_override("normal", _button_style(BACKGROUND, UITheme.BORDER))
	button.add_theme_stylebox_override("hover", _button_style(SURFACE_RAISED, UITheme.MINT))
	button.add_theme_stylebox_override("pressed", _button_style(SURFACE_RAISED, UITheme.GOLD))
	button.add_theme_stylebox_override("hover_pressed", _button_style(SURFACE_RAISED, UITheme.GOLD))
	button.add_theme_stylebox_override("disabled", _button_style(UITheme.PANEL, UITheme.BORDER))
	return button


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := UITheme.box(fill, border, 8, 4)
	style.content_margin_left = 9
	style.content_margin_right = 9
	return style


func _translate(pair: Array) -> String:
	return pair[1] if _arabic else pair[0]
