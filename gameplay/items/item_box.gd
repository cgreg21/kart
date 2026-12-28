class_name ItemBox
extends Area3D
## Boîte à objet : disparaît quand un kart la traverse, puis revient.

## Assez court pour que le dernier du peloton trouve encore des boîtes.
const RESPAWN_TIME := 1.5

var _hidden_for: float = 0.0
var _visual: MeshInstance3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("item_boxes")
	collision_layer = 0
	collision_mask = KartController.LAYER_KARTS
	var shape := SphereShape3D.new()
	shape.radius = 1.1
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	_visual = ItemModels.instance(&"box")
	_visual.rotation.z = 0.35
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_visual)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_visual.rotate_y(delta * 1.8)
	_visual.position.y = 1.05 + sin(_time * 2.4 + position.x) * 0.12
	# Regonfle en réapparaissant.
	_visual.scale = _visual.scale.move_toward(Vector3.ONE, delta * 4.0)


func _physics_process(delta: float) -> void:
	if _hidden_for > 0.0:
		_hidden_for -= delta
		visible = _hidden_for <= 0.0


func _on_body_entered(body: Node3D) -> void:
	if visible and body is KartController:
		(body as KartController).items.pick_up()
		Explosion.pop(get_parent(), global_position + global_basis.y * 0.8, global_basis.y, Color(0.35, 0.75, 1.0), 0.55)
		visible = false
		_hidden_for = RESPAWN_TIME
		_visual.scale = Vector3.ONE * 0.1
