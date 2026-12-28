class_name KartBody
extends RefCounted
## Silhouettes des karts de KartCatalog, en surfaces procédurales. Cosmétique : l'encombrement physique est commun.

const DARK := Color(0.07, 0.07, 0.09)
const CREAM := Color(0.96, 0.92, 0.82)
const METAL := Color(0.74, 0.77, 0.82)
const GOLD := Color(0.95, 0.72, 0.28)
const LIGHT := Color(1.0, 0.97, 0.84)
const RED := Color(0.75, 0.05, 0.04)
## K-01 et Niko, d'après les planches fournies pour le projet.
const TEAL := Color(0.05, 0.6, 0.55)
const IRON := Color(0.5, 0.49, 0.47)
const FUR := Color(0.36, 0.2, 0.14)
const MASK := Color(0.2, 0.12, 0.09)
const PALE := Color(0.94, 0.83, 0.67)
const LEATHER := Color(0.2, 0.17, 0.16)
const YELLOW := Color(0.95, 0.66, 0.08)
## Tourne une coque pour que son axe Z pointe vers le haut, et son Y vers l'avant.
const UPRIGHT := Vector3(-PI / 2.0, 0, 0)
## Couche un cylindre le long de l'axe X.
const STAND_X := Vector3(0, 0, PI / 2.0)

## Roues avant puis arrière : écart à l'axe, position en longueur, rayon, largeur.
var front: Array[float] = [0.62, -0.7, 0.27, 0.26]
var rear: Array[float] = [0.62, 0.66, 0.27, 0.26]
var driver := Vector3(0, 0, 0)
var exhausts: Array[Vector3] = [Vector3(-0.24, 0.42, 1.0), Vector3(0.24, 0.42, 1.0)]

## Pilote, volant et queue : mesh à part, animé par KartDriver.
var crew := PartMesh.new()
## Articulations du pilote, dans l'ordre de KartDriver.Bone.
var joints: PackedVector3Array = []

var _parts: PartMesh
var _paint: Color
var _shade: Color


## Ajoute la carrosserie et le pilote à `parts` et retourne les points d'ancrage.
static func build(model: int, parts: PartMesh, paint: Color, suit: Color) -> KartBody:
	var body := KartBody.new()
	body._parts = parts
	body._paint = paint
	body._shade = paint.darkened(0.35)
	match model:
		1: body._arrow()
		2: body._bubble()
		3: body._truck()
		4: body._coupe()
		5: body._buggy()
		_: body._standard()
	if model != 0:
		for exhaust: Vector3 in body.exhausts:
			body._pipe(exhaust)
	body._parts = body.crew
	if model == 0:
		body._niko()
	else:
		body._add_driver(model, suit)
	return body


## Roue centrée sur l'origine, axe X, identique des deux côtés. Les rayons rendent la rotation visible.
static func build_wheel(model: int, parts: PartMesh, radius: float, width: float, paint: Color) -> void:
	if model == 0:
		_build_classic_wheel(parts, radius, width)
		return
	var h := width / 2.0
	var rim := radius * (0.56 if model in [3, 5] else 0.64)
	var dish: Color = [METAL, DARK, CREAM, METAL, DARK, CREAM][model]
	var spoke: Color = [METAL, paint, paint, METAL, GOLD, paint][model]
	var spokes: int = [5, 6, 3, 6, 8, 5][model]
	parts.finish = PartMesh.Finish.MATTE
	parts.lathe([Vector2(-h * 0.7, rim * 0.96), Vector2(-h * 0.98, rim * 1.06), Vector2(-h, radius * 0.84), Vector2(-h * 0.84, radius * 0.97),
			Vector2(-h * 0.5, radius), Vector2(h * 0.5, radius), Vector2(h * 0.84, radius * 0.97), Vector2(h, radius * 0.84),
			Vector2(h * 0.98, rim * 1.06), Vector2(h * 0.7, rim * 0.96)], DARK)
	if model in [3, 5]: # Crampons.
		for i: int in 14:
			var angle := TAU * i / 14.0
			parts.box(Vector3(h * 0.95, radius * 0.1, radius * 0.2), Vector3(h * (0.45 if i % 2 == 0 else -0.45), cos(angle) * radius, sin(angle) * radius), DARK, Vector3(angle, 0, 0))
	parts.finish = PartMesh.Finish.PAINT if dish == CREAM else PartMesh.Finish.METAL
	parts.lathe([Vector2(-h * 0.35, 0), Vector2(-h * 0.35, rim * 0.78), Vector2(-h * 0.35, rim * 0.78), Vector2(-h * 0.86, rim * 0.86),
			Vector2(-h * 0.86, rim * 0.86), Vector2(-h * 0.86, rim * 1.02), Vector2(h * 0.86, rim * 1.02), Vector2(h * 0.86, rim * 0.86),
			Vector2(h * 0.86, rim * 0.86), Vector2(h * 0.35, rim * 0.78), Vector2(h * 0.35, rim * 0.78), Vector2(h * 0.35, 0)], dish, Vector3.ZERO, Vector3.ZERO, 14)
	parts.finish = PartMesh.Finish.PAINT if spoke == paint else PartMesh.Finish.METAL
	for i: int in spokes:
		var angle := TAU * i / spokes
		parts.box(Vector3(h * 1.4, rim * 0.86, rim * 1.5 / spokes), Vector3(0, cos(angle), sin(angle)) * rim * 0.43, spoke, Vector3(angle, 0, 0))
	parts.finish = PartMesh.Finish.PAINT
	parts.cylinder(rim * 0.26, rim * 0.26, h * 1.7, Vector3.ZERO, paint if spoke != paint else CREAM, Vector3(0, 0, PI / 2.0), 10)
	if model == 2: # Flancs blancs.
		for side: float in [-1.0, 1.0]:
			parts.torus(radius * 0.76, radius * 0.05, CREAM, Vector3(side * h * 0.97, 0, 0), Vector3.ZERO, 20)


static func _build_classic_wheel(parts: PartMesh, radius: float, width: float) -> void:
	var h := width / 2.0
	var rim := radius * 0.56
	var profile: PackedVector2Array = [Vector2(-h * 0.7, rim * 0.96), Vector2(-h * 0.98, rim * 1.08), Vector2(-h, radius * 0.8), Vector2(-h * 0.84, radius * 0.96)]
	for x: float in [-0.42, 0.42]: # Deux rainures.
		profile.append_array([Vector2(h * (x - 0.05), radius), Vector2(h * x, radius * 0.96), Vector2(h * (x + 0.05), radius)])
	profile.append_array([Vector2(h * 0.84, radius * 0.96), Vector2(h, radius * 0.8), Vector2(h * 0.98, rim * 1.08), Vector2(h * 0.7, rim * 0.96)])
	parts.finish = PartMesh.Finish.MATTE
	parts.lathe(profile, LEATHER.darkened(0.25), Vector3.ZERO, Vector3.ZERO, 20)
	parts.finish = PartMesh.Finish.PAINT
	parts.lathe([Vector2(-h * 0.45, 0), Vector2(-h * 0.45, rim * 0.72), Vector2(-h * 0.45, rim * 0.72), Vector2(-h * 0.96, rim * 0.86), Vector2(-h * 0.92, rim * 1.02),
			Vector2(h * 0.92, rim * 1.02), Vector2(h * 0.96, rim * 0.86), Vector2(h * 0.45, rim * 0.72), Vector2(h * 0.45, rim * 0.72), Vector2(h * 0.45, 0)], TEAL, Vector3.ZERO, Vector3.ZERO, 14)
	for i: int in 5: # Évidements : on voit la roue tourner.
		var angle := TAU * i / 5.0
		parts.cylinder(rim * 0.13, rim * 0.13, h * 0.94, Vector3(0, cos(angle), sin(angle)) * rim * 0.5, TEAL.darkened(0.65), STAND_X, 5)
	parts.finish = PartMesh.Finish.METAL
	parts.lathe([Vector2(-h * 0.8, 0), Vector2(-h * 0.76, rim * 0.18), Vector2(-h * 0.6, rim * 0.25), Vector2(h * 0.6, rim * 0.25), Vector2(h * 0.76, rim * 0.18), Vector2(h * 0.8, 0)], METAL, Vector3.ZERO, Vector3.ZERO, 9)


