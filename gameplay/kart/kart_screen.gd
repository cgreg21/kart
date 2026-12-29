class_name KartScreen
extends KartFace
## Visage affiché sur un écran (Zap) : mêmes humeurs que KartFace, dessinées par kart_screen.gdshader au lieu de bouger des os.

const NAMES: Array[StringName] = [&"mouth", &"corners", &"brows", &"frown", &"lids"]

var _material: ShaderMaterial


## `model` : plaque de l'écran, modèle de KartSculpt, fixée à la tête.
func _init(skeleton: Skeleton3D, model: String) -> void:
	_material = ShaderMaterial.new()
	_material.shader = preload("res://gameplay/kart/kart_screen.gdshader")
	var plate := KartSculpt.instance(model, Color.WHITE)
	plate.material_override = _material
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head := BoneAttachment3D.new()
	skeleton.add_child(head)
	head.bone_name = "HEAD"
	plate.position = -skeleton.get_bone_global_rest(KartDriver.Bone.HEAD).origin # Modelée à sa place dans le kart.
	head.add_child(plate)
	super(skeleton)


func value(name: StringName) -> float:
	return _material.get_shader_parameter(name)


func _show(shut: float) -> void:
	for i: int in NAMES.size():
		_material.set_shader_parameter(NAMES[i], shut if NAMES[i] == &"lids" else _values[i])
	_material.set_shader_parameter(&"gaze", _gaze)
