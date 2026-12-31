class_name SprayTrail
extends SwarmTrail
## Gerbes d'eau du Requin : des gouttes qui retombent et s'écrasent sur la route.

const LIFE := 0.85


func _init(count: int) -> void:
	super(count, Explosion.shape(&"blob"), Explosion.matter(&"debris"))
	set_instance_shader_parameter(&"manner", 1.0)
	set_instance_shader_parameter(&"look", Vector2(0.1, 0.3))


## `high` : hauteur au-dessus de la route.
func throw(from: Vector3, up: Vector3, speed: Vector3, size: float, high: float, color: Color) -> void:
	var axis := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3).normalized() * randf_range(3.0, 7.0)
	_put(Transform3D(Basis(speed, up * size, axis), from), color, Color(LIFE * randf_range(0.6, 1.0), high, randf(), _clock), LIFE)