## Voile du planeur, centrée sur son mât.
static func build_glider(parts: PartMesh, paint: Color) -> void:
	parts.finish = PartMesh.Finish.PAINT
	for i: int in 7: # Laizes alternées, cintrées vers les pointes.
		var sections: Array = []
		for k: int in 3:
			var x := (i + k / 2.0 - 3.5) * 0.45
			sections.append([x, 0.12 - x * x * 0.14, 0.46 - x * x * 0.09, 0.03])
		parts.loft(sections, paint if i % 2 == 0 else CREAM, Vector3.ZERO, Vector3(0, PI / 2.0, deg_to_rad(6.0)), 3.0, 8, 1)
	parts.finish = PartMesh.Finish.METAL
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * 0.3, -1.0, 0.25), Vector3(side * 0.42, -0.45, 0.1), Vector3(side * 0.75, 0.03, 0.05)] as Array[Vector3], 0.028, METAL, 6)


## Hélice carénée, axe Z, qui sort à l'arrière sous l'eau.
static func build_propeller(parts: PartMesh, paint: Color) -> void:
	parts.finish = PartMesh.Finish.PAINT
	parts.torus(0.37, 0.05, paint, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 20)
	parts.finish = PartMesh.Finish.METAL
	parts.lathe([Vector2(-0.16, 0.0), Vector2(-0.12, 0.06), Vector2(0.02, 0.09), Vector2(0.12, 0.07), Vector2(0.12, 0.0)], GOLD, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 12)
	for i: int in 3:
		parts.loft([[0.05, 0.0, 0.05, 0.02], [0.2, 0.0, 0.11, 0.018], [0.33, 0.0, 0.08, 0.012]], GOLD, Vector3.ZERO, Vector3(TAU * i / 3.0, PI / 2.0, deg_to_rad(55.0)), 2.4, 8, 1)


## Aileron de plongée d'un côté (`side` : -1 ou 1), attaché à l'origine.
static func build_fin(parts: PartMesh, side: float, paint: Color) -> void:
	parts.finish = PartMesh.Finish.PAINT
	parts.loft([[0.0, 0.0, 0.24, 0.05], [side * 0.35, 0.02, 0.2, 0.04], [side * 0.58, 0.06, 0.12, 0.025]], paint, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 2.6, 10)
	parts.loft([[side * 0.58, 0.06, 0.125, 0.03], [side * 0.7, 0.09, 0.07, 0.02]], CREAM, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 2.6, 10)


## K-01 Classic : capot bombé à bande crème, calandre chromée, moteur à ailettes derrière le siège, échappement en mégaphone.
func _standard() -> void:
	front = [0.66, -0.76, 0.29, 0.27]
	rear = [0.76, 0.64, 0.4, 0.42]
	driver = Vector3(0, 0.05, 0.0)
	exhausts = [Vector3(-0.42, 1.06, 1.2)]
	_floor(0.34, -1.0, 0.98, 0.2)
	_paint_on()
	_parts.loft([[-1.24, 0.33, 0.2, 0.09], [-1.17, 0.35, 0.29, 0.15], [-0.85, 0.42, 0.35, 0.21], [-0.5, 0.48, 0.4, 0.24], [-0.32, 0.49, 0.4, 0.23]], _paint, Vector3.ZERO, Vector3.ZERO, 2.7, 20)
	_parts.loft([[-1.215, 0.345, 0.085, 0.105], [-1.165, 0.365, 0.09, 0.15], [-0.85, 0.436, 0.105, 0.212], [-0.5, 0.496, 0.12, 0.242], [-0.31, 0.506, 0.12, 0.232]], CREAM, Vector3.ZERO, Vector3.ZERO, 7.0, 10)
	for side: float in [-1.0, 1.0]: # Flancs échancrés au niveau du pilote.
		_parts.loft([[-0.42, 0.47, 0.07, 0.22], [-0.15, 0.4, 0.08, 0.17], [0.15, 0.39, 0.08, 0.16], [0.36, 0.45, 0.08, 0.21], [0.5, 0.5, 0.07, 0.24]], _paint, Vector3(side * 0.36, 0, 0), Vector3.ZERO, 3.4)
		_parts.loft([[-0.17, 0.0, 0.1, 0.1], [-0.05, 0.0, 0.125, 0.125], [0.12, -0.02, 0.1, 0.11], [0.32, -0.05, 0.03, 0.04]], _paint, Vector3(side * 0.37, 0.52, -0.94), Vector3.ZERO, 2.0)
	_parts.loft([[0.42, 0.48, 0.38, 0.22], [0.56, 0.5, 0.42, 0.24], [0.98, 0.5, 0.41, 0.23], [1.08, 0.49, 0.37, 0.17]], _paint, Vector3.ZERO, Vector3.ZERO, 5.0, 18)

	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[-1.262, 0.33, 0.17, 0.065], [-1.2, 0.34, 0.2, 0.08]], DARK, Vector3.ZERO, Vector3.ZERO, 2.8, 14, 1)
	_parts.box(Vector3(0.34, 0.15, 0.03), Vector3(0, 0.5, 1.085), DARK)
	_parts.finish = PartMesh.Finish.METAL
	_ring(Vector3(0, 0.33, -1.255), Vector2(0.215, 0.105), 0.032)
	_ring(Vector3(0, 0.5, 1.095), Vector2(0.18, 0.085), 0.02)
	for i: int in 3:
		_parts.box(Vector3(0.32, 0.016, 0.03), Vector3(0, 0.29 + i * 0.04, -1.265), METAL.darkened(0.25))
		_parts.box(Vector3(0.3, 0.018, 0.03), Vector3(0, 0.455 + i * 0.045, 1.1), METAL.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		_parts.torus(0.105, 0.022, METAL, Vector3(side * 0.37, 0.52, -1.09), Vector3(0, PI / 2.0, 0), 16)
		_parts.tube([Vector3(side * 0.2, 0.25, -1.16), Vector3(side * 0.36, 0.25, -1.13), Vector3(side * 0.45, 0.26, -1.0), Vector3(side * 0.42, 0.29, -0.8)] as Array[Vector3], 0.04, METAL, 8, 2)
		_parts.tube([Vector3(side * 0.46, 0.27, -0.4), Vector3(side * 0.48, 0.26, 0.0), Vector3(side * 0.47, 0.29, 0.2), Vector3(side * 0.43, 0.45, 0.26), Vector3(side * 0.36, 0.5, 0.26)] as Array[Vector3], 0.05, METAL, 8, 2)
	_axles()
	_seat(Vector3(0, 0.42, 0.42), 0.3, 0.68)
	_lamps(Vector3(0.37, 0.52, -1.07), 0.088)
	_stops(Vector3(0.31, 0.58, 1.07), 0.042)

	# Moteur : carter, ailettes, culasse et prise d'air.
	_parts.finish = PartMesh.Finish.METAL
	_parts.loft([[-0.19, 0.0, 0.2, 0.09], [0.19, 0.0, 0.2, 0.09]], IRON, Vector3(0, 0.77, 0.78), Vector3.ZERO, 6.0, 12, 1)
	_parts.box(Vector3(0.32, 0.28, 0.3), Vector3(0, 0.95, 0.78), IRON.darkened(0.45))
	for i: int in 5:
		_parts.loft([[-0.2, 0.0, 0.22, 0.013], [0.2, 0.0, 0.22, 0.013]], METAL.darkened(0.12), Vector3(0, 0.87 + i * 0.047, 0.78), Vector3.ZERO, 6.0, 8, 1)
	_parts.loft([[-0.18, 0.0, 0.2, 0.035], [0.18, 0.0, 0.2, 0.035]], METAL, Vector3(0, 1.115, 0.78), Vector3.ZERO, 5.0, 12, 1)
	_parts.loft([[-0.11, 0.0, 0.13, 0.055], [0.12, 0.0, 0.13, 0.055]], METAL, Vector3(0, 1.2, 0.78), Vector3.ZERO, 5.0, 12, 1)
	for x: float in [-0.13, 0.13]:
		for z: float in [0.66, 0.9]:
			_parts.sphere(0.025, 0.04, Vector3(x, 1.15, z), GOLD, 6)
		_parts.sphere(0.035, 0.07, Vector3(x, 0.77, 0.975), METAL, 8)
	_parts.tube([Vector3(-0.17, 0.86, 0.84), Vector3(-0.3, 0.84, 0.88), Vector3(-0.35, 0.9, 0.96)] as Array[Vector3], 0.05, GOLD.darkened(0.35), 8, 2)
	var horn := Vector3(deg_to_rad(-36.0), deg_to_rad(-16.0), 0)
	_parts.loft([[0.0, 0.0, 0.06, 0.06], [0.05, 0.0, 0.075, 0.075], [0.22, 0.0, 0.1, 0.1], [0.32, 0.0, 0.115, 0.115]], METAL, Vector3(-0.35, 0.89, 0.95), horn, 2.0, 14)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[0.31, 0.0, 0.09, 0.09], [0.326, 0.0, 0.09, 0.09]], DARK, Vector3(-0.35, 0.89, 0.95), horn, 2.0, 12, 1)
	_parts.box(Vector3(0.18, 0.05, 0.03), Vector3(0, 1.2, 0.9), DARK)


