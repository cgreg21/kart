class_name RibbonBuilder
extends RefCounted
## « Tortue » qui trace une piste segment par segment puis génère meshes et collisions.
## Chaque échantillon est un Transform3D : -Z vers l'avant, Y normale à la route.

const STEP := 1.5
## Altitude du terrain autour de la piste.
const GROUND := -0.35
## Épaisseur des barrières (m) et longueur, en échantillons, d'un entonnoir.
const WALL_DEPTH := 0.35
const FUNNEL := 8
## Côté (m) des cases qui accélèrent covers() et passes_near().
const CELL := 8.0

class Style:
	var color := Color(0.37, 0.36, 0.35)
	## Voir TrackSurface.dust.
	var dust := Color.TRANSPARENT
	var blades := Color.TRANSPARENT
	var surface_name := "asphalt"
	var width := 14.0
	var speed_factor := 1.0
	var grip_factor := 1.0
	var antigravity := false
	## Une figure est possible en quittant la section.
	var trick := false
	var shoulder := 4.0
	## Bas-côtés de gravier de cette couleur au lieu du terrain du circuit : entrée de mine, sous-bois, galerie.
	var verge := Color.TRANSPARENT
	var walls := true
	var marking := 1.0
	var glow := 0.0
	var roughness := 0.85

	func duplicate_style() -> Style:
		var copy := Style.new()
		for property: Dictionary in get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				copy.set(property.name, get(property.name))
		return copy

class Segment:
	var name: String
	var style: Style
	var first: int
	var last: int

## Autre itinéraire entre deux points du tracé : chemin de terre à l'intérieur d'un virage, ou route entière à un autre niveau.
class Cut:
	## Échantillons du tracé principal où le chemin quitte et rejoint la piste.
	var first: int
	var last: int
	## +1 : le chemin part à droite.
	var side: float
	var path: RibbonBuilder
	## Vraie route, ouverte à tous ; sinon chemin de terre, rentable avec une Turbine seulement.
	var paved := false
	## Chance qu'un adversaire choisisse cette route.
	var share := 0.5

	## Échantillon du tracé équivalent à un point du chemin.
	func main_index(path_index: int) -> int:
		return roundi(lerpf(first, last, float(path_index) / (path.samples.size() - 1)))

	## L'inverse : point du chemin au niveau d'un échantillon du tracé, prolongé avant l'entrée et après la sortie.
	func path_index(index: int) -> int:
		if index <= first:
			return index - first
		if index >= last:
			return path.samples.size() - 1 + index - last
		return roundi(remap(index, first, last, 0, path.samples.size() - 1))

var samples: Array[Transform3D] = []
var distances: PackedFloat32Array = []
var segments: Array[Segment] = []
## Vides voulus, voir gap() : dernier échantillon avant le vide, et sa longueur (m) jusqu'au suivant.
var holes: Dictionary[int, float] = {}
var shortcuts: Array[Cut] = []
## Routes entières, à un autre niveau ou de l'autre côté d'un décor : voir add_fork().
var forks: Array[Cut] = []
## Couleur des bas-côtés et du terrain.
var offroad_color := Color(0.29, 0.55, 0.13)
var patch_color := Color(0.5, 0.68, 0.17)
## Barrières à socle de pierre, sauf en antigravité.
var stone_walls := false
## Faux sur le sable.
var grassy := true
## Bandes de tonte sur les bas-côtés : 0 pour du sable.
var mown := 1.0
var barrier_color := Color(0.88, 0.16, 0.14)
## Matières, ciel et lumière du circuit.
var look := TrackLook.new()
## Zones où le terrain est percé, vues de dessus (x, z) : tranchées sous le niveau du sol et lacs.
var trenches: Array[Rect2] = []
var lakes: Array[Rect2] = []

var _position := Vector3.ZERO
## Cap horizontal (rad), positif vers la droite.
var _heading := 0.0
var _roll := 0.0
var _points: PackedVector3Array = []
var _rolls: PackedFloat32Array = []
## Case (x, z) -> échantillons à portée, et demi-largeur de chacun, bas-côtés compris : voir covers().
var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
var _edges: PackedFloat32Array = []


func _init(start: Vector3, heading_degrees: float = 0.0) -> void:
	_position = start
	_heading = deg_to_rad(heading_degrees)


## Ligne droite. `rise` = dénivelé lissé, `roll` = dévers final, bosses facultatives.
func straight(name: String, style: Style, length: float, rise: float = 0.0, roll: float = 0.0,
		bump_height: float = 0.0, bump_count: int = 0) -> void:
	var start := _position
	var ahead := _flat(_heading)
	var start_roll := _roll
	var end_roll := deg_to_rad(roll)
	var count := maxi(ceili(length / STEP), 2)
	_begin()
	for i: int in count + 1:
		var t := float(i) / count
		var bump := bump_height * 0.5 * (1.0 - cos(TAU * bump_count * t))
		_add(start + ahead * length * t + Vector3.UP * (rise * _ease(t) + bump), lerpf(start_roll, end_roll, _ease(t)))
	_position = start + ahead * length + Vector3.UP * rise
	_roll = fposmod(end_roll, TAU)
	_commit(name, style)


