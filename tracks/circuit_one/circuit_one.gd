class_name CircuitOne
## Principauté de bord de mer, sur le modèle du circuit de Monaco : ligne droite le long du port, montée jusqu'à la place du casino, épingle,
## tunnel, chicane et virage de la Rascasse. Environ 2,7 km et 50 m de dénivelé, avec ce qu'un circuit réel n'a pas : route au plafond
## sous l'aqueduc, deux tours de phare en descendant, grand saut au-dessus de la mer, cité engloutie au fond du port, boucle verticale et envol en deltaplane.

## Voiles et canots.
const SAILS: Array[Color] = [Color(0.86, 0.22, 0.17), Color(0.16, 0.45, 0.7), Color(1.0, 0.78, 0.2), Color(0.15, 0.55, 0.48)]
## Façades du village.
const WALLS: Array[Color] = [Color(0.98, 0.72, 0.5), Color(1.0, 0.88, 0.6), Color(0.97, 0.66, 0.56), Color(0.92, 0.7, 0.36), Color(0.76, 0.86, 0.86), Color(0.99, 0.95, 0.86), Color(0.86, 0.5, 0.36)]
## Chemises et robes.
const CLOTHES: Array[Color] = [Color(0.95, 0.35, 0.3), Color(0.3, 0.6, 0.8), Color(1.0, 0.82, 0.4), Color(0.45, 0.72, 0.5), Color(0.96, 0.62, 0.72)]
## Largeur de côte (m) au-delà du tracé.
const SHORE := 26.0
## Bras du port que l'on survole en deltaplane.
const INLET := Rect2(-62.0, 137.0, 112.0, 56.0)


static func build(parent: Node3D, with_items: bool = true) -> RibbonBuilder:
	var track := lay_out()
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	props.add_ground(Vector3(290, 0, -20), Vector2(1060, 1060), false)
	props.add_boost_pad("Départ", 0.65, -4.0, pad)
	props.add_boost_pad("Boulevard", 0.75, 3.0, pad)
	props.flood(track.basin)
	props.add_boost_pad("Cité engloutie", 0.8, 4.0, pad)
	for along: float in [0.3, 0.62]:
		props.add_boost_pad("Montée du casino", along, 0.0, pad)
	props.add_boost_pad("La bosse", 0.2, 0.0, pad)
	props.add_boost_pad("Aqueduc des citronniers", 0.35, 0.0, pad)
	props.add_boost_pad("Épingle du phare", 0.55, 0.0, pad)
	props.add_boost_pad("Corniche", 0.75, 0.0, pad)
	props.add_boost_pad("Saut de la marina", 0.25, 0.0, pad)
	props.add_panel("Saut de la marina", TrackProps.ORANGE)
	props.add_panel("La bosse", TrackProps.ORANGE)
	props.add_boost_pad("Tunnel", 0.8, -3.0, pad)
	props.add_boost_pad("Envol", 0.2, 0.0, pad)
	props.add_glide_gate("Envol", 0.8)
	props.add_panel("Envol", TrackProps.BLUE)
	props.add_antigravity_panels()
	props.add_boost_pad("Avant la boucle", 0.4, 0.0, pad)
	props.add_boost_pad("Toits du village", 0.4, 0.0, pad)
	props.add_boost_pad("Toits du village", 0.65, 0.0, pad)
	props.add_boost_pad("Toits du village", 0.85, 0.0, pad)
	if with_items:
		for row: Array in [["Départ", 0.45], ["Belvédère", 0.6], ["Tunnel", 0.35], ["Tribunes", 0.45]]:
			props.add_item_row(row[0], row[1])
	var scenery := Scenery.new(parent, track)
	props.add_fork_signs(scenery, RivieraModels.pair("fourche"))
	_add_scenery(scenery, track)
	return track


