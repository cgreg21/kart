extends TestCase
## Chaque circuit : route dégagée, décor à sa place, figures réussies, tours propres avec les treize karts.
## tools/test.sh lance ce fichier une fois par circuit, en parallèle (variable CIRCUIT).

## Passages tête en bas par tour : boucles et vrilles.
const INVERSIONS: Dictionary[String, int] = {"circuit_one": 2, "circuit_two": 3, "neopolis": 1, "oasis": 1, "cathedrale": 1, "serre": 1, "fonderie": 1,
	"station": 2, "pontons": 0, "mine": 0, "courrier": 1, "cerisiers": 0, "pirates": 0, "glace": 2}
## Sections où l'on retombe après un tremplin ou un vol plané.
const LANDINGS: Dictionary[String, Array] = {"circuit_one": ["Belvédère", "Réception", "Ligne d'arrivée"], "circuit_two": ["Crête"], "neopolis": ["Réception"], "oasis": ["Réception"], "serre": ["Retombée"],
	"fonderie": ["Retombée", "Réception"], "pontons": ["Retombée", "Ponton long", "Réception"], "mine": ["Réception"], "courrier": ["Réception", "Retombée"],
	"cerisiers": ["Réception"], "pirates": ["Retombée", "Réception"], "glace": ["Réception"]}
## Sections sous l'eau.
const DIVES: Dictionary[String, String] = {"circuit_one": "Remontée", "circuit_two": "Plongée", "pontons": "Vagues"}
## Circuits sans sol : sortir de la route, c'est tomber.
const VOIDS: Array[String] = ["oasis", "pontons", "courrier"]
## Volume à laisser libre au-dessus de la chaussée (m) et taille des cases de recherche.
const HEADROOM := Vector2(0.35, 4.0)
const CELL := 3.0
const DECOR_SHADERS: Array[String] = ["res://tracks/scenery.gdshader", "res://tracks/sculpt.gdshader", "res://tracks/sculpt_leaves.gdshader", "res://tracks/carved_shell.gdshader"]


func test_every_circuit_is_described() -> void:
	check(INVERSIONS.keys() == Array(TrackCatalog.IDS), "INVERSIONS décrit chaque circuit")
	check(TrackCatalog.NAMES.size() == TrackCatalog.IDS.size() and TrackCatalog.BUILDERS.size() == TrackCatalog.IDS.size(), "catalogue complet")


## Distance horizontale d'un point à l'axe, limitée aux échantillons à portée de hauteur.
func _nearest(at: Vector3, samples: Array[Transform3D], step: int) -> float:
	var best := INF
	for i: int in range(0, samples.size(), step):
		var origin := samples[i].origin
		if origin.y < at.y + 12.0 and origin.y > at.y - 3.0:
			best = minf(best, Vector2(origin.x - at.x, origin.z - at.z).length_squared())
	return sqrt(best)


func test_scenery_stays_off_the_road() -> void:
	for index: int in circuits():
		var parent := Node3D.new()
		add_child(parent)
		var track := TrackCatalog.build(index, parent, false)
		var triangles := 0
		var count := 0
		for node: Node in parent.get_children():
			if node is not MultiMeshInstance3D or node.get_meta(&"level", 0) > 0: # Une version de loin remplace celle de près.
				continue
			var multimesh := (node as MultiMeshInstance3D).multimesh
			var box := multimesh.mesh.get_aabb()
			triangles += multimesh.mesh.surface_get_array_index_len(0) / 3 * multimesh.instance_count
			count += multimesh.instance_count
			if node.get_meta(&"rail", false):
				continue # Piliers, poteaux et cerceaux suivent la piste : voir test_road_volume_is_free.
			for place: Transform3D in node.get_meta(&"places"):
				for x: float in [0.0, 0.5, 1.0]:
					for z: float in [0.0, 0.5, 1.0]:
						var corner := place * (box.position + box.size * Vector3(x, 0, z))
						var top := (place * (box.position + box.size * Vector3(x, 1, z))).y
						for ribbon: RibbonBuilder in track.ribbons():
							check(not ribbon.passes_near(corner, top, 0.1), "%s : décor sur la route, boîte %s en %s" % [TrackCatalog.NAMES[index], box.size, place.origin])
						for shortcut: RibbonBuilder.Cut in track.shortcuts:
							check(_nearest(corner, shortcut.path.samples, 1) > shortcut.path.segments[0].style.width / 2.0, "%s : décor sur un raccourci, boîte %s en %s" % [TrackCatalog.NAMES[index], box.size, place.origin])
		print("       %s : %d éléments de décor, %d triangles" % [TrackCatalog.NAMES[index], count, triangles])
		check(count > 500 and triangles < 900000, "budget de décor")
		parent.free()


