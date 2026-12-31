class_name VergeGrass
extends Node3D
## Touffes d'herbe des bas-côtés : frange au ras du vibreur, brins épars au milieu, herbe haute au pied des barrières.
## Un MultiMesh par tronçon ; au-delà de RANGE les brins sont rentrés dans le sol par le shader, puis plus dessinés.

## Longueur d'un tronçon, en échantillons.
const CHUNK := 16
## Distance (m) où l'herbe a fini de disparaître.
const RANGE := 62.0
## Touffes par échantillon et par côté : frange, milieu, pied de barrière.
const EDGE := 9
const MIDDLE := 12
const FOOT := 8
## Touffes par échantillon et par bord de raccourci.
const PATH_EDGE := 6

## Taille (m) en dessous de laquelle un détail ne se voit plus : Godot en déduit la distance de chaque version simplifiée.
const NEAR_LOD := 0.014
const FAR_LOD := 0.04

## Nombre de touffes et de fleurs.
var planted: int = 0

var _builder: RibbonBuilder
var _grass: ShaderMaterial
var _petals: ShaderMaterial
var _random := RandomNumberGenerator.new()
## Un raccourci croise l'échantillon en cours : chaque touffe est vérifiée.
var _near_shortcut := false


func _init(builder: RibbonBuilder) -> void:
	_builder = builder
	add_to_group("verge_grass")
	_random.seed = 11
	_grass = _material(0.0)
	_petals = _material(1.0)
	var tuft := _tuft()
	var flower := _flower()
	for segment: RibbonBuilder.Segment in builder.segments:
		if segment.style.shoulder <= 0.0 or segment.style.antigravity or segment.style.verge.a > 0.0:
			continue
		for first: int in range(segment.first, segment.last, CHUNK):
			var blades: PackedFloat32Array = []
			var blooms: PackedFloat32Array = []
			for i: int in range(first, mini(first + CHUNK, segment.last)):
				_plant(blades, blooms, segment.style, i)
			_add(tuft, blades, _grass)
			_add(flower, blooms, _petals)
	for shortcut: RibbonBuilder.Cut in builder.shortcuts:
		for first: int in range(0, shortcut.path.samples.size() - 1, CHUNK):
			var blades: PackedFloat32Array = []
			for i: int in range(first, mini(first + CHUNK, shortcut.path.samples.size() - 1)):
				_plant_path(blades, shortcut.path, i)
			_add(tuft, blades, _grass)


func _ready() -> void:
	apply()


## Portée de l'herbe, selon les réglages graphiques.
func apply() -> void:
	var reach := Graphics.LIGHT_GRASS if Graphics.is_light() else RANGE
	for child: Node in get_children():
		var patch := child as MultiMeshInstance3D
		patch.visibility_range_end = reach + CHUNK * RibbonBuilder.STEP
		(patch.material_override as ShaderMaterial).set_shader_parameter("range", reach)


## Bords mangés par l'herbe et brins entre les ornières d'un raccourci, sauf aux bouts, posés sur le bitume.
func _plant_path(blades: PackedFloat32Array, path: RibbonBuilder, index: int) -> void:
	_near_shortcut = false
	if minf(path.distances[index], path.distances[-1] - path.distances[index]) < 7.0:
		return
	var half := path.segments[0].style.width / 2.0
	for side: float in [-1.0, 1.0]:
		for i: int in PATH_EDGE:
			_tuft_at(blades, index, side * (half - 0.05 - 1.0 * _random.randf() * _random.randf()), _random.randf_range(0.12, 0.32), 1.0, path)
	if _random.randf() < 0.5:
		_tuft_at(blades, index, _random.randf_range(-0.25, 0.25), _random.randf_range(0.08, 0.15), 1.0, path)


func _plant(blades: PackedFloat32Array, blooms: PackedFloat32Array, style: RibbonBuilder.Style, index: int) -> void:
	var span := _builder.span_at(index, style)
	var half := span.x
	var edge := span.y
	if edge - half < 1.4: # Bas-côté qui s'efface à l'approche d'une section plus étroite.
		return
	for side: float in [-1.0, 1.0]:
		var sample := _builder.samples[index]
		_near_shortcut = [half, (half + edge) / 2.0, edge].any(func(x: float) -> bool: return _builder.on_shortcut(sample * Vector3(side * x, 0, 0)))
		for i: int in EDGE:
			_tuft_at(blades, index, side * (half + 0.08 + 0.45 * _random.randf() * _random.randf()), _random.randf_range(0.15, 0.3))
		for i: int in MIDDLE:
			_tuft_at(blades, index, side * _random.randf_range(half + 0.4, edge - 0.4), _random.randf_range(0.1, 0.22))
		if style.walls:
			for i: int in FOOT:
				_tuft_at(blades, index, side * (edge - 0.06 - 0.55 * _random.randf() * _random.randf()), _random.randf_range(0.3, 0.58))
		if _random.randf() < 0.3:
			var at := _random.randf_range(half + 1.6, edge - 0.3)
			for i: int in _random.randi_range(2, 5):
				_tuft_at(blooms, index, side * (at + _random.randf_range(-0.4, 0.3)), _random.randf_range(1.2, 1.7), 1.5)


