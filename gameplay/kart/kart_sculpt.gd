class_name KartSculpt
extends RefCounted
## Modèles sculptés dans Blender (tools/blender) : maillage GLB et ses textures cuites, rangés dans assets/karts.
## Les pièces dont la couleur de sommet a le rouge à 0 prennent la couleur d'équipe.

const FOLDER := "res://assets/karts/"
const SHADER := preload("res://gameplay/kart/kart_sculpt.gdshader")


## Le moteur mobile dessine les objets opaques par priorité. Les karts d'abord : la route et le décor qu'ils cachent ne sont pas
## calculés pour rien. Suivent l'herbe (VergeGrass) et, en dernier, la mer (Scenery).
const DRAW_ORDER := -20


## Maillage prêt à l'emploi ; avec son `skin` s'il a un squelette.
## `part` : objet voulu, si le modèle en contient plusieurs qui partagent ses textures ; par défaut, le premier.
static func instance(name: String, team: Color, part: String = "") -> MeshInstance3D:
	var scene := _scene(name)
	var source := scene.find_children(part if part else "*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var result := MeshInstance3D.new()
	result.mesh = source.mesh
	result.skin = source.skin
	result.material_override = _material(name, team)
	scene.free()
	return result


## Personnage articulé : son squelette, qui porte le maillage prêt à l'emploi.
static func skeleton(name: String) -> Skeleton3D:
	var scene := _scene(name)
	var result := scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	result.get_parent().remove_child(result)
	result.owner = null
	for part: MeshInstance3D in result.find_children("*", "MeshInstance3D", true, false):
		part.owner = null
		part.material_override = _material(name, Color.WHITE)
	scene.free()
	return result


## Position de chaque os de KartDriver.Bone dans le modèle ; celle de son parent s'il n'existe pas (oreilles, pinces…).
static func joints(name: String) -> PackedVector3Array:
	var scene := _scene(name)
	var skeleton := scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var result: PackedVector3Array = []
	for bone: String in KartDriver.Bone:
		var found := skeleton.find_bone(bone)
		result.append(skeleton.get_bone_global_rest(found).origin if found >= 0 else result[KartDriver.PARENTS[result.size()]])
	scene.free()
	return result


static func _scene(name: String) -> Node:
	return (load(FOLDER + name + ".glb") as PackedScene).instantiate()


static func _material(name: String, team: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = DRAW_ORDER
	material.set_shader_parameter("team", team)
	for map: String in ["couleur", "matiere", "relief", "lueur"]:
		var path := FOLDER + name + "_" + map + ".png"
		if ResourceLoader.exists(path):
			material.set_shader_parameter(map, load(path))
	return material
