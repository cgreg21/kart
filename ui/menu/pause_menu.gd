class_name PauseMenu
extends Control
## Pause en course et dans le Physics Lab. Son parent doit rester actif pendant la pause.

const MAIN_MENU := "res://ui/menu/main_menu.tscn"

var _list := MenuList.new()
var _options := OptionsMenu.new()
var _graphics := GraphicsMenu.new()


## `restart` invalide : pas de ligne « Recommencer » (Grand Prix).
func _init(leave_label: String, restart: Callable = Callable()) -> void:
	_list.add_action("Reprendre", toggle)
	if restart.is_valid():
		_list.add_action("Recommencer", func() -> void:
			toggle()
			restart.call())
	_list.add_action("Options", func() -> void:
		_list.hide()
		_options.open())
	_list.add_action(leave_label, func() -> void:
		toggle()
		GrandPrix.current = null
		get_tree().change_scene_to_file(MAIN_MENU))
	_options.closed.connect(_list.open)
	_options.graphics_asked.connect(func() -> void:
		_options.hide()
		_graphics.open())
	_graphics.closed.connect(_options.open)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for list: MenuList in [_list, _options, _graphics]:
		add_child(list)
		list.set_anchors_and_offsets_preset(PRESET_CENTER)
		list.grow_horizontal = GROW_DIRECTION_BOTH
		list.grow_vertical = GROW_DIRECTION_BOTH
		list.hide()
	hide()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	_options.hide()
	_graphics.hide()
	if visible:
		_list.open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (visible and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if _graphics.visible:
			_graphics.close()
		elif _options.visible:
			_options.close()
		else:
			toggle()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(MenuArt.NIGHT, 0.62))
	var sign := Rect2(size.x / 2.0 - 190.0, size.y * 0.11, 380, 82)
	MenuArt.sticker(self, sign, 20.0, HudWidget.RED, HudWidget.WINE)
	MenuArt.checkers(self, Rect2(sign.position + Vector2(14, 62), Vector2(352, 16)), 8.0, HudWidget.RIM)
	MenuArt.title(self, Vector2(size.x / 2.0, sign.position.y + 50.0), "PAUSE", 58, HudWidget.GOLD, HudWidget.ACCENT, 0.5)