## Ajoute un exemplaire au tampon : trois lignes de la matrice, comme l'attend MultiMesh.buffer.
func _tuft_at(buffer: PackedFloat32Array, index: int, x: float, height: float, spread: float = 1.0, ribbon: RibbonBuilder = _builder) -> void:
	var sample := ribbon.samples[index].interpolate_with(ribbon.samples[index + 1], _random.randf())
	var at := sample * Vector3(x, -0.02, 0)
	if _near_shortcut and _builder.on_shortcut(at):
		return
	var turned := sample.basis * Basis(Vector3.UP, _random.randf() * TAU) * Basis.from_scale(Vector3(spread, height, spread))
	planted += 1
	for row: int in 3:
		buffer.append_array([turned.x[row], turned.y[row], turned.z[row], at[row]])


func _add(mesh: Mesh, buffer: PackedFloat32Array, material: Material) -> void:
	if buffer.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = buffer.size() / 12
	multimesh.buffer = buffer
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _material(petals: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/verge_grass.gdshader")
	material.render_priority = -10 # Avant le sol qu'elle cache, voir KartSculpt.DRAW_ORDER.
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("base_color", _builder.offroad_color.lightened(0.04))
	material.set_shader_parameter("patch_color", _builder.patch_color)
	material.set_shader_parameter("petals", petals)
	return material


## Neuf brins d'un mètre de haut, mis à l'échelle à la plantation. UV.y : hauteur le long du brin.
static func _tuft() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 9:
		var angle := i * 2.4
		var root := Vector3(cos(angle), 0, sin(angle)) * 0.24 * sqrt((i + 0.5) / 9.0)
		var across := Vector3(-sin(angle * 1.7), 0, cos(angle * 1.7)) * 0.036
		var lean := Vector3(cos(angle), 0, sin(angle)) * (0.05 + 0.02 * (i % 3))
		var height := 0.7 + 0.15 * (i % 3)
		var middle := root + lean * 0.4 + Vector3.UP * height * 0.55
		var tip := root + lean * 1.5 + Vector3.UP * height
		for corner: Array in [[root - across, 0.0], [middle - across * 0.8, 0.55], [root + across, 0.0], [root + across, 0.0], [middle - across * 0.8, 0.55], [middle + across * 0.8, 0.55],
				[middle - across * 0.8, 0.55], [tip, 1.0], [middle + across * 0.8, 0.55]]:
			tool.set_uv(Vector2(0, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	tool.index()
	# De loin, un seul triangle par brin, puis cinq brins : trois à cinq fois moins de travail pour la même touffe.
	var arrays := tool.commit_to_arrays()
	var full := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var thin: PackedInt32Array = []
	for i: int in 9:
		thin.append_array([full[i * 9], full[i * 9 + 7], full[i * 9 + 2]])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {NEAR_LOD: thin, FAR_LOD: thin.slice(0, 15)})
	return mesh


## Petite fleur : corolle plate au bout d'une tige. UV.x : 0 tige, 0,5 pétale, 1 cœur.
static func _flower() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var add := func(point: Vector3, part: float) -> void:
		tool.set_uv(Vector2(part, clampf(point.y / 0.2, 0.0, 1.0)))
		tool.add_vertex(point)
	for point: Vector3 in [Vector3(-0.012, 0, 0), Vector3(0, 0.2, 0), Vector3(0.012, 0, 0)]:
		add.call(point, 0.0)
	for i: int in 5:
		var from := Vector2.from_angle(TAU * i / 5.0) * 0.065
		var to := Vector2.from_angle(TAU * (i + 0.85) / 5.0) * 0.065
		for point: Vector3 in [Vector3(0, 0.2, 0), Vector3(from.x, 0.21, from.y), Vector3(to.x, 0.21, to.y)]:
			add.call(point, 0.5)
	for i: int in 3:
		var from := Vector2.from_angle(TAU * i / 3.0) * 0.025
		var to := Vector2.from_angle(TAU * (i + 1) / 3.0) * 0.025
		for point: Vector3 in [Vector3(0, 0.23, 0), Vector3(from.x, 0.222, from.y), Vector3(to.x, 0.222, to.y)]:
			add.call(point, 1.0)
	return tool.commit()