## Portiques, cerceaux, poteaux, piliers, passerelles : aucun morceau dans le volume où passent les karts.
## Les poteaux débordent des barrières de quelques centimètres : le bord de la chaussée est toléré.
func test_road_volume_is_free() -> void:
	for index: int in circuits():
		var parent := Node3D.new()
		add_child(parent)
		var track := TrackCatalog.build(index, parent, false)
		var cells: Dictionary[Vector3i, PackedInt32Array] = {}
		var inverses: Array[Transform3D] = []
		var halves: PackedFloat32Array = []
		for segment: RibbonBuilder.Segment in track.segments:
			for i: int in range(segment.first, segment.last + 1):
				if inverses.size() > i:
					continue
				inverses.append(track.samples[i].affine_inverse())
				halves.append(segment.style.width / 2.0)
				for x: float in range(-ceili(halves[i]), ceili(halves[i]) + 1, 2):
					for y: float in [0.5, 2.2, 3.9]:
						var cell := Vector3i((track.samples[i] * Vector3(x, y, 0) / CELL).floor())
						var here := cells.get_or_add(cell, PackedInt32Array()) as PackedInt32Array
						here.append(i)
						cells[cell] = here
		var points := 0
		for node: Node in parent.get_children():
			var shape := node as GeometryInstance3D
			var material := shape.material_override as ShaderMaterial if shape else null
			if material == null or material.shader.resource_path not in DECOR_SHADERS or shape.get_meta(&"level", 0) > 0:
				continue
			var places: Array = [shape.transform]
			var mesh: Mesh = null
			if shape is MultiMeshInstance3D:
				if not shape.get_meta(&"rail", false):
					continue
				places = shape.get_meta(&"places")
				mesh = (shape as MultiMeshInstance3D).multimesh.mesh
			else:
				mesh = (shape as MeshInstance3D).mesh
			var outline := _outline(mesh)
			for place: Transform3D in places:
				var inside := ""
				for corner: Vector3 in outline:
					var at := place * corner
					points += 1
					for i: int in cells.get(Vector3i((at / CELL).floor()), PackedInt32Array()):
						var local := inverses[i] * at
						if absf(local.x) < halves[i] - 0.35 and local.y > HEADROOM.x and local.y < HEADROOM.y and absf(local.z) < RibbonBuilder.STEP:
							inside = "%s, %s" % [track.segments.filter(func(s: RibbonBuilder.Segment) -> bool: return s.first <= i and i <= s.last)[0].name, local.snappedf(0.1)]
							break
					if inside:
						break
				check(inside.is_empty(), "%s : modèle de %s dans la route, %s" % [TrackCatalog.NAMES[index], mesh.get_aabb().size.snappedf(0.1), inside])
		check(points > 1000, "%s : %d points vérifiés" % [TrackCatalog.NAMES[index], points])
		parent.free()


## Sommets du modèle, et points intermédiaires de ses longues arêtes.
func _outline(mesh: Mesh) -> PackedVector3Array:
	var faces := mesh.get_faces()
	var found: Dictionary[Vector3, bool] = {}
	for i: int in range(0, faces.size(), 3):
		for k: int in 3:
			var from := faces[i + k]
			var to := faces[i + (k + 1) % 3]
			var steps := maxi(ceili(from.distance_to(to) / 1.5), 1)
			for step: int in steps:
				found[from.lerp(to, float(step) / steps)] = true
	return PackedVector3Array(found.keys())


## Rien ne dépasse de la chaussée, d'un bout à l'autre de chaque circuit.
func test_nothing_covers_the_road() -> void:
	for index: int in circuits():
		var parent := Node3D.new()
		add_child(parent)
		var track := TrackCatalog.build(index, parent, false)
		await ticks(2)
		var space := parent.get_world_3d().direct_space_state
		var blocked := 0
		var places: Dictionary[String, bool] = {}
		for sample: Transform3D in track.samples:
			for side: float in [-6.0, 0.0, 6.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sample * Vector3(side, 1.2, 0), sample * Vector3(side, -0.5, 0), KartController.LAYER_TRACK))
				if hit and (sample.affine_inverse() * (hit.position as Vector3)).y > 0.12 and (hit.collider as TrackSurface).surface_name != "tremplin":
					blocked += 1
					places["(%.0f, %.1f, %.0f)" % [hit.position.x, hit.position.y, hit.position.z]] = true
		check(blocked == 0, "%s : %d points recouverts, %s" % [TrackCatalog.NAMES[index], blocked, places.keys()])
		parent.free()
		await ticks(1)


