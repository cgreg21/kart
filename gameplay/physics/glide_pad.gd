class_name GlidePad
extends Area3D
## Portique de fin de rampe : arme le planeur des karts qui le traversent.


func _ready() -> void:
	collision_layer = 0
	collision_mask = KartController.LAYER_KARTS
	body_entered.connect(func(body: Node3D) -> void:
		if body is KartController:
			(body as KartController).glide.arm())
