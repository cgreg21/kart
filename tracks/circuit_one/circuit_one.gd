class_name CircuitOne
## Côte méditerranéenne : environ 2,1 km. Tunnel sous une colline, lac franchi par un pont puis par en dessous,
## sauts, mur antigravité prolongé en vrille, vol plané et boucle verticale devant les tribunes.

## Largeur de côte (m) au-delà du tracé.
const SHORE := 26.0


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(140, 0, -30), Vector2(700, 800), false)
	props.add_boost_pad("Départ", 0.7, -4.0, pad)
	props.add_boost_pad("Relance", 0.2133, 3.0, pad)
	for trench: Rect2 in track.trenches:
		props.flood(trench)
	props.add_boost_pad("Sous le lac", 0.55, 4.0, pad)
	props.add_ramp("Relance", 0.55, 0.0, 9.0, 10.0, 1.9)
	props.add_boost_pad("Tremplin", 0.2, 0.0, pad)
	props.add_boost_pad("Montée du mur", 0.5, 0.0, pad)
	props.add_boost_pad("Envol", 0.3, 0.0, pad)
	props.add_glide_gate("Envol", 0.8)
	props.add_panel("Envol", TrackProps.BLUE)
	props.add_panel("Tremplin", TrackProps.ORANGE)
	props.add_antigravity_panels()
	props.add_boost_pad("Avant la boucle", 0.4, 0.0, pad)
	if with_items:
		for row: Array in [["Départ", 0.45], ["Tunnel", 0.75], ["Traverse", 0.35], ["Sortie du lac", 0.63]]:
			props.add_item_row(row[0], row[1])
	_add_scenery(Scenery.new(parent, track), track)
	return track


