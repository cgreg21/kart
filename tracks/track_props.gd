class_name TrackProps
extends RefCounted
## Pose des accessoires sur un tracé : plaques, tremplins, obstacles, eau, portiques, terrain.

## Couleurs d'un panneau : bas, haut, chevrons.
const BLUE: Array[Color] = [Color(0.02, 0.1, 0.55), Color(0.1, 0.75, 1.0), Color(0.95, 1.0, 1.0)]
const CYAN: Array[Color] = [Color(0.0, 0.25, 0.5), Color(0.1, 0.95, 0.9), Color(0.3, 0.55, 1.0)]
const ORANGE: Array[Color] = [Color(0.75, 0.06, 0.02), Color(1.0, 0.62, 0.05), Color(1.0, 0.95, 0.6)]
const FORK: Array[Color] = [Color(0.1, 0.12, 0.2), Color(0.2, 0.22, 0.34), Color(1.0, 0.82, 0.2)]
## Longueur d'un panneau, en échantillons.
const PANEL := 3

var _parent: Node3D
var _builder: RibbonBuilder
## Rangées de boîtes déjà posées.
var _item_rows: int = 0


func _init(parent: Node3D, builder: RibbonBuilder) -> void:
	_parent = parent
	_builder = builder


## Repère local d'un point de section : `along` de 0 à 1, `side` en mètres.
func spot(section: String, along: float, side: float, height: float = 0.0) -> Transform3D:
	return _builder.at(section, along).translated_local(Vector3(side, height, 0))


func add_boost_pad(section: String, along: float, side: float, spec: BoostSpec) -> void:
	var pad := BoostPad.new()
	pad.boost = spec
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 5.0)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = 0.8
	pad.add_child(collision)
	pad.add_child(_arrows(4.0, Vector3(0, 0.05, 2.5), Vector3(0, 0.05, -2.5), Color(1.0, 0.66, 0.08)))
	var frame := PartMesh.new()
	frame.finish = PartMesh.Finish.METAL
	for x: float in [-2.05, 2.05]:
		frame.loft([[-2.6, 0.02, 0.1, 0.06], [2.6, 0.02, 0.1, 0.06]], KartBody.METAL, Vector3(x, 0, 0), Vector3.ZERO, 3.0, 8, 1)
	pad.add_child(_solid(frame))
	pad.transform = spot(section, along, side)
	_parent.add_child(pad)


## Panneau lumineux en travers de la route, au bout d'une section : tremplin ou envol. Visuel seulement.
func add_panel(section: String, colors: Array[Color]) -> void:
	_panel(_builder.ribbon_of(section), _builder.segment_named(section).last - PANEL, colors)


## Panneau à chaque entrée de zone antigravité.
func add_antigravity_panels() -> void:
	for ribbon: RibbonBuilder in _builder.ribbons():
		for i: int in ribbon.segments.size():
			if ribbon.segments[i].style.antigravity and (i == 0 or not ribbon.segments[i - 1].style.antigravity) and (i > 0 or ribbon != _builder):
				_panel(ribbon, ribbon.segments[i].first + (0 if i > 0 else 12), CYAN)


## Flèches au sol et double panneau à chaque embranchement, dans le coin entre les deux routes.
## `scenery`, `signs` : panneaux propres au circuit, [route de gauche, de droite].
func add_fork_signs(scenery: Scenery = null, signs: Array[Mesh] = []) -> void:
	for fork: RibbonBuilder.Cut in _builder.forks:
		var path := fork.path
		var half := path.segments[0].style.width / 2.0
		if not path.segments[0].style.antigravity:
			_panel(path, 7, FORK)
		for i: int in path.samples.size():
			var corner := path.samples[i] * Vector3(-fork.side * (half + 0.5), 0, 0)
			if _builder.covers(corner, 0.8):
				continue
			var ahead := -_builder.samples[fork.first].basis.z
			var stand := Transform3D(Basis.looking_at(-ahead), path.samples[i] * Vector3(-fork.side * (half + 0.9), 0, 0) + ahead * 1.5)
			if signs:
				if scenery.blocks(signs[int(fork.side > 0.0)], stand.scaled_local(Vector3(1.3, 1, 1))):
					continue # Plus loin, là où le coin est assez large pour lui.
				scenery.single(signs[int(fork.side > 0.0)], stand)
				break
			var instance := MeshInstance3D.new()
			instance.mesh = SceneryModels.fork_sign(fork.side)
			instance.material_override = PartMesh.material()
			instance.transform = stand
			_parent.add_child(instance)
			break


