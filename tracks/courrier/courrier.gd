class_name Courrier
## Postes du ciel : route de plaques rivetées au-dessus d'une mer de nuages, quais des dirigeables, îles et vrille du facteur.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.road = TrackLook.Road.PLATES
	look.roughness = 0.6
	look.dashes = false
	look.borders = false
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.WINGS
	look.barrier_height = 1.15
	look.barrier_base = Color(0.8, 0.56, 0.24)
	look.barrier_accent = CourrierModels.RED
	look.sky_top = Color(0.5, 0.44, 0.78)
	look.sky_horizon = Color(1.0, 0.72, 0.66)
	look.sky_ground = Color(0.86, 0.62, 0.72)
	look.cloud_color = Color(1.0, 0.82, 0.8)
	look.cloud_shadow = Color(0.82, 0.56, 0.72)
	look.cloud_edge = 0.49
	look.sun_place = Vector2(9.0, 20.0)
	look.sun_size = 3.4
	look.sun_halo = 0.6
	look.sun_spread = 30.0
	look.light_from = Vector2(30.0, 20.0)
	look.light_color = Color(1.0, 0.82, 0.66)
	look.light_energy = 1.3
	look.exposure = 1.0
	look.ambient_color = Color(0.86, 0.66, 0.8)
	look.ambient_energy = 0.72
	look.fog_color = Color(0.98, 0.74, 0.76)
	look.fog_density = 0.0008
	look.fog_sky = 0.0
	look.lamps = 0.9
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 19.0, Color(0.45, 0.4, 0.43), 0.0)
	var track := c.track
	track.grassy = false
	track.offroad_color = Color(0.9, 0.75, 0.75)
	track.barrier_color = CourrierModels.RED
	track.straight("Départ", c.road, 187.6)
	track.turn("Virage des ballots", c.road, 75.0, 49.6)
	track.straight("Quai des dirigeables", c.road, 48.0)
	track.turn("Virage du vent", c.road, 75.0, 36.8)
	track.straight("Montée du courrier", c.elevated, 56.4, 9.0)
	track.turn("Grande boucle du ciel", c.elevated, -375.0, 39.7, 0.0, 12.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 18.0)
	track.straight("Réception", c.elevated, 138.4)
	track.platforms("Nuages", c.elevated, 3, 24.0, 6.0, 2.0)
	track.straight("Pont des nuages", c.road, 32.0)
	track.turn("Virage de l'hélice", c.road, 110.0, 40.8)
	track.straight("Vrille du facteur, entrée", c.elevated, 144.0, 9.0)
	track.straight("Vrille du facteur", c.antigrav, 115.0, 0.0, 360.0)
	track.straight("Vrille du facteur, sortie", c.elevated, 109.0, -9.0)
	track.turn("Virage des îles", c.road, 80.0, 75.0)
	track.leap("Saut postal", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", c.road, 127.4)
	track.turn("Épingle des lanternes", c.road, 185.0, 36.0, 8.0)
	track.straight("Tri postal", c.road, 32.8)
	track.turn("Dernier virage", c.road, -150.0, 40.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.add_fork("Dos du dirigeable", ["Réception", 0.25, -1.0], ["Virage de l'hélice", 0.95, -1.0], [["Nuages", 0.3, -24.0, 7.0]], c.side, [[104.0, 2.5, 12.0]])
	track.add_fork("Courant d'air", ["Départ", 0.1, -1.0], ["Quai des dirigeables", 0.9, -1.0], [["Départ", 0.7, -17.0, 5.0, 60.0], ["Virage des ballots", 0.45, -17.0, 6.0, 60.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Courant d'air", 0.35, 0.0], ["Courant d'air", 0.7, 0.0], ["Dos du dirigeable, suite 1", 0.30, 0.0], ["Départ", 0.72, 3.5], ["Quai des dirigeables", 0.6, 0.0], ["Réception", 0.6, 0.0], ["Pont des nuages", 0.92, 0.0], ["Retombée", 0.5, 3.5], ["Tri postal", 0.5, -3.5]],
			[["Départ", 0.42], ["Réception", 0.35], ["Pont des nuages", 0.5], ["Vrille du facteur, entrée", 0.4], ["Tri postal", 0.2]], with_items, false)
	_decorate(Scenery.new(parent, track), track)
	return track


static func _decorate(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := CourrierModels
	scenery.cloud_floor(Color(1.0, 0.87, 0.86), Color(0.8, 0.58, 0.76), -38.0)
	scenery.fascia(m.GOLD.darkened(0.1), 0.9, PartMesh.Finish.METAL)
	for segment: RibbonBuilder.Segment in track.segments:
		if not segment.style.antigravity:
			scenery.hoops(m.keel(9.6), segment.name, 13.0)
	_add_halls(scenery, track)
	scenery.posts(m.post(m.GOLD.darkened(0.12), m.GOLD, 1.35, 0.5, PartMesh.Finish.METAL))
	for place: Array in [["Départ", 0.5], ["Quai des dirigeables", 0.1], ["Pont des nuages", 0.5], ["Retombée", 0.8]]:
		scenery.gate(place[0], place[1], m.wing_gate)

	# Grandes pièces : la poste centrale au cœur de la spirale, le grand dirigeable dont la route suit le dos, les moulinets.
	scenery.set_piece(m.post_tower(), Transform3D(Basis(Vector3.UP, 0.5), scenery.heart("Grande boucle du ciel")), 24.0)
	var back := "Dos du dirigeable, suite 1"
	scenery.hull(back, [[0.0, 1.0, -1.0, -8.0], [0.03, 4.6, -0.7, -10.5], [0.13, 7.6, -0.6, -13.0], [0.23, 6.6, -0.8, -11.5], [0.3, 3.6, -1.4, -8.5], [0.34, 0.8, -3.0, -5.5]], m.CREAM, PartMesh.Finish.PAINT, 2.1, m.RED)
	for i: int in 4:
		var flank := track.at(back, 0.09 if i < 2 else 0.2).translated_local(Vector3(6.4, 0, 0) if i % 2 else Vector3(-6.4, 0, 0)).rotated_local(Vector3.UP, 0.0 if i % 2 else PI)
		scenery.set_piece(m.flank_engine(), flank)
		scenery.spinning(m.propeller(3.0), flank.translated_local(Vector3(5.0, -4.5, -3.0 if i % 2 else 3.0)), Vector3.BACK, 1.2)
	for i: int in 2:
		scenery.hazard(m.whirligig(), "Retombée", 0.5 + 0.28 * i, 0.0, TrackHazard.Motion.SPIN, 3.2, 0.0, [AABB(Vector3(-4.8, 0, -0.5), Vector3(9.6, 1.6, 1.0))], i * 0.25)

	# Dirigeables à quai : la nacelle affleure le plancher.
	var ship := m.airship()
	var propeller := m.propeller()
	for place: Array in [["Départ", -16.6, 0.3], ["Départ", 16.6, 0.68], ["Quai des dirigeables", 16.6, 0.5], ["Réception", -16.6, 0.5], ["Tri postal", 16.6, 0.25], ["Retombée", 16.6, 0.35]]:
		scenery.along(m.dock(), place[0], place[1], [place[2]] as Array[float], 0.1)
		var berth := scenery.beside(place[0], place[1] + signf(place[1]) * 13.5, place[2], 0.0).rotated_local(Vector3.UP, PI / 2.0)
		scenery.single(ship, berth)
		for side: float in [-1.0, 1.0]:
			scenery.spinning(propeller, berth.translated_local(Vector3(side * 6.2, 4.6, -1.2)), Vector3.BACK, 1.6)
	for place: Array in [["Départ", 20.0, 0.25], ["Tri postal", -20.0, 0.4], ["Pont des nuages", 20.0, 0.25], ["Ligne d'arrivée", -20.0, 0.6], ["Réception", 20.0, 0.8]]:
		scenery.along(m.office(), place[0], place[1], [place[2]] as Array[float], 0.2)
	scenery.along(SceneryModels.grandstand(m.RED), "Ligne d'arrivée", 21.0, [0.5])
	for place: Array in [["Départ", 11.8], ["Départ", -11.8], ["Réception", 11.8], ["Pont des nuages", -11.8], ["Pont des nuages", 11.8], ["Retombée", -11.8], ["Tri postal", 11.8]]:
		scenery.line(m.flag(), place[0], place[1], 24.0)

	scenery.travel(ship, [Vector3(60, 26, 100), Vector3(70, 34, -120), Vector3(40, 40, -330), Vector3(-60, 36, -300), Vector3(-70, 30, -60)] as Array[Vector3], 75.0, 2, 420.0)
	scenery.travel(ship, [Vector3(-330, 22, -520), Vector3(-330, 30, -280), Vector3(-270, 34, -60), Vector3(-330, 26, 90), Vector3(-420, 22, -200)] as Array[Vector3], 80.0, 2, 520.0)
	for spot: Vector3 in [Vector3(42, 12, -70), Vector3(-72, 20, -140), Vector3(-60, 14, -20), Vector3(35, 18, -260), Vector3(-160, 22, -470), Vector3(-200, 16, -130), Vector3(-330, 12, -380), Vector3(-20, 24, -400), Vector3(-90, 18, 175), Vector3(-250, 20, 30)]:
		scenery.hover(m.balloon(), Transform3D(Basis(Vector3.UP, spot.x), spot), 2.4, 7.0 + fposmod(spot.x, 3.0))
	var isles: Array[Mesh] = [m.temple_isle(), m.plain_isle(), m.temple_isle(1.4), m.plain_isle()]
	scenery.scatter(isles, 92.0, 46.0, 200.0, Vector2(0.7, 1.4), 2.0)
	scenery.around(m.temple_isle(0.6), 9, 320.0, 24.0, Vector2(1.6, 3.2))
	scenery.around(m.balloon(), 10, 120.0, 40.0, Vector2(1.0, 1.8))


## Hangar du dirigeable en chantier, soute du grand courrier au sortir de la vrille, grotte d'une île, centre de tri dans
## l'épingle, terminal des passagers avant l'arrivée. Toutes les salles flottent : elles ont un dessous.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := CourrierModels
	var hangar := Interiors.Room.new("Vrille du facteur, entrée", 0.1, 0.72)
	hangar.floating = true
	hangar.aisle = 6.5
	hangar.bay = 13.0
	hangar.wall_height = 11.0
	hangar.rise = 14.0
	hangar.roof = Interiors.Roof.BARREL
	hangar.open_ends = true
	hangar.wall = m.WOOD
	hangar.ceiling = m.CREAM.darkened(0.12)
	hangar.cover = m.RED
	hangar.cover_finish = PartMesh.Finish.PAINT
	hangar.floor = m.WOOD.lightened(0.15)
	hangar.trim = m.GOLD
	hangar.trim_finish = PartMesh.Finish.METAL
	hangar.window = Vector2(3.0, 9.0)
	hangar.skylight = true
	hangar.energy = 3.0
	Interiors.measure(scenery, hangar)
	hangar.frame = m.hangar_rib(hangar)
	hangar.front = m.winged_front(hangar, hangar.top() + 2.2, 3.4)
	hangar.stock = [m.propeller_stand(), m.gantry(), m.gas_bottles(), m.cargo()]
	Interiors.build(scenery, track, hangar)
	var berth := Interiors.upright(track.at("Vrille du facteur, entrée", 0.42)).translated(Vector3.UP * 7.6)
	scenery.single(m.airship(), berth)
	for side: float in [-1.0, 1.0]:
		scenery.spinning(m.propeller(), berth.translated_local(Vector3(side * 6.2, 4.6, -1.2)), Vector3.BACK, 3.0)

	_add_mail_ship(scenery, track)
	_add_grotto(scenery, track)

	var sorting := Interiors.Room.new("Épingle des lanternes", 0.22, 0.8)
	sorting.floating = true
	sorting.aisle = 5.2
	sorting.wall_height = 9.4
	sorting.rise = 6.0
	sorting.roof = Interiors.Roof.GOTHIC
	sorting.wall = m.CREAM.darkened(0.08)
	sorting.ceiling = m.WOOD.darkened(0.1)
	sorting.cover = m.RED
	sorting.cover_finish = PartMesh.Finish.PAINT
	sorting.floor = m.WOOD.lightened(0.12)
	sorting.trim = m.WOOD
	sorting.window = Vector2(3.6, 7.6)
	sorting.skylight = true
	sorting.door = 9.6
	sorting.light = Color(1.0, 0.8, 0.5)
	sorting.energy = 3.0
	Interiors.measure(scenery, sorting)
	sorting.frame = m.sorting_frame(sorting)
	sorting.front = m.winged_front(sorting, (sorting.door + sorting.top()) / 2.0 + 0.6, 1.7)
	sorting.stock = [m.pigeonholes(), m.stamp_press(), m.sack_carts(), m.parcel_belt()]
	Interiors.build(scenery, track, sorting)
	for place: Transform3D in sorting.stocked[1]: # Tampons qui oblitèrent les colis.
		scenery.hover(m.stamp(), place.translated_local(m.STAMP), 0.9, 1.3)
	# Colis qui filent sur le rail du plafond : aller d'un côté de la route, retour de l'autre.
	var loop: Array[Vector3] = []
	for i: int in 14:
		var out := i < 7
		var along := 0.27 + 0.48 * (i if out else 13 - i) / 6.0
		loop.append(Interiors.upright(track.at("Épingle des lanternes", along)) * Vector3(4.6 if out else -4.6, 8.4, 0))
	scenery.railway(loop, m.overhead_rail, m.dock(), 9999.0)
	scenery.travel(m.hung_parcels(), loop, 26.0, 9, 13.0)

	var glass := ShaderMaterial.new()
	glass.shader = preload("res://tracks/tube.gdshader")
	var terminal := Interiors.Room.new("Dernier virage", 0.16, 0.84)
	terminal.floating = true
	terminal.aisle = 6.0
	terminal.bay = 11.0
	terminal.wall_height = 6.6
	terminal.rise = 9.5
	terminal.roof = Interiors.Roof.BARREL
	terminal.open_ends = true
	terminal.glass = glass
	terminal.wall = m.CREAM
	terminal.floor = m.CREAM.darkened(0.12)
	terminal.trim = m.GOLD
	terminal.trim_finish = PartMesh.Finish.METAL
	terminal.window = Vector2(2.2, 5.6)
	Interiors.measure(scenery, terminal)
	terminal.frame = m.terminal_rib(terminal)
	terminal.hanging = m.departures(terminal)
	terminal.front = m.winged_front(terminal, terminal.top() + 1.4, 2.6)
	terminal.stock = [m.waiting_bench(), m.ticket_office(), m.luggage(), m.waiting_bench()]
	Interiors.build(scenery, track, terminal)


## Dirigeable géant dont la route traverse la soute : enveloppe crème et rouge au-dessus, carène dessous, moteurs et empennage.
static func _add_mail_ship(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Vrille du facteur, sortie"
	var m := CourrierModels
	var ship := Interiors.Room.new(AT, 0.1, 0.84)
	ship.floating = true
	ship.aisle = 4.6
	ship.bay = 10.0
	ship.wall_height = 5.6
	ship.rise = 9.5
	ship.roof = Interiors.Roof.BARREL
	ship.open_ends = true
	ship.wall = m.RED
	ship.wall_finish = PartMesh.Finish.PAINT
	ship.ceiling = m.CREAM.darkened(0.06)
	ship.cover = m.CREAM
	ship.cover_finish = PartMesh.Finish.PAINT
	ship.floor = m.WOOD
	ship.trim = m.GOLD
	ship.trim_finish = PartMesh.Finish.METAL
	ship.window = Vector2(2.0, 4.8)
	ship.energy = 2.6
	Interiors.measure(scenery, ship)
	ship.frame = m.airframe(ship)
	ship.hanging = m.cargo_net(ship)
	ship.front = m.winged_front(ship, ship.top() + 1.8, 3.0)
	ship.stock = [m.cargo(), m.pigeonholes(), m.engine_board()]
	Interiors.build(scenery, track, ship)
	var out := ship.half + ship.thickness
	scenery.hull(AT, [[0.03, 2.0, -1.4, -4.0], [0.1, out, -1.2, -7.5], [0.3, out + 1.0, -1.2, -10.5], [0.62, out + 1.0, -1.2, -10.0], [0.84, out, -1.2, -7.0], [0.95, 2.0, -1.4, -4.0]], m.CREAM, PartMesh.Finish.PAINT, 4.5, m.GOLD)
	for i: int in 4:
		var side := 1.0 if i % 2 else -1.0
		var flank := Interiors.upright(track.at(AT, 0.3 if i < 2 else 0.62)) * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * (out + 1.0), 6.5, 0))
		scenery.set_piece(m.flank_engine(), flank)
		scenery.spinning(m.propeller(3.2), flank.translated_local(Vector3(5.0, -4.5, -3.0 * side)), Vector3.BACK, 1.1)
	scenery.set_piece(m.tail_fins(ship), Interiors.upright(track.at(AT, 0.8)))


## Île volante percée d'un tunnel : cascades, fleurs lumineuses et guirlandes de lanternes.
static func _add_grotto(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Virage des îles"
	const FROM := 0.24
	const TO := 0.74
	var m := CourrierModels
	scenery.cave(AT, m.ISLE, 11.5, FROM, TO, 1.2, PartMesh.Finish.MATTE, 5.0, 3.4)
	var span := scenery.span_of(AT)
	var out := span + 12.0
	scenery.hull(AT, [[FROM - 0.03, out * 0.75, -1.3, -5.0], [FROM + 0.08, out, -1.3, -13.0], [0.5, out + 2.0, -1.3, -25.0], [TO - 0.08, out, -1.3, -14.0], [TO + 0.03, out * 0.75, -1.3, -5.0]], m.ISLE.darkened(0.08), PartMesh.Finish.MATTE, 5.0)
	var hollow: Array[Transform3D] = []
	for k: int in 40:
		hollow.append(Interiors.upright(track.at(AT, lerpf(FROM, TO, k / 39.0))))
	scenery.occupy_room(hollow, span + 13.0, 26.0)
	var tops: Array[Transform3D] = []
	var beds: Array[Transform3D] = []
	var strings: Array[Transform3D] = []
	var falls: Array[Transform3D] = []
	for k: int in 7:
		var frame := Interiors.upright(track.at(AT, lerpf(FROM + 0.03, TO - 0.03, k / 6.0)))
		strings.append(frame)
		for side: float in [-1.0, 1.0]:
			tops.append(frame * Transform3D(Basis(Vector3.UP, k * 1.3 + side), Vector3(side * 8.0, 17.4, 0)))
			beds.append(frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (span + 2.4), -0.4, 0)))
			if k in [1, 3, 5]:
				falls.append(frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (span + 9.6), 0, 0)))
	scenery.plant(m.isle_crown(), tops, true, 0.0, true)
	scenery.plant(m.flower_bed(), beds, false, 0.0, true)
	scenery.plant(m.lantern_string(span), strings, false, 0.0, true)
	scenery.plant(m.isle_fall(), falls, false, 0.0, true)
	scenery.set_piece(m.rotunda(), Interiors.upright(track.at(AT, 0.49)).translated(Vector3.UP * 18.2))
	for k: int in 3:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.7, 0.75)
		lamp.light_energy = 3.0
		lamp.omni_range = 22.0
		lamp.position = Interiors.upright(track.at(AT, 0.32 + 0.17 * k)) * Vector3(0, 6.5, 0)
		scenery.parent().add_child(lamp)
