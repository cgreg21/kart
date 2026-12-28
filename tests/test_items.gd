extends TestCase
## Objets : tirage, utilisation, projectiles, piège, bouclier et onde.


func _use(kart: KartController, kind: ItemCatalog.Kind, backwards: bool = false) -> void:
	kart.items.give(kind)
	controls(kart).look_back = backwards
	controls(kart).use_item = true
	await ticks(3)
	controls(kart).use_item = false
	controls(kart).look_back = false


## Kart immobile à l'emplacement donné ; retourne un compteur de tête-à-queue.
func _victim(at: Vector3) -> Array[int]:
	var kart := add_kart(Transform3D(Basis.IDENTITY, at))
	var hits: Array[int] = [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	return hits


func test_draw_depends_on_standing() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var front := {}
	var back := {}
	for i: int in 2000:
		var a := ItemCatalog.draw(random, 0.0)
		var b := ItemCatalog.draw(random, 1.0)
		front[a] = front.get(a, 0) + 1
		back[b] = back.get(b, 0) + 1
	check(not front.has(ItemCatalog.Kind.TURBINE) and not front.has(ItemCatalog.Kind.HORNET), "pas de rattrapage en tête")
	check(back[ItemCatalog.Kind.TURBINE] > 600, "turbines en queue de course")
	check(back.size() == ItemCatalog.Kind.size(), "tous les objets sont tirables")


func test_two_slots_and_roulette() -> void:
	add_floor()
	var kart := add_kart()
	for i: int in 3:
		kart.items.pick_up()
		await seconds(ItemController.ROULETTE_TIME + 0.1)
	check(kart.items.held.size() == 2, "deux emplacements : %d" % kart.items.held.size())


func test_item_box_gives_then_returns() -> void:
	add_floor()
	var box := ItemBox.new()
	box.position = Vector3(0, 0, -10)
	add_child(box)
	var kart: KartController = await add_fast_kart()
	await seconds(0.6)
	check(kart.items.roulette > 0.0 and not box.visible, "boîte ramassée")
	await seconds(ItemBox.RESPAWN_TIME)
	check(box.visible, "boîte revenue")


func test_puck_hits_ahead_and_behind() -> void:
	add_floor()
	var kart := add_kart()
	var ahead := _victim(Vector3(0, 0, -30))
	var behind := _victim(Vector3(0, 0, 30))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.PUCK)
	await seconds(1.0)
	check(ahead[0] == 1 and behind[0] == 0, "tir vers l'avant")
	await _use(kart, ItemCatalog.Kind.PUCK, true)
	await seconds(1.0)
	check(behind[0] == 1, "tir vers l'arrière")


func test_puck_bounces_on_walls() -> void:
	add_floor()
	add_wall(Vector3(0, 2, -20))
	var kart := add_kart()
	var behind := _victim(Vector3(0, 0, 25))
	kart.global_position.x = 0.0
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.PUCK)
	kart.global_position.x = 30.0 # S'écarte de la trajectoire de retour.
	await seconds(1.8)
	check(behind[0] == 1, "touché après rebond")


func test_jelly_trap_and_bubble() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.JELLY)
	check(get_tree().get_nodes_in_group("traps").size() == 1, "piège posé")
	var victim := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, 20)))
	var hits: Array[int] = [0]
	victim.spun_out.connect(func() -> void: hits[0] += 1)
	await _use(victim, ItemCatalog.Kind.BUBBLE)
	check(victim.items.shield > 0.0, "bulle active")
	kart.global_position.x = 30.0
	controls(victim).throttle = 1.0
	await seconds(2.0)
	check(hits[0] == 0 and victim.items.shield <= 0.0, "la bulle encaisse et disparaît")
	check(get_tree().get_nodes_in_group("traps").is_empty(), "piège consommé")
	victim.take_hit()
	victim.take_hit()
	check(hits[0] == 1, "répit après un choc")


func test_wave_hits_neighbours_only() -> void:
	add_floor()
	var kart := add_kart()
	var own: Array[int] = [0]
	kart.spun_out.connect(func() -> void: own[0] += 1)
	var near := _victim(Vector3(5, 0, 0))
	var far := _victim(Vector3(40, 0, 0))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.WAVE)
	check(near[0] == 1 and far[0] == 0 and own[0] == 0, "onde locale")


func test_hornet_follows_the_track() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.with_player = false
	race.kart_count = 2
	race.random_seed = 1
	add_child(race)
	await seconds(4.1)
	var leader := race.manager.racers[0]
	var chaser := race.manager.racers[1]
	# Cible loin devant, après le premier virage : un tir droit la manquerait.
	leader.kart.teleport(race.builder.samples[215])
	leader.tracker.jump_to(215)
	leader.kart.locked = true
	leader.tracker.lap = 0
	await ticks(5)
	var hits: Array[int] = [0]
	leader.kart.spun_out.connect(func() -> void: hits[0] += 1)
	leader.kart.items.held.clear()
	chaser.kart.items._use(ItemCatalog.Kind.HORNET, false)
	await seconds(8.0)
	check(hits[0] == 1, "frelon arrivé à destination")
