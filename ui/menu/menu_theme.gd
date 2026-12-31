class_name MenuTheme
## Thème des listes du menu et de la pause : lignes arrondies et police du HUD, appliquées aux boutons natifs.

static var _themes: Dictionary[bool, Theme] = {}


static func shared(compact: bool = false) -> Theme:
	if compact not in _themes:
		var theme := Theme.new()
		_themes[compact] = theme
		theme.default_font = HudWidget.font()
		theme.set_font_size("font_size", "Button", 19 if compact else 25)
		theme.set_stylebox("normal", "Button", _slab(Color(MenuArt.NIGHT, 0.88), compact))
		theme.set_stylebox("hover", "Button", _slab(Color(HudWidget.ROAD, 0.92), compact))
		theme.set_stylebox("pressed", "Button", _slab(HudWidget.ACCENT.darkened(0.25), compact))
		var focus := _slab(HudWidget.ACCENT, compact)
		focus.border_color = HudWidget.RIM
		focus.shadow_color = Color(MenuArt.NIGHT, 0.75)
		focus.shadow_size = 3 if compact else 5
		focus.set_border_width_all(3)
		focus.set_expand_margin_all(2)
		theme.set_stylebox("focus", "Button", focus)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			theme.set_color(state, "Button", HudWidget.PAPER)
		theme.set_color("font_outline_color", "Button", MenuArt.NIGHT)
		theme.set_constant("outline_size", "Button", 6)
		theme.set_constant("separation", "VBoxContainer", 4 if compact else 8)
	return _themes[compact]


static func _slab(color: Color, compact: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(9 if compact else 14)
	box.border_color = HudWidget.ROAD
	box.set_border_width_all(1 if compact else 2)
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.content_margin_top = 6 if compact else 11 # Les lettres de Grandstander sont posées haut dans leur ligne.
	box.content_margin_bottom = 2 if compact else 5
	return box
