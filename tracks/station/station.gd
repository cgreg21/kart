class_name Station
## Station abyssale : circuit au fond de l'océan, tunnels de verre à cerceaux orange, coraux lumineux et raies manta.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.6
	look.wetness = 0.25
	look.dashes = false
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.CHEVRONS
	look.barrier_glow = 2.0
	look.barrier_height = 1.05
	look.barrier_base = Color(0.42, 0.45, 0.52)
	look.barrier_accent = Color(1.0, 0.46, 0.05)
	look.barrier_light = StationModels.AMBER
	look.water_level = 1000.0
	look.sky_top = Color(0.06, 0.42, 0.76)
	look.sky_horizon = Color(0.02, 0.16, 0.42)
	look.sky_ground = Color(0.02, 0.08, 0.22)
	look.cloud_color = Color(0.1, 0.5, 0.82)
	look.cloud_shadow = Color(0.05, 0.34, 0.66)
	look.cloud_edge = 0.44
	look.sun_size = 0.01
	look.sun_halo = 0.25
	look.light_from = Vector2(66.0, 35.0)
	look.light_color = Color(0.86, 0.95, 1.0)
	look.light_energy = 1.5
	look.ambient_color = Color(0.45, 0.6, 0.92)
	look.ambient_energy = 0.8
	look.fog_color = Color(0.03, 0.23, 0.52)
	look.fog_density = 0.0052
	look.fog_sky = 0.4
	look.lamps = 0.45
	look.weather = TrackLook.Weather.BUBBLES
	look.weather_color = Color(0.75, 0.95, 1.0)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.24, 0.26, 0.32), 2.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.3, 0.36, 0.5)
	track.patch_color = Color(0.4, 0.44, 0.54)
	track.barrier_color = Color(0.95, 0.42, 0.06)
	track.straight("Départ", c.road, 120.0)
	track.turn("Virage des coraux", c.road, -115.0, 41.1)
	track.straight("Grand dôme", c.road, 48.6)
	track.turn("Virage de la raie", c.road, -105.0, 75.0)
	track.straight("Sas, montée", c.elevated, 144.0, 9.0)
	track.turn("Hublots", c.elevated, 170.0, 67.5, 0.0, 8.0)
	track.straight("Avant la boucle", c.antigrav, 31.8)
	track.vertical_loop("Boucle des abysses", c.antigrav, 16.0, 20.0)
	track.straight("Après la boucle", c.antigrav, 35.1)
	track.turn("Puits des abysses", c.elevated, -425.0, 34.6, 0.0, -17.0)
	track.straight("Fumeurs", c.road, 243.7)
	track.turn("Virage du récif", c.road, 115.0, 36.0)
	track.straight("Jardin de corail", c.road, 96.0)
	track.turn("Virage des méduses", c.road, 100.0, 45.9)
	track.straight("Tunnel de verre", c.road, 57.1)
	track.straight("Vrille, entrée", c.elevated, 99.2, 9.0)
	track.straight("Vrille des profondeurs", c.antigrav, 115.0, 0.0, 360.0)
	track.straight("Vrille, sortie", c.elevated, 112.0, -9.0)
	track.turn("Dernier virage", c.road, -100.0, 40.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.add_fork("Tube du récif", ["Fumeurs", 0.35, -1.0], ["Jardin de corail", 0.9, 1.0], [["Fumeurs", 0.8, -24.0, 8.0], ["Virage du récif", 0.5, 0.0, 10.0]], c.side)
	track.add_fork("Épave", ["Départ", 0.1, 1.0], ["Grand dôme", 0.98, 1.0], [["Départ", 0.8, 26.0, 8.0], ["Virage des coraux", 0.7, 26.0, 8.0]], c.side, [[112.0, 2.0, 12.0]])
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Épave", 0.75, 0.0], ["Épave, suite 1", 0.12, 0.0], ["Épave, suite 1", 0.55, 0.0], ["Départ", 0.72, 3.5], ["Hublots", 0.85, 0.0], ["Avant la boucle", 0.4, 0.0], ["Fumeurs", 0.45, -3.5], ["Jardin de corail", 0.6, 3.5], ["Vrille, entrée", 0.2, 0.0]],
			[["Départ", 0.42], ["Sas, montée", 0.6], ["Fumeurs", 0.2], ["Fumeurs", 0.75], ["Vrille, sortie", 0.6]], with_items)
	_decorate(Scenery.new(parent, track), track)
	return track


