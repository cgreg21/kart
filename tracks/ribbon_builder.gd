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
	var walls := true
	var marking := 1.0
	var glow := 0.0
	var roughness := 0.85

class Segment:
	var name: String
	var style: Style
	var first: int
	var last: int

## Chemin de terre qui relie deux points du tracé par l'intérieur d'un virage.
class Cut:
	## Échantillons du tracé principal où le chemin quitte et rejoint la piste.
	var first: int
	var last: int
	## +1 : le chemin part à droite.
	var side: float
	var path: RibbonBuilder

	## Échantillon du tracé équivalent à un point du chemin.
	func main_index(path_index: int) -> int:
		return roundi(lerpf(first, last, float(path_index) / (path.samples.size() - 1)))

var samples: Array[Transform3D] = []
var distances: PackedFloat32Array = []
var segments: Array[Segment] = []
var shortcuts: Array[Cut] = []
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
## Zones où le terrain est percé, vues de dessus (x, z) : tranchées sous le niveau du sol et lacs.
var trenches: Array[Rect2] = []
var lakes: Array[Rect2] = []

var _position := Vector3.ZERO
## Cap horizontal (rad), positif vers la droite.
var _heading := 0.0
var _roll := 0.0
var _points: PackedVector3Array = []
var _rolls: PackedFloat32Array = []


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


## Virage : angle positif vers la droite, dévers `bank` progressif vers l'intérieur.
func turn(name: String, style: Style, angle: float, radius: float, bank: float = 0.0) -> void:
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
		_add(center + spoke.rotated(Vector3.DOWN, side * total * t) + Vector3.UP * lift, side * deg_to_rad(bank) * ramp)
	_position = center + spoke.rotated(Vector3.DOWN, side * total)
	_heading += side * total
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


## Tremplin de toute la largeur, de plus en plus raide, puis vide de `hole` mètres ; la route reprend au niveau de départ.
func leap(name: String, style: Style, length: float, height: float, hole: float) -> void:
	var start := _position
	var ahead := _flat(_heading)
	var count := maxi(ceili(length / STEP), 2)
	_begin()
	for i: int in count + 1:
		var t := float(i) / count
		_add(start + ahead * length * t + Vector3.UP * height * t * t, 0.0)
	_position = start + ahead * length
	_commit(name, style)
	gap(hole, 0.0)


## Avance sans créer de piste.
func gap(length: float, drop: float) -> void:
	_position += _flat(_heading) * length + Vector3.DOWN * drop


## Point d'une section : `along` de 0 à 1.
func at(section: String, along: float) -> Transform3D:
	return samples[index_at(section, along)]


func index_at(section: String, along: float) -> int:
	var segment := segment_named(section)
	return roundi(lerpf(segment.first, segment.last, along))


func segment_named(section: String) -> Segment:
	for segment: Segment in segments:
		if segment.name == section:
			return segment
	push_error("Section inconnue : " + section)
	return segments[0]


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
			for from: float in [-edge, half]:
				var verge := ground_material(offroad_color.lightened(0.04))
				verge.set_shader_parameter("mown", mown)
				verge.set_shader_parameter("kerb", half if grassy else 0.0)
				verge.set_shader_parameter("wall", edge if segment.style.walls else 0.0)
				_strip(parent, segment, from, from + segment.style.shoulder, grass, 1).material_override = verge
		if segment.style.walls:
			_wall(parent, segment, -edge, on_shortcut)
			_wall(parent, segment, edge, on_shortcut)
	if grassy:
		parent.add_child(VergeGrass.new(self))
	for i: int in segments.size():
		_funnel(parent, segments[i], segments[(i + 1) % segments.size()])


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


## Les murs s'ouvrent là où un chemin croise la piste.
func on_shortcut(point: Vector3) -> bool:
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


func _strip(parent: Node3D, segment: Segment, from: float, to: float, style: Style, columns: int) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(segment.first, segment.last + 1):
		for column: int in columns + 1:
			var x := lerpf(from, to, float(column) / columns)
			tool.set_normal(samples[i].basis.y)
			tool.set_tangent(Plane(samples[i].basis.x, 1.0))
			tool.set_uv(Vector2(x, distances[i]))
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
	_wall_face(visual, segment, Vector2(x, -0.3), Vector2(x, 0.7), open, 0)
	_wall_face(visual, segment, Vector2(x, 0.7), Vector2(back, 0.7), open, 1)
	_wall_face(visual, segment, Vector2(back, 0.7), Vector2(back, -0.3), open, 2)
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
		_quad(visual, a, b, end.basis.y, Vector2(-0.3, 0.7), Vector3.ZERO, Vector3.ZERO, -back.normalized())
		_quad(visual, a, b, end.basis.y, Vector2(0.7, 0.7), Vector3.ZERO, back, end.basis.y)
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
		tool.add_vertex(corners[index])


## Bande entre deux points du profil (écart à l'axe, hauteur). `face` : rang de la bande dans le mesh.
func _wall_face(tool: SurfaceTool, segment: Segment, from: Vector2, to: Vector2, open: PackedByteArray, face: int) -> void:
	var out := (to - from).orthogonal().normalized() * signf(from.x)
	for i: int in range(segment.first, segment.last + 1):
		for point: Vector2 in [from, to]:
			tool.set_normal(samples[i].basis * Vector3(-out.x, -out.y, 0))
			tool.set_uv(Vector2(point.y, distances[i]))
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


func _barrier_material(style: Style) -> ShaderMaterial:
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
	material.set_shader_parameter("surface_roughness", style.roughness)
	return material