## Virage : angle positif vers la droite, dévers `bank` progressif vers l'intérieur. `rise` : dénivelé lissé.
func turn(name: String, style: Style, angle: float, radius: float, bank: float = 0.0, rise: float = 0.0) -> void:
	var start := _position
	var side := signf(angle)
	var total := deg_to_rad(absf(angle))
	var center := start + _flat(_heading + side * PI / 2.0) * radius
	var spoke := start - center
	var count := maxi(ceili(total * radius / STEP), 2)
	_begin()
	for i: int in count + 1:
		var t := float(i) / count
		var ramp := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))
		# Le dévers soulève la piste pour que son bord intérieur reste au niveau du sol.
		var lift := (style.width / 2.0 + style.shoulder) * sin(deg_to_rad(bank) * ramp)
		_add(center + spoke.rotated(Vector3.DOWN, side * total * t) + Vector3.UP * (lift + rise * _ease(t)), side * deg_to_rad(bank) * ramp)
	_position = center + spoke.rotated(Vector3.DOWN, side * total) + Vector3.UP * rise
	_heading += side * total
	_commit(name, style)


## Hélice : virage de n'importe quel angle, plusieurs tours compris, qui monte de `rise` mètres. La route prend le dévers `roll` (degrés,
## positif vers la droite, 180 : au plafond) sur `ease_in` mètres et le garde ; la section suivante en repart.
func helix(name: String, style: Style, angle: float, radius: float, rise: float, roll: float, ease_in: float = 40.0) -> void:
	var start := _position
	var side := signf(angle)
	var total := deg_to_rad(absf(angle))
	var center := start + _flat(_heading + side * PI / 2.0) * radius
	var spoke := start - center
	var length := total * radius
	var start_roll := _roll
	var end_roll := deg_to_rad(roll)
	var count := maxi(ceili(length / STEP), 2)
	_begin()
	for i: int in count + 1:
		var t := float(i) / count
		# Pente constante, adoucie aux deux bouts.
		var climb := clampf(t + sin(TAU * t) * -0.04, 0.0, 1.0)
		_add(center + spoke.rotated(Vector3.DOWN, side * total * t) + Vector3.UP * rise * climb, lerpf(start_roll, end_roll, _ease(minf(length * t / ease_in, 1.0))))
	_position = center + spoke.rotated(Vector3.DOWN, side * total) + Vector3.UP * rise
	_heading += side * total
	_roll = fposmod(end_roll, TAU)
	_commit(name, style)


## Boucle verticale, décalée vers la droite pour que la sortie évite l'entrée.
func vertical_loop(name: String, style: Style, radius: float, shift: float) -> void:
	var start := _position
	var ahead := _flat(_heading)
	var right := _flat(_heading + PI / 2.0)
	var count := ceili(TAU * radius / STEP)
	var first := samples.size()
	for i: int in count + 1:
		var t := float(i) / count
		var angle := TAU * t
		var origin := start + ahead * radius * sin(angle) + Vector3.UP * radius * (1.0 - cos(angle)) + right * shift * _ease(t)
		var up := (Vector3.UP * cos(angle) - ahead * sin(angle)).normalized()
		_store(Transform3D(Basis(right, up, right.cross(up)), origin))
	_position = start + right * shift
	_close(name, style, first)


## Rejoint le départ par une courbe de Bézier.
func close_to_start(name: String, style: Style, tension: float) -> void:
	var end := samples[0]
	var from := _position
	var control_a := from + _flat(_heading) * tension
	var control_b := end.origin + end.basis.z * tension
	var count := ceili((from.distance_to(end.origin) + tension) / STEP)
	_begin()
	for i: int in count + 1:
		_add(from.bezier_interpolate(control_a, control_b, end.origin, float(i) / count), 0.0)
	_commit(name, style)


## Tremplin de toute la largeur, de plus en plus raide, puis vide de `hole` mètres ; la route reprend `drop` mètres sous le niveau de départ.
func leap(name: String, style: Style, length: float, height: float, hole: float, drop: float = 0.0) -> void:
	var start := _position
	var ahead := _flat(_heading)
	var count := maxi(ceili(length / STEP), 2)
	_begin()
	for i: int in count + 1:
		var t := float(i) / count
		_add(start + ahead * length * t + Vector3.UP * height * t * t, 0.0)
	_position = start + ahead * length
	_commit(name, style)
	gap(hole, drop)


## Avance sans créer de piste.
func gap(length: float, drop: float) -> void:
	_position += _flat(_heading) * length + Vector3.DOWN * drop
	holes[samples.size() - 1] = samples[-1].origin.distance_to(_position)


## Suite de plateformes séparées par des vides, chacune `drop` mètres plus bas que la précédente.
func platforms(name: String, style: Style, count: int, length: float, hole: float, drop: float) -> void:
	for i: int in count:
		straight(name if i == 0 else "%s %d" % [name, i + 1], style, length)
		gap(hole, drop)


## Point d'une section du tracé ou d'une autre route : `along` de 0 à 1.
func at(section: String, along: float) -> Transform3D:
	return ribbon_of(section).samples[index_at(section, along)]


## Rang dans les échantillons de ribbon_of(section).
func index_at(section: String, along: float) -> int:
	var segment := segment_named(section)
	return roundi(lerpf(segment.first, segment.last, along))


func segment_named(section: String) -> Segment:
	for segment: Segment in ribbon_of(section).segments:
		if segment.name == section:
			return segment
	push_error("Section inconnue : " + section)
	return segments[0]


## Le ruban qui porte une section : le tracé, une autre route ou un raccourci.
func ribbon_of(section: String) -> RibbonBuilder:
	for fork: Cut in detours():
		if fork.path.segments.any(func(segment: Segment) -> bool: return segment.name == section):
			return fork.path
	return self


