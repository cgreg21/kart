class_name MenuTheme
## Thème des menus : panneaux inclinés et police du HUD, appliqués aux boutons natifs.

static var _shared: Theme


static func shared() -> Theme:
	if _shared == null:
		_shared = Theme.new()
		_shared.default_font = HudWidget.font()
		_shared.set_font_size("font_size", "Button", 25)
		_shared.set_stylebox("normal", "Button", _slab(HudWidget.INK))
		_shared.set_stylebox("hover", "Button", _slab(HudWidget.INK.lightened(0.12)))
		_shared.set_stylebox("pressed", "Button", _slab(HudWidget.ACCENT.darkened(0.25)))
		_shared.set_stylebox("focus", "Button", _slab(HudWidget.ACCENT))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			_shared.set_color(state, "Button", HudWidget.PAPER)
		_shared.set_color("font_outline_color", "Button", Color(0.04, 0.05, 0.1))
		_shared.set_constant("outline_size", "Button", 6)
		_shared.set_constant("separation", "VBoxContainer", 8)
	return _shared


static func _slab(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.skew = Vector2(HudWidget.SLANT, 0.0)
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box