## Cerclage chromé d'une calandre, face à l'axe Z.
func _ring(at: Vector3, half: Vector2, radius: float) -> void:
	var points: Array[Vector3] = []
	for i: int in 17:
		var angle := TAU * i / 16.0
		points.append(at + Vector3(signf(cos(angle)) * pow(absf(cos(angle)), 0.6) * half.x, signf(sin(angle)) * pow(absf(sin(angle)), 0.6) * half.y, 0))
	_parts.tube(points, radius, METAL, 6, 1)


## Niko, raton laveur mécano : lunettes relevées, salopette, gants et queue rayée.
func _niko() -> void:
	var d := driver
	const TAIL: Array[Vector3] = [Vector3(0.2, 0.62, 0.36), Vector3(0.42, 0.86, 0.46), Vector3(0.6, 1.0, 0.68), Vector3(0.7, 1.24, 0.86), Vector3(0.64, 1.5, 0.92), Vector3(0.52, 1.66, 0.84)]
	_set_joints(d + Vector3(0, 0, -0.02), [TAIL[0], TAIL[2], TAIL[3]], d + Vector3(0, 1.35, 0.42))
	_parts.finish = PartMesh.Finish.MATTE
	_bone(KartDriver.Bone.TORSO)
	_parts.loft([[0.0, 0.0, 0.18, 0.15], [0.2, 0.0, 0.19, 0.16], [0.4, 0.0, 0.22, 0.15], [0.52, 0.0, 0.18, 0.13], [0.6, 0.0, 0.1, 0.09]], CREAM, d + Vector3(0, 0.4, 0.15), UPRIGHT)
	_parts.loft([[0.0, 0.0, 0.19, 0.162], [0.18, 0.0, 0.2, 0.172], [0.32, 0.0, 0.16, 0.17]], _paint, d + Vector3(0, 0.4, 0.15), UPRIGHT, 3.2)
	_parts.loft([[0.12, 0.0, 0.205, 0.178], [0.17, 0.0, 0.205, 0.178]], LEATHER, d + Vector3(0, 0.4, 0.15), UPRIGHT, 3.2, 14, 1)
	_parts.torus(0.13, 0.055, CREAM.darkened(0.04), d + Vector3(0, 0.99, 0.16), STAND_X)
	for side: float in [-1.0, 1.0]:
		_bone(KartDriver.Bone.TORSO)
		_parts.tube([d + Vector3(side * 0.1, 0.7, -0.02), d + Vector3(side * 0.12, 0.94, 0.03), d + Vector3(side * 0.12, 0.98, 0.16), d + Vector3(side * 0.1, 0.9, 0.29), d + Vector3(side * 0.08, 0.68, 0.31)] as Array[Vector3], 0.03, _paint, 6, 2)
		_parts.box(Vector3(0.05, 0.05, 0.03), d + Vector3(side * 0.11, 0.83, -0.015), YELLOW)
		_bone(KartDriver.Bone.LEFT if side < 0.0 else KartDriver.Bone.RIGHT)
		_parts.tube([d + Vector3(side * 0.2, 0.88, 0.14), d + Vector3(side * 0.34, 0.78, 0.05), d + Vector3(side * 0.31, 0.745, -0.02)] as Array[Vector3], 0.083, CREAM, 8)
		_parts.tube([d + Vector3(side * 0.31, 0.745, -0.02), d + Vector3(side * 0.21, 0.74, -0.14)] as Array[Vector3], 0.055, FUR.lightened(0.25), 7, 1)
		_parts.sphere(0.088, 0.17, d + Vector3(side * 0.17, 0.745, -0.2), LEATHER, 10)
		_bone(KartDriver.Bone.ROOT)
		_parts.tube([d + Vector3(side * 0.12, 0.47, 0.05), d + Vector3(side * 0.17, 0.62, -0.18), d + Vector3(side * 0.16, 0.5, -0.4)] as Array[Vector3], 0.095, _paint, 8, 2)
	_parts.finish = PartMesh.Finish.METAL
	_parts.tube([d + Vector3(0, 0.76, -0.23), d + Vector3(0, 0.6, -0.48)] as Array[Vector3], 0.035, METAL, 7, 1)
	_steering_wheel(d + Vector3(0, 0.76, -0.23), 0.155, LEATHER)
	_bone(KartDriver.Bone.HEAD)
	_niko_head(d + Vector3(0, 1.25, 0.12))
	_striped_tail(TAIL)