## Raccourcis et autres routes.
func detours() -> Array[Cut]:
	return shortcuts + forks


## Le tracé, puis ses autres routes.
func ribbons() -> Array[RibbonBuilder]:
	var all: Array[RibbonBuilder] = [self]
	for fork: Cut in forks:
		all.append(fork.path)
	return all


## À appeler une fois le tracé fini. Géométrie et freinage sont réglés par mesure (tests/test_shortcuts.gd) :
## neutre à vitesse normale, gagnant avec une Turbine. `tension` : longueur d'élan (m) avant et après la coupe.
func add_shortcut(from: String, from_along: float, to: String, to_along: float, side: float, tension: float,
		speed_factor: float, width: float = 8.0) -> void:
	var shortcut := Cut.new()
	shortcut.first = index_at(from, from_along)
	shortcut.last = index_at(to, to_along)
	shortcut.side = side
	var start := samples[shortcut.first]
	var end := samples[shortcut.last]
	# Posé juste au-dessus du bas-côté, à cheval sur le bord de la route.
	var offset := Vector3(side * (segments[0].style.width / 2.0 + 2.5), 0.04, 0)
	var curve := Curve3D.new()
	curve.add_point(start * offset, Vector3.ZERO, -start.basis.z * tension)
	curve.add_point(end * offset, end.basis.z * tension)
	var style := Style.new()
	style.surface_name = "raccourci"
	style.color = offroad_color.lerp(Color(0.4, 0.24, 0.12), 0.75)
	style.dust = style.color.lerp(Color(0.62, 0.48, 0.32), 0.5)
	style.width = width
	style.speed_factor = speed_factor
	style.grip_factor = 0.7
	style.shoulder = 0.0
	style.marking = 0.0
	var path := RibbonBuilder.new(Vector3.ZERO)
	var length := curve.get_baked_length()
	var count := ceili(length / STEP)
	for i: int in count + 1:
		path._add(curve.sample_baked(length * i / count, true), 0.0)
	path._commit("Raccourci %d" % (shortcuts.size() + 1), style)
	shortcut.path = path
	shortcuts.append(shortcut)


## Seconde route entre deux points du tracé, de `from` à `to` : [section, place, côté], le côté valant -1 à gauche et +1 à droite.
## `to` peut finir par une hauteur : la route s'arrête alors en l'air et l'on retombe sur le tracé.
## `via` : points de passage [section, place, écart à l'axe (m), hauteur au-dessus du tracé (m), dévers (degrés)], les deux derniers
## facultatifs. `leaps` : tremplins [distance depuis l'entrée (m), hauteur (m), vide (m)] ; la suite reprend au niveau prévu.
func add_fork(name: String, from: Array, to: Array, via: Array, style: Style, leaps: Array = []) -> Cut:
	const RUN := 6
	const PART := 28 # Échantillons pour s'écarter du tracé avant de monter.
	const RAMP := 14
	var fork := Cut.new()
	fork.paved = true
	fork.first = index_at(from[0], from[1])
	fork.last = index_at(to[0], to[1])
	fork.side = from[2]
	var points: Array[Vector3] = []
	var rolls: PackedFloat32Array = []
	var headings: Array[Vector3] = [] # Direction imposée, nulle aux points de passage.
	var above: Array[bool] = [] # Points au-dessus du tracé : la route n'y monte ou n'en descend qu'une fois écartée.
	var ends: Array[Array] = [[fork.first, from[2], 0.0], [fork.first + RUN, from[2], 0.0], [fork.first + RUN + PART, from[2], 0.6, true], [],
			[fork.last - RUN - PART, to[2], 0.6, true], [fork.last - RUN, to[2], 0.0], [fork.last, to[2], 0.0]]
	if to.size() > 3:
		ends.resize(4)
		ends.append([fork.last - RUN, to[2], to[3]])
		ends.append([fork.last, to[2], to[3]])
	for end: Array in ends:
		if end.is_empty():
			for stop: Array in via:
				var sample := at(stop[0], stop[1])
				var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
				points.append(sample.origin + right * stop[2] + Vector3.UP * (stop[3] if stop.size() > 3 else 0.04))
				rolls.append(deg_to_rad(stop[4]) if stop.size() > 4 else 0.0)
				headings.append(Vector3.ZERO)
				above.append(absf(stop[2]) < 12.0)
			continue
		# Bord extérieur juste en deçà de la barrière : celle-ci ne s'ouvre que là où les deux routes se séparent.
		var main := _segment_of(end[0]).style
		var apart: float = style.width / 2.0 + 2.2 if end.size() > 3 else -style.width / 2.0 - 0.7
		var side: float = end[1] * (main.width / 2.0 + main.shoulder + apart)
		points.append(samples[end[0]] * Vector3(side, 0.04 + end[2], 0))
		rolls.append(0.0)
		headings.append(-samples[end[0]].basis.z)
		above.append(false)
	var path := RibbonBuilder.new(Vector3.ZERO)
	path._thread(points, headings, rolls, above)
	# Près des embranchements, la route épouse les bosses et les pentes du tracé, juste au-dessus de lui.
	for k: int in RUN + PART:
		_rest_on(path._points, k, fork.first + k, k, style.width / 2.0)
		if to.size() < 4:
			_rest_on(path._points, path._points.size() - 1 - k, fork.last - k, k, style.width / 2.0)
	for k: int in RUN + PART: # Une fois toutes les hauteurs connues : l'inclinaison dépend de la pente.
		_lean_on(path, k, fork.first + k, style.width / 2.0)
		if to.size() < 4:
			_lean_on(path, path._points.size() - 1 - k, fork.last - k, style.width / 2.0)
	# Découpe aux tremplins.
	var line := path._points.duplicate()
	var banks := path._rolls.duplicate()
	var start := 0
	for i: int in leaps.size():
		var lip := roundi((leaps[i][0] as float) / STEP)
		var beyond := lip + roundi((leaps[i][2] as float) / STEP)
		var ramp := style.duplicate_style()
		ramp.trick = true
		var part := name if i == 0 else "%s, suite %d" % [name, i]
		path._cut(line.slice(start, lip - RAMP + 1), banks.slice(start, lip - RAMP + 1), part, style)
		var rise := line.slice(lip - RAMP, lip + 1)
		for k: int in rise.size():
			rise[k].y += (leaps[i][1] as float) * pow(float(k) / RAMP, 2.0)
		path._cut(rise, banks.slice(lip - RAMP, lip + 1), "%s, tremplin %d" % [name, i + 1], ramp)
		start = beyond
	path._cut(line.slice(start), banks.slice(start), name if leaps.is_empty() else "%s, suite %d" % [name, leaps.size()], style)
	fork.path = path
	forks.append(fork)
	return fork