static func _decorate(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := StationModels
	scenery.meadow()
	scenery.supports([], m.pier(m.HULL.darkened(0.2), 9.0))
	scenery.fascia(m.HULL, 1.0, PartMesh.Finish.PAINT)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://tracks/dome_glass.gdshader")
	_add_halls(scenery, track, glass)
	_add_grotto(scenery, track)
	# Tunnel de verre entre les salles, ouvert autour des figures et sous le pont des hublots (9 m, plus bas que les cerceaux).
	for section: Array in [["Départ", 0.12, 1.0], ["Virage des coraux", 0.0, 1.0], ["Grand dôme", 0.0, 1.0], ["Virage de la raie", 0.72, 1.0], ["Sas, montée", 0.84, 1.0], ["Hublots", 0.0, 0.2], ["Hublots", 0.74, 0.92],
			["Fumeurs", 0.0, 0.36], ["Fumeurs", 0.62, 1.0], ["Virage du récif", 0.0, 1.0], ["Jardin de corail", 0.0, 0.3], ["Tunnel de verre", 0.0, 1.0], ["Vrille, sortie", 0.72, 0.95], ["Dernier virage", 0.78, 1.0]]:
		var half := scenery.span_of(section[0])
		scenery.sweep(section[0], m.vault(half + 0.6, 10.8, 0.0, -0.4, 18, 2.0), glass, section[1], section[2])
		scenery.hoops(m.hoop(half), section[0], 17.0, section[1], section[2])

	# Grandes pièces : l'épave dont la route suit le pont, le squelette de baleine, les fumeurs qui jaillissent.
	var rust := Color(0.4, 0.24, 0.2)
	scenery.hull("Épave, suite 1", [[0.0, 2.0, -0.7, -3.0], [0.07, 5.4, -0.7, -7.0], [0.22, 6.8, -0.7, -8.4], [0.4, 6.4, -0.7, -8.4], [0.5, 3.0, -1.0, -6.0]], rust, PartMesh.Finish.PAINT, 3.2, m.HULL)
	for i: int in 4:
		scenery.set_piece(m.wreck_mast(), track.at("Épave, suite 1", 0.08 + 0.1 * i).translated_local(Vector3(6.6 if i % 2 else -6.6, 0, 0)).rotated_local(Vector3.UP, 0.0 if i % 2 else PI))
	scenery.gate("Vrille, entrée", 0.14, m.whale_skull)
	scenery.hoops(m.ribs(scenery.span_of("Vrille, entrée")), "Vrille, entrée", 9.0, 0.24, 1.0)
	for i: int in 4:
		scenery.hazard(m.bubble_jet(), "Fumeurs", 0.42 + 0.13 * i, [4.2, -4.2, 0.5, 4.2][i], TrackHazard.Motion.JET, 3.6, 9.0, [AABB(Vector3(-1.5, 0, -1.5), Vector3(3.0, 9.0, 3.0))], i * 0.3)

	for place: Array in [["Départ", 40.0, [0.3, 0.8]], ["Départ", -42.0, [0.55]], ["Fumeurs", 46.0, [0.5]], ["Jardin de corail", 44.0, [0.5]], ["Virage des méduses", 45.0, [0.5]]]:
		var places: Array[float] = []
		places.assign(place[2])
		scenery.along(m.habitat(), place[0], place[1], places)
	scenery.railway([Vector3(-70, 9, -40), Vector3(-75, 9, -160), Vector3(-60, 9, -260), Vector3(-30, 9, -280), Vector3(-35, 9, -150), Vector3(-40, 9, 20)] as Array[Vector3], m.link, m.pier(m.HULL, 2.0), 26.0)
	scenery.along(m.valve(), "Départ", 18.6, [0.2, 0.7])
	scenery.along(m.valve(), "Fumeurs", 18.6, [0.05, 0.5, 0.95])
	scenery.along(m.valve(), "Jardin de corail", -18.6, [0.5])
	scenery.line(m.vent(), "Fumeurs", -19.0, 22.0)
	scenery.line(m.vent(), "Départ", -19.0, 36.0)
	scenery.line(m.vent(), "Jardin de corail", 19.0, 26.0)
	scenery.turn_signs("Virage du récif", -1.0)

	scenery.travel(m.manta(), [Vector3(-60, 24, 60), Vector3(-30, 17, -100), Vector3(60, 22, -160), Vector3(80, 26, -40), Vector3(30, 18, 40)] as Array[Vector3], 48.0, 2, 190.0)
	scenery.travel(m.manta(), [Vector3(-150, 20, -330), Vector3(-90, 26, -200), Vector3(-160, 18, -90), Vector3(-260, 24, -80), Vector3(-240, 22, 80), Vector3(-200, 28, -200)] as Array[Vector3], 60.0, 2, 260.0)
	scenery.travel(m.submarine(), [Vector3(20, 22, -60), Vector3(40, 26, -220), Vector3(-20, 24, -340), Vector3(-80, 22, -200)] as Array[Vector3], 52.0)
	for spot: Array in [[Vector3(-25, 9, -70), AQUA_FISH], [Vector3(35, 11, -120), GOLD_FISH], [Vector3(-100, 10, -180), GOLD_FISH], [Vector3(-150, 9, -260), AQUA_FISH], [Vector3(-190, 11, 20), GOLD_FISH], [Vector3(-290, 10, 0), AQUA_FISH], [Vector3(-150, 13, 70), GOLD_FISH]]:
		var at: Vector3 = spot[0]
		scenery.travel(m.school(spot[1]), [at + Vector3(14, 0, 0), at + Vector3(0, 2, 22), at + Vector3(-14, 0, 0), at + Vector3(0, -1, -22)] as Array[Vector3], 17.0, 2, 40.0)

	var corals: Array[Mesh] = [m.fan(m.PINK), m.shelves(m.VIOLET), m.fan(Color(1.0, 0.5, 0.25)), m.shelves(Color(0.85, 0.35, 1.0)), m.fan(m.VIOLET)]
	for i: int in corals.size():
		scenery.border(corals[i], 14.0 + i * 1.5, 15.2, 26.0, 200.0)
	scenery.border(m.tubes(m.AQUA), 7.0, 14.0, 20.0, 130.0)
	scenery.border(m.tubes(Color(0.4, 0.45, 1.0)), 11.0, 14.0, 22.0, 130.0)
	scenery.border(m.reef_rock(), 17.0, 20.0, 32.0, 260.0)
	scenery.border(DecorSculpt.model("algue"), 13.0, 16.0, 26.0, 180.0)
	scenery.groves(m.reef_rock(), 40, 6, 20.0, 22.0, 60.0)
	scenery.groves(m.fan(m.PINK), 30, 5, 14.0, 20.0, 40.0)
	scenery.around(SceneryModels.mountain(m.ROCK, m.ROCK.lightened(0.15)), 18, 230.0, -4.0, Vector2(0.4, 0.8))



## Aquarium des raies, sas pressurisé, sous-marin géant et temple englouti.
static func _add_halls(scenery: Scenery, track: RibbonBuilder, glass: Material) -> void:
	var m := StationModels
	var gallery := Interiors.Room.new("Virage de la raie", 0.1, 0.7)
	gallery.aisle = 6.0
	gallery.bay = 9.5
	gallery.wall_height = 7.0
	gallery.rise = 7.5
	gallery.roof = Interiors.Roof.BARREL
	gallery.wall = m.HULL.lightened(0.1)
	gallery.wall_finish = PartMesh.Finish.PAINT
	gallery.floor = Color(0.1, 0.24, 0.4)
	gallery.floor_finish = PartMesh.Finish.PAINT
	gallery.trim = m.ORANGE
	gallery.trim_finish = PartMesh.Finish.PAINT
	gallery.window = Vector2.ZERO
	gallery.open_ends = true
	gallery.glass = glass
	gallery.light = Color(0.45, 0.85, 1.0)
	gallery.energy = 3.0
	Interiors.measure(scenery, gallery)
	gallery.frame = m.gallery_frame(gallery)
	gallery.front = m.gallery_front(gallery)
	gallery.stock = [m.tank(0), m.tank(1), m.tank(2)]
	Interiors.build(scenery, track, gallery)
	var flight: Array[Vector3] = [] # Raies qui rasent la verrière, aller puis retour.
	for i: int in 12:
		var back := i > 5
		var frame := Interiors.upright(track.at("Virage de la raie", 0.08 + 0.13 * (11 - i if back else i)))
		flight.append(frame * Vector3(-7.0 if back else 7.0, 20.0 + sin(i * 1.3), 0))
	scenery.travel(m.manta(), flight, 34.0, 3, 85.0)

	var lock := Interiors.Room.new("Sas, montée", 0.12, 0.8)
	lock.floating = true
	lock.aisle = 5.0
	lock.bay = 9.5
	lock.wall_height = 7.6
	lock.rise = 3.4
	lock.roof = Interiors.Roof.CHAMFER
	lock.wall = m.HULL
	lock.wall_finish = PartMesh.Finish.PAINT
	lock.ceiling = m.HULL.darkened(0.2)
	lock.ceiling_finish = PartMesh.Finish.PAINT
	lock.cover = m.HULL.lightened(0.05)
	lock.cover_finish = PartMesh.Finish.PAINT
	lock.floor = m.HULL.darkened(0.3)
	lock.trim = m.ORANGE
	lock.trim_finish = PartMesh.Finish.PAINT
	lock.window = Vector2.ZERO
	lock.door = 9.0
	lock.light = Color(1.0, 0.72, 0.5)
	lock.energy = 4.2
	Interiors.measure(scenery, lock)
	lock.frame = m.airlock_frame(lock)
	lock.front = m.airlock_front(lock)
	lock.stock = [m.pipe_wall(), m.diving_suits()]
	Interiors.build(scenery, track, lock)
	for place: Transform3D in lock.stocked[0]:
		scenery.spinning(m.hatch_wheel(1.3), place.translated_local(Vector3(0, 3.4, 0.4)), Vector3.BACK, 7.0)
	for i: int in 4: # Gyrophares.
		scenery.spinning(m.beacon(), Interiors.upright(track.at("Sas, montée", 0.2 + 0.17 * i)).translated(Vector3.UP * (lock.top() - 1.1)), Vector3.UP, 1.6)
	for along: float in [0.12, 0.8]:
		var face := Interiors.upright(track.at("Sas, montée", along))
		if along > 0.5:
			face = face.rotated_local(Vector3.UP, PI)
		for side: float in [-1.0, 1.0]:
			scenery.spinning(m.hatch_wheel(2.3), face.translated_local(Vector3(side * (lock.half + 3.0), 5.2, -3.0)), Vector3.BACK * side, 14.0)

	_add_submarine(scenery, track)

	var temple := Interiors.Room.new("Vrille, sortie", 0.1, 0.66)
	temple.aisle = 5.6
	temple.bay = 9.0
	temple.wall_height = 9.4
	temple.rise = 4.6
	temple.thickness = 0.9
	temple.wall = m.MARBLE.darkened(0.12)
	temple.ceiling = m.MARBLE.darkened(0.25)
	temple.cover = Color(0.3, 0.42, 0.44)
	temple.floor = m.MARBLE
	temple.trim = m.MARBLE.lightened(0.14)
	temple.window = Vector2(2.4, 7.2)
	temple.door = 9.0
	temple.light = Color(0.6, 1.0, 0.86)
	temple.energy = 4.2
	Interiors.measure(scenery, temple)
	temple.frame = m.temple_frame(temple)
	temple.front = m.temple_front(temple)
	temple.stock = [m.sea_guardian(), m.giant_shell(), m.sea_guardian()]
	Interiors.build(scenery, track, temple)


## Sous-marin de croisière que la route traverse de la poupe à l'étrave, dans le virage des hublots.
static func _add_submarine(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Hublots"
	var m := StationModels
	var sub := Interiors.Room.new(AT, 0.25, 0.7)
	sub.floating = true
	sub.aisle = 5.0
	sub.bay = 9.0
	sub.wall_height = 6.4
	sub.rise = 6.4
	sub.roof = Interiors.Roof.BARREL
	sub.wall = m.CREAM
	sub.wall_finish = PartMesh.Finish.PAINT
	sub.ceiling = m.CREAM.darkened(0.08)
	sub.ceiling_finish = PartMesh.Finish.PAINT
	sub.cover = m.RED
	sub.cover_finish = PartMesh.Finish.PAINT
	sub.floor = m.TIMBER.lightened(0.08)
	sub.trim = m.BRASS
	sub.trim_finish = PartMesh.Finish.METAL
	sub.window = Vector2.ZERO
	sub.open_ends = true
	sub.light = m.AMBER
	sub.energy = 4.4
	Interiors.measure(scenery, sub)
	sub.frame = m.sub_frame(sub)
	sub.hanging = m.sub_bay(sub, sub.bay)
	sub.front = m.sub_front(sub)
	sub.stock = [m.diesel(), m.torpedoes(), m.helm()]
	Interiors.build(scenery, track, sub)
	var wide := sub.half + sub.thickness
	scenery.hull(AT, [[0.245, wide * 0.7, -1.2, -3.0], [0.31, wide, -1.2, -5.2], [0.64, wide, -1.2, -5.2], [0.705, wide * 0.7, -1.2, -3.0]], m.RED.darkened(0.15), PartMesh.Finish.PAINT, 2.6, m.CREAM)
	for place: Transform3D in sub.stocked[0]: # Culbuteurs du diesel.
		scenery.swaying(m.rocker(), place.translated_local(Vector3(0, 4.1, 0.8)), Vector3.BACK, 9.0, 0.8)
	scenery.single(m.conning_tower(), Interiors.upright(track.at(AT, 0.47)).translated(Vector3.UP * (sub.top() + 0.6)))
	var stern := Interiors.upright(track.at(AT, 0.25))
	for side: float in [-1.0, 1.0]:
		scenery.spinning(m.propeller(3.4), stern.translated_local(Vector3(side * (sub.half + 4.0), 1.0, -1.0)), Vector3.BACK * side, 2.4)


## Grotte aux méduses derrière une gueule de baudroie, et méduse géante au cœur du puits des abysses.
static func _add_grotto(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Virage des méduses"
	const FROM := 0.08
	const TO := 0.92
	const HEIGHT := 12.0
	var m := StationModels
	scenery.cave(AT, m.ROCK.lightened(0.08), HEIGHT, FROM, TO, 1.2, PartMesh.Finish.MATTE, 5.0, 4.0)
	var span := scenery.span_of(AT)
	var hollow: Array[Transform3D] = []
	for k: int in 60:
		hollow.append(Interiors.upright(track.at(AT, lerpf(FROM - 0.03, TO + 0.03, k / 59.0))))
	scenery.occupy_room(hollow, span + 13.0, 22.0)
	var places: Array[Array] = [[], [], []]
	for k: int in 10:
		var frame := Interiors.upright(track.at(AT, lerpf(FROM + 0.05, TO - 0.05, k / 9.0)))
		for side: float in [-1.0, 1.0]:
			places[(k + (1 if side > 0.0 else 0)) % 3].append(frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (span + 2.6), -0.2, 0)))
	var kinds: Array[Mesh] = [m.glow_pool(Color(0.0, 0.42, 0.6)), m.bubble_chimney(), m.glow_pool(Color(0.45, 0.1, 0.62))]
	for kind: int in 3:
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		scenery.plant(kinds[kind], spots, false, 0.0, true)
	var teeth: Array[Transform3D] = []
	for k: int in 10:
		teeth.append(Interiors.upright(track.at(AT, lerpf(FROM + 0.05, TO - 0.05, k / 9.0))) * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(sin(k * 2.3) * 7.0, HEIGHT - 0.4, 0)))
	scenery.plant(m.roof_spikes(), teeth, false, 0.0, true)
	var jellies: Array[Mesh] = [m.jellyfish(1.3, m.JELLY, Color(0.3, 0.7, 0.9), 2.0), m.jellyfish(1.0, Color(0.7, 0.12, 0.36), Color(0.9, 0.5, 0.6), 2.2), m.jellyfish(1.5, Color(0.02, 0.4, 0.66), Color(0.4, 0.85, 0.9), 1.8)]
	for k: int in 11:
		var side := 1.0 if k % 2 else -1.0
		var place := Interiors.upright(track.at(AT, lerpf(FROM + 0.04, TO - 0.04, k / 10.0))) * Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(side * (4.0 + 2.2 * (k % 3)), 10.6 - 0.4 * (k % 2), 0))
		scenery.swaying(jellies[k % 3], place, Vector3.RIGHT if k % 2 else Vector3.BACK, 13.0, 3.4 + 0.4 * (k % 4))
	for x: float in [0.25, 0.5, 0.75]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.4, 0.8, 1.0)
		lamp.light_energy = 5.0
		lamp.omni_range = 27.0
		lamp.position = track.at(AT, x).origin + Vector3.UP * 7.0
		scenery.parent().add_child(lamp)
	var mouth := m.angler_mouth(span + 2.0, HEIGHT)
	scenery.set_piece(mouth, Interiors.upright(track.at(AT, FROM - 0.01)))
	scenery.set_piece(mouth, Interiors.upright(track.at(AT, TO + 0.01)).rotated_local(Vector3.UP, PI))

	var well := Transform3D(Basis.IDENTITY, scenery.heart("Puits des abysses"))
	scenery.set_piece(m.deep_well(), well, 21.0)
	scenery.hover(m.jellyfish(11.5, m.JELLY, Color(0.35, 0.75, 0.9), 1.9), well.translated(Vector3.UP * 37.0), 5.0, 9.0)


const AQUA_FISH := Color(0.3, 0.85, 1.0)
const GOLD_FISH := Color(1.0, 0.8, 0.2)
