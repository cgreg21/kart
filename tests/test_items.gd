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
	check(back[ItemCatalog.Kind.TURBINE] > 400 and back[ItemCatalog.Kind.TURBINE] == back.values().max(), "turbines en queue de course")
	for kind: ItemCatalog.Kind in [ItemCatalog.Kind.COMET, ItemCatalog.Kind.MAGNET, ItemCatalog.Kind.STORM, ItemCatalog.Kind.INK,
			ItemCatalog.Kind.GIANT, ItemCatalog.Kind.TORNADO, ItemCatalog.Kind.SWAP,
			ItemCatalog.Kind.SHARK, ItemCatalog.Kind.ANVIL, ItemCatalog.Kind.CHILI]:
		check(not front.has(kind), "%s jamais en tête" % ItemCatalog.NAMES[kind])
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


func test_double_box_fills_both_slots() -> void:
	add_floor()
	var kart := add_kart()
	kart.items.pick_up(2)
	await seconds(ItemController.ROULETTE_TIME + 0.1)
	check(kart.items.held.size() == 2 and kart.items.held[0] != kart.items.held[1], "deux objets différents : %s" % [kart.items.held])
	kart.items.held.resize(1)
	kart.items.pick_up(2)
	await seconds(ItemController.ROULETTE_TIME + 0.1)
	check(kart.items.held.size() == 2, "un seul emplacement libre, un seul objet")


func test_trio_guards_then_fires() -> void:
	add_floor()
	var kart := add_kart()
	var hits: Array[int] = [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	var ahead := _victim(Vector3(0, 0, -30))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.TRIO)
	check(kart.items.orbit == 3, "trois palets en orbite")
	kart.take_hit()
	check(kart.items.orbit == 2 and hits[0] == 0, "un palet encaisse le choc")
	controls(kart).use_item = true
	await ticks(3)
	controls(kart).use_item = false
	await seconds(1.0)
	check(kart.items.orbit == 1 and ahead[0] == 1, "un palet lancé")


func test_bomb_blasts_a_crowd() -> void:
	add_floor()
	var kart := add_kart()
	var near := _victim(Vector3(4, 0, 6))
	var far := _victim(Vector3(40, 0, 0))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.BOMB, true)
	kart.global_position.x = -40.0
	await seconds(ItemBomb.FUSE + 0.2)
	check(near[0] == 1 and far[0] == 0, "souffle local")
	check(get_tree().get_nodes_in_group("traps").is_empty(), "pétard consumé")


func test_comet_is_untouchable() -> void:
	add_floor()
	var kart := add_kart()
	var hits: Array[int] = [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	var near := _victim(Vector3(0, 0, -8))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.COMET)
	controls(kart).throttle = 1.0
	kart.take_hit()
	await seconds(1.5)
	check(hits[0] == 0 and near[0] == 1, "renverse sans être touchée")
	await seconds(ItemController.COMET.duration)
	kart.take_hit()
	check(hits[0] == 1, "l'effet prend fin")


func test_magnet_pulls_and_holds() -> void:
	add_floor()
	var kart := add_kart()
	var target := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -40)))
	kart.items.target_ahead = target
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.MAGNET)
	check(kart.boost.current == ItemController.MAGNET and target.items.pace() < 1.0, "l'un est tiré, l'autre retenu")
	await seconds(ItemController.MAGNET.duration + 0.3)
	check(kart.boost.current == null and target.items.pace() == 1.0, "tout revient à la normale")


func test_storm_strikes_only_ahead() -> void:
	add_floor()
	var kart := add_kart()
	var ahead := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -40)))
	var guarded := add_kart(Transform3D(Basis.IDENTITY, Vector3(20, 0, -40)))
	var behind := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, 40)))
	ahead.items.standing = 0.0
	guarded.items.standing = 0.1
	behind.items.standing = 1.0
	guarded.items._use(ItemCatalog.Kind.BUBBLE, false)
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.STORM)
	await seconds(ItemController.STORM_DELAY + 0.1)
	check(ahead.items.struck > 0.0 and ahead.items.pace() < 1.0, "foudroyé")
	check(guarded.items.struck <= 0.0 and guarded.items.shield <= 0.0, "la bulle encaisse la foudre")
	check(behind.items.struck <= 0.0 and kart.items.struck <= 0.0, "rien derrière")