func _rest_on(points: PackedVector3Array, index: int, near: int, away: int, half: float) -> void:
	points[index].y = _height_under(points[index], near) + lerpf(0.04, 0.6, minf(smoothstep(6.0, 34.0, away), smoothstep(0.0, 2.0, _beside(points[index], near, half))))


## Là où les deux chaussées se recouvrent, la route se couche sur le tracé : en biais sur une pente ou un dévers, un de ses bords
## dépasserait sinon du tracé et l'autre s'y enfoncerait.
func _lean_on(path: RibbonBuilder, index: int, near: int, half: float) -> void:
	var points := path._points
	var edge := _across(points, index) * half
	var rise := _height_under(points[index] + edge, near) - _height_under(points[index] - edge, near)
	var ahead := points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
	var level := Vector2(ahead.x, ahead.z).length() / ahead.length()
	path._rolls[index] = lerpf(-atan(rise / (2.0 * half) / level), path._rolls[index], smoothstep(0.0, 2.0, _beside(points[index], near, half)))


## Horizontale vers la droite d'un chemin.
static func _across(points: PackedVector3Array, index: int) -> Vector3:
	return (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]).cross(Vector3.UP).normalized()


## Espace (m) entre une route de demi-largeur `half` et la chaussée du tracé ; négatif quand elles se recouvrent.
func _beside(point: Vector3, near: int, half: float) -> float:
	var best := _closest(point, near)
	return absf((samples[best].affine_inverse() * point).x) - half - _segment_of(best).style.width / 2.0


## Altitude de la chaussée du tracé à l'aplomb d'un point.
func _height_under(point: Vector3, near: int) -> float:
	var sample := samples[_closest(point, near)]
	var offset := point - sample.origin
	return sample.origin.y - (sample.basis.y.x * offset.x + sample.basis.y.z * offset.z) / sample.basis.y.y


## Échantillon du tracé le plus proche d'un point vu de dessus, autour de `near`.
func _closest(point: Vector3, near: int) -> int:
	var best := near
	var shortest := INF
	for i: int in range(maxi(near - 8, 0), mini(near + 9, samples.size())):
		var away := Vector2(point.x - samples[i].origin.x, point.z - samples[i].origin.z).length_squared()
		if away < shortest:
			shortest = away
			best = i
	return best


## Courbe régulière par `points` : en plan, des arcs de Bézier ; en hauteur, un palier adouci entre deux points.
func _thread(points: Array[Vector3], headings: Array[Vector3], rolls: PackedFloat32Array, above: Array[bool]) -> void:
	const FINE := 40
	var fine: PackedVector3Array = [points[0]]
	var banks: PackedFloat32Array = [rolls[0]]
	var travelled: PackedFloat32Array = [0.0]
	var flat := func(vector: Vector3) -> Vector3: return Vector3(vector.x, 0, vector.z)
	var tangent := func(i: int) -> Vector3:
		if headings[i]:
			return (flat.call(headings[i]) as Vector3).normalized()
		var before: Vector3 = flat.call(points[i] - points[i - 1])
		var after: Vector3 = flat.call(points[i + 1] - points[i])
		return (before / before.length_squared() + after / after.length_squared()).normalized() # Le point voisin le plus proche pèse le plus.
	for i: int in points.size() - 1:
		var from: Vector3 = flat.call(points[i])
		var to: Vector3 = flat.call(points[i + 1])
		var reach := from.distance_to(to) * 0.36
		var leg: PackedVector3Array = [from]
		for k: int in range(1, FINE + 1):
			leg.append(from.bezier_interpolate(from + (tangent.call(i) as Vector3) * reach, to - (tangent.call(i + 1) as Vector3) * reach, to, float(k) / FINE))
		var length := 0.0
		for k: int in FINE:
			length += leg[k].distance_to(leg[k + 1])
		var done := 0.0
		for k: int in range(1, FINE + 1):
			done += leg[k - 1].distance_to(leg[k])
			var t := done / length
			if above[i] and not above[i + 1]:
				t = clampf(remap(t, 0.25, 1.0, 0.0, 1.0), 0.0, 1.0)
			elif above[i + 1] and not above[i]:
				t = minf(t / 0.75, 1.0)
			t = _ease(t)
			fine.append(leg[k] + Vector3.UP * lerpf(points[i].y, points[i + 1].y, t))
			banks.append(lerpf(rolls[i], rolls[i + 1], t))
			travelled.append(travelled[-1] + leg[k - 1].distance_to(leg[k]))
	_begin()
	var count := ceili(travelled[-1] / STEP)
	for i: int in count + 1:
		var want := travelled[-1] * i / count
		var k := clampi(travelled.bsearch(want), 1, travelled.size() - 1)
		var t := inverse_lerp(travelled[k - 1], travelled[k], want)
		_add(fine[k - 1].lerp(fine[k], t), lerpf(banks[k - 1], banks[k], t))