func _niko_head(head: Vector3) -> void:
	_parts.finish = PartMesh.Finish.MATTE
	_parts.sphere(0.28, 0.52, head, FUR, 14)
	for side: float in [-1.0, 1.0]:
		_parts.sphere(0.135, 0.23, head + Vector3(side * 0.14, -0.1, -0.09), PALE, 10)
		var tilt := Vector3(-PI / 2.0, 0, 0)
		var ear := head + Vector3(side * 0.18, 0.14, 0.02)
		_parts.loft([[0.0, side * 0.0, 0.1, 0.035], [0.12, 0.0, 0.105, 0.035], [0.22, 0.0, 0.07, 0.03], [0.27, 0.0, 0.02, 0.012]], PALE, ear, tilt + Vector3(0, 0, -side * 0.42), 2.0, 10, 1)
		_parts.loft([[0.0, 0.0, 0.07, 0.048], [0.11, 0.0, 0.075, 0.048], [0.18, 0.0, 0.05, 0.042], [0.225, 0.0, 0.012, 0.01]], FUR.darkened(0.15), ear, tilt + Vector3(0, 0, -side * 0.42), 2.0, 10, 1)
		_parts.loft([[-0.03, 0.0, 0.05, 0.03], [0.02, 0.0, 0.11, 0.08], [0.09, 0.0, 0.1, 0.08]], MASK, head + Vector3(side * 0.12, 0.0, -0.235), Vector3(0, side * 0.42, side * 0.45), 2.0, 12, 1)
		_parts.sphere(0.045, 0.05, head + Vector3(side * 0.12, 0.105, -0.225), PALE, 8)
		for i: int in 3: # Favoris.
			_spike(head + Vector3(side * 0.2, 0.02 - i * 0.075, -0.02 + i * 0.01), Vector3(side, -0.25 - i * 0.3, 0.25), 0.2 - i * 0.02, 0.07, PALE if i == 1 else FUR)
	_parts.sphere(0.1, 0.15, head + Vector3(0, -0.09, -0.245), PALE, 12)
	_parts.sphere(0.055, 0.07, head + Vector3(0, -0.155, -0.265), Color(0.62, 0.12, 0.12), 8)
	_paint_on()
	_parts.sphere(0.038, 0.06, head + Vector3(0, -0.05, -0.335), DARK, 8)
	for side: float in [-1.0, 1.0]:
		_parts.sphere(0.05, 0.115, head + Vector3(side * 0.1, 0.02, -0.252), Color(0.97, 0.96, 0.93), 8)
		_parts.sphere(0.036, 0.09, head + Vector3(side * 0.094, 0.018, -0.279), Color(0.3, 0.13, 0.05), 8)
		_parts.sphere(0.012, 0.024, head + Vector3(side * 0.085, 0.045, -0.315), Color.WHITE, 5)

	_parts.finish = PartMesh.Finish.MATTE
	for i: int in 5: # Mèches du dessus.
		_spike(head + Vector3((i - 2) * 0.06, 0.22, -0.08 + absf(i - 2) * 0.05), Vector3((i - 2) * 0.35, 1.0, 0.75), 0.24 - absf(i - 2) * 0.03, 0.065, FUR.lightened(0.06))
	for row: int in 3: # Pelage de la nuque, en trois rangs.
		for i: int in 7:
			var angle := deg_to_rad((i - 3) * 27.0 + (13.0 if row == 1 else 0.0))
			var out := Vector3(sin(angle), [0.55, -0.16, -0.62][row], cos(angle))
			_spike(head + Vector3(0, [0.1, -0.02, -0.08][row], 0) + out.normalized() * 0.2, Vector3(out.x, [0.35, -0.75, -1.0][row], out.z), [0.2, 0.2, 0.22][row], 0.085, FUR.lightened([0.08, 0.03, 0.0][row]))

	# Lunettes relevées, sangle et boucle.
	_bone(KartDriver.Bone.GOGGLES)
	_parts.arch(head + Vector3(0, 0.1, 0), 0.292, 0.065, 0.03, 40.0, 320.0, YELLOW, STAND_X, 18)
	_parts.finish = PartMesh.Finish.METAL
	_parts.arch(head + Vector3(0, 0.15, 0.01), 0.275, 0.15, 0.075, -50.0, 50.0, METAL.darkened(0.15), STAND_X, 10)
	_parts.box(Vector3(0.11, 0.1, 0.035), head + Vector3(0, 0.1, 0.305), METAL)
	_parts.finish = PartMesh.Finish.PAINT
	_parts.box(Vector3(0.06, 0.05, 0.03), head + Vector3(0, 0.1, 0.315), LEATHER)
	_parts.arch(head + Vector3(0, 0.15, 0.01), 0.292, 0.1, 0.07, -43.0, 43.0, Color(0.12, 0.62, 0.62), STAND_X, 10)


## Mèche pointue de `length` mètres.
func _spike(at: Vector3, toward: Vector3, length: float, width: float, color: Color) -> void:
	var out := toward.normalized()
	_parts.loft([[0.0, 0.0, width, width * 0.5], [length, 0.0, 0.006, 0.006]], color, at, Vector3(-asin(out.y), atan2(out.x, out.z), 0), 2.0, 5, 1)


func _striped_tail(points: Array[Vector3]) -> void:
	const BANDS := 8
	const FINE := 3
	var curve := Curve3D.new()
	for i: int in points.size():
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -tangent, tangent)
	var rings: Array[PackedVector3Array] = []
	for i: int in BANDS * FINE + 1:
		var t := float(i) / (BANDS * FINE)
		var place := curve.sample_baked_with_rotation(t * curve.get_baked_length())
		var radius := 0.02 + 0.165 * pow(sin(PI * clampf(0.12 + 0.88 * t, 0.0, 1.0)), 0.5)
		var ring: PackedVector3Array = []
		for j: int in 12:
			ring.append(place * (Vector3(cos(TAU * j / 12.0), sin(TAU * j / 12.0), 0) * radius))
		rings.append(ring)
	_parts.finish = PartMesh.Finish.MATTE
	for band: int in BANDS:
		_parts.bones = []
		for i: int in FINE + 1: # Chaque anneau glisse d'un os au suivant : la queue plie sans cassure.
			_parts.bones.append(KartDriver.Bone.TAIL + minf(float(band * FINE + i) / (BANDS * FINE) * 3.0, 2.0))
		_parts.skin(rings.slice(band * FINE, (band + 1) * FINE + 1), PALE.darkened(0.12) if band % 2 == 0 else MASK.lightened(0.05))


