class_name Oasis
## Oasis solaire, d'après la fiche AG02 : 98 m de montée par les crêtes de sable, plafond sous le grand cadran, bassin suspendu et son raccourci
## sur la paroi, saut au-dessus de la cascade, rempart du couchant, puis le souk. Tracé et relief : tools/make_oasis.py.


static func look() -> TrackLook:
	var look := TrackLook.new()
	look.road = TrackLook.Road.LAPIS
	look.dashes = false
	look.borders = false
	look.arrows = true
	look.kerb_width = 0.5
	look.kerb_color = Color(0.8, 0.5, 0.2)
	look.kerb_light = Color(0.96, 0.78, 0.48)
	look.barrier = TrackLook.Barrier.LATTICE
	look.barrier_everywhere = true
	look.barrier_height = 1.0
	look.barrier_base = Color(0.84, 0.58, 0.3)
	look.barrier_accent = Color(0.75, 1.0, 0.97)
	look.barrier_light = Color(0.05, 0.85, 0.85)
	look.sky_top = Color(0.2, 0.19, 0.5)
	look.sky_horizon = Color(1.0, 0.56, 0.3)
	look.sky_ground = Color(0.62, 0.36, 0.24)
	look.cloud_color = Color(1.0, 0.66, 0.5)
	look.cloud_shadow = Color(0.52, 0.32, 0.56)
	look.cloud_edge = 0.5
	look.sun_disc_color = Color(1.0, 0.86, 0.45)
	look.sun_size = 5.0
	look.sun_halo = 0.4
	look.sun_spread = 60.0
	look.sun_place = Vector2(7.0, 262.0)
	look.light_from = Vector2(27.0, 256.0)
	look.light_color = Color(1.0, 0.78, 0.52)
	look.light_energy = 1.75
	look.ambient_color = Color(0.72, 0.6, 0.86)
	look.ambient_energy = 0.72
	look.fog_color = Color(0.95, 0.62, 0.46)
	look.fog_density = 0.00055
	look.lamps = 1.1
	return look


static func lay_out() -> RibbonBuilder:
	var c := ThemedCircuit.new(look(), 16.0, Color(0.07, 0.12, 0.34), 4.0)
	var track := c.track
	track.grassy = false
	track.mown = 0.0
	track.offroad_color = Color(0.93, 0.62, 0.33)
	track.patch_color = Color(1.0, 0.76, 0.48)
	c.antigrav.color = Color(0.09, 0.15, 0.38)
	c.wall.color = c.antigrav.color
	track.follow(OasisAxis.KNOTS, [["Départ", c.road, 84.0], ["Crêtes de sable", c.elevated, 255.0], ["Paroi du cadran", c.antigrav, 415.0],
			["Cadran solaire", c.antigrav, 505.0], ["Descente du cadran", c.antigrav, 588.0], ["Bassin des palmes", c.elevated, 818.0],
			["Paroi des jardins", c.antigrav, 985.0], ["Jardins suspendus", c.elevated, 1152.0], ["Balance de pierre", c.ramp, 1182.0], ["", null, 1206.0],
			["Réception", c.elevated, 1330.0], ["Descente des dunes", c.road, 1425.0], ["Rempart du couchant", c.antigrav, 1955.0],
			["Avenue des palmiers", c.road, 2060.0], ["Souk", c.elevated, 2130.0], ["Ligne d'arrivée", c.road, INF]])
	track.lakes = [Rect2(300.0, 20.0, 104.0, 200.0)]
	track.add_fork("Mirage des palmes", ["Bassin des palmes", 0.03, -1.0], ["Bassin des palmes", 0.95, -1.0], [["Bassin des palmes", 0.5, -50.0, 6.5, -80.0]], c.wall, [], 0)
	return track


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	ThemedCircuit.equip(parent, track, [["Départ", 0.55, 0.0], ["Crêtes de sable", 0.12, 0.0], ["Crêtes de sable", 0.72, 0.0], ["Paroi du cadran", 0.3, 0.0], ["Cadran solaire", 0.5, 0.0],
			["Bassin des palmes", 0.3, 0.0], ["Bassin des palmes", 0.48, 0.0], ["Bassin des palmes", 0.7, 0.0], ["Jardins suspendus", 0.75, 0.0], ["Rempart du couchant", 0.2, 0.0], ["Rempart du couchant", 0.55, 0.0], ["Souk", 0.4, 0.0]],
			[["Départ", 0.8], ["Paroi des jardins", 0.96], ["Réception", 0.8], ["Avenue des palmiers", 0.4]], with_items, false)
	OasisDecor.new(parent, Scenery.new(parent, track), track).build()
	return track
