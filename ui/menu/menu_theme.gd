class_name MenuTheme
## Thème des menus : panneaux inclinés et police du HUD, appliqués aux boutons natifs.

static var _themes: Dictionary[bool, Theme] = {}


static func shared(compact: bool = false) -> Theme:
	if compact not in _themes:
		var theme := Theme.new()
		_themes[compact] = theme
		theme.default_font = HudWidget.font()
		theme.set_font_size("font_size", "Button", 19 if compact else 25)
		theme.set_stylebox("normal", "Button", _slab(HudWidget.INK, compact))
		theme.set_stylebox("hover", "Button", _slab(HudWidget.INK.lightened(0.12), compact))
		theme.set_stylebox("pressed", "Button", _slab(HudWidget.ACCENT.darkened(0.25), compact))
		theme.set_stylebox("focus", "Button", _slab(HudWidget.ACCENT, compact))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			theme.set_color(state, "Button", HudWidget.PAPER)
		theme.set_color("font_outline_color", "Button", Color(0.04, 0.05, 0.1))
		theme.set_constant("outline_size", "Button", 6)
		theme.set_constant("separation", "VBoxContainer", 4 if compact else 8)
	return _themes[compact]


static func _slab(color: Color, compact: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.skew = Vector2(HudWidget.SLANT, 0.0)
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.content_margin_top = 4 if compact else 8
	box.content_margin_bottom = 4 if compact else 8
	return box