func _panel(ribbon: RibbonBuilder, first: int, colors: Array[Color]) -> void:
	var half := ribbon.segments[0].style.width / 2.0
	for segment: RibbonBuilder.Segment in ribbon.segments:
		if first >= segment.first and first <= segment.last:
			half = segment.style.width / 2.0 - 0.1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in PANEL + 1:
		var sample := ribbon.samples[first + i]
		for side: float in [-1.0, 1.0]:
			tool.set_normal(sample.basis.y)
			tool.set_uv(Vector2(side * half, i * RibbonBuilder.STEP))
			tool.add_vertex(sample * Vector3(side * half, 0.05, 0))
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/panel.gdshader")
	material.set_shader_parameter("half_width", half)
	material.set_shader_parameter("depth", PANEL * RibbonBuilder.STEP)
	for i: int in 3:
		material.set_shader_parameter(["low_color", "high_color", "mark_color"][i], colors[i])
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)


func add_glide_gate(section: String, along: float) -> void:
	var gate := GlidePad.new()
	_add_box_area(gate, Vector3(14, 5, 3), Vector3(0, 2, 0))
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	var blue := Color(0.12, 0.62, 0.95)
	var half := _builder.segment_named(section).style.width / 2.0 + 0.5
	parts.tube([Vector3(-half, -0.4, 0), Vector3(-half * 0.96, 3.4, 0), Vector3(-half * 0.55, 6.6, 0), Vector3(0, 7.6, 0), Vector3(half * 0.55, 6.6, 0),
			Vector3(half * 0.96, 3.4, 0), Vector3(half, -0.4, 0)] as Array[Vector3], 0.34, blue, 10, 5)
	for side: float in [-1.0, 1.0]: # Paire d'ailes au sommet.
		for feather: int in 3:
			parts.loft([[0.0, 0.0, 0.1, 0.34], [1.6, 0.5, 0.09, 0.4], [3.4 - feather * 0.6, 1.5, 0.05, 0.1]], Color.WHITE if feather != 1 else blue.lightened(0.45),
					Vector3(side * 0.5, 8.2 - feather * 0.45, 0), Vector3(0, side * PI / 2.0, 0), 2.4, 8)
	parts.sphere(0.62, 1.24, Vector3(0, 7.9, 0), Color(1.0, 0.8, 0.2), 14)
	gate.add_child(_solid(parts))
	gate.transform = spot(section, along, 0.0)
	_parent.add_child(gate)


## Noie la partie enterrée d'une section creusée par RibbonBuilder.dig().
func flood(trench: Rect2) -> void:
	const DEPTH := 20.0
	var water := WaterZone.new()
	_add_box_area(water, Vector3(trench.size.x, DEPTH, trench.size.y), Vector3.ZERO)
	water.position = Vector3(trench.get_center().x, Landmarks.WATER - DEPTH / 2.0, trench.get_center().y)
	_parent.add_child(water)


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
	var shape := CylinderShape3D.new()
	shape.radius = 0.65
	shape.height = 2.4
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	for i: int in 4: # Cône à bandes.
		var low := 0.7 - i * 0.1
		parts.cylinder(low, low - 0.1, 0.55, Vector3(0, -0.9 + i * 0.55, 0), Color(1.0, 0.45, 0.1) if i % 2 == 0 else Color.WHITE, Vector3.ZERO, 14)
	parts.sphere(0.32, 0.3, Vector3(0, 1.02, 0), Color(1.0, 0.45, 0.1), 12)
	parts.cylinder(0.95, 0.85, 0.14, Vector3(0, -1.14, 0), KartBody.DARK, Vector3.ZERO, 14)
	_add_obstacle(_solid(parts), shape, spot(section, along, side, 1.2))


func add_crate(section: String, along: float, side: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.2, 2.2, 2.2)
	var parts := PartMesh.new().box(Vector3.ONE * 2.06, Vector3.ZERO, SceneryModels.WOOD.darkened(0.15))
	for axis: int in 3:
		for u: float in [-1.0, 1.0]:
			for v: float in [-1.0, 1.0]:
				var size := Vector3.ONE * 0.28
				size[axis] = 2.2
				var at := Vector3.ZERO
				at[(axis + 1) % 3] = u * 0.96
				at[(axis + 2) % 3] = v * 0.96
				parts.box(size, at, SceneryModels.PLANK)
	for turn: int in 4: # Écharpes en diagonale.
		var yaw := turn * PI / 2.0
		parts.box(Vector3(0.24, 2.6, 0.06), Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.05), SceneryModels.PLANK, Vector3(0, yaw, PI / 4.0))
	_add_obstacle(_solid(parts), shape, spot(section, along, side, 1.1).rotated_local(Vector3.UP, along * 3.0))


