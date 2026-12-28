class_name PhysicsLab
extends Node3D
## Circuit de développement : chaque section isole un aspect de la conduite.

const FALL_LIMIT := -25.0
const MAX_AIR_TIME := 4.0

@onready var kart: KartController = $Kart
@onready var camera_rig: RacingCameraRig = $CameraRig

var builder: RibbonBuilder
var tracker: RouteTracker
var recorder: TelemetryRecorder
var calibration: CalibrationPanel

var _autopilot: AIController
var _player_input: CommandSource


func _ready() -> void:
	builder = _lay_out_track()
	builder.build(self)
	_add_props()
	tracker = RouteTracker.new(builder)
	_player_input = kart.command_source
	_autopilot = AIController.new()
	_autopilot.kart = kart
	_autopilot.tracker = tracker
	add_child(_autopilot)
	recorder = TelemetryRecorder.new()
	recorder.kart = kart
	recorder.camera_rig = camera_rig
	add_child(recorder)
	calibration = CalibrationPanel.new()
	calibration.kart = kart
	calibration.camera_rig = camera_rig
	add_child(calibration)
	kart.audio.close_up = true
	go_to_section(0)


func _physics_process(delta: float) -> void:
	tracker.step(delta, kart.global_position)
	if kart.global_position.y < FALL_LIMIT or (kart.air_time > MAX_AIR_TIME and not kart.glide.active):
		respawn()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_reset"):
		respawn()
	elif event.is_action_pressed("debug_next_section"):
		go_to_section(tracker.segment_index() + 1)
	elif event.is_action_pressed("debug_prev_section"):
		go_to_section(tracker.segment_index() - 1)
	elif event.is_action_pressed("debug_record"):
		recorder.toggle_recording()
	elif event.is_action_pressed("debug_replay"):
		recorder.replay_last()
	elif event.is_action_pressed("debug_switch_scene"):
		get_tree().change_scene_to_file("res://gameplay/race/race.tscn")
	elif event.is_action_pressed("debug_autopilot"):
		set_autopilot(kart.command_source != _autopilot)


func set_autopilot(active: bool) -> void:
	kart.command_source = _autopilot if active else _player_input
	kart.command_source.reset()


func go_to_section(segment_index: int) -> void:
	var segment := builder.segments[posmod(segment_index, builder.segments.size())]
	_place(segment.first + 3)


## Replace le kart sur le tracé, au point le plus proche déjà atteint.
func respawn() -> void:
	_place(tracker.index)


func _place(sample_index: int) -> void:
	tracker.jump_to(sample_index)
	kart.teleport(builder.samples[sample_index].translated_local(Vector3.UP * 0.1))


func _lay_out_track() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	var ice := RibbonBuilder.Style.new()
	ice.surface_name = "glace"
	ice.color = Color(0.62, 0.82, 0.92)
	ice.speed_factor = 0.98
	ice.grip_factor = 0.3
	ice.roughness = 0.15
	var elevated := RibbonBuilder.Style.new()
	elevated.shoulder = 0.0
	var antigrav := RibbonBuilder.Style.new()
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.24, 0.25, 0.42)
	antigrav.width = 13.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.straight("Ligne droite", road, 240.0)
	track.turn("Virage 90° R40", road, 90.0, 40.0)
	track.straight("Slalom", road, 150.0)
	track.turn("Virage 45° R50 (1)", road, 45.0, 50.0)
	track.straight("Liaison", road, 40.0)
	track.turn("Virage 45° R50 (2)", road, 45.0, 50.0)
	track.straight("Bosses", road, 100.0, 0.0, 0.0, 0.45, 7)
	track.turn("Épingle 180° R22", road, -180.0, 22.0)
	track.straight("Relance", road, 50.0)
	track.turn("Virage 180° R30", road, 180.0, 30.0)
	track.straight("Hors-piste", road, 60.0)
	track.straight("Tremplin", road, 90.0)
	track.straight("Glace", ice, 87.0)
	track.turn("Virage sur glace 90° R45", ice, 90.0, 45.0)
	track.straight("Montée", road, 60.0, 8.0)
	track.straight("Descente", road, 60.0, -8.0)
	track.straight("Rampe d'accès", elevated, 45.0, 9.0)
	track.straight("Torsion vers le mur", antigrav, 60.0, 0.0, 90.0)
	track.straight("Mur", antigrav, 30.0, 0.0, 90.0)
	track.straight("Torsion vers le plafond", antigrav, 60.0, 0.0, 180.0)
	track.straight("Plafond", antigrav, 30.0, 0.0, 180.0)
	track.straight("Retour à plat", antigrav, 120.0, 0.0, 360.0)
	track.vertical_loop("Boucle", antigrav, 17.0, 18.0)
	track.straight("Vol plané", elevated, 45.0, 4.0)
	track.gap(9.0, 13.0)
	track.straight("Réception", road, 190.0)
	track.turn("Virage relevé 90° R45", road, 90.0, 45.0, 24.0)
	track.straight("Relance 2", road, 27.0)
	track.turn("Virage 90° R50", road, 90.0, 50.0)
	track.straight("Aquarium", road, 120.0)
	track.straight("Obstacles", road, 80.0)
	track.turn("Virage 90° R40 (2)", road, 90.0, 40.0)
	track.turn("Grande courbe 180° R67", road, -180.0, 67.5)
	track.close_to_start("Raccord", road, 14.0)
	return track


func _add_props() -> void:
	var props := TrackProps.new(self, builder)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_boost_pad("Ligne droite", 0.45, 0.0, pad)
	props.add_boost_pad("Ligne droite", 0.6, 3.0, pad)
	props.add_boost_pad("Torsion vers le mur", 0.1, 0.0, pad)
	props.add_boost_pad("Retour à plat", 0.9, 0.0, pad)
	props.add_boost_pad("Vol plané", 0.45, 0.0, pad)
	props.add_glide_gate("Vol plané", 0.85)
	props.add_water("Aquarium", 0.06, 0.94, 7.0)
	for i: int in 6:
		props.add_pillar("Slalom", 0.12 + i * 0.15, -2.2 if i % 2 == 0 else 2.2)
	props.add_ramp("Tremplin", 0.3, 0.0, 7.0, 10.0, 1.9)
	props.add_offroad_patch("Hors-piste", 0.5, 2.8, 8.0, 34.0)
	for spot: Vector2 in [Vector2(0.3, -4.0), Vector2(0.5, 3.5), Vector2(0.75, -1.5)]:
		props.add_crate("Obstacles", spot.x, spot.y)
	props.add_arch(builder.samples[0])
	props.add_ground(Vector3(30, 0, -70), Vector2(1000, 800))
