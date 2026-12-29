class_name Pontons
## Pontons du lagon : circuit de planches turquoise posé sur la mer, roue à aubes, cabanes sur pilotis et arche de roche.


## Largeur (m) du fond de sable de chaque côté de la route immergée.
const REEF := 7.0


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.road = TrackLook.Road.PLANKS
	look.roughness = 0.7
	look.dashes = false
	look.borders = false
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.ROPE
	look.barrier_height = 1.0
	look.barrier_base = Color(0.55, 0.35, 0.2)
	look.barrier_light = PontonsModels.ROPE
	look.sky_top = Color(0.03, 0.36, 0.88)
	look.sky_horizon = Color(0.62, 0.88, 0.98)
	look.sky_ground = Color(0.1, 0.5, 0.6)
	look.light_from = Vector2(50.0, 150.0)
	look.light_energy = 1.6
	look.fog_color = Color(0.6, 0.87, 0.97)
	look.fog_density = 0.0004
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 19.0, Color(0.07, 0.43, 0.42), 0.0)
	var track := c.track
	track.grassy = false
	track.offroad_color = Color(0.93, 0.82, 0.56)
	track.barrier_color = Color(0.85, 0.15, 0.14)
	track.straight("Départ", c.road, 164.1)
	track.turn("Virage de la roue", c.road, 110.0, 56.5)
	track.straight("Pilotis", c.road, 78.0)
	track.turn("Virage des bouées", c.road, -110.0, 48.4)
	track.straight("Vagues", c.road, 105.0, 0.0, 0.0, -7.5, 1)
	track.leap("Saut du lagon", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", c.road, 54.2)
	track.turn("Baie des cabanes", c.road, -180.0, 44.6)
	track.straight("Montée", c.elevated, 139.0, 9.0)
	track.straight("Grand huit", c.elevated, 164.0, 0.0, 0.0, 3.6, 3)
	track.turn("Virage du ciel", c.elevated, 285.0, 40.3, 0.0, 8.0)
	track.straight("Envol", c.ramp, 45.0, 3.0)
	track.gap(12.0, 20.0)
	track.straight("Réception", c.road, 155.4)
	track.turn("Virage des palmes", c.road, 105.0, 58.4)
	track.leap("Tremplin de l'arche", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Ponton long", c.road, 55.2)
	track.leap("Tremplin du ponton", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Longue jetée", c.road, 73.5)
	track.turn("Grande courbe", c.road, 90.0, 76.6)
	track.straight("Traversée", c.road, 114.7)
	track.turn("Dernier virage", c.road, 60.0, 44.1)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.dig("Vagues", REEF) # Récif immergé : la route plonge avant le saut.
	track.add_fork("Jetée haute", ["Longue jetée", 0.05, -1.0], ["Traversée", 0.99, 1.0], [["Grande courbe", 0.2, -20.0, 7.0], ["Grande courbe", 0.75, 0.0, 9.0], ["Traversée", 0.3, 19.0, 8.0]], c.side)
	track.add_fork("Bouées", ["Départ", 0.06, 1.0], ["Départ", 0.99, 1.0], [["Départ", 0.5, 18.0, 3.0]], c.side, [[84.0, 2.0, 11.0]])
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Jetée haute", 0.45, 0.0], ["Départ", 0.72, 3.5], ["Vagues", 0.95, 0.0], ["Retombée", 0.7, -3.5], ["Traversée", 0.5, 3.5], ["Ponton long", 0.6, -3.5], ["Réception", 0.7, 0.0]],
			[["Départ", 0.42], ["Retombée", 0.45], ["Traversée", 0.2], ["Ponton long", 0.3], ["Réception", 0.45]], with_items, false)
	_decorate(Scenery.new(parent, track), track)
	return track


static func _decorate(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := PontonsModels
	scenery.open_sea(Color(0.02, 0.42, 0.68), Color(0.1, 0.78, 0.78))
	_add_halls(scenery, track)
	scenery.piles(m.pile(8.2), 9.0, -4.5)
	scenery.fascia(m.TIMBER.lightened(0.1), 0.7)
	scenery.posts(m.bollard(m.TIMBER.lightened(0.05), m.WHITE, m.RED))

	# Grandes pièces : la grande roue au centre de la spirale, les montagnes russes en bois, les ballons de plage.
	var hub := scenery.heart("Virage du ciel")
	hub.y = 0.0
	scenery.set_piece(m.big_wheel_frame(), Transform3D(Basis(Vector3.UP, 0.7), hub), 26.0)
	scenery.spinning(m.big_wheel(), Transform3D(Basis(Vector3.UP, 0.7), hub + Vector3.UP * 27.0), Vector3.RIGHT, 40.0)
	for section: String in ["Montée", "Grand huit", "Virage du ciel"]:
		scenery.trestle(section, m.WHITE, 8.0, 0.42, -4.5)
	scenery.truss("Grand huit", 2.6, m.RED, 5.0, 0.3)
	for i: int in 2:
		scenery.hazard(m.beach_ball(), "Réception", 0.55 + 0.25 * i, 0.0, TrackHazard.Motion.ROLL, 5.0 + i, 6.8, [AABB(Vector3.ONE * -2.3, Vector3.ONE * 4.6)], i * 0.4, 2.3)

	# La roue domine le premier virage ; deux sœurs plus loin.
	for spot: Array in [["Départ", -17.5, 0.55], ["Virage de la roue", -21.0, 0.44], ["Ponton long", 18.0, 0.5], ["Réception", 18.0, 0.35]]:
		var frame := scenery.beside(spot[0], spot[1], spot[2], 6.2).rotated_local(Vector3.UP, PI / 2.0)
		scenery.single(m.wheel_frame(), frame.rotated_local(Vector3.UP, PI if spot[1] < 0.0 else 0.0))
		scenery.spinning(m.wheel(), frame, Vector3.RIGHT, 9.0)
	scenery.gate("Tremplin de l'arche", 0.9, m.sea_arch)
	scenery.gate("Traversée", 0.75, m.sea_arch)
	scenery.landform(m.lighthouse(), Vector2(243, -390), 0.95, 16.0)
	scenery.landform(m.lighthouse(), Vector2(-75, -210), 1.5, 24.0)
	scenery.landform(m.lighthouse(), Vector2(345, 10), 1.2, 20.0)

	var red := m.stilt_house()
	var cream := m.stilt_house(Color(0.95, 0.88, 0.72), 7.0)
	var wide := m.stilt_house(Color(0.9, 0.34, 0.2), 10.0)
	for place: Array in [["Départ", 19.0, 0.1, 0.95], ["Départ", -19.0, 0.02, 0.4], ["Pilotis", -19.0, 0.0, 1.0], ["Retombée", -19.0, 0.2, 0.95], ["Traversée", -19.0, 0.05, 0.55], ["Réception", -19.0, 0.1, 0.9], ["Ligne d'arrivée", 19.0, 0.2, 1.0]]:
		scenery.line(red, place[0], place[1], 30.0, place[2], place[3])
		scenery.line(cream, place[0], place[1] * 1.06, 30.0, place[2] + 0.12, place[3])
	scenery.line(wide, "Baie des cabanes", 20.0, 15.0)
	scenery.line(wide, "Baie des cabanes", -21.0, 16.0)
	scenery.line(red, "Grande courbe", -20.0, 34.0)
	scenery.line(m.planter(), "Départ", 12.6, 33.0, 0.2)
	scenery.line(m.planter(), "Ponton long", -12.6, 28.0)
	scenery.line(m.planter(), "Traversée", 12.6, 28.0)
	for section: String in ["Virage des bouées", "Virage de la roue", "Virage du ciel", "Virage des palmes", "Grande courbe", "Dernier virage"]:
		scenery.line(m.buoys(), section, 15.0, 15.0)
		scenery.line(m.buoys(), section, -15.0, 15.0)
	scenery.along(SceneryModels.grandstand(m.TEAL), "Ligne d'arrivée", -21.0, [0.35, 0.8])

	var islets: Array[Mesh] = [m.palm_islet(), m.palm_islet(2.0), m.islet(5.0).commit()]
	scenery.scatter(islets, 62.0, 33.0, 170.0, Vector2(0.7, 1.35), -0.6)
	scenery.around(m.palm_islet(1.0), 12, 260.0, 0.0, Vector2(2.0, 4.0))
	scenery.around(SceneryModels.hill(Color(0.36, 0.6, 0.42)), 7, 520.0, -4.0, Vector2(0.6, 1.1))
	scenery.around(SceneryModels.sailboat(m.RED), 9, 70.0, -0.3, Vector2(0.9, 1.4), -1.2)
	scenery.border(m.buoys(), 41.0, 17.0, 24.0, 260.0)


## Moulin que la route traverse, hangar à bateaux dans la baie, récif immergé et grotte à marée basse.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := PontonsModels
	var landmarks := Landmarks.new(scenery.parent(), track, scenery)
	landmarks.water(Color(0.06, 0.66, 0.74))
	landmarks.trench("Vagues", REEF, m.SAND)
	landmarks.reef("Vagues", REEF, [SceneryModels.coral(Color(0.98, 0.42, 0.42)), SceneryModels.coral(Color(0.98, 0.72, 0.25)),
			SceneryModels.rock(m.ROCK), SceneryModels.coral(Color(0.72, 0.4, 0.9))])
	landmarks.seabed("Vagues", REEF)

	var mill := Interiors.Room.new("Virage de la roue", 0.2, 0.68)
	mill.aisle = 5.0
	mill.wall_height = 7.6
	mill.rise = 5.0
	mill.wall = m.WHITE
	mill.ceiling = m.TIMBER.lightened(0.12)
	mill.cover = m.TEAL
	mill.floor = m.TIMBER.lightened(0.2)
	mill.trim = m.TIMBER.lightened(0.08)
	mill.door = 8.4
	mill.square = true
	Interiors.measure(scenery, mill)
	mill.frame = Interiors.timber_frame(mill, m.TIMBER, m.ROCK)
	mill.hanging = m.mill_shaft(mill)
	mill.front = m.boat_front(mill, true)
	mill.stock = [m.mill_wall(), m.millstone()]
	Interiors.build(scenery, track, mill)
	for i: int in 5: # Rouages contre les murs, entraînés par la roue du dehors.
		var frame := Interiors.upright(track.at("Virage de la roue", 0.26 + 0.09 * i))
		for side: float in [-1.0, 1.0]:
			var wall := frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (mill.half - 0.5), 4.4, 0))
			scenery.spinning(m.mill_gear(1.9), wall, Vector3.BACK if i % 2 == 0 else Vector3.FORWARD, 7.0)

	var shed := Interiors.Room.new("Baie des cabanes", 0.3, 0.64)
	shed.aisle = 5.5
	shed.wall_height = 7.4
	shed.rise = 4.6
	shed.wall = m.RED
	shed.ceiling = m.TIMBER.lightened(0.25)
	shed.cover = m.TEAL
	shed.floor = m.TIMBER.lightened(0.25)
	shed.trim = m.WHITE
	shed.door = 8.2
	shed.square = true
	Interiors.measure(scenery, shed)
	shed.frame = Interiors.timber_frame(shed, m.WHITE, m.TEAL, 0.45)
	shed.hanging = m.hung_boat(shed, Color(1.0, 0.75, 0.15))
	shed.front = m.boat_front(shed, false)
	shed.stock = [m.dry_boat(m.TEAL), m.surf_rack(), m.dry_boat(Color(0.2, 0.45, 0.85))]
	Interiors.build(scenery, track, shed)

	# Grotte à marée basse : l'eau éclaire la voûte par en dessous.
	scenery.cave("Virage des palmes", m.ROCK, 11.5, 0.14, 0.86, 2.4)
	var span := scenery.span_of("Virage des palmes")
	for kind: int in 4:
		var clusters: Array[Transform3D] = []
		for k: int in range(kind, 20, 4):
			var frame := Interiors.upright(track.at("Virage des palmes", 0.18 + 0.64 * k / 19.0))
			clusters.append(frame * Transform3D(Basis(Vector3.UP, k * 1.3), Vector3((span + 1.9) * (1.0 if k % 2 == 0 else -1.0), -0.7, 0)))
		scenery.plant(m.reef_cluster(kind), clusters, false, 0.0, true)
	var hanging: Array[Transform3D] = []
	for k: int in 14:
		var frame := Interiors.upright(track.at("Virage des palmes", 0.2 + 0.6 * k / 13.0))
		hanging.append(frame * Transform3D(Basis(Vector3.UP, k * 0.9), Vector3(sin(k * 2.1) * 5.5, 11.2, 0)))
	scenery.plant(m.stalactites(3), hanging, false, 0.0, true)
	for k: int in 5:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.3, 0.95, 0.95)
		lamp.light_energy = 3.0
		lamp.omni_range = 19.0
		lamp.position = Interiors.upright(track.at("Virage des palmes", 0.22 + 0.14 * k)) * Vector3((span + 1.2) * (1.0 if k % 2 == 0 else -1.0), 0.8, 0)
		scenery.parent().add_child(lamp)
