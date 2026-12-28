class_name KartBody
extends RefCounted
## Silhouettes provisoires des karts de KartCatalog. Cosmétique : l'encombrement physique est commun.

const DARK := Color(0.09, 0.09, 0.11)
const CREAM := Color(0.96, 0.92, 0.82)
const METAL := Color(0.62, 0.65, 0.7)

## Roues avant puis arrière : écart à l'axe, position en longueur, rayon, largeur.
var front: Array[float] = [0.62, -0.7, 0.27, 0.26]
var rear: Array[float] = [0.62, 0.66, 0.27, 0.26]
var driver := Vector3(0, 0, 0)
var exhausts: Array[Vector3] = [Vector3(-0.24, 0.46, 0.88), Vector3(0.24, 0.46, 0.88)]


## Ajoute la carrosserie et le pilote à `parts` et retourne les points d'ancrage.
static func build(model: int, parts: PartMesh, paint: Color, suit: Color) -> KartBody:
	var body := KartBody.new()
	match model:
		1: body._arrow(parts, paint)
		2: body._bubble(parts, paint)
		3: body._truck(parts, paint)
		4: body._coupe(parts, paint)
		5: body._buggy(parts, paint)
		_: body._standard(parts, paint)
	body._add_driver(model, parts, paint, suit)
	return body


func _standard(parts: PartMesh, paint: Color) -> void:
	parts.box(Vector3(0.78, 0.2, 1.5), Vector3(0, 0.3, 0.05), DARK)
	parts.box(Vector3(0.62, 0.24, 0.75), Vector3(0, 0.4, -0.62), paint, _pitch(-9.0))
	parts.box(Vector3(1.02, 0.09, 0.26), Vector3(0, 0.27, -1.02), CREAM)
	parts.box(Vector3(0.7, 0.52, 0.16), Vector3(0, 0.62, 0.5), DARK, _pitch(14.0))
	parts.box(Vector3(1.0, 0.06, 0.3), Vector3(0, 0.86, 0.86), paint, _pitch(-8.0))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.2, 0.26, 0.72), Vector3(side * 0.5, 0.37, 0.12), paint)
		parts.box(Vector3(0.05, 0.34, 0.12), Vector3(side * 0.36, 0.68, 0.84), DARK)


## Flèche : monoplace longue et basse, grands ailerons, roues arrière larges.
func _arrow(parts: PartMesh, paint: Color) -> void:
	front = [0.68, -0.88, 0.25, 0.24]
	rear = [0.7, 0.8, 0.33, 0.36]
	driver = Vector3(0, -0.14, 0.1)
	exhausts = [Vector3(0, 0.42, 1.08)]
	parts.box(Vector3(0.62, 0.12, 2.0), Vector3(0, 0.22, 0), DARK)
	parts.cylinder(0.24, 0.08, 1.15, Vector3(0, 0.36, -0.95), paint, Vector3(-PI / 2.0, 0, 0), 8)
	parts.box(Vector3(1.45, 0.05, 0.3), Vector3(0, 0.2, -1.42), CREAM)
	parts.box(Vector3(0.56, 0.24, 0.9), Vector3(0, 0.38, -0.05), paint)
	parts.box(Vector3(0.3, 0.42, 0.8), Vector3(0, 0.58, 0.72), paint, _pitch(10.0))
	parts.box(Vector3(1.25, 0.06, 0.36), Vector3(0, 1.0, 1.12), paint)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.05, 0.2, 0.36), Vector3(side * 0.72, 0.28, -1.42), paint)
		parts.box(Vector3(0.26, 0.22, 0.85), Vector3(side * 0.42, 0.34, 0.22), CREAM)
		parts.box(Vector3(0.05, 0.42, 0.44), Vector3(side * 0.62, 0.86, 1.12), CREAM)
		for z: float in [-0.88, 0.8]:
			parts.box(Vector3(0.45, 0.05, 0.07), Vector3(side * 0.42, 0.3, z), METAL)


