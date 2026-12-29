class_name Glace
## Palais de glace : lacets jusqu'au château sous l'aurore boréale, vrille du palais, long vol plané et boucle de cristal.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.road = TrackLook.Road.ICE
	look.roughness = 0.4
	look.wetness = 0.3
	look.dashes = false
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.CHEVRONS
	look.barrier_height = 1.2
	look.barrier_base = Color(0.86, 0.84, 0.84)
	look.barrier_accent = GlaceModels.RED
	look.barrier_light = GlaceModels.SNOW
	look.sky_top = Color(0.07, 0.12, 0.38)
	look.sky_horizon = Color(0.36, 0.46, 0.8)
	look.sky_ground = Color(0.45, 0.55, 0.75)
	look.cloud_color = Color(0.52, 0.6, 0.86)
	look.cloud_shadow = Color(0.26, 0.34, 0.62)
	look.cloud_edge = 0.62
	look.sun_size = 0.01
	look.sun_halo = 0.0
	look.stars = 0.8
	look.aurora = 0.9
	look.light_from = Vector2(38.0, 60.0)
	look.light_color = Color(0.86, 0.9, 1.0)
	look.light_energy = 1.15
	look.ambient_color = Color(0.55, 0.66, 0.98)
	look.ambient_energy = 0.62
	look.fog_color = Color(0.5, 0.62, 0.9)
	look.fog_density = 0.0009
	look.lamps = 1.0
	look.weather = TrackLook.Weather.SNOW
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.25, 0.3, 0.4), 4.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.8, 0.87, 0.97)
	track.patch_color = Color(0.7, 0.8, 0.95)
	track.barrier_color = GlaceModels.RED
	track.straight("Départ", c.road, 184.7)
	track.turn("Virage des congères", c.road, 95.0, 48.0)
	track.straight("Arche de glace", c.road, 87.7)
	track.turn("Lacet du bas", c.road, -190.0, 46.6, 10.0)
	track.straight("Première rampe", c.elevated, 89.8, 9.0)
	track.turn("Lacet du haut", c.elevated, 190.0, 47.7, 10.0)
	track.straight("Seconde rampe", c.elevated, 70.6, 9.0)
	track.turn("Cour du château", c.elevated, 105.0, 36.8)
	track.straight("Vrille du palais", c.antigrav, 115.0, 0.0, 360.0)
	track.straight("Envol", c.ramp, 45.0, 1.0)
	track.gap(14.0, 19.0)
	track.straight("Réception", c.road, 161.1)
	track.turn("Virage de l'aurore", c.road, -100.0, 41.6)
	track.straight("Lac gelé", c.road, 112.4)
	track.leap("Saut de la crevasse", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Banquise", c.road, 48.0)
	track.turn("Épingle des sapins", c.road, 160.0, 42.6)
	track.straight("Avant la boucle", c.antigrav, 57.3)
	track.vertical_loop("Boucle de cristal", c.antigrav, 16.0, 20.0)
	track.straight("Après la boucle", c.antigrav, 51.1)
	track.straight("Remparts de neige", c.road, 73.1)
	track.turn("Dernier virage", c.road, 100.0, 75.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(190.0, -135.0, 142.0, 148.0)]
	track.add_fork("Corniche", ["Départ", 0.12, -1.0], ["Arche de glace", 0.97, 1.0], [["Départ", 0.8, -23.0, 8.0], ["Virage des congères", 0.6, 0.0, 10.0]], c.side)
	track.add_fork("Crevasse", ["Réception", 0.45, 1.0], ["Lac gelé", 0.95, 1.0], [["Réception", 0.98, 21.0, 6.0, -62.0], ["Virage de l'aurore", 0.65, 21.0, 6.0, -62.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Crevasse", 0.48, 0.0], ["Crevasse", 0.30, 0.0], ["Crevasse", 0.65, 0.0], ["Départ", 0.72, 3.5], ["Arche de glace", 0.6, -3.5], ["Seconde rampe", 0.5, 0.0], ["Réception", 0.7, 0.0], ["Avant la boucle", 0.3, 0.0], ["Remparts de neige", 0.5, 0.0]],
			[["Départ", 0.42], ["Arche de glace", 0.3], ["Seconde rampe", 0.25], ["Cour du château", 0.6], ["Lac gelé", 0.5]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := GlaceModels
	scenery.meadow()
	Landmarks.new(parent, track, scenery).water(Color(0.35, 0.68, 0.9))
	scenery.supports([], m.pier(m.ROCK, 9.0))
	scenery.fascia(m.ROCK.lightened(0.1), 1.3)
	scenery.posts(m.gate_post(), 2)
	for place: Array in [["Départ", 0.9], ["Arche de glace", 0.45], ["Réception", 0.55], ["Remparts de neige", 0.6], ["Lac gelé", 0.5]]:
		scenery.gate(place[0], place[1], m.ice_arch)
	scenery.landform(m.castle(), Vector2(95, -45), 0.62, 32.0)

	# Grandes pièces : le palais au creux du lacet, ses portails, la grotte bleue et les stalactites du lac.
	scenery.set_piece(m.castle(), Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * 0.72), scenery.heart("Lacet du haut")), 34.0)
	scenery.gate("Première rampe", 0.12, m.palace_gate)
	scenery.gate("Seconde rampe", 0.85, m.palace_gate)
	scenery.cave("Épingle des sapins", m.ICE_BLUE, 11.5, 0.1, 0.9, 1.0, PartMesh.Finish.ICE)
	for i: int in 3:
		scenery.hazard(m.falling_icicle(), "Lac gelé", 0.26 + 0.2 * i, [3.8, -3.8, 0.6][i], TrackHazard.Motion.DROP, 3.8, 14.0, [AABB(Vector3(-1.5, 0, -1.5), Vector3(3.0, 6.0, 3.0))], i * 0.35)

	for place: Array in [["Départ", -22.0], ["Arche de glace", -22.0], ["Réception", 22.0], ["Virage de l'aurore", -22.0], ["Lacet du bas", 22.0], ["Remparts de neige", -22.0]]:
		scenery.line(m.icicle_cliff(), place[0], place[1], 29.0, 0.05, 0.95)
	scenery.along(m.chalet(), "Départ", 21.0, [0.35, 0.65])
	scenery.along(m.chalet(), "Arche de glace", 21.0, [0.2, 0.8])
	scenery.along(m.chalet(), "Ligne d'arrivée", -21.0, [0.3, 0.8])
	scenery.along(SceneryModels.grandstand(m.RED), "Départ", 21.0, [0.12])
	for place: Array in [["Départ", 15.2], ["Départ", -15.2], ["Arche de glace", 15.2], ["Réception", -15.2], ["Lac gelé", 15.2], ["Remparts de neige", 15.2], ["Virage des congères", 15.2]]:
		scenery.line(m.pennon(), place[0], place[1], 27.0)
	for place: Array in [["Arche de glace", -15.2], ["Réception", 15.2], ["Lac gelé", -15.2]]:
		scenery.line(m.flake_banner(), place[0], place[1], 27.0)
	scenery.turn_signs("Virage des congères", 1.0)
	scenery.turn_signs("Virage de l'aurore", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)

	var big := m.spikes(m.ICE_BLUE, PartMesh.Finish.ICE, 13.0, 7)
	var small := m.spikes(m.PALE, PartMesh.Finish.ICE, 4.0, 6)
	scenery.border(m.snow_bank(), 6.0, 15.2, 18.0, 260.0)
	scenery.border(small, 17.0, 16.0, 22.0, 260.0)
	scenery.border(big, 47.0, 25.0, 38.0)
	scenery.border(m.snowy_pine(), 11.0, 18.5, 36.0)
	scenery.groves(m.snowy_pine(), 34, 9, 22.0, 21.0, 100.0)
	scenery.groves(big, 12, 3, 16.0, 26.0, 90.0)
	scenery.around(SceneryModels.mountain(Color(0.42, 0.52, 0.78), Color(0.94, 0.97, 1.0)), 15, 260.0, -4.0, Vector2(0.9, 1.7))
	scenery.around(SceneryModels.hill(Color(0.76, 0.85, 0.98)), 12, 150.0, -5.0, Vector2(0.5, 0.9))
