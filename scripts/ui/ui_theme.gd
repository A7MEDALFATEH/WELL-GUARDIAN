class_name UITheme
extends RefCounted

const REGULAR := preload("res://assets/fonts/OpenSans-Regular.ttf")
const BOLD := preload("res://assets/fonts/OpenSans-Bold.ttf")
const ARABIC := preload("res://assets/fonts/NotoSansArabic-Regular.ttf")
const ARABIC_BOLD := preload("res://assets/fonts/NotoSansArabic-Bold.ttf")
const GOLD := Color("#efbb72")
const INK := Color("#091a20")
const TEXT := Color("#f6f0e6")
const MUTED := Color("#b1c6c7")
const MINT := Color("#83dac5")
const BORDER := Color("#36545b")
const PANEL := Color("#10252c")
const DANGER := Color("#ff9788")


static func box(fill: Color, border := Color.TRANSPARENT, radius := 12, margin := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(0 if border.a == 0.0 else 1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style


static func create() -> Theme:
	var result := Theme.new()
	result.default_font = compact_font(false, false, 4)
	result.default_font_size = 15
	result.set_color("font_color", "Label", TEXT)
	result.set_color("font_color", "Button", TEXT)
	result.set_color("font_hover_color", "Button", TEXT)
	result.set_color("font_focus_color", "Button", TEXT)
	result.set_color("font_pressed_color", "Button", MINT)
	result.set_stylebox("normal", "Button", box(Color("#17333b"), BORDER, 9, 8))
	result.set_stylebox("hover", "Button", box(Color("#23444d"), MINT, 9, 8))
	result.set_stylebox("pressed", "Button", box(Color("#10272d"), MINT, 9, 8))
	result.set_stylebox("disabled", "Button", box(Color("#15272b"), BORDER, 9, 8))
	var focus := box(Color.TRANSPARENT, GOLD, 9, 0)
	focus.set_border_width_all(2)
	result.set_stylebox("focus", "Button", focus)
	result.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER))
	result.set_color("font_color", "OptionButton", TEXT)
	result.set_stylebox("normal", "OptionButton", box(Color("#17333b"), BORDER, 8, 7))
	result.set_stylebox("hover", "OptionButton", box(Color("#23444d"), MINT, 8, 7))
	result.set_stylebox("focus", "OptionButton", focus)
	result.set_stylebox("slider", "HSlider", box(Color("#2b4348"), Color.TRANSPARENT, 3, 3))
	result.set_stylebox("grabber_area", "HSlider", box(MINT, Color.TRANSPARENT, 3, 3))
	result.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, Color.TRANSPARENT, 3, 3))
	return result


static func label(value: String, size := 15, color: Color = TEXT, bold := false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_override("font", compact_font(_has_arabic(value), bold, maxi(3, roundi(size * 0.28))))
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


static func button(value: String, primary := false) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size.y = 37
	item.add_theme_font_override("font", compact_font(_has_arabic(value), primary, 4))
	if primary:
		for key: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			item.add_theme_color_override(key, INK)
		item.add_theme_stylebox_override("normal", box(GOLD, Color.TRANSPARENT, 9, 8))
		item.add_theme_stylebox_override("hover", box(Color("#ffcf8e"), Color.TRANSPARENT, 9, 8))
		item.add_theme_stylebox_override("pressed", box(Color("#d8a054"), Color.TRANSPARENT, 9, 8))
	return item


static func wrap(item: Label) -> Label:
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return item


static func compact_font(arabic: bool, bold: bool, spacing: int) -> FontVariation:
	var latin: FontFile = BOLD if bold else REGULAR
	var arabic_font: FontFile = ARABIC_BOLD if bold else ARABIC
	var primary := FontVariation.new()
	primary.base_font = arabic_font if arabic else latin
	primary.spacing_top = -spacing
	primary.spacing_bottom = -spacing
	var fallback := FontVariation.new()
	fallback.base_font = latin if arabic else arabic_font
	fallback.spacing_top = -spacing
	fallback.spacing_bottom = -spacing
	primary.fallbacks = [fallback]
	return primary


static func _has_arabic(value: String) -> bool:
	for index in value.length():
		var codepoint := value.unicode_at(index)
		if codepoint >= 0x0600 and codepoint <= 0x06ff:
			return true
	return false
