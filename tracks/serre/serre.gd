class_name Serre
## Serre carnivore : sous une verrière géante, route mouillée entre les plantes à urne, mâchoire de fonte, viaduc au-dessus
## du bassin d'acide et vrille le long du grand tuyau.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.roughness = 0.45
	look.wetness = 0.7
	look.dashes = false
	look.arrows = true
	look.kerb_width = 1.0
	look.barrier = TrackLook.Barrier.MESH
	look.barrier_height = 1.15
	look.barrier_base = Color(0.66, 0.36, 0.22)
	look.barrier_light = Color(1.0, 0.75, 0.25)
	look.sky_top = Color(0.3, 0.55, 0.62)
	look.sky_horizon = Color(0.72, 0.86, 0.76)
	look.sky_ground = Color(0.2, 0.32, 0.2)
	look.cloud_edge = 0.5
	look.sun_halo = 0.4
	look.light_from = Vector2(48.0, 50.0)
	look.light_color = Color(1.0, 0.96, 0.82)
	look.light_energy = 1.55
	look.cloud_color = Color(0.82, 0.93, 0.88)
	look.cloud_shadow = Color(0.5, 0.68, 0.66)
	look.ambient_color = Color(0.62, 0.82, 0.7)
	look.ambient_energy = 0.65
	look.fog_color = Color(0.5, 0.74, 0.62)
	look.fog_density = 0.0008
	look.lamps = 0.75
	look.weather = TrackLook.Weather.SPORES
	look.weather_color = Color(0.85, 1.0, 0.5)
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 17.0, Color(0.2, 0.21, 0.22), 3.0)
	var track := c.track
	track.offroad_color = Color(0.15, 0.27, 0.09)
	track.patch_color = Color(0.22, 0.32, 0.12)
	track.barrier_color = Color(0.4, 0.75, 0.2)
	var throat := c.road.duplicate_style() # Tissu de la plante, dalles de la salle des pompes et du laboratoire au lieu de l'herbe.
	throat.verge = Color(0.42, 0.1, 0.2)
	var paved := c.road.duplicate_style()
	paved.verge = Color(0.42, 0.44, 0.38)
	track.straight("Départ", c.road, 226.0)
	track.turn("Virage des népenthès", c.road, 115.0, 40.0)
	track.straight("Mâchoire", throat, 93.4)
	track.turn("Esse des lys", c.road, -100.0, 36.6)
	track.straight("Rampe du viaduc", c.elevated, 72.5, 8.1)
	track.turn("Viaduc de fer", c.elevated, -170.0, 73.0)
	track.straight("Vrille du tuyau", c.antigrav, 105.0, 0.0, 360.0)
	track.straight("Coupole", c.elevated, 140.8) # Enjambe le départ : à plat, la vrille descendrait dans la route.
	track.platforms("Feuilles", c.elevated, 3, 24.0, 5.0, 2.7)
	track.straight("Bassin vert", c.road, 267.4)
	track.turn("Virage des lianes", c.road, -95.0, 36.0)
	track.leap("Tremplin", c.ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", c.road, 116.7)
	track.turn("Épingle humide", c.road, -195.0, 38.0, 10.0)
	track.straight("Allée des pièges", c.road, 93.3)
	track.turn("Virage de cuivre", paved, 175.0, 41.0)
	track.straight("Verrière", c.road, 41.0)
	track.turn("Dernier virage", paved, -90.0, 40.0)
	track.close_to_start("Ligne d'arrivée", c.road, 25.0)
	track.lakes = [Rect2(70.0, -335.0, 178.0, 158.0), Rect2(-180.0, -285.0, 80.0, 175.0)]
	track.add_fork("Liane", ["Bassin vert", 0.03, 1.0], ["Bassin vert", 0.99, -1.0], [["Bassin vert", 0.34, 21.0, 7.0], ["Bassin vert", 0.62, 0.0, 9.0]], c.side, [[90.0, 2.5, 12.0]])
	track.add_fork("Canopée", ["Retombée", 0.12, 1.0], ["Allée des pièges", 0.95, -1.0], [["Épingle humide", 0.18, 24.0, 8.0], ["Épingle humide", 0.55, 0.0, 10.0]], c.side)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Canopée", 0.50, 0.0], ["Départ", 0.72, 3.5], ["Mâchoire", 0.55, -3.0], ["Coupole", 0.5, 0.0], ["Bassin vert", 0.55, 3.0], ["Allée des pièges", 0.5, -3.0]],
			[["Départ", 0.42], ["Coupole", 0.2], ["Bassin vert", 0.25], ["Retombée", 0.7], ["Allée des pièges", 0.2]], with_items)
	_decorate(parent, Scenery.new(parent, track), track)
	return track


