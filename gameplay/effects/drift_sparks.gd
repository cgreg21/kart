class_name DriftSparks
extends Node3D
## Étincelles et lueurs des roues arrière en dérapage. La charge les rend plus nombreuses, plus vives et change leur couleur ; chaque cran
## gagné jette une gerbe et ouvre un anneau sur la route. Le vol est calculé par la carte graphique : ici, on ne fait que lancer.

## Étincelles gardées par kart ; les plus anciennes sont remplacées.
const COUNT := 140
## Lancers par seconde et par roue selon la charge.
const RATES: Array[float] = [36.0, 80.0, 98.0, 116.0]
const BURST := 18
## Part de la vitesse du kart que l'étincelle emporte : à zéro, elle filerait aussitôt derrière la caméra.
const CARRIED := 0.86
## Au-delà de cette distance de la caméra, moitié moins d'étincelles (m).
const FAR := 35.0
const START_HEIGHT := 0.08

static var _spark_material: ShaderMaterial
static var _glow_material: ShaderMaterial
static var _quad: QuadMesh
static var _plane: PlaneMesh

var level: int = 0

var _wheels: Array[Vector3] = []
var _glows: Array[MeshInstance3D] = []
var _streaks := MultiMeshInstance3D.new()
var _clock: float = 0.0
var _next: int = 0
var _due: float = 0.0
var _power: float = 0.0
var _since_level: float = 9.0
var _warming: int = 3
var _last_throw: float = -9.0
var _carried := Vector3.ZERO


func _init(wheels: Array[Vector3]) -> void:
	_wheels = wheels
	if _spark_material == null:
		_spark_material = ShaderMaterial.new()
		_spark_material.shader = preload("res://gameplay/effects/drift_sparks.gdshader")
		_glow_material = ShaderMaterial.new()
		_glow_material.shader = preload("res://gameplay/effects/drift_glow.gdshader")
		_quad = QuadMesh.new()
		_plane = PlaneMesh.new()
		_plane.size = Vector2.ONE * 1.7
	var streaks := MultiMesh.new()
	streaks.transform_format = MultiMesh.TRANSFORM_3D
	streaks.use_colors = true
	streaks.use_custom_data = true
	streaks.mesh = _quad
	streaks.instance_count = COUNT
	for i: int in COUNT:
		streaks.set_instance_custom_data(i, Color(-99.0, 1.0, 0.0, 0.0))
	_streaks.multimesh = streaks
	_streaks.material_override = _spark_material
	_streaks.top_level = true
	_streaks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streaks)
	for wheel: Vector3 in wheels:
		var glow := MeshInstance3D.new()
		glow.mesh = _plane
		glow.material_override = _glow_material
		glow.position = Vector3(wheel.x * 1.12, 0.05, wheel.z + 0.1)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)
		_glows.append(glow)


func set_level(value: int) -> void:
	if value > level:
		_since_level = 0.0
		for wheel: int in _wheels.size():
			for i: int in BURST:
				_throw(wheel, value, 1.35)
	level = value


## `distance` : à la caméra (m).
func animate(delta: float, drifting: bool, carried: Vector3, distance: float) -> void:
	_clock += delta
	_carried = carried
	_since_level += delta
	_warming = maxi(_warming - 1, 0)
	_power = KartMath.damp(_power, 0.45 + 0.2 * level if drifting and level > 0 else 0.0, 14.0, delta)
	if drifting and distance < KartEffects.SMOKE_RANGE:
		_due += RATES[level] * delta * (0.5 if distance > FAR else 1.0)
		while _due >= 1.0:
			_due -= 1.0
			for wheel: int in _wheels.size():
				_throw(wheel, level, 1.0, delta)
	else:
		_due = 0.0
	_streaks.visible = _clock - _last_throw < 1.0 or _warming > 0
	if _streaks.visible:
		_streaks.custom_aabb = AABB(global_position - Vector3.ONE * 14.0, Vector3.ONE * 28.0)
		_streaks.set_instance_shader_parameter(&"now", _clock)
	for i: int in _glows.size():
		_glows[i].visible = _power > 0.01 or _since_level < 0.4 or _warming > 0
		if _glows[i].visible:
			_glows[i].set_instance_shader_parameter(&"state", Vector4(_clock, _power, i * 2.3, _since_level))
			_glows[i].set_instance_shader_parameter(&"tint", KartVisuals.LEVEL_COLORS[level])


func clear() -> void:
	for i: int in COUNT:
		_streaks.multimesh.set_instance_custom_data(i, Color(-99.0, 1.0, 0.0, 0.0))
	_power = 0.0
	_since_level = 9.0


func _throw(wheel: int, tier: int, force: float, spread_time: float = 0.0) -> void:
	var side := signf(_wheels[wheel].x)
	var own := Vector3(side * randf_range(0.4, 3.4), randf_range(0.8, 4.4), randf_range(1.0, 5.5)) * force * (1.0 + 0.14 * tier)
	var from := global_transform * (_wheels[wheel] + Vector3(side * 0.12, START_HEIGHT, randf_range(0.05, 0.3)))
	var frame := global_basis.orthonormalized()
	_streaks.multimesh.set_instance_transform(_next, Transform3D(Basis(_carried * CARRIED, frame.y, frame * own), from - _carried * spread_time * randf()))
	_streaks.multimesh.set_instance_color(_next, KartVisuals.LEVEL_COLORS[tier])
	_streaks.multimesh.set_instance_custom_data(_next, Color(_clock, randf_range(0.16, 0.5), START_HEIGHT, randf_range(0.03, 0.06) * (1.0 + 0.2 * tier)))
	_last_throw = _clock
	_next = (_next + 1) % COUNT
