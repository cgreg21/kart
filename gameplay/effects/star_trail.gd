class_name StarTrail
extends SwarmTrail
## Étoiles en relief semées par la Comète : elles sautent, rebondissent sur la route et disparaissent.

const LIFE := 0.9


func _init(count: int) -> void:
	super(count, Explosion.shape(&"star"), Explosion.matter(&"debris"))
	set_instance_shader_parameter(&"look", Vector2(0.35, 0.9))


## `high` : hauteur au-dessus de la route.
func throw(from: Vector3, up: Vector3, speed: Vector3, size: float, high: float, color: Color) -> void:
	var axis := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3).normalized() * randf_range(6.0, 14.0)
	_put(Transform3D(Basis(speed, up * size, axis), from), color, Color(LIFE * randf_range(0.6, 1.0), high, randf(), _clock), LIFE)
