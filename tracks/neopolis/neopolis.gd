class_name Neopolis
## Néopolis : ville de nuit. Boulevard aux pylônes électriques, échangeur en spirale, viaduc, vrille dans un tube de verre
## au-dessus de la ligne de départ, puis vol plané vers la grande place.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.6
	look.wetness = 0.6
	look.edge_glow = Color(0.05, 0.85, 1.0)
	look.kerb_width = 0.95
	look.kerb_light = Color(1.0, 0.85, 0.75)
	look.barrier = TrackLook.Barrier.LIGHT_PANELS
	look.barrier_height = 0.95
	look.barrier_base = Color(0.34, 0.3, 0.42)
	look.barrier_light = NeopolisModels.AMBER
	look.paved_ground = true
	look.sky_top = Color(0.03, 0.02, 0.16)
	look.sky_horizon = Color(0.34, 0.1, 0.56)
	look.sky_ground = Color(0.1, 0.05, 0.18)
	look.cloud_color = Color(0.2, 0.1, 0.38)
	look.cloud_shadow = Color(0.1, 0.05, 0.24)
	look.cloud_edge = 0.54
	look.sun_halo = 0.0
	look.sun_size = 0.01
	look.stars = 0.8
	look.light_from = Vector2(52.0, 40.0)
	look.light_color = Color(0.68, 0.6, 1.0)
	look.light_energy = 0.75
	look.ambient_color = Color(0.56, 0.42, 0.95)
	look.ambient_energy = 0.8
	look.fog_color = Color(0.3, 0.12, 0.55)
	look.fog_density = 0.0013
	look.fog_sky = 0.1
	look.lamps = 1.15
	look.window_warm = Color(1.0, 0.55, 0.22)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.2, 0.19, 0.25), 2.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.21, 0.18, 0.3)
	track.patch_color = Color(0.25, 0.2, 0.36)
	track.barrier_color = Color(0.5, 0.15, 0.95)
	track.straight("Départ", c.road, 120.0)
	track.turn("Virage des pylônes", c.road, 105.0, 44.0)
	track.straight("Boulevard", c.road, 72.0)
	track.turn("Échangeur", c.elevated, -440.0, 34.0, 0.0, 17.0)
	track.straight("Viaduc", c.elevated, 60.0)
	track.turn("Courbe du métro", c.elevated, 90.0, 40.0)
	track.straight("Tube, entrée", c.elevated, 20.0)
	track.straight("Tube", c.antigrav, 115.0, 0.0, 360.0)
	track.straight("Tube, sortie", c.elevated, 15.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 20.0)
	track.straight("Réception", c.road, 152.0)
	track.turn("Grande place", c.road, 90.0, 60.0)
	track.straight("Avenue", c.road, 288.0)
	track.turn("Virage du port spatial", c.road, 90.0, 82.5)
	track.straight("Ligne basse", c.road, 358.4)
	track.turn("Dernier virage", c.road, 65.0, 74.7)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.add_fork("Voie aérienne", ["Avenue", 0.08, -1.0], ["Ligne basse", 0.55, 1.0], [["Avenue", 0.45, -24.0, 8.0], ["Virage du port spatial", 0.4, 0.0, 10.0], ["Ligne basse", 0.22, 24.0, 9.0]], c.side, [[126.0, 2.0, 12.0]])
	track.add_fork("Façade", ["Départ", 0.12, -1.0], ["Boulevard", 0.8, -1.0], [["Départ", 0.72, -21.0, 6.0, 65.0], ["Virage des pylônes", 0.55, -21.0, 7.0, 65.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Façade", 0.35, 0.0], ["Façade", 0.7, 0.0], ["Départ", 0.72, -4.0], ["Boulevard", 0.5, 3.5], ["Viaduc", 0.4, 0.0], ["Ligne basse", 0.55, -3.5]],
			[["Départ", 0.42], ["Viaduc", 0.75], ["Réception", 0.8], ["Ligne basse", 0.25]], with_items)
	_decorate(Scenery.new(parent, track), track)
	return track


static func _decorate(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := NeopolisModels
	scenery.meadow()
	scenery.supports([], m.pier(m.STEEL, 9.0))
	scenery.fascia(m.STEEL, 1.1, PartMesh.Finish.PAINT)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://tracks/tube.gdshader")
	_add_halls(scenery, track, glass)
	# Tube de la vrille : la route tourne à l'intérieur.
	var round_tube: PackedVector2Array = []
	for i: int in 21:
		round_tube.append(Vector2(0, 2.4) + Vector2.from_angle(TAU * i / 20.0) * 9.6)
	scenery.sweep("Tube", round_tube, glass)
	scenery.hoops(m.ring(9.6), "Tube", 0.0 + 14.0)
	# Ligne de transport au-dessus de la ville, et monorail.
	scenery.glass_line([Vector3(-150, 34, -190), Vector3(-30, 30, -170), Vector3(90, 32, -60), Vector3(80, 36, 60), Vector3(-60, 32, 90), Vector3(-190, 34, 10)] as Array[Vector3], 3.6, glass, m.ring(3.7))
	var line: Array[Vector3] = [Vector3(-230, 19, -70), Vector3(-120, 19, -30), Vector3(40, 19, -40), Vector3(130, 19, 10), Vector3(120, 19, 90), Vector3(-20, 19, 95), Vector3(-150, 19, 70), Vector3(-250, 19, 30)]
	scenery.railway(line, m.rail, m.rail_pier())
	scenery.travel(m.train(), line, 26.0, 4, 11.6)
	for place: Array in [["Départ", 0.55], ["Boulevard", 0.75], ["Réception", 0.55], ["Avenue", 0.5], ["Ligne basse", 0.8]]:
		scenery.gate(place[0], place[1], m.light_gate)

	# Grandes pièces : la flèche au cœur de l'échangeur, la baleine holographique qui tourne autour, les navettes qui coupent l'avenue.
	var core := scenery.heart("Échangeur")
	scenery.set_piece(m.spire(), Transform3D(Basis.IDENTITY, core), 20.0)
	var swim: Array[Vector3] = []
	for i: int in 8:
		swim.append(core + Vector3(cos(TAU * i / 8.0) * 62.0, 47.0 + 6.0 * sin(TAU * i / 4.0), sin(TAU * i / 8.0) * 62.0))
	scenery.travel(m.whale(), swim, 34.0)
	for place: Array in [["Avenue", 0.64, 0.0], ["Ligne basse", 0.86, 0.5]]:
		scenery.single(m.shuttle_track(20.0), track.at(place[0], place[1]))
		scenery.hazard(m.shuttle(), place[0], place[1], 0.0, TrackHazard.Motion.PASS, 7.0, 34.0, [AABB(Vector3(-4.4, 0, -1.7), Vector3(8.8, 3.2, 3.4))], place[2])

	scenery.line(m.pylon(), "Départ", -19.0, 34.0, 0.05, 0.95)
	scenery.line(m.pylon(), "Boulevard", 19.0, 34.0)
	scenery.line(m.pylon(), "Réception", 19.0, 38.0, 0.2, 1.0)
	scenery.line(m.pylon(), "Ligne basse", 19.0, 38.0)
	scenery.along(m.sign_board(Color(0.1, 0.6, 1.0), Color(0.7, 1.0, 1.0)), "Départ", 17.5, [0.2, 0.7])
	scenery.along(m.sign_board(Color(1.0, 0.2, 0.8), Color(1.0, 0.85, 1.0)), "Réception", -17.5, [0.3, 0.75])
	scenery.along(m.sign_board(Color(1.0, 0.5, 0.05), Color(1.0, 0.95, 0.6)), "Avenue", 17.5, [0.3, 0.7])
	scenery.along(m.sign_board(Color(0.1, 0.6, 1.0), Color(0.7, 1.0, 1.0)), "Ligne basse", -17.5, [0.2, 0.55, 0.9])
	scenery.along(SceneryModels.grandstand(Color(0.4, 0.15, 0.75)), "Départ", 20.0, [0.34, 0.48])
	scenery.turn_signs("Virage des pylônes", 1.0)
	scenery.turn_signs("Grande place", -1.0)
	scenery.turn_signs("Virage du port spatial", -1.0)
	scenery.turn_signs("Dernier virage", -1.0)

	scenery.landform(m.spire(), Vector2(95, -190), 0.7, 20.0)
	scenery.landform(m.saucer(), Vector2(95, 55), 0.8, 14.0)
	scenery.landform(m.saucer(), Vector2(-360, -190), 1.1, 16.0)
	var towers: Array[Mesh] = [m.tower(m.DARK, m.CYAN, 17.0, 46.0), m.tower(m.STEEL.darkened(0.3), m.VIOLET, 21.0, 34.0, 1), m.tower(m.DARK, m.PINK, 15.0, 64.0, 3),
			m.tower(m.STEEL.darkened(0.2), m.AMBER, 19.0, 28.0)]
	scenery.scatter(towers, 34.0, 33.0, 130.0, Vector2(0.75, 1.15), 0.0, true)
	scenery.around(m.tower(m.DARK, m.CYAN, 34.0, 120.0, 3), 26, 190.0, 0.0, Vector2(0.7, 1.5))
	scenery.around(m.tower(m.DARK, m.PINK, 40.0, 90.0, 2), 26, 260.0, 0.0, Vector2(0.8, 1.7))
	scenery.border(SceneryModels.bush(Color(0.16, 0.3, 0.22), Color(0.4, 0.9, 1.0)), 11.0, 14.0, 17.0, 180.0)
	scenery.border(SceneryModels.rock(Color(0.36, 0.3, 0.46)), 21.0, 14.6, 19.0, 200.0)
	scenery.border(m.spikes(Color(0.5, 0.2, 0.95), PartMesh.Finish.ICE, 2.6, 5), 26.0, 14.4, 18.0, 220.0)


## Gare magnétique sous verrière, galerie marchande au pied d'une tour, tube de maintenance sur la voie aérienne.
static func _add_halls(scenery: Scenery, track: RibbonBuilder, glass: Material) -> void:
	var m := NeopolisModels
	var station := Interiors.Room.new("Avenue", 0.7, 0.95)
	station.aisle = 7.0
	station.bay = 12.0
	station.wall_height = 7.0
	station.rise = 12.0
	station.roof = Interiors.Roof.BARREL
	station.open_ends = true
	station.glass = glass
	station.wall = m.STEEL
	station.wall_finish = PartMesh.Finish.PAINT
	station.floor = m.STEEL.lightened(0.1)
	station.trim = m.STEEL.lightened(0.1)
	station.trim_finish = PartMesh.Finish.PAINT
	station.light = Color(1.0, 0.75, 0.4)
	station.energy = 3.0
	Interiors.measure(scenery, station)
	station.frame = m.station_rib(station)
	station.stock = [m.platform_train(), m.platform_furniture()]
	Interiors.build(scenery, track, station)
	# La rame suspendue entre par un bout de la gare et sort par l'autre, puis revient par les toits.
	var loop: Array[Vector3] = []
	for stop: Vector3 in [Vector3(0.62, 0, 13), Vector3(0.7, 0, 13), Vector3(0.78, 0, 13), Vector3(0.86, 0, 13), Vector3(0.94, 0, 13), Vector3(0.99, 24, 16), Vector3(0.9, 58, 21), Vector3(0.75, 64, 22), Vector3(0.6, 34, 18)]:
		loop.append(track.at("Avenue", stop.x) * Vector3(stop.y, stop.z, 0))
	scenery.railway(loop, m.rail, m.rail_pier())
	scenery.travel(m.train(), loop, 14.0, 3, 11.6)

	var arcade := Interiors.Room.new("Ligne basse", 0.62, 0.8)
	arcade.aisle = 5.5
	arcade.wall_height = 9.0
	arcade.rise = 1.6
	arcade.roof = Interiors.Roof.FLAT
	arcade.window = Vector2.ZERO
	arcade.wall = m.DARK.lightened(0.06)
	arcade.wall_finish = PartMesh.Finish.PAINT
	arcade.ceiling = m.DARK.lightened(0.1)
	arcade.cover = m.DARK
	arcade.floor = Color(0.42, 0.36, 0.56)
	arcade.floor_finish = PartMesh.Finish.PAINT
	arcade.trim = m.PINK
	arcade.trim_finish = PartMesh.Finish.LAMP
	arcade.square = true
	arcade.door = 8.4
	arcade.light = Color(0.85, 0.6, 1.0)
	arcade.energy = 3.5
	Interiors.measure(scenery, arcade)
	arcade.frame = m.arcade_frame(arcade, m.CYAN)
	arcade.stock = [m.shop(m.PINK, 0), m.shop(m.CYAN, 1), m.arcade_machines(), m.shop(m.AMBER, 2)]
	Interiors.build(scenery, track, arcade)
	var roof := Interiors.upright(track.at("Ligne basse", 0.71)).translated_local(Vector3(0, arcade.top() + 0.6, 0))
	scenery.single(m.tower(m.DARK, m.PINK, arcade.half * 1.9, 46.0, 3), roof)

	var conduit := Interiors.Room.new("Voie aérienne, suite 1", 0.08, 0.34)
	conduit.aisle = 0.5
	conduit.bay = 7.5
	conduit.wall_height = 4.0
	conduit.rise = 3.4
	conduit.roof = Interiors.Roof.CHAMFER
	conduit.floating = true
	conduit.thickness = 0.4
	conduit.window = Vector2(1.7, 3.4)
	conduit.wall = m.STEEL.lightened(0.08)
	conduit.wall_finish = PartMesh.Finish.PAINT
	conduit.ceiling = m.STEEL
	conduit.ceiling_finish = PartMesh.Finish.PAINT
	conduit.cover = m.STEEL
	conduit.cover_finish = PartMesh.Finish.PAINT
	conduit.trim = m.VIOLET
	conduit.trim_finish = PartMesh.Finish.LAMP
	conduit.open_ends = true
	conduit.light = Color(0.75, 0.45, 1.0)
	conduit.energy = 3.0
	Interiors.measure(scenery, conduit)
	conduit.frame = m.conduit_ring(conduit)
	Interiors.build(scenery, track, conduit)
