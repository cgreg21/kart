class_name MenuChoice
extends Button
## Ligne de menu dont la valeur change avec gauche et droite, ou en cliquant sur les flèches.
## Valider passe à la valeur suivante, sauf si `pressed` sert à autre chose (`confirms`).

signal changed(value: int)

const ARROW := 34.0
## Place réservée à la valeur, flèches comprises.
const ROOM := 230.0

## -1 : aucune des valeurs proposées.
var value: int = 0
var names: PackedStringArray = []
var confirms: bool = false


func _ready() -> void:
	pressed.connect(func() -> void:
		if not confirms:
			step(1))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and click.position.x > size.x - ROOM:
		if click.position.x < size.x - ROOM + ARROW * 1.5:
			step(-1)
			accept_event()
		elif click.position.x > size.x - ARROW * 1.5:
			step(1)
			accept_event()
		return
	for action: String in ["ui_left", "ui_right"]:
		# Un stick envoie un événement par mouvement : seul le premier compte.
		if event.is_action_pressed(action, true) and (event is not InputEventJoypadMotion or Input.is_action_just_pressed(action)):
			step(-1 if action == "ui_left" else 1)
			accept_event()


func step(direction: int) -> void:
	value = posmod(value + direction, names.size())
	queue_redraw()
	changed.emit(value)


func _draw() -> void:
	var font := get_theme_font("font")
	var baseline := size.y / 2.0 + get_theme_font_size("font_size") * 0.34
	var middle := size.x - ROOM / 2.0
	var label := names[value] if value >= 0 else "Personnalisé"
	var font_size := get_theme_font_size("font_size") - 3
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(middle - width / 2.0, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, HudWidget.PAPER)
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(middle + side * (ROOM / 2.0 - ARROW * 0.6), size.y / 2.0)
		draw_colored_polygon([tip, tip + Vector2(-11.0 * side, -8.0), tip + Vector2(-11.0 * side, 8.0)], HudWidget.PAPER)
