class_name SettingsPage
extends Control

signal changed(key: String, value: Variant)
signal closed

var settings: Dictionary
var _arabic := false
var _content: VBoxContainer


func configure(values: Dictionary) -> void:
	settings = values
	_arabic = settings.language == "ar"
	layout_direction = Control.LAYOUT_DIRECTION_RTL if _arabic else Control.LAYOUT_DIRECTION_LTR

	var veil := ColorRect.new()
	veil.color = Color(0.014, 0.055, 0.064, 0.83)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 530
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.BORDER, 17, 20))
	center.add_child(panel)
	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 10)
	panel.add_child(shell)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	shell.add_child(header)
	var name_label := UITheme.label(_tr("Settings", "الإعدادات"), 27, UITheme.TEXT, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	var close := UITheme.button(_tr("Back", "رجوع"))
	close.name = "Back"
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)
	close.call_deferred("grab_focus")

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 449
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 7)
	scroll.add_child(_content)

	_heading(_tr("PRESENTATION", "العرض"))
	_choice("language", _tr("Language", "اللغة"), ["English", "العربية"], ["en", "ar"])
	_switch("subtitles", _tr("Subtitles", "الترجمة النصية"))
	_switch("reduced_motion", _tr("Reduced motion", "تقليل الحركة"))
	_switch("fullscreen", _tr("Fullscreen", "ملء الشاشة"))
	_choice("attract_seconds", _tr("Attract screen timeout", "مدة الخمول قبل شاشة العرض"),
		[_tr("Off", "متوقفة"), _tr("30 seconds", "٣٠ ثانية"), _tr("90 seconds", "٩٠ ثانية"), _tr("3 minutes", "٣ دقائق"), _tr("5 minutes", "٥ دقائق")],
		[0, 30, 90, 180, 300])
	_heading(_tr("GRAPHICS", "الرسومات"))
	_choice("quality", _tr("Graphics preset", "جودة الرسومات"), [_tr("Low", "منخفضة"), _tr("Medium", "متوسطة"), _tr("High", "عالية")], [0, 1, 2])
	_switch("shadows", _tr("Dynamic shadows", "الظلال الديناميكية"))
	_heading(_tr("AUDIO", "الصوت"))
	_volume("master", _tr("Master", "مستوى الصوت العام"))
	_volume("music", _tr("Music", "الموسيقى"))
	_volume("voice", _tr("Voice", "التعليق الصوتي"))
	_volume("sfx", _tr("Sound effects", "المؤثرات الصوتية"))


func _heading(title: String) -> void:
	_content.add_child(UITheme.label(title, 12, UITheme.MINT, true))


func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 31
	row.add_theme_constant_override("separation", 12)
	_content.add_child(row)
	var label := UITheme.label(title)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _choice(key: String, title: String, labels: Array, values: Array) -> void:
	var row := _row(title)
	var choice := OptionButton.new()
	choice.name = key
	choice.custom_minimum_size.x = 162
	for entry: String in labels:
		choice.add_item(entry)
	choice.select(maxi(0, values.find(settings[key])))
	choice.item_selected.connect(func(index: int) -> void: changed.emit(key, values[index]))
	row.add_child(choice)


func _switch(key: String, title: String) -> void:
	var row := _row(title)
	var toggle := CheckButton.new()
	toggle.name = key
	toggle.button_pressed = settings[key]
	toggle.text = _tr("On", "تشغيل") if toggle.button_pressed else _tr("Off", "إيقاف")
	toggle.toggled.connect(func(value: bool) -> void:
		toggle.text = _tr("On", "تشغيل") if value else _tr("Off", "إيقاف")
		changed.emit(key, value)
	)
	row.add_child(toggle)


func _volume(key: String, title: String) -> void:
	var row := _row(title)
	var slider := HSlider.new()
	slider.name = key
	slider.custom_minimum_size = Vector2(132, 25)
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = settings[key]
	row.add_child(slider)
	var value_label := UITheme.label("%d%%" % roundi(slider.value * 100.0), 13, UITheme.MUTED)
	value_label.custom_minimum_size.x = 48
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % roundi(value * 100.0)
		changed.emit(key, value)
	)


func _tr(english: String, arabic: String) -> String:
	return arabic if _arabic else english
