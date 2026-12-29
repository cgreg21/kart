class_name Cerisiers
## Port aux cerisiers : halle aux poissons, pont rouge bombé, phare de pierre, allée en fleurs et vrille des pétales.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.7
	look.dashes = false
	look.kerb_width = 1.0
	look.kerb_light = Color(0.97, 0.9, 0.78)
	look.barrier = TrackLook.Barrier.WAVES
	look.barrier_height = 1.1
	look.barrier_base = CerisiersModels.NAVY
	look.barrier_accent = Color(0.16, 0.22, 0.46)
	look.barrier_light = Color(0.96, 0.9, 0.78)
	look.sky_top = Color(0.36, 0.45, 0.8)
	look.sky_horizon = Color(1.0, 0.74, 0.56)
	look.sky_ground = Color(0.4, 0.36, 0.4)
	look.cloud_color = Color(1.0, 0.8, 0.7)
	look.cloud_shadow = Color(0.7, 0.55, 0.72)
	look.cloud_edge = 0.51
	look.sun_place = Vector2(8.0, -24.0)
	look.sun_size = 4.2
	look.sun_halo = 0.55
	look.sun_spread = 28.0
	look.light_from = Vector2(29.0, -24.0)
	look.light_color = Color(1.0, 0.82, 0.62)
	look.light_energy = 1.6
	look.ambient_color = Color(0.76, 0.66, 0.84)
	look.ambient_energy = 0.7
	look.fog_color = Color(0.98, 0.74, 0.62)
	look.fog_density = 0.00065
	look.lamps = 0.85
	look.weather = TrackLook.Weather.PETALS
	look.weather_color = Color(1.0, 0.66, 0.77)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.27, 0.25, 0.3), 3.0)
	var track := c.track
	track.offroad_color = Color(0.36, 0.46, 0.2)
	track.patch_color = Color(0.5, 0.5, 0.26)
	track.barrier_color = CerisiersModels.RED
	track.straight("Départ", c.road, 239.6)
	track.turn("Virage de la halle", c.road, 65.0, 48.4)
	track.straight("Marché aux poissons", c.road, 154.6)
	track.turn("Virage des lanternes", c.road, -185.0, 55.1)
	track.straight("Pont rouge", c.elevated, 90.0, 9.0)
	track.turn("Virage du phare", c.elevated, -70.0, 49.1)
	track.straight("Digue", c.elevated, 87.2)
	track.platforms("Marches du port", c.elevated, 3, 24.0, 5.0, 3.0)
	track.straight("Parvis", c.road, 19.8)
	track.turn("Esse du jardin", c.road, -60.0, 36.0)
	track.straight("Grande vague, montée", c.antigrav, 55.0, 9.0, 72.0)
	track.straight("Grande vague, descente", c.antigrav, 55.0, -9.0)
	track.straight("Allée des cerisiers", c.road, 24.3)
	track.straight("Montée du temple", c.elevated, 46.6, 6.0)
	track.turn("Pagode", c.elevated, 345.0, 39.0, 0.0, 13.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 22.0)
	track.straight("Réception", c.road, 152.6)
	track.turn("Virage des barques", c.road, 155.0, 36.8, 8.0)
	track.straight("Quai", c.road, 377.1)
	track.turn("Dernier virage", c.road, 110.0, 73.2)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(-310.0, -434.0, 134.0, 71.0), Rect2(20.0, -200.0, 92.0, 190.0)]
	track.add_fork("Toits du port", ["Quai", 0.04, -1.0], ["Quai", 0.72, -1.0], [["Quai", 0.29, -24.0, 7.0], ["Quai", 0.47, -24.0, 7.0]], c.side, [[110.0, 2.5, 12.0]])
	track.add_fork("Vieux pont", ["Marché aux poissons", 0.15, 1.0], ["Pont rouge", 0.98, -1.0], [["Marché aux poissons", 0.85, 23.0, 7.0], ["Virage des lanternes", 0.35, 0.0, 9.0], ["Virage des lanternes", 0.8, -22.0, 9.0]], c.side)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Départ", 0.72, 3.5], ["Marché aux poissons", 0.6, -3.5], ["Pont rouge", 0.1, 0.0], ["Allée des cerisiers", 0.5, 3.5], ["Réception", 0.7, 0.0]],
			[["Départ", 0.42], ["Marché aux poissons", 0.25], ["Digue", 0.5], ["Allée des cerisiers", 0.8], ["Réception", 0.4]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := CerisiersModels
	scenery.island(75.0, Color(0.72, 0.62, 0.5), Color(0.08, 0.36, 0.55), Color(0.3, 0.66, 0.68))
	Landmarks.new(parent, track, scenery).water(Color(0.1, 0.46, 0.58))
	scenery.supports([], m.pier(m.RED, 9.0))
	scenery.fascia(m.RED, 1.0, PartMesh.Finish.PAINT)
	scenery.truss("Pont rouge", 2.5, m.RED, 4.5, 0.42)
	scenery.truss("Montée du temple", 2.5, m.RED, 4.5, 0.42)
	scenery.posts(m.post(m.RED, m.GOLD, 1.45, 0.5, PartMesh.Finish.PAINT), 2)
	for place: Array in [["Départ", 0.55], ["Départ", 0.93], ["Allée des cerisiers", 0.15], ["Esse du jardin", 0.95], ["Marché aux poissons", 0.95], ["Réception", 0.6]]:
		scenery.gate(place[0], place[1], m.torii)

	# Grandes pièces : la pagode que la route enlace, la vague d'estampe, les lanternes géantes du quai.
	scenery.set_piece(m.pagoda(), Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 1.5), scenery.heart("Pagode")), 22.0)
	scenery.set_piece(m.great_wave(), track.at("Grande vague, montée", 0.0).translated_local(Vector3(-34, 0, -55)).rotated_local(Vector3.UP, -PI / 2.0), 30.0)
	for i: int in 3:
		var beam := scenery.gate("Quai", 0.78 + 0.07 * i, m.torii)
		scenery.hazard(m.swinging_lantern(), "Quai", beam, 0.0, TrackHazard.Motion.SWING, 3.4, 48.0, [AABB(Vector3(-1.7, -9.7, -1.7), Vector3(3.4, 3.6, 3.4))], i * 0.33, 10.3)

	var market := m.market()
	scenery.along(market, "Marché aux poissons", 22.5, [0.12, 0.38, 0.64, 0.9])
	scenery.along(market, "Départ", -22.5, [0.3, 0.6])
	scenery.along(market, "Quai", 22.5, [0.5])
	scenery.landform(m.pagoda(), Vector2(205, -345), 1.25, 24.0)
	scenery.landform(m.pagoda(), Vector2(-120, -170), 0.95, 18.0)
	scenery.landform(m.lighthouse(), Vector2(-128, -540), 1.5, 22.0)
	scenery.landform(m.lighthouse(), Vector2(66, 40), 1.0, 16.0)
	var boats: Array[Mesh] = [m.fishing_boat(), m.fishing_boat(Color(0.3, 0.45, 0.62)), m.fishing_boat(Color(0.85, 0.7, 0.45))]
	for i: int in 9:
		var spot: Vector2 = [Vector2(40, -170), Vector2(62, -130), Vector2(36, -95), Vector2(70, -70), Vector2(42, -40), Vector2(94, -30), Vector2(-285, -410), Vector2(-265, -385), Vector2(-222, -378)][i]
		scenery.hover(boats[i % 3], Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(spot.x, -1.9, spot.y)), 0.25, 3.6 + 0.3 * i)
	scenery.around(boats[0], 10, 95.0, 0.0, Vector2(1.0, 1.6), -1.8)

	var small := m.house()
	var tall := m.house(2, 11.0)
	for place: Array in [["Départ", 20.0], ["Virage des lanternes", -20.0], ["Digue", -20.0], ["Allée des cerisiers", -21.0], ["Réception", -20.5], ["Ligne d'arrivée", -20.5], ["Marché aux poissons", -20.5]]:
		scenery.line(small, place[0], place[1], 34.0)
		scenery.line(tall, place[0], place[1] * 1.07, 34.0, 0.24, 1.0)
	scenery.along(SceneryModels.grandstand(m.RED), "Ligne d'arrivée", 21.0, [0.35, 0.8])
	for place: Array in [["Départ", 13.8], ["Marché aux poissons", -13.8], ["Allée des cerisiers", 13.8], ["Réception", 13.8], ["Digue", 13.8], ["Virage du phare", -13.8]]:
		scenery.line(m.lantern_post(), place[0], place[1], 21.0)
	scenery.turn_signs("Virage de la halle", -1.0)
	scenery.turn_signs("Virage des barques", 1.0)

	var pink := m.bloom_tree(m.PINK)
	var pale := m.bloom_tree(Color(1.0, 0.8, 0.86))
	scenery.line(pink, "Allée des cerisiers", 17.0, 11.0)
	scenery.line(pale, "Allée des cerisiers", -16.4, 11.0)
	scenery.border(pink, 17.0, 16.8, 25.0)
	scenery.border(pale, 27.0, 16.8, 30.0)
	scenery.groves(pink, 22, 6, 20.0, 21.0, 40.0)
	scenery.groves(SceneryModels.pine(), 16, 6, 20.0, 21.0, 40.0)
	scenery.border(m.stone_lantern(), 23.0, 13.8, 16.0, 200.0)
	scenery.border(m.garden(), 8.0, 13.9, 17.5, 150.0)
	scenery.border(SceneryModels.flowers(m.PINK), 9.0, 13.6, 18.0, 130.0)
	scenery.around(m.village_hill(), 8, 260.0, -2.0, Vector2(1.6, 3.0))
	scenery.around(SceneryModels.mountain(Color(0.5, 0.45, 0.66), Color(0.96, 0.84, 0.86)), 5, 900.0, -4.0, Vector2(1.6, 2.6))