## Puce : petite coque ronde, gros phares et antenne.
func _bubble(parts: PartMesh, paint: Color) -> void:
	front = [0.5, -0.5, 0.22, 0.24]
	rear = [0.5, 0.48, 0.22, 0.24]
	driver = Vector3(0, 0.06, 0.02)
	exhausts = [Vector3(0, 0.36, 0.72)]
	parts.sphere(0.66, 0.9, Vector3(0, 0.44, -0.12), paint, 14)
	parts.box(Vector3(0.72, 0.16, 1.1), Vector3(0, 0.24, 0), DARK)
	parts.cylinder(0.4, 0.4, 0.14, Vector3(0, 0.8, 0.12), CREAM, Vector3.ZERO, 14)
	parts.sphere(0.36, 0.62, Vector3(0, 0.6, 0.5), paint.lightened(0.15), 10)
	parts.box(Vector3(0.78, 0.1, 0.12), Vector3(0, 0.24, -0.74), CREAM)
	parts.cylinder(0.02, 0.02, 0.95, Vector3(0.34, 1.15, 0.56), DARK, Vector3.ZERO, 5)
	parts.sphere(0.1, 0.2, Vector3(0.34, 1.65, 0.56), Color(1.0, 0.85, 0.2))
	for side: float in [-1.0, 1.0]:
		parts.sphere(0.15, 0.3, Vector3(side * 0.3, 0.56, -0.62), Color(1.0, 0.97, 0.8))


## Mastoc : camion trapu, calandre, benne et cheminées.
func _truck(parts: PartMesh, paint: Color) -> void:
	front = [0.74, -0.74, 0.36, 0.36]
	rear = [0.74, 0.74, 0.36, 0.4]
	driver = Vector3(0, 0.24, 0.0)
	exhausts = [Vector3(-0.3, 0.42, 1.12), Vector3(0.3, 0.42, 1.12)]
	parts.box(Vector3(0.95, 0.24, 2.1), Vector3(0, 0.4, 0), DARK)
	parts.box(Vector3(0.96, 0.46, 0.8), Vector3(0, 0.72, -0.72), paint)
	parts.box(Vector3(0.8, 0.36, 0.06), Vector3(0, 0.68, -1.14), METAL)
	parts.box(Vector3(1.5, 0.2, 0.18), Vector3(0, 0.38, -1.2), METAL)
	parts.box(Vector3(1.1, 0.12, 0.8), Vector3(0, 0.62, 0.76), paint.darkened(0.2))
	parts.box(Vector3(1.2, 0.4, 0.1), Vector3(0, 0.82, 1.14), paint)
	parts.box(Vector3(1.0, 0.55, 0.12), Vector3(0, 0.95, 0.38), paint)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.1, 0.4, 0.8), Vector3(side * 0.56, 0.82, 0.76), paint)
		parts.box(Vector3(0.36, 0.08, 0.8), Vector3(side * 0.72, 0.8, -0.74), paint.darkened(0.2))
		parts.cylinder(0.08, 0.08, 0.95, Vector3(side * 0.56, 1.15, 0.34), METAL, Vector3.ZERO, 8)
		parts.box(Vector3(0.18, 0.16, 0.05), Vector3(side * 0.42, 0.84, -1.15), Color(1.0, 0.97, 0.8))
		for x: float in [0.12, 0.3]:
			parts.box(Vector3(0.05, 0.32, 0.03), Vector3(side * x, 0.68, -1.18), DARK)


## Rafale : coupé bas en coin, bande centrale et grand becquet.
func _coupe(parts: PartMesh, paint: Color) -> void:
	front = [0.68, -0.72, 0.27, 0.28]
	rear = [0.7, 0.68, 0.29, 0.34]
	driver = Vector3(0, -0.06, 0.12)
	exhausts = [Vector3(-0.36, 0.3, 1.04), Vector3(0.36, 0.3, 1.04)]
	parts.box(Vector3(1.0, 0.16, 2.0), Vector3(0, 0.24, 0), DARK)
	parts.box(Vector3(1.02, 0.2, 1.05), Vector3(0, 0.4, -0.62), paint, _pitch(-11.0))
	parts.box(Vector3(0.24, 0.21, 1.06), Vector3(0, 0.41, -0.62), CREAM, _pitch(-11.0))
	parts.box(Vector3(0.36, 0.14, 0.34), Vector3(0, 0.58, -0.42), DARK)
	parts.box(Vector3(1.05, 0.3, 0.55), Vector3(0, 0.46, 0.78), paint)
	parts.box(Vector3(1.4, 0.07, 0.34), Vector3(0, 1.1, 1.06), paint, _pitch(-12.0))
	parts.box(Vector3(1.24, 0.06, 0.22), Vector3(0, 0.18, -1.14), CREAM)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.14, 0.26, 1.0), Vector3(side * 0.5, 0.4, 0.05), paint)
		parts.box(Vector3(0.06, 0.55, 0.16), Vector3(side * 0.45, 0.82, 1.0), DARK)
		parts.box(Vector3(0.3, 0.07, 0.05), Vector3(side * 0.34, 0.36, -1.14), Color(0.6, 0.95, 1.0))