## Flèche : monoplace effilée, ailerons à dérives, prise d'air au-dessus du pilote.
func _arrow() -> void:
	front = [0.7, -0.9, 0.26, 0.24]
	rear = [0.7, 0.8, 0.33, 0.36]
	driver = Vector3(0, -0.16, 0.04)
	exhausts = [Vector3(0, 0.44, 1.2)]
	_floor(0.5, -0.4, 1.0, 0.18)
	_paint_on()
	_parts.loft([[-1.56, 0.22, 0.05, 0.03], [-1.48, 0.24, 0.1, 0.06], [-1.05, 0.31, 0.14, 0.1], [-0.55, 0.4, 0.22, 0.16], [-0.2, 0.45, 0.28, 0.2], [0.2, 0.45, 0.3, 0.2], [0.6, 0.44, 0.25, 0.2], [1.0, 0.42, 0.15, 0.14], [1.14, 0.42, 0.1, 0.1]], _paint)
	_parts.loft([[-1.5, 0.255, 0.03, 0.05], [-1.05, 0.325, 0.045, 0.1], [-0.55, 0.415, 0.06, 0.16], [-0.38, 0.44, 0.06, 0.18]], CREAM, Vector3.ZERO, Vector3.ZERO, 5.0)
	_parts.loft([[0.47, 0.8, 0.13, 0.2], [0.56, 0.8, 0.13, 0.22], [0.8, 0.7, 0.09, 0.22], [1.08, 0.54, 0.03, 0.12]], _paint)
	_wing(1.5, 0.3, 0.04, Vector3(0, 0.19, -1.42), CREAM, 4.0, 0.03)
	_wing(1.4, 0.14, 0.03, Vector3(0, 0.28, -1.28), _paint, 14.0, 0.02)
	_wing(1.2, 0.34, 0.05, Vector3(0, 0.98, 1.12), _paint, 9.0, 0.0)
	_wing(1.2, 0.18, 0.04, Vector3(0, 1.1, 1.26), CREAM, 22.0, 0.0)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-1.58, 0.27, 0.02, 0.1], [-1.4, 0.29, 0.022, 0.14], [-1.2, 0.3, 0.02, 0.12]], _paint, Vector3(side * 0.74, 0, 0), Vector3.ZERO, 4.0)
		_parts.loft([[0.9, 0.9, 0.022, 0.16], [1.1, 0.92, 0.025, 0.25], [1.36, 0.96, 0.022, 0.22]], CREAM, Vector3(side * 0.61, 0, 0), Vector3.ZERO, 5.0)
		_parts.loft([[-0.3, 0.36, 0.11, 0.13], [-0.1, 0.36, 0.15, 0.16], [0.25, 0.35, 0.15, 0.14], [0.5, 0.33, 0.07, 0.09]], CREAM, Vector3(side * 0.4, 0, 0), Vector3.ZERO, 3.6)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[0.455, 0.84, 0.09, 0.1], [0.5, 0.84, 0.09, 0.1]], DARK)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-0.32, 0.36, 0.08, 0.09], [-0.25, 0.36, 0.08, 0.09]], DARK, Vector3(side * 0.41, 0, 0), Vector3.ZERO, 3.6)
		_parts.tube([Vector3(side * 0.1, 0.5, 1.0), Vector3(side * 0.12, 0.92, 1.12)] as Array[Vector3], 0.025, DARK, 6, 1)
	_axles()
	_cockpit(0.63, 0.14, 0.23, 0.36)
	_stops(Vector3(0.0, 0.62, 1.12), 0.05)


## Puce : coque ronde, ailes bombées, gros phares et antenne.
func _bubble() -> void:
	front = [0.52, -0.5, 0.23, 0.24]
	rear = [0.52, 0.48, 0.23, 0.24]
	driver = Vector3(0, 0.1, 0.02)
	exhausts = [Vector3(0.2, 0.3, 0.86)]
	_floor(0.36, -0.7, 0.7, 0.2)
	_paint_on()
	_parts.loft([[-0.86, 0.44, 0.14, 0.1], [-0.82, 0.45, 0.28, 0.2], [-0.66, 0.48, 0.4, 0.29], [-0.3, 0.54, 0.47, 0.35], [0.15, 0.57, 0.48, 0.36], [0.55, 0.53, 0.42, 0.32], [0.76, 0.48, 0.28, 0.21], [0.82, 0.46, 0.14, 0.1]], _paint, Vector3.ZERO, Vector3.ZERO, 2.3, 20)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-0.83, 0.48, 0.03, 0.17], [-0.66, 0.5, 0.045, 0.285], [-0.3, 0.56, 0.05, 0.345]], CREAM, Vector3(side * 0.1, 0, 0), Vector3.ZERO, 4.0, 10)
		for axle: Array[float] in [front, rear]:
			_parts.arch(Vector3(side * 0.51, axle[2], axle[1]), 0.29, 0.3, 0.07, 5.0, 175.0, _paint)
			_parts.arch(Vector3(side * 0.66, axle[2], axle[1]), 0.29, 0.03, 0.09, 5.0, 175.0, CREAM)
	_parts.finish = PartMesh.Finish.METAL
	for side: float in [-1.0, 1.0]:
		_parts.torus(0.125, 0.03, METAL, Vector3(side * 0.25, 0.6, -0.76), Vector3(0, PI / 2.0, 0))
	_parts.tube([Vector3(-0.44, 0.27, -0.8), Vector3(-0.25, 0.26, -0.93), Vector3(0.25, 0.26, -0.93), Vector3(0.44, 0.27, -0.8)] as Array[Vector3], 0.05, METAL)
	_parts.tube([Vector3(-0.44, 0.27, 0.78), Vector3(-0.25, 0.26, 0.88), Vector3(0.25, 0.26, 0.88), Vector3(0.44, 0.27, 0.78)] as Array[Vector3], 0.05, METAL)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.tube([Vector3(-0.13, 0.42, -0.85), Vector3(0, 0.37, -0.875), Vector3(0.13, 0.42, -0.85)] as Array[Vector3], 0.022, DARK, 6)
	_parts.tube([Vector3(0.3, 0.75, 0.55), Vector3(0.34, 1.2, 0.62), Vector3(0.32, 1.6, 0.78)] as Array[Vector3], 0.016, DARK, 5)
	_paint_on()
	_parts.sphere(0.09, 0.18, Vector3(0.32, 1.64, 0.79), Color(1.0, 0.82, 0.15), 12)
	_cockpit(0.92, 0.18, 0.31, 0.33)
	_lamps(Vector3(0.25, 0.6, -0.76), 0.115)
	_stops(Vector3(0.25, 0.56, 0.72), 0.07)