## Côte méditerranéenne : baie, port, village aux toits de tuiles, aqueducs fleuris, citronniers et falaises.
static func _add_scenery(scenery: Scenery, track: RibbonBuilder) -> void:
	var headland := RivieraModels.model("promontoire")
	var cypress := RivieraModels.model("cypres")
	var lemon_tree := RivieraModels.model("citronnier")
	var bougainvillea := RivieraModels.model("bougainvillier")
	var wall := RivieraModels.model("muret")
	scenery.turn_arrows = RivieraModels.pair("fleche")
	scenery.shortcut_arrows = RivieraModels.pair("detour")
	scenery.island(SHORE, Color(0.9, 0.79, 0.58))
	scenery.around(headland, 9, 330.0, 0.0, Vector2(1.6, 2.6), -1.5)
	scenery.around(RivieraModels.model("montagne"), 5, 1000.0, 0.0, Vector2(1.0, 1.6))
	scenery.around(RivieraModels.model("voilier#large", SAILS[0]), 5, 170.0, 0.0, Vector2(1.2, 1.9), -1.7)
	scenery.around(RivieraModels.model("voilier#large", SAILS[1]), 4, 210.0, 0.0, Vector2(1.2, 1.9), -1.7)
	scenery.landform(headland, Vector2(412, -236), 1.0, 92.0, 0.6)
	var bridges: Array[String] = ["Pont de pierre", "Montée du casino", "Clocher"]
	scenery.supports(bridges + RivieraHeights.VIADUCTS, RivieraModels.model("pile"))
	RivieraHeights.build(scenery, track)
	_add_market(scenery, track)
	scenery.reserve("Tunnel", 14.0)
	var landmarks := Landmarks.new(scenery.parent(), track, scenery)
	landmarks.carved = true
	landmarks.water(Color(0.03, 0.55, 0.68))
	landmarks.basin(["Cale du port", "Esses", "Esses, sortie", "Cité engloutie", "Remontée"], Color(0.86, 0.75, 0.52))
	RivieraDepths.build(scenery, track, landmarks)
	for bridge: String in ["Pont de pierre", "Montée du casino"]:
		landmarks.stone_bridge(bridge, RivieraModels.SANDSTONE)
	landmarks.tunnel("Tunnel", track.offroad_color, RivieraModels.SANDSTONE, [bougainvillea, cypress])
	landmarks.quay(Rect2(13.3, -118.0, 30.0, 252.0), RivieraModels.SANDSTONE.lightened(0.1))
	for place: Array in [["Départ", 0.62], ["Réception", 0.7]]:
		_add_parapets(scenery, landmarks.aqueduct(place[0], place[1], RivieraModels.SANDSTONE))

	for place: float in [0.3, 0.45, 0.6, 0.75]: # Allée fleurie entre la Rascasse et le dernier virage.
		scenery.gate("Tribunes", place, func(_half: float) -> Mesh: return RivieraModels.model("berceau"))
	_add_broken_jetty(scenery, Interiors.upright(track.at("Réception", 0.0)), scenery.span_of("Réception"))
	for at: Vector3 in [Vector3(492, -150, 20), Vector3(500, -115, 130), Vector3(488, -102, 70), Vector3(496, -178, 200)]:
		scenery.single(RivieraModels.model("epave"), Transform3D(Basis(Vector3.UP, deg_to_rad(at.z)), Vector3(at.x, Landmarks.WATER, at.y)))

	_add_stands(scenery, "Départ", -19.0, [0.12, 0.4])
	_add_stands(scenery, "Ligne d'arrivée", -19.0, [0.62])
	scenery.line(RivieraModels.model("drapeau"), "Départ", 15.0, 18.0, 0.0, 0.5)
	scenery.along(RivieraModels.model("panneau_citron"), "Départ", -17.0, [0.76])
	scenery.along(RivieraModels.model("panneau_voile"), "Réception", 17.0, [0.3, 0.75])

	# Village : quais du port, entrée du pont et arrivée. Aucune maison n'a la taille ni la couleur de sa voisine.
	var turn := 0
	for street: Array in [["Ligne d'arrivée", 26.0, [0.47, 0.58, 0.7, 0.82, 0.93]], ["Départ", 26.0, [0.09, 0.23, 0.36]], ["Boulevard", 26.0, [0.6]], ["Montée du casino", -30.0, [0.06, 0.16, 0.26]],
			["Montée du casino", 30.0, [0.1, 0.2]], ["Traverse", 25.0, [0.4, 0.8]], ["Traverse", -25.0, [0.5]], ["Virage du port", 28.0, [0.35, 0.7]], ["Tribunes", -26.0, [0.2, 0.42]],
			["Tribunes", 26.0, [0.75]], ["Sortie du port", -25.0, [0.3]], ["Virage de la Rascasse", -26.0, [0.26, 0.4, 0.76]], ["Dernier virage", -25.0, [0.46, 0.56, 0.88]], ["Virage de la Rascasse", 26.0, [0.5]]]:
		for place: float in street[2]:
			var house := RivieraModels.model("maison" if turn % 5 in [1, 3] else "villa", WALLS[turn * 3 % WALLS.size()])
			scenery.along(house, street[0], street[1], [place], 0.0, false, Variety.house())
			turn += 1
	# Ville haute : immeubles posés au pied de la colline, leurs derniers étages au niveau de la route. Bas du côté du port, pour garder la vue.
	for street: Array in [["Montée du casino", -22.0, [0.34, 0.43, 0.52, 0.61, 0.7, 0.79, 0.88, 0.97], 0.75, 1.55], ["Montée du casino", 22.0, [0.38, 0.5, 0.74], 0.55, 0.95],
			["Virage de l'opéra", 24.0, [0.3, 0.75], 1.3, 1.4],
			["Virage de l'opéra", -24.0, [0.45], 1.5, 1.5], ["Place du casino", -24.0, [0.1, 0.32, 0.54, 0.76], 1.5, 1.45], ["Descente des jardins", -23.0, [0.4], 1.4, 1.4],
			["Ligne d'arrivée", -27.0, [0.08, 0.24, 0.42], 0.55, 0.7], ["Virage de la Rascasse", -36.0, [0.12, 0.5, 0.6, 0.92], 0.42, 0.9], ["Dernier virage", -31.0, [0.2, 0.3, 0.7], 0.85, 0.5],
			["Sortie du port", -34.0, [0.8], 0.5, 0.5]]:
		for i: int in street[2].size():
			turn += 1
			var height := lerpf(street[3], street[4], float(i) / maxi(street[2].size() - 1, 1))
			var block := RivieraModels.model("immeuble", WALLS[turn * 3 % WALLS.size()], height * (0.95 + 0.1 * fposmod(turn * 0.618, 1.0)))
			scenery.along(block, street[0], street[1] * (1.0 + 0.12 * (height - 0.8)), [street[2][i]] as Array[float])
	for at: Vector3 in [Vector3(127, -48, 0.6), Vector3(150, -64, 0.72), Vector3(176, -68, 0.56), Vector3(200, -72, 0.66), # Quai du port, puis pied de la colline.
			Vector3(302, -112, 0.6), Vector3(326, -126, 0.75), Vector3(352, -140, 0.62), Vector3(312, -146, 0.85), Vector3(340, -168, 0.95), Vector3(306, -182, 0.8)]:
		turn += 1
		var home := RivieraModels.model("immeuble", WALLS[turn * 3 % WALLS.size()], at.z)
		scenery.landform(home, Vector2(at.x, at.y), 1.0, 8.0, 0.25 * sin(turn * 2.0) + (0.0 if at.x < 250.0 else PI + 0.6))
	var belfry := RivieraModels.model("campanile", Color.WHITE, 0.27) # Celui du virage, en petit.
	scenery.along(belfry, "Ligne d'arrivée", 33.0, [0.995])
	scenery.along(belfry, "Traverse", -38.0, [0.3])
	var table := Variety.of(PI, Vector2(0.88, 1.15), Vector2(0.06, 0.04), Vector2(1.5, 0.4))
	for place: Array in [["Ligne d'arrivée", [0.42, 0.52, 0.64, 0.76, 0.88]], ["Sortie du port", [0.3, 0.8]]]:
		scenery.along(RivieraModels.model("parasol"), place[0], 19.6, Array(place[1], TYPE_FLOAT, "", null), 0.0, false, table)
	_add_harbour(scenery)
	_add_seafront(scenery, track)

	var tree := Variety.tree()
	var forked := RivieraModels.model("cypres_fourchu")
	var olive := RivieraModels.model("olivier")
	var low_wall := RivieraModels.model("muret_bas")
	for row: Array in [["Boulevard", 16.0, 0.4, 1.0], ["Réception", 16.0, 0.05, 0.95], ["Tribunes", 16.0, 0.5, 1.0], ["Tribunes", -16.0, 0.0, 1.0], ["Sortie du port", 16.0, 0.0, 1.0]]:
		scenery.mixed([wall, low_wall, wall, low_wall, null], row[0], row[1], 6.6, row[2], row[3], Variety.wall())
	scenery.mixed([cypress, cypress, forked], "Réception", -20.0, 7.0, 0.0, 1.0, tree)
	scenery.mixed([cypress, forked, null, cypress], "Départ", -30.0, 5.5, 0.55, 1.0, tree)
	scenery.mixed([cypress, forked, olive, cypress], "Tribunes", -19.0, 7.0, 0.55, 1.0, tree)
	scenery.mixed([lemon_tree, lemon_tree, olive], "Tribunes", 18.5, 8.0, 0.3, 0.7, tree)
	scenery.mixed([lemon_tree, olive, lemon_tree], "Montée du casino", 24.0, 9.0, 0.3, 0.75, tree)
	scenery.mixed([lemon_tree, cypress, olive], "Montée du casino", -26.0, 9.0, 0.34, 0.95, tree)
	for section: String in ["Départ", "Réception", "Tribunes", "Sortie du port", "Ligne d'arrivée"]:
		for side: float in [-1.0, 1.0]:
			scenery.line(RivieraModels.model("amarre"), section, side * 12.95, 18.0, 0.04, 0.66, true)
	var thing := Variety.thing()
	var crate := RivieraModels.model("cageot")
	scenery.along(crate, "Ligne d'arrivée", 15.6, [0.44, 0.455, 0.61, 0.8], 0.0, false, thing)
	scenery.along(crate, "Sortie du port", 15.6, [0.5], 0.0, false, thing)
	var pots := RivieraModels.model("pots")
	scenery.along(pots, "Ligne d'arrivée", 15.4, [0.41, 0.5, 0.55, 0.73, 0.9], 0.0, false, thing)
	scenery.along(pots, "Sortie du port", 15.4, [0.1, 0.9], 0.0, false, thing)
	scenery.along(RivieraModels.model("agave"), "Chicane", -16.5, [0.1, 0.4, 0.8], 0.0, false, thing)
	scenery.along(RivieraModels.model("agave"), "Chicane, sortie", 17.0, [0.1, 0.3, 0.6, 0.9], 0.0, false, thing)
	scenery.along(RivieraModels.model("pneus"), "Virage de la Rascasse", -14.5, [0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], 2.0)
	scenery.turn_signs("Sainte-Fleur", 1.0)
	scenery.turn_signs("Chicane", -1.0)
	scenery.turn_signs("Virage du port", -1.0)
	scenery.turn_signs("Virage de la Rascasse", 1.0)
	scenery.turn_signs("Dernier virage", 1.0)
	scenery.shortcut_signs()
	_add_people(scenery)
	_add_animals(scenery)

	scenery.groves(cypress, 16, 6, 20.0)
	scenery.groves(forked, 10, 5, 18.0)
	scenery.groves(lemon_tree, 6, 5, 16.0)
	scenery.groves(olive, 9, 5, 18.0)
	scenery.groves(RivieraModels.model("pin"), 16, 5, 18.0)
	scenery.border(lemon_tree, 56.0, 18.0, 28.0)
	scenery.border(olive, 60.0, 18.5, 30.0)
	scenery.border(cypress, 36.0, 18.0, 34.0)
	scenery.border(forked, 70.0, 18.0, 32.0)
	scenery.border(RivieraModels.model("agave"), 34.0, 15.6, 21.0, 190.0)
	scenery.border(bougainvillea, 14.0, 15.5, 21.0, 220.0)
	scenery.border(RivieraModels.model("buisson"), 19.0, 15.5, 22.0, 200.0)
	scenery.border(RivieraModels.model("lavande"), 36.0, 14.9, 20.0, 150.0)
	scenery.border(RivieraModels.model("touffe"), 6.0, 14.4, 20.0, 110.0)
	scenery.border(RivieraModels.model("rocher", Color.WHITE, 0.1), 42.0, 16.5, 26.0, 260.0)