## Côte méditerranéenne : baie, port, village aux toits de tuiles, aqueducs fleuris, citronniers et falaises.
static func _add_scenery(scenery: Scenery, track: RibbonBuilder) -> void:
	scenery.island(SHORE, Color(0.9, 0.79, 0.58))
	scenery.around(RivieraModels.headland(), 9, 330.0, 0.0, Vector2(1.6, 2.6), -1.5)
	scenery.around(SceneryModels.mountain(Color(0.42, 0.52, 0.62), Color(0.55, 0.62, 0.68)), 5, 1000.0, 0.0, Vector2(1.0, 1.6))
	scenery.around(SceneryModels.sailboat(Color(0.96, 0.97, 1.0)), 9, 130.0, 0.0, Vector2(1.2, 1.9), -1.7)
	scenery.landform(RivieraModels.headland(), Vector2(312, 105), 0.95, 88.0, 0.6)
	scenery.supports(["Pont de pierre"])
	scenery.reserve("Tunnel", 14.0)
	var landmarks := Landmarks.new(scenery.parent(), track, scenery)
	landmarks.water(Color(0.03, 0.55, 0.68))
	landmarks.trench("Sous le lac", 0.0, RivieraModels.SANDSTONE)
	landmarks.stone_bridge("Pont de pierre", RivieraModels.SANDSTONE)
	landmarks.tunnel("Tunnel", track.offroad_color, RivieraModels.SANDSTONE, [RivieraModels.bougainvillea(), RivieraModels.cypress()])
	landmarks.quay(Rect2(13.3, -72.0, 30.0, 146.0), RivieraModels.SANDSTONE.lightened(0.1))
	for place: Array in [["Départ", 0.6], ["Relance", 0.86], ["Sortie du lac", 0.2]]:
		landmarks.aqueduct(place[0], place[1], RivieraModels.SANDSTONE)

	scenery.along(SceneryModels.grandstand(Color(0.86, 0.2, 0.18)), "Départ", -19.0, [0.12, 0.26, 0.4])
	scenery.line(SceneryModels.flag(Color(0.9, 0.2, 0.18)), "Départ", 15.0, 18.0, 0.0, 0.5)
	scenery.along(SceneryModels.billboard(Color(0.95, 0.6, 0.1), Color(0.85, 0.25, 0.15), 0), "Départ", -17.0, [0.76])
	scenery.along(SceneryModels.billboard(Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.14), 2), "Réception", 17.0, [0.3, 0.75])

	# Village : quais du port, entrée du pont et arrivée.
	var peach := RivieraModels.villa(Color(0.93, 0.6, 0.38))
	var butter := RivieraModels.villa(Color(0.96, 0.8, 0.5), Color(0.15, 0.45, 0.7))
	var rose := RivieraModels.villa(Color(0.92, 0.56, 0.48), Color(0.2, 0.5, 0.3))
	scenery.along(peach, "Ligne d'arrivée", 25.0, [0.15, 0.85])
	scenery.along(butter, "Ligne d'arrivée", 25.0, [0.38])
	scenery.along(rose, "Ligne d'arrivée", 25.0, [0.61])
	scenery.along(butter, "Départ", 26.0, [0.08, 0.3])
	scenery.along(rose, "Départ", 26.0, [0.19])
	scenery.along(peach, "Entrée du pont", 26.0, [0.2])
	scenery.along(rose, "Traverse", 25.0, [0.35])
	scenery.along(butter, "Traverse", 25.0, [0.62, 0.95])
	scenery.along(peach, "Traverse", -25.0, [0.5, 0.85])
	scenery.along(rose, "Retombée", -26.0, [0.3])
	scenery.along(peach, "Sortie du lac", 27.0, [0.6])
	scenery.along(butter, "Sortie du lac", -26.0, [0.55, 0.85])
	scenery.along(rose, "Sortie du lac", -26.0, [0.7])
	scenery.along(peach, "Liaison", 26.0, [0.3])
	scenery.along(RivieraModels.bell_tower(), "Ligne d'arrivée", 32.0, [0.99])
	scenery.along(RivieraModels.bell_tower(), "Traverse", -38.0, [0.3])
	for place: Array in [["Ligne d'arrivée", [0.27, 0.5, 0.73]], ["Traverse", [0.2, 0.48, 0.78]]]:
		scenery.along(RivieraModels.cafe_table(), place[0], 19.0, Array(place[1], TYPE_FLOAT, "", null))
	_add_harbour(scenery)

	scenery.line(RivieraModels.garden_wall(), "Relance", -16.0, 7.0, 0.3, 0.8)
	scenery.line(RivieraModels.garden_wall(), "Traverse", -16.0, 7.0)
	scenery.line(RivieraModels.garden_wall(), "Réception", 16.0, 7.0, 0.05, 0.95)
	scenery.line(RivieraModels.garden_wall(), "Liaison", -16.0, 7.0)
	scenery.line(RivieraModels.garden_wall(), "Sortie du lac", -16.0, 7.0, 0.35, 1.0)
	scenery.line(RivieraModels.cypress(), "Réception", -20.0, 8.0)
	scenery.line(RivieraModels.cypress(), "Départ", -30.0, 7.0, 0.68, 1.0)
	scenery.line(RivieraModels.cypress(), "Tribunes", -19.0, 8.0)
	scenery.line(RivieraModels.lemon_tree(), "Tribunes", 18.5, 9.0, 0.0, 0.45)
	scenery.line(RivieraModels.lemon_tree(), "Relance", 18.5, 10.0, 0.35, 0.75)
	for section: String in ["Départ", "Liaison", "Traverse", "Réception", "Ligne d'arrivée"]:
		for side: float in [-1.0, 1.0]:
			scenery.line(RivieraModels.mooring(), section, side * 12.95, 12.0, 0.04, 0.66)
	scenery.along(RivieraModels.lemon_crate(), "Ligne d'arrivée", 15.6, [0.2, 0.24, 0.55, 0.8])
	scenery.along(RivieraModels.lemon_crate(), "Traverse", 15.6, [0.3, 0.7])
	scenery.along(RivieraModels.pots(), "Ligne d'arrivée", 15.4, [0.1, 0.42, 0.66, 0.92])
	scenery.along(RivieraModels.pots(), "Traverse", 15.4, [0.1, 0.55, 0.9])
	scenery.along(SceneryModels.tyres(), "Épingle relevée", -14.5, [0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], 2.0)
	scenery.turn_signs("Premier virage", 1.0)
	scenery.turn_signs("Esse gauche", -1.0)
	scenery.turn_signs("Virage du fond", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)
	scenery.shortcut_signs()

	scenery.groves(RivieraModels.cypress(), 24, 7, 20.0)
	scenery.groves(RivieraModels.lemon_tree(), 18, 6, 16.0)
	scenery.groves(SceneryModels.round_tree(Color(0.36, 0.52, 0.24)), 16, 5, 18.0)
	scenery.border(RivieraModels.lemon_tree(), 30.0, 18.0, 28.0)
	scenery.border(RivieraModels.cypress(), 26.0, 18.0, 34.0)
	scenery.border(RivieraModels.bougainvillea(), 12.0, 15.5, 21.0, 220.0)
	scenery.border(SceneryModels.bush(Color(0.3, 0.5, 0.2), Color(1.0, 0.97, 0.9)), 17.0, 15.5, 22.0, 200.0)
	scenery.border(SceneryModels.flowers(Color(1.0, 0.98, 0.94)), 17.0, 14.6, 20.0, 130.0)
	scenery.border(SceneryModels.tuft(Color(0.55, 0.66, 0.28)), 6.0, 14.4, 20.0, 110.0)
	scenery.border(SceneryModels.rock(Color(0.8, 0.72, 0.6)), 24.0, 16.5, 26.0, 260.0)