## Dune : châssis tubulaire haut, arceau, rampe de phares et roue de secours.
func _buggy(parts: PartMesh, paint: Color) -> void:
	front = [0.66, -0.82, 0.29, 0.22]
	rear = [0.7, 0.68, 0.39, 0.4]
	driver = Vector3(0, 0.12, 0.05)
	exhausts = [Vector3(0.0, 0.62, 1.02)]
	parts.box(Vector3(0.66, 0.16, 1.7), Vector3(0, 0.4, 0), DARK)
	parts.box(Vector3(0.56, 0.22, 0.6), Vector3(0, 0.54, -0.72), paint, _pitch(-16.0))
	parts.box(Vector3(0.62, 0.4, 0.14), Vector3(0, 0.72, 0.46), paint)
	parts.cylinder(0.3, 0.3, 0.2, Vector3(0, 0.86, 0.72), DARK, _pitch(75.0), 12)
	parts.cylinder(0.14, 0.14, 0.22, Vector3(0, 0.86, 0.72), CREAM, _pitch(75.0), 8)
	parts.box(Vector3(0.92, 0.06, 0.06), Vector3(0, 1.62, 0.36), paint)
	parts.box(Vector3(0.8, 0.06, 0.06), Vector3(0, 1.52, -0.3), paint)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.06, 1.15, 0.06), Vector3(side * 0.42, 1.05, 0.42), paint, _pitch(-6.0))
		parts.box(Vector3(0.06, 0.06, 0.7), Vector3(side * 0.42, 1.57, 0.03), paint, _pitch(-8.0))
		parts.box(Vector3(0.06, 1.1, 0.06), Vector3(side * 0.38, 1.02, -0.42), paint, _pitch(14.0))
		parts.box(Vector3(0.14, 0.3, 0.9), Vector3(side * 0.4, 0.5, 0.05), CREAM)
		for x: float in [0.12, 0.32]:
			parts.sphere(0.08, 0.16, Vector3(side * x, 1.62, -0.32), Color(1.0, 0.97, 0.7), 6)
		for z: float in [-0.82, 0.68]:
			parts.box(Vector3(0.4, 0.05, 0.06), Vector3(side * 0.45, 0.38, z), METAL)


func _add_driver(model: int, parts: PartMesh, paint: Color, suit_color: Color) -> void:
	var suit := CapsuleMesh.new()
	suit.radius = 0.24
	suit.height = 0.72
	parts.add(suit, driver + Vector3(0, 0.74, 0.18), suit_color)
	var head := driver + Vector3(0, 1.22, 0.14)
	var helmet := CREAM if model in [0, 5] else suit_color.lightened(0.25)
	parts.sphere(0.27, 0.52, head, helmet, 16)
	parts.box(Vector3(0.4, 0.15, 0.16), head + Vector3(0, 0.01, -0.2), DARK)
	match model: # Chaque casque a son signe distinctif.
		1:
			parts.box(Vector3(0.05, 0.2, 0.46), head + Vector3(0, 0.24, 0.1), paint)
		2:
			for side: float in [-1.0, 1.0]:
				parts.sphere(0.13, 0.26, head + Vector3(side * 0.22, 0.24, 0), helmet, 8)
		3:
			for side: float in [-1.0, 1.0]:
				parts.cylinder(0.07, 0.0, 0.3, head + Vector3(side * 0.28, 0.2, 0), CREAM, Vector3(0, 0, -side * 0.5), 6)
		4:
			for i: int in 4:
				parts.box(Vector3(0.07, 0.2, 0.12), head + Vector3(0, 0.27 - absf(i - 1.5) * 0.03, -0.14 + i * 0.12), paint)
		5:
			parts.box(Vector3(0.5, 0.06, 0.4), head + Vector3(0, 0.1, -0.12), paint)
			parts.box(Vector3(0.12, 0.08, 0.6), head + Vector3(0.1, -0.24, 0.42), paint)


static func _pitch(degrees: float) -> Vector3:
	return Vector3(deg_to_rad(degrees), 0, 0)
