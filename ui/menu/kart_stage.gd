class_name KartStage
extends Node3D
## Décor du menu : le kart choisi tourne sur un podium, dans une clairière.

const TURN_SPEED := 0.45
const PAINT := Color(0.9, 0.16, 0.14)

var model: int = -1:
	set(value):
		if value != model:
			model = value
			_show_model()

var _table := Node3D.new()
var _kart: KartController
var _material := ShaderMaterial.new()


func _ready() -> void:
	_material.shader = preload("res://tracks/scenery.gdshader")
	_material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	_build_ground()
	_build_podium()
	_plant()
	add_child(_table)
	var camera := Camera3D.new()
	camera.fov = 32.0
	camera.h_offset = -1.35 # Le kart laisse la gauche au menu.
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.0, 8.6), Vector3(0, 0.95, 0))
	camera.make_current()


func _process(delta: float) -> void:
	_table.rotate_y(delta * TURN_SPEED)


## Un kart ordinaire, sans physique ni son, comme le fantôme du contre-la-montre.
func _show_model() -> void:
	if _kart:
		_kart.queue_free()
	_kart = (preload("res://gameplay/kart/kart.tscn") as PackedScene).instantiate() as KartController
	_kart.process_mode = Node.PROCESS_MODE_DISABLED
	var visuals := _kart.get_node("Visuals") as KartVisuals
	visuals.process_mode = Node.PROCESS_MODE_ALWAYS # Replie le planeur.
	visuals.model = model
	visuals.body_color = PAINT
	visuals.suit_color = Race.COLORS[4]
	_table.add_child(_kart)
	_kart.remove_from_group("karts")


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = RibbonBuilder.new(Vector3.ZERO).ground_material(Color(0.24, 0.47, 0.13))
	ground.position.y = -0.3
	add_child(ground)


func _build_podium() -> void:
	var parts := PartMesh.new()
	parts.cylinder(2.15, 2.05, 0.3, Vector3(0, -0.15, 0), HudWidget.PAPER, Vector3.ZERO, 48)
	parts.cylinder(1.9, 1.9, 0.02, Vector3(0, 0.0, 0), Color(0.16, 0.19, 0.3), Vector3.ZERO, 48)
	for i: int in 24: # Damier sur le bord.
		var angle := TAU * i / 24.0
		if i % 2 == 0:
			parts.box(Vector3(0.5, 0.13, 0.04), Vector3(sin(angle), 0, cos(angle)) * 2.1 + Vector3(0, -0.13, 0), HudWidget.ACCENT, Vector3(0, angle, 0))
	_place(parts.commit(), Transform3D.IDENTITY, PartMesh.material(true))


func _plant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var trees: Array[Mesh] = [SceneryModels.round_tree(), SceneryModels.pine(), SceneryModels.poplar()]
	for i: int in 34:
		var at := Vector3(random.randf_range(-38, 38), -0.3, random.randf_range(-60, -16))
		_place(trees[i % 3], Transform3D(Basis(Vector3.UP, random.randf() * TAU) * random.randf_range(0.8, 1.2), at), _material)
	var flowers: Array[Mesh] = [SceneryModels.flowers(Color(0.98, 0.8, 0.2)), SceneryModels.flowers(Color(0.95, 0.5, 0.7)), SceneryModels.tuft(Color(0.35, 0.6, 0.22))]
	for i: int in 48:
		var at := Vector3(random.randf_range(-11, 11), -0.3, random.randf_range(-13, 1.5))
		if Vector2(at.x, at.z).length() > 3.0:
			_place(flowers[i % 3], Transform3D(Basis(Vector3.UP, random.randf() * TAU) * 0.45, at), _material)
	for x: float in [-260.0, 20.0, 330.0]:
		_place(SceneryModels.hill(Color(0.36, 0.58, 0.3)), Transform3D(Basis.IDENTITY, Vector3(x, -6.0, -620.0)), _material)


func _place(mesh: Mesh, at: Transform3D, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = at
	add_child(instance)
