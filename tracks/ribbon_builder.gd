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
## Écart maximal (m) entre deux barrières qui se séparent, à fermer par une pointe.
const NOSE := 9.0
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

## Raccords fondus : chaussée, bas-côtés et barrières changent de largeur en douceur d'une section à l'autre, les autres routes s'écartent du
## tracé en s'évasant, un seuil marque le passage du bitume à l'antigravité.
var seamless := false
## Bassin profond où la route plonge, compris dans `lakes` : voir Landmarks.basin().
var basin := Rect2()
## Bouts de barrière, là où elle s'ouvre : repères sur la chaussée, à coiffer d'une borne.
var barrier_ends: Array[Transform3D] = []

var _position := Vector3.ZERO
## Cap horizontal (rad), positif vers la droite.
var _heading := 0.0
var _roll := 0.0
var _points: PackedVector3Array = []
var _rolls: PackedFloat32Array = []
## Case (x, z) -> échantillons à portée, et demi-largeur de chacun, bas-côtés compris : voir covers().
var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
var _edges: PackedFloat32Array = []
## Avec `seamless` : demi-largeur de la chaussée puis de la chaussée et des bas-côtés, échantillon par échantillon.
var _spans: PackedVector2Array = []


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


## Suit un axe donné point par point : `knots`, à la suite, distance vue de dessus, x, y, z (m) et dévers (degrés, positif vers la droite).
## `sections` : [nom, style, distance où elle finit] ; un style nul laisse un vide.
func follow(knots: PackedFloat32Array, sections: Array[Array]) -> void:
	const FINE := 0.5
	const ROW := 5
	var count := knots.size() / ROW
	var from := 0.0
	var k := 0
	for section: Array in sections:
		var style: Style = section[1]
		var to := minf(section[2], knots[-ROW])
		var points: PackedVector3Array = []
		var rolls: PackedFloat32Array = []
		var travelled: PackedFloat32Array = [0.0]
		var steps := maxi(ceili((to - from) / FINE), 2)
		for i: int in steps + 1:
			var here := lerpf(from, to, float(i) / steps)
			while k < count - 2 and knots[(k + 1) * ROW] <= here:
				k += 1
			var values: PackedFloat32Array = []
			for column: int in range(1, ROW): # Hermite, pentes prises sur les points voisins.
				var ends: PackedFloat32Array = []
				for at: int in [k, k + 1]:
					var before := maxi(at - 1, 0) * ROW
					var after := mini(at + 1, count - 1) * ROW
					ends.append((knots[after + column] - knots[before + column]) / (knots[after] - knots[before]))
				var span := knots[(k + 1) * ROW] - knots[k * ROW]
				var t := (here - knots[k * ROW]) / span
				values.append(cubic(t, knots[k * ROW + column], knots[(k + 1) * ROW + column], ends[0] * span, ends[1] * span))
			points.append(Vector3(values[0], values[1], values[2]))
			rolls.append(deg_to_rad(values[3]))
			if i > 0:
				travelled.append(travelled[-1] + points[i - 1].distance_to(points[i]))
		from = to
		if style == null:
			holes[samples.size() - 1] = points[0].distance_to(points[-1])
			continue
		_begin()
		var rows := maxi(ceili(travelled[-1] / STEP), 2)
		for i: int in rows + 1:
			var want := travelled[-1] * i / rows
			var next := clampi(travelled.bsearch(want), 1, travelled.size() - 1)
			var t := inverse_lerp(travelled[next - 1], travelled[next], want)
			_add(points[next - 1].lerp(points[next], t), lerpf(rolls[next - 1], rolls[next], t))
		_commit(section[0], style)
	_position = samples[-1].origin