func _cut(points: PackedVector3Array, rolls: PackedFloat32Array, name: String, style: Style) -> void:
	_points = points
	_rolls = rolls
	_commit(name, style)


func _segment_of(index: int) -> Segment:
	for segment: Segment in segments:
		if index <= segment.last:
			return segment
	return segments[-1]


## Passe-t-on à `margin` mètres du point, vu de dessus, entre 3 m sous lui et l'altitude `top` ?
func passes_near(point: Vector3, top: float, margin: float) -> bool:
	_index_cells()
	for i: int in _cells.get(Vector2i((Vector2(point.x, point.z) / CELL).floor()), PackedInt32Array()):
		var origin := samples[i].origin
		if origin.y < point.y - 3.0 or origin.y > top + 1.0:
			continue
		var reach := _edges[i] + margin
		var away := Vector2(origin.x - point.x, origin.z - point.z)
		if away.length_squared() > reach * reach:
			continue
		var right := samples[i].basis.x
		if absf(right.y) > 0.3: # Route penchée ou retournée : sa largeur ne se lit plus vue de dessus.
			return true
		var across := absf(away.dot(Vector2(right.x, right.z).normalized()))
		if away.length_squared() - across * across < pow(STEP * 1.5 + maxf(margin, 0.0), 2.0):
			return true
	return false


func _index_cells() -> void:
	if _cells.is_empty():
		for k: int in segments.size():
			var segment := segments[k]
			var next := segments[(k + 1) % segments.size()].style
			var tight := minf(next.width / 2.0 + next.shoulder, segment.style.width / 2.0 + segment.style.shoulder)
			for i: int in range(_edges.size(), segment.last + 1):
				# Avant une section plus étroite, la barrière se resserre (_funnel).
				var squeeze := clampf(float(i - segment.last + FUNNEL) / FUNNEL, 0.0, 1.0) if segment.style.walls and next.walls else 0.0
				_edges.append(lerpf(segment.style.width / 2.0 + segment.style.shoulder, tight, squeeze))
				var reach := _edges[-1] + 2.0
				var at := Vector2(samples[i].origin.x, samples[i].origin.z)
				var low := Vector2i(((at - Vector2.ONE * reach) / CELL).floor())
				var high := Vector2i(((at + Vector2.ONE * reach) / CELL).floor())
				for x: int in range(low.x, high.x + 1):
					for y: int in range(low.y, high.y + 1):
						var here := _cells.get(Vector2i(x, y), PackedInt32Array()) as PackedInt32Array
						here.append(i)
						_cells[Vector2i(x, y)] = here


## Le point est-il sur la chaussée ou les bas-côtés, à `margin` mètres près ? Une route qui passe au-dessus ne compte pas.
func covers(point: Vector3, margin: float) -> bool:
	_index_cells()
	for i: int in _cells.get(Vector2i((Vector2(point.x, point.z) / CELL).floor()), PackedInt32Array()):
		var offset := point - samples[i].origin
		if absf(offset.dot(samples[i].basis.x)) < _edges[i] + margin and absf(offset.dot(samples[i].basis.y)) < 1.6 and absf(offset.dot(samples[i].basis.z)) < STEP:
			return true
	return false


## Creuse le terrain autour des parties enterrées d'une section droite, parallèle à un axe du monde.
## `margin` : largeur du fond (m) de chaque côté de la route.
func dig(section: String, margin: float = 0.0) -> void:
	var half := segment_named(section).style.width / 2.0 + WALL_DEPTH + margin
	var hole := Rect2()
	for sample: Transform3D in buried(section):
		for side: float in [-half, half]:
			var at := sample * Vector3(side, 0, 0)
			var corner := Rect2(at.x, at.z, 0, 0)
			hole = hole.merge(corner) if hole.has_area() or hole.position != Vector2.ZERO else corner
	trenches.append(hole)


## Échantillons d'une section plus bas que le terrain, à une marge près pour qu'il n'affleure pas sur la route.
func buried(section: String) -> Array[Transform3D]:
	var segment := segment_named(section)
	return samples.slice(segment.first, segment.last + 1).filter(func(sample: Transform3D) -> bool: return sample.origin.y < GROUND + 0.15)


