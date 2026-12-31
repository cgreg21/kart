class_name KartBody
extends RefCounted
## Silhouettes des karts de KartCatalog, en surfaces procédurales ou sculptées (KartSculpt). Cosmétique : l'encombrement physique est commun.

const DARK := Color(0.07, 0.07, 0.09)
const CREAM := Color(0.96, 0.92, 0.82)
const METAL := Color(0.74, 0.77, 0.82)
const GOLD := Color(0.95, 0.72, 0.28)
const LIGHT := Color(1.0, 0.97, 0.84)
const RED := Color(0.75, 0.05, 0.04)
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

## Modèles de KartSculpt qui remplacent les pièces procédurales ; vide : aucun.
var sculpted_chassis: String = ""
var sculpted_wheel: String = ""
var sculpted_driver: String = ""
## Visage-écran du pilote ; vide : visage animé par ses os.
var sculpted_screen: String = ""
## Modèle qui contient le volant, objet à part nommé « <modèle>_volant » ; vide : le volant fait partie du pilote.
var sculpted_helm: String = ""
## Axe de la colonne de direction, vers le pilote.
var column := KartDriver.COLUMN
## Couleur d'équipe.
var team: Color
## Arrière du kart, où l'hélice de plongée se fixe.
var stern: float = 0.0
## Demi-largeur de la caisse, où les ailerons de plongée se fixent.
var flank: float = 0.52
## Hauteur du planeur, au-dessus de l'arceau et des oreilles.
var mast: float = 1.75

var _parts: PartMesh
var _shade: Color


## Ajoute la carrosserie et le pilote à `parts` et retourne les points d'ancrage.
static func build(model: int, parts: PartMesh, paint: Color, suit: Color) -> KartBody:
	var body := KartBody.new()
	body._parts = parts
	body.team = paint
	body._shade = paint.darkened(0.35)
	match model:
		0: body._sculpted("bolide", "raton", [0.595, -0.743, 0.296, 0.255], [0.596, 0.789, 0.396, 0.444], Vector3(0, 0.633, 0.774), [Vector3(-0.33, 1.0, 1.25)], 1.1, 0.38, 1.95)
		1: body._sculpted("fusee", "lapine", [0.599, -0.686, 0.308, 0.331], [0.579, 0.796, 0.308, 0.349], Vector3(0, 0.632, 0.775),
				[Vector3(-0.4, 0.8, 1.08), Vector3(0.4, 0.8, 1.08), Vector3(0, 0.5, 1.02)], 1.05, 0.4)
		2: # Zap, robot au visage animé sur sa visière.
			body._sculpted("eclair", "robot", [0.626, -0.599, 0.277, 0.314], [0.616, 0.929, 0.348, 0.335], Vector3(0, 0.701, 0.713), [Vector3(0, 0.46, 1.3)], 1.2, 0.45)
			body.sculpted_screen = "pilote_robot_ecran"
		3: body._sculpted("enclume", "bouc", [0.728, -0.781, 0.391, 0.375], [0.698, 0.817, 0.398, 0.436], Vector3(0, 0.621, 0.784), [Vector3(0, 1.38, 1.3)], 1.2, 0.51, 1.95)
		4: body._sculpted("vague", "chat", [0.551, -0.701, 0.277, 0.357], [0.571, 0.754, 0.352, 0.418], Vector3(0, 0.605, 0.796), [Vector3(0, 0.83, 1.2), Vector3(0, 0.7, 1.2)], 1.1, 0.4)
		5: body._sculpted("buggy", "fennec", [0.785, -0.735, 0.387, 0.320], [0.781, 0.931, 0.387, 0.326], Vector3(0, 0.313, 0.950), [Vector3(0.23, 0.6, 1.2)], 1.25, 0.68, 1.95)
		6: body._sculpted("requin", "loutre", [0.592, -0.710, 0.298, 0.304], [0.584, 0.809, 0.304, 0.322], Vector3(0, 0.582, 0.813), [Vector3(0, 0.42, 1.2)], 1.2, 0.48)
		7: body._sculpted("vipere", "vipere", [0.620, -0.603, 0.357, 0.423], [0.596, 0.863, 0.377, 0.455], Vector3(0, 0.552, 0.834), [Vector3(-0.3, 0.38, 1.3), Vector3(0.3, 0.38, 1.3)], 1.3, 0.56)
		8: body._sculpted("depanneuse", "sanglier", [0.634, -0.649, 0.358, 0.401], [0.634, 0.533, 0.395, 0.403], Vector3(0, 0.688, 0.726), [Vector3(-0.35, 0.4, 1.0), Vector3(0.35, 0.4, 1.0)], 1.0, 0.6, 2.0)
		9: body._sculpted("nocturne", "nocturne", [0.583, -0.726, 0.299, 0.384], [0.611, 0.696, 0.304, 0.359], Vector3(0, 0.559, 0.829), [Vector3(-0.2, 0.3, 1.15), Vector3(0.2, 0.3, 1.15)], 1.1, 0.66)
		10: body._sculpted("crabe", "crabe", [0.753, -0.432, 0.376, 0.474], [0.749, 0.859, 0.390, 0.491], Vector3(0, 0.628, 0.778), [Vector3(0, 0.78, 1.28)], 1.25, 0.67, 2.0)
		11: body._sculpted("locomotive", "salamandre", [0.686, -0.595, 0.417, 0.425], [0.680, 0.764, 0.433, 0.437], Vector3(0, 0.726, 0.688), [Vector3(0, 0.6, 1.2)], 1.2, 0.6, 2.0)
		12: body._sculpted("neige", "hibou", [0.568, -0.775, 0.348, 0.328], [0.563, 0.769, 0.348, 0.345], Vector3(0, 0.551, 0.834), [Vector3(0, 0.5, 1.2)], 1.2, 0.41, 1.95)
		_: body._standard()
	if body.sculpted_driver:
		return body
	for exhaust: Vector3 in body.exhausts:
		body._pipe(exhaust)
		body.stern = maxf(body.stern, exhaust.z)
	body._parts = body.crew
	body._add_driver(model, suit)
	return body


