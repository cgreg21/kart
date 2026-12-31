class_name MenuBackdrop
extends ColorRect
## Fond animé derrière les tuiles ; la couleur et la photo changent en fondu.

var _paint := ShaderMaterial.new()
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = preload("res://ui/menu/menu_backdrop.gdshader")
	_paint.set_shader_parameter(&"color", MenuArt.CUP_COLORS[0])
	_paint.set_shader_parameter(&"photo_share", 0.0)
	material = _paint
	resized.connect(func() -> void: _paint.set_shader_parameter(&"screen", size))


## `photo` : circuit montré en flou, ou null.
func wear(tint: Color, photo: Texture2D = null) -> void:
	if photo:
		_paint.set_shader_parameter(&"photo", photo)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_paint, "shader_parameter/color", tint, 0.25)
	_tween.tween_property(_paint, "shader_parameter/photo_share", 1.0 if photo else 0.0, 0.25)
