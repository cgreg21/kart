class_name RouteTracker
extends RefCounted
## Localise le kart le long du tracé : progression, tours et point de réapparition.

const SEARCH_BACK := 12
const SEARCH_AHEAD := 40

var builder: RibbonBuilder
var index: int = 0
var lap: int = 0
var lap_time: float = 0.0
var last_lap_time: float = 0.0
## Distance à l'axe de la piste, ou du raccourci emprunté.
var offset: float = 0.0

var _furthest: int = 0


func _init(track: RibbonBuilder) -> void:
	builder = track


func step(delta: float, position: Vector3) -> void:
	lap_time += delta
	var count := builder.samples.size()
	var best := INF
	var best_index := index
	for offset: int in range(-SEARCH_BACK, SEARCH_AHEAD + 1):
		var candidate := posmod(index + offset, count)
		var distance := position.distance_squared_to(builder.samples[candidate].origin)
		if distance < best:
			best = distance
			best_index = candidate
	for shortcut: RibbonBuilder.Cut in builder.shortcuts:
		if index < shortcut.first - 5 or index > shortcut.last + 5:
			continue
		for i: int in shortcut.path.samples.size():
			var distance := position.distance_squared_to(shortcut.path.samples[i].origin)
			if distance < best:
				best = distance
				best_index = shortcut.main_index(i)
	offset = sqrt(best)
	# Le tour ne compte que si presque tout le tracé a été parcouru.
	if best_index < index and index - best_index > count / 2:
		if _furthest > count * 0.9:
			lap += 1
			last_lap_time = lap_time
		lap_time = 0.0
		_furthest = 0
	index = best_index
	if best_index - _furthest < count / 2:
		_furthest = maxi(_furthest, best_index)


func jump_to(sample_index: int) -> void:
	index = sample_index
	_furthest = sample_index
	lap_time = 0.0


func segment_index() -> int:
	for i: int in builder.segments.size():
		if index <= builder.segments[i].last:
			return i
	return 0


func segment_name() -> String:
	return builder.segments[segment_index()].name


func distance_ahead(sample_index: int, distance: float) -> int:
	var count := builder.samples.size()
	var travelled := 0.0
	var i := sample_index
	while travelled < distance:
		var next := (i + 1) % count
		travelled += maxf(builder.samples[i].origin.distance_to(builder.samples[next].origin), 0.05)
		i = next
	return i