## Rectangles qui couvrent `area` sauf les zones percées.
func carve(area: Rect2, holes: Array[Rect2] = trenches + lakes) -> Array[Rect2]:
	var pieces: Array[Rect2] = [area]
	for hole: Rect2 in holes:
		var next: Array[Rect2] = []
		for piece: Rect2 in pieces:
			var cut := piece.intersection(hole)
			if not cut.has_area():
				next.append(piece)
				continue
			for rest: Rect2 in [
					Rect2(piece.position, Vector2(cut.position.x - piece.position.x, piece.size.y)),
					Rect2(cut.end.x, piece.position.y, piece.end.x - cut.end.x, piece.size.y),
					Rect2(cut.position.x, piece.position.y, cut.size.x, cut.position.y - piece.position.y),
					Rect2(cut.position.x, cut.end.y, cut.size.x, piece.end.y - cut.end.y)]:
				if rest.has_area():
					next.append(rest)
		pieces = next
	return pieces


func build(parent: Node3D) -> void:
	for fork: Cut in forks:
		fork.path._build_fork(parent, self)
	for shortcut: Cut in shortcuts:
		var path := shortcut.path
		var segment := path.segments[0]
		var half := segment.style.width / 2.0
		var dirt := path._strip(parent, segment, -half, half, segment.style, 2)
		dirt.mesh = _dirt_mesh(shortcut)
		dirt.material_override = _dirt_material(segment.style)
		dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x: float in [-half, half]:
			path._wall(parent, segment, x, _on_main_road.bind(shortcut))
	for segment: Segment in segments:
		var half := segment.style.width / 2.0
		_strip(parent, segment, -half, half, segment.style, 4)
		var edge := half
		if segment.style.shoulder > 0.0:
			edge += segment.style.shoulder
			var grass := Style.new()
			grass.surface_name = "offroad"
			grass.color = offroad_color
			grass.dust = dust_color()
			grass.blades = blades_color()
			grass.speed_factor = 0.5
			grass.grip_factor = 0.45
			grass.marking = 0.0
			grass.antigravity = segment.style.antigravity
			var bare := segment.style.verge.a > 0.0
			if bare:
				grass.color = segment.style.verge
				grass.dust = segment.style.verge
				grass.blades = Color.TRANSPARENT
			for from: float in [-edge, half]:
				var verge := ground_material(segment.style.verge if bare else offroad_color.lightened(0.04))
				if bare:
					verge.set_shader_parameter("patch_color", segment.style.verge.darkened(0.16))
					verge.set_shader_parameter("lawn", 0.0)
				verge.set_shader_parameter("mown", mown)
				verge.set_shader_parameter("kerb", half if grassy and not bare else 0.0)
				verge.set_shader_parameter("wall", edge if segment.style.walls else 0.0)
				_strip(parent, segment, from, from + segment.style.shoulder, grass, 1).material_override = verge
		if segment.style.walls:
			_wall(parent, segment, -edge, on_shortcut)
			_wall(parent, segment, edge, on_shortcut)
	if grassy:
		parent.add_child(VergeGrass.new(self))
	for i: int in segments.size():
		_funnel(parent, segments[i], segments[(i + 1) % segments.size()])


## Une autre route n'a pas de bas-côtés, et ses barrières s'ouvrent sur le tracé `main`.
func _build_fork(parent: Node3D, main: RibbonBuilder) -> void:
	for property: StringName in [&"look", &"offroad_color", &"patch_color", &"stone_walls", &"grassy", &"barrier_color"]:
		set(property, main.get(property))
	for segment: Segment in segments:
		var half := segment.style.width / 2.0
		var road := _strip(parent, segment, -half, half, segment.style, 8, main)
		(road.material_override as ShaderMaterial).set_shader_parameter("merge_color", main.segments[0].style.color)
		for x: float in [-half, half]:
			_wall(parent, segment, x, main.covers.bind(0.0))


## Dessin d'un chemin : la surface de conduite, avec ce qu'il faut à dirt.gdshader pour fondre ses bords.
func _dirt_mesh(shortcut: Cut) -> Mesh:
	const COLUMNS := 8
	var path := shortcut.path
	var half := path.segments[0].style.width / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in path.samples.size():
		var sample := path.samples[i]
		for column: int in COLUMNS + 1:
			var x := lerpf(-half, half, float(column) / COLUMNS)
			var open := _on_main_road(sample * Vector3(signf(x) * half, 0, 0), shortcut)
			tool.set_normal(sample.basis.y)
			tool.set_uv(Vector2(x, path.distances[i]))
			tool.set_uv2(Vector2(minf(path.distances[i], path.distances[-1] - path.distances[i]), 0))
			tool.set_color(Color(1.0 if open else 0.0, 0, 0))
			tool.add_vertex(sample * Vector3(x, 0, 0))
	_index_grid(tool, path.samples.size() - 1, COLUMNS)
	return tool.commit()


## Les murs s'ouvrent là où un chemin ou une autre route croise la piste.
func on_shortcut(point: Vector3) -> bool:
	for fork: Cut in forks:
		if fork.path.covers(point, 0.6):
			return true
	for shortcut: Cut in shortcuts:
		var reach := shortcut.path.segments[0].style.width / 2.0 + 0.6
		for sample: Transform3D in shortcut.path.samples:
			if sample.origin.distance_squared_to(point) < reach * reach:
				return true
	return false


func _on_main_road(point: Vector3, shortcut: Cut) -> bool:
	var edge := segments[0].style.width / 2.0 + segments[0].style.shoulder
	for i: int in range(maxi(shortcut.first - 20, 0), mini(shortcut.last + 20, samples.size())):
		if samples[i].origin.distance_squared_to(point) < edge * edge:
			return true
	return false


func _flat(heading: float) -> Vector3:
	return Vector3(sin(heading), 0.0, -cos(heading))


