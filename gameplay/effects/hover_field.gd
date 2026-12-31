class_name HoverField
extends MeshInstance3D
## Lumière de l'antigravité sous et derrière les roues : tout tient dans un mesh et une matière par kart, animés par hover_field.gdshader.
## Enfant de KartVisuals, donc à l'échelle du kart.

const SIDES := 18
const TRAIL_LENGTH := 2.6
const SHOCK_RADIUS := 2.6
const SHOCK_TIME := 0.5

var _air := ShaderMaterial.new()
var _shock: float = 0.0
var _bend: float = 0.0


## `wheels` : centre de chaque roue ; `radii`, `widths` : leurs rayons et largeurs.
func _init(wheels: Array[Vector3], radii: Array[float], widths: Array[float]) -> void:
	_air.shader = preload("res://gameplay/effects/hover_field.gdshader")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in wheels.size():
		var center := wheels[i]
		var flat := Vector2(center.x, center.z)
		tool.set_uv2(flat)
		tool.set_color(Color(0.0, i / 3.0, 0.0))
		_square(tool, Vector3(center.x, 0.05, center.z), radii[i] * 1.75)
		tool.set_color(Color(1.0 / 3.0, i / 3.0, 0.0))
		_skirt(tool, center, radii[i], center.y - widths[i] / 2.0)
		tool.set_color(Color(2.0 / 3.0, i / 3.0, 0.0))
		if i >= 2: # Derrière les roues arrière seulement.
			_ribbon(tool, center + Vector3(signf(center.x) * radii[i] * 0.55, 0, radii[i] * 0.55), radii[i] * 0.3)
	tool.set_color(Color(1, 0, 0))
	tool.set_uv2(Vector2.ZERO)
	_square(tool, Vector3(0, 0.06, 0), SHOCK_RADIUS)
	mesh = tool.commit()
	material_override = _air
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 2, 8))
	visible = false


## Les roues viennent de se replier : une onde part du kart.
func burst() -> void:
	_shock = 1.0


## `folds` : repli de chaque roue ; `lift` : flottement du kart (m, à l'échelle du kart).
func animate(delta: float, folds: Array[float], lift: float, color: Color, kart: KartController, rolled: float) -> void:
	_shock = maxf(_shock - delta / SHOCK_TIME, 0.0)
	visible = _shock > 0.0 or folds.max() > 0.03
	if not visible:
		return
	_bend = KartMath.damp(_bend, clampf(kart.yaw_rate, -2.0, 2.0) * 0.55, 6.0, delta)
	var boosted := kart.boost.is_active()
	_air.set_shader_parameter(&"tint", color)
	_air.set_shader_parameter(&"edge", color.lerp(Color(1.0, 0.12, 0.3), 0.55) if boosted else Color(0.5, 0.22, 1.0))
	_air.set_shader_parameter(&"folds", Vector4(folds[0], folds[1], folds[2], folds[3]))
	_air.set_shader_parameter(&"ground", -lift)
	_air.set_shader_parameter(&"speed", clampf(kart.forward_speed / kart.stats.max_speed, 0.0, 1.35))
	_air.set_shader_parameter(&"bend", _bend)
	_air.set_shader_parameter(&"shock", _shock)
	_air.set_shader_parameter(&"flow", fmod(rolled, TAU * 100.0))


static func _square(tool: SurfaceTool, at: Vector3, half: float) -> void:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		tool.set_uv(corner)
		tool.add_vertex(at + Vector3(corner.x, 0, corner.y) * half)


## Champ évasé, du dessous de la roue (UV.y à 1) jusqu'à la route.
static func _skirt(tool: SurfaceTool, center: Vector3, radius: float, top: float) -> void:
	for i: int in SIDES:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
			var turn := float(i + corner.x) / SIDES
			var way := Vector3(cos(turn * TAU), 0, sin(turn * TAU))
			tool.set_uv(Vector2(turn, corner.y))
			tool.add_vertex(Vector3(center.x, top + 0.02, center.z) + way * radius * (0.97 if corner.y == 1 else 1.12))


## Ruban couché, à la hauteur du pneu, qui s'effile vers l'arrière.
static func _ribbon(tool: SurfaceTool, from: Vector3, half: float) -> void:
	const PARTS := 8
	for i: int in PARTS:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
			var along := float(i + corner.y) / PARTS
			tool.set_uv(Vector2(corner.x, along))
			tool.add_vertex(from + Vector3((corner.x * 2.0 - 1.0) * half * lerpf(1.0, 0.35, along), 0, along * TRAIL_LENGTH))
