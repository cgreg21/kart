class_name CircuitOne
## Premier circuit de course : environ 1,6 km, large, avec tremplin, mur antigravité et vol plané.


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(140, 0, -30), Vector2(700, 800))
	props.add_boost_pad("Départ", 0.7, -4.0, pad)
	props.add_boost_pad("Relance", 0.4, 3.0, pad)
	props.add_ramp("Traverse", 0.45, 0.0, 9.0, 10.0, 1.9)
	props.add_boost_pad("Montée du mur", 0.5, 0.0, pad)
	props.add_boost_pad("Envol", 0.3, 0.0, pad)
	props.add_glide_gate("Envol", 0.8)
	if with_items:
		for row: Array in [["Départ", 0.45], ["Descente courte", 0.5], ["Traverse", 0.15], ["Réception", 0.8]]:
			props.add_item_row(row[0], row[1])
	_add_scenery(Scenery.new(parent, track), track)
	return track


## Campagne : forêt, collines, moulins, tribunes et montgolfières.
static func _add_scenery(scenery: Scenery, track: RibbonBuilder) -> void:
	scenery.horizon(track.offroad_color.darkened(0.2), -0.7)
	scenery.around(Scenery.hill(Color(0.36, 0.52, 0.42)), 14, 330.0)
	scenery.around(Scenery.balloon(), 6, 20.0, 45.0)
	scenery.along(Scenery.grandstand(), "Départ", -19.0, [0.12, 0.26, 0.4])
	scenery.along(Scenery.flag(Color(0.9, 0.2, 0.18)), "Départ", 15.0, [0.05, 0.15, 0.25, 0.35, 0.45, 0.55])
	scenery.along(Scenery.windmill(), "Traverse", -40.0, [0.3, 0.75])
	scenery.along(Scenery.tyres(), "Épingle relevée", -14.5, [0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], 2.0)
	scenery.turn_signs("Premier virage", 1.0)
	scenery.turn_signs("Esse gauche", -1.0)
	scenery.turn_signs("Virage du fond", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)
	scenery.shortcut_signs()
	scenery.scatter(Scenery.pine(), 130)
	scenery.scatter(Scenery.round_tree(), 60)
	scenery.scatter(Scenery.rock(Color(0.55, 0.55, 0.56)), 40)


static func lay_out() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	road.width = 18.0
	var elevated := RibbonBuilder.Style.new()
	elevated.width = 18.0
	elevated.shoulder = 0.0
	var antigrav := RibbonBuilder.Style.new()
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.24, 0.25, 0.42)
	antigrav.width = 16.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.straight("Départ", road, 200.0)
	track.turn("Premier virage", road, 90.0, 50.0)
	track.straight("Relance", road, 80.0)
	track.turn("Épingle relevée", road, 180.0, 35.0, 14.0)
	track.straight("Descente courte", road, 30.0)
	track.turn("Esse gauche", road, -90.0, 35.0)
	track.straight("Liaison", road, 50.0)
	track.turn("Esse gauche 2", road, -90.0, 45.0)
	track.straight("Traverse", road, 160.0)
	track.turn("Virage du fond", road, 90.0, 50.0)
	track.straight("Montée du mur", elevated, 50.0, 10.0)
	track.straight("Mur, entrée", antigrav, 50.0, 0.0, 80.0)
	track.straight("Mur, sortie", antigrav, 50.0, 0.0, 0.0)
	track.turn("Virage suspendu", elevated, 90.0, 45.0)
	track.straight("Envol", elevated, 45.0, 3.0)
	track.gap(9.0, 13.0)
	track.straight("Réception", road, 161.0)
	track.turn("Dernier virage", road, 90.0, 60.0)
	track.close_to_start("Ligne d'arrivée", road, 45.0)
	track.add_shortcut("Départ", 0.72, "Relance", 0.45, 1.0, 25.0, 0.76)
	track.add_shortcut("Réception", 0.68, "Ligne d'arrivée", 0.35, 1.0, 25.0, 0.77)
	return track