## Roue centrée sur l'origine, axe X, identique des deux côtés. Les rayons rendent la rotation visible.
static func build_wheel(model: int, parts: PartMesh, radius: float, width: float, paint: Color) -> void:
	model %= 6 # Six dessins, pour les karts sans roue sculptée.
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


## K-01 Classic et Niko : sculptés dans Blender d'après les planches du projet. Seuls les points d'ancrage sont ici.
func _standard() -> void:
	sculpted_chassis = "k01"
	sculpted_wheel = "roue"
	sculpted_driver = "niko"
	front = [0.66, -0.76, 0.29, 0.27]
	rear = [0.76, 0.64, 0.4, 0.42]
	exhausts = [Vector3(-0.4, 1.05, 1.17)]
	stern = 0.95
	joints = KartSculpt.joints(sculpted_driver)


## Modèles déposés puis retopologisés (tools/blender/retopo.py et pilotes.py) : kart_<kart>, roue_<kart> et pilote_<pilot>.
## Roues avant et arrière comme `front`, puis axe du volant, échappements, `stern`, `flank` et `mast`. Cotes relevées par retopo.py (« ANCRAGE »).
func _sculpted(kart: String, pilot: String, front_axle: Array[float], rear_axle: Array[float], axis: Vector3, pipes: Array[Vector3], back: float, side: float, height: float = 1.75) -> void:
	sculpted_chassis = "kart_" + kart
	sculpted_wheel = "roue_" + kart
	sculpted_helm = sculpted_chassis
	sculpted_driver = "pilote_" + pilot
	front = front_axle
	rear = rear_axle
	column = axis
	exhausts = pipes
	stern = back
	flank = side
	mast = height
	joints = KartSculpt.joints(sculpted_driver)


## Mastoc : camion trapu, calandre chromée, moteur apparent, benne et cheminées.
func _truck() -> void:
	front = [0.76, -0.76, 0.36, 0.36]
	rear = [0.76, 0.76, 0.38, 0.42]
	driver = Vector3(0, 0.26, -0.02)
	exhausts = [Vector3(-0.3, 0.4, 1.2), Vector3(0.3, 0.4, 1.2)]
	_floor(0.44, -1.1, 1.1, 0.38, 0.12)
	_paint_on()
	_parts.loft([[-1.16, 0.7, 0.36, 0.24], [-1.1, 0.71, 0.42, 0.28], [-0.7, 0.76, 0.45, 0.31], [-0.28, 0.8, 0.46, 0.31], [-0.22, 0.8, 0.42, 0.27]], team, Vector3.ZERO, Vector3.ZERO, 4.5)
	_parts.loft([[0.34, 0.86, 0.5, 0.3], [0.38, 0.88, 0.54, 0.34], [0.46, 0.88, 0.54, 0.34], [0.5, 0.86, 0.5, 0.3]], team, Vector3.ZERO, Vector3.ZERO, 5.0, 14, 1)
	_parts.loft([[1.14, 0.8, 0.5, 0.2], [1.18, 0.8, 0.54, 0.24], [1.24, 0.8, 0.54, 0.24], [1.28, 0.8, 0.5, 0.2]], team, Vector3.ZERO, Vector3.ZERO, 6.0, 14, 1)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[0.42, 0.82, 0.05, 0.22], [1.2, 0.82, 0.05, 0.22]], team, Vector3(side * 0.51, 0, 0), Vector3.ZERO, 5.0, 12, 1)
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


