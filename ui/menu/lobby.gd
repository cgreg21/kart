class_name Lobby
extends HudWidget
## Salon du multijoueur local : chaque joueur entre avec sa manette ou le clavier, choisit son kart et valide.
## Les commandes sont lues appareil par appareil, sans passer par le focus des menus.

signal seats_changed
signal confirmed
signal closed

const LEAST := 2
## Statistiques en abrégé, faute de place.
const SHORT: Array[String] = ["Vit.", "Accél.", "Poids", "Mania.", "Turbo"]
## Course du stick qui change de kart, puis celle à repasser avant le changement suivant.
const TILT := Vector2(0.6, 0.35)

var seats: Array[Seat] = []
var ready_seats: Array[Seat] = []

## Manettes dont le stick est déjà penché.
var _tilted: Dictionary[int, bool] = {}
var _sound := MenuSound.new()


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
			_sound.shot(&"confirm")
			seats_changed.emit()
	elif seat not in ready_seats:
		ready_seats.append(seat)
		_sound.shot(&"confirm")
	elif is_complete():
		_sound.shot(&"confirm")
		hide()
		confirmed.emit()


## Annule son choix, puis quitte le salon ; le dernier parti ferme l'écran.
func _cancel(seat: Seat) -> void:
	_sound.shot(&"tick")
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
	_sound.shot(&"tick")
	seats_changed.emit()


func _draw() -> void:
	var width := MenuPage.SIZE.x / Seat.MAX
	var corner := (size.x - MenuPage.SIZE.x) / 2.0
	for i: int in Seat.MAX:
		var card := Rect2(corner + i * width + 12.0, size.y - 336.0, width - 24.0, 224.0)
		if i < seats.size():
			_draw_seat(card, i)
		else:
			_draw_empty(card, i == seats.size())
	var hint := "Il faut au moins deux joueurs"
	if is_complete():
		hint = "Tout le monde est prêt !  A ou Entrée : continuer"
	elif seats.size() >= LEAST:
		hint = "Chacun valide son pilote"
	text(Vector2(size.x / 2.0, size.y - 68.0), hint, 26, GOOD if is_complete() else PAPER, 0.5)


func _draw_seat(card: Rect2, index: int) -> void:
	var seat := seats[index]
	var color := Race.COLORS[index]
	var is_ready := seat in ready_seats
	MenuArt.sticker(self, card, 18.0, HudWidget.ROAD.darkened(0.45), MenuArt.NIGHT, GOOD if is_ready else RIM)
	MenuArt.panel(self, Rect2(card.position, Vector2(card.size.x, 40)), 18.0, color.lightened(0.12), color.darkened(0.2))
	draw_rect(Rect2(card.position + Vector2(0, 22), Vector2(card.size.x, 20)), color.darkened(0.1))
	text(card.position + Vector2(18, 30), "JOUEUR %d" % (index + 1), 21)
	text(card.position + Vector2(card.size.x - 14, 28), seat.device_name(), 14, PAPER, 1.0, 4)
	var face := Rect2(card.position + Vector2(30, 52), Vector2(92, 92))
	MenuArt.panel(self, face, 14.0, KartCatalog.livery(seat.model, color).lightened(0.2), KartCatalog.livery(seat.model, color).darkened(0.2))
	MenuArt.picture(self, MenuArt.portrait(seat.model), face, 14.0)
	MenuArt.ring(self, face, 14.0, 3.0, GOOD if is_ready else RIM)
	if not is_ready:
		for side: float in [-1.0, 1.0]:
			var tip := face.get_center() + Vector2(side * 62.0, 0)
			draw_colored_polygon([tip, tip + Vector2(-11.0 * side, -9.0), tip + Vector2(-11.0 * side, 9.0)], MenuArt.FOCUS)
	for i: int in KartCatalog.STATS.size():
		var row := Vector2(card.position.x + 148.0, card.position.y + 60 + i * 18)
		text(row + Vector2(0, 5), SHORT[i], 13, PAPER, 0.0, 0)
		var gauge := card.size.x - 216.0
		draw_rect(Rect2(row + Vector2(54, -5), Vector2(gauge, 9)), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(row + Vector2(54, -5), Vector2(gauge * KartCatalog.LEVELS[seat.model][i] / 20.0, 9)), ACCENT)
	var middle := card.get_center().x
	text(Vector2(middle, card.position.y + 176), KartCatalog.NAMES[seat.model], 23, PAPER, 0.5)
	text(Vector2(middle, card.end.y - 16), "PRÊT !" if is_ready else "A ou Entrée : valider", 22 if is_ready else 15, GOOD if is_ready else FADED, 0.5, -1 if is_ready else 0)


func _draw_empty(card: Rect2, is_next: bool) -> void:
	MenuArt.panel(self, card, 18.0, Color(MenuArt.NIGHT, 0.5), Color(MenuArt.NIGHT, 0.4))
	MenuArt.ring(self, card, 18.0, 3.0, Color(RIM, 0.8 if is_next else 0.25))
	if is_next:
		var middle := card.get_center()
		text(middle + Vector2(0, -8), "Appuie sur A", 21, PAPER, 0.5)
		text(middle + Vector2(0, 20), "ou Entrée pour jouer", 16, FADED, 0.5, 0)
