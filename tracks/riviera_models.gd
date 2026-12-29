class_name RivieraModels
## Décor méditerranéen du premier circuit, construit dans Blender (tools/blender/riviera.py, riviera_port.py, riviera_halle.py).
## Mêmes conventions que SceneryModels : avant vers -Z, origine au sol, 1 unité = 1 m.

const SANDSTONE := Color(0.86, 0.73, 0.54)
const TILE := Color(0.85, 0.4, 0.2)


static func model(name: String, tint: Color = Color.WHITE, size: float = 1.0) -> Mesh:
	return DecorSculpt.model(name, tint, size)


## Panneaux dans l'ordre attendu par Scenery et TrackProps : [gauche, droite].
static func pair(name: String) -> Array[Mesh]:
	return [model(name + "_gauche"), model(name + "_droite")]


## Matière des salles, choisie face par face : MATTE pierre, PAINT enduit, METAL tuiles, ICE voliges.
static func shell() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/carved_shell.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	for part: Array in [["stone", "pierre"], ["tile", "tuiles"]]:
		material.set_shader_parameter(part[0] + "_color", load("res://assets/decor/%s_couleur.png" % part[1]))
		material.set_shader_parameter(part[0] + "_relief", load("res://assets/decor/%s_relief.png" % part[1]))
	return material
