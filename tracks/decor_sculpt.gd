class_name DecorSculpt
extends RefCounted
## Décors construits dans Blender (tools/blender, assets/decor) : maillage propre, textures cuites (couleur, relief, ombre, rugosité, métal, lueur).
## Chaque modèle a jusqu'à trois versions, affichées selon la distance : <nom>.glb de près, <nom>_loin1.glb, puis <nom>_loin2.glb.

const FOLDER := "res://assets/decor/"
## Les modèles sont construits au vingtième, sauf ceux-ci (maconnerie.SCALE).
const SCALE := 20.0
const SCALES: Dictionary[String, float] = {"guirlande": 4.0, "promontoire": 60.0, "montagne": 250.0, "mouette": 4.0, "pigeon": 2.0, "chat": 2.0, "dauphin": 8.0, "pecheur": 8.0,
		"algue": 8.0, "posidonie": 4.0, "algue_rouge": 4.0, "coquillages": 4.0, "benitier": 6.0, "etoile_mer": 3.0, "crabe": 3.0, "banc": 8.0, "tortue": 6.0,
		"cadran": 60.0, "fut_cadran": 40.0, "anneau": 40.0, "balance": 40.0, "colosse": 30.0, "rempart": 40.0, "porte": 30.0, "arche_gres": 40.0, "lotus": 6.0,
		"minaret": 30.0, "palais": 30.0, "colonne": 40.0, "colonne_brisee": 40.0, "palmier": 40.0, "palmier_courbe": 40.0, "palmier_nain": 40.0, "roseaux": 40.0,
		"tente": 6.0, "chameau": 6.0, "ballon": 6.0,
		"portique": 40.0, "temple": 40.0, "triton": 30.0, "amphores": 10.0, "ancre": 15.0, "coffre": 6.0, "sous_marin": 12.0, "meduse": 6.0, "yacht": 30.0,
		"glacier": 15.0, "musoir": 6.0}
## Feuillages : lames visibles des deux côtés, et balancement au vent (m par unité² de hauteur).
const LEAVES: Dictionary[String, float] = {"guirlande": 0.05, "cypres": 0.03, "citronnier": 0.05, "pin": 0.03, "bougainvillier": 0.3, "lavande": 0.6,
		"buisson": 0.3, "touffe": 0.9, "rangee": 0.0, "drapeau": 0.0,
		"cypres_fourchu": 0.03, "olivier": 0.05, "muret_bas": 0.0,
		"algue": 0.0, "posidonie": 0.0, "algue_rouge": 0.0,
		"palmier": 0.05, "palmier_courbe": 0.05, "palmier_nain": 0.2, "roseaux": 0.7}
## Mouvements calculés par la carte graphique (sculpt_motion.gdshaderinc).
enum Motion {NONE, AFLOAT, SAILING, SOARING, CROWD, HANGING, FLAG, LAUNDRY, WALKING, STANDING, LEAPING, PIGEON, RESTING, SWAYING, GAPING, SCUTTLING, SHOALING, SWIMMING, SETTLED, CARAVAN}
## Modèle -> [mouvement, ampleur (m, radians si pendu), vitesse, débord (m) hors de sa boîte]. « voilier#large » : le voilier, avec un autre mouvement.
const LIFE: Dictionary[String, Array] = {"voilier": [Motion.AFLOAT, 0.0, 1.0, 1.0], "voilier#large": [Motion.SAILING, 55.0, 4.5, 60.0], "canot": [Motion.AFLOAT, 0.0, 1.0, 0.5],
		"epave": [Motion.AFLOAT, 0.0, 1.0, 0.5], "mouette": [Motion.SOARING, 15.0, 8.0, 26.0], "rangee": [Motion.CROWD, 0.0, 1.0, 0.5], "guirlande_halle": [Motion.HANGING, 0.06, 1.3, 0.6],
		"lustre": [Motion.HANGING, 0.045, 1.1, 0.5], "drapeau": [Motion.FLAG, 0.0, 1.0, 0.5], "linge": [Motion.LAUNDRY, 0.0, 1.0, 1.0], "passant": [Motion.WALKING, 9.0, 1.3, 11.0],
		"passante": [Motion.WALKING, 9.0, 1.15, 11.0], "passant#arret": [Motion.STANDING, 0.0, 1.0, 0.5], "passante#arret": [Motion.STANDING, 0.0, 1.0, 0.5],
		"dauphin": [Motion.LEAPING, 14.0, 7.0, 24.0], "pigeon": [Motion.PIGEON, 9.0, 1.0, 18.0], "chat": [Motion.RESTING, 0.0, 1.0, 0.3],
		"algue": [Motion.SWAYING, 1.15, 1.0, 1.6], "posidonie": [Motion.SWAYING, 0.42, 1.35, 0.7], "algue_rouge": [Motion.SWAYING, 0.3, 1.2, 0.5],
		"coquillages": [Motion.SETTLED, 0.0, 1.0, 0.1], "etoile_mer": [Motion.SETTLED, 0.0, 1.0, 0.1], "benitier": [Motion.GAPING, 0.56, 1.0, 0.4], "crabe": [Motion.SCUTTLING, 1.6, 1.0, 1.9], "banc": [Motion.SHOALING, 4.5, 2.6, 7.0], "tortue": [Motion.SWIMMING, 7.0, 1.5, 9.0],
		"chameau": [Motion.CARAVAN, 11.0, 1.1, 14.0], "chameau#arret": [Motion.CARAVAN, 0.0, 1.0, 0.6],
		"yacht": [Motion.AFLOAT, 0.0, 0.7, 1.0], "meduse": [Motion.AFLOAT, 0.0, 1.6, 0.6]}
