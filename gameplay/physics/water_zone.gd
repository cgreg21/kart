class_name WaterZone
extends Area3D
## Volume d'eau : les karts à l'intérieur utilisent le profil de conduite sous-marin.


func _ready() -> void:
	collision_layer = KartController.LAYER_WATER # Voir contains().
	collision_mask = KartController.LAYER_KARTS
	body_entered.connect(_count.bind(1))
	body_exited.connect(_count.bind(-1))


static func contains(world: World3D, point: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = KartController.LAYER_WATER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not world.direct_space_state.intersect_point(query, 1).is_empty()


func _count(body: Node3D, change: int) -> void:
	if body is KartController:
		(body as KartController).water_zones += change
