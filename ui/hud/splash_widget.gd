class_name SplashWidget
extends HudWidget
## Annonces au centre : feux de départ, temps au tour, dernier tour, pause.

const RED := Color(1.0, 0.2, 0.16)
const GREEN := Color(0.25, 0.95, 0.4)

var _message: String = ""
var _color: Color = PAPER
var _left: float = 0.0
var _age: float = 0.0
var _number: int = -1
var _lights: float = 0.0
var _lap: int = 0


func _process(delta: float) -> void:
	_left -= delta
	_age += delta
	_lights -= delta
	var lap := race.viewed.tracker.lap + 1
	if lap != _lap:
		if lap == race.manager.laps and lap > 1 and _lap > 0 and not race.viewed.has_finished():
			announce("DERNIER TOUR !", ACCENT, 1.6)
		_lap = lap
	super(delta)


func announce(message: String, color: Color = PAPER, duration: float = 1.5) -> void:
	_message = message
	_color = color
	_left = duration
	_age = 0.0


func countdown(number: int) -> void:
	_number = number
	_lights = 1.2
	announce(str(number) if number > 0 else "PARTEZ !", PAPER if number > 0 else GREEN, 0.95)


func clear() -> void:
	_left = 0.0
	_lights = 0.0


func _draw() -> void:
	var center := size / 2.0
	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.1, 0.55))
		text(center, "PAUSE", 84, PAPER, 0.5, 14)
		text(center + Vector2(0, 44), "Échap ou Start : reprendre", 20, FADED, 0.5, 0)
		return # Les annonces gelées passeraient sous le mot.
	if _lights > 0.0:
		_draw_lights(Vector2(center.x, 180))
	if _left > 0.0:
		# Arrive un peu trop grand, se cale, puis s'efface.
		var pop := 1.0 + 0.7 * exp(-_age * 14.0)
		text(Vector2(center.x, center.y - 62.0), _message, int((112 if _message.length() < 3 else 68) * pop), Color(_color, clampf(_left * 5.0, 0.0, 1.0)), 0.5, 16)


## Un feu rouge de plus à chaque seconde, puis tous au vert.
func _draw_lights(center: Vector2) -> void:
	var lit := 3 if _number == 0 else 4 - _number
	slab(Rect2(center - Vector2(118, 38), Vector2(236, 76)), INK, ACCENT)
	for i: int in 3:
		var at := center + Vector2((i - 1) * 66.0, 0)
		var color := GREEN if _number == 0 else RED
		if i < lit:
			disc(at, 34.0, Color(color, 0.22))
			disc(at, 25.0, color)
			disc(at + Vector2(-8, -9), 6.0, Color(1, 1, 1, 0.55))
		else:
			disc(at, 25.0, Color(0.14, 0.16, 0.24))