static func cubic(t: float, a: float, b: float, rise_a: float, rise_b: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * a + (t3 - 2.0 * t2 + t) * rise_a + (3.0 * t2 - 2.0 * t3) * b + (t3 - t2) * rise_b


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
## `part` : échantillons pour s'écarter du tracé avant de monter ; 0 : elle file droit vers le premier point de passage.
func add_fork(name: String, from: Array, to: Array, via: Array, style: Style, leaps: Array = [], part: int = 28) -> Cut:
	const RUN := 6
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
	var ends: Array[Array] = [[fork.first, from[2], 0.0], [fork.first + RUN, from[2], 0.0], [fork.first + RUN + part, from[2], 0.6, true], [],
			[fork.last - RUN - part, to[2], 0.6, true], [fork.last - RUN, to[2], 0.0], [fork.last, to[2], 0.0]]
	if part == 0:
		ends.remove_at(4)
		ends.remove_at(2)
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
	var near := RUN + part if part else path._points.size() / 2
	var free := path._points.duplicate()
	var leaning := path._rolls.duplicate()
	var apart: PackedFloat32Array = [] # Sans `part` : 0 contre le tracé, 1 une fois écartée ; elle ne se dresse qu'alors.
	apart.resize(free.size())
	for k: int in near:
		_rest_on(path._points, k, fork.first + k, k, style.width / 2.0)
		if to.size() < 4:
			_rest_on(path._points, path._points.size() - 1 - k, fork.last - k, k, style.width / 2.0)
		if part == 0:
			for side: Vector2i in [Vector2i(k, fork.first + k), Vector2i(free.size() - 1 - k, fork.last - k)]:
				apart[side.x] = smoothstep(1.0, 11.0, _beside(free[side.x], side.y, style.width / 2.0)) if k > RUN else 0.0
				path._points[side.x].y = lerpf(path._points[side.x].y, free[side.x].y, apart[side.x])
	for k: int in near: # Une fois toutes les hauteurs connues : l'inclinaison dépend de la pente.
		_lean_on(path, k, fork.first + k, style.width / 2.0)
		if to.size() < 4:
			_lean_on(path, path._points.size() - 1 - k, fork.last - k, style.width / 2.0)
	if part == 0:
		for k: int in free.size():
			var low := lerpf(path._rolls[k], 0.0, smoothstep(0.0, 0.3, apart[k]))
			path._rolls[k] = lerpf(low if absf(path._rolls[k] - leaning[k]) < 0.01 else path._rolls[k], leaning[k], apart[k])
	# Découpe aux tremplins.
	var line := path._points.duplicate()
	var banks := path._rolls.duplicate()
	var start := 0
	for i: int in leaps.size():
		var lip := roundi((leaps[i][0] as float) / STEP)
		var beyond := lip + roundi((leaps[i][2] as float) / STEP)
		var ramp := style.duplicate_style()
		ramp.trick = true
		var stretch := name if i == 0 else "%s, suite %d" % [name, i]
		path._cut(line.slice(start, lip - RAMP + 1), banks.slice(start, lip - RAMP + 1), stretch, style)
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
				_edges.append(span_at(i, segment.style).y if seamless else lerpf(segment.style.width / 2.0 + segment.style.shoulder, tight, squeeze))
				var reach := _edges[-1] + 2.0
				var at := Vector2(samples[i].origin.x, samples[i].origin.z)
				var low := Vector2i(((at - Vector2.ONE * reach) / CELL).floor())
				var high := Vector2i(((at + Vector2.ONE * reach) / CELL).floor())
				for x: int in range(low.x, high.x + 1):
					for y: int in range(low.y, high.y + 1):
						var here := _cells.get(Vector2i(x, y), PackedInt32Array()) as PackedInt32Array
						here.append(i)
						_cells[Vector2i(x, y)] = here


## Demi-largeurs (chaussée, bas-côtés compris) à un échantillon.
func span_at(index: int, style: Style) -> Vector2:
	if not seamless:
		return Vector2(style.width / 2.0, style.width / 2.0 + style.shoulder)
	if _spans.size() != samples.size():
		_measure_spans()
	return _spans[index]


## La section la plus large se resserre à l'approche de sa voisine, des deux côtés du raccord.
func _measure_spans() -> void:
	const BLEND := 12
	_spans.clear()
	for segment: Segment in segments:
		for i: int in range(segment.first, segment.last + 1):
			_spans.append(Vector2(segment.style.width / 2.0, segment.style.width / 2.0 + segment.style.shoulder))
	for k: int in segments.size():
		var before := segments[k]
		var after := segments[(k + 1) % segments.size()]
		if samples[before.last].origin.distance_to(samples[after.first].origin) > 0.05:
			continue
		var tight := _spans[before.last].min(_spans[after.first])
		for i: int in BLEND + 1:
			var t := smoothstep(0.0, 1.0, float(i) / BLEND)
			if before.last - i >= before.first:
				_spans[before.last - i] = _spans[before.last - i].min(tight.lerp(Vector2(before.style.width / 2.0, before.style.width / 2.0 + before.style.shoulder), t))
			if after.first + i <= after.last:
				_spans[after.first + i] = _spans[after.first + i].min(tight.lerp(Vector2(after.style.width / 2.0, after.style.width / 2.0 + after.style.shoulder), t))


## Écart à l'axe prévu pour la largeur normale de la section, ramené à la largeur réelle à cet échantillon.
func _fit(x: float, index: int, style: Style) -> float:
	if not seamless:
		return x
	var half := style.width / 2.0
	var span := span_at(index, style)
	if absf(x) <= half + 0.001:
		return x * span.x / half
	if absf(x) <= half + style.shoulder + 0.001:
		return signf(x) * lerpf(span.x, span.y, (absf(x) - half) / style.shoulder)
	return signf(x) * (span.y + absf(x) - half - style.shoulder)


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
			for tip: int in [0, path.samples.size() - 1]: # Bout du chemin, encore à l'écart de la route.
				var end := path.samples[tip] * Transform3D(Basis.IDENTITY, Vector3(x + signf(x) * WALL_DEPTH / 2.0, 0, 0))
				if not _on_main_road(path.samples[tip] * Vector3(x, 0, 0), shortcut):
					barrier_ends.append(end)
		barrier_ends.append_array(path.barrier_ends)
	var fork_ends := barrier_ends.duplicate()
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
		if seamless:
			_threshold(parent, segments[i], segments[(i + 1) % segments.size()])
		else:
			_funnel(parent, segments[i], segments[(i + 1) % segments.size()])
	if seamless:
		for end: Transform3D in barrier_ends.slice(fork_ends.size()):
			for other: Transform3D in fork_ends:
				var gap := other.origin.distance_to(end.origin)
				if gap > 0.05 and gap < NOSE and absf((end.affine_inverse() * other.origin).x) < 3.5:
					_nose(parent, other, end)


## Une autre route n'a pas de bas-côtés, et ses barrières s'ouvrent sur le tracé `main`.
func _build_fork(parent: Node3D, main: RibbonBuilder) -> void:
	seamless = false
	var shapes := _blend_with(main) if main.seamless else PackedVector2Array()
	for property: StringName in [&"look", &"offroad_color", &"patch_color", &"stone_walls", &"grassy", &"barrier_color"]:
		set(property, main.get(property))
	for segment: Segment in segments:
		var half := segment.style.width / 2.0
		var road := _strip(parent, segment, -half, half, segment.style, 16 if main.seamless else 8, main, shapes)
		(road.material_override as ShaderMaterial).set_shader_parameter("merge_color", main.segments[0].style.color)
		for x: float in [-half, half]:
			_wall(parent, segment, x, main.covers.bind(0.0))
	main.barrier_ends.append_array(barrier_ends)


## Pour chaque échantillon d'une autre route : échantillon voisin du tracé `main`, et débord permis au-delà de sa chaussée (m). La route sort
## du bord du tracé en s'évasant, au lieu d'y poser un rectangle.
func _blend_with(main: RibbonBuilder) -> PackedVector2Array:
	const FLARE := 16.0
	var found: PackedVector2Array = []
	for i: int in samples.size():
		found.append(Vector2(main._nearest(samples[i].origin), 14.0 * smoothstep(0.0, 1.0, minf(i, samples.size() - 1 - i) / FLARE)))
	return found


## Échantillon du tracé le plus proche d'un point.
func _nearest(point: Vector3) -> int:
	var best := 0
	for k: int in samples.size():
		if samples[k].origin.distance_squared_to(point) < samples[best].origin.distance_squared_to(point):
			best = k
	return best


## Seuil de pierre là où la route change de couleur, avec un filet lumineux avant et après une section antigravité.
func _threshold(parent: Node3D, before: Segment, after: Segment) -> void:
	var powered := before.style.antigravity != after.style.antigravity
	if not powered and before.style.color.is_equal_approx(after.style.color) or samples[before.last].origin.distance_to(samples[after.first].origin) > 0.05:
		return
	var here := samples[before.last]
	var half := span_at(before.last, before.style).x
	for part: Array in [[-0.75, 0.75, 0.025, Color(0.96, 0.9, 0.76), 0.0], [-0.2, 0.2, 0.04, Color(0.2, 0.85, 1.0), 1.4]].slice(0, 2 if powered else 1):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for side: float in [-half, half]:
			for z: float in [part[0], part[1]]:
				tool.set_normal(here.basis.y)
				tool.add_vertex(here * Vector3(side, part[2], z))
		var material := StandardMaterial3D.new()
		material.albedo_color = part[3]
		material.roughness = 0.55
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.emission_enabled = part[4] > 0.0
		material.emission = part[3]
		material.emission_energy_multiplier = part[4]
		var band := MeshInstance3D.new()
		band.mesh = tool.commit()
		band.material_override = material
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(band)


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
func _strip(parent: Node3D, segment: Segment, from: float, to: float, style: Style, columns: int, main: RibbonBuilder = null, shapes: PackedVector2Array = []) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(segment.first, segment.last + 1):
		for column: int in columns + 1:
			var x := lerpf(from, to, float(column) / columns)
			tool.set_normal(samples[i].basis.y)
			tool.set_tangent(Plane(samples[i].basis.x, 1.0))
			tool.set_uv(Vector2(x, distances[i]))
			if not shapes.is_empty(): # Débord au-delà de la chaussée du tracé, et au-delà de ce qui est permis : road.gdshader n'en montre que l'utile.
				var beside := main.samples[int(shapes[i].x)].affine_inverse() * (samples[i] * Vector3(x, 0, 0))
				var out := absf(beside.x) - main.span_at(int(shapes[i].x), main._segment_of(int(shapes[i].x)).style).x if absf(beside.y) < 1.2 else 99.0
				tool.set_uv2(Vector2(clampf(out, -20.0, 20.0), clampf(shapes[i].y - out, -20.0, 20.0) if shapes[i].y < 13.9 else 20.0))
			elif main: # Là où une autre route recouvre le tracé, ses marquages s'effacent.
				tool.set_uv2(Vector2(float(main.covers(samples[i] * Vector3(x, 0, 0), -0.3)), 0))
			tool.add_vertex(samples[i] * Vector3(_fit(x, i, segment.style), 0, 0))
	_index_grid(tool, segment.last - segment.first, columns)
	var mesh := tool.commit()

	var body := _surface(segment, style)
	var road := _add_mesh(body, mesh, _road_material(style))
	if not shapes.is_empty():
		(road.material_override as ShaderMaterial).set_shader_parameter("flared", 1.0)
	if style.shoulder > 0.0:
		road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Posé au sol : ombre invisible.
	var laps := _laps(segment, from, to, main) if main and style.antigravity else Vector2i.ZERO
	if laps == Vector2i.ZERO:
		_add_collision(body, mesh)
	else:
		var faces := mesh.get_faces()
		var row := columns * 6
		_add_faces(body, faces.slice(laps.x * row, faces.size() - laps.y * row))
		var joint := _surface(segment, style)
		joint.name = "%s_raccord" % segment.name.validate_node_name()
		joint.antigravity = false
		_add_faces(joint, faces.slice(0, laps.x * row) + faces.slice(faces.size() - laps.y * row))
		parent.add_child(joint, true)
	parent.add_child(body, true)
	return road


func _surface(segment: Segment, style: Style) -> TrackSurface:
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
	return body


## Rangées d'une autre route posées sur une partie ordinaire du tracé, au début et à la fin : l'antigravité n'y prend pas,
## sinon elle s'allumerait un instant sous les karts restés sur le tracé.
func _laps(segment: Segment, from: float, to: float, main: RibbonBuilder) -> Vector2i:
	const PROBES := 8
	const FLAT := 0.94 # Penchée de plus de 20°, il lui faut l'antigravité.
	var rows := segment.last - segment.first
	var laps := Vector2i.ZERO
	for tip: int in 2:
		for k: int in rows / 2:
			var sample := samples[segment.first + k if tip == 0 else segment.last - k]
			var lapped := false
			for probe: int in PROBES + 1:
				lapped = lapped or main.covers(sample * Vector3(lerpf(from, to, float(probe) / PROBES), 0, 0), 0.0)
			if not lapped or sample.basis.y.y < FLAT or main._segment_of(main._nearest(sample.origin)).style.antigravity:
				break
			laps[tip] = k + 1
	return laps


func _wall(parent: Node3D, segment: Segment, x: float, is_open: Callable) -> void:
	var open: PackedByteArray = []
	for i: int in range(segment.first, segment.last + 1):
		open.append(1 if is_open.call(samples[i] * Vector3(_fit(x, i, segment.style), 0, 0)) else 0)
	if open.count(0) < 2:
		return
	for k: int in open.size() - 1:
		if open[k] != open[k + 1]:
			var at := segment.first + k + open[k]
			barrier_ends.append(samples[at] * Transform3D(Basis.IDENTITY, Vector3(_fit(x, at, segment.style) + signf(x) * WALL_DEPTH / 2.0, 0, 0)))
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


## Pointe d'un embranchement : relie le début de la barrière d'une autre route à celui de la barrière du tracé. Sans elle, un kart se coince entre les deux.
func _nose(parent: Node3D, from: Transform3D, to: Transform3D) -> void:
	var a := from.origin
	var b := to.origin
	var up := to.basis.y
	var back := (b - a).cross(up).normalized() * WALL_DEPTH / 2.0
	var top := _barrier_height(segments[0].style)
	var body := StaticBody3D.new()
	body.collision_layer = KartController.LAYER_WALLS
	body.collision_mask = 0
	var visual := SurfaceTool.new()
	visual.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_quad(visual, a + back * side, b + back * side, up, Vector2(-0.3, top), Vector3.ZERO, Vector3.ZERO, back.normalized() * side)
		_quad(solid, a + back * side, b + back * side, up, Vector2(-0.3, 2.6), Vector3.ZERO, Vector3.ZERO, back.normalized() * side)
	_quad(visual, a, b, up, Vector2(top, top), -back, back, up)
	_add_mesh(body, visual.commit(), _barrier_material(segments[0].style)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
			tool.add_vertex(samples[i] * Vector3(_fit(point.x, i, segment.style), point.y, 0))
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
	_add_faces(body, mesh.get_faces())


func _add_faces(body: Node3D, faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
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
	return 0.7 if style.antigravity and not look.barrier_everywhere else look.barrier_height


func _barrier_material(style: Style) -> ShaderMaterial:
	if look.barrier != TrackLook.Barrier.BLOCKS and (not style.antigravity or look.barrier_everywhere):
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
