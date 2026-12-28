class_name MenuList
extends VBoxContainer
## Liste verticale de lignes : clavier, manette et souris passent tous par le focus, avec un son à chaque pas.

var _sound := AudioStreamPlayer.new()
var _last: Button


## `compact` : lignes basses, pour les longues listes.
func _init(width: float = 430.0, compact: bool = false) -> void:
	theme = MenuTheme.shared(compact)
	custom_minimum_size.x = width
	add_child(_sound, false, Node.INTERNAL_MODE_FRONT)


func add_action(label: String, action: Callable) -> Button:
	return _add(Button.new(), label, action)


## `confirm` facultatif : valider appelle cette action au lieu de passer à la valeur suivante.
func add_choice(label: String, names: PackedStringArray, value: int, changed: Callable, confirm: Callable = Callable()) -> MenuChoice:
	var row := MenuChoice.new()
	row.names = names
	row.value = value
	row.confirms = confirm.is_valid()
	row.changed.connect(func(new_value: int) -> void:
		_play(&"tick")
		changed.call(new_value))
	_add(row, label, confirm)
	return row


## Montre la liste et rend le focus à la dernière ligne utilisée.
func open() -> void:
	show()
	(_last if _last and _last.visible else get_child(0) as Button).grab_focus()


func _add(row: Button, label: String, action: Callable) -> Button:
	row.text = label
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.mouse_entered.connect(row.grab_focus)
	row.focus_entered.connect(func() -> void:
		if _last and _last != row:
			_play(&"tick")
		_last = row)
	if action.is_valid():
		row.pressed.connect(func() -> void:
			_play(&"confirm")
			action.call())
	add_child(row)
	# Le haut et le bas de la liste se rejoignent.
	var first := get_child(0) as Button
	for other: Button in [first, row]:
		other.focus_neighbor_top = other.get_path_to(row) if other == first else NodePath()
		other.focus_neighbor_bottom = other.get_path_to(first) if other == row else NodePath()
	if get_child_count() > 2:
		(get_child(-2) as Button).focus_neighbor_bottom = NodePath()
	return row


func _play(title: StringName) -> void:
	if is_inside_tree() and _sound.can_process():
		_sound.stream = SoundBank.sound(title)
		_sound.volume_db = SoundBank.SHOTS[title]
		_sound.play()
