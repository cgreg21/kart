class_name Pirates
## Port pirate sous l'orage : conteneurs, portiques, coque du vaisseau en antigravité, saut de la planche et envol du navire.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.5
	look.wetness = 0.85
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.ROPE
	look.barrier_height = 1.05
	look.barrier_base = Color(0.42, 0.4, 0.39)
	look.barrier_light = PiratesModels.ROPE
	look.paved_ground = true
	look.sky_top = Color(0.17, 0.19, 0.28)
	look.sky_horizon = Color(0.88, 0.48, 0.32)
	look.sky_ground = Color(0.18, 0.18, 0.22)
	look.cloud_color = Color(0.5, 0.4, 0.44)
	look.cloud_shadow = Color(0.18, 0.19, 0.27)
	look.cloud_edge = 0.4
	look.sun_place = Vector2(6.0, 35.0)
	look.sun_size = 3.0
	look.sun_halo = 0.6
	look.sun_spread = 26.0
	look.light_from = Vector2(28.0, 35.0)
	look.light_color = Color(1.0, 0.76, 0.56)
	look.light_energy = 1.35
	look.ambient_color = Color(0.56, 0.58, 0.76)
	look.ambient_energy = 0.78
	look.fog_color = Color(0.5, 0.38, 0.4)
	look.fog_density = 0.0011
	look.fog_sky = 0.05
	look.lamps = 1.0
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.2, 0.2, 0.23), 2.5)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.4, 0.38, 0.38)
	track.patch_color = Color(0.33, 0.32, 0.34)
	track.barrier_color = PiratesModels.RUST
	track.straight("Départ", c.road, 182.2)
	track.turn("Virage des conteneurs", c.road, 100.0, 51.9)
	track.straight("Sous le portique", c.road, 244.9)
	track.turn("Virage des chaînes", c.road, 60.0, 42.0)
	track.straight("Quai des tempêtes", c.road, 245.4, 0.0, 0.0, 1.4, 2)
	track.turn("Épingle du vaisseau", c.road, -180.0, 36.0, 10.0)
	track.straight("Passerelle", c.elevated, 57.7, 9.0)
	track.straight("Pont du galion", c.elevated, 98.2)
	track.leap("Planche", c.ramp, 30.0, 4.0, 14.0)
	track.gap(4.0, 9.0)
	track.straight("Retombée", c.road, 119.5)
	track.turn("Virage de la grue", c.elevated, 255.0, 34.0, 0.0, 9.0)
	track.straight("Montée du navire", c.elevated, 97.2, 3.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 15.0)
	track.straight("Réception", c.road, 146.0)
	track.turn("Virage des barils", c.road, -60.0, 41.2)
	track.straight("Entrepôts", c.road, 72.0)
	track.turn("Virage des caisses", c.road, 65.0, 38.7)
	track.straight("Digue", c.road, 90.1)
	track.turn("Dernier virage", c.road, 120.0, 47.2)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(24.0, -205.0, 110.0, 285.0), Rect2(264.0, -120.0, 165.0, 295.0)]
	track.add_fork("Vergues", ["Sous le portique", 0.03, -1.0], ["Sous le portique", 0.94, 1.0, 5.6], [["Sous le portique", 0.4, -21.0, 7.0], ["Sous le portique", 0.7, 0.0, 8.0]], c.side, [[92.0, 2.0, 12.0]])
	track.add_fork("Conteneurs", ["Réception", 0.5, 1.0], ["Digue", 0.97, -1.0], [["Virage des barils", 0.45, 23.0, 8.0], ["Entrepôts", 0.5, 0.0, 10.0], ["Virage des caisses", 0.6, -22.0, 9.0]], c.side)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Conteneurs", 0.25, 0.0], ["Conteneurs", 0.5, 0.0], ["Conteneurs", 0.72, 0.0], ["Départ", 0.72, 3.5], ["Quai des tempêtes", 0.92, 0.0], ["Retombée", 0.6, 3.5], ["Réception", 0.6, 0.0], ["Entrepôts", 0.6, -3.5], ["Digue", 0.7, 3.5]],
			[["Départ", 0.42], ["Sous le portique", 0.5], ["Retombée", 0.35], ["Entrepôts", 0.25], ["Digue", 0.4]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := PiratesModels
	scenery.island(70.0, Color(0.38, 0.36, 0.36), Color(0.05, 0.2, 0.27), Color(0.16, 0.4, 0.42))
	Landmarks.new(parent, track, scenery).water(Color(0.06, 0.3, 0.34))
	scenery.supports([], m.pier(m.RUST.darkened(0.2), 9.0))
	scenery.fascia(m.RUST.darkened(0.1), 1.0, PartMesh.Finish.PAINT)
	_add_halls(scenery, track)
	scenery.posts(m.mooring_post())
	for place: Array in [["Départ", 0.32], ["Sous le portique", 0.5]]:
		scenery.gate(place[0], place[1], m.gantry_crane)

	# Grandes pièces : le galion dont la route traverse le pont, la grue au cœur de la spirale, les tentacules du quai.
	scenery.hull("Pont du galion", [[0.0, 2.0, -0.8, -5.0], [0.1, 8.6, -0.7, -9.5], [0.35, 12.4, -0.6, -11.8], [0.8, 12.6, -0.6, -11.8], [1.0, 10.6, -0.6, -10.5]], m.BLACK.lightened(0.06), PartMesh.Finish.PAINT, 3.0, m.RED)
	for place: float in [0.22, 0.52, 0.82]:
		scenery.gate("Pont du galion", place, m.rigging)
	var crane := Transform3D(Basis(Vector3.UP, 0.9), scenery.heart("Virage de la grue"))
	scenery.set_piece(m.tower_crane(), crane, 14.0)
	scenery.swaying(m.hung_container(16.0, m.COLORS[2]), crane.translated_local(Vector3(0, 48.6, -15.0)), Vector3.RIGHT, 7.0, 5.0)
	for i: int in 3:
		scenery.hazard(m.tentacle(), "Quai des tempêtes", 0.24 + 0.2 * i, 0.0, TrackHazard.Motion.DROP, 4.6, 8.0, [AABB(Vector3(-1.0, 0, -1.8), Vector3(11.4, 2.6, 3.4))], i * 0.3, 0.0, i % 2 == 1)
	scenery.hazard(m.hung_container(12.6), "Départ", scenery.gate("Départ", 0.8, m.gantry_crane), 0.0, TrackHazard.Motion.CROSS, 5.4, 5.6, [AABB(Vector3(-1.4, -12.6, -3.0), Vector3(2.8, 2.7, 6.0))], 0.0, 12.9)

	# Vaisseaux au mouillage dans les deux bassins, un troisième au large.
	var ship := m.ship()
	for spot: Array in [[Vector3(58, -2.2, -62), 0.12, 1.0], [Vector3(104, -2.2, 30), PI + 0.3, 0.75], [Vector3(300, -2.2, -40), -0.2, 1.05], [Vector3(372, -2.2, 90), PI * 0.8, 0.9], [Vector3(-130, -2.2, -60), 0.3, 1.2]]:
		scenery.hover(ship, Transform3D(Basis(Vector3.UP, spot[1]).scaled(Vector3.ONE * spot[2]), spot[0]), 0.7, 7.0 + float(spot[2]))
	scenery.landform(SceneryModels.lighthouse(), Vector2(205, 60), 1.3, 16.0)
	scenery.landform(SceneryModels.lighthouse(), Vector2(520, -210), 1.5, 18.0)

	var stacks: Array[Mesh] = [m.stack(), m.stack(1), m.stack(2)]
	for i: int in 9:
		var place: Array = [["Départ", -19.0, 0.02], ["Virage des conteneurs", -19.5, 0.0], ["Sous le portique", -19.0, 0.0], ["Virage des chaînes", -19.5, 0.1], ["Entrepôts", 19.0, 0.0], ["Digue", 19.0, 0.0], ["Digue", -19.0, 0.0], ["Réception", -19.0, 0.0], ["Virage des barils", -19.5, 0.0]][i]
		scenery.line(stacks[i % 3], place[0], place[1], 34.0, place[2])
	for place: Array in [["Départ", -23.0], ["Entrepôts", -23.0], ["Digue", -23.0], ["Ligne d'arrivée", -23.0], ["Retombée", -23.0]]:
		scenery.line(m.warehouse(), place[0], place[1], 42.0, 0.25, 1.0)
	for place: Array in [["Départ", 17.0], ["Quai des tempêtes", 17.0], ["Réception", 17.0], ["Digue", 17.5]]:
		scenery.line(m.giant_chain(), place[0], place[1], 30.0)
	scenery.along(SceneryModels.grandstand(m.RED), "Ligne d'arrivée", 20.0, [0.4, 0.85])
	for place: Array in [["Départ", 13.6], ["Départ", -13.6], ["Quai des tempêtes", -13.6], ["Retombée", 13.6], ["Réception", 13.6], ["Entrepôts", 13.6], ["Digue", -13.6], ["Digue", 13.6]]:
		scenery.line(m.flag(), place[0], place[1], 37.0)
	scenery.turn_signs("Virage des conteneurs", 1.0)
	scenery.turn_signs("Virage de la grue", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)

	scenery.border(m.crate(m.TIMBER.lightened(0.15), m.TIMBER), 13.0, 14.6, 18.0, 220.0)
	scenery.border(m.barrels(m.TIMBER.lightened(0.05), m.IRON.lightened(0.2)), 11.0, 14.2, 18.0, 200.0)
	scenery.border(m.net(), 47.0, 17.2, 19.0, 300.0)
	scenery.border(stacks[1], 41.0, 27.0, 36.0)
	scenery.scatter(stacks, 40.0, 33.0, 25.0, Vector2(0.9, 1.1), 0.0, true)
	scenery.around(SceneryModels.hill(Color(0.24, 0.24, 0.3)), 8, 420.0, -8.0, Vector2(0.8, 1.5))


## Taverne dans le virage des conteneurs, épave retournée au bout du quai, cabine du capitaine avant l'envol, conteneurs
## percés sur l'autre route et grotte au trésor sous un crâne de pierre.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := PiratesModels
	var tavern := Interiors.Room.new("Virage des conteneurs", 0.12, 0.88)
	tavern.aisle = 5.2
	tavern.wall_height = 7.4
	tavern.rise = 5.0
	tavern.wall = Color(0.62, 0.5, 0.38)
	tavern.ceiling = m.TIMBER.darkened(0.15)
	tavern.cover = Color(0.3, 0.33, 0.38)
	tavern.floor = m.TIMBER.lightened(0.05)
	tavern.trim = m.TIMBER.darkened(0.2)
	tavern.window = Vector2(2.6, 5.8)
	tavern.door = 8.2
	tavern.light = m.LIGHT
	tavern.energy = 4.5
	Interiors.measure(scenery, tavern)
	tavern.frame = Interiors.timber_frame(tavern, m.TIMBER, Color(0.42, 0.4, 0.4), 0.6)
	tavern.front = m.tavern_front(tavern)
	tavern.stock = [m.bar(), m.tavern_table(), m.keg_rack(), m.hearth()]
	Interiors.build(scenery, track, tavern)
	for i: int in 7: # Lustres en roue de gouvernail, qui se balancent.
		var hook := Interiors.upright(track.at("Virage des conteneurs", 0.17 + 0.11 * i)).translated(Vector3.UP * (tavern.top() - 0.5))
		scenery.swaying(m.wheel_lamp(tavern.top() - 8.4), hook, Vector3.BACK, 5.0, 3.4 + 0.3 * (i % 3))

	var wreck := Interiors.Room.new("Quai des tempêtes", 0.73, 0.97)
	wreck.aisle = 5.0
	wreck.bay = 8.0
	wreck.wall_height = 5.0
	wreck.rise = 9.0
	wreck.roof = Interiors.Roof.GOTHIC
	wreck.thickness = 0.9
	wreck.open_ends = true
	wreck.wall = m.WRECK.darkened(0.1)
	wreck.ceiling = m.WRECK
	wreck.cover = m.BLACK.lightened(0.08)
	wreck.floor = m.WRECK.lightened(0.05)
	wreck.trim = m.RED
	wreck.trim_finish = PartMesh.Finish.PAINT
	wreck.window = Vector2(1.9, 3.8)
	wreck.skylight = true
	wreck.light = m.LIGHT
	wreck.energy = 3.4
	Interiors.measure(scenery, wreck)
	wreck.frame = m.hull_rib(wreck)
	wreck.hanging = m.hold_nets(wreck)
	wreck.front = m.wreck_front(wreck)
	wreck.stock = [m.cannon(), m.treasure(), m.barrel_pile(), m.cannon(), m.sea_chests()]
	Interiors.build(scenery, track, wreck)

	var cabin := Interiors.Room.new("Montée du navire", 0.1, 0.86)
	cabin.floating = true
	cabin.aisle = 4.4
	cabin.bay = 8.0
	cabin.wall_height = 6.8
	cabin.rise = 2.8
	cabin.roof = Interiors.Roof.CHAMFER
	cabin.wall = m.RED.darkened(0.25)
	cabin.ceiling = m.TIMBER
	cabin.cover = m.BLACK.lightened(0.05)
	cabin.floor = m.TIMBER.lightened(0.08)
	cabin.trim = m.GOLD
	cabin.trim_finish = PartMesh.Finish.METAL
	cabin.window = Vector2(2.2, 5.6)
	cabin.door = 7.8
	cabin.light = m.LIGHT
	cabin.energy = 4.0
	Interiors.measure(scenery, cabin)
	cabin.frame = m.gilded_rib(cabin)
	cabin.hanging = m.chandelier(cabin)
	cabin.front = m.stern_front(cabin)
	cabin.stock = [m.map_table(), m.bookcase(), m.treasure(), m.weapon_rack()]
	Interiors.build(scenery, track, cabin)

	for i: int in 3:
		var box := Interiors.Room.new("Conteneurs", 0.24 + 0.17 * i, 0.35 + 0.17 * i)
		box.floating = true
		box.aisle = 0.7
		box.bay = 6.0
		box.wall_height = 6.6
		box.rise = 0.3
		box.roof = Interiors.Roof.FLAT
		box.thickness = 0.35
		box.open_ends = true
		box.wall = m.COLORS[[0, 2, 1][i]]
		box.wall_finish = PartMesh.Finish.PAINT
		box.ceiling = box.wall.darkened(0.15)
		box.ceiling_finish = PartMesh.Finish.PAINT
		box.cover = box.wall
		box.cover_finish = PartMesh.Finish.PAINT
		box.floor = m.TIMBER
		box.trim = box.wall.darkened(0.25)
		box.trim_finish = PartMesh.Finish.PAINT
		box.window = Vector2.ZERO
		box.light = m.LIGHT
		box.energy = 3.4
		Interiors.measure(scenery, box)
		box.hanging = m.corrugation(box)
		box.front = m.container_doors(box)
		Interiors.build(scenery, track, box)

	_add_grotto(scenery, track)


## Grotte au trésor : or en tas, bassins qui luisent, squelettes, et un crâne de pierre au-dessus de chaque bouche.
static func _add_grotto(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Dernier virage"
	const FROM := 0.1
	const TO := 0.86
	var m := PiratesModels
	scenery.cave(AT, m.ROCK, 11.5, FROM, TO, 1.2, PartMesh.Finish.MATTE, 5.0, 4.0)
	var span := scenery.span_of(AT)
	var hollow: Array[Transform3D] = []
	for k: int in 60:
		hollow.append(Interiors.upright(track.at(AT, lerpf(FROM - 0.03, TO + 0.03, k / 59.0))))
	scenery.occupy_room(hollow, span + 13.0, 20.0)
	var places: Array[Array] = [[], [], [], []]
	for k: int in 11:
		var frame := Interiors.upright(track.at(AT, lerpf(FROM + 0.03, TO - 0.03, k / 10.0)))
		for side: float in [-1.0, 1.0]:
			places[(k + (2 if side > 0.0 else 0)) % 4].append(frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (span + 2.6), -0.2, 0)))
	var kinds: Array[Mesh] = [m.gold_heap(), m.glow_pool(), m.castaway(), m.torch_rock()]
	for kind: int in 4:
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		scenery.plant(kinds[kind], spots, false, 0.0, true)
	var teeth: Array[Transform3D] = []
	for k: int in 12:
		teeth.append(Interiors.upright(track.at(AT, lerpf(FROM + 0.05, TO - 0.05, k / 11.0))) * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(sin(k * 2.3) * 6.0, 11.4, 0)))
	scenery.plant(m.stalactites(), teeth, false, 0.0, true)
	scenery.set_piece(m.stone_skull(), Interiors.upright(track.at(AT, FROM - 0.005)))
	scenery.set_piece(m.stone_skull(), Interiors.upright(track.at(AT, TO + 0.005)).rotated_local(Vector3.UP, PI))
	for k: int in 6:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.25, 0.95, 0.75) if k % 2 else Color(1.0, 0.7, 0.25)
		lamp.light_energy = 3.6
		lamp.omni_range = 20.0
		lamp.position = Interiors.upright(track.at(AT, lerpf(FROM + 0.08, TO - 0.08, k / 5.0))) * Vector3((span + 0.8) * (1.0 if k % 2 else -1.0), 3.6, 0)
		scenery.parent().add_child(lamp)
