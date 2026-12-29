class_name Cathedrale
## Cathédrale de minuit : route de dalles entre arcs et lustres, boucle devant la rosace, mur des grandes orgues.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.road = TrackLook.Road.STONES
	look.roughness = 0.6
	look.wetness = 0.45
	look.edge_glow = Color(1.0, 0.15, 0.85)
	look.kerb_width = 0.95
	look.kerb_light = Color(0.95, 0.86, 0.85)
	look.dashes = false
	look.barrier = TrackLook.Barrier.BALUSTRADE
	look.barrier_height = 1.15
	look.barrier_base = CathedraleModels.STONE
	look.barrier_light = Color(1.0, 0.66, 0.25)
	look.paved_ground = true
	look.sky_top = Color(0.03, 0.05, 0.2)
	look.sky_horizon = Color(0.2, 0.2, 0.46)
	look.sky_ground = Color(0.1, 0.08, 0.17)
	look.cloud_color = Color(0.32, 0.36, 0.62)
	look.cloud_shadow = Color(0.13, 0.15, 0.34)
	look.cloud_edge = 0.5
	look.moon = true
	look.stars = 0.9
	look.sun_place = Vector2(24.0, 28.0)
	look.sun_size = 5.5
	look.sun_disc_color = Color(0.93, 0.94, 1.0)
	look.sun_halo = 0.3
	look.sun_spread = 26.0
	look.light_from = Vector2(44.0, 28.0)
	look.light_color = Color(0.66, 0.7, 1.0)
	look.light_energy = 1.0
	look.ambient_color = Color(0.6, 0.48, 0.86)
	look.ambient_energy = 0.78
	look.fog_color = Color(0.2, 0.17, 0.42)
	look.fog_density = 0.0011
	look.fog_sky = 0.08
	look.lamps = 1.1
	look.window_cool = Color(1.0, 0.4, 0.75)
	look.weather = TrackLook.Weather.FIREFLIES
	look.weather_color = Color(1.0, 0.6, 0.85)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 17.0, Color(0.33, 0.28, 0.37), 2.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.25, 0.2, 0.32)
	track.patch_color = Color(0.29, 0.23, 0.38)
	track.barrier_color = Color(0.75, 0.1, 0.45)
	track.straight("Départ", c.road, 120.6)
	track.turn("Virage du parvis", c.road, -60.0, 40.0)
	track.straight("Nef", c.road, 88.0)
	track.turn("Virage des cierges", c.road, -115.0, 36.0)
	track.straight("Cloître", c.road, 221.0)
	track.turn("Beffroi", c.elevated, -510.0, 57.0, 0.0, 18.0)
	track.straight("Avant la rosace", c.antigrav, 31.9)
	track.vertical_loop("Rosace", c.antigrav, 16.0, 20.0)
	track.straight("Après la rosace", c.antigrav, 51.0)
	track.straight("Envol", c.ramp, 45.0, 1.0)
	track.gap(14.0, 19.0)
	track.straight("Réception", c.road, 152.2)
	track.turn("Déambulatoire", c.road, 110.0, 75.0, 8.0)
	track.straight("Galerie", c.road, 128.3)
	track.turn("Virage des vitraux", c.road, 75.0, 67.5)
	track.straight("Grand orgue, montée", c.antigrav, 45.0, 9.0, 78.0)
	track.straight("Grand orgue, descente", c.antigrav, 45.0, -9.0)
	track.straight("Terrasse", c.road, 71.3)
	track.turn("Virage de la lune", c.road, 75.0, 40.0)
	track.straight("Parvis", c.road, 152.0)
	track.turn("Dernier virage", c.road, 65.0, 40.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.add_fork("Arcs-boutants", ["Nef", 0.04, 1.0], ["Cloître", 0.95, -1.0], [["Virage des cierges", 0.2, 24.0, 8.0], ["Virage des cierges", 0.98, 0.0, 11.0], ["Cloître", 0.42, -21.0, 10.0]], c.side, [[72.0, 2.0, 12.0]])
	track.add_fork("Triforium", ["Terrasse", 0.1, -1.0], ["Parvis", 0.98, -1.0], [["Virage de la lune", 0.4, -21.0, 6.0, 65.0], ["Parvis", 0.35, -21.0, 6.0, 65.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Triforium", 0.35, 0.0], ["Triforium", 0.7, 0.0], ["Arcs-boutants, suite 1", 0.30, 0.0], ["Départ", 0.72, 3.5], ["Nef", 0.6, -3.5], ["Avant la rosace", 0.4, 0.0], ["Terrasse", 0.6, 0.0], ["Terrasse", 0.7, 3.5]],
			[["Départ", 0.42], ["Cloître", 0.4], ["Terrasse", 0.2], ["Parvis", 0.5]], with_items)
	_decorate(Scenery.new(parent, track), track)
	return track


static func _decorate(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := CathedraleModels
	scenery.meadow()
	scenery.supports([], m.pier(m.STONE))
	scenery.fascia(m.STONE.darkened(0.15), 1.0)
	scenery.posts(m.finial(m.STONE))
	_add_halls(scenery, track)
	for place: Array in [["Départ", 0.3], ["Départ", 0.62], ["Départ", 0.92], ["Nef", 0.12], ["Nef", 0.4], ["Nef", 0.68], ["Nef", 0.95], ["Terrasse", 0.15], ["Terrasse", 0.5], ["Parvis", 0.5], ["Ligne d'arrivée", 0.35]]:
		scenery.gate(place[0], place[1], m.nave_arch)
	# La façade domine la boucle, le départ et la terrasse.
	scenery.along(m.facade(), "Départ", -29.0, [0.46])
	scenery.along(m.facade(), "Nef", 30.0, [0.5])
	scenery.along(m.facade(), "Terrasse", 30.0, [0.45])
	scenery.along(m.facade(), "Rosace", 52.0, [0.0])
	for place: Array in [["Départ", 16.6], ["Nef", -16.6], ["Cloître", 16.6], ["Terrasse", -16.6], ["Parvis", 16.6]]:
		scenery.line(m.bay_wall(m.ROSE), place[0], place[1], 18.4, 0.0, 0.94)
		scenery.line(m.candelabrum(), place[0], -signf(place[1]) * 13.6, 16.0)
	scenery.along(SceneryModels.grandstand(m.DRAPE), "Ligne d'arrivée", 20.0, [0.45, 0.85])
	scenery.turn_signs("Virage du parvis", -1.0)
	scenery.turn_signs("Virage des cierges", 1.0)
	scenery.turn_signs("Virage de la lune", -1.0)
	scenery.turn_signs("Dernier virage", -1.0)

	# Grandes pièces : le beffroi que la route enlace, ses cloches, les encensoirs qui balaient la nef.
	var tower := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.3), scenery.heart("Beffroi"))
	scenery.set_piece(m.belfry(), tower, 32.0)
	for i: int in 3:
		scenery.swaying(m.bell([8.0, 11.0, 8.0][i]), tower.translated_local(Vector3((i - 1) * 8.4, 31.0, 0)), Vector3.RIGHT, 24.0, [3.1, 3.7, 2.9][i])
	for i: int in 3:
		scenery.hazard(m.censer(), "Nef", 0.3 + 0.24 * i, 0.0, TrackHazard.Motion.SWING, 3.6, 46.0, [AABB(Vector3(-1.7, -11.0, -1.7), Vector3(3.4, 3.0, 3.4))], i * 0.33, 11.7)

	var houses: Array[Mesh] = [m.town_house(12.0), m.town_house(17.0), m.town_house(9.0), m.town_house(23.0)]
	scenery.scatter(houses, 21.0, 30.0, 120.0, Vector2(0.85, 1.3), 0.0, true)
	scenery.around(m.dome(), 9, 150.0, 0.0, Vector2(1.0, 1.9))
	scenery.around(m.town_house(26.0), 60, 130.0, 0.0, Vector2(1.0, 2.0))
	scenery.around(SceneryModels.hill(Color(0.1, 0.1, 0.24)), 7, 480.0, -6.0, Vector2(0.7, 1.2))
	scenery.border(SceneryModels.bush(Color(0.17, 0.2, 0.3), Color(1.0, 0.35, 0.65)), 13.0, 13.4, 17.0, 180.0)
	scenery.border(m.spikes(Color(0.75, 0.3, 1.0), PartMesh.Finish.ICE, 1.7, 4), 31.0, 13.6, 17.0, 200.0)
	scenery.border(SceneryModels.flowers(Color(0.95, 0.4, 0.8)), 15.0, 13.0, 17.0, 130.0)


## Balcon vitré sur les arcs-boutants, bibliothèque à la réception du vol, crypte, nef des rosaces, passage de l'orgue
## et horlogerie du beffroi : la seconde moitié du tour se court dans la cathédrale.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := CathedraleModels
	var balcony := Interiors.Room.new("Arcs-boutants, suite 1", 0.16, 0.5)
	balcony.floating = true
	balcony.aisle = 2.2
	balcony.bay = 8.0
	balcony.wall_height = 5.6
	balcony.rise = 4.6
	balcony.roof = Interiors.Roof.GOTHIC
	balcony.thickness = 0.5
	balcony.open_ends = true
	balcony.wall = m.STONE
	balcony.ceiling = m.DARK.lightened(0.12)
	balcony.cover = m.SLATE
	balcony.floor = m.DARK
	balcony.trim = m.STONE.lightened(0.2)
	balcony.window = Vector2(1.7, 4.9)
	balcony.light = m.CANDLE
	balcony.energy = 2.6
	Interiors.measure(scenery, balcony)
	balcony.frame = m.balcony_frame(balcony)
	balcony.hanging = m.balcony_lantern(balcony)
	balcony.front = m.balcony_front(balcony)
	Interiors.build(scenery, track, balcony)

	var library := Interiors.Room.new("Réception", 0.46, 0.94)
	library.aisle = 6.0
	library.wall_height = 10.0
	library.rise = 3.4
	library.roof = Interiors.Roof.CHAMFER
	library.wall = m.WALNUT.lightened(0.05)
	library.ceiling = m.WALNUT.darkened(0.1)
	library.cover = m.SLATE
	library.floor = m.DRAPE.darkened(0.3)
	library.trim = m.STONE.lightened(0.1)
	library.window = Vector2.ZERO
	library.door = 9.6
	library.sharp = 0.3
	library.light = m.CANDLE
	library.energy = 4.6
	Interiors.measure(scenery, library)
	library.frame = m.library_frame(library)
	library.hanging = m.hall_lustre(library, 9.4, 1.7)
	library.front = m.library_front(library)
	library.stock = [m.bookcase(9.0, 0), m.spiral_stair(10.6), m.bookcase(9.0, 3), m.reading_table()]
	Interiors.build(scenery, track, library)
	for i: int in 4: # Livres qui volent autour des lustres.
		scenery.spinning(m.book_ring(4.2), Interiors.upright(track.at("Réception", 0.53 + 0.12 * i)).translated(Vector3.UP * 8.4), Vector3.UP if i % 2 else Vector3.DOWN, 9.0 + i)

	var crypt := Interiors.Room.new("Déambulatoire", 0.1, 0.88)
	crypt.aisle = 5.6
	crypt.bay = 10.0
	crypt.wall_height = 5.4
	crypt.rise = 5.0
	crypt.roof = Interiors.Roof.BARREL
	crypt.thickness = 1.0
	crypt.wall = m.STONE.lightened(0.05)
	crypt.ceiling = m.STONE.darkened(0.1)
	crypt.cover = m.DARK
	crypt.floor = m.STONE.darkened(0.2)
	crypt.trim = m.STONE
	crypt.window = Vector2.ZERO
	crypt.door = 8.0
	crypt.light = Color(0.45, 0.9, 0.95)
	crypt.energy = 7.0
	Interiors.measure(scenery, crypt)
	crypt.frame = m.crypt_frame(crypt)
	crypt.front = m.crypt_front(crypt)
	crypt.stock = [m.tomb(), m.ossuary(), m.gargoyle()]
	Interiors.build(scenery, track, crypt)

	const ROSE_RADIUS := 4.6
	const ROSE_HEIGHT := 16.2
	var nave := Interiors.Room.new("Galerie", 0.08, 0.92)
	nave.aisle = 6.0
	nave.bay = 10.5
	nave.wall_height = 12.0
	nave.rise = 12.0
	nave.roof = Interiors.Roof.GOTHIC
	nave.thickness = 0.9
	nave.wall = m.STONE
	nave.ceiling = Color(0.2, 0.16, 0.42)
	nave.cover = m.SLATE
	nave.floor = m.STONE.lightened(0.05)
	nave.trim = m.STONE.lightened(0.2)
	nave.window = Vector2.ZERO
	nave.door = 10.6
	nave.sharp = 0.35
	nave.light = Color(1.0, 0.72, 0.62)
	nave.energy = 4.4
	Interiors.measure(scenery, nave)
	nave.frame = m.nave_frame(nave)
	nave.hanging = m.nave_bay(nave, 13.2, 1.7)
	nave.front = m.nave_front(nave, ROSE_RADIUS, ROSE_HEIGHT)
	nave.stock = [m.pews(), m.votive(), m.pews(), m.confessional()]
	Interiors.build(scenery, track, nave)
	for along: float in [0.08, 0.92]: # Les rosaces se voient aussi du dedans.
		var wall := Interiors.upright(track.at("Galerie", along))
		if along < 0.5:
			wall = wall.rotated_local(Vector3.UP, PI)
		scenery.single(m.rose_window(ROSE_RADIUS), wall.translated_local(Vector3(0, ROSE_HEIGHT, -0.9)))

	var organ := Interiors.Room.new("Virage des vitraux", 0.12, 0.84)
	organ.aisle = 6.0
	organ.bay = 10.0
	organ.wall_height = 11.6
	organ.rise = 5.4
	organ.roof = Interiors.Roof.BARREL
	organ.wall = m.DRAPE.darkened(0.3)
	organ.ceiling = m.DRAPE.darkened(0.45)
	organ.cover = m.SLATE
	organ.floor = m.WALNUT
	organ.trim = m.GOLD
	organ.trim_finish = PartMesh.Finish.METAL
	organ.window = Vector2.ZERO
	organ.door = 10.0
	organ.light = m.CANDLE
	organ.energy = 4.8
	Interiors.measure(scenery, organ)
	organ.frame = m.organ_frame(organ)
	organ.front = m.organ_front(organ)
	organ.stock = [m.organ_case(true), m.organ_console(), m.organ_case(false)]
	Interiors.build(scenery, track, organ)
	for i: int in 3: # Notes de lumière sous la voûte.
		scenery.spinning(m.note_ring(5.2), Interiors.upright(track.at("Virage des vitraux", 0.24 + 0.24 * i)).translated(Vector3.UP * 10.4), Vector3.UP, 11.0 + i)

	_add_clockworks(scenery, track)


## Horlogerie du beffroi : rouages qui tournent, balanciers et cadran qui avance au-dessus des portes.
static func _add_clockworks(scenery: Scenery, track: RibbonBuilder) -> void:
	const RADIUS := 3.6
	var m := CathedraleModels
	var clock := Interiors.Room.new("Dernier virage", 0.08, 0.92)
	clock.aisle = 5.4
	clock.bay = 9.0
	clock.wall_height = 9.0
	clock.rise = 3.6
	clock.roof = Interiors.Roof.CHAMFER
	clock.wall = Color(0.44, 0.27, 0.27)
	clock.ceiling = m.DARK
	clock.cover = m.SLATE
	clock.floor = m.IRON.lightened(0.1)
	clock.trim = m.BRASS
	clock.trim_finish = PartMesh.Finish.METAL
	clock.window = Vector2.ZERO
	clock.door = 9.0
	clock.light = Color(1.0, 0.7, 0.4)
	clock.energy = 4.6
	Interiors.measure(scenery, clock)
	clock.frame = m.clock_frame(clock)
	clock.front = m.clock_front(clock, RADIUS)
	clock.stock = [m.clock_works(), m.bell_store()]
	Interiors.build(scenery, track, clock)
	for place: Transform3D in clock.stocked[0]:
		scenery.spinning(m.gear(2.3, 18, m.BRASS), place.translated_local(Vector3(-1.5, 3.4, 0.2)), Vector3.BACK, 9.0)
		scenery.spinning(m.gear(1.5, 12, m.COPPER), place.translated_local(Vector3(1.35, 5.2, 0.2)), Vector3.FORWARD, 6.0)
	for place: Transform3D in clock.stocked[1]:
		scenery.swaying(m.pendulum(4.4), place.translated_local(Vector3(0, 9.6, 1.2)), Vector3.BACK, 16.0, 2.6)
	for along: float in [0.08, 0.92]:
		var face := Interiors.upright(track.at("Dernier virage", along))
		if along > 0.5:
			face = face.rotated_local(Vector3.UP, PI)
		var center := face.translated_local(Vector3(0, clock.top() + RADIUS * 0.55, -1.6))
		scenery.spinning(m.clock_hand(2.9), center, Vector3.BACK, 24.0)
		scenery.spinning(m.clock_hand(2.0), center.translated_local(Vector3(0, 0, 0.18)), Vector3.BACK, 288.0)