static func _decorate(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	var m := SerreModels
	scenery.meadow()
	scenery.supports([], m.pier(m.FRAME, 9.0))
	scenery.fascia(m.FRAME, 0.9, PartMesh.Finish.PAINT)
	for section: String in ["Rampe du viaduc", "Viaduc de fer"]:
		scenery.truss(section, -2.6, m.FRAME, 5.0, 0.35)
	scenery.posts(m.post(m.COPPER.darkened(0.15), m.COPPER, 1.3, 0.42, PartMesh.Finish.METAL))
	var acid := ShaderMaterial.new()
	acid.shader = preload("res://tracks/lava.gdshader")
	acid.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	acid.set_shader_parameter("deep_color", Color(0.0, 0.62, 0.16))
	acid.set_shader_parameter("hot_color", Color(0.3, 1.0, 0.35))
	acid.set_shader_parameter("crust", 0.0)
	acid.set_shader_parameter("energy", 0.75)
	Landmarks.new(parent, track, scenery).water(Color.GREEN, acid)

	_add_halls(scenery, track)

	# Grandes pièces : la reine carnivore au centre du viaduc, les gueules qui mordent l'allée.
	scenery.set_piece(m.queen(), Transform3D(Basis(Vector3.UP, 2.6).scaled(Vector3.ONE * 1.5), scenery.heart("Viaduc de fer")), 30.0)
	for i: int in 3:
		scenery.hazard(m.biter(), "Allée des pièges", 0.16 + 0.2 * i, 3.6, TrackHazard.Motion.DROP, 4.2, 7.0, [AABB(Vector3(-2.6, 0, -2.4), Vector3(5.2, 2.6, 4.8))], i * 0.3)

	var box := scenery.bounds()
	var vault := scenery.single(m.great_vault(box.size / 2.0 + Vector2(150, 150), 130.0), Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, 0, box.get_center().y)))
	vault.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.gate("Allée des pièges", 0.35, func(half: float) -> Mesh: return m.jaw_gate(half + 1.8))
	scenery.gate("Départ", 0.88, func(half: float) -> Mesh: return m.jaw_gate(half + 1.8))
	for place: Array in [["Départ", 0.25], ["Départ", 0.6], ["Bassin vert", 0.02], ["Retombée", 0.35], ["Retombée", 0.85], ["Allée des pièges", 0.75], ["Verrière", 0.5], ["Ligne d'arrivée", 0.4]]:
		scenery.gate(place[0], place[1], m.iron_rib)
	for i: int in 9: # Allée de feuilles géantes au-dessus du bassin.
		scenery.gate("Bassin vert", 0.12 + 0.1 * i, m.leaf_arch.bind(i))

	scenery.landform(m.pavilion(), Vector2(-80, -95), 1.0, 30.0)
	scenery.landform(m.pavilion(), Vector2(20, -245), 1.05, 32.0)
	scenery.landform(m.pavilion(), Vector2(135, 5), 1.15, 34.0)
	var fall := m.cascade(Color(0.3, 0.36, 0.32), Color(0.35, 1.0, 0.5), 17.0, 20.0, m.LEAF)
	for spot: Array in [[Vector2(120, -240), 0.4, 1.0], [Vector2(172, -262), 2.6, 0.8], [Vector2(-125, -170), -1.2, 0.9], [Vector2(-128, -250), -1.8, 1.0]]:
		scenery.landform(fall, spot[0], spot[2], 13.0, spot[1])
	# Le grand tuyau : longe la Mâchoire, passe au-dessus de la route et revient.
	scenery.railway([Vector3(28, 13, -120), Vector3(100, 13, -122), Vector3(170, 13, -100), Vector3(185, 13, -40), Vector3(110, 13, -45), Vector3(40, 13, -60)] as Array[Vector3], m.copper_pipe, m.pipe_stand(), 20.0)
	scenery.railway([Vector3(-215, 12, 60), Vector3(-160, 12, 15), Vector3(-90, 12, 10), Vector3(-45, 12, 35), Vector3(-60, 12, 75), Vector3(-110, 12, 92), Vector3(-180, 12, 100)] as Array[Vector3], m.copper_pipe, m.pipe_stand(), 20.0)

	var urn := m.pitcher()
	var trap := m.flytrap()
	for place: Array in [["Départ", 16.8], ["Départ", -16.8], ["Mâchoire", 16.8], ["Mâchoire", -16.8], ["Bassin vert", -17.0], ["Retombée", 16.8], ["Retombée", -16.8], ["Allée des pièges", 16.8], ["Verrière", 16.8], ["Ligne d'arrivée", -16.8]]:
		scenery.line(urn, place[0], place[1], 29.0, 0.02, 0.98)
		scenery.line(trap, place[0], place[1] * 0.92, 29.0, 0.16, 1.0)
	for turn: String in ["Virage des népenthès", "Virage des lianes", "Épingle humide", "Virage de cuivre", "Dernier virage"]:
		scenery.line(urn, turn, 17.5 if turn == "Virage des lianes" or turn == "Épingle humide" or turn == "Dernier virage" else -17.5, 17.0)
	scenery.along(SceneryModels.grandstand(m.COPPER), "Départ", 22.0, [0.35])
	scenery.turn_signs("Virage des népenthès", 1.0)
	scenery.turn_signs("Virage de cuivre", 1.0)
	scenery.border(m.lily(), 7.0, 13.4, 16.5, 150.0)
	scenery.border(m.fern(), 8.0, 13.6, 21.0, 170.0)
	scenery.border(m.mossy_rock(), 19.0, 16.0, 26.0, 280.0)
	scenery.groves(m.small_pitcher(), 26, 4, 16.0, 21.0, 60.0)
	scenery.groves(SceneryModels.palm(), 26, 5, 18.0, 20.0, 60.0)
	scenery.groves(SceneryModels.round_tree(Color(0.24, 0.5, 0.16)), 40, 7, 20.0, 21.0, 90.0)
	scenery.border(SceneryModels.round_tree(Color(0.17, 0.42, 0.14)), 15.0, 24.0, 40.0)
	scenery.border(m.giant_leaf(), 11.0, 18.0, 27.0, 320.0)
	scenery.around(SceneryModels.round_tree(Color(0.16, 0.4, 0.16)), 110, 40.0, 0.0, Vector2(2.6, 5.0))


