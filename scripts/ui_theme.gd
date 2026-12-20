class_name UiTheme

# One look for the whole HUD: dark see-through panels, LEGO yellow for whatever is selected.

const ACCENT := Color("f2cd37")
const INK := Color("1b2a34")
const PANEL := Color(0.07, 0.08, 0.1, 0.8)


static func make(s: float) -> Theme:
	var t := Theme.new()
	t.default_font_size = roundi(16 * s)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 18 * s, 10 * s))
	t.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.08), 10 * s, 8 * s))
	t.set_stylebox("hover", "Button", box(Color(1, 1, 1, 0.14), 10 * s, 8 * s))
	t.set_stylebox("pressed", "Button", box(ACCENT, 10 * s, 8 * s))
	t.set_stylebox("hover_pressed", "Button", box(ACCENT.lightened(0.1), 10 * s, 8 * s))
	t.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.03), 10 * s, 8 * s))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_hover_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	t.set_constant("h_separation", "Button", roundi(4 * s))

	t.set_color("font_color", "Label", Color.WHITE)
	t.set_constant("separation", "HBoxContainer", roundi(6 * s))
	t.set_constant("separation", "VBoxContainer", roundi(8 * s))
	return t


static func box(color: Color, radius: float, padding: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(roundi(radius))
	b.set_content_margin_all(padding)
	b.content_margin_left = padding * 1.5
	b.content_margin_right = padding * 1.5
	b.anti_aliasing = true
	return b