func _add_obstacle(model: Node3D, shape: Shape3D, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = KartController.LAYER_WALLS
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(model)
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
	# Le prisme avance vers +X : flancs unis, dessus à flèches, bordures rayées.
	body.add_child(visual(mesh, Color(0.12, 0.42, 0.78)))
	var low := Vector3(-length / 2.0, -height / 2.0 + 0.03, 0)
	var high := Vector3(length / 2.0, height / 2.0 + 0.03, 0)
	body.add_child(_arrows(width, low, high, Color(0.35, 0.85, 1.0)))
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	var pitch := atan2(height, length)
	for i: int in 8:
		for edge: float in [-1.0, 1.0]:
			parts.box(Vector3(Vector2(length, height).length() / 8.0, 0.2, 0.22), low.lerp(high, (i + 0.5) / 8.0) + Vector3(0, 0, edge * (width / 2.0 + 0.05)),
					Color.WHITE if i % 2 == 0 else Color(1.0, 0.45, 0.15), Vector3(0, 0, pitch))
	body.add_child(_solid(parts))
	body.transform = spot(section, along, side, height / 2.0).rotated_local(Vector3.UP, PI / 2.0)
	_parent.add_child(body)


func add_offroad_patch(section: String, along: float, side: float, width: float, length: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.06, length)
	var body := TrackSurface.new()
	body.surface_name = "offroad"
	body.dust = _builder.dust_color()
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


## Portique de départ, de part et d'autre de la chaussée.
func add_arch(at: Transform3D) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = SceneryModels.gantry(_builder.segments[0].style.width / 2.0 + 1.6, _builder.barrier_color)
	instance.material_override = PartMesh.material()
	instance.transform = at
	_parent.add_child(instance)


## `visible` : faux quand Scenery.island() dessine le terrain.
func add_ground(center: Vector3, size: Vector2, visible: bool = true) -> void:
	var body := TrackSurface.new()
	body.surface_name = "offroad"
	body.dust = _builder.dust_color()
	body.blades = _builder.blades_color()
	body.speed_factor = 0.5
	body.grip_factor = 0.45
	body.collision_layer = KartController.LAYER_TRACK
	var material := _builder.ground_material(_builder.offroad_color)
	for piece: Rect2 in _builder.carve(Rect2(Vector2(center.x, center.z) - size / 2.0, size)):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(piece.size.x, 2, piece.size.y)
		var at := Vector3(piece.get_center().x, center.y + RibbonBuilder.GROUND - 1.0, piece.get_center().y)
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = at
		body.add_child(collision)
		if visible:
			var ground := MeshInstance3D.new()
			ground.mesh = mesh
			ground.material_override = material
			ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ground.position = at
			body.add_child(ground)
	_parent.add_child(body)


## Rangée de boîtes à objets en travers de la piste. L'une est double : à gauche, à droite, puis au milieu, d'une rangée à l'autre.
func add_item_row(section: String, along: float, count: int = 5, spacing: float = 3.2) -> void:
	var double: int = [0, count - 1, count / 2][_item_rows % 3]
	_item_rows += 1
	for i: int in count:
		var box := ItemBox.new()
		box.double = i == double
		box.transform = spot(section, along, (i - (count - 1) / 2.0) * spacing)
		_parent.add_child(box)


## Bande fléchée de `width` mètres, d'un point à l'autre de l'axe.
func _arrows(width: float, from: Vector3, to: Vector3, color: Color) -> MeshInstance3D:
	var ahead := from.direction_to(to)
	var right := ahead.cross(Vector3.UP).normalized() * width / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]:
		tool.set_normal(right.normalized().cross(ahead))
		tool.set_uv(Vector2(corner.x, corner.y * from.distance_to(to)))
		tool.add_vertex(from.lerp(to, corner.y) + right * corner.x)
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/arrows.gdshader")
	material.set_shader_parameter("arrow_color", color)
	material.set_shader_parameter("base_color", color.darkened(0.8))
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _solid(parts: PartMesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = parts.commit()
	instance.material_override = PartMesh.material(true)
	return instance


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
