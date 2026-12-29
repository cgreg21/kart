class_name Lobby
extends HudWidget
## Salon du multijoueur local : chaque joueur entre avec sa manette ou le clavier, choisit son kart et valide.
## Les commandes sont lues appareil par appareil, sans passer par le focus des menus.

signal seats_changed
signal confirmed
signal closed

const LEAST := 2
## Course du stick qui change de kart, puis celle à repasser avant le changement suivant.
const TILT := Vector2(0.6, 0.35)

var seats: Array[Seat] = []
var ready_seats: Array[Seat] = []

## Manettes dont le stick est déjà penché.
var _tilted: Dictionary[int, bool] = {}
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	super()
	add_child(_sound)
	Input.joy_connection_changed.connect(func(device: int, connected: bool) -> void:
		if not connected and _seat(device):
			_leave(_seat(device)))
	hide()


## Retrouve les joueurs de la partie précédente, à valider de nouveau.
func open(party: Array[Seat]) -> void:
	if seats.is_empty():
		seats.assign(party.filter(func(seat: Seat) -> bool:
			return seat.device == PlayerInput.KEYBOARD or seat.device in Input.get_connected_joypads()))
	ready_seats.clear()
	show()
	seats_changed.emit()


func is_complete() -> bool:
	return seats.size() >= LEAST and ready_seats.size() == seats.size()


func _input(event: InputEvent) -> void:
	var device := PlayerInput.source(event)
	if not visible or device == PlayerInput.ANY:
		return
	get_viewport().set_input_as_handled()
	var seat := _seat(device)
	if event is InputEventJoypadMotion:
		if seat and event.axis == JOY_AXIS_LEFT_X:
			_tilt(seat, event.axis_value)
	elif event.is_action_pressed("ui_accept"):
		_accept(seat, device)
	elif event.is_action_pressed("ui_cancel"):
		_cancel(seat)
	elif seat:
		for action: String in ["ui_left", "steer_left"]:
			if event.is_action_pressed(action):
				_choose(seat, -1)
				return
		for action: String in ["ui_right", "steer_right"]:
			if event.is_action_pressed(action):
				_choose(seat, 1)
				return


func _seat(device: int) -> Seat:
	for seat: Seat in seats:
		if seat.device == device:
			return seat
	return null


func _accept(seat: Seat, device: int) -> void:
	if seat == null:
		if seats.size() < Seat.MAX:
			seats.append(Seat.new(device, seats.size() % KartCatalog.NAMES.size()))
			_play(&"confirm")
			seats_changed.emit()
	elif seat not in ready_seats:
		ready_seats.append(seat)
		_play(&"confirm")
	elif is_complete():
		_play(&"confirm")
		hide()
		confirmed.emit()


## Annule son choix, puis quitte le salon ; le dernier parti ferme l'écran.
func _cancel(seat: Seat) -> void:
	_play(&"tick")
	if seat in ready_seats:
		ready_seats.erase(seat)
	elif seat:
		_leave(seat)
	elif seats.is_empty():
		hide()
		closed.emit()


func _leave(seat: Seat) -> void:
	seats.erase(seat)
	ready_seats.erase(seat)
	seats_changed.emit()


func _tilt(seat: Seat, value: float) -> void:
	if _tilted.get(seat.device, false):
		_tilted[seat.device] = absf(value) > TILT.y
	elif absf(value) > TILT.x:
		_tilted[seat.device] = true
		_choose(seat, int(signf(value)))


func _choose(seat: Seat, direction: int) -> void:
	if seat in ready_seats:
		return
	seat.model = posmod(seat.model + direction, KartCatalog.NAMES.size())
	_play(&"tick")
	seats_changed.emit()


func _play(title: StringName) -> void:
	_sound.stream = SoundBank.sound(title)
	_sound.volume_db = SoundBank.SHOTS[title]
	_sound.play()


func _draw() -> void:
	var width := size.x / Seat.MAX
	for i: int in Seat.MAX:
		var card := Rect2(i * width + 14.0, size.y - 330.0, width - 28.0, 232.0)
		if i < seats.size():
			_draw_seat(card, i)
		else:
			_draw_empty(card, i == seats.size())
	var hint := "Il faut au moins deux joueurs"
	if is_complete():
		hint = "Tout le monde est prêt  ·  A ou Entrée : continuer"
	elif seats.size() >= LEAST:
		hint = "Chacun valide son kart"
	text(Vector2(size.x / 2.0, size.y - 58.0), hint, 26, GOOD if is_complete() else PAPER, 0.5)


func _draw_seat(card: Rect2, index: int) -> void:
	var seat := seats[index]
	var color := Race.COLORS[index]
	var is_ready := seat in ready_seats
	slab(card, INK, color)
	text(card.position + Vector2(58, 34), "JOUEUR %d" % (index + 1), 22, color.lightened(0.4))
	text(card.position + Vector2(card.size.x - 14, 33), seat.device_name(), 14, FADED, 1.0, 0)
	var middle := card.position.x + card.size.x / 2.0
	text(Vector2(middle, card.position.y + 72), KartCatalog.NAMES[seat.model], 23, PAPER, 0.5)
	if not is_ready:
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(middle + side * (card.size.x / 2.0 - 20.0), card.position.y + 64)
			draw_colored_polygon([tip, tip + Vector2(-11.0 * side, -8.0), tip + Vector2(-11.0 * side, 8.0)], PAPER)
	for i: int in KartCatalog.STATS.size():
		var row := Vector2(card.position.x + 34.0 - i * 4.0, card.position.y + 98 + i * 20)
		text(row + Vector2(0, 5), KartCatalog.STATS[i], 13, PAPER, 0.0, 0)
		var gauge := card.size.x - 162.0
		slab(Rect2(row + Vector2(104, -7), Vector2(gauge, 11)), Color(1, 1, 1, 0.14))
		slab(Rect2(row + Vector2(104, -7), Vector2(gauge * KartCatalog.LEVELS[seat.model][i] / 20.0, 11)), ACCENT)
	text(Vector2(middle - 6.0, card.end.y - 14), "PRÊT !" if is_ready else "A ou Entrée : valider", 22 if is_ready else 15, GOOD if is_ready else FADED, 0.5, -1 if is_ready else 0)


func _draw_empty(card: Rect2, is_next: bool) -> void:
	slab(card, Color(INK, 0.45))
	if is_next:
		var middle := card.get_center()
		text(middle + Vector2(0, -8), "Appuie sur A", 21, PAPER, 0.5)
		text(middle + Vector2(0, 20), "ou Entrée pour jouer", 16, FADED, 0.5, 0)
