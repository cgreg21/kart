class_name BoostPad
extends Area3D
## Plaque accélératrice : déclenche `boost` sur tout kart qui la traverse.

@export var boost: BoostSpec


func _ready() -> void:
	collision_layer = 0
	collision_mask = KartController.LAYER_KARTS
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is KartController:
		(body as KartController).boost.trigger(boost)
