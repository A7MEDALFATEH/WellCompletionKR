extends RefCounted

const INK := Color("#0b141d")
const PANEL := Color("#142333")
const BORDER := Color("#334c62")
const GOLD := Color("#e6b964")
const TEXT := Color("#f1f5f9")
const MUTED := Color("#b2c3d1")
const BLUE := Color("#73c9ef")


static func create() -> Theme:
	var result := Theme.new()
	result.default_font = body_font(false)
	result.default_font_size = 16

	result.set_color("font_color", "Label", TEXT)
	result.set_color("font_color", "Button", TEXT)
	result.set_color("font_hover_color", "Button", TEXT)
	result.set_color("font_focus_color", "Button", TEXT)
	result.set_color("font_pressed_color", "Button", TEXT)
	result.set_color("font_disabled_color", "Button", Color("#8295a5"))
	result.set_stylebox("normal", "Button", box(Color("#172736"), BORDER, 5, 15, 8))
	result.set_stylebox("hover", "Button", box(Color("#243e52"), Color("#60849d"), 5, 15, 8))
	result.set_stylebox("pressed", "Button", box(Color("#213547"), BLUE, 5, 15, 8))
	result.set_stylebox("disabled", "Button", box(Color("#15202b"), Color("#283946"), 5, 15, 8))
	result.set_stylebox("focus", "Button", box(Color.TRANSPARENT, BLUE, 5, 15, 8, 2))
	result.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 7, 14, 12))
	result.set_stylebox("panel", "Panel", box(PANEL, BORDER, 7, 0, 0))
	result.set_constant("separation", "HBoxContainer", 12)
	result.set_constant("separation", "VBoxContainer", 10)

	result.set_type_variation("PrimaryButton", "Button")
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		result.set_color(state, "PrimaryButton", INK)
	result.set_font("font", "PrimaryButton", heading_font(false, false))
	result.set_stylebox("normal", "PrimaryButton", box(GOLD, Color("#f3c877"), 5, 27, 12))
	result.set_stylebox("hover", "PrimaryButton", box(Color("#f7d28d"), Color("#ffe7b3"), 5, 27, 12))
	result.set_stylebox("pressed", "PrimaryButton", box(Color("#c8984c"), GOLD, 5, 27, 12))
	result.set_type_variation("QuietButton", "Button")
	result.set_stylebox("normal", "QuietButton", box(Color("#142131c8"), Color("#33495a"), 5, 12, 6))
	result.set_stylebox("hover", "QuietButton", box(Color("#263d51"), BLUE, 5, 12, 6))
	result.set_stylebox("pressed", "QuietButton", box(Color("#263d51"), BLUE, 5, 12, 6))
	return result


static func body_font(arabic: bool) -> Font:
	var latin := preload("res://assets/fonts/OpenSans-Regular.ttf")
	var symbols := preload("res://assets/fonts/DejaVuSans.ttf")
	var font := FontVariation.new()
	font.base_font = latin
	font.fallbacks = [symbols]
	if arabic:
		font.base_font = preload("res://assets/fonts/NotoSansArabic-Regular.ttf")
		font.fallbacks = [latin, symbols]
		font.spacing_top = -2
		font.spacing_bottom = -2
	return font


static func heading_font(arabic: bool, condensed: bool = true) -> Font:
	var latin: Font = preload("res://assets/fonts/OpenSans-Semibold.ttf")
	if condensed:
		latin = preload("res://assets/fonts/OpenSans-CondBold.ttf")
	if not arabic:
		return latin
	var font := FontVariation.new()
	font.base_font = preload("res://assets/fonts/NotoSansArabic-Bold.ttf")
	font.fallbacks = [latin, preload("res://assets/fonts/DejaVuSans.ttf")]
	font.spacing_top = -2
	font.spacing_bottom = -2
	return font

static func box(
	fill: Color, border: Color, radius: int = 6, pad_x: int = 0, pad_y: int = 0, width: int = 1
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


static func label(
	value: String, font_size: int = 16, color: Color = TEXT, alignment: int = HORIZONTAL_ALIGNMENT_LEFT,
	font: Font = null
) -> Label:
	var output := Label.new()
	output.text = value
	output.horizontal_alignment = alignment
	output.add_theme_font_size_override("font_size", font_size)
	output.add_theme_color_override("font_color", color)
	if font != null:
		output.add_theme_font_override("font", font)
	return output


static func margin(horizontal: int, vertical: int) -> MarginContainer:
	var output := MarginContainer.new()
	output.add_theme_constant_override("margin_left", horizontal)
	output.add_theme_constant_override("margin_right", horizontal)
	output.add_theme_constant_override("margin_top", vertical)
	output.add_theme_constant_override("margin_bottom", vertical)
	return output


static func spacer(expand_vertical: bool = false) -> Control:
	var output := Control.new()
	output.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand_vertical:
		output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return output
