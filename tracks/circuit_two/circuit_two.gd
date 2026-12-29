class_name CircuitTwo
## Lagune : environ 2,1 km, tracé vers la gauche. Plongée entre les coraux, pont suspendu, double boucle,
## grotte, falaise antigravité, saut, vrille et long vol au-dessus du sable.


## Largeur moyenne (m) de la plage autour du tracé.
const BEACH := 75.0
## Fond de sable (m) de chaque côté de la route sous l'eau.
const REEF := 8.0


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(-230, 0, -30), Vector2(720, 580), false)
	props.add_boost_pad("Départ", 0.75, 4.0, pad)
	for trench: Rect2 in track.trenches:
		props.flood(trench)
	props.add_boost_pad("Plongée", 0.55, -3.0, pad)
	props.add_ramp("Digue", 0.27, 0.0, 8.0, 9.0, 1.6)
	props.add_boost_pad("Avant la boucle", 0.6, 0.0, pad)
	props.add_boost_pad("Entre les boucles", 0.6, 0.0, pad)
	props.add_boost_pad("Tremplin", 0.2, 0.0, pad)
	props.add_boost_pad("Montée", 0.3, 0.0, pad)
	props.add_boost_pad("Envol", 0.3, 0.0, pad)
	props.add_glide_gate("Envol", 0.8)
	props.add_panel("Envol", TrackProps.BLUE)
	props.add_panel("Tremplin", TrackProps.ORANGE)
	props.add_antigravity_panels()
	props.add_boost_pad("Passerelle des palmiers", 0.4, 0.0, pad)
	props.add_boost_pad("Passerelle des palmiers", 0.65, 0.0, pad)
	props.add_fork_signs()
	if with_items:
		for row: Array in [["Départ", 0.4], ["Plongée", 0.3], ["Crête", 0.3], ["Plage", 0.863]]:
			props.add_item_row(row[0], row[1])
	_add_scenery(Scenery.new(parent, track), track)
	return track


## Île : lagon, palmeraies, plage animée, port, phare et voiliers au large.
static func _add_scenery(scenery: Scenery, track: RibbonBuilder) -> void:
	scenery.island(BEACH)
	scenery.around(SceneryModels.hill(Color(0.32, 0.6, 0.36)), 6, 520.0, -6.0, Vector2(0.4, 0.8))
	scenery.around(SceneryModels.mountain(Color(0.36, 0.5, 0.42), Color(0.45, 0.36, 0.34)), 2, 850.0, 0.0, Vector2(0.9, 1.3))
	for color: Color in [Color(0.15, 0.4, 0.8), Color(0.9, 0.25, 0.2), Color(0.98, 0.7, 0.15)]:
		scenery.around(SceneryModels.sailboat(color), 4, 210.0, 0.0, Vector2(1.2, 1.9), -1.7)
	scenery.shore(SceneryModels.pier(), BEACH, [20.0, 150.0, 265.0])
	scenery.supports(["Pont suspendu"])
	scenery.reserve("Grotte", 14.0)
	var landmarks := Landmarks.new(scenery.parent(), track, scenery)
	landmarks.water(Color(0.1, 0.68, 0.74))
	landmarks.trench("Plongée", REEF, Color(0.78, 0.66, 0.48))
	landmarks.reef("Plongée", REEF, [SceneryModels.coral(Color(0.98, 0.42, 0.42)), SceneryModels.coral(Color(0.98, 0.72, 0.25)),
			SceneryModels.rock(Color(0.6, 0.55, 0.5)), SceneryModels.coral(Color(0.72, 0.4, 0.9))])
	landmarks.seabed("Plongée", REEF)
	landmarks.suspension_bridge("Pont suspendu", Color(0.92, 0.3, 0.2))
	landmarks.tunnel("Grotte", Color(0.62, 0.52, 0.36), Color(0.76, 0.64, 0.46), [SceneryModels.bush(Color(0.24, 0.6, 0.32), Color(1.0, 0.4, 0.55))], 0.0)

	scenery.along(SceneryModels.lighthouse(), "Épingle de sable", -48.0, [0.5])
	scenery.along(SceneryModels.grandstand(Color(0.1, 0.55, 0.78)), "Départ", 19.0, [0.12, 0.28])
	scenery.line(SceneryModels.flag(Color(0.1, 0.6, 0.82)), "Départ", -15.0, 18.0, 0.0, 0.6)
	scenery.along(SceneryModels.billboard(Color(0.98, 0.78, 0.2), Color(0.95, 0.4, 0.3), 0), "Départ", 17.0, [0.45, 0.72])
	scenery.along(SceneryModels.billboard(Color(0.1, 0.62, 0.7), Color(0.9, 1.0, 1.0), 1), "Départ", 17.0, [0.58, 0.86])
	scenery.along(SceneryModels.billboard(Color(0.95, 0.95, 0.95), Color(0.1, 0.45, 0.7), 2), "Digue", -17.0, [0.4])
	scenery.along(SceneryModels.hut(), "Plage", 25.0, [0.22, 0.42, 0.62])
	scenery.along(SceneryModels.hut(), "Crête", -26.0, [0.2, 0.45])
	scenery.along(SceneryModels.cabin(Color(0.2, 0.55, 0.85)), "Crête", 19.0, [0.08, 0.2, 0.32, 0.44, 0.56, 0.68])
	scenery.along(SceneryModels.cabin(Color(0.92, 0.35, 0.35)), "Crête", 19.0, [0.12, 0.24, 0.36, 0.48, 0.6, 0.72])
	scenery.along(SceneryModels.cabin(Color(0.98, 0.72, 0.2)), "Crête", 19.0, [0.16, 0.28, 0.4, 0.52, 0.64, 0.76])
	scenery.along(SceneryModels.surfboards(), "Plage", 16.5, [0.32, 0.52, 0.72])
	scenery.along(SceneryModels.surfboards(), "Digue", 17.0, [0.3, 0.7])
	scenery.line(SceneryModels.palm(), "Départ", -20.0, 12.0)
	scenery.line(SceneryModels.palm(), "Plage", -18.0, 12.0, 0.1, 0.6)
	scenery.turn_signs("Virage du port", -1.0)
	scenery.turn_signs("Virage de la digue", 1.0)
	scenery.turn_signs("Dernier virage", -1.0)
	scenery.shortcut_signs()

	scenery.groves(SceneryModels.palm(), 26, 6, 16.0, 18.0, 30.0)
	scenery.groves(SceneryModels.parasol(Color(0.92, 0.3, 0.3)), 9, 4, 13.0, 17.0, 20.0)
	scenery.groves(SceneryModels.parasol(Color(0.15, 0.6, 0.8)), 9, 4, 13.0, 17.0, 20.0)
	scenery.border(SceneryModels.palm(), 24.0, 17.0, 28.0)
	scenery.border(SceneryModels.bush(Color(0.24, 0.6, 0.32), Color(1.0, 0.4, 0.55)), 15.0, 15.0, 21.0, 220.0)
	scenery.border(SceneryModels.tuft(Color(0.62, 0.72, 0.32)), 7.0, 14.0, 20.0, 110.0)
	scenery.border(SceneryModels.flowers(Color(1.0, 0.5, 0.25)), 19.0, 14.4, 19.0, 130.0)
	scenery.border(SceneryModels.rock(Color(0.72, 0.62, 0.5)), 26.0, 15.5, 26.0, 260.0)


