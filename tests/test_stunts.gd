extends TestCase
## Sauts, boucles, vrilles et parois : un tour complet de chaque circuit sans perdre la route.

const LEAP_LANDINGS: Array[String] = ["Retombée", "Crête"]
## Boucles et vrilles : passages tête en bas par tour.
const INVERSIONS: Array[int] = [2, 3]


func test_one_lap_of_each_circuit() -> void:
	for index: int in TrackCatalog.BUILDERS.size():
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 1
		race.with_player = false
		race.laps = 1
		race.random_seed = 1
		add_child(race)
		var racer := race.viewed
		var kart := racer.kart
		var inversions := 0
		var inverted := false
		var antigravity := 0
		var flight := 0.0
		var landing := ""
		var steps := 0
		while not racer.has_finished() and steps < 120 * 130:
			var was_flying := kart.air_time
			await ticks(1)
			steps += 1
			antigravity += 1 if kart.gravity.antigravity else 0
			if kart.up().y < -0.8 and not inverted:
				inversions += 1
				check(kart.grounded, "tête en bas mais collé à la piste : %s" % racer.tracker.segment_name())
			inverted = kart.up().y < (0.0 if inverted else -0.8)
			if kart.grounded and was_flying > 0.4 and racer.tracker.segment_name() == LEAP_LANDINGS[index]:
				flight = maxf(flight, was_flying)
				landing = racer.tracker.segment_name()
		var label := TrackCatalog.NAMES[index]
		print("       %s : tour en %.1f s, %d passages tête en bas, %.1f s d'antigravité, saut de %.2f s" % [
			label, racer.finish_time, inversions, antigravity / 120.0, flight])
		check(racer.has_finished() and racer.respawns == 0, "%s : tour sans réapparition (%d)" % [label, racer.respawns])
		check(inversions == INVERSIONS[index], "%s : %d passages tête en bas" % [label, inversions])
		check(landing == LEAP_LANDINGS[index], "%s : le tremplin fait décoller et la route est rattrapée" % label)
		race.free()


func test_leap_allows_a_trick() -> void:
	var track := RibbonBuilder.new(Vector3.ZERO)
	var road := RibbonBuilder.Style.new()
	var ramp := RibbonBuilder.Style.new()
	ramp.trick = true
	track.straight("Élan", road, 100.0)
	track.leap("Tremplin", ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", road, 120.0)
	check_near(track.at("Retombée", 0.0).origin.y, 0.0, 0.01, "la route reprend au niveau de départ")
	check_near(track.at("Retombée", 0.0).origin.z, -144.0, 0.01, "après le vide")
	var parent := Node3D.new()
	add_child(parent)
	track.build(parent)
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -20.0)))
	var done := [0]
	kart.trick_performed.connect(func() -> void: done[0] += 1)
	controls(kart).throttle = 1.0
	kart.velocity = Vector3.FORWARD * kart.stats.max_speed
	while kart.global_position.z > -129.0:
		await ticks(1)
	controls(kart).drift = true
	await seconds(0.3)
	controls(kart).drift = false
	await seconds(1.5)
	check(done[0] == 1, "figure réussie au bord du tremplin")
	check(kart.global_position.y < 1.0 and kart.global_position.z < -144.0, "retombe sur la route")