## Tribunes et leur public, une rangée de cinq spectateurs trois fois par gradin.
static func _add_stands(scenery: Scenery, section: String, side: float, places: Array[float]) -> void:
	var crowd: Array[Transform3D] = []
	var stand := RivieraModels.model("tribune")
	for place: float in places:
		var at := scenery.beside(section, side, place)
		if not scenery.fits(stand, at):
			continue
		scenery.plant(stand, [at] as Array[Transform3D])
		for row: int in 5:
			for k: int in 3:
				if (k + row * 2 + crowd.size() / 15) % 7 != 6: # Quelques places vides.
					var turned := Basis(Vector3.UP, 0.12 * sin(row * 5.0 + k * 3.0))
					crowd.append(at * Transform3D(turned, Vector3((k - 1) * 7.5 + 0.4 * sin(row * 9.0 + k), 0.9 * (row + 1), row * 1.6)))
	scenery.plant(RivieraModels.model("rangee"), crowd, false, 170.0)


## Garde-corps fleuris des deux bords d'un aqueduc (voir Landmarks.aqueduct).
static func _add_parapets(scenery: Scenery, aqueduct: Array) -> void:
	const MODULE := 5.5
	var frame: Transform3D = aqueduct[0]
	var size: Vector3 = aqueduct[1]
	var count := roundi(size.x * 2.0 / MODULE)
	var stretch := size.x * 2.0 / (count * MODULE)
	var places: Array[Transform3D] = []
	for i: int in count:
		for face: float in [-1.0, 1.0]:
			var at := Vector3((i + 0.5) * MODULE * stretch - size.x, size.y, face * size.z / 2.0)
			places.append(frame * Transform3D(Basis(Vector3.UP, PI if face > 0.0 else 0.0) * Basis.from_scale(Vector3(stretch, 1, 1)), at))
	scenery.plant(RivieraModels.model("parapet"), places, true, 0.0, true)


