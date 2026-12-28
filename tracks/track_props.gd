class_name TrackProps
extends RefCounted
## Pose des accessoires sur un tracé : plaques, tremplins, obstacles, eau, portiques, terrain.

var _parent: Node3D
var _builder: RibbonBuilder


func _init(parent: Node3D, builder: RibbonBuilder) -> void:
	_parent = parent
	_builder = builder


## Repère local d'un point de section : `along` de 0 à 1, `side` en mètres.
func spot(section: String, along: float, side: float, height: float = 0.0) -> Transform3D:
	for segment: RibbonBuilder.Segment in _builder.segments:
		if segment.name == section:
			var index := roundi(lerpf(segment.first, segment.last, along))
			return _builder.samples[index].translated_local(Vector3(side, height, 0))
	push_error("Section inconnue : " + section)
	return Transform3D.IDENTITY


func add_boost_pad(section: String, along: float, side: float, spec: BoostSpec) -> void:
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
		var arrow := visual(chevron, Color(1.0, 0.72, 0.1), 1.6)
		arrow.position = Vector3(0, 0.05, 1.7 - i * 1.7)
		arrow.rotation.x = -PI / 2.0
		pad.add_child(arrow)
	pad.transform = spot(section, along, side)
	_parent.add_child(pad)


func add_glide_gate(section: String, along: float) -> void:
	var gate := GlidePad.new()
	_add_box_area(gate, Vector3(14, 5, 3), Vector3(0, 2, 0))
	for part: Array in [[Vector3(0.4, 4, 0.4), Vector3(-6.6, 2, 0)], [Vector3(0.4, 4, 0.4), Vector3(6.6, 2, 0)], [Vector3(13.6, 0.4, 0.4), Vector3(0, 4, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var bar := visual(mesh, Color(0.2, 0.8, 1.0), 1.2)
		bar.position = part[1]
		gate.add_child(bar)
	gate.transform = spot(section, along, 0.0)
	_parent.add_child(gate)


## Volume d'eau posé sur une section droite, entre deux positions relatives.
func add_water(section: String, from: float, to: float, height: float) -> void:
	var start := spot(section, from, 0.0)
	var end := spot(section, to, 0.0)
	var size := Vector3(22, height, start.origin.distance_to(end.origin))
	var water := WaterZone.new()
	_add_box_area(water, size, Vector3.UP * height / 2.0)
	var mesh := BoxMesh.new()
	mesh.size = size
	var volume := visual(mesh, Color(0.15, 0.55, 0.85, 0.35))
	(volume.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	volume.position.y = height / 2.0
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_child(volume)
	water.transform = Transform3D(start.basis, start.origin.lerp(end.origin, 0.5))
	_parent.add_child(water)


func _add_box_area(area: Area3D, size: Vector3, center: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = center
	area.add_child(collision)


func add_pillar(section: String, along: float, side: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.45
	mesh.bottom_radius = 0.7
	mesh.height = 2.4
	var shape := CylinderShape3D.new()
	shape.radius = 0.65
	shape.height = 2.4
	_add_obstacle(mesh, shape, spot(section, along, side, 1.2), Color(1.0, 0.45, 0.1))


func add_crate(section: String, along: float, side: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.2, 2.2, 2.2)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	_add_obstacle(mesh, shape, spot(section, along, side, 1.1).rotated_local(Vector3.UP, along * 3.0), Color(0.65, 0.45, 0.25))


func _add_obstacle(mesh: Mesh, shape: Shape3D, at: Transform3D, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = KartController.LAYER_WALLS
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(visual(mesh, color))
	body.transform = at
	_parent.add_child(body)


func add_ramp(section: String, along: float, side: float, width: float, length: float, height: float) -> void:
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
	body.add_child(visual(mesh, Color(0.2, 0.65, 0.95)))
	body.transform = spot(section, along, side, height / 2.0).rotated_local(Vector3.UP, PI / 2.0)
	_parent.add_child(body)


func add_offroad_patch(section: String, along: float, side: float, width: float, length: float) -> void:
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
	body.add_child(visual(mesh, Color(0.55, 0.42, 0.25)))
	body.transform = spot(section, along, side)
	_parent.add_child(body)


func add_arch(at: Transform3D) -> void:
	for part: Array in [[Vector3(0.6, 7, 0.6), Vector3(-7.8, 3.5, 0)], [Vector3(0.6, 7, 0.6), Vector3(7.8, 3.5, 0)], [Vector3(16.2, 1.4, 0.6), Vector3(0, 7, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var instance := visual(mesh, Color(0.95, 0.3, 0.25))
		instance.transform = at.translated_local(part[1])
		_parent.add_child(instance)


func add_ground(center: Vector3, size: Vector2) -> void:
	var body := TrackSurface.new()
	body.surface_name = "offroad"
	body.speed_factor = 0.5
	body.grip_factor = 0.45
	body.collision_layer = KartController.LAYER_TRACK
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, 2, size.y)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(visual(mesh, _builder.offroad_color.darkened(0.15)))
	body.position = center + Vector3.DOWN * 1.35
	_parent.add_child(body)


## Rangée de boîtes à objets en travers de la piste.
func add_item_row(section: String, along: float, count: int = 5, spacing: float = 3.2) -> void:
	for i: int in count:
		var box := ItemBox.new()
		box.transform = spot(section, along, (i - (count - 1) / 2.0) * spacing)
		_parent.add_child(box)


static func visual(mesh: Mesh, color: Color, emission: float = 0.0) -> MeshInstance3D:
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
