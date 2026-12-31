class_name ItemBox
extends Area3D
## Boîte à objet : disparaît quand un kart la traverse, puis revient. Double, elle remplit les deux emplacements.

## Assez court pour que le dernier du peloton trouve encore des boîtes.
const RESPAWN_TIME := 1.5

## À régler avant l'ajout à la scène.
var double: bool = false

var _hidden_for: float = 0.0
var _visual: Node3D
## Seconde caisse, posée sur la première et tournant à l'envers.
var _upper: Node3D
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
	if double:
		_upper = ItemModels.instance(&"box")
		_upper.position.y = 1.18
		_visual.rotation.z = 0.0
		_visual.add_child(_upper)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_visual.rotate_y(delta * 1.8)
	if double:
		_upper.rotate_y(-delta * 3.6)
	_visual.position.y = (0.85 if double else 1.05) + sin(_time * 2.4 + position.x) * 0.12
	# Regonfle en réapparaissant.
	_visual.scale = _visual.scale.move_toward(Vector3.ONE, delta * 4.0)


func _physics_process(delta: float) -> void:
	if _hidden_for > 0.0:
		_hidden_for -= delta
		visible = _hidden_for <= 0.0


func _on_body_entered(body: Node3D) -> void:
	if visible and body is KartController:
		(body as KartController).items.pick_up(2 if double else 1)
		Explosion.burst(get_parent(), Explosion.Style.GOLD_BOX if double else Explosion.Style.BOX, global_position + global_basis.y * 0.9, global_basis.y, 1.25 if double else 1.0, (body as KartController).velocity)
		visible = false
		_hidden_for = RESPAWN_TIME
		_visual.scale = Vector3.ONE * 0.1