## Bout de ponton rompu. `end` : bout de la route, le vide vers -Z. `half` : demi-largeur de la route.
static func _add_broken_jetty(scenery: Scenery, end: Transform3D, half: float) -> void:
	const MODULE := 6.6
	var count := ceili(half * 2.0 / MODULE)
	var planks: Array[Transform3D] = []
	for i: int in count:
		planks.append(end * Transform3D(Basis.from_scale(Vector3(half * 2.0 / (count * MODULE), 1, 1.0 + 0.25 * sin(i * 4.0))), Vector3(((i + 0.5) / count - 0.5) * half * 2.0, 0, 0)))
	scenery.plant(RivieraModels.model("planches"), planks, true, 0.0, true)
	var posts: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		posts.append(end * Transform3D(Basis.IDENTITY, Vector3(side * (half + 0.9), 0, 0)))
	scenery.plant(RivieraModels.model("pieux"), posts, true, 0.0, true)


## Halle du marché : murs de pierre à baies ouvertes, charpente, étals de fruits et de fleurs sous des stores rayés.
static func _add_market(scenery: Scenery, track: RibbonBuilder) -> void:
	var hall := Interiors.Room.new("Traverse", 0.03, 0.97)
	hall.aisle = 5.5
	hall.wall_height = 7.8
	hall.rise = 4.6
	hall.wall = Color(0.95, 0.78, 0.55)
	hall.ceiling = Color(0.62, 0.42, 0.26)
	hall.cover = RivieraModels.TILE
	hall.floor = RivieraModels.SANDSTONE
	hall.trim = RivieraModels.SANDSTONE.lightened(0.2)
	hall.door = 8.4
	hall.skin = RivieraModels.shell()
	hall.ceiling_finish = PartMesh.Finish.ICE
	hall.cover_finish = PartMesh.Finish.METAL
	Interiors.measure(scenery, hall)
	# Modèles faits aux mesures de cette halle : voir tools/blender/riviera_halle.py avant de les changer.
	hall.frame = RivieraModels.model("charpente")
	hall.hanging = RivieraModels.model("guirlande_halle")
	hall.front = RivieraModels.model("horloge")
	hall.stock = [RivieraModels.model("etal_agrumes", Color(0.9, 0.2, 0.15)), RivieraModels.model("etal_fleurs", Color(0.16, 0.55, 0.45)),
			RivieraModels.model("etal_vin"), RivieraModels.model("etal_primeurs", Color(0.15, 0.45, 0.78))]
	Interiors.build(scenery, track, hall)
	var shoppers := 0
	for stalls: Array in hall.stocked: # Un client devant la plupart des étals.
		for stall: Transform3D in stalls:
			shoppers += 1
			if shoppers % 4 != 0:
				var stand := stall * Transform3D(Basis(Vector3.UP, PI + 0.5 * sin(shoppers * 2.0)), Vector3(0.8 * sin(shoppers * 5.0), 0, -1.75))
				scenery.plant(_person(shoppers, false), [stand.orthonormalized()] as Array[Transform3D], true, 170.0, true)

	# Galerie du palais : la route des toits passe par l'étage noble, fenêtres ouvertes sur la baie.
	var palace := Interiors.Room.new("Toits du village", 0.36, 0.56)
	palace.aisle = 2.2
	palace.wall_height = 5.6
	palace.rise = 3.6
	palace.roof = Interiors.Roof.BARREL
	palace.wall = Color(0.96, 0.62, 0.42)
	palace.ceiling = Color(0.35, 0.6, 0.78)
	palace.cover = RivieraModels.TILE
	palace.floor = Color(0.93, 0.88, 0.78)
	palace.trim = RivieraModels.SANDSTONE.lightened(0.25)
	palace.window = Vector2(1.6, 4.8)
	palace.door = 7.2
	palace.skin = hall.skin
	palace.wall_finish = PartMesh.Finish.PAINT
	palace.ceiling_finish = PartMesh.Finish.PAINT
	palace.cover_finish = PartMesh.Finish.METAL
	Interiors.measure(scenery, palace)
	palace.frame = RivieraModels.model("doubleau")
	palace.hanging = RivieraModels.model("lustre")
	palace.stock = [RivieraModels.model("urne")]
	palace.lower = RivieraModels.model("fenetre")
	Interiors.build(scenery, track, palace)



