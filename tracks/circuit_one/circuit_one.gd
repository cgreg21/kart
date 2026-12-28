class_name CircuitOne
## Campagne : environ 2,1 km. Tunnel sous une colline, lac franchi par un pont puis par en dessous,
## sauts, mur antigravité prolongé en vrille, vol plané et boucle verticale devant les tribunes.


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(140, 0, -30), Vector2(700, 800))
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


## Campagne : montagnes, village, ferme, moulins, forêts et montgolfières.
static func _add_scenery(scenery: Scenery, track: RibbonBuilder) -> void:
	scenery.meadow()
	scenery.around(SceneryModels.mountain(Color(0.42, 0.52, 0.66), Color(0.97, 0.98, 1.0)), 9, 900.0, 0.0, Vector2(1.1, 1.9))
	scenery.around(SceneryModels.hill(Color(0.36, 0.62, 0.3)), 11, 380.0, 0.0, Vector2(0.5, 1.0))
	scenery.around(SceneryModels.balloon(Color(0.95, 0.42, 0.16), Color(1.0, 0.9, 0.6)), 4, 20.0, 45.0)
	scenery.around(SceneryModels.balloon(Color(0.25, 0.5, 0.9), Color(1.0, 1.0, 1.0)), 3, -60.0, 60.0)
	scenery.supports(["Pont de pierre"])
	scenery.reserve("Tunnel", 14.0)
	var landmarks := Landmarks.new(scenery.parent(), track, scenery)
	landmarks.water()
	landmarks.trench("Sous le lac", 0.0, Color(0.66, 0.66, 0.62))
	landmarks.stone_bridge("Pont de pierre")
	landmarks.tunnel("Tunnel", track.offroad_color, Landmarks.STONE, [SceneryModels.round_tree(), SceneryModels.pine()])

	scenery.along(SceneryModels.grandstand(Color(0.86, 0.2, 0.18)), "Départ", -19.0, [0.12, 0.26, 0.4])
	scenery.line(SceneryModels.flag(Color(0.9, 0.2, 0.18)), "Départ", 15.0, 18.0, 0.0, 0.6)
	scenery.along(SceneryModels.billboard(Color(0.95, 0.6, 0.1), Color(0.85, 0.25, 0.15), 0), "Départ", -17.0, [0.56, 0.8])
	scenery.along(SceneryModels.billboard(Color(0.15, 0.4, 0.8), Color(0.6, 0.85, 1.0), 1), "Départ", -17.0, [0.68])
	scenery.along(SceneryModels.billboard(Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.14), 2), "Réception", 17.0, [0.3, 0.75])
	scenery.along(SceneryModels.billboard(Color(0.2, 0.62, 0.35), Color(1.0, 0.9, 0.4), 1), "Réception", -17.0, [0.4, 0.8])

	scenery.windmills("Traverse", -40.0, [0.6])
	scenery.along(SceneryModels.cottage(Color(0.96, 0.9, 0.76), Color(0.78, 0.36, 0.24)), "Traverse", 27.0, [0.3, 0.9])
	scenery.along(SceneryModels.cottage(Color(0.86, 0.9, 0.95), Color(0.32, 0.42, 0.6)), "Retombée", 30.0, [0.1, 0.6])
	scenery.along(SceneryModels.barn(), "Sortie du lac", 40.0, [0.2])
	scenery.along(SceneryModels.barn(), "Relance", -42.0, [0.5])
	scenery.line(SceneryModels.fence(), "Relance", -15.0, 6.0)
	scenery.line(SceneryModels.fence(), "Traverse", 15.0, 6.0)
	scenery.line(SceneryModels.fence(), "Réception", 15.0, 6.0, 0.1, 0.9)
	scenery.line(SceneryModels.poplar(), "Réception", -21.0, 9.0)
	scenery.line(SceneryModels.poplar(), "Liaison", 20.0, 9.0)
	scenery.line(SceneryModels.poplar(), "Départ", 21.0, 10.0, 0.0, 0.62)
	scenery.along(SceneryModels.tyres(), "Épingle relevée", -14.5, [0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], 2.0)
	scenery.turn_signs("Premier virage", 1.0)
	scenery.turn_signs("Esse gauche", -1.0)
	scenery.turn_signs("Virage du fond", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)
	scenery.shortcut_signs()

	scenery.groves(SceneryModels.pine(), 22, 9, 24.0)
	scenery.groves(SceneryModels.round_tree(), 18, 5, 18.0)
	scenery.groves(SceneryModels.round_tree(Color(0.9, 0.62, 0.2)), 7, 3, 14.0)
	scenery.groves(SceneryModels.hay(), 7, 5, 14.0, 17.0, 10.0)
	scenery.groves(SceneryModels.cow(), 6, 4, 13.0, 17.0, 10.0)
	scenery.border(SceneryModels.round_tree(), 26.0, 18.0, 32.0)
	scenery.border(SceneryModels.pine(), 32.0, 19.0, 36.0)
	scenery.border(SceneryModels.bush(Color(0.28, 0.56, 0.22), Color(1.0, 0.95, 0.9)), 13.0, 15.5, 21.0, 220.0)
	scenery.border(SceneryModels.flowers(Color(0.95, 0.35, 0.45)), 11.0, 14.6, 19.0, 130.0)
	scenery.border(SceneryModels.flowers(Color(0.55, 0.42, 0.95)), 17.0, 14.6, 20.0, 130.0)
	scenery.border(SceneryModels.tuft(Color(0.42, 0.7, 0.26)), 5.0, 14.4, 20.0, 110.0)
	scenery.border(SceneryModels.rock(Color(0.62, 0.62, 0.64)), 38.0, 16.5, 26.0, 260.0)


static func lay_out() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	road.width = 18.0
	var elevated := RibbonBuilder.Style.new()
	elevated.width = 18.0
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
	ramp.shoulder = 0.0
	ramp.trick = true

	var track := RibbonBuilder.new(Vector3.ZERO)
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
	track.lakes = [Rect2(167.0, -112.0, 36.0, 432.0)]
	return track