## Dune : châssis tubulaire, arceau, rampe de phares et roue de secours.
func _buggy() -> void:
	front = [0.7, -0.84, 0.31, 0.24]
	rear = [0.72, 0.7, 0.4, 0.4]
	driver = Vector3(0, 0.12, 0.02)
	exhausts = [Vector3(-0.16, 0.66, 1.1), Vector3(0.16, 0.66, 1.1)]
	_floor(0.32, -0.95, 0.9, 0.36)
	_paint_on()
	_parts.loft([[-1.12, 0.46, 0.14, 0.06], [-1.06, 0.48, 0.22, 0.11], [-0.75, 0.56, 0.29, 0.17], [-0.4, 0.62, 0.33, 0.19], [-0.3, 0.62, 0.3, 0.16]], team, Vector3.ZERO, Vector3.ZERO, 3.4)
	_parts.loft([[-1.08, 0.495, 0.05, 0.1], [-0.75, 0.573, 0.07, 0.17], [-0.38, 0.633, 0.08, 0.19]], CREAM, Vector3.ZERO, Vector3.ZERO, 5.0, 10)
	for side: float in [-1.0, 1.0]:
		_parts.loft([[-0.4, 0.5, 0.05, 0.12], [-0.1, 0.52, 0.08, 0.17], [0.35, 0.52, 0.08, 0.17], [0.5, 0.52, 0.05, 0.12]], CREAM, Vector3(side * 0.4, 0, 0), Vector3.ZERO, 4.0)
		_parts.arch(Vector3(side * 0.72, 0.4, 0.7), 0.5, 0.36, 0.05, 50.0, 150.0, team)
		_parts.arch(Vector3(side * 0.7, 0.31, -0.84), 0.4, 0.24, 0.05, 50.0, 140.0, team)
		_parts.tube([Vector3(side * 0.3, 0.55, -0.95), Vector3(side * 0.4, 0.95, -0.5), Vector3(side * 0.42, 1.5, -0.24), Vector3(side * 0.42, 1.64, 0.0),
				Vector3(side * 0.42, 1.62, 0.36), Vector3(side * 0.42, 1.1, 0.62), Vector3(side * 0.34, 0.6, 1.0)] as Array[Vector3], 0.038, team, 8)
		_parts.tube([Vector3(side * 0.42, 1.56, 0.44), Vector3(side * 0.44, 0.6, 0.4)] as Array[Vector3], 0.032, team, 6, 1)
		_parts.tube([Vector3(side * 0.42, 1.0, 0.66), Vector3(-side * 0.42, 1.55, 0.44)] as Array[Vector3], 0.025, team, 6, 1)
	for bar: Vector3 in [Vector3(0.42, 1.5, -0.24), Vector3(0.42, 1.62, 0.36), Vector3(0.4, 0.95, -0.5), Vector3(0.34, 0.6, 1.0)]:
		_parts.tube([Vector3(-bar.x, bar.y, bar.z), bar] as Array[Vector3], 0.032, team, 6, 1)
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
	var gloves := CREAM if model != 5 else team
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
	_parts.arch(head, 0.262, 0.08, 0.03, 45.0, 200.0, team)
	match model: # Chaque casque a son signe distinctif.
		3: # Cornes.
			for side: float in [-1.0, 1.0]:
				_parts.torus(0.075, 0.025, METAL, head + Vector3(side * 0.24, 0.12, 0), Vector3(0, 0, side * 0.44))
				_parts.loft([[0.0, 0.0, 0.075, 0.075], [0.13, 0.02, 0.06, 0.06], [0.25, 0.09, 0.035, 0.035], [0.32, 0.17, 0.008, 0.008]], CREAM, head + Vector3(side * 0.22, 0.1, 0), Vector3(deg_to_rad(-25.0), side * PI / 2.0, 0), 2.0, 10)
		5: # Lunettes relevées et foulard.
			_bone(KartDriver.Bone.GOGGLES)
			_parts.arch(head + Vector3(0, 0.12, 0), 0.262, 0.1, 0.06, -45.0, 45.0, Color(0.3, 0.75, 0.95), Vector3(0, 0, PI / 2.0))
			_parts.finish = PartMesh.Finish.MATTE
			_bone(KartDriver.Bone.TORSO)
			_parts.loft([[0.0, 0.0, 0.05, 0.03], [0.2, 0.05, 0.07, 0.025], [0.4, 0.0, 0.08, 0.02]], team, d + Vector3(0.08, 0.98, 0.26))


## Os qui porte les pièces ajoutées ensuite.
func _bone(bone: KartDriver.Bone) -> void:
	_parts.bones = [bone]


## Hanches, cou, épaules, volant, trois points de la queue et attache des lunettes ; les mains tiennent le volant à ±0,17 m.
func _set_joints(d: Vector3, tail: Array[Vector3], goggles: Vector3) -> void:
	joints = [Vector3.ZERO, d + Vector3(0, 0.45, 0.17), d + Vector3(0, 1.0, 0.14), d + Vector3(-0.2, 0.88, 0.16), d + Vector3(0.2, 0.88, 0.16), d + Vector3(0, 0.75, -0.2)]
	joints.append_array(tail)
	joints.append(goggles)
	while joints.size() < KartDriver.Bone.size(): # Pas de visage sous la visière.
		joints.append(joints[KartDriver.PARENTS[joints.size()]])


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
