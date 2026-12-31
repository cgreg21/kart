class_name Slipstream
extends MeshInstance3D
## Appel d'air : des filets s'enroulent autour du kart, plus nombreux et plus rapides à mesure que l'aspiration se charge ;
## au départ du boost, un anneau d'air le balaie d'avant en arrière. Un seul mesh, commun à tous les karts.

const RIBBONS := 16
const STEPS := 18
## Du nez du kart suivi à l'arrière du kart (m).
const FRONT := -3.8
const REAR := 2.3
const RING_TIME := 0.4
## Charge à partir de laquelle l'air se voit.
const VISIBLE_FROM := 0.06
const DRAFT := Color(0.62, 0.88, 1.0)
const BOOST := Color(1.0, 0.78, 0.2)

static var _shared: ArrayMesh

var _material := ShaderMaterial.new()
var _strength: float = 0.0
var _phase: float = randf() * 20.0
var _ring: float = 1.0
var _boosted := false


func _init() -> void:
	if _shared == null:
		_shared = _build()
	mesh = _shared
	_material.shader = preload("res://gameplay/effects/slipstream.gdshader")
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## `charge` : aspiration de 0 à 1 ; `boosted` : son boost est en cours.
func animate(delta: float, charge: float, boosted: bool) -> void:
	if boosted and not _boosted:
		_ring = 0.0
	_boosted = boosted
	_ring = move_toward(_ring, 1.0, delta / RING_TIME)
	var goal := 1.2 if boosted else inverse_lerp(VISIBLE_FROM, 1.0, charge) if charge > VISIBLE_FROM else 0.0
	_strength = KartMath.damp(_strength, goal, 12.0, delta)
	visible = _strength > 0.01 or _ring < 1.0
	if not visible:
		return
	_phase += delta * lerpf(1.1, 2.9, clampf(_strength, 0.0, 1.0))
	_material.set_shader_parameter(&"strength", _strength)
	_material.set_shader_parameter(&"phase", _phase)
	_material.set_shader_parameter(&"ring", _ring)
	_material.set_shader_parameter(&"tint", BOOST if boosted else DRAFT)


static func _build() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i: int in RIBBONS:
		# De la gauche à la droite par le dessus : rien sous la route.
		var angle := lerpf(-0.12, PI + 0.12, (i + random.randf_range(0.2, 0.8)) / RIBBONS)
		var bulge := random.randf_range(0.0, 0.3)
		var tag := Vector2(random.randf(), fmod(i * 0.618, 1.0) * 0.85)
		var points: Array[Vector3] = []
		var sides: Array[Vector3] = []
		for k: int in STEPS + 1:
			var along := float(k) / STEPS
			# Une coque d'air : elle s'ouvre autour du pilote, coule du dessus vers les côtés, puis se referme à l'arrière.
			var radius := 1.0 + (0.5 + bulge) * sin(along * PI * 0.72)
			var turn := angle + (angle - PI / 2.0) * 0.3 * smoothstep(0.0, 1.0, along)
			points.append(Vector3(cos(turn) * radius, 0.75 + maxf(sin(turn) * radius, -0.6), lerpf(FRONT, REAR, along)))
			sides.append(Vector3(-sin(turn), cos(turn), 0))
		_strip(surface, points, sides, tag)
	var hoop: Array[Vector3] = []
	var lips: Array[Vector3] = []
	for k: int in 41:
		var turn := k / 40.0 * TAU
		lips.append(Vector3(cos(turn), sin(turn), 0))
		hoop.append(lips[k] * 1.35 + Vector3(0, 0.75, 0))
	_strip(surface, hoop, lips, Vector2(-1, 0))
	surface.index()
	var result := surface.commit()
	result.custom_aabb = AABB(Vector3(-2.2, -1.2, FRONT), Vector3(4.4, 4.0, REAR - FRONT + 0.6))
	return result


static func _strip(surface: SurfaceTool, points: Array[Vector3], sides: Array[Vector3], tag: Vector2) -> void:
	for k: int in points.size() - 1:
		for corner: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1)]:
			var at := k + corner.x
			surface.set_uv(Vector2(corner.y, float(at) / (points.size() - 1)))
			surface.set_uv2(tag)
			surface.set_normal(sides[at])
			surface.add_vertex(points[at])
