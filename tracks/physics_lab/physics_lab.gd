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

var _autopilot: AutoDriver
var _player_input: CommandSource


func _ready() -> void:
	builder = _lay_out_track()
	builder.build(self)
	_add_props()
	_add_ground()
	tracker = RouteTracker.new(builder)
	_player_input = kart.command_source
	_autopilot = AutoDriver.new()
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
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	_add_boost_pad("Ligne droite", 0.45, 0.0, pad)
	_add_boost_pad("Ligne droite", 0.6, 3.0, pad)
	_add_boost_pad("Torsion vers le mur", 0.1, 0.0, pad)
	_add_boost_pad("Retour à plat", 0.9, 0.0, pad)
	_add_boost_pad("Vol plané", 0.45, 0.0, pad)
	_add_glide_gate("Vol plané", 0.85)
	_add_water("Aquarium", 0.06, 0.94, 7.0)
	for i: int in 6:
		_add_pillar("Slalom", 0.12 + i * 0.15, -2.2 if i % 2 == 0 else 2.2)
	_add_ramp("Tremplin", 0.3, 0.0, 7.0, 10.0, 1.9)
	_add_offroad_patch("Hors-piste", 0.5, 2.8, 8.0, 34.0)
	for spot: Vector2 in [Vector2(0.3, -4.0), Vector2(0.5, 3.5), Vector2(0.75, -1.5)]:
		_add_crate("Obstacles", spot.x, spot.y)
	_add_arch(builder.samples[0])


## Repère local d'un point de section : `along` de 0 à 1, `side` en mètres.
func _spot(section: String, along: float, side: float, height: float = 0.0) -> Transform3D:
	for segment: RibbonBuilder.Segment in builder.segments:
		if segment.name == section:
			var index := roundi(lerpf(segment.first, segment.last, along))
			return builder.samples[index].translated_local(Vector3(side, height, 0))
	push_error("Section inconnue : " + section)
	return Transform3D.IDENTITY


func _add_boost_pad(section: String, along: float, side: float, spec: BoostSpec) -> void:
	var pad := BoostPad.new()
	pad.boost = spec
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 5.0)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = 0.8
	pad.add_child(collision)
	for i: int in 3:
		var chevron := PrismMesh.new()
		chevron.size = Vector3(3.6, 1.4, 0.04)
		var arrow := _visual(chevron, Color(1.0, 0.72, 0.1), 1.6)
		arrow.position = Vector3(0, 0.05, 1.7 - i * 1.7)
		arrow.rotation.x = -PI / 2.0
		pad.add_child(arrow)
	pad.transform = _spot(section, along, side)
	add_child(pad)


func _add_glide_gate(section: String, along: float) -> void:
	var gate := GlidePad.new()
	_add_box_area(gate, Vector3(14, 5, 3), Vector3(0, 2, 0))
	for part: Array in [[Vector3(0.4, 4, 0.4), Vector3(-6.6, 2, 0)], [Vector3(0.4, 4, 0.4), Vector3(6.6, 2, 0)], [Vector3(13.6, 0.4, 0.4), Vector3(0, 4, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var bar := _visual(mesh, Color(0.2, 0.8, 1.0), 1.2)
		bar.position = part[1]
		gate.add_child(bar)
	gate.transform = _spot(section, along, 0.0)
	add_child(gate)


## Volume d'eau posé sur une section droite, entre deux positions relatives.
func _add_water(section: String, from: float, to: float, height: float) -> void:
	var start := _spot(section, from, 0.0)
	var end := _spot(section, to, 0.0)
	var size := Vector3(22, height, start.origin.distance_to(end.origin))
	var water := WaterZone.new()
	_add_box_area(water, size, Vector3.UP * height / 2.0)
	var mesh := BoxMesh.new()
	mesh.size = size
	var volume := _visual(mesh, Color(0.15, 0.55, 0.85, 0.35))
	(volume.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	volume.position.y = height / 2.0
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_child(volume)
	water.transform = Transform3D(start.basis, start.origin.lerp(end.origin, 0.5))
	add_child(water)


func _add_box_area(area: Area3D, size: Vector3, center: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = center
	area.add_child(collision)


func _add_pillar(section: String, along: float, side: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.45
	mesh.bottom_radius = 0.7
	mesh.height = 2.4
	var shape := CylinderShape3D.new()
	shape.radius = 0.65
	shape.height = 2.4
	_add_obstacle(mesh, shape, _spot(section, along, side, 1.2), Color(1.0, 0.45, 0.1))


func _add_crate(section: String, along: float, side: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.2, 2.2, 2.2)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	_add_obstacle(mesh, shape, _spot(section, along, side, 1.1).rotated_local(Vector3.UP, along * 3.0), Color(0.65, 0.45, 0.25))


func _add_obstacle(mesh: Mesh, shape: Shape3D, at: Transform3D, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = KartController.LAYER_WALLS
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_visual(mesh, color))
	body.transform = at
	add_child(body)


func _add_ramp(section: String, along: float, side: float, width: float, length: float, height: float) -> void:
	# Prisme rectangle : arête haute côté sortie.
	var mesh := PrismMesh.new()
	mesh.size = Vector3(length, height, width)
	mesh.left_to_right = 1.0
	var body := TrackSurface.new()
	body.surface_name = "tremplin"
	body.trick_ramp = true
	body.collision_layer = KartController.LAYER_TRACK
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_convex_shape()
	body.add_child(collision)
	body.add_child(_visual(mesh, Color(0.2, 0.65, 0.95)))
	body.transform = _spot(section, along, side, height / 2.0).rotated_local(Vector3.UP, PI / 2.0)
	add_child(body)


func _add_offroad_patch(section: String, along: float, side: float, width: float, length: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.06, length)
	var body := TrackSurface.new()
	body.surface_name = "offroad"
	body.speed_factor = 0.5
	body.grip_factor = 0.45
	body.collision_layer = KartController.LAYER_TRACK
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_visual(mesh, Color(0.55, 0.42, 0.25)))
	body.transform = _spot(section, along, side)
	add_child(body)


func _add_arch(at: Transform3D) -> void:
	for part: Array in [[Vector3(0.6, 7, 0.6), Vector3(-7.8, 3.5, 0)], [Vector3(0.6, 7, 0.6), Vector3(7.8, 3.5, 0)], [Vector3(16.2, 1.4, 0.6), Vector3(0, 7, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var instance := _visual(mesh, Color(0.95, 0.3, 0.25))
		instance.transform = at.translated_local(part[1])
		add_child(instance)


func _add_ground() -> void:
	var body := TrackSurface.new()
	body.surface_name = "offroad"
	body.speed_factor = 0.5
	body.grip_factor = 0.45
	body.collision_layer = KartController.LAYER_TRACK
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1000, 2, 800)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_visual(mesh, Color(0.27, 0.42, 0.2)))
	body.position = Vector3(30, -1.35, -70)
	add_child(body)


func _visual(mesh: Mesh, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return instance
