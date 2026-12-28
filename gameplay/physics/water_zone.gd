class_name WaterZone
extends Area3D
## Volume d'eau : les karts à l'intérieur utilisent le profil de conduite sous-marin.


func _ready() -> void:
	collision_layer = KartController.LAYER_WATER # Lu par la caméra.
	collision_mask = KartController.LAYER_KARTS
	body_entered.connect(_count.bind(1))
	body_exited.connect(_count.bind(-1))


func _count(body: Node3D, change: int) -> void:
	if body is KartController:
		(body as KartController).water_zones += change
