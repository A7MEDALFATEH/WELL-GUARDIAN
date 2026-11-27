class_name FrontScreen
extends Control

signal requested(action: String)

const BRANDING_PATH := "res://resources/branding.cfg"

var _arabic := false


func build(arabic: bool) -> void:
	_arabic = arabic
	layout_direction = Control.LAYOUT_DIRECTION_RTL if arabic else Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var haze := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.37, 0.63, 1.0])
	gradient.colors = PackedColorArray([
		Color("#091a20"), Color("#101f25"), Color(0.04, 0.09, 0.11, 0.34), Color(0.04, 0.09, 0.11, 0.03),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(1.0 if arabic else 0.0, 0.5)
	texture.fill_to = Vector2(0.0 if arabic else 1.0, 0.5)
	haze.texture = texture
	haze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(haze)
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := VBoxContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_constant_override("separation", 9)
	margin.add_child(frame)

	var identity := HBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_theme_constant_override("separation", 10)
	frame.add_child(identity)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/branding/icon.svg")
	icon.custom_minimum_size = Vector2(31, 31)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	identity.add_child(icon)
	identity.add_child(UITheme.label(_tr("PETROLEUM ENGINEERING", "هندسة النفط"), 11, UITheme.MUTED, true))

	var centering := VBoxContainer.new()
	centering.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centering.alignment = BoxContainer.ALIGNMENT_CENTER
	centering.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(centering)

	var title := VBoxContainer.new()
	title.custom_minimum_size.x = 394
	title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title.add_theme_constant_override("separation", -6)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centering.add_child(title)
	title.add_child(UITheme.label(_tr("WELL", "حارس"), 65 if not arabic else 53, UITheme.TEXT, true))
	title.add_child(UITheme.label(_tr("GUARDIAN", "البئر"), 65 if not arabic else 53, UITheme.GOLD, true))

	var subtitle := UITheme.label(_tr("Gamified Well Completion Simulation", "محاكاة تعليمية لإكمال الآبار"), 18)
	centering.add_child(subtitle)
	_gap(centering, 7)
	var mission := UITheme.wrap(UITheme.label(_tr(
		"Complete the well. Protect the environment. Deliver the oil.",
		"أكمل البئر. احمِ البيئة. أوصل النفط إلى السطح."
	), 14, UITheme.MUTED))
	mission.custom_minimum_size.x = 397
	mission.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	centering.add_child(mission)
	_gap(centering, 16)

	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 390
	nav.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	nav.add_theme_constant_override("separation", 7)
	centering.add_child(nav)
	_mode(nav, _tr("Exhibition Mode", "نمط المعرض"), _tr("Guided experience  ·  2–3 min", "جولة إرشادية  ·  ٢–٣ دقائق"), "exhibition", true)
	_mode(nav, _tr("Engineering Mode", "نمط الهندسة"), _tr("Adjust parameters and analyze trade-offs", "اضبط المعلمات وحلّل المفاضلات"), "engineering", false)
	_add_button(nav, _tr("Equipment Encyclopedia", "موسوعة المعدات"), "encyclopedia")
	var utilities := HBoxContainer.new()
	utilities.add_theme_constant_override("separation", 6)
	nav.add_child(utilities)
	_add_button(utilities, _tr("Settings", "الإعدادات"), "settings")
	_add_button(utilities, _tr("About", "حول"), "about")
	_add_button(utilities, _tr("Credits", "فريق العمل"), "credits")
	_add_button(utilities, _tr("Exit", "خروج"), "exit")

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 9)
	frame.add_child(footer)
	var branding := ConfigFile.new()
	if branding.load(BRANDING_PATH) == OK:
		var logo_path := str(branding.get_value("identity", "logo", ""))
		if logo_path.begins_with("res://") and ResourceLoader.exists(logo_path, "Texture2D"):
			var logo := TextureRect.new()
			logo.texture = load(logo_path) as Texture2D
			logo.custom_minimum_size = Vector2(30, 30)
			logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			footer.add_child(logo)
		var institution := str(branding.get_value("identity", "university", ""))
		if not institution.is_empty():
			footer.add_child(UITheme.label(institution, 12, UITheme.MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	var language := _add_button(footer, "English" if arabic else "العربية", "language")
	language.size_flags_horizontal = Control.SIZE_SHRINK_END
	language.custom_minimum_size.x = 88
	language.tooltip_text = _tr("Switch to Arabic", "التبديل إلى الإنجليزية")
	var fullscreen := _add_button(footer, _tr("Fullscreen", "ملء الشاشة"), "fullscreen")
	fullscreen.size_flags_horizontal = Control.SIZE_SHRINK_END
	fullscreen.custom_minimum_size.x = 107
	fullscreen.tooltip_text = "F11"


func _mode(parent: Control, title: String, detail: String, action: String, primary: bool) -> void:
	var button := _add_button(parent, "", action, primary)
	button.accessibility_name = title
	button.accessibility_description = detail
	button.custom_minimum_size.y = 57
	button.tooltip_text = title + " • " + detail
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 0)
	button.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 15
	stack.offset_right = -15
	stack.add_child(UITheme.label(title, 16, UITheme.INK if primary else UITheme.TEXT, true))
	stack.add_child(UITheme.label(detail, 12, Color("#263c37") if primary else UITheme.MUTED))


func _add_button(parent: Control, text: String, action: String, primary := false) -> Button:
	var button := UITheme.button(text, primary)
	button.name = action
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: requested.emit(action))
	parent.add_child(button)
	return button


func _gap(parent: Control, height: int) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.y = height
	parent.add_child(gap)


func _tr(english: String, arabic: String) -> String:
	return arabic if _arabic else english
