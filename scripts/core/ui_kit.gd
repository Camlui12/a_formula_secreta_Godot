class_name UIKit
extends RefCounted

const FONT := preload("res://assets/fonts/Silver.ttf")
const DEFAULT_SIZE := 19
const COMPACT_SPACING_BOTTOM := -5
const MENU_BOX := preload("res://assets/sprites/menu_box.png")
const BOX_PATCH_MARGIN := 4

static var _compact_font: FontVariation


static func compact_font() -> FontVariation:
	if _compact_font == null:
		_compact_font = FontVariation.new()
		_compact_font.base_font = FONT
		_compact_font.spacing_bottom = COMPACT_SPACING_BOTTOM
	return _compact_font


static func compact_line_height(size: int = DEFAULT_SIZE) -> float:
	return compact_font().get_height(size)


static func make_compact(control: Control) -> void:
	control.add_theme_font_override(&"font", compact_font())
	if control is Button:
		for style in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed",
				&"normal_mirrored", &"hover_mirrored", &"pressed_mirrored",
				&"disabled_mirrored", &"hover_pressed_mirrored"]:
			control.add_theme_stylebox_override(style, StyleBoxEmpty.new())


static func make_margin(horizontal: int, vertical: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", horizontal)
	margin.add_theme_constant_override(&"margin_right", horizontal)
	margin.add_theme_constant_override(&"margin_top", vertical)
	margin.add_theme_constant_override(&"margin_bottom", vertical)
	return margin


static func apply_font(control: Control, size: int = DEFAULT_SIZE) -> void:
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.add_theme_font_override(&"font", FONT)
	control.add_theme_font_size_override(&"font_size", size)


static func make_label(text: String, size: int = DEFAULT_SIZE, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_font(label, size)
	label.add_theme_color_override(&"font_color", color)
	return label


static func make_text_button(text: String, size: int = DEFAULT_SIZE) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	apply_font(button, size)
	button.add_theme_color_override(&"font_color", Color(0.67, 0.67, 0.67))
	button.add_theme_color_override(&"font_focus_color", Color.WHITE)
	button.add_theme_color_override(&"font_hover_color", Color.WHITE)
	button.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	button.mouse_entered.connect(button.grab_focus)
	return button