## Gosier de la plante géante derrière la mâchoire, serre aux orchidées sur le viaduc, salle des pompes en cuivre, laboratoire
## du botaniste et tronc creux dans la canopée.
static func _add_halls(scenery: Scenery, track: RibbonBuilder) -> void:
	var m := SerreModels
	var throat := Interiors.Room.new("Mâchoire", 0.18, 0.8)
	throat.aisle = 4.4
	throat.bay = 7.0
	throat.wall_height = 5.0
	throat.rise = 9.5
	throat.roof = Interiors.Roof.BARREL
	throat.thickness = 1.6
	throat.open_ends = true
	throat.wall = m.WINE.lightened(0.05)
	throat.wall_finish = PartMesh.Finish.PAINT
	throat.ceiling = Color(0.8, 0.26, 0.38)
	throat.ceiling_finish = PartMesh.Finish.PAINT
	throat.cover = m.LEAF
	throat.floor = m.WINE.darkened(0.25)
	throat.trim = m.LEAF.lightened(0.1)
	throat.window = Vector2.ZERO
	throat.light = Color(1.0, 0.55, 0.6)
	throat.energy = 3.0
	Interiors.measure(scenery, throat)
	throat.frame = m.flesh_rib(throat)
	throat.hanging = m.tendrils(throat)
	throat.front = m.jaw_gate(throat.span + 1.8)
	throat.stock = [m.acid_pool(), m.villi(), m.egg_nest()]
	Interiors.build(scenery, track, throat)

	var glass := ShaderMaterial.new()
	glass.shader = preload("res://tracks/tube.gdshader")
	var orchids := Interiors.Room.new("Coupole", 0.1, 0.8)
	orchids.floating = true
	orchids.aisle = 5.8
	orchids.bay = 10.0
	orchids.wall_height = 6.4
	orchids.rise = 10.5
	orchids.roof = Interiors.Roof.GOTHIC
	orchids.open_ends = true
	orchids.glass = glass
	orchids.wall = m.IVORY
	orchids.floor = Color(0.6, 0.58, 0.5)
	orchids.trim = m.FRAME.lightened(0.06)
	orchids.trim_finish = PartMesh.Finish.PAINT
	orchids.window = Vector2(1.8, 5.8)
	orchids.light = Color(1.0, 0.8, 0.85)
	Interiors.measure(scenery, orchids)
	orchids.frame = m.conservatory_rib(orchids)
	orchids.hanging = m.hanging_garden(orchids)
	orchids.front = m.orchid_front(orchids)
	orchids.stock = [m.orchid_steps(Color(0.92, 0.3, 0.65)), m.fountain(), m.orchid_steps(Color(0.98, 0.86, 0.95)), m.orchid_steps(Color(1.0, 0.66, 0.2))]
	Interiors.build(scenery, track, orchids)

	var pumps := Interiors.Room.new("Virage de cuivre", 0.07, 0.5)
	pumps.aisle = 5.2
	pumps.wall_height = 8.4
	pumps.rise = 3.2
	pumps.roof = Interiors.Roof.CHAMFER
	pumps.wall = m.BRICK
	pumps.ceiling = m.FRAME.lightened(0.1)
	pumps.cover = m.COPPER.darkened(0.1)
	pumps.cover_finish = PartMesh.Finish.METAL
	pumps.floor = Color(0.4, 0.42, 0.38)
	pumps.trim = m.COPPER
	pumps.trim_finish = PartMesh.Finish.METAL
	pumps.window = Vector2(3.0, 6.8)
	pumps.door = 8.6
	pumps.energy = 4.0
	Interiors.measure(scenery, pumps)
	pumps.frame = m.pipe_frame(pumps)
	pumps.hanging = m.sprinkler(pumps)
	pumps.front = m.pump_front(pumps)
	pumps.stock = [m.boiler(), m.pump(), m.manifold()]
	Interiors.build(scenery, track, pumps)
	for place: Transform3D in pumps.stocked[1]: # Balanciers des pompes, volants des vannes.
		scenery.swaying(m.pump_beam(), place * Transform3D(Basis.IDENTITY, m.PUMP_AXLE), Vector3.BACK, 11.0, 2.6)
	for place: Transform3D in pumps.stocked[2]:
		scenery.spinning(m.valve_wheel(), place * Transform3D(Basis.IDENTITY, Vector3(0, 2.4, -0.5)), Vector3.BACK, 6.0)

	var study := Interiors.Room.new("Dernier virage", 0.12, 0.9)
	study.aisle = 5.0
	study.wall_height = 7.4
	study.rise = 3.4
	study.roof = Interiors.Roof.CHAMFER
	study.wall = Color(0.3, 0.46, 0.4)
	study.ceiling = Color(0.24, 0.32, 0.32)
	study.cover = m.FRAME
	study.floor = m.IVORY.darkened(0.1)
	study.trim = m.BRASS
	study.trim_finish = PartMesh.Finish.METAL
	study.window = Vector2(3.4, 6.2)
	study.door = 8.0
	study.light = Color(0.78, 0.5, 1.0)
	study.energy = 4.5
	Interiors.measure(scenery, study)
	study.frame = m.study_frame(study)
	study.hanging = m.grow_lights(study)
	study.front = m.study_front(study)
	study.stock = [m.specimen(m.URN), m.workbench(), m.seedlings(), m.specimen(Color(0.92, 0.3, 0.65))]
	Interiors.build(scenery, track, study)

	var trunk := Interiors.Room.new("Canopée", 0.33, 0.58)
	trunk.floating = true
	trunk.aisle = 1.6
	trunk.bay = 8.0
	trunk.wall_height = 4.2
	trunk.rise = 5.0
	trunk.roof = Interiors.Roof.BARREL
	trunk.thickness = 1.2
	trunk.open_ends = true
	trunk.wall = m.BARK
	trunk.ceiling = m.BARK.lightened(0.16)
	trunk.cover = m.BARK.darkened(0.12)
	trunk.floor = m.BARK.darkened(0.2)
	trunk.trim = m.BARK.lightened(0.28)
	trunk.window = Vector2(1.7, 4.0)
	trunk.light = Color(0.55, 1.0, 0.75)
	trunk.energy = 3.0
	Interiors.measure(scenery, trunk)
	trunk.frame = m.root_ring(trunk)
	trunk.hanging = m.glow_moss(trunk)
	trunk.stock = [m.mushrooms(Color(0.2, 0.75, 0.6)), m.mushrooms(Color(0.7, 0.35, 0.85))]
	Interiors.build(scenery, track, trunk)
	for i: int in 9: # Feuillage sur le dos du tronc.
		var frame := Interiors.upright(track.at("Canopée", 0.35 + 0.026 * i))
		scenery.single(m.trunk_foliage(i), frame.translated_local(Vector3(sin(i * 2.3) * 3.6, trunk.top() + 0.9, 0)))
