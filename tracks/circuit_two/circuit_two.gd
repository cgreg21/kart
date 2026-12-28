class_name CircuitTwo
## Lagune : tracé vers la gauche, tunnel d'eau, boucle verticale et long vol au-dessus du sable.


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.offroad_color = Color(0.76, 0.65, 0.4)
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(-140, 0, -40), Vector2(560, 560))
	props.add_boost_pad("Départ", 0.75, 4.0, pad)
	props.add_water("Tunnel", 0.12, 0.88, 7.0)
	props.add_boost_pad("Tunnel", 0.55, -3.0, pad)
	props.add_ramp("Digue", 0.5, 0.0, 8.0, 9.0, 1.6)
	props.add_boost_pad("Avant la boucle", 0.6, 0.0, pad)
	props.add_boost_pad("Envol", 0.3, 0.0, pad)
	props.add_glide_gate("Envol", 0.8)
	if with_items:
		for row: Array in [["Départ", 0.4], ["Tunnel", 0.25], ["Crête", 0.3], ["Plage", 0.85]]:
			props.add_item_row(row[0], row[1])
	return track


static func lay_out() -> RibbonBuilder:
	var road := RibbonBuilder.Style.new()
	road.width = 17.0
	var elevated := RibbonBuilder.Style.new()
	elevated.width = 17.0
	elevated.shoulder = 0.0
	var antigrav := RibbonBuilder.Style.new()
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.24, 0.25, 0.42)
	antigrav.width = 14.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.straight("Départ", road, 170.0)
	track.turn("Virage du port", road, -90.0, 45.0)
	track.straight("Tunnel", elevated, 140.0)
	track.turn("Épingle de sable", road, -180.0, 32.0, 14.0)
	track.straight("Digue", road, 80.0)
	track.turn("Virage de la digue", road, 90.0, 35.0)
	track.straight("Avant la boucle", antigrav, 50.0)
	track.vertical_loop("Boucle", antigrav, 15.0, 20.0)
	track.straight("Après la boucle", antigrav, 40.0)
	track.turn("Virage des dunes", road, 90.0, 40.0)
	track.straight("Crête", road, 130.0, 0.0, 0.0, 1.2, 2)
	track.turn("Grande courbe", road, -180.0, 50.0, 10.0)
	track.straight("Envol", elevated, 60.0, 8.0)
	track.gap(12.0, 8.0)
	track.straight("Plage", road, 142.0)
	track.turn("Dernier virage", road, -90.0, 45.0)
	track.close_to_start("Ligne d'arrivée", road, 25.0)
	return track
