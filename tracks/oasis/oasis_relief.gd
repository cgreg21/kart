class_name OasisRelief
extends RefCounted
## Désert de l'Oasis : dunes, falaises, bassin suspendu et gorge. Hauteurs calculées par tools/make_oasis.py, maillage allégé dans Blender
## (tools/blender/oasis_relief.py). Visuel seulement : la route et ses barrières retiennent les karts.

const FOLDER := "res://assets/decor/oasis_"
## Coin et dimensions (m) du terrain, vus de dessus, et côté d'une case de hauteurs : les mêmes que dans make_oasis.py.
const AREA := Rect2(-140.0, -160.0, 1200.0, 960.0)
const CELL := 3.0
## Eau du bassin suspendu, son centre et le rayon de sa nappe (m).
const POOL := 72.4
const BASIN := Vector2(772.0, 152.0)
const DIAL := Vector2(731.0, 315.0)
const GORGE := Vector2(352.0, 118.0)

static var _heights: Image


## Altitude du sol à l'aplomb d'un point (x, z).
static func height(at: Vector2) -> float:
	if _heights == null:
		_heights = (load(FOLDER + "hauteurs.png") as Texture2D).get_image()
	var cell := (at - AREA.position) / CELL
	var low := Vector2i(cell.floor()).clamp(Vector2i.ZERO, _heights.get_size() - Vector2i(2, 2))
	var part := (cell - Vector2(low)).clamp(Vector2.ZERO, Vector2.ONE)
	return lerpf(lerpf(_read(low), _read(low + Vector2i(1, 0)), part.x), lerpf(_read(low + Vector2i(0, 1)), _read(low + Vector2i(1, 1)), part.x), part.y)


static func _read(cell: Vector2i) -> float:
	var code := _heights.get_pixelv(cell)
	return (roundf(code.r * 255.0) * 256.0 + roundf(code.g * 255.0)) / 400.0 - 20.0


static func build(parent: Node3D) -> void:
	var scene := (load(FOLDER + "relief.glb") as PackedScene).instantiate()
	for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var ground := MeshInstance3D.new()
		ground.mesh = piece.mesh
		ground.material_override = material()
		ground.name = "Relief"
		parent.add_child(ground, true)
	scene.free()
	# Le désert continue jusqu'à l'horizon.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := AREA.grow(2600.0)
	for strip: Rect2 in [Rect2(far.position, Vector2(far.size.x, 2600.0)), Rect2(far.position.x, AREA.end.y, far.size.x, 2600.0),
			Rect2(far.position.x, AREA.position.y, 2600.0, AREA.size.y), Rect2(AREA.end.x, AREA.position.y, 2600.0, AREA.size.y)]:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			var at := strip.position + strip.size * corner
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(at.x, RibbonBuilder.GROUND, at.y))
	var plain := MeshInstance3D.new()
	plain.mesh = tool.commit()
	plain.material_override = material()
	plain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plain)
	var pool := MeshInstance3D.new()
	var sheet := CylinderMesh.new()
	sheet.top_radius = 88.0
	sheet.bottom_radius = 88.0
	sheet.height = 0.02
	sheet.cap_bottom = false
	pool.mesh = sheet
	pool.position = Vector3(BASIN.x, POOL, BASIN.y)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := ShaderMaterial.new()
	water.shader = preload("res://tracks/oasis/mirror_pool.gdshader")
	water.set_shader_parameter("ripples", preload("res://tracks/grain.tres"))
	pool.material_override = water
	parent.add_child(pool)


static func material() -> ShaderMaterial:
	var sand := ShaderMaterial.new()
	sand.shader = preload("res://tracks/oasis/dunes.gdshader")
	sand.set_shader_parameter("area", Vector4(AREA.position.x, AREA.position.y, AREA.size.x, AREA.size.y))
	sand.set_shader_parameter("relief", load(FOLDER + "relief.png"))
	sand.set_shader_parameter("masks", load(FOLDER + "masques.png"))
	sand.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	sand.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	return sand