static func lay_out() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	road.width = 17.0
	var elevated := RibbonBuilder.Style.new()
	elevated.width = 17.0
	elevated.shoulder = 0.0
	var antigrav := RibbonBuilder.Style.new()
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.44, 0.46, 0.52)
	antigrav.width = 14.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5

	var ramp := RibbonBuilder.Style.new()
	ramp.width = 17.0
	ramp.shoulder = 0.0
	ramp.trick = true

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.offroad_color = Color(0.9, 0.77, 0.5)
	track.patch_color = Color(0.94, 0.86, 0.64)
	track.grassy = false
	track.mown = 0.0
	track.barrier_color = Color(0.08, 0.55, 0.78)
	track.straight("Départ", road, 170.0)
	track.turn("Virage du port", road, -90.0, 45.0)
	track.straight("Plongée", elevated, 200.0, 0.0, 0.0, -8.0, 1)
	track.turn("Épingle de sable", road, -180.0, 32.0, 14.0)
	track.straight("Pont suspendu", elevated, 90.0, 0.0, 0.0, 5.0, 1)
	track.straight("Digue", road, 50.0)
	track.turn("Virage de la digue", road, 90.0, 35.0)
	track.straight("Avant la boucle", antigrav, 50.0)
	track.vertical_loop("Boucle", antigrav, 15.0, 20.0)
	track.straight("Entre les boucles", antigrav, 30.0)
	track.vertical_loop("Grande boucle", antigrav, 19.0, 20.0)
	track.straight("Après la boucle", antigrav, 40.0)
	track.turn("Grotte", elevated, 90.0, 40.0)
	track.straight("Falaise, montée", antigrav, 45.0, 10.0, 80.0)
	track.straight("Falaise, descente", antigrav, 45.0, -10.0, 0.0)
	track.leap("Tremplin", ramp, 30.0, 4.0, 14.0)
	track.straight("Crête", road, 130.0, 0.0, 0.0, 1.2, 2)
	track.turn("Grande courbe", road, -180.0, 50.0, 10.0)
	track.straight("Montée", elevated, 40.0, 8.0)
	track.straight("Vrille", antigrav, 120.0, 0.0, 360.0)
	track.straight("Envol", ramp, 45.0)
	track.gap(12.0, 8.0)
	track.straight("Plage", road, 151.0)
	track.turn("Dernier virage", road, -90.0, 45.0)
	track.close_to_start("Ligne d'arrivée", road, 25.0)
	track.add_shortcut("Crête", 0.8, "Grande courbe", 0.97, -1.0, 35.0, 0.63, 9.0)
	track.add_shortcut("Plage", 0.642, "Ligne d'arrivée", 0.313, -1.0, 25.0, 0.795)
	track.dig("Plongée", REEF)
	track.lakes = [Rect2(-225.0, -186.0, 50.0, 70.0)]
	var side := elevated.duplicate_style() # Autre route, sur pilotis, qui passe par-dessus le virage.
	side.width = 10.0
	track.add_fork("Passerelle des palmiers", ["Crête", 0.12, 1.0], ["Grande courbe", 0.99, -1.0], [["Crête", 0.85, 20.0, 7.0], ["Grande courbe", 0.35, 0.0, 9.0]], side)
	return track
