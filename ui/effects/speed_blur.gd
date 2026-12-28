class_name SpeedBlur
extends CanvasLayer
## Flou de mouvement plein écran, sous le HUD. Suit la vitesse du kart, pas la cadence d'affichage ;
## à l'arrêt ou coupé, il ne coûte rien.

const STRENGTH: Array[float] = [0.0, 0.07, 0.15]
const TURN: Array[float] = [0.0, 0.008, 0.018]

var rig: RacingCameraRig

var _veil := ColorRect.new()
var _material := ShaderMaterial.new()


func _ready() -> void:
	layer = 0
	process_mode = Node.PROCESS_MODE_ALWAYS # Un réglage changé en pause se voit aussitôt.
	_material.shader = preload("res://ui/effects/speed_blur.gdshader")
	_veil.material = _material
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)


func _process(_delta: float) -> void:
	var level: int = GameSettings.values.motion_blur
	var pace := absf(rig.kart.forward_speed) / rig.kart.stats.max_speed
	var strength := STRENGTH[level] * (smoothstep(0.45, 1.1, pace) + rig.boost_amount * 0.6)
	var turn := TURN[level] * rig.kart.yaw_rate * smoothstep(0.3, 0.8, pace)
	_veil.visible = strength > 0.004 or absf(turn) > 0.002
	if _veil.visible:
		_material.set_shader_parameter("strength", strength)
		_material.set_shader_parameter("turn", turn)
