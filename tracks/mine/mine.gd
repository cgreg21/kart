class_name Mine
## Mine de cuivre des cimes : porte aux cornes de bélier, montée des wagonnets, grand viaduc, mur de cuivre et alpages.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.dashes = false
	look.kerb_width = 0.95
	look.barrier = TrackLook.Barrier.LOGS
	look.barrier_height = 1.1
	look.barrier_base = Color(0.55, 0.33, 0.18)
	look.sky_top = Color(0.05, 0.36, 0.86)
	look.sky_horizon = Color(0.68, 0.87, 0.98)
	look.light_from = Vector2(44.0, -40.0)
	look.light_energy = 1.7
	look.fog_color = Color(0.66, 0.82, 0.96)
	look.fog_density = 0.00055
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.27, 0.27, 0.31), 4.0)
	var track := c.track
	track.offroad_color = Color(0.36, 0.6, 0.18)
	track.patch_color = Color(0.45, 0.64, 0.22)
	track.barrier_color = Color(0.72, 0.36, 0.18)
	var yard := c.road.duplicate_style() # Carreau de la mine : gravier au lieu de l'herbe.
	yard.verge = Color(0.4, 0.33, 0.27)
	track.straight("Départ", c.road, 196.7)
	track.turn("Virage des lupins", c.road, 115.0, 82.5)
	track.straight("Porte du bélier", yard, 223.3)
	track.turn("Virage de la cascade", yard, 90.0, 64.8)
	track.straight("Montée des wagonnets", c.elevated, 90.4, 9.0)
	track.turn("Lacet", c.elevated, -200.0, 61.9, 0.0, 4.0)
	track.straight("Grand viaduc", c.elevated, 61.1)
	track.turn("Virage de la scierie", c.elevated, -90.0, 40.5)
	track.straight("Mur de cuivre, montée", c.antigrav, 45.0, 6.0, 75.0)
	track.straight("Mur de cuivre, descente", c.antigrav, 45.0, -6.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 16.0)
	track.straight("Réception", c.road, 88.4)
	track.turn("Virage de l'engrenage", c.elevated, 270.0, 36.9, 0.0, 9.0)
	track.straight("Plateau", c.elevated, 75.2)
	track.platforms("Caillebotis", c.elevated, 3, 24.0, 5.0, 3.0)
	track.straight("Alpages", c.road, 100.3, 0.0, 0.0, 1.2, 2)
	track.turn("Virage des sapins", c.road, 110.0, 42.8)
	track.straight("Haldes", c.road, 104.7)
	track.turn("Dernier virage", c.road, 65.0, 41.8)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(-150.0, -140.0, 105.0, 110.0)]
	track.add_fork("Chevalement", ["Alpages", 0.5, -1.0], ["Haldes", 0.99, 1.0], [["Virage des sapins", 0.4, -23.0, 8.0], ["Haldes", 0.02, 0.0, 10.0]], c.side)
	track.add_fork("Galerie", ["Porte du bélier", 0.05, -1.0], ["Porte du bélier", 0.95, -1.0], [["Porte du bélier", 0.38, -23.0, 6.0, 65.0], ["Porte du bélier", 0.62, -23.0, 6.0, 65.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Chevalement", 0.30, 0.0], ["Chevalement", 0.55, 0.0], ["Chevalement", 0.8, 0.0], ["Départ", 0.72, 3.5], ["Porte du bélier", 0.6, -3.5], ["Grand viaduc", 0.5, 0.0], ["Réception", 0.75, 3.5], ["Alpages", 0.92, 0.0], ["Haldes", 0.5, -3.5]],
			[["Départ", 0.42], ["Montée des wagonnets", 0.5], ["Réception", 0.4], ["Haldes", 0.4], ["Virage des lupins", 0.7]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := MineModels
	scenery.meadow()
	_add_halls(scenery, track)
	Landmarks.new(parent, track, scenery).water(Color(0.12, 0.55, 0.72))
	scenery.supports(["Montée des wagonnets", "Lacet", "Grand viaduc", "Virage de la scierie"], m.pier(m.TIMBER, 9.0))
	scenery.fascia(m.TIMBER, 1.0)
	for section: String in ["Montée des wagonnets", "Grand viaduc", "Lacet", "Virage de la scierie"]:
		scenery.trestle(section, m.TIMBER.lightened(0.08), 9.0, 0.6)
	scenery.posts(m.post(m.TIMBER, m.BRASS, 1.35, 0.55))
	scenery.gate("Haldes", 0.6, m.ram_gate)
	scenery.gate("Départ", 0.92, m.ram_gate)

	# Grandes pièces : la tour aux engrenages, le chevalement, le tunnel de roche, la rame de minerai.
	var shaft := scenery.heart("Virage de l'engrenage")
	scenery.set_piece(m.gear_tower(), Transform3D(Basis.IDENTITY, shaft), 20.0)
	scenery.spinning(m.flat_gear(20.0, m.BRASS), Transform3D(Basis.IDENTITY, shaft + Vector3.UP * 30.0), Vector3.UP, 24.0)
	scenery.spinning(m.flat_gear(14.0, m.COPPER), Transform3D(Basis.IDENTITY, shaft + Vector3.UP * 14.0), Vector3.DOWN, 15.0)
	scenery.set_piece(m.headframe(), Transform3D(Basis(Vector3.UP, 0.8), scenery.heart("Virage des sapins")), 18.0)
	scenery.single(m.level_crossing(24.0), track.at("Alpages", 0.24))
	scenery.hazard(m.ore_train(), "Alpages", 0.24, 0.0, TrackHazard.Motion.PASS, 7.0, 36.0, [AABB(Vector3(-4.4, 0, -1.9), Vector3(8.8, 3.0, 3.8))])

	scenery.landform(m.cliff(), Vector2(-60, -268), 1.15, 42.0, PI)
	scenery.landform(m.cliff(), Vector2(-85, -20), 0.95, 34.0, 0.0)
	scenery.landform(m.cliff(), Vector2(218, -110), 1.0, 34.0, PI / 2.0)
	scenery.landform(m.cliff(), Vector2(70, -245), 0.9, 32.0, PI)
	scenery.landform(m.cliff(), Vector2(-372, -150), 1.1, 38.0, -PI / 2.0)
	for spot: Array in [[Vector3(-22, 26, -258), 0.2, 9.0], [Vector3(-108, 22, -34), -0.1, 8.0], [Vector3(200, 24, -128), PI / 2.0 + 0.1, 9.0], [Vector3(48, 24, -254), -0.2, 7.0]]:
		scenery.spinning(m.gear(spot[2]), Transform3D(Basis(Vector3.UP, spot[1]), spot[0]), Vector3.BACK, 16.0)
		scenery.spinning(m.gear(spot[2] * 0.55, m.COPPER), Transform3D(Basis(Vector3.UP, spot[1]), spot[0] + Basis(Vector3.UP, spot[1]) * Vector3(spot[2] * 1.45, -spot[2] * 0.3, 0)), Vector3.FORWARD, 8.8)

	# Voie de la mine et téléphérique.
	var line: Array[Vector3] = [Vector3(28, 17, 60), Vector3(34, 17, -60), Vector3(60, 17, -170), Vector3(100, 17, -190), Vector3(110, 17, -90), Vector3(110, 17, 20), Vector3(100, 17, 75), Vector3(60, 17, 90)]
	scenery.railway(line, m.viaduct_deck, m.trestle(), 16.0)
	scenery.travel(m.railcar(), line, 44.0, 3, 7.4)
	var rope: Array[Vector3] = [Vector3(-30, 30, 40), Vector3(-32, 33, -140), Vector3(-60, 40, -215), Vector3(-180, 38, -130), Vector3(-240, 32, -40), Vector3(-140, 30, 60)]
	scenery.railway(rope, m.cable, m.cable_mast(), 70.0)
	scenery.travel(m.bucket(), rope, 70.0, 9, 85.0)

	var small := m.workshop(8.0)
	var large := m.workshop(11.5)
	for place: Array in [["Départ", 24.0, [0.3, 0.62]], ["Haldes", 24.0, [0.15, 0.5, 0.85]], ["Haldes", -24.0, [0.3, 0.7]], ["Réception", -26.0, [0.3, 0.55, 0.8]], ["Porte du bélier", 25.0, [0.15]], ["Alpages", -26.0, [0.5]], ["Ligne d'arrivée", -24.0, [0.4]]]:
		var places: Array[float] = []
		places.assign(place[2])
		scenery.along(large if place[1] > 0.0 else small, place[0], place[1], places)
	for place: Array in [["Départ", -16.6], ["Réception", 16.6], ["Haldes", 16.6], ["Haldes", -16.6], ["Porte du bélier", -16.6]]:
		scenery.line(m.rubble_wall(), place[0], place[1], 13.0, 0.05, 0.42)
	scenery.along(SceneryModels.grandstand(m.COPPER), "Départ", 21.0, [0.12])
	scenery.turn_signs("Virage des lupins", -1.0)
	scenery.turn_signs("Virage de l'engrenage", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)

	scenery.around(SceneryModels.mountain(Color(0.42, 0.5, 0.62), Color(0.97, 0.98, 1.0)), 13, 330.0, -4.0, Vector2(0.9, 1.7))
	scenery.around(SceneryModels.hill(Color(0.34, 0.58, 0.26)), 12, 170.0, -5.0, Vector2(0.5, 0.9))
	scenery.border(m.lupin(), 6.0, 14.4, 17.5, 150.0)
	scenery.border(m.lupin(Color(0.85, 0.4, 0.75)), 13.0, 14.4, 18.0, 150.0)
	scenery.border(SceneryModels.rock(m.STONE), 13.0, 15.6, 24.0, 260.0)
	scenery.border(m.ore(), 27.0, 16.0, 21.0, 260.0)
	scenery.border(SceneryModels.pine(), 9.0, 20.0, 36.0)
	scenery.border(SceneryModels.bush(Color(0.3, 0.6, 0.2), Color(1.0, 0.85, 0.3)), 15.0, 15.6, 22.0, 220.0)
	scenery.groves(SceneryModels.pine(), 34, 9, 22.0, 21.0, 110.0)


## Voûte cerclée de cuivre derrière les cornes, galerie de mineurs sous la cascade, halle des forges dans le lacet, scierie en
## haut du viaduc et passerelle couverte du chevalement.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := MineModels
	var vault := Interiors.Room.new("Porte du bélier", 0.43, 0.63)
	vault.aisle = 1.5
	vault.wall_height = 5.0
	vault.rise = 7.5
	vault.roof = Interiors.Roof.BARREL
	vault.thickness = 1.4
	vault.wall = m.STONE
	vault.ceiling = m.STONE.darkened(0.1)
	vault.cover = m.MOSS.darkened(0.12)
	vault.floor = m.STONE.lightened(0.05)
	vault.trim = m.COPPER
	vault.trim_finish = PartMesh.Finish.METAL
	vault.window = Vector2(1.7, 4.2)
	vault.door = 10.5
	Interiors.measure(scenery, vault)
	vault.frame = m.copper_rib(vault)
	vault.front = m.ram_front(vault)
	vault.hanging = m.lamp_wheel(vault)
	Interiors.build(scenery, track, vault)

	_add_gallery(scenery, track)

	var forge := Interiors.Room.new("Lacet", 0.28, 0.66)
	forge.aisle = 5.2
	forge.wall_height = 7.8
	forge.rise = 5.2
	forge.wall = m.BRICK
	forge.ceiling = m.TIMBER.darkened(0.15)
	forge.cover = m.RED_ROOF
	forge.floor = m.STONE.darkened(0.1)
	forge.trim = m.STONE.lightened(0.12)
	forge.window = Vector2(2.6, 6.0)
	forge.door = 8.6
	forge.light = Color(1.0, 0.6, 0.28)
	forge.energy = 4.5
	Interiors.measure(scenery, forge)
	forge.frame = Interiors.timber_frame(forge, m.TIMBER, m.STONE, 0.65)
	forge.hanging = m.forge_crane(forge)
	forge.front = m.forge_front(forge)
	forge.lower = m.arcade(m.BRICK, m.STONE)
	forge.stock = [m.furnace(), m.hammer_bed(), m.copper_stack(), m.anvil()]
	Interiors.build(scenery, track, forge)
	for place: Transform3D in forge.stocked[1]: # Martinets qui battent le cuivre.
		scenery.swaying(m.trip_hammer(), place * Transform3D(Basis.IDENTITY, m.HAMMER_AXLE), Vector3.BACK, 8.0, 1.5)

	var mill := Interiors.Room.new("Virage de la scierie", 0.14, 0.84)
	mill.aisle = 5.2
	mill.wall_height = 7.6
	mill.rise = 4.6
	mill.wall = m.WALL.lightened(0.1)
	mill.ceiling = m.PINE_WOOD
	mill.cover = m.MOSS.darkened(0.2)
	mill.floor = m.PINE_WOOD
	mill.trim = m.PINE_WOOD.lightened(0.15)
	mill.window = Vector2(2.0, 6.0)
	mill.door = 8.4
	mill.square = true
	Interiors.measure(scenery, mill)
	mill.frame = Interiors.timber_frame(mill, m.PINE_WOOD.darkened(0.12), m.STONE, 0.6)
	mill.hanging = m.hung_log(mill)
	mill.front = m.saw_front(mill)
	mill.lower = m.arcade(m.WALL, m.PINE_WOOD)
	mill.stock = [m.saw_bench(), m.log_pile(), m.plank_pile()]
	Interiors.build(scenery, track, mill)
	for place: Transform3D in mill.stocked[0]:
		scenery.spinning(m.saw_blade(1.5), place * Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0.1)), Vector3.BACK, 0.9)

	var bridge := Interiors.Room.new("Chevalement", 0.36, 0.66)
	bridge.aisle = 1.0
	bridge.wall_height = 5.6
	bridge.rise = 2.2
	bridge.thickness = 0.4
	bridge.floating = true
	bridge.wall = m.RED_ROOF
	bridge.wall_finish = PartMesh.Finish.PAINT
	bridge.ceiling = m.TIMBER.lightened(0.1)
	bridge.cover = m.STONE.darkened(0.2)
	bridge.floor = m.TIMBER
	bridge.trim = m.IVORY
	bridge.window = Vector2(1.9, 4.6)
	bridge.door = 6.4
	bridge.square = true
	Interiors.measure(scenery, bridge)
	bridge.frame = m.iron_frame(bridge)
	bridge.hanging = m.ore_belt(bridge)
	Interiors.build(scenery, track, bridge)


## Galerie des mineurs : cadres de bois, voie de garage et ses wagonnets, cristaux de cuivre qui éclairent la roche.
static func _add_gallery(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Virage de la cascade"
	var m := MineModels
	scenery.cave(AT, m.STONE.lerp(m.TIMBER, 0.45), 12.0, 0.08, 0.9, 1.1, PartMesh.Finish.MATTE, 5.0, 3.6)
	var span := scenery.span_of(AT)
	var frames: Array[Transform3D] = []
	for k: int in 11:
		frames.append(Interiors.upright(track.at(AT, 0.1 + 0.078 * k)))
	var hollow: Array[Transform3D] = []
	for k: int in 60:
		hollow.append(Interiors.upright(track.at(AT, 0.05 + 0.88 * k / 59.0)))
	scenery.occupy_room(hollow, span + 8.0, 16.0)
	scenery.plant(m.timber_set(span), frames, false, 0.0, true)
	var rails: Array[Transform3D] = []
	var floors: Array[Transform3D] = []
	var wagons: Array[Transform3D] = []
	var clusters: Array[Array] = [[], [], []]
	for k: int in 30:
		var frame := Interiors.upright(track.at(AT, 0.1 + 0.78 * (k + 0.5) / 30.0))
		rails.append(frame * Transform3D(Basis.IDENTITY, Vector3(span + 2.5, 0.0, 0)))
		floors.append(frame * Transform3D(Basis(Vector3.UP, PI), Vector3(-span - 2.5, 0.0, 0)))
		if k % 7 in [2, 3]:
			wagons.append(rails[-1])
		elif k % 7 == 5:
			clusters[k % 3].append(frame * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(span + 4.6, -0.4, 0)))
		if k % 2 == 0:
			clusters[k / 2 % 3].append(frame * Transform3D(Basis(Vector3.UP, k * 1.7), Vector3(-span - 3.0, -0.4, 0)))
	scenery.plant(m.rail_bed(3.9), rails, false, 0.0, true)
	scenery.plant(m.ballast(3.9), floors, false, 0.0, true)
	scenery.plant(m.ore_wagon(), wagons, false, 0.0, true)
	for kind: int in 3:
		var places: Array[Transform3D] = []
		places.assign(clusters[kind])
		scenery.plant(m.crystals(kind), places, false, 0.0, true)
	for k: int in 5:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.56, 0.2)
		lamp.light_energy = 3.4
		lamp.omni_range = 20.0
		lamp.position = Interiors.upright(track.at(AT, 0.16 + 0.165 * k)) * Vector3((span + 1.0) * (1.0 if k % 2 == 0 else -1.0), 4.5, 0)
		scenery.parent().add_child(lamp)
