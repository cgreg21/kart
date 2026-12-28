extends CanvasLayer
## HUD de développement : bandeau permanent (vitesse, charge, chrono) et télémétrie (F1).

const HELP := "F1 télémétrie · R replacer · Page ↑/↓ section · F5 enregistrer · F6 rejouer · F8 pilote auto · Échap pause"

@export var lab: PhysicsLab

var _telemetry: Label
var _status: Label
var _variants: Label
var _charge: ProgressBar
var _charge_style := StyleBoxFlat.new()


func _ready() -> void:
	_telemetry = _label(Vector2(16, 16), 14)
	_telemetry.visible = false
	_status = _label(Vector2.ZERO, 22)
	_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var help := _label(Vector2.ZERO, 13)
	help.text = HELP
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_variants = _label(Vector2.ZERO, 18)
	_variants.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_variants.offset_top += 24
	_variants.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_charge = ProgressBar.new()
	_charge.show_percentage = false
	_charge.custom_minimum_size = Vector2(260, 12)
	_charge.add_theme_stylebox_override("fill", _charge_style)
	add_child(_charge)
	_charge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_hud"):
		_telemetry.visible = not _telemetry.visible
	# Le HUD tourne toujours : lui seul peut lever la pause.
	if Input.is_action_just_pressed("pause"):
		get_tree().paused = not get_tree().paused
	var kart := lab.kart
	var mode := "   PAUSE" if get_tree().paused else ""
	if lab.recorder.recording:
		mode = "   ● REC"
	elif lab.recorder.replaying:
		mode = "   ▶ RELECTURE"
	elif kart.command_source is AIController:
		mode = "   PILOTE AUTO"
	_status.text = "%d km/h   %s\nTour %d   %.2f s   dernier %.2f s%s" % [
		roundi(absf(kart.forward_speed) * 3.6), lab.tracker.segment_name(),
		lab.tracker.lap + 1, lab.tracker.lap_time, lab.tracker.last_lap_time, mode]
	_variants.text = lab.calibration.describe()
	_charge.visible = kart.drift.is_drifting()
	_charge.max_value = kart.stats.charge_thresholds[-1]
	_charge.value = kart.drift.charge
	_charge_style.bg_color = KartVisuals.LEVEL_COLORS[kart.drift.level]
	if _telemetry.visible:
		_telemetry.text = _describe(kart)


func _describe(kart: KartController) -> String:
	var rig := lab.camera_rig
	var boost := kart.boost
	var boost_text := "aucun"
	if boost.is_active():
		boost_text = "%s x%.2f  %.2f s" % [BoostSpec.Kind.keys()[boost.current.kind], boost.speed_multiplier(), boost.remaining()]
	return "\n".join([
		"Vitesse          %6.2f m/s  (%3d %%)" % [kart.forward_speed, roundi(100.0 * kart.forward_speed / kart.stats.max_speed)],
		"Vitesse latérale %6.2f m/s" % kart.lateral_speed,
		"Accélération     %6.1f m/s²" % kart.acceleration,
		"Direction        %+.2f" % kart.command.steer,
		"Braquage         %+6.1f °/s" % rad_to_deg(kart.yaw_rate),
		"Angle de glisse  %+6.1f °" % rad_to_deg(kart.drift.slip_angle),
		"Déplacement      %s" % _vector(kart.velocity),
		"Dérapage         %s" % DriftController.State.keys()[kart.drift.state],
		"Charge           %4d  niveau %d" % [roundi(kart.drift.charge), kart.drift.level],
		"Boost            %s" % boost_text,
		"Sol              %s  %s" % ["oui" if kart.grounded else "non", kart.surface().surface_name if kart.surface() else "-"],
		"Milieu           %s" % ("vol plané" if kart.glide.active else "eau" if kart.in_water() else "air libre"),
		"Normale          %s" % _vector(kart.ground_normal),
		"Gravité          %s" % _vector(-kart.gravity.up * kart.stats.gravity),
		"Caméra           %s" % _vector(rig.global_position),
		"FOV              %5.1f °" % rig.camera.fov,
		"Images/s         %d  (physique %d Hz)" % [Engine.get_frames_per_second(), Engine.physics_ticks_per_second],
	])


func _vector(v: Vector3) -> String:
	return "(%6.1f, %6.1f, %6.1f)" % [v.x, v.y, v.z]


func _label(at: Vector2, size: int) -> Label:
	var label := Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["JetBrains Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 5)
	label.position = at
	add_child(label)
	return label