## Pontons, canots et voiliers à quai dans le port et la baie.
static func _add_harbour(scenery: Scenery) -> void:
	const PIECE := 12.0
	var piers: Array[Transform3D] = []
	var fishers: Array[Transform3D] = []
	for berth: Vector3 in [Vector3(42, 60, -90), Vector3(42, 5, -90), Vector3(42, -70, -90), Vector3(42, 125, -90), Vector3(-38, -60, 90), Vector3(-38, 20, 90)]:
		var foot := Transform3D(Basis(Vector3.UP, deg_to_rad(berth.z)), Vector3(berth.x, -0.75, berth.y))
		for i: int in 4:
			piers.append(foot * Transform3D(Basis.IDENTITY, Vector3(0, 0, -i * PIECE)))
		for i: int in 3:
			var boat := foot * Transform3D(Basis(Vector3.UP, 0.1 * sin(i * 3.0 + berth.x)), Vector3(3.6 if i % 2 == 0 else -3.6, 0, -20.0 - i * 9.0))
			boat.origin.y = Landmarks.WATER - 0.22
			scenery.single(RivieraModels.model("canot", SAILS[i]), boat.scaled_local(Vector3.ONE * (1.0 + 0.16 * sin(i * 5.0 + berth.y))))
		fishers.append(foot * Transform3D(Basis(Vector3.UP, 0.3 * sin(berth.y)), Vector3(0.5 * sin(berth.x), 1.27, -47.75)))
		if berth.x > 0.0:
			fishers.append(foot * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-1.55, 1.27, -29.0)))
		var strollers: Array[Transform3D] = [foot * Transform3D(Basis.IDENTITY, Vector3(0.2, 1.27, -22.0))]
		scenery.plant(_person(int(berth.y), true), strollers, true, 190.0)
	scenery.plant(RivieraModels.model("ponton"), piers)
	scenery.plant(RivieraModels.model("pecheur"), fishers, true, 170.0)
	var index := 0
	for mooring: Vector3 in [Vector3(84, 24, 80), Vector3(82, 82, 100), Vector3(92, -30, 10), Vector3(94, 58, -10), Vector3(90, -110, 40), Vector3(90, 150, 160), Vector3(165, -130, 5),
			Vector3(250, -150, 20), Vector3(250, 10, 95), Vector3(-70, 2, 80), Vector3(-84, -120, 20), Vector3(240, 95, 140), Vector3(420, 0, 60), Vector3(200, -165, 120)]:
		scenery.single(RivieraModels.model("voilier", SAILS[index % SAILS.size()]), Transform3D(Basis(Vector3.UP, deg_to_rad(mooring.z)) * Basis.from_scale(Vector3.ONE * (1.0 + 0.2 * sin(index * 2.6))), Vector3(mooring.x, -1.7, mooring.y)))
		index += 1


