class_name PuffTrail
extends SwarmTrail
## Fumée et poussière en volume : les nuages des explosions, plus petits, translucides et assez serrés pour se mêler (smoke.gdshader).

static var _ball: SphereMesh


func _init(count: int) -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radial_segments = 10
		_ball.rings = 6
		_ball.radius = 1.0
		_ball.height = 2.0
	super(count, _ball, Explosion.matter(&"smoke"))
	set_instance_shader_parameter(&"swell", 4.5)
	set_instance_shader_parameter(&"rise", 0.45)


## `travel` : chemin parcouru en tout (m) ; `radius` : rayon à son plus gros ; `heat` : 1 pour une bouffée de feu.
func puff(from: Vector3, up: Vector3, travel: Vector3, radius: float, life: float, color: Color, heat: float = 0.0) -> void:
	var side := up.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	_put(Transform3D(Basis(travel + side * 0.001, up * radius, side), from), color, Color(_clock, life, randf(), heat), life)
