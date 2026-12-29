class_name Oasis
## Oasis du soleil : souk, grande arche de grès, dunes à bosses, falaise en antigravité, saut du canyon et porte du soleil.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.kerb_width = 0.95
	look.barrier = TrackLook.Barrier.LOGS
	look.barrier_height = 0.95
	look.barrier_base = Color(0.6, 0.38, 0.22)
	look.sky_top = Color(0.06, 0.4, 0.86)
	look.sky_horizon = Color(0.78, 0.87, 0.9)
	look.sky_ground = Color(0.62, 0.45, 0.28)
	look.cloud_edge = 0.55
	look.light_from = Vector2(46.0, 60.0)
	look.light_color = Color(1.0, 0.92, 0.76)
	look.light_energy = 1.55
	look.ambient_color = Color(0.82, 0.74, 0.72)
	look.fog_color = Color(0.92, 0.82, 0.68)
	look.fog_density = 0.0005
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.3, 0.28, 0.28), 4.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.92, 0.7, 0.4)
	track.patch_color = Color(0.96, 0.78, 0.5)
	track.barrier_color = Color(0.05, 0.56, 0.56)
	track.straight("Départ", c.road, 208.9)
	track.turn("Virage du souk", c.road, 70.0, 44.0)
	track.straight("Marché", c.elevated, 48.0) # Souk couvert.
	track.turn("Virage des palmiers", c.road, -90.0, 36.0)
	track.straight("Rampe du temple", c.elevated, 60.5, 12.0)
	track.turn("Terrasse du temple", c.elevated, 205.0, 34.0)
	track.platforms("Gradins", c.elevated, 4, 24.0, 5.0, 3.0)
	track.straight("Dunes", c.road, 267.4, 0.0, 0.0, 1.6, 3)
	track.turn("Courbe de l'oasis", c.road, -65.0, 68.6)
	track.straight("Falaise, montée", c.antigrav, 45.0, 10.0, 80.0)
	track.straight("Falaise, descente", c.antigrav, 45.0, -10.0)
	track.leap("Saut du canyon", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", c.road, 64.0)
	track.turn("Épingle du fort", c.road, 170.0, 72.0, 8.0)
	track.straight("Chemin du soleil", c.road, 225.7)
	track.turn("Porte du soleil", c.road, 70.0, 61.0)
	track.straight("Remparts", c.road, 85.6)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.add_shortcut("Retombée", 0.95, "Épingle du fort", 0.97, 1.0, 45.0, 0.725)
	track.lakes = [Rect2(108.0, -210.0, 74.0, 120.0)]
	track.add_fork("Crête des dunes", ["Dunes", 0.04, -1.0], ["Courbe de l'oasis", 0.97, 1.0], [["Dunes", 0.42, -26.0, 8.0], ["Dunes", 0.85, 0.0, 10.0]], c.side, [[112.0, 2.5, 12.0]])
	track.add_fork("Aqueduc", ["Chemin du soleil", 0.05, 1.0], ["Remparts", 0.8, -1.0], [["Chemin du soleil", 0.45, 28.0, 9.0], ["Chemin du soleil", 0.9, 0.0, 10.0], ["Porte du soleil", 0.55, -17.0, 8.0]], c.side)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Crête des dunes, suite 1", 0.12, 0.0], ["Aqueduc", 0.40, 0.0], ["Départ", 0.72, 4.0], ["Dunes", 0.4, -3.0], ["Dunes", 0.92, 0.0], ["Chemin du soleil", 0.5, 3.5]],
			[["Départ", 0.42], ["Dunes", 0.1], ["Retombée", 0.75], ["Chemin du soleil", 0.15]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := OasisModels
	scenery.meadow()
	scenery.supports(["Rampe du temple", "Terrasse du temple", "Gradins", "Gradins 2", "Gradins 3", "Gradins 4"], m.pier(m.SANDSTONE))
	scenery.posts(m.post(m.TIMBER, Color(0.72, 0.5, 0.3), 1.25, 0.42, PartMesh.Finish.MATTE, PartMesh.Finish.MATTE))
	var landmarks := Landmarks.new(parent, track, scenery)
	landmarks.water(Color(0.04, 0.6, 0.62))
	_add_halls(scenery, track)
	scenery.gate("Dunes", 0.45, m.rock_arch)
	scenery.gate("Départ", 0.86, m.rock_arch)
	scenery.gate("Retombée", 0.6, m.rock_arch)
	scenery.gate("Porte du soleil", 0.98, m.sun_gate)

	# Grandes pièces : le temple à degrés que la route escalade, la gueule de jaguar, le canyon couvert, les pierres roulantes.
	for section: String in ["Rampe du temple", "Terrasse du temple", "Gradins", "Gradins 2", "Gradins 3", "Gradins 4"]:
		scenery.bastion(section, m.SANDSTONE, 0.1, 0.0, 3.0)
	scenery.set_piece(m.temple(), Transform3D(Basis(Vector3.UP, 0.4), scenery.heart("Terrasse du temple")), 22.0)
	scenery.gate("Rampe du temple", 0.1, m.jaguar_gate)
	scenery.cave("Épingle du fort", m.SANDSTONE.darkened(0.05), 11.0, 0.28, 0.68, 1.0)
	for place: Array in [["Dunes", 0.52, 0.0], ["Dunes", 0.74, 0.4]]:
		scenery.hazard(m.rolling_stone(), place[0], place[1], 0.0, TrackHazard.Motion.ROLL, 5.5, 6.4, [AABB(Vector3.ONE * -2.4, Vector3.ONE * 4.8)], place[2], 2.4)

	# Le bassin et sa cascade.
	scenery.landform(m.cascade(m.SANDSTONE, Color(0.35, 0.8, 0.85), 20.0, 24.0, Color(0.36, 0.58, 0.2)), Vector2(145, -206), 1.0, 15.0, PI)
	for at: Vector2 in [Vector2(102, -170), Vector2(100, -130), Vector2(188, -120), Vector2(190, -165), Vector2(120, -84), Vector2(165, -82)]:
		scenery.landform(SceneryModels.palm(), at, 1.4, 3.0, at.x)

	# Souk.
	var bright := m.stall(m.ORANGE, m.GOLD)
	var cool := m.stall(m.TEAL, m.ORANGE)
	scenery.along(bright, "Départ", -19.0, [0.1, 0.34, 0.58])
	scenery.along(cool, "Départ", -19.0, [0.22, 0.46, 0.7])
	scenery.along(bright, "Chemin du soleil", 19.0, [0.2, 0.6])
	scenery.along(cool, "Chemin du soleil", 19.0, [0.4, 0.8])
	for place: Array in [["Départ", 16.2], ["Dunes", 16.2], ["Chemin du soleil", -16.2], ["Remparts", -16.2], ["Retombée", 16.2]]:
		scenery.line(m.flag_banner(), place[0], place[1], 24.0)
	scenery.line(m.lamp_post(m.TIMBER, m.GOLD, m.FLAME), "Dunes", 15.6, 18.0, 0.0, 0.35)
	scenery.line(m.lamp_post(m.TIMBER, m.GOLD, m.FLAME), "Chemin du soleil", -15.6, 20.0)
	scenery.along(m.jars(), "Départ", -15.4, [0.16, 0.28, 0.4, 0.52, 0.64])
	scenery.along(m.jars(), "Chemin du soleil", 15.4, [0.3, 0.5, 0.7])
	scenery.along(SceneryModels.grandstand(m.ORANGE), "Départ", 20.0, [0.15, 0.32])

	# Fort au-dessus du dernier secteur.
	scenery.line(m.rampart(), "Remparts", -26.0, 20.0)
	scenery.along(m.fort_tower(), "Remparts", -27.0, [0.0, 0.98])
	scenery.along(m.fort_tower(18.0), "Chemin du soleil", 32.0, [0.05, 0.5, 0.95])
	scenery.along(m.fort_tower(12.0), "Ligne d'arrivée", -27.0, [0.3, 0.8])
	scenery.turn_signs("Virage du souk", 1.0)
	scenery.turn_signs("Virage des palmiers", -1.0)
	scenery.turn_signs("Épingle du fort", 1.0)
	scenery.shortcut_signs()

	scenery.around(m.mesa(m.SANDSTONE, 70.0, 75.0), 11, 160.0, 0.0, Vector2(0.7, 1.5))
	scenery.around(m.mesa(Color(0.78, 0.5, 0.36), 120.0, 130.0, 2.0), 9, 420.0, 0.0, Vector2(0.8, 1.6))
	for spot: Array in [[Vector2(165, 25), 0.22, 18.0], [Vector2(110, 40), 0.2, 17.0], [Vector2(70, -60), 0.16, 14.0], [Vector2(-70, -210), 0.3, 24.0], [Vector2(-75, 30), 0.26, 21.0], [Vector2(240, -390), 0.34, 27.0], [Vector2(370, -170), 0.34, 26.0]]:
		scenery.landform(m.mesa(m.SANDSTONE, 70.0, 75.0, spot[1] * 20.0), spot[0], spot[1], spot[2])
	scenery.groves(m.dune(), 14, 2, 30.0, 40.0)
	scenery.groves(SceneryModels.palm(), 24, 5, 14.0, 19.0, 50.0)
	scenery.border(SceneryModels.palm(), 26.0, 17.5, 28.0)
	scenery.border(m.boulder(), 21.0, 17.6, 28.0, 300.0)
	scenery.border(m.agave(), 9.0, 14.8, 21.0, 160.0)
	scenery.border(SceneryModels.tuft(Color(0.68, 0.68, 0.32)), 7.0, 14.3, 20.0, 110.0)
	scenery.border(SceneryModels.bush(Color(0.3, 0.52, 0.22), Color(1.0, 0.35, 0.55)), 19.0, 15.6, 22.0, 220.0)


## Souk couvert à la place du marché, salle du soleil en haut du temple, faille de grès sur le chemin de sable.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := OasisModels
	var souk := Interiors.Room.new("Marché", 0.02, 0.92)
	souk.aisle = 5.5
	souk.wall_height = 8.6
	souk.rise = 1.6
	souk.roof = Interiors.Roof.FLAT
	souk.skylight = true
	souk.wall = m.PALE
	souk.ceiling = m.PALE.lightened(0.15)
	souk.cover = m.PALE.darkened(0.08)
	souk.floor = m.SANDSTONE.lightened(0.15)
	souk.trim = m.PALE.lightened(0.3)
	souk.window = Vector2(3.2, 6.0)
	souk.door = 8.0
	souk.sharp = 0.5
	Interiors.measure(scenery, souk)
	souk.frame = Interiors.stone_frame(souk, m.PALE.lightened(0.12), m.TEAL, 0.5)
	souk.hanging = m.souk_cloth(souk.half, souk.wall_height + 0.6)
	souk.front = m.temple_front(souk.span, souk.door)
	souk.stock = [m.carpet_stall(), m.spice_stall(), m.lantern_stall()]
	Interiors.build(scenery, track, souk)

	var temple := Interiors.Room.new("Terrasse du temple", 0.1, 0.9)
	temple.aisle = 3.6
	temple.wall_height = 8.8
	temple.rise = 2.0
	temple.roof = Interiors.Roof.FLAT
	temple.wall = m.SANDSTONE.lightened(0.08)
	temple.ceiling = m.TEAL.darkened(0.25)
	temple.cover = m.PALE
	temple.floor = m.PALE
	temple.trim = m.GOLD
	temple.trim_finish = PartMesh.Finish.METAL
	temple.window = Vector2(1.8, 6.6)
	temple.door = 8.6
	temple.square = true
	temple.energy = 3.0
	temple.light = Color(1.0, 0.72, 0.4)
	Interiors.measure(scenery, temple)
	temple.frame = Interiors.stone_frame(temple, m.PALE, m.TEAL, 0.75)
	temple.hanging = m.sun_lamp(temple.top())
	temple.front = m.temple_front(temple.span, temple.door)
	temple.stock = [m.brazier(), m.guardian()]
	Interiors.build(scenery, track, temple)
	scenery.cave("Raccourci 1", m.SANDSTONE, 11.0, 0.3, 0.7, 1.0, PartMesh.Finish.MATTE, 3.0)
