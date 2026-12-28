class_name MinimapWidget
extends HudWidget
## Plan du circuit avec tous les karts. Le tracé, fixe, n'est dessiné qu'une fois dans `_track`.

const PADDING := 18.0

var _track := Control.new()
var _origin: Vector2
var _scale: float = 1.0
var _offset: Vector2


func _ready() -> void:
	super()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.show_behind_parent = true
	_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track.draw.connect(_draw_track)
	add_child(_track)


func _fit() -> void:
	var bounds := Rect2(_flat(race.builder.samples[0].origin), Vector2.ZERO)
	for sample: Transform3D in race.builder.samples:
		bounds = bounds.expand(_flat(sample.origin))
	var room := size - Vector2.ONE * PADDING * 2.0
	_scale = minf(room.x / bounds.size.x, room.y / bounds.size.y)
	_origin = bounds.position
	_offset = Vector2(size.x - PADDING - bounds.size.x * _scale, PADDING) # Calé à droite.


func _draw_track() -> void:
	_fit()
	for shortcut: RibbonBuilder.Cut in race.builder.shortcuts:
		var path := _line(shortcut.path.samples)
		_track.draw_polyline(path, Color(0.05, 0.07, 0.14, 0.7), 5.5, true)
		_track.draw_polyline(path, Color(0.86, 0.6, 0.32), 2.6, true)
	var road := _line(race.builder.samples)
	road.append(road[0])
	_track.draw_polyline(road, Color(0.05, 0.07, 0.14, 0.85), 11.0, true)
	_track.draw_polyline(road, Color(0.96, 0.96, 0.98, 0.95), 5.5, true)
	var start := race.builder.samples[0]
	var across := _flat(start.basis.x).normalized() * 9.0
	_track.draw_line(road[0] - across, road[0] + across, ACCENT, 4.0, true)


func _draw() -> void:
	if race.trial and race.trial.ghost():
		disc(_place(race.trial.ghost().global_position), 5.5, Color(0.5, 0.8, 1.0, 0.85))
	# Du dernier au premier, le joueur par-dessus tous.
	var order := race.manager.racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank > b.rank)
	for racer: Racer in order:
		if racer != race.viewed:
			var at := _place(racer.kart.global_position)
			disc(at, 6.0, Color(0.05, 0.07, 0.14))
			disc(at, 4.4, racer.color)
	var center := _place(race.viewed.kart.global_position)
	var ahead := _flat(race.viewed.kart.forward()).normalized()
	if ahead == Vector2.ZERO:
		ahead = Vector2.UP
	for layer: Array in [[13.0, PAPER], [9.0, race.viewed.color]]:
		var r: float = layer[0]
		shape([center + ahead * r, center - ahead * r * 0.75 + ahead.orthogonal() * r * 0.8,
			center - ahead * r * 0.35, center - ahead * r * 0.75 - ahead.orthogonal() * r * 0.8], layer[1])


func _line(samples: Array[Transform3D]) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in range(0, samples.size(), 5):
		points.append(_place(samples[i].origin))
	points.append(_place(samples[-1].origin))
	return points


func _place(world: Vector3) -> Vector2:
	return (_flat(world) - _origin) * _scale + _offset


func _flat(vector: Vector3) -> Vector2:
	return Vector2(vector.x, vector.z)