## Changements de version, en rayons du modèle, et distance minimale (m).
const SWITCH := Vector2(5.0, 13.0)
const SWITCH_LEAST := Vector2(55.0, 130.0)
## Côté (m) des groupes d'exemplaires : petits, pour que tout un groupe soit à peu près à la même distance.
const CELL := 60.0

var _scenery: Scenery
var _lamps: float
## Nom -> versions du maillage, de la plus fine à la plus simple.
static var _meshes: Dictionary[String, Array] = {}
## Modèle léger rendu par `model` -> [nom, teinte, taille].
static var _handles: Dictionary[Mesh, Array] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}


func _init(scenery: Scenery, lamps: float = 0.6) -> void:
	_scenery = scenery
	_lamps = lamps


## Nom du fichier, sans la précision de mouvement.
static func base(name: String) -> String:
	return name.get_slice("#", 0)


static func meshes(full_name: String) -> Array:
	var name := base(full_name)
	if name not in _meshes:
		var found := []
		for path: String in [name, name + "_loin1", name + "_loin2"]:
			if ResourceLoader.exists(FOLDER + path + ".glb"):
				var scene := (load(FOLDER + path + ".glb") as PackedScene).instantiate()
				found.append((scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
				scene.free()
		_meshes[name] = found
	return _meshes[name]


static func scale_of(name: String) -> float:
	return SCALES.get(base(name), SCALE)


## Dimensions en mètres.
static func bounds(name: String) -> AABB:
	var box := (meshes(name)[0] as Mesh).get_aabb()
	return AABB(box.position * scale_of(name), box.size * scale_of(name))


## Modèle à donner à Scenery comme n'importe quel autre maillage : sa version la plus simple, en mètres, qui sert aux mesures
## d'encombrement ; Scenery pose à sa place le modèle sculpté. `tint` : couleur des zones teintées (murs d'une maison, voile). `size` : agrandissement.
static func model(name: String, tint: Color = Color.WHITE, size: float = 1.0) -> Mesh:
	for known: Mesh in _handles:
		if _handles[known] == [name, tint, size]:
			return known
	var arrays := (meshes(name).back() as Mesh).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i] *= scale_of(name) * size
	var light := []
	light.resize(Mesh.ARRAY_MAX)
	light[Mesh.ARRAY_VERTEX] = points
	light[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, light)
	var box := bounds(name)
	made.custom_aabb = AABB(box.position * size, box.size * size)
	_handles[made] = [name, tint, size]
	return made


static func is_model(mesh: Mesh) -> bool:
	return mesh in _handles


func material(name: String, far: bool = false, tint: Color = Color.WHITE) -> ShaderMaterial:
	var key := name + ("_loin" if far else "") + tint.to_html()
	if key not in _materials:
		var made := ShaderMaterial.new()
		if base(name) in LEAVES:
			made.shader = preload("res://tracks/sculpt_leaves.gdshader")
			made.set_shader_parameter("sway", LEAVES[base(name)])
		else:
			made.shader = preload("res://tracks/sculpt_far.gdshader") if far else preload("res://tracks/sculpt.gdshader")
		made.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
		made.set_shader_parameter("lamps", _lamps)
		made.set_shader_parameter("tint", tint)
		if name in LIFE:
			made.set_shader_parameter("motion", LIFE[name][0])
			made.set_shader_parameter("unit", scale_of(name))
			made.set_shader_parameter("reach", LIFE[name][1])
			made.set_shader_parameter("pace", LIFE[name][2])
			made.set_shader_parameter("pivot", bounds(name).end.y)
		for map: String in ["couleur", "matiere", "relief", "lueur"]:
			var path := FOLDER + base(name) + "_" + map + ".png"
			if ResourceLoader.exists(path):
				made.set_shader_parameter(map, load(path))
		_materials[key] = made
	return _materials[key]


## Pose des exemplaires, places en mètres. `visible_to` : distance où ils disparaissent, 0 = jamais. `tints` : nuance d'un exemplaire à l'autre.
func plant(name: String, places: Array[Transform3D], visible_to: float = 0.0, shadows: bool = true, tints: float = 0.05,
		tint: Color = Color.WHITE, rail: bool = true) -> void:
	var box := bounds(name)
	var cells: Dictionary[Vector3i, Array] = {}
	for place: Transform3D in places:
		cells.get_or_add(Vector3i(((place * box.get_center()) / CELL).floor()), []).append(place.scaled_local(Vector3.ONE * scale_of(name)))
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(name)
	var levels := meshes(name)
	for cell: Vector3i in cells:
		var here := cells[cell]
		var colors: Array[Color] = []
		for place: Transform3D in here:
			var shade := 1.0 + luck.randf_range(-tints, tints)
			colors.append(Color(shade, shade * luck.randf_range(0.985, 1.0), shade * luck.randf_range(0.96, 1.0)))
		var reach: float = box.size.length() * 0.5 * (here[0] as Transform3D).basis.get_scale().x / scale_of(name)
		var turns: Array[float] = [0.0, maxf(reach * SWITCH.x, SWITCH_LEAST.x), maxf(reach * SWITCH.y, SWITCH_LEAST.y)]
		for level: int in 3:
			if visible_to > 0.0 and turns[level] >= visible_to:
				break
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_colors = true
			multimesh.mesh = levels[mini(level, levels.size() - 1)]
			multimesh.instance_count = here.size()
			for i: int in here.size():
				multimesh.set_instance_transform(i, here[i])
				multimesh.set_instance_color(i, colors[i])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = multimesh
			instance.material_override = material(name, level == 2, tint)
			instance.set_meta(&"places", here)
			instance.set_meta(&"rail", rail)
			instance.set_meta(&"level", level) # Une seule version est affichée à la fois : les tests ne comptent que la première.
			instance.visibility_range_begin = turns[level]
			instance.visibility_range_begin_margin = 0.0 if level == 0 else 4.0
			instance.visibility_range_end = turns[level + 1] if level < 2 else visible_to
			if visible_to > 0.0:
				instance.visibility_range_end = minf(instance.visibility_range_end, visible_to) if level < 2 else visible_to
			instance.visibility_range_end_margin = 4.0 if instance.visibility_range_end > 0.0 else 0.0
			if not shadows:
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if name in LIFE:
				instance.extra_cull_margin = LIFE[name][3]
			_scenery.parent().add_child(instance)


## Pose un modèle rendu par `model`.
func plant_model(mesh: Mesh, places: Array[Transform3D], visible_to: float, shadows: bool, rail: bool) -> void:
	var sized: Array[Transform3D] = []
	for place: Transform3D in places:
		sized.append(place.scaled_local(Vector3.ONE * (_handles[mesh][2] as float)))
	plant(_handles[mesh][0], sized, visible_to, shadows, 0.06, _handles[mesh][1], rail)


## Exemplaire unique que le jeu peut animer : les versions de loin suivent celle de près.
func piece(mesh: Mesh, place: Transform3D) -> MeshInstance3D:
	var name: String = _handles[mesh][0]
	var size: float = _handles[mesh][2]
	var levels := meshes(name)
	var reach := bounds(name).size.length() * 0.5 * size * place.basis.get_scale().x
	var turns: Array[float] = [0.0, maxf(reach * SWITCH.x, SWITCH_LEAST.x), maxf(reach * SWITCH.y, SWITCH_LEAST.y), 0.0]
	var first: MeshInstance3D
	for level: int in 3:
		var instance := MeshInstance3D.new()
		instance.mesh = levels[mini(level, levels.size() - 1)]
		instance.material_override = material(name, level == 2, _handles[mesh][1])
		instance.set_meta(&"level", level)
		if name in LIFE:
			instance.extra_cull_margin = LIFE[name][3]
		instance.visibility_range_begin = turns[level]
		instance.visibility_range_end = turns[level + 1]
		instance.visibility_range_begin_margin = 4.0 if level > 0 else 0.0
		instance.visibility_range_end_margin = 4.0 if level < 2 else 0.0
		if first:
			first.add_child(instance)
		else:
			first = instance
			first.transform = place.scaled_local(Vector3.ONE * scale_of(name) * size)
	return first


func single(name: String, place: Transform3D) -> void:
	plant(name, [place] as Array[Transform3D], 0.0, true, 0.0)


## Pièce pendue par l'origine qui se balance autour de son axe X.
func swaying(name: String, place: Transform3D, angle: float, seconds: float) -> void:
	var pivot := Node3D.new()
	pivot.transform = place.scaled_local(Vector3.ONE * scale_of(name))
	_scenery.parent().add_child(pivot)
	var instance := MeshInstance3D.new()
	instance.mesh = meshes(name)[0]
	instance.material_override = material(name)
	pivot.add_child(instance)
	var swing := deg_to_rad(angle)
	SunShade.moves(instance)
	var tween := instance.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(instance, "rotation:x", swing, seconds / 2.0).from(-swing)
	tween.tween_property(instance, "rotation:x", -swing, seconds / 2.0)