func test_ghost_steals_and_passes_through() -> void:
	add_floor()
	var kart := add_kart()
	var hits: Array[int] = [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	var rich := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -20)))
	rich.items.give(ItemCatalog.Kind.TURBINE)
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.GHOST)
	check(kart.items.held == [ItemCatalog.Kind.TURBINE] and rich.items.held.is_empty(), "objet volé")
	kart.take_hit()
	check(hits[0] == 0, "intouchable")


func test_boomerang_hits_and_comes_back() -> void:
	add_floor()
	var kart := add_kart()
	var hits := _victim(Vector3(0, 0, -12))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.BOOMERANG)
	check(kart.items.flying == 1 and kart.items._free_slots() == 1, "son emplacement reste réservé")
	await seconds(3.0)
	check(hits[0] == 1, "renverse au passage")
	check(kart.items.held == [ItemCatalog.Kind.BOOMERANG] and kart.items.throws == 1 and kart.items.flying == 0, "revenu, un lancer restant")
	kart.items.held.clear()
	kart.items.throws = 1
	await _use(kart, ItemCatalog.Kind.BOOMERANG)
	await seconds(3.0)
	check(kart.items.held.is_empty() and kart.items.flying == 0, "usé après le second lancer")


func test_spring_jumps_over_and_crushes() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.SPRING)
	var top := 0.0
	for i: int in 60:
		await ticks(1)
		top = maxf(top, kart.global_position.y)
	check(top > 2.2 and top < 4.0, "hauteur du bond : %.1f m" % top)
	var below := _victim(kart.global_position.slide(Vector3.UP) + Vector3(1.5, 0, 0))
	await seconds(1.0)
	check(below[0] == 1, "écrase en retombant")
	check(kart.grounded and kart.items.spring == 0.0, "reposé")


func test_ink_blinds_only_ahead() -> void:
	add_floor()
	var kart := add_kart()
	var ahead := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -40)))
	var guarded := add_kart(Transform3D(Basis.IDENTITY, Vector3(20, 0, -40)))
	var behind := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, 40)))
	ahead.items.standing = 0.0
	guarded.items.standing = 0.1
	behind.items.standing = 1.0
	guarded.items._use(ItemCatalog.Kind.BUBBLE, false)
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.INK)
	await seconds(ItemController.INK_DELAY + 0.1)
	check(ahead.items.inked > 0.0, "arrosé")
	check(guarded.items.inked <= 0.0 and guarded.items.shield <= 0.0, "la bulle encaisse l'encre")
	check(behind.items.inked <= 0.0 and kart.items.inked <= 0.0, "rien derrière")


func test_mimic_bites_and_eats_an_item() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.MIMIC)
	var victim := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4.2)))
	victim.items.give(ItemCatalog.Kind.TURBINE)
	victim.items.give(ItemCatalog.Kind.PUCK)
	var hits: Array[int] = [0]
	victim.spun_out.connect(func() -> void: hits[0] += 1)
	await seconds(ItemMimic.ARM_TIME + 0.1)
	check(hits[0] == 1 and victim.items.held == [ItemCatalog.Kind.PUCK], "renversé, un objet croqué : %s" % [victim.items.held])
	check(get_tree().get_nodes_in_group("traps").is_empty(), "caisse consommée")


func test_giant_flattens_and_resists() -> void:
	add_floor()
	var kart := add_kart()
	var hits: Array[int] = [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	var small := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -10)))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.GIANT)
	controls(kart).throttle = 1.0
	kart.take_hit()
	await seconds(1.2)
	check(is_equal_approx(kart.items.bulk(), ItemController.GIANT_SIZE), "taille atteinte : %.2f" % kart.items.bulk())
	check(hits[0] == 0 and small.items.flat > 0.0, "aplatit sans être renversé")
	kart.items.gather_cloud()
	await seconds(ItemController.STORM_DELAY + 0.1)
	check(kart.items.giant == 0.0 and kart.items.struck == 0.0, "la foudre lui rend sa taille, sans plus")


func test_tornado_tosses_those_ahead() -> void:
	add_floor()
	var kart := add_kart()
	var hits := _victim(Vector3(1, 0, -25))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.TORNADO)
	await seconds(1.5)
	check(hits[0] == 1, "rattrapé")
	await seconds(ItemTornado.LIFETIME)
	check(get_tree().get_nodes_in_group("items").is_empty(), "elle se dissipe")