## Pontons et voiliers à quai dans le port et la baie.
static func _add_harbour(scenery: Scenery) -> void:
	for berth: Vector3 in [Vector3(42, 60, -90), Vector3(42, 110, -90), Vector3(110, 2, 180), Vector3(-38, -60, 90), Vector3(-38, 20, 90)]:
		scenery.single(SceneryModels.pier(), Transform3D(Basis(Vector3.UP, deg_to_rad(berth.z)), Vector3(berth.x, -0.75, berth.y)))
	var boat := SceneryModels.sailboat(Color(0.93, 0.94, 0.97))
	for mooring: Vector3 in [Vector3(66, 72, 80), Vector3(72, 98, 100), Vector3(96, 26, 10), Vector3(124, 30, -10), Vector3(140, 120, 40), Vector3(100, 150, 160), Vector3(185, 30, 5),
			Vector3(185, 150, 20), Vector3(-62, -44, 95), Vector3(-70, 2, 80), Vector3(-84, -120, 20), Vector3(-90, 40, 140)]:
		scenery.single(boat, Transform3D(Basis(Vector3.UP, deg_to_rad(mooring.z)), Vector3(mooring.x, -1.7, mooring.y)))


static func lay_out() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	road.width = 18.0
	road.color = Color(0.27, 0.265, 0.28)
	var elevated := RibbonBuilder.Style.new()
	elevated.width = 18.0
	elevated.color = road.color
	elevated.shoulder = 0.0
	var antigrav := RibbonBuilder.Style.new()
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.44, 0.46, 0.52)
	antigrav.width = 16.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5

	var ramp := RibbonBuilder.Style.new()
	ramp.width = 18.0
	ramp.color = road.color
	ramp.shoulder = 0.0
	ramp.trick = true

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.stone_walls = true
	track.offroad_color = Color(0.38, 0.52, 0.17)
	track.patch_color = Color(0.66, 0.64, 0.3)
	track.straight("Départ", road, 200.0)
	track.turn("Premier virage", road, 90.0, 50.0)
	track.straight("Relance", road, 150.0)
	track.turn("Épingle relevée", road, 180.0, 35.0, 14.0)
	track.straight("Descente courte", road, 15.0)
	track.straight("Tunnel", elevated, 75.0)
	track.straight("Sortie du tunnel", road, 10.0)
	track.turn("Esse gauche", road, -90.0, 35.0)
	track.straight("Liaison", road, 50.0)
	track.turn("Esse gauche 2", road, -90.0, 45.0)
	track.straight("Entrée du pont", road, 30.0)
	track.straight("Pont de pierre", elevated, 90.0, 0.0, 0.0, 5.0, 1)
	track.straight("Traverse", road, 55.0)
	track.leap("Tremplin", ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", road, 41.0)
	track.turn("Virage du fond", road, 90.0, 50.0)
	track.straight("Montée du mur", elevated, 50.0, 10.0)
	track.straight("Mur, entrée", antigrav, 50.0, 0.0, 80.0)
	track.straight("Vrille", antigrav, 110.0, 0.0, 360.0)
	track.turn("Virage suspendu", antigrav, 90.0, 45.0, 40.0)
	track.straight("Envol", ramp, 45.0, 3.0)
	track.gap(9.0, 13.0)
	track.straight("Réception", road, 81.0)
	track.straight("Sous le lac", elevated, 110.0, 0.0, 0.0, -7.0, 1)
	track.straight("Sortie du lac", road, 88.0)
	track.turn("Dernier virage", road, 90.0, 60.0)
	track.straight("Tribunes", road, 65.0)
	track.straight("Avant la boucle", antigrav, 25.0)
	track.vertical_loop("Boucle", antigrav, 15.0, 18.0)
	track.straight("Après la boucle", antigrav, 30.0)
	track.close_to_start("Ligne d'arrivée", road, 45.0)
	track.add_shortcut("Départ", 0.72, "Relance", 0.24, 1.0, 25.0, 0.76)
	track.add_shortcut("Sortie du lac", 0.415, "Tribunes", 0.727, 1.0, 25.0, 0.755)
	track.dig("Sous le lac")
	# Bras de mer, port entre la ligne droite et le pont, baie à gauche du départ.
	track.lakes = [Rect2(167.0, -112.0, 36.0, 432.0), Rect2(42.0, 0.0, 145.0, 198.0), Rect2(-122.0, -210.0, 84.0, 280.0)]
	return track
