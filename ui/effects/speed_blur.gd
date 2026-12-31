class_name SpeedBlur
extends CanvasLayer
## Image finale, sous le HUD : une seule passe, donc une seule copie de l'écran, pour le flou de mouvement (il suit la vitesse du kart,
## pas la cadence d'affichage), l'ondulation sous l'eau et le rendu arcade. Quand rien n'est à faire, elle ne coûte rien.

const STRENGTH: Array[float] = [0.0, 0.07, 0.15]
const TURN: Array[float] = [0.0, 0.008, 0.018]
## Durées (s) du remous quand la caméra crève la surface, et des gouttes laissées sur l'objectif.
const CHURN := 0.7
const DRIP := 1.8

var rig: RacingCameraRig

var _veil := ColorRect.new()
var _material := ShaderMaterial.new()
var _submerged: bool = false
## 0 à l'air libre, 1 immergé.
var _depth: float = 0.0
var _churn: float = 0.0
var _drip: float = 0.0


func _ready() -> void:
	layer = 0
	process_mode = Node.PROCESS_MODE_ALWAYS # Un réglage changé en pause se voit aussitôt.
	_material.shader = preload("res://ui/effects/speed_blur.gdshader")
	_material.set_shader_parameter("ripples", preload("res://tracks/grain.tres"))
	_veil.material = _material
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)


func _process(delta: float) -> void:
	_follow_water(delta)
	var level: int = 0 if Graphics.strained else GameSettings.values.motion_blur
	var pace := absf(rig.kart.forward_speed) / rig.kart.stats.max_speed
	var strength := STRENGTH[level] * (smoothstep(0.45, 1.1, pace) + rig.boost_amount * 0.6)
	var turn := TURN[level] * rig.kart.yaw_rate * smoothstep(0.3, 0.8, pace)
	var wet := _depth * (1.0 + _churn)
	var look: int = 0 if Graphics.is_light() else GameSettings.values.look
	_veil.visible = look > 0 or strength > 0.004 or absf(turn) > 0.002 or wet > 0.01 or _drip > 0.01
	if _veil.visible:
		_material.set_shader_parameter("water", wet if wet > 0.01 else 0.0)
		_material.set_shader_parameter("drops", _drip)
		_material.set_shader_parameter("strength", strength)
		_material.set_shader_parameter("turn", turn)
		_material.set_shader_parameter("look", look * (1.0 - 0.55 * _depth)) # L'eau a déjà ses couleurs.
	if look > 0:
		_material.set_shader_parameter("detail", clampf(0.8 / rig.get_viewport().scaling_3d_scale, 1.0, 2.0))
		_find_sun()


## Place du soleil à l'écran ; sa force s'éteint quand il sort du champ.
func _find_sun() -> void:
	var force := 0.0
	var daylight := get_tree().get_first_node_in_group("daylight") as Daylight
	if daylight and not rig.submerged:
		var camera := rig.camera
		var away := camera.global_position + daylight.sun_direction() * 500.0
		if not camera.is_position_behind(away):
			var place := camera.unproject_position(away) / camera.get_viewport().get_visible_rect().size
			var outside := maxf(absf(place.x - 0.5), absf(place.y - 0.5))
			force = smoothstep(0.52, 0.42, outside) * daylight.sun_strength()
			_material.set_shader_parameter("sun_at", place)
			_material.set_shader_parameter("sun_color", daylight.sun_color())
	_material.set_shader_parameter("sun_force", force)


func _follow_water(delta: float) -> void:
	if rig.submerged != _submerged:
		_submerged = rig.submerged
		_churn = 1.0
		_drip = 0.0 if _submerged else 1.0
	_churn = move_toward(_churn, 0.0, delta / CHURN)
	_drip = move_toward(_drip, 0.0, delta / DRIP)
	_depth = KartMath.damp(_depth, 1.0 if _submerged else 0.0, 14.0, delta)