## Un kart de l'IA traverse la plongée et en ressort, sans réapparition.
func test_underwater_sections() -> void:
	for index: int in circuits():
		if TrackCatalog.IDS[index] not in DIVES:
			continue
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 1
		race.with_player = false
		race.random_seed = 1
		add_child(race)
		while race.manager.state != RaceManager.State.RACING:
			await ticks(1)
		var section: String = DIVES[TrackCatalog.IDS[index]]
		var from := race.builder.index_at(section, 0.0)
		race.viewed.tracker.jump_to(from)
		race.viewed.kart.teleport(race.builder.samples[from].translated_local(Vector3.UP * 0.1))
		var wet := 0
		var steps := 0
		while race.viewed.tracker.index < race.builder.index_at(section, 1.0) - 2 and steps < 120 * 15:
			await ticks(1)
			steps += 1
			wet += 1 if race.viewed.kart.in_water() else 0
		check(wet > 120, "%s : %.1f s sous l'eau" % [section, wet / 120.0])
		check(not race.viewed.kart.in_water() and race.viewed.respawns == 0, "%s : ressort de l'eau" % section)
		race.free()


## Tours en pilotage automatique, sans objets, un kart de chaque modèle : ni chute ni blocage, figures passées.
func test_every_kart_laps_the_circuit() -> void:
	for index: int in circuits():
		var label := TrackCatalog.NAMES[index]
		var id := TrackCatalog.IDS[index]
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = KartCatalog.NAMES.size()
		race.with_player = false
		race.laps = 2 if index < 2 else 1
		race.random_seed = 1
		add_child(race)
		for child: Node in race.get_children():
			if child is ItemBox or child is TrackHazard: # Les dangers ont leur propre test (test_hazards.gd).
				child.queue_free()
		race.manager.contacts.karts = [] as Array[KartController] # Chacun roule pour soi.
		for racer: Racer in race.manager.racers:
			racer.ai.lane = 0.0
		var seen := race.viewed
		var kart := seen.kart
		var inversions := 0
		var inverted := false
		var antigravity := 0
		var landings: Dictionary[String, float] = {}
		var steps := 0
		while race.manager.racers.any(func(r: Racer) -> bool: return not r.has_finished()) and steps < 120 * 95 * race.laps:
			var flying := kart.air_time
			await ticks(1)
			steps += 1
			if seen.tracker.lap > 0:
				continue
			antigravity += 1 if kart.gravity.antigravity else 0
			if kart.up().y < -0.8 and not inverted:
				inversions += 1
				check(kart.grounded, "tête en bas mais collé à la piste : %s" % seen.tracker.segment_name())
			inverted = kart.up().y < (0.0 if inverted else -0.8)
			if kart.grounded and flying > 0.4:
				landings[seen.tracker.segment_name()] = flying
		var times: Array[float] = []
		var texts: PackedStringArray = []
		for racer: Racer in race.manager.racers:
			check(racer.has_finished() and racer.respawns == 0, "%s, %s : tour propre (%d réapparitions, %s)" % [label, KartCatalog.NAMES[racer.model], racer.respawns, racer.tracker.segment_name()])
			times.append(racer.finish_time)
			texts.append("%s %.1f" % [KartCatalog.NAMES[racer.model], racer.finish_time])
		print("       %s, %d tours : %s ; %d passages tête en bas, %.1f s d'antigravité, sauts %s" % [label, race.laps, ", ".join(texts), inversions, antigravity / 120.0, landings])
		check(inversions == INVERSIONS[id], "%s : %d passages tête en bas" % [label, inversions])
		for section: String in LANDINGS.get(id, []):
			check(section in landings, "%s : retombée attendue dans « %s »" % [label, section])
		# Seul en piste, la vitesse domine ; en course, chocs et relances rééquilibrent (docs/ROADMAP.md).
		check(times.max() < times.min() * 1.07, "écart de %.1f %%" % (100.0 * (times.max() / times.min() - 1.0)))
		race.free()


func test_falling_off_puts_back_on_the_road() -> void:
	for index: int in circuits():
		if TrackCatalog.IDS[index] not in VOIDS:
			continue
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 1
		race.with_player = false
		race.random_seed = 1
		add_child(race)
		while race.manager.state != RaceManager.State.RACING:
			await ticks(1)
		await seconds(2.0)
		race.viewed.kart.teleport(race.viewed.kart.global_transform.translated_local(Vector3(26.0, 1.0, 0)))
		var steps := 0
		while race.viewed.respawns == 0 and steps < 120 * 6:
			await ticks(1)
			steps += 1
		check(race.viewed.respawns == 1, "%s : remis en piste après %.1f s" % [TrackCatalog.NAMES[index], steps / 120.0])
		await seconds(3.0)
		check(race.viewed.respawns == 1 and race.viewed.kart.grounded, "%s : et il y reste" % TrackCatalog.NAMES[index])
		race.free()