## Mastoc : camion trapu, calandre chromée, moteur apparent, benne et cheminées.
func _truck() -> void:
	front = [0.76, -0.76, 0.36, 0.36]
	rear = [0.76, 0.76, 0.38, 0.42]
	driver = Vector3(0, 0.26, -0.02)
	exhausts = [Vector3(-0.3, 0.4, 1.2), Vector3(0.3, 0.4, 1.2)]
	_floor(0.44, -1.1, 1.1, 0.38, 0.12)
	_paint_on()
	_parts.loft([[-1.16, 0.7, 0.36, 0.24], [-1.1, 0.71, 0.42, 0.28], [-0.7, 0.76, 0.45, 0.31], [-0.28, 0.8, 0.46, 0.31], [-0.22, 0.8, 0.42, 0.27]], _paint, Vector3.ZERO, Vector3.ZERO, 4.5)
	_parts.loft([[0.34, 0.86, 0.5, 0.3], [0.38, 0.88, 0.54, 0.34], [0.46, 0.88, 0.54, 0.34], [0.5, 0.86, 0.5, 0.3]], _paint, Vector3.ZERO, Vector3.ZERO, 5.0, 14, 1)
	_parts.loft([[1.14, 0.8, 0.5, 0.2], [1.18, 0.8, 0.54, 0.24], [1.24, 0.8, 0.54, 0.24], [1.28, 0.8, 0.5, 0.2]], _paint, Vector3.ZERO, Vector3.ZERO, 6.0, 14, 1)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[0.42, 0.82, 0.05, 0.22], [1.2, 0.82, 0.05, 0.22]], _paint, Vector3(side * 0.51, 0, 0), Vector3.ZERO, 5.0, 12, 1)
		_parts.arch(Vector3(side * 0.76, 0.36, -0.76), 0.47, 0.4, 0.08, 10.0, 165.0, _shade)
		_parts.arch(Vector3(side * 0.76, 0.38, 0.76), 0.49, 0.44, 0.08, 15.0, 170.0, _shade)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.box(Vector3(0.96, 0.05, 0.76), Vector3(0, 0.66, 0.82), Color(0.55, 0.36, 0.2))
	_parts.loft([[-1.19, 0.7, 0.29, 0.18], [-1.14, 0.7, 0.29, 0.18]], DARK, Vector3.ZERO, Vector3.ZERO, 5.0, 14, 1)
	_parts.finish = PartMesh.Finish.METAL
	for i: int in 5:
		_parts.loft([[-1.22, 0.7, 0.022, 0.18], [-1.17, 0.7, 0.022, 0.18]], METAL, Vector3((i - 2) * 0.12, 0, 0), Vector3.ZERO, 3.0, 8, 1)
	_wing(1.5, 0.16, 0.2, Vector3(0, 0.38, -1.27), METAL, 0.0, 0.0, 4.0)
	_wing(1.3, 0.14, 0.14, Vector3(0, 0.48, 1.3), METAL, 0.0, 0.0, 4.0)
	_parts.box(Vector3(0.34, 0.14, 0.4), Vector3(0, 1.1, -0.68), DARK)
	for side: float in [-1.0, 1.0]:
		for i: int in 3: # Pipes d'échappement du moteur.
			_parts.tube([Vector3(side * 0.16, 1.1, -0.82 + i * 0.14), Vector3(side * 0.3, 1.12, -0.82 + i * 0.14), Vector3(side * 0.34, 1.0, -0.78 + i * 0.14)] as Array[Vector3], 0.035, METAL, 6, 2)
		_parts.tube([Vector3(side * 0.62, 0.5, 0.2), Vector3(side * 0.62, 0.8, 0.28), Vector3(side * 0.62, 1.5, 0.3), Vector3(side * 0.66, 1.64, 0.4)] as Array[Vector3], 0.07, METAL, 10)
	_parts.cylinder(0.13, 0.13, 0.12, Vector3(0, 1.22, -0.68), METAL, Vector3.ZERO, 14)
	_cockpit(1.02, 0.12, 0.36, 0.32)
	_parts.finish = PartMesh.Finish.METAL
	for side: float in [-1.0, 1.0]:
		_parts.lathe([Vector2(-0.06, 0.06), Vector2(0.02, 0.115), Vector2(0.06, 0.115), Vector2(0.06, 0.08)], METAL, Vector3(side * 0.41, 0.82, -1.13), Vector3(0, PI / 2.0, 0), 14)
	_lamps(Vector3(0.41, 0.82, -1.15), 0.085)
	_stops(Vector3(0.42, 0.8, 1.27), 0.06)


## Rafale : coupé bas en coin, hanches larges, grand becquet et bandeau de feux.
func _coupe() -> void:
	front = [0.68, -0.74, 0.28, 0.28]
	rear = [0.71, 0.7, 0.3, 0.34]
	driver = Vector3(0, -0.06, 0.06)
	exhausts = [Vector3(-0.3, 0.28, 1.14), Vector3(0.3, 0.28, 1.14)]
	_floor(0.5, -1.1, 1.05, 0.18)
	_paint_on()
	_parts.loft([[-1.26, 0.27, 0.34, 0.04], [-1.2, 0.29, 0.44, 0.08], [-0.85, 0.36, 0.47, 0.14], [-0.4, 0.44, 0.46, 0.2], [0.05, 0.46, 0.45, 0.21], [0.55, 0.5, 0.48, 0.23], [0.95, 0.5, 0.48, 0.2], [1.1, 0.49, 0.42, 0.14]], _paint, Vector3.ZERO, Vector3.ZERO, 3.4, 18)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-1.21, 0.302, 0.05, 0.08], [-0.85, 0.373, 0.06, 0.14], [-0.4, 0.453, 0.07, 0.2]], CREAM, Vector3(side * 0.11, 0, 0), Vector3.ZERO, 5.0, 10)
		_parts.arch(Vector3(side * 0.66, 0.28, -0.74), 0.35, 0.3, 0.08, 20.0, 170.0, _paint)
		_parts.arch(Vector3(side * 0.69, 0.3, 0.7), 0.38, 0.36, 0.09, 10.0, 165.0, _paint)
		_parts.loft([[-0.42, 0.22, 0.06, 0.05], [0.0, 0.24, 0.08, 0.07], [0.36, 0.26, 0.06, 0.06]], CREAM, Vector3(side * 0.56, 0, 0), Vector3.ZERO, 4.0)
	_wing(1.5, 0.34, 0.05, Vector3(0, 1.05, 1.16), _paint, 12.0, 0.08)
	_wing(1.3, 0.26, 0.05, Vector3(0, 0.17, -1.22), CREAM, 0.0, 0.02)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[0.98, 1.08, 0.02, 0.09], [1.16, 1.12, 0.022, 0.13], [1.36, 1.17, 0.02, 0.11]], CREAM, Vector3(side * 0.75, 0, 0), Vector3.ZERO, 4.0)
	_parts.finish = PartMesh.Finish.MATTE
	for side: float in [-1.0, 1.0]:
		_parts.tube([Vector3(side * 0.34, 0.62, 0.9), Vector3(side * 0.36, 0.85, 0.96), Vector3(side * 0.36, 1.05, 1.12)] as Array[Vector3], 0.035, DARK, 6)
	for i: int in 3: # Persiennes du capot moteur.
		_wing(0.5, 0.1, 0.03, Vector3(0, 0.735, 0.62 + i * 0.13), DARK, 24.0, 0.0)
	for i: int in 5: # Diffuseur.
		_parts.box(Vector3(0.025, 0.12, 0.26), Vector3((i - 2) * 0.1, 0.24, 1.02), DARK)
	_parts.finish = PartMesh.Finish.LAMP
	for side: float in [-1.0, 1.0]:
		_wing(0.22, 0.17, 0.05, Vector3(side * 0.29, 0.385, -1.08), Color(0.6, 0.95, 1.0), -12.0, 0.0)
	_parts.finish = PartMesh.Finish.STOP
	_wing(0.74, 0.06, 0.06, Vector3(0, 0.55, 1.08), RED, 0.0, 0.0)
	_axles()
	_cockpit(0.67, 0.12, 0.29, 0.38)
	_paint_on() # Saute-vent teinté.
	_parts.arch(Vector3(0, 0.74, 0.12), 0.36, 0.16, 0.02, -55.0, 55.0, Color(0.12, 0.2, 0.28), Vector3(0, 0, PI / 2.0))