## Bord de l'eau : yachts à quai et au mouillage, feux de la cale, bornes au bout des barrières, glaciers, palmiers et montgolfières de l'envol.
static func _add_seafront(scenery: Scenery, track: RibbonBuilder) -> void:
	var index := 0
	for berth: Vector3 in [Vector3(58, 94, -90), Vector3(58, 32, -90), Vector3(59, -40, -90), Vector3(60, -104, -90), Vector3(32, 165, 0), Vector3(-36, 164, 180), Vector3(212, 128, 25), Vector3(252, -62, 165), Vector3(330, 40, 70)]:
		var size := 0.95 + 0.12 * sin(index * 2.3)
		var yacht := RivieraModels.model("yacht", [Color(0.98, 0.97, 0.94), Color(0.12, 0.25, 0.42), Color(0.98, 0.97, 0.94), Color(0.75, 0.16, 0.14), Color(0.2, 0.55, 0.55)][index % 5], size)
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(berth.z)), Vector3(berth.x, Landmarks.WATER - 1.5 * size, berth.y))
		if scenery.fits(yacht, place):
			scenery.single(yacht, place)
		index += 1
	for side: float in [-1.0, 1.0]: # Feux de la cale : la route passe entre les deux.
		var light := scenery.beside("Cale du port", side * 15.0, 0.02)
		scenery.landform(RivieraModels.model("phare", Color.WHITE, 0.17), Vector2(light.origin.x, light.origin.z), 1.0, 3.0)
	var ends: Array[Transform3D] = []
	for end: Transform3D in track.barrier_ends:
		if end.basis.y.y > 0.9 and not track.ribbons().any(func(ribbon: RibbonBuilder) -> bool: return ribbon.covers(end.origin, 0.8)) and not ends.any(func(other: Transform3D) -> bool: return other.origin.distance_to(end.origin) < 1.5):
			ends.append(end)
	scenery.plant(RivieraModels.model("musoir"), ends, true, 0.0, true)
	for stand: Array in [["Départ", 18.6, 0.31], ["Ligne d'arrivée", 18.6, 0.34], ["Tribunes", 18.6, 0.12], ["Virage du port", 19.0, 0.55], ["Réception", 18.6, 0.85]]:
		scenery.along(RivieraModels.model("glacier"), stand[0], stand[1], [stand[2]] as Array[float])
	var palms: Array[Mesh] = [RivieraModels.model("palmier"), RivieraModels.model("palmier_courbe"), RivieraModels.model("palmier_nain"), RivieraModels.model("palmier")]
	for row: Array in [["Ligne d'arrivée", 19.5, 0.06, 0.5, 11.0], ["Ligne d'arrivée", -19.5, 0.1, 0.95, 12.0], ["Sortie du port", 19.5, 0.1, 1.0, 11.0], ["Sortie du port", -19.5, 0.1, 1.0, 10.0], ["Virage de la Rascasse", -20.0, 0.0, 1.0, 10.0],
			["Virage du port", 20.0, 0.0, 0.85, 11.0], ["Dernier virage", -19.0, 0.1, 0.9, 12.0], ["Dernier virage", 19.0, 0.2, 0.8, 11.0]]:
		scenery.mixed(palms, row[0], row[1], row[4], row[2], row[3], Variety.of(PI, Vector2(0.6, 0.85), Vector2(0.06, 0.06), Vector2(2.0, 0.6)))
	for sky: Array in [[Vector3(46, 30, 128), 1.7], [Vector3(-52, 38, 92), 2.2], [Vector3(74, 48, 226), 2.6], [Vector3(-70, 26, 205), 1.6], [Vector3(205, 52, 60), 2.8], [Vector3(330, 78, -210), 2.2]]:
		scenery.hover(RivieraModels.model("ballon"), Transform3D(Basis(Vector3.UP, (sky[0] as Vector3).x).scaled(Vector3.ONE * (sky[1] as float)), sky[0]), 4.0, 13.0 + 5.0 * (sky[1] as float))


## Passant ou passante, de la garde-robe du circuit. `walking` : va et vient le long de -Z.
static func _person(index: int, walking: bool) -> Mesh:
	return RivieraModels.model(("passante" if index % 2 else "passant") + ("" if walking else "#arret"), CLOTHES[index * 2 % CLOTHES.size()])


## Promeneurs des quais, groupes qui bavardent, spectateurs à la barrière, linge entre les maisons.
static func _add_people(scenery: Scenery) -> void:
	var index := 0
	for walk: Array in [["Ligne d'arrivée", 17.3, [0.45, 0.58, 0.7, 0.86]], ["Départ", 17.6, [0.07, 0.16, 0.27, 0.37]], ["Boulevard", 17.5, [0.7]], ["Sortie du port", 17.4, [0.5]],
			["Tribunes", -18.0, [0.2, 0.4]], ["Virage du port", 18.6, [0.3, 0.7]], ["Tribunes", 18.0, [0.8]], ["Réception", 18.8, [0.4]], ["Montée du casino", 18.0, [0.05]], ["Ligne d'arrivée", -17.6, [0.5, 0.75]]]:
		for place: float in walk[2]:
			index += 1
			var at := scenery.beside(walk[0], walk[1], place) * Transform3D(Basis(Vector3.UP, PI / 2.0 if index % 2 else -PI / 2.0), Vector3.ZERO)
			var person := _person(index, true)
			if [-9.0, 0.0, 9.0].all(func(ahead: float) -> bool: return scenery.fits(person, at.translated_local(Vector3(0, 0, ahead)))): # Libre d'un bout à l'autre.
				scenery.plant(person, [at.scaled_local(Vector3.ONE * (1.02 + 0.1 * sin(index * 3.0)))] as Array[Transform3D], true, 190.0)
	for group: Array in [["Départ", 15.6, 0.5, 3], ["Départ", 15.6, 0.57, 2], ["Départ", -15.6, 0.5, 3], ["Ligne d'arrivée", 15.9, 0.6, 2], ["Ligne d'arrivée", -15.8, 0.5, 4], ["Ligne d'arrivée", -15.8, 0.72, 3],
			["Boulevard", 15.7, 0.6, 3], ["Tribunes", 15.6, 0.8, 3], ["Réception", -15.7, 0.5, 3], ["Réception", 18.6, 0.6, 2], ["Sortie du port", 15.7, 0.7, 3], ["Chicane, sortie", -15.7, 0.5, 2]]:
		var spot := scenery.beside(group[0], group[1], group[2])
		for i: int in group[3]:
			index += 1
			var stand := spot * Transform3D(Basis(Vector3.UP, 0.5 * sin(index * 4.0)), Vector3((i - 1) * 1.15, 0, 0.5 * absf(sin(index * 2.0))))
			var person := _person(index, false)
			if scenery.fits(person, stand, 0.2):
				scenery.plant(person, [stand.scaled_local(Vector3.ONE * (1.02 + 0.13 * sin(index * 5.0)))] as Array[Transform3D], true, 170.0)
	for line: Array in [["Ligne d'arrivée", 23.5, [0.525, 0.64, 0.76, 0.875]], ["Départ", 23.5, [0.16, 0.295]], ["Tribunes", -23.0, [0.31]], ["Montée du casino", -27.0, [0.11, 0.21]]]:
		scenery.along(RivieraModels.model("linge"), line[0], line[1], Array(line[2], TYPE_FLOAT, "", null), 0.0, false, Variety.of(0.25, Vector2(0.85, 1.1), Vector2(0.05, 0.1), Vector2(0.4, 1.0), 0.0, true))


