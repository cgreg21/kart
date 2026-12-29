class_name RouteTracker
extends RefCounted
## Localise le kart le long du tracé : progression, tours et point de réapparition.

const SEARCH_BACK := 12
const SEARCH_AHEAD := 40
## Entre deux recherches larges, le kart n'a pu passer qu'à un échantillon voisin.
const NEARBY := 3
const WIDE_EVERY := 8
## Distance (m) à partir de laquelle un kart sorti d'une autre route est cherché sur tout le tracé qu'elle longe.
const LOST := 9.0
## Élan (échantillons) nécessaire avant un vide, et recul derrière son autre bord.
const RUN_UP := 24
const LANDING := 3

var builder: RibbonBuilder
var index: int = 0
var lap: int = 0
var lap_time: float = 0.0
var last_lap_time: float = 0.0
## Distance à l'axe de la piste, ou du raccourci emprunté.
var offset: float = 0.0
## Raccourci ou autre route où se trouve le kart, et point de ce chemin.
var route: RibbonBuilder.Cut
var route_index: int = 0

var _furthest: int = 0
var _detours: Array[RibbonBuilder.Cut] = []
## Pas restants avant la prochaine recherche large.
var _until_wide: int = 0


func _init(track: RibbonBuilder) -> void:
	builder = track
	_detours = track.detours()


func step(delta: float, position: Vector3) -> void:
	lap_time += delta
	var count := builder.samples.size()
	var samples := builder.samples
	var best := INF
	var best_index := index
	_until_wide -= 1
	var wide := _until_wide < 0
	if not wide:
		for step_away: int in range(-NEARBY, NEARBY + 1):
			var candidate := posmod(index + step_away, count)
			var distance := position.distance_squared_to(samples[candidate].origin)
			if distance < best:
				best = distance
				best_index = candidate
				wide = absi(step_away) == NEARBY # Au bord de la fenêtre : le plus proche est peut-être plus loin.
	if wide:
		_until_wide = WIDE_EVERY
		best = INF
		for step_away: int in range(-SEARCH_BACK, SEARCH_AHEAD + 1):
			var candidate := posmod(index + step_away, count)
			var distance := position.distance_squared_to(samples[candidate].origin)
			if distance < best:
				best = distance
				best_index = candidate
	var taken: RibbonBuilder.Cut = null
	for detour: RibbonBuilder.Cut in _detours:
		if index < detour.first - 5 or index > detour.last + 5:
			continue
		var path := detour.path.samples
		var here := route_index if detour == route else -1
		if here < 0:
			if not wide:
				continue
			for i: int in range(0, path.size(), 3): # Vient-on de s'y engager, ou d'y tomber ?
				var distance := position.distance_squared_to(path[i].origin)
				if distance < best + 4.0:
					here = i
					break
			if here < 0:
				continue
		var reach := SEARCH_AHEAD if wide else NEARBY
		for i: int in range(maxi(here - reach, 0), mini(here + reach + 1, path.size())):
			var distance := position.distance_squared_to(path[i].origin)
			if distance < best:
				best = distance
				best_index = detour.main_index(i)
				taken = detour
				route_index = i
	if route and not taken and best > LOST * LOST:
		# Tombé d'une autre route sur le tracé, peut-être loin de la fenêtre.
		for i: int in range(route.first, route.last + 1):
			var distance := position.distance_squared_to(samples[i % count].origin)
			if distance < best:
				best = distance
				best_index = i % count
	route = taken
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


## Point de la route, principale ou non, où remettre le kart.
## Juste avant un vide, on repart de l'autre côté : l'élan manquerait et l'on y retomberait sans fin.
func place() -> Transform3D:
	var on_route := route != null and route.paved
	var samples := route.path.samples if on_route else builder.samples
	var here := route_index if on_route else index
	for i: int in range(here, mini(here + RUN_UP, samples.size() - 1)):
		if samples[i].origin.distance_to(samples[i + 1].origin) > RibbonBuilder.STEP * 2.0:
			return samples[mini(i + 1 + LANDING, samples.size() - 1)]
	return samples[here]


func jump_to(sample_index: int) -> void:
	route = null
	index = sample_index
	_until_wide = 0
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
	var target := builder.distances[sample_index] + distance
	var end := builder.distances[-1]
	if target > end: # Au-delà de la ligne, on repart du début, après le raccord entre le dernier point et le premier.
		target = maxf(target - end - builder.samples[-1].origin.distance_to(builder.samples[0].origin), 0.0)
	return builder.distances.bsearch(target) % builder.samples.size()