func test_ice_is_slippery_but_does_not_stop() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	await _use(kart, ItemCatalog.Kind.ICE)
	await seconds(1.0)
	check(kart.items.grip() == 1.0, "son auteur ne glisse pas")
	var follower := add_kart(Transform3D(Basis.IDENTITY, kart.global_position + Vector3(0, 0, 12)))
	var hits: Array[int] = [0]
	follower.spun_out.connect(func() -> void: hits[0] += 1)
	await seconds(0.3)
	check(follower.items.grip() < 0.3 and hits[0] == 0, "il patine, sans tête-à-queue : %.2f" % follower.items.grip())
	await seconds(ItemIce.LIFETIME + 3.0)
	check(get_tree().get_nodes_in_group("items").is_empty(), "la glace fond")


func test_swap_trades_places_and_progress() -> void:
	add_floor()
	var kart := add_kart()
	var other := add_kart(Transform3D(Basis.IDENTITY, Vector3(5, 0, -40)))
	kart.items.target_ahead = other
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.SWAP)
	check(kart.items.held == [ItemCatalog.Kind.SWAP], "sans tracé, il reste en main")
	var builder := RibbonBuilder.new(Vector3.ZERO)
	for each: KartController in [kart, other]:
		each.items.tracker = RouteTracker.new(builder)
	kart.items.tracker.index = 10
	other.items.tracker.index = 40
	other.items.tracker.lap = 1
	controls(kart).use_item = true
	await ticks(3)
	controls(kart).use_item = false
	await seconds(ItemController.SWAP_DELAY + 0.1)
	check_near(kart.global_position.z, -40.0, 0.5, "place prise")
	check_near(other.global_position.z, 0.0, 0.5, "place rendue")
	check(kart.items.tracker.index == 40 and kart.items.tracker.lap == 1 and other.items.tracker.index == 10 and other.items.tracker.lap == 0, "progression et tours échangés")
	other.items.retired = true
	check(not kart.items.can_swap(), "pas avec un kart arrivé")


## Le Requin franchit la fourche et les virages tout seul, renverse ceux qu'il croise et rend un kart qui roule.
func test_shark_swims_along_the_track() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.with_player = false
	race.kart_count = 2
	race.random_seed = 1
	add_child(race)
	await seconds(4.1)
	var rider := race.manager.racers[0]
	var other := race.manager.racers[1]
	for racer: Racer in [rider, other]:
		var at := 40 if racer == rider else 48
		racer.kart.teleport(race.builder.samples[at].translated_local(Vector3(0, 0.1, 0)))
		racer.tracker.jump_to(at)
		racer.kart.items.held.clear()
	other.kart.locked = true
	var hits: Array[int] = [0, 0]
	rider.kart.spun_out.connect(func() -> void: hits[0] += 1)
	other.kart.spun_out.connect(func() -> void: hits[1] += 1)
	await ticks(5)
	rider.kart.items._use(ItemCatalog.Kind.SHARK, false)
	await seconds(1.0)
	rider.kart.take_hit()
	check(hits[0] == 0 and hits[1] == 1, "invulnérable, et renverse : %s" % [hits])
	var visuals := rider.kart.find_children("*", "KartVisuals", true, false)[0] as KartVisuals
	check(visuals._wheels.all(func(wheel: Node3D) -> bool: return not wheel.visible) and visuals._driver.position.y > 0.1, "kart avalé, pilote sur son dos")
	await seconds(ItemController.SHARK_TIME + 2.0)
	check(rider.kart.items.shark == 0.0 and rider.kart.items.guide == null, "kart rendu")
	check(visuals._wheels.all(func(wheel: Node3D) -> bool: return wheel.visible) and visuals._driver.position.is_zero_approx(), "et bien visible, pilote au volant")
	check(rider.tracker.index > 160 and rider.respawns == 0, "bien avancé, sans chute : %d" % rider.tracker.index)
	rider.kart.items._use(ItemCatalog.Kind.SHARK, false)
	rider.kart.teleport(race.builder.samples[40])
	check(rider.kart.items.shark == 0.0, "déplacé, il quitte le Requin")


func test_anvil_falls_on_the_leader() -> void:
	add_floor()
	var kart := add_kart()
	check(kart.items.leader() == null, "seul en piste, personne à viser")
	var first := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -30)))
	var second := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -15)))
	first.items.standing = 0.0
	second.items.standing = 0.5
	kart.items.standing = 1.0
	var hits: Array[int] = [0, 0]
	first.spun_out.connect(func() -> void: hits[0] += 1)
	second.spun_out.connect(func() -> void: hits[1] += 1)
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.ANVIL)
	await seconds(ItemAnvil.HOVER_TIME)
	check(hits == [0, 0], "elle prévient avant de tomber")
	await seconds(ItemAnvil.FALL_TIME + 0.1)
	check(hits == [1, 0] and first.items.flat > 0.0, "le premier, et lui seul : %s" % [hits])
	await seconds(ItemAnvil.REST_TIME + 0.1)
	check(get_tree().get_nodes_in_group("items").is_empty(), "elle disparaît")