## Dune : châssis tubulaire, arceau, rampe de phares et roue de secours.
func _buggy() -> void:
	front = [0.7, -0.84, 0.31, 0.24]
	rear = [0.72, 0.7, 0.4, 0.4]
	driver = Vector3(0, 0.12, 0.02)
	exhausts = [Vector3(-0.16, 0.66, 1.1), Vector3(0.16, 0.66, 1.1)]
	_floor(0.32, -0.95, 0.9, 0.36)
	_paint_on()
	_parts.loft([[-1.12, 0.46, 0.14, 0.06], [-1.06, 0.48, 0.22, 0.11], [-0.75, 0.56, 0.29, 0.17], [-0.4, 0.62, 0.33, 0.19], [-0.3, 0.62, 0.3, 0.16]], _paint, Vector3.ZERO, Vector3.ZERO, 3.4)
	_parts.loft([[-1.08, 0.495, 0.05, 0.1], [-0.75, 0.573, 0.07, 0.17], [-0.38, 0.633, 0.08, 0.19]], CREAM, Vector3.ZERO, Vector3.ZERO, 5.0, 10)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-0.4, 0.5, 0.05, 0.12], [-0.1, 0.52, 0.08, 0.17], [0.35, 0.52, 0.08, 0.17], [0.5, 0.52, 0.05, 0.12]], CREAM, Vector3(side * 0.4, 0, 0), Vector3.ZERO, 4.0)
		_parts.arch(Vector3(side * 0.72, 0.4, 0.7), 0.5, 0.36, 0.05, 50.0, 150.0, _paint)
		_parts.arch(Vector3(side * 0.7, 0.31, -0.84), 0.4, 0.24, 0.05, 50.0, 140.0, _paint)
		_parts.tube([Vector3(side * 0.3, 0.55, -0.95), Vector3(side * 0.4, 0.95, -0.5), Vector3(side * 0.42, 1.5, -0.24), Vector3(side * 0.42, 1.64, 0.0),
				Vector3(side * 0.42, 1.62, 0.36), Vector3(side * 0.42, 1.1, 0.62), Vector3(side * 0.34, 0.6, 1.0)] as Array[Vector3], 0.038, _paint, 8)
		_parts.tube([Vector3(side * 0.42, 1.56, 0.44), Vector3(side * 0.44, 0.6, 0.4)] as Array[Vector3], 0.032, _paint, 6, 1)
		_parts.tube([Vector3(side * 0.42, 1.0, 0.66), Vector3(-side * 0.42, 1.55, 0.44)] as Array[Vector3], 0.025, _paint, 6, 1)
	for bar: Vector3 in [Vector3(0.42, 1.5, -0.24), Vector3(0.42, 1.62, 0.36), Vector3(0.4, 0.95, -0.5), Vector3(0.34, 0.6, 1.0)]:
		_parts.tube([Vector3(-bar.x, bar.y, bar.z), bar] as Array[Vector3], 0.032, _paint, 6, 1)
	_parts.finish = PartMesh.Finish.METAL
	_parts.loft([[0.56, 0.6, 0.2, 0.14], [0.7, 0.62, 0.24, 0.17], [0.95, 0.6, 0.2, 0.14]], METAL.darkened(0.3), Vector3.ZERO, Vector3.ZERO, 4.0)
	_parts.tube([Vector3(-0.4, 0.42, -1.05), Vector3(-0.25, 0.42, -1.22), Vector3(0.25, 0.42, -1.22), Vector3(0.4, 0.42, -1.05)] as Array[Vector3], 0.04, METAL)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.76, 0.62]: # Amortisseurs.
			_parts.tube([Vector3(side * 0.3, 0.72 if z < 0.0 else 0.86, z), Vector3(side * 0.55, 0.36, z)] as Array[Vector3], 0.05, GOLD, 8, 1)
	var spare := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-18.0), PI / 2.0, 0)), Vector3(0, 1.06, 0.78))
	_parts.finish = PartMesh.Finish.MATTE
	_parts.torus(0.2, 0.095, DARK, spare.origin, Vector3(0, PI / 2.0, deg_to_rad(18.0)), 18)
	_parts.finish = PartMesh.Finish.PAINT
	_parts.lathe([Vector2(-0.05, 0), Vector2(-0.05, 0.14), Vector2(0.05, 0.14), Vector2(0.05, 0)], CREAM, spare.origin, Vector3(0, PI / 2.0, deg_to_rad(18.0)))
	_axles()
	_seat(Vector3(0, 0.52, 0.38), 0.26, 0.5)
	for x: float in [0.12, 0.31]:
		_lamps(Vector3(x, 1.63, -0.24), 0.085)
	_lamps(Vector3(0.17, 0.52, -1.04), 0.06)
	_stops(Vector3(0.34, 0.62, 1.04), 0.05)


func _add_driver(model: int, suit: Color) -> void:
	var d := driver
	var helmet := CREAM if model == 5 else suit.lightened(0.25)
	var gloves := CREAM if model != 5 else _paint
	_set_joints(d, [d, d, d], d + Vector3(0, 1.34, 0.42))
	_parts.finish = PartMesh.Finish.MATTE
	_bone(KartDriver.Bone.TORSO)
	_parts.torus(0.12, 0.05, gloves, d + Vector3(0, 0.99, 0.15), Vector3(0, 0, PI / 2.0))
	_parts.loft([[0.0, 0.0, 0.17, 0.14], [0.2, 0.0, 0.18, 0.15], [0.4, 0.0, 0.23, 0.15], [0.52, 0.0, 0.2, 0.13], [0.6, 0.0, 0.1, 0.09]], suit, d + Vector3(0, 0.4, 0.17), UPRIGHT)
	_parts.loft([[0.02, 0.0, 0.05, 0.15], [0.2, 0.0, 0.05, 0.16], [0.4, 0.0, 0.05, 0.16], [0.5, 0.0, 0.05, 0.14]], gloves, d + Vector3(0, 0.4, 0.17), UPRIGHT, 5.0, 10)
	for side: float in [-1.0, 1.0]:
		_bone(KartDriver.Bone.LEFT if side < 0.0 else KartDriver.Bone.RIGHT)
		_parts.tube([d + Vector3(side * 0.2, 0.88, 0.17), d + Vector3(side * 0.33, 0.76, 0.06), d + Vector3(side * 0.17, 0.74, -0.18)] as Array[Vector3], 0.075, suit, 8)
		_parts.sphere(0.085, 0.17, d + Vector3(side * 0.16, 0.745, -0.2), gloves, 10)
	_bone(KartDriver.Bone.ROOT)
	_parts.tube([d + Vector3(0, 0.74, -0.22), d + Vector3(0, 0.6, -0.5)] as Array[Vector3], 0.025, DARK, 6, 1)
	_steering_wheel(d + Vector3(0, 0.74, -0.22), 0.15, DARK)
	_bone(KartDriver.Bone.HEAD)

	var head := d + Vector3(0, 1.22, 0.14)
	_paint_on()
	_parts.sphere(0.27, 0.53, head, helmet, 20)
	_parts.arch(head + Vector3(0, 0.01, 0), 0.268, 0.19, 0.035, -72.0, 72.0, DARK, Vector3(0, 0, PI / 2.0), 10)
	_parts.arch(head, 0.265, 0.05, 0.03, -40.0, 40.0, DARK.lightened(0.2), Vector3(0, 0, PI / 2.0), 6)
	if model != 4 and model != 1:
		_parts.arch(head, 0.262, 0.08, 0.03, 45.0, 200.0, _paint if model != 2 else CREAM)
	match model: # Chaque casque a son signe distinctif.
		1: # Dérive et queue profilée.
			_parts.loft([[-0.12, 0.24, 0.02, 0.05], [0.1, 0.3, 0.03, 0.1], [0.36, 0.3, 0.02, 0.12]], _paint, head, Vector3.ZERO, 3.0)
			_parts.loft([[0.0, 0.0, 0.25, 0.25], [0.18, 0.02, 0.21, 0.2], [0.3, 0.03, 0.15, 0.13], [0.36, 0.03, 0.08, 0.07]], helmet, head, Vector3.ZERO, 2.2)
		2: # Oreilles.
			for side: float in [-1.0, 1.0]:
				_parts.sphere(0.12, 0.24, head + Vector3(side * 0.21, 0.23, 0), helmet, 12)
				_parts.sphere(0.08, 0.16, head + Vector3(side * 0.215, 0.235, -0.06), CREAM, 10)
		3: # Cornes.
			for side: float in [-1.0, 1.0]:
				_parts.torus(0.075, 0.025, METAL, head + Vector3(side * 0.24, 0.12, 0), Vector3(0, 0, side * 0.44))
				_parts.loft([[0.0, 0.0, 0.075, 0.075], [0.13, 0.02, 0.06, 0.06], [0.25, 0.09, 0.035, 0.035], [0.32, 0.17, 0.008, 0.008]], CREAM, head + Vector3(side * 0.22, 0.1, 0), Vector3(deg_to_rad(-25.0), side * PI / 2.0, 0), 2.0, 10)
		4: # Crête.
			for i: int in 5:
				var angle := deg_to_rad(50.0 + i * 27.0)
				_parts.loft([[0.0, 0.0, 0.035, 0.075], [0.1, 0.0, 0.03, 0.06], [0.2, -0.04, 0.01, 0.015]], _paint, head + Vector3(0, sin(angle), -cos(angle)) * 0.24, Vector3(angle + PI, 0, 0), 2.4, 8)
		5: # Lunettes relevées et foulard.
			_bone(KartDriver.Bone.GOGGLES)
			_parts.arch(head + Vector3(0, 0.12, 0), 0.262, 0.1, 0.06, -45.0, 45.0, Color(0.3, 0.75, 0.95), Vector3(0, 0, PI / 2.0))
			_parts.finish = PartMesh.Finish.MATTE
			_bone(KartDriver.Bone.TORSO)
			_parts.loft([[0.0, 0.0, 0.05, 0.03], [0.2, 0.05, 0.07, 0.025], [0.4, 0.0, 0.08, 0.02]], _paint, d + Vector3(0.08, 0.98, 0.26))