func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _begin() -> void:
	_points.clear()
	_rolls.clear()


func _add(point: Vector3, roll: float) -> void:
	_points.append(point)
	_rolls.append(roll)


func _commit(name: String, style: Style) -> void:
	var first := samples.size()
	for i: int in _points.size():
		var tangent := _points[mini(i + 1, _points.size() - 1)] - _points[maxi(i - 1, 0)]
		var ahead := tangent.normalized()
		var right := ahead.cross(Vector3.UP).normalized().rotated(ahead, _rolls[i])
		_store(Transform3D(Basis(right, right.cross(ahead), -ahead), _points[i]))
	_close(name, style, first)


func _store(sample: Transform3D) -> void:
	var travelled := 0.0
	if not samples.is_empty():
		travelled = distances[-1] + samples[-1].origin.distance_to(sample.origin)
	samples.append(sample)
	distances.append(travelled)


func _close(name: String, style: Style, first: int) -> void:
	var segment := Segment.new()
	segment.name = name
	segment.style = style
	segment.first = first
	segment.last = samples.size() - 1
	segments.append(segment)
	# Deux sections qui se touchent partagent la même orientation : pas de fente au raccord.
	if first > 0 and samples[first - 1].origin.distance_to(samples[first].origin) < 0.01:
		var shared := samples[first - 1].basis.slerp(samples[first].basis, 0.5)
		samples[first - 1].basis = shared
		samples[first].basis = shared


## Surface de conduite d'une section. `main` : le tracé, quand la bande appartient à une autre route.
func _strip(parent: Node3D, segment: Segment, from: float, to: float, style: Style, columns: int, main: RibbonBuilder = null) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(segment.first, segment.last + 1):
		for column: int in columns + 1:
			var x := lerpf(from, to, float(column) / columns)
			tool.set_normal(samples[i].basis.y)
			tool.set_tangent(Plane(samples[i].basis.x, 1.0))
			tool.set_uv(Vector2(x, distances[i]))
			if main: # Là où une autre route recouvre le tracé, ses marquages s'effacent.
				tool.set_uv2(Vector2(float(main.covers(samples[i] * Vector3(x, 0, 0), -0.3)), 0))
			tool.add_vertex(samples[i] * Vector3(x, 0, 0))
	_index_grid(tool, segment.last - segment.first, columns)
	var mesh := tool.commit()

	var body := TrackSurface.new()
	body.name = "%s_%s" % [segment.name.validate_node_name(), style.surface_name]
	body.surface_name = style.surface_name
	body.speed_factor = style.speed_factor
	body.grip_factor = style.grip_factor
	body.antigravity = style.antigravity
	body.trick_ramp = style.trick
	body.dust = style.dust
	body.blades = style.blades
	body.collision_layer = KartController.LAYER_TRACK
	body.collision_mask = 0
	var road := _add_mesh(body, mesh, _road_material(style))
	if style.shoulder > 0.0:
		road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Posé au sol : ombre invisible.
	_add_collision(body, mesh)
	parent.add_child(body, true)
	return road


func _wall(parent: Node3D, segment: Segment, x: float, is_open: Callable) -> void:
	var open: PackedByteArray = []
	for i: int in range(segment.first, segment.last + 1):
		open.append(1 if is_open.call(samples[i] * Vector3(x, 0, 0)) else 0)
	if open.count(0) < 2:
		return
	# La collision dépasse la barrière visible pour retenir un kart qui saute.
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wall_face(solid, segment, Vector2(x, -0.3), Vector2(x, 2.6), open, 0)
	var visual := SurfaceTool.new()
	visual.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := x + signf(x) * WALL_DEPTH
	var top := _barrier_height(segment.style)
	_wall_face(visual, segment, Vector2(x, -0.3), Vector2(x, top), open, 0)
	_wall_face(visual, segment, Vector2(x, top), Vector2(back, top), open, 1)
	_wall_face(visual, segment, Vector2(back, top), Vector2(back, -0.3), open, 2)
	var body := StaticBody3D.new()
	body.name = segment.name.validate_node_name() + "_wall"
	body.collision_layer = KartController.LAYER_WALLS
	body.collision_mask = 0
	_add_mesh(body, visual.commit(), _barrier_material(segment.style)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Évite un moirage.
	_add_collision(body, solid.commit())
	parent.add_child(body, true)


## Là où la piste perd ses bas-côtés, une barrière oblique ramène vers la route au lieu de laisser un trou.
func _funnel(parent: Node3D, wide: Segment, narrow: Segment) -> void:
	var from := wide.style.width / 2.0 + wide.style.shoulder
	var to := narrow.style.width / 2.0 + narrow.style.shoulder
	var end := samples[wide.last]
	if not (wide.style.walls and narrow.style.walls) or from - to < 0.5 or end.origin.distance_to(samples[narrow.first].origin) > 0.01:
		return
	var start := samples[wide.last - FUNNEL]
	for side: float in [-1.0, 1.0]:
		var a := start * Vector3(side * from, 0, 0)
		var b := end * Vector3(side * to, 0, 0)
		if on_shortcut(a) or on_shortcut(b):
			continue
		var back := end.basis.x * side * WALL_DEPTH
		var body := StaticBody3D.new()
		body.collision_layer = KartController.LAYER_WALLS
		body.collision_mask = 0
		var visual := SurfaceTool.new()
		visual.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := _barrier_height(wide.style)
		_quad(visual, a, b, end.basis.y, Vector2(-0.3, top), Vector3.ZERO, Vector3.ZERO, -back.normalized())
		_quad(visual, a, b, end.basis.y, Vector2(top, top), Vector3.ZERO, back, end.basis.y)
		_add_mesh(body, visual.commit(), _barrier_material(wide.style)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var solid := SurfaceTool.new()
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(solid, a, b, end.basis.y, Vector2(-0.3, 2.6), Vector3.ZERO, Vector3.ZERO, -back.normalized())
		_add_collision(body, solid.commit())
		parent.add_child(body, true)


## Panneau de a vers b entre deux hauteurs ; UV du shader de barrière.
func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, up: Vector3, heights: Vector2, low: Vector3, high: Vector3, normal: Vector3) -> void:
	var corners: Array[Vector3] = [a + up * heights.x + low, b + up * heights.x + low, a + up * heights.y + high, b + up * heights.y + high]
	for index: int in [0, 1, 2, 2, 1, 3]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(heights.x if index < 2 else heights.y, a.distance_to(b) * (index % 2)))
		tool.set_uv2(Vector2(1.0 if heights.x == heights.y else 0.0, 0))
		tool.add_vertex(corners[index])