func test_dizzy_mixes_up_left_and_right() -> void:
	add_floor()
	var kart := add_kart()
	var near := add_kart(Transform3D(Basis.IDENTITY, Vector3(6, 0, -8)))
	var guarded := add_kart(Transform3D(Basis.IDENTITY, Vector3(-6, 0, -8)))
	var far := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -ItemController.DIZZY_RANGE - 5.0)))
	guarded.items._use(ItemCatalog.Kind.BUBBLE, false)
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.DIZZY)
	check(near.items.dizzy > 0.0 and far.items.dizzy == 0.0 and kart.items.dizzy == 0.0, "les voisins seulement")
	check(guarded.items.dizzy == 0.0 and guarded.items.shield <= 0.0, "la bulle encaisse")
	var input := PlayerInput.new()
	near.add_child(input)
	near.command_source = input
	Input.action_press("steer_right")
	await seconds(0.3)
	check(near.command.steer < -0.5, "à droite toute, il part à gauche : %.2f" % near.command.steer)
	await seconds(ItemController.DIZZY_TIME)
	check(near.command.steer > 0.5, "puis tout rentre dans l'ordre")
	Input.action_release("steer_right")


func test_chili_leaves_a_burning_trail() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	await _use(kart, ItemCatalog.Kind.CHILI)
	await seconds(1.0)
	check(kart.forward_speed > kart.stats.max_speed * 1.1, "il file : %.1f" % kart.forward_speed)
	var follower := add_kart(Transform3D(Basis.IDENTITY, kart.global_position + Vector3(0, 0, 12)))
	var hits: Array[int] = [0, 0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	follower.spun_out.connect(func() -> void: hits[1] += 1)
	controls(follower).throttle = 1.0
	await seconds(1.0)
	check(hits == [0, 1], "seul le suiveur se brûle, une fois : %s" % [hits])
	await seconds(ItemController.PEPPER.duration + ItemFire.LIFETIME)
	check(get_tree().get_nodes_in_group("items").is_empty(), "le feu s'éteint")
	var walker := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, -20)))
	walker.spun_out.connect(func() -> void: hits[1] += 1)
	controls(walker).throttle = 1.0
	await seconds(1.0)
	check(hits[1] == 1, "la route encore chaude ne brûle personne")


func test_snowball_grows_and_rolls_backwards() -> void:
	add_floor()
	var kart := add_kart()
	var ahead := _victim(Vector3(0, 0, -12))
	var behind := _victim(Vector3(0, 0, 25))
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.SNOWBALL)
	var snowball := get_tree().get_first_node_in_group("items") as ItemSnowball
	var small := snowball.radius()
	await seconds(2.0)
	check(snowball.radius() > small * 1.8, "elle grossit : %.2f puis %.2f" % [small, snowball.radius()])
	check(behind[0] == 1 and ahead[0] == 0, "renverse derrière, rien devant")
	await seconds(ItemSnowball.LIFETIME)
	check(get_tree().get_nodes_in_group("items").is_empty(), "elle éclate")


func test_hourglass_slows_all_but_its_owner() -> void:
	add_floor()
	var kart := add_kart()
	var near := add_kart(Transform3D(Basis.IDENTITY, Vector3(5, 0, 6)))
	var ghost := add_kart(Transform3D(Basis.IDENTITY, Vector3(-5, 0, 6)))
	var far := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0, 30)))
	ghost.items.ghost = 5.0
	await ticks(5)
	await _use(kart, ItemCatalog.Kind.HOURGLASS)
	await seconds(1.0)
	check(near.items.pace() < 0.5, "ralenti : %.2f" % near.items.pace())
	check(kart.items.pace() == 1.0 and ghost.items.pace() == 1.0 and far.items.pace() == 1.0, "ni l'auteur, ni un Fantôme, ni qui est loin")
	await seconds(ItemHourglass.LIFETIME)
	check(near.items.pace() == 1.0 and get_tree().get_nodes_in_group("items").is_empty(), "le temps reprend")
