class_name ItemBox
extends Area3D
## Boîte à objet : disparaît quand un kart la traverse, puis revient.

## Assez court pour que le dernier du peloton trouve encore des boîtes.
const RESPAWN_TIME := 1.5

var _hidden_for: float = 0.0
var _visual: MeshInstance3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = KartController.LAYER_KARTS
	var shape := SphereShape3D.new()
	shape.radius = 1.1
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 1.1
	_visual = TrackProps.visual(mesh, Color(0.3, 0.9, 1.0), 0.7)
	_visual.position.y = 1.0
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_visual)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_visual.rotate_y(delta * 1.8)


func _physics_process(delta: float) -> void:
	if _hidden_for > 0.0:
		_hidden_for -= delta
		visible = _hidden_for <= 0.0


func _on_body_entered(body: Node3D) -> void:
	if visible and body is KartController:
		(body as KartController).items.pick_up()
		visible = false
		_hidden_for = RESPAWN_TIME