## Bande entre deux points du profil (écart à l'axe, hauteur). `face` : rang de la bande dans le mesh.
func _wall_face(tool: SurfaceTool, segment: Segment, from: Vector2, to: Vector2, open: PackedByteArray, face: int) -> void:
	var out := (to - from).orthogonal().normalized() * signf(from.x)
	for i: int in range(segment.first, segment.last + 1):
		for point: Vector2 in [from, to]:
			tool.set_normal(samples[i].basis * Vector3(-out.x, -out.y, 0))
			tool.set_uv(Vector2(point.y, distances[i]))
			tool.set_uv2(Vector2(face, 0))
			tool.add_vertex(samples[i] * Vector3(point.x, point.y, 0))
	_index_grid(tool, segment.last - segment.first, 1, open, face * 2 * (segment.last - segment.first + 1))


## Les rangées marquées dans `open` sont laissées vides.
func _index_grid(tool: SurfaceTool, rows: int, columns: int, open: PackedByteArray = [], base: int = 0) -> void:
	var stride := columns + 1
	for row: int in rows:
		if not open.is_empty() and (open[row] or open[row + 1]):
			continue
		for column: int in columns:
			var a := base + row * stride + column
			for index: int in [a, a + stride, a + 1, a + 1, a + stride, a + stride + 1]:
				tool.add_index(index)


func _add_mesh(body: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	body.add_child(instance)
	return instance


func _add_collision(body: Node3D, mesh: Mesh) -> void:
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)


## Terre ou sable, d'après la couleur du terrain.
func dust_color() -> Color:
	return offroad_color.lerp(Color(0.55, 0.48, 0.36), 0.6)


func blades_color() -> Color:
	return patch_color.lerp(offroad_color, 0.5) if grassy else Color.TRANSPARENT


## Matière du terrain, partagée par bas-côtés, sol et horizon.
func ground_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/ground.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("patch_color", patch_color)
	material.set_shader_parameter("lawn", 1.0 if grassy else 0.0)
	material.set_shader_parameter("paved", 1.0 if look.paved_ground else 0.0)
	material.set_shader_parameter("water_level", look.water_level)
	return material


func _dirt_material(style: Style) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/dirt.gdshader")
	material.render_priority = -2 # Sous les traces de pneus et l'ombre des karts.
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("base_color", style.color)
	material.set_shader_parameter("turf_color", offroad_color.lightened(0.04))
	material.set_shader_parameter("turf_dry", patch_color)
	material.set_shader_parameter("lawn", 1.0 if grassy else 0.0)
	material.set_shader_parameter("half_width", style.width / 2.0)
	return material


## Rivage : le terrain voisin descend en langues jusqu'à l'altitude `level`.
func blend_shore(material: ShaderMaterial, level: float) -> void:
	material.set_shader_parameter("lawn", 0.0)
	material.set_shader_parameter("turf_above", level)
	material.set_shader_parameter("turf_color", offroad_color)
	material.set_shader_parameter("turf_dry", patch_color)
	material.set_shader_parameter("turf_lawn", 1.0 if grassy else 0.0)


func _barrier_height(style: Style) -> float:
	return 0.7 if style.antigravity else look.barrier_height


func _barrier_material(style: Style) -> ShaderMaterial:
	if look.barrier != TrackLook.Barrier.BLOCKS and not style.antigravity:
		return look.barrier_material()
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/barrier.gdshader")
	material.set_shader_parameter("accent_color", Color(0.25, 0.75, 1.0) if style.antigravity else barrier_color)
	material.set_shader_parameter("base_color", Color(0.3, 0.35, 0.6) if style.antigravity else Color(0.93, 0.93, 0.95))
	material.set_shader_parameter("glow", 0.35 if style.antigravity else 0.0)
	material.set_shader_parameter("masonry", 1.0 if stone_walls and not style.antigravity else 0.0)
	return material


func _road_material(style: Style) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/physics_lab/road.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("dust_color", dust_color())
	material.set_shader_parameter("base_color", style.color)
	material.set_shader_parameter("half_width", style.width / 2.0)
	material.set_shader_parameter("marking", style.marking)
	material.set_shader_parameter("glow", style.glow)
	material.set_shader_parameter("surface_roughness", minf(style.roughness, look.roughness))
	look.dress_road(material)
	return material
