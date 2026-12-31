class_name ItemTrap
extends Node3D
## Gelée posée derrière le kart : fait déraper le premier qui la touche, lanceur compris.

const LIFETIME := 45.0
const RADIUS := 1.5
const ARM_TIME := 0.5

var _owner: KartController
var _age: float = 0.0


static func drop(kart: KartController) -> void:
	var trap := ItemTrap.new()
	trap._owner = kart
	trap.transform = place_behind(kart, 2.6)
	kart.get_parent().add_child(trap)


## Point de la route, `distance` mètres derrière le kart.
static func place_behind(kart: KartController, distance: float) -> Transform3D:
	var place := kart.global_transform.translated_local(Vector3(0, 0, distance))
	var hit := kart.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			place.origin + place.basis.y * 1.5, place.origin - place.basis.y * 30.0, KartController.LAYER_TRACK))
	if hit:
		place = Transform3D(KartMath.align_up(place.basis, hit.normal), hit.position)
	return place


func _ready() -> void:
	add_to_group("items")
	add_to_group("traps")
	var visual := ItemModels.instance(&"jelly")
	add_child(visual)
	var wobble := visual.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	wobble.tween_property(visual, "scale", Vector3(1.08, 0.88, 1.08), 0.45)
	wobble.tween_property(visual, "scale", Vector3(0.95, 1.08, 0.95), 0.45)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		queue_free()
	if _age < ARM_TIME:
		return
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart.items.ghost <= 0.0 and kart.global_position.distance_to(global_position) < RADIUS:
			var push := kart.velocity
			kart.take_hit(_owner)
			Explosion.burst(get_parent(), Explosion.Style.JELLY, global_position + global_basis.y * 0.3, global_basis.y, 1.0, push)
			queue_free()
			return
