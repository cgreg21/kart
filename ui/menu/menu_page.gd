class_name MenuPage
extends Control
## Écran de tuiles, dessiné sur une page de 1280 × 720 centrée dans la fenêtre. Clavier, manette et souris passent tous par le focus.

## Tuile choisie, au clavier comme à la souris.
signal looked_at(index: int)

const SIZE := Vector2(1280, 720)
const STAGGER := 0.03

## Tuiles et lignes de réglage, de haut en bas ; chaque ligne va de gauche à droite.
var rows: Array[Array] = []
var tiles: Array[MenuTile] = []

var _sound := MenuSound.new()
var _last: Control
var _opening := false


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sound)
	hide()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


## Ajoute la tuile à la ligne `row` ; `action` est appelée quand elle est validée.
func add_tile(tile: MenuTile, place: Rect2, row: int, action: Callable) -> MenuTile:
	tile.place = place
	var index := tiles.size()
	tiles.append(tile)
	_add(tile, place, row)
	tile.focus_entered.connect(looked_at.emit.bind(index))
	tile.pressed.connect(func() -> void:
		_sound.shot(&"confirm")
		action.call())
	return tile


func add_choice(choice: MenuChoice, place: Rect2, row: int) -> void:
	_add(choice, place, row)
	choice.changed.connect(func(_value: int) -> void: _sound.shot(&"tick"))


## Montre la page ; `index` : tuile choisie d'office, sinon la dernière utilisée.
func open(index: int = -1) -> void:
	show()
	_link()
	var shown := tiles.filter(func(tile: MenuTile) -> bool: return tile.visible)
	for i: int in shown.size():
		shown[i].enter(minf(i * STAGGER, 0.3))
	_opening = true # Sans bruit : personne n'a encore rien choisi.
	var target: Control = tiles[index] if index >= 0 else _last if _last and _last.visible else shown[0]
	if target.has_focus():
		target.focus_entered.emit()
	target.grab_focus()
	_opening = false


func _add(control: Control, place: Rect2, row: int) -> void:
	add_child(control)
	control.position = place.position
	control.size = place.size
	while rows.size() <= row:
		rows.append([])
	rows[row].append(control)
	control.mouse_entered.connect(control.grab_focus)
	control.focus_entered.connect(func() -> void:
		if not _opening:
			_sound.shot(&"tick")
		_last = control)


## Voisins de chaque tuile : les bords opposés se rejoignent. Les tuiles bougent pendant l'animation : on se fie à leur place finale.
func _link() -> void:
	var lines: Array[Array] = []
	for row: Array in rows:
		var line := row.filter(func(control: Control) -> bool: return control.visible)
		if not line.is_empty():
			lines.append(line)
	for y: int in lines.size():
		for x: int in lines[y].size():
			var control := lines[y][x] as Control
			control.focus_neighbor_left = control.get_path_to(lines[y][x - 1])
			control.focus_neighbor_right = control.get_path_to(lines[y][(x + 1) % lines[y].size()])
			control.focus_neighbor_top = control.get_path_to(_across(lines, control, y, -1))
			control.focus_neighbor_bottom = control.get_path_to(_across(lines, control, y, 1))


## Première ligne, dans ce sens, où quelque chose se trouve en face de `control` ; à défaut, le plus proche de la ligne suivante.
func _across(lines: Array[Array], control: Control, from: int, step: int) -> Control:
	var here := _place(control)
	for i: int in range(1, lines.size()):
		var best: Control = null
		var most := 1.0
		for other: Control in lines[posmod(from + step * i, lines.size())]:
			var there := _place(other)
			var shared := minf(here.end.x, there.end.x) - maxf(here.position.x, there.position.x)
			if shared > most:
				most = shared
				best = other
		if best:
			return best
	var next := lines[posmod(from + step, lines.size())].duplicate()
	next.sort_custom(func(a: Control, b: Control) -> bool:
		return absf(_place(a).get_center().x - here.get_center().x) < absf(_place(b).get_center().x - here.get_center().x))
	return next[0] if lines.size() > 1 else control


func _place(control: Control) -> Rect2:
	return (control as MenuTile).place if control is MenuTile else Rect2(control.position, control.size)
