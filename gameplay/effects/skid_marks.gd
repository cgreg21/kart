class_name SkidMarks
extends MultiMeshInstance3D
## Traces de pneus de tous les karts, en un seul appel de rendu. Les plus anciennes sont recyclées.

const CAPACITY := 3072
const LIFE := 14.0
## Au-dessus de la route pour ne pas clignoter avec elle, sous l'ombre de contact des karts.
const LIFT := 0.02

var _next: int = 0
var _clock: float = 0.0
var _material := ShaderMaterial.new()


## Le nœud commun aux karts de `parent`, créé à la première trace.
static func shared_by(parent: Node) -> SkidMarks:
	var marks := parent.get_node_or_null(^"SkidMarks") as SkidMarks
	if marks == null:
		marks = SkidMarks.new()
		marks.name = "SkidMarks"
		parent.add_child(marks)
	return marks


func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	# Sans boîte fixe, Godot la recalculerait à chaque trace posée.
	multimesh.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
	_material.shader = preload("res://gameplay/effects/skid_marks.gdshader")
	_material.set_shader_parameter("life", LIFE)
	_material.render_priority = -1
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


## Un tronçon de trace, d'un point de contact au suivant.
func add(from: Vector3, to: Vector3, up: Vector3, width: float, color: Color) -> void:
	var along := to - from
	var side := up.cross(along).normalized() * width
	multimesh.set_instance_transform(_next, Transform3D(Basis(side, up, along), (from + to) / 2.0 + up * LIFT))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(_clock, 0, 0))
	_next = (_next + 1) % CAPACITY
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else CAPACITY)
