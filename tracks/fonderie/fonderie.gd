class_name Fonderie
## Fonderie volcanique : coulées de métal au bord de la route, saut par-dessus la lave, pont métallique et volcan en éruption.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.7
	look.wetness = 0.12
	look.dashes = false
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.MESH
	look.barrier_height = 1.2
	look.barrier_glow = 2.0
	look.barrier_base = Color(0.33, 0.28, 0.29)
	look.barrier_accent = Color(1.0, 0.36, 0.03)
	look.barrier_light = FonderieModels.SAFETY
	look.sky_top = Color(0.36, 0.22, 0.42)
	look.sky_horizon = Color(1.0, 0.56, 0.26)
	look.sky_ground = Color(0.3, 0.13, 0.1)
	look.cloud_color = Color(0.98, 0.55, 0.4)
	look.cloud_shadow = Color(0.5, 0.24, 0.3)
	look.cloud_edge = 0.47
	look.sun_place = Vector2(8.0, 62.0)
	look.sun_size = 3.6
	look.sun_halo = 0.6
	look.sun_spread = 26.0
	look.light_from = Vector2(27.0, 62.0)
	look.light_color = Color(1.0, 0.8, 0.58)
	look.light_energy = 1.6
	look.ambient_color = Color(0.62, 0.48, 0.66)
	look.ambient_energy = 0.7
	look.fog_color = Color(0.72, 0.36, 0.34)
	look.fog_density = 0.0008
	look.fog_sky = 0.05
	look.lamps = 1.0
	look.weather = TrackLook.Weather.EMBERS
	look.weather_color = Color(1.0, 0.45, 0.1)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 18.0, Color(0.21, 0.2, 0.23), 3.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.25, 0.18, 0.17)
	track.patch_color = Color(0.33, 0.22, 0.18)
	track.barrier_color = Color(1.0, 0.42, 0.05)
	track.straight("Départ", c.road, 144.0)
	track.turn("Virage des creusets", c.road, -65.0, 44.0)
	track.straight("Coulée", c.road, 48.0)
	track.turn("Virage des basaltes", c.road, -95.0, 36.0)
	track.leap("Saut de lave", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", c.road, 52.8)
	track.turn("Épingle du four", c.road, 165.0, 34.0, 12.0)
	track.straight("Rampe du pont", c.elevated, 55.0, 9.0)
	track.straight("Pont métallique", c.elevated, 40.4)
	track.turn("Virage du haut fourneau", c.elevated, 105.0, 75.0, 0.0, 3.0)
	track.straight("Vrille de lave", c.antigrav, 115.0, 0.0, 360.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(14.0, 15.0)
	track.straight("Réception", c.road, 199.5)
	track.turn("Virage du volcan", c.elevated, 460.0, 63.0, 0.0, 16.0)
	track.straight("Cratère", c.elevated, 31.3)
	track.platforms("Coulées", c.elevated, 4, 24.0, 5.0, 4.0)
	track.straight("Champ de basalte", c.road, 81.3)
	track.turn("Esse des tuyaux", c.road, 90.0, 38.4)
	track.straight("Laminoir", c.road, 102.8)
	track.turn("Dernier virage", c.road, 60.0, 40.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(45.0, -178.0, 150.0, 205.0), Rect2(-222.0, -152.0, 97.0, 84.0), Rect2(-165.0, -139.0, 92.0, 26.0)]
	track.add_fork("Passerelle", ["Champ de basalte", 0.1, 1.0], ["Laminoir", 0.99, -1.0], [["Esse des tuyaux", 0.05, 24.0, 7.0], ["Laminoir", 0.05, 0.0, 9.0]], c.side)
	track.add_fork("Mur du four", ["Départ", 0.1, 1.0], ["Coulée", 0.95, 1.0], [["Départ", 0.72, 21.0, 6.0, -65.0], ["Virage des creusets", 0.55, 21.0, 7.0, -65.0]], c.wall)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Mur du four", 0.40, 0.0], ["Départ", 0.72, 3.5], ["Retombée", 0.5, 0.0], ["Réception", 0.7, -3.5], ["Champ de basalte", 0.4, 3.5], ["Laminoir", 0.5, -3.5]],
			[["Départ", 0.42], ["Pont métallique", 0.5], ["Champ de basalte", 0.15], ["Champ de basalte", 0.75], ["Laminoir", 0.2]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := FonderieModels
	scenery.meadow()
	scenery.supports([], m.pier(m.STEEL.lightened(0.12), 9.0))
	scenery.fascia(m.STEEL, 1.2, PartMesh.Finish.PAINT)
	scenery.truss("Rampe du pont", 4.6, m.STEEL.lightened(0.04), 7.0, 0.6)
	scenery.truss("Pont métallique", 4.6, m.STEEL.lightened(0.04), 7.0, 0.6)
	scenery.posts(m.post(m.STEEL.lightened(0.1), m.IRON, 1.4, 0.5, PartMesh.Finish.PAINT))
	var lava := ShaderMaterial.new()
	lava.shader = preload("res://tracks/lava.gdshader")
	lava.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	Landmarks.new(parent, track, scenery).water(Color.ORANGE, lava)

	# Grandes pièces : le volcan que la route gravit, le tunnel de lave, les marteaux-pilons et les geysers.
	var crater := scenery.heart("Virage du volcan")
	scenery.set_piece(m.volcano(), Transform3D(Basis.IDENTITY.scaled(Vector3(0.66, 0.9, 0.66)), crater), 44.0)
	scenery.single(m.smoke(Color(0.42, 0.24, 0.24), 95.0), Transform3D(Basis.IDENTITY, crater + Vector3.UP * 50.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 2:
		var frame := scenery.gate("Réception", 0.4 + 0.22 * i, m.press_frame)
		for side: float in [-1.0, 1.0]:
			scenery.hazard(m.press(), "Réception", frame, side * 4.4, TrackHazard.Motion.DROP, 4.4, 7.5, [AABB(Vector3(-3.2, 0, -2.3), Vector3(6.4, 3.0, 4.6))], i * 0.25 + (0.5 if side > 0.0 else 0.0))
	for i: int in 3:
		scenery.hazard(m.geyser(), "Champ de basalte", 0.45 + 0.2 * i, [4.0, -4.0, 1.0][i], TrackHazard.Motion.JET, 3.8, 9.0, [AABB(Vector3(-1.5, 0, -1.5), Vector3(3.0, 9.0, 3.0))], i * 0.33)

	_add_caverns(scenery, track)
	_add_halls(scenery, track) # Après les marteaux-pilons, que la halle abrite.

	scenery.around(m.volcano(), 5, 320.0, 0.0, Vector2(1.8, 3.2))
	scenery.around(SceneryModels.mountain(Color(0.24, 0.15, 0.2), Color(0.34, 0.2, 0.22)), 12, 420.0, -4.0, Vector2(0.8, 1.5))
	var fall := m.cascade(m.ROCK.lightened(0.05), m.LAVA, 18.0, 20.0, Color.TRANSPARENT, PartMesh.Finish.MOLTEN)
	for spot: Array in [[Vector2(-212, -108), PI / 2.0, 1.0], [Vector2(60, 34), 0.0, 0.8], [Vector2(180, 32), 0.3, 0.8]]:
		scenery.landform(fall, spot[0], spot[2], 13.0, spot[1])

	scenery.along(m.ladle(), "Départ", -23.0, [0.3, 0.78])
	scenery.along(m.ladle(), "Coulée", 23.0, [0.5])
	scenery.along(m.ladle(), "Retombée", -24.0, [0.62])
	scenery.along(m.ladle(), "Laminoir", 23.0, [0.35, 0.75])
	scenery.along(m.ladle(), "Champ de basalte", -23.0, [0.55])
	scenery.along(m.furnace(), "Départ", -28.0, [0.54])
	scenery.along(m.furnace(), "Départ", 27.0, [0.75])
	scenery.along(m.furnace(), "Réception", -28.0, [0.25, 0.75])
	scenery.along(m.furnace(), "Laminoir", -28.0, [0.1, 0.6])
	scenery.along(m.mill(), "Départ", 25.0, [0.44])
	scenery.along(m.mill(), "Champ de basalte", -24.0, [0.2, 0.85])
	scenery.along(m.mill(), "Laminoir", -24.0, [0.36, 0.85])
	scenery.along(SceneryModels.grandstand(m.SAFETY), "Départ", 20.0, [0.12, 0.26])
	for place: Array in [["Départ", 0.62], ["Retombée", 0.35], ["Champ de basalte", 0.35], ["Champ de basalte", 0.9], ["Laminoir", 0.55]]:
		scenery.gate(place[0], place[1], m.hazard_gate)
	scenery.railway([Vector3(-22, 14, -20), Vector3(-26, 14, -110), Vector3(-62, 14, -142), Vector3(-84, 14, -100), Vector3(-80, 14, 0), Vector3(-60, 14, 60), Vector3(-26, 14, 60)] as Array[Vector3], m.orange_pipe, m.pipe_stand(), 18.0)
	scenery.railway([Vector3(215, 13, 60), Vector3(250, 13, 40), Vector3(262, 13, 90), Vector3(225, 13, 150), Vector3(120, 13, 146), Vector3(60, 13, 90), Vector3(130, 13, 90)] as Array[Vector3], m.orange_pipe, m.pipe_stand(), 18.0)

	var tall := m.columns(12, 8.0)
	var low := m.columns(9, 3.6)
	for place: Array in [["Champ de basalte", 17.5], ["Virage du volcan", 17.5], ["Virage des basaltes", 17.5], ["Retombée", 17.5], ["Ligne d'arrivée", 17.5], ["Départ", 17.5], ["Virage du volcan", -17.5], ["Esse des tuyaux", -17.5], ["Dernier virage", -17.5]]:
		scenery.line(low, place[0], place[1], 9.0)
	scenery.border(tall, 18.0, 21.0, 32.0)
	scenery.border(low, 9.0, 16.0, 23.0, 260.0)
	scenery.border(m.ingots(), 33.0, 15.4, 17.0, 220.0)
	scenery.groves(tall, 26, 6, 16.0, 22.0, 80.0)
	scenery.scatter([m.furnace(), m.mill()] as Array[Mesh], 62.0, 38.0, 60.0, Vector2(0.9, 1.3), 0.0, true)
	scenery.turn_signs("Virage des creusets", -1.0)
	scenery.turn_signs("Dernier virage", 1.0)


## Conduit de basalte dans l'épingle du four et tunnel de lave dans le flanc du volcan.
static func _add_caverns(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := FonderieModels
	_line_cavern(scenery, track, "Épingle du four", 0.12, 0.88, 13.0, m.BASALT.darkened(0.12), Color(1.0, 0.62, 0.35), [m.basalt_wall()], 9.0)
	_line_cavern(scenery, track, "Virage du volcan", 0.37, 0.6, 12.0, m.ROCK.lightened(0.06), Color(1.0, 0.42, 0.14), [m.lava_fall(), m.ember_bed(), m.ember_bed()], 10.0)
	var ceiling := m.basalt_ceiling(scenery.span_of("Épingle du four") + 1.0)
	var spots: Array[Transform3D] = []
	for k: int in 13:
		spots.append(Interiors.upright(track.at("Épingle du four", lerpf(0.15, 0.85, k / 12.0))).translated(Vector3.UP * 12.6))
	scenery.plant(ceiling, spots, false, 0.0, true)
	var drips: Array[Transform3D] = []
	for k: int in 14:
		drips.append(Interiors.upright(track.at("Virage du volcan", lerpf(0.385, 0.585, k / 13.0))) * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(sin(k * 2.3) * 7.0, 11.7, 0)))
	scenery.plant(m.lava_drips(), drips, false, 0.0, true)


## Creuse une caverne, borde ses deux parois de `kinds`, éclaire et encadre ses bouches.
static func _line_cavern(scenery: Scenery, track: RibbonBuilder, section: String, from: float, to: float, height: float, rock: Color, light: Color, kinds: Array[Mesh], spacing: float) -> void:
	const ASIDE := 4.2
	scenery.cave(section, rock, height, from, to, 1.1, PartMesh.Finish.MATTE, 5.0, ASIDE)
	var span := scenery.span_of(section)
	var long := 0.0
	for k: int in 60: # Longueur réelle, le long de la route.
		long += track.at(section, lerpf(from, to, k / 60.0)).origin.distance_to(track.at(section, lerpf(from, to, (k + 1) / 60.0)).origin)
	var hollow: Array[Transform3D] = []
	for k: int in 60:
		hollow.append(Interiors.upright(track.at(section, lerpf(from - 0.01, to + 0.01, k / 59.0))))
	scenery.occupy_room(hollow, span + 13.0, height + 9.0)
	var count := roundi(long / spacing)
	var places: Array[Array] = []
	for kind: Mesh in kinds:
		places.append([])
	for k: int in count:
		var sample := track.at(section, lerpf(from, to, (k + 0.5) / count))
		var frame := Interiors.upright(sample)
		for side: float in [-1.0, 1.0]:
			frame.origin = sample * Vector3(-side * (span + 3.0), 0, 0) # Suit le dévers ; l'axe X du tracé est opposé à celui du repère d'aplomb.
			places[(k + (1 if side > 0.0 else 0)) % kinds.size()].append(frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO))
	for kind: int in kinds.size():
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		scenery.plant(kinds[kind], spots, false, 0.0, true)
	for k: int in range(0, count, 2):
		var lamp := OmniLight3D.new()
		lamp.light_color = light
		lamp.light_energy = 5.0
		lamp.omni_range = 26.0
		lamp.position = track.at(section, lerpf(from, to, (k + 0.5) / count)).origin + Vector3.UP * 6.5
		scenery.parent().add_child(lamp)
	for along: float in [from, to]:
		var face := Interiors.upright(track.at(section, along))
		if along > from:
			face = face.rotated_local(Vector3.UP, PI)
		scenery.set_piece(FonderieModels.cavern_mouth(span + 0.6, height, maxf(face.origin.y, 0.0)), face)


## Haut fourneau, halle de coulée, galerie du convoyeur et train de laminage.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := FonderieModels
	const PAINT := PartMesh.Finish.PAINT
	var furnace := Interiors.Room.new("Virage du haut fourneau", 0.14, 0.6)
	furnace.aisle = 5.6
	furnace.bay = 9.5
	furnace.wall_height = 7.0
	furnace.rise = 6.4
	furnace.roof = Interiors.Roof.BARREL
	furnace.thickness = 1.0
	furnace.wall = m.BRICK
	furnace.ceiling = m.BRICK.darkened(0.12)
	furnace.cover = m.STEEL.lightened(0.05)
	furnace.cover_finish = PAINT
	furnace.floor = m.STEEL.lightened(0.05)
	furnace.trim = m.IRON.lightened(0.08)
	furnace.trim_finish = PartMesh.Finish.METAL
	furnace.window = Vector2.ZERO
	furnace.door = 9.4
	furnace.light = Color(1.0, 0.5, 0.2)
	furnace.energy = 5.0
	Interiors.measure(scenery, furnace)
	furnace.frame = m.furnace_frame(furnace)
	furnace.hanging = m.furnace_bay(furnace, furnace.bay)
	furnace.front = m.furnace_front(furnace)
	furnace.lower = m.furnace_base()
	furnace.stock = [m.hearth(), m.coke_hopper()]
	Interiors.build(scenery, track, furnace)
	var crown := Interiors.upright(track.at("Virage du haut fourneau", 0.37)).translated(Vector3.UP * (furnace.top() - 0.6))
	scenery.single(m.furnace(), crown)

	var hall := Interiors.Room.new("Réception", 0.27, 0.67)
	hall.aisle = 7.0
	hall.bay = 11.0
	hall.wall_height = 15.0
	hall.rise = 9.6
	hall.roof = Interiors.Roof.BARREL
	hall.wall = m.TIN
	hall.wall_finish = PAINT
	hall.ceiling = m.TIN.darkened(0.2)
	hall.ceiling_finish = PAINT
	hall.cover = m.RUST
	hall.cover_finish = PAINT
	hall.floor = m.STEEL.lightened(0.08)
	hall.trim = m.STEEL
	hall.trim_finish = PAINT
	hall.window = Vector2(9.4, 13.4)
	hall.skylight = true
	hall.door = 13.0
	hall.square = true
	hall.light = Color(1.0, 0.62, 0.32)
	hall.energy = 5.0
	Interiors.measure(scenery, hall)
	hall.frame = m.hall_frame(hall)
	hall.hanging = m.hall_bay(hall, hall.bay)
	hall.front = m.hall_front(hall)
	hall.stock = [m.pouring_stand(), m.mould_rack()]
	Interiors.build(scenery, track, hall)
	for place: Transform3D in hall.stocked[0]:
		scenery.swaying(m.tipping_ladle(), place.translated_local(Vector3(0, 7.4, 0.9)), Vector3.RIGHT, 11.0, 4.6)
	for along: float in [0.32, 0.52]: # Ponts roulants : la poche se balance bien au-dessus des karts.
		var hook := Interiors.upright(track.at("Réception", along)).translated(Vector3.UP * (hall.wall_height + 0.4))
		scenery.single(m.bridge_crane(hall.span + 0.6), hook)
		scenery.swaying(m.crane_ladle(1.6), hook, Vector3.BACK, 7.0, 3.6)

	var belt := Interiors.Room.new("Passerelle", 0.33, 0.6)
	belt.floating = true
	belt.aisle = 2.2
	belt.bay = 8.0
	belt.wall_height = 6.6
	belt.rise = 3.0
	belt.thickness = 0.4
	belt.open_ends = true
	belt.wall = m.RUST
	belt.wall_finish = PAINT
	belt.ceiling = m.TIN
	belt.ceiling_finish = PAINT
	belt.cover = m.TIN.lightened(0.05)
	belt.cover_finish = PAINT
	belt.floor = m.STEEL.lightened(0.1)
	belt.trim = m.SAFETY.darkened(0.1)
	belt.trim_finish = PAINT
	belt.window = Vector2(1.8, 5.2)
	belt.light = Color(1.0, 0.7, 0.4)
	belt.energy = 3.0
	Interiors.measure(scenery, belt)
	belt.frame = m.conveyor_frame(belt)
	belt.hanging = m.conveyor_bay(belt, belt.bay)
	belt.front = m.conveyor_front(belt)
	Interiors.build(scenery, track, belt)
	var line: Array[Vector3] = [] # Bennes : aller d'un côté, retour de l'autre.
	for i: int in 16:
		var back := i > 7
		line.append(Interiors.upright(track.at("Passerelle", lerpf(0.335, 0.595, (15 - i if back else i) / 7.0))) * Vector3(-3.0 if back else 3.0, belt.top() - 1.3, 0))
	scenery.travel(m.bucket(), line, 30.0, 14, 10.0)

	_add_rolling_mill(scenery, track)


## Train de laminage : brames rougies qui filent sur les rouleaux, cylindres et volants en marche.
static func _add_rolling_mill(scenery: Scenery, track: RibbonBuilder) -> void:
	const AT := "Ligne d'arrivée"
	var m := FonderieModels
	var mill := Interiors.Room.new(AT, 0.06, 0.6)
	mill.aisle = 6.0
	mill.bay = 9.4
	mill.wall_height = 9.0
	mill.rise = 5.0
	mill.wall = m.BRICK.lightened(0.04)
	mill.ceiling = m.TIN.darkened(0.15)
	mill.cover = m.TIN
	mill.cover_finish = PartMesh.Finish.PAINT
	mill.floor = m.STEEL.lightened(0.1)
	mill.trim = m.STEEL
	mill.trim_finish = PartMesh.Finish.PAINT
	mill.window = Vector2(4.4, 8.0)
	mill.door = 9.0
	mill.square = true
	mill.light = Color(1.0, 0.68, 0.4)
	mill.energy = 4.6
	Interiors.measure(scenery, mill)
	mill.frame = Interiors.timber_frame(mill, m.STEEL.lightened(0.1), m.BRICK.darkened(0.1), 0.6)
	mill.stock = [m.roll_stand(), m.roller_table()]
	Interiors.build(scenery, track, mill)
	for place: Transform3D in mill.stocked[0]:
		scenery.spinning(m.roll(), place.translated_local(Vector3(0, 1.1, 0)), Vector3.BACK, 1.8)
		scenery.spinning(m.roll(), place.translated_local(Vector3(0, 3.35, 0)), Vector3.FORWARD, 1.8)
	for side: float in [-1.0, 1.0]:
		var loop: Array[Vector3] = [] # Aller près de la route, retour contre le mur.
		for i: int in 12:
			var back := i > 5
			var out := (mill.span + mill.half) / 2.0 + (1.0 if back else -1.0)
			loop.append(Interiors.upright(track.at(AT, lerpf(0.09, 0.57, (11 - i if back else i) / 5.0))) * Vector3(side * out, 2.24, 0))
		scenery.travel(m.slab(), loop, 22.0, 6, 18.0)
	for along: float in [0.06, 0.6]: # Volants de la machine à vapeur, de chaque côté des portes.
		var face := Interiors.upright(track.at(AT, along))
		if along > 0.5:
			face = face.rotated_local(Vector3.UP, PI)
		for side: float in [-1.0, 1.0]:
			scenery.spinning(m.flywheel(3.2), face.translated_local(Vector3(side * (mill.half - 1.4), 4.4, -1.6)), Vector3.BACK * side, 3.4)
