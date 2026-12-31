class_name Swirl
extends MultiMeshInstance3D
## Pièces qui tournent sans fin autour d'un axe, en montant ou en descendant : leur course est calculée par la matière (swirl.gdshader).

var _flow: Vector4


## `turn` : rad/s ; `climb` : hauteurs par seconde, négatif pour descendre ; `dome` : elles remplissent un dôme au lieu d'un entonnoir.
func _init(shape: Mesh, count: int, colors: Array[Color], sizes: Vector2, radius: float, height: float, turn: float, climb: float, tumble: float, glow: float, dome: bool = false) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = shape
	multimesh.instance_count = count
	for i: int in count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_color(i, colors[i % colors.size()].srgb_to_linear())
		# Au nombre d'or : bien réparties, même peu nombreuses.
		multimesh.set_instance_custom_data(i, Color(fposmod(i * 0.618 + 0.13, 1.0), randf(), sqrt(randf()), randf_range(sizes.x, sizes.y)))
	material_override = Explosion.matter(&"swirl")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-radius * 1.6, -0.5, -radius * 1.6), Vector3(radius * 3.2, height + 1.0, radius * 3.2))
	_flow = Vector4(randf() * 10.0, turn, climb, tumble)
	set_instance_shader_parameter(&"room", Vector4(radius, height, 1.0 if dome else 0.0, glow))
	animate(0.0)


func animate(delta: float) -> void:
	_flow.x += delta
	set_instance_shader_parameter(&"flow", _flow)