## Mouettes sur le port et les baies, pigeons des places, dauphins et chats.
static func _add_animals(scenery: Scenery) -> void:
	var gulls: Array[Transform3D] = []
	for sky: Array in [[Vector3(95, 15, 60), 7], [Vector3(85, 11, -60), 5], [Vector3(-75, 13, -70), 6], [Vector3(272, 16, -10), 5], [Vector3(545, 28, -80), 6], [Vector3(505, 24, -190), 4], [Vector3(250, 13, 170), 4]]:
		for i: int in sky[1]:
			var off := Vector3(sin(i * 2.4) * 9.0, i * 1.7, cos(i * 2.4) * 9.0)
			gulls.append(Transform3D(Basis.from_scale(Vector3.ONE * (1.3 + 0.35 * sin(i * 3.0))), sky[0] + off))
	scenery.plant(RivieraModels.model("mouette"), gulls, false, 320.0)
	var pods: Array[Transform3D] = []
	for sea: Vector3 in [Vector3(-101, 0, -24), Vector3(-98, 0, -28), Vector3(84, 0, -45), Vector3(200, 0, 60), Vector3(204, 0, 56), Vector3(520, 0, -96), Vector3(524, 0, -92)]:
		pods.append(Transform3D(Basis.from_scale(Vector3.ONE * (1.25 + 0.15 * sin(sea.x))), Vector3(sea.x, Landmarks.WATER, sea.z)))
	scenery.plant(RivieraModels.model("dauphin"), pods, false, 260.0)
	var flock := 0
	for square: Array in [["Départ", 16.4, 0.42], ["Départ", -16.4, 0.4], ["Boulevard", 16.2, 0.5], ["Chicane", -17.5, 0.8], ["Réception", -16.4, 0.7], ["Sortie du port", 16.6, 0.3], ["Ligne d'arrivée", -16.6, 0.6], ["Ligne d'arrivée", 16.5, 0.67]]:
		flock += 1
		var birds: Array[Transform3D] = []
		var middle := scenery.beside(square[0], square[1], square[2])
		for i: int in 8 + flock % 4:
			var spread := Vector3(sin(i * 2.4 + flock) * (0.5 + 0.32 * i), 0, cos(i * 2.4 + flock) * (0.4 + 0.12 * i))
			var bird := middle * Transform3D(Basis(Vector3.UP, i * 1.9 + flock), spread)
			if scenery.fits(RivieraModels.model("pigeon"), bird, 0.3):
				birds.append(bird.scaled_local(Vector3.ONE * (1.25 + 0.2 * sin(i * 7.0))))
		Flock.settle(scenery, birds)
	scenery.along(RivieraModels.model("chat"), "Ligne d'arrivée", 14.9, [0.46, 0.78], 0.0, false, Variety.of(0.9, Vector2(1.2, 1.5)))
	scenery.along(RivieraModels.model("chat"), "Virage du port", 15.2, [0.5], 0.0, false, Variety.of(0.9, Vector2(1.2, 1.5)))
	scenery.along(RivieraModels.model("chat"), "Tribunes", -14.9, [0.35], 0.0, false, Variety.of(0.9, Vector2(1.2, 1.5)))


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

	var ancient := elevated.duplicate_style() # Voie antique, au fond du port.
	ancient.color = Color(0.5, 0.45, 0.36)

	var track := RibbonBuilder.new(Vector3.ZERO)
	track.seamless = true
	track.stone_walls = true
	track.offroad_color = Color(0.38, 0.52, 0.17)
	track.patch_color = Color(0.66, 0.64, 0.3)
	# Du départ à la place du casino : virage serré au pied de la colline, puis la montée.
	var spiral := antigrav.duplicate_style()
	spiral.width = 14.0
	track.straight("Départ", road, 170.0)
	track.turn("Sainte-Fleur", road, 90.0, 45.0)
	track.straight("Boulevard", road, 60.0)
	track.turn("Montée du casino", elevated, -25.0, 550.0, 0.0, 46.0)
	track.turn("Virage de l'opéra", elevated, -75.0, 45.0, 12.0)
	track.turn("Place du casino", elevated, 110.0, 42.0, 10.0)
	track.straight("Descente des jardins", elevated, 30.0)
	track.leap("La bosse", ramp, 24.0, 2.4, 14.0, 1.0)
	track.straight("Belvédère", elevated, 52.0)
	track.turn("Mirabelle", elevated, 80.0, 42.0, 14.0)
	track.straight("Parvis du campanile", elevated, 40.0)
	# Au plafond sous l'aqueduc, puis l'épingle : près de deux tours autour du phare, en descendant.
	track.straight("Vers l'aqueduc", spiral, 45.0, 2.0, 180.0)
	track.straight("Aqueduc des citronniers", spiral, 44.0, 0.0, 180.0)
	track.straight("Sortie de l'aqueduc", spiral, 50.0, 0.0, 360.0)
	track.helix("Épingle du phare", spiral, -645.0, 26.0, -28.0, -60.0)
	track.straight("Corniche", spiral, 40.0, 0.0, 360.0)
	track.leap("Saut de la marina", ramp, 30.0, 3.0, 34.0, 19.0)
	track.straight("Réception", road, 60.0)
	track.straight("Tunnel", elevated, 75.0)
	track.straight("Sortie du tunnel", road, 10.0)
	# Le port : chicane, pont, halle du marché, Tabac, plongée par la cale à bateaux jusqu'à la cité engloutie, Rascasse.
	track.turn("Chicane", road, -40.0, 40.0)
	track.turn("Chicane, sortie", road, 40.0, 40.0)
	track.straight("Pont de pierre", elevated, 90.0, 0.0, 0.0, 5.0, 1)
	track.straight("Traverse", elevated, 55.0) # Halle du marché : sol dallé jusqu'à la barrière.
	track.turn("Virage du port", road, -75.0, 45.0)
	track.straight("Cale du port", elevated, 46.0, -9.0)
	track.turn("Esses", ancient, -35.0, 40.0, 0.0, -2.0)
	track.turn("Esses, sortie", ancient, 35.0, 40.0)
	track.straight("Cité engloutie", ancient, 44.0)
	track.straight("Remontée", ancient, 60.0, 11.0)
	track.straight("Sortie du port", road, 46.0)
	track.turn("Virage de la Rascasse", road, 90.0, 50.0)
	track.straight("Tribunes", road, 62.4)
	# Final en l'air : la route monte, passe la boucle sur son viaduc et s'élance en deltaplane au-dessus du bras du port.
	track.turn("Dernier virage", elevated, 90.0, 45.0, 8.0, 7.0)
	track.straight("Avant la boucle", antigrav, 25.0)
	track.vertical_loop("Boucle", antigrav, 15.0, 18.0)
	track.straight("Après la boucle", antigrav, 28.0)
	track.leap("Envol", ramp, 26.0, 2.4, 60.0, 7.0)
	track.close_to_start("Ligne d'arrivée", road, 45.0)
	track.add_shortcut("Départ", 0.68, "Boulevard", 0.6, 1.0, 25.0, 0.68)
	track.add_shortcut("Sortie du port", 0.04, "Tribunes", 0.7, 1.0, 25.0, 0.76)
	var dive := track.at("Cité engloutie", 0.0).origin
	track.basin = Rect2(dive.x - 47.0, 31.0, 96.0, track.at("Sortie du port", 0.0).origin.z - 33.0)
	var bay := RivieraHeights.beacon(track)
	track.lakes = [Rect2(42.0, -150.0, 60.0, 350.0), Rect2(90.0, -190.0, 110.0, 110.0), Rect2(185.0, -205.0, 96.0, 106.0), # Le port,
			Rect2(222.0, -115.0, 58.0, 150.0), # sa passe, sous le pont,
			Rect2(168.0, 20.0, 522.0, 90.0), Rect2(168.0, 98.0, 482.0, 100.0), Rect2(168.0, 186.0, 402.0, 74.0), # le large, en gradins pour rester en deçà de la plage,
			Rect2(270.0, -25.0, 430.0, 60.0), Rect2(358.0, -65.0, 342.0, 60.0), Rect2(448.0, -95.0, 252.0, 50.0),
			Rect2(483.0, -260.0, 45.0, 220.0), Rect2(514.0, bay.z - 150.0, 136.0, 130.0), Rect2(514.0, bay.z - 32.0, 176.0, 172.0), # sous le grand saut et autour du phare.
			Rect2(-122.0, -210.0, 84.0, 280.0), # Baie à gauche du départ,
			INLET, track.basin] # bras du port sous l'envol, bassin de la cité engloutie.
	var side := elevated.duplicate_style() # Autre route, sur pilotis, par l'étage du palais. Au-dehors du virage : le raccourci coupe par l'intérieur.
	side.width = 10.0
	track.add_fork("Toits du village", ["Départ", 0.5, -1.0], ["Boulevard", 0.72, -1.0], [["Sainte-Fleur", 0.1, -24.0, 6.6], ["Sainte-Fleur", 0.68, -24.0, 5.6]], side)
	var belfry := spiral.duplicate_style() # À travers le campanile, sur la paroi.
	belfry.width = 9.0
	track.add_fork("Clocher", ["Belvédère", 0.08, 1.0], ["Parvis du campanile", 0.57, 1.0], [["Mirabelle", 0.38, 18.0, -3.0, 60.0]], belfry, [], 20)
	return track