## Os qui porte les pièces ajoutées ensuite.
func _bone(bone: KartDriver.Bone) -> void:
	_parts.bones = [bone]


## Hanches, cou, épaules, volant, trois points de la queue et attache des lunettes ; les mains tiennent le volant à ±0,17 m.
func _set_joints(d: Vector3, tail: Array[Vector3], goggles: Vector3) -> void:
	joints = [Vector3.ZERO, d + Vector3(0, 0.45, 0.17), d + Vector3(0, 1.0, 0.14), d + Vector3(-0.2, 0.88, 0.16), d + Vector3(0.2, 0.88, 0.16), d + Vector3(0, 0.75, -0.2)]
	joints.append_array(tail)
	joints.append(goggles)


## Volant à une branche : on le voit tourner.
func _steering_wheel(at: Vector3, radius: float, color: Color) -> void:
	_bone(KartDriver.Bone.WHEEL)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.torus(radius, 0.025, color, at, Vector3(0, PI / 2.0, deg_to_rad(-25.0)))
	_parts.box(Vector3(radius * 1.9, 0.035, 0.02), at, METAL.darkened(0.3), Vector3(deg_to_rad(-25.0), 0, 0))


func _paint_on() -> void:
	_parts.finish = PartMesh.Finish.PAINT


func _floor(half_width: float, from: float, to: float, y: float, half_height: float = 0.06) -> void:
	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[from, y, half_width * 0.6, half_height], [lerpf(from, to, 0.3), y, half_width, half_height], [to, y, half_width, half_height]], DARK, Vector3.ZERO, Vector3.ZERO, 5.0, 12, 1)


## Bras de suspension, du châssis aux roues.
func _axles() -> void:
	_parts.finish = PartMesh.Finish.METAL
	for axle: Array[float] in [front, rear]:
		for side: float in [-1.0, 1.0]:
			for offset: float in [-0.12, 0.12]:
				_parts.tube([Vector3(side * 0.16, axle[2] + 0.08, axle[1] + offset * 1.4), Vector3(side * (axle[0] - 0.05), axle[2], axle[1] + offset * 0.3)] as Array[Vector3], 0.024, METAL, 6, 1)


## Aile en travers du kart ; `pitch` relève le bord arrière, `rise` les extrémités.
func _wing(span: float, chord: float, thickness: float, at: Vector3, color: Color, pitch: float, rise: float, square: float = 2.6) -> void:
	var h := span / 2.0
	_parts.loft([[-h, rise, chord * 0.42, thickness * 0.4], [-h * 0.6, rise * 0.25, chord / 2.0, thickness / 2.0], [h * 0.6, rise * 0.25, chord / 2.0, thickness / 2.0],
			[h, rise, chord * 0.42, thickness * 0.4]], color, at, Vector3(0, PI / 2.0, deg_to_rad(-pitch)), square, 10)


## Baquet à dossier.
func _seat(at: Vector3, half_width: float, height: float) -> void:
	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[0.0, 0.0, half_width * 0.9, 0.06], [height * 0.4, 0.0, half_width, 0.075], [height * 0.8, 0.0, half_width * 0.85, 0.07], [height, 0.0, half_width * 0.5, 0.05]], DARK, at, UPRIGHT + Vector3(deg_to_rad(12.0), 0, 0), 3.2)


## Ouverture du poste de pilotage : fond sombre et bourrelet.
func _cockpit(y: float, z: float, half_width: float, half_length: float) -> void:
	_parts.finish = PartMesh.Finish.MATTE
	_parts.loft([[-half_length, 0.0, half_width * 0.3, 0.03], [-half_length * 0.7, 0.0, half_width * 0.75, 0.03], [0.0, 0.0, half_width, 0.03], [half_length * 0.7, 0.0, half_width * 0.75, 0.03], [half_length, 0.0, half_width * 0.3, 0.03]], DARK, Vector3(0, y, z))
	var rim: Array[Vector3] = []
	for i: int in 13:
		rim.append(Vector3(sin(TAU * i / 12.0) * half_width, y + 0.02, z + cos(TAU * i / 12.0) * half_length))
	_parts.tube(rim, 0.034, DARK.lightened(0.1), 6, 2)


func _pipe(at: Vector3) -> void:
	_parts.finish = PartMesh.Finish.METAL
	_parts.lathe([Vector2(-0.18, 0.0), Vector2(-0.18, 0.055), Vector2(0.1, 0.06), Vector2(0.14, 0.085), Vector2(0.17, 0.085), Vector2(0.17, 0.065), Vector2(0.17, 0.065), Vector2(0.06, 0.05)], METAL, at, Vector3(0, -PI / 2.0, 0), 12)
	_parts.finish = PartMesh.Finish.MATTE
	_parts.sphere(0.055, 0.11, at + Vector3(0, 0, 0.06), DARK, 8)


## Paire de phares, symétrique par rapport à l'axe.
func _lamps(at: Vector3, radius: float) -> void:
	_parts.finish = PartMesh.Finish.LAMP
	for side: float in [-1.0, 1.0]:
		_parts.sphere(radius, radius * 2.0, Vector3(side * at.x, at.y, at.z), LIGHT, 12)


func _stops(at: Vector3, radius: float) -> void:
	_parts.finish = PartMesh.Finish.STOP
	for side: float in ([-1.0, 1.0] if at.x > 0.0 else [1.0]):
		_parts.sphere(radius, radius * 2.0, Vector3(side * at.x, at.y, at.z), RED, 10)
