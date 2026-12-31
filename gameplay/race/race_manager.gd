class_name RaceManager
extends Node
## Déroulement d'une course : grille, compte à rebours, tours, classement, réapparitions.

signal countdown_changed(number: int)
signal started
signal racer_finished(racer: Racer)

enum State { WAITING, COUNTDOWN, RACING, FINISHED }
enum StartGrade { NONE, GOOD, PERFECT, STALL }

const COUNTDOWN_TIME := 3.0
## Durée d'appui avant le départ. La référence demande d'accélérer quand le « 2 » est affiché ;
## les bornes exactes sont estimées.
const PERFECT_HOLD := Vector2(1.55, 2.0)
const STALL_TIME := 0.9
const GRID_SPACING := 5.0
const GRID_WIDTH := 3.2
const FALL_LIMIT := -25.0
const MAX_AIR_TIME := 4.0
## Au-delà de cette distance au tracé, le kart a quitté le circuit.
const OFF_TRACK := 32.0
## Tombé de cette hauteur et de cette distance au tracé, sans plus aucun sol dessous : Pico n'attend pas qu'il s'enfonce.
const LOST_DROP := 5.0
const LOST_SIDE := 10.0
const LOST_DEPTH := 60.0
const STUCK_TIME := 2.5
## Une IA qui roule sans avancer sur le tracé (tombée sous la boucle, par exemple) est replacée.
const IDLE_TIME := 6.0
## Contresens : cosinus entre le nez du kart et la route au-dessous duquel il compte, au-dessus duquel il cesse, et patience de Pico (s).
const WRONG_WAY := Vector2(-0.4, 0.1)
const WRONG_WAY_TIME := 1.0
## Score de classement d'un arrivé, dont on retire son temps : au-dessus de toute progression en course.
const FINISHED := 1e9

var builder: RibbonBuilder
var racers: Array[Racer] = []
## Participants conduits par un joueur, dans l'ordre des places.
var humans: Array[Racer] = []
var laps: int = 3
var skill := Difficulty.level(Difficulty.Level.NORMAL)
## Temps en l'air au-delà duquel un kart est perdu ; plus long aux petites cylindrées, où les sauts durent plus.
var air_limit: float = MAX_AIR_TIME
var state: State = State.WAITING
var time: float = 0.0
var contacts := KartContacts.new()

## Secouristes déjà venus, réutilisés ; un par kart à secourir au même moment.
var _picos: Array[Pico] = []
var _countdown: float = 0.0
## Participants du premier au dernier.
var _order: Array[Racer] = []
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	process_physics_priority = 10 # Après les karts et leurs contacts.
	add_child(contacts)
	_free_pico() # Prêt d'avance : rien à charger en pleine course.


## `racers` est ordonné de la première à la dernière place de la grille.
func prepare(race_racers: Array[Racer], random_seed: int = 1) -> void:
	_random.seed = random_seed
	racers = race_racers
	_order = racers.duplicate()
	humans.assign(racers.filter(func(racer: Racer) -> bool: return racer.is_player))
	humans.sort_custom(func(a: Racer, b: Racer) -> bool: return a.seat < b.seat)
	contacts.karts.clear()
	for i: int in racers.size():
		var racer := racers[i]
		contacts.karts.append(racer.kart)
		racer.tracker = RouteTracker.new(builder)
		racer.ai.kart = racer.kart
		racer.ai.tracker = racer.tracker
		racer.kart.teleported.connect(racer.forget_progress)
		racer.ai.skill = skill
		racer.ai.use_forks = true
		racer.ai.use_shortcuts = skill.uses_shortcuts
		racer.ai.lane = _random.randf_range(-3.5, 3.5)
		racer.rank = i + 1
		racer.kart.items.tracker = racer.tracker
		racer.kart.items.random.seed = random_seed * 100 + i
		racer.ai.random.seed = random_seed * 100 + i + 50
		if not racer.is_player:
			racer.start_hold = _random.randf_range(skill.start_delay.x, skill.start_delay.y) # Voir _step_countdown.
		_place_on_grid(racer, i)
		racer.kart.locked = true
	time = 0.0
	_countdown = COUNTDOWN_TIME + 1.0
	state = State.COUNTDOWN


func player() -> Racer:
	return humans[0] if not humans.is_empty() else null


## Vrai quand plus aucun joueur ne roule.
func everyone_home() -> bool:
	return humans.all(func(racer: Racer) -> bool: return racer.has_finished())


static func start_grade(hold: float) -> StartGrade:
	if hold <= 0.0:
		return StartGrade.NONE
	if hold > PERFECT_HOLD.y:
		return StartGrade.STALL
	return StartGrade.PERFECT if hold >= PERFECT_HOLD.x else StartGrade.GOOD


func _physics_process(delta: float) -> void:
	if state == State.COUNTDOWN:
		_step_countdown(delta)
	if state == State.RACING or state == State.FINISHED:
		time += delta
		for racer: Racer in racers:
			_step_racer(racer, delta)
		_update_ranks()


func _step_countdown(delta: float) -> void:
	var before := ceili(_countdown)
	_countdown -= delta
	if ceili(_countdown) != before and _countdown > 0.0 and _countdown <= COUNTDOWN_TIME:
		countdown_changed.emit(ceili(_countdown))
	for racer: Racer in racers:
		if racer.is_player:
			racer.start_hold = racer.start_hold + delta if racer.kart.held_throttle > 0.0 else 0.0
		elif _countdown < PERFECT_HOLD.y:
			racer.start_hold += delta # L'IA part d'un retard aléatoire.
	if _countdown > 0.0:
		return
	state = State.RACING
	countdown_changed.emit(0)
	for racer: Racer in racers:
		racer.kart.locked = false
		match start_grade(racer.start_hold):
			StartGrade.PERFECT:
				racer.kart.boost.trigger(preload("res://resources/boosts/start_perfect.tres"))
			StartGrade.GOOD:
				racer.kart.boost.trigger(preload("res://resources/boosts/start_good.tres"))
			StartGrade.STALL:
				racer.kart.stall(STALL_TIME)
	started.emit()


func _step_racer(racer: Racer, delta: float) -> void:
	var kart := racer.kart
	if racer.is_player:
		_watch_heading(racer, delta)
	if kart.carried:
		return
	racer.tracker.step(delta, kart.global_position)
	if kart.grounded and kart.surface() and not kart.surface().is_offroad() and racer.tracker.offset < LOST_SIDE:
		racer.tracker.mark_safe()
	if not racer.has_finished() and racer.tracker.lap >= laps:
		_finish(racer)
	if not racer.is_player:
		racer.ai.pace = _pace(racer)
	racer.stuck_time = racer.stuck_time + delta if absf(kart.forward_speed) < 1.5 and kart.command.throttle > 0.0 else 0.0
	racer.idle_time = 0.0 if kart.locked else racer.idle_time + delta # Retenu exprès, il n'est pas en panne.
	if racer.progress() > racer.furthest:
		racer.furthest = racer.progress()
		racer.idle_time = 0.0
	var stranded := kart.global_position.y < FALL_LIMIT \
			or (kart.air_time > air_limit and not kart.glide.active) \
			or racer.stuck_time > STUCK_TIME \
			or racer.tracker.offset > OFF_TRACK \
			or _is_lost(racer) \
			or (racer.idle_time > IDLE_TIME and not racer.is_player)
	if stranded:
		respawn(racer)


## Un joueur tourné vers l'arrière de la route voit venir Pico et son panneau ; il repart dès que le kart se remet dans le bon sens.
func _watch_heading(racer: Racer, delta: float) -> void:
	var kart := racer.kart
	var along := kart.forward().dot(-racer.tracker.nearest().basis.z.normalized()) # 1 : dans le bon sens.
	if along > WRONG_WAY.y or kart.carried or racer.has_finished():
		racer.wrong_way_time = 0.0
		if racer.guide:
			racer.guide.dismiss()
			racer.guide = null
	elif along < WRONG_WAY.x and kart.grounded:
		racer.wrong_way_time += delta
		if racer.wrong_way_time > WRONG_WAY_TIME and racer.guide == null:
			racer.guide = _free_pico()
			racer.guide.warn(kart)


func _is_lost(racer: Racer) -> bool:
	var kart := racer.kart
	if kart.grounded or kart.glide.active or racer.tracker.offset < LOST_SIDE:
		return false
	if kart.global_position.y > racer.tracker.lowest_near() - LOST_DROP:
		return false
	var below := PhysicsRayQueryParameters3D.create(kart.global_position, kart.global_position + Vector3.DOWN * LOST_DEPTH, KartController.LAYER_TRACK)
	return kart.get_world_3d().direct_space_state.intersect_ray(below).is_empty()


## Pico ramène le kart au milieu de la piste, un peu avant l'endroit où il l'a quittée, sans modifier ses tours.
func respawn(racer: Racer) -> void:
	if racer.kart.carried:
		return
	racer.respawns += 1
	racer.stuck_time = 0.0
	# S'il est déjà là avec son panneau, c'est lui qui s'en charge.
	var pico := racer.guide if racer.guide else _free_pico()
	racer.guide = null
	pico.rescue(racer.kart, racer.tracker.step_back())
	pico.delivered.connect(racer.forget_progress, CONNECT_ONE_SHOT)


func _free_pico() -> Pico:
	for pico: Pico in _picos:
		if pico.is_free():
			return pico
	var pico := Pico.new()
	_picos.append(pico)
	add_child(pico)
	SunShade.dress_late(pico)
	return pico


## Régulation légère : l'IA très en avance lève le pied, celle en retard donne tout ce que son niveau permet.
func _pace(racer: Racer) -> float:
	if humans.is_empty():
		return skill.pace.y
	# À plusieurs, l'IA se règle sur le milieu du groupe : ni trop dure pour l'un, ni trop molle pour l'autre.
	var reference := 0.0
	for human: Racer in humans:
		reference += float(human.progress()) / humans.size()
	var gap := racer.progress() - reference
	return clampf(remap(gap, -20.0, 100.0, skill.pace.y, skill.pace.x), skill.pace.x, skill.pace.y)


func _finish(racer: Racer) -> void:
	racer.finish_time = time
	racer.kart.items.retired = true
	racer_finished.emit(racer)
	if racer.is_player:
		# L'IA prend le relais pour le tour d'honneur.
		racer.kart.command_source = racer.ai
		if everyone_home():
			state = State.FINISHED


func _update_ranks() -> void:
	# D'un pas à l'autre, presque rien ne change : chacun ne remonte que devant ceux qu'il vient de dépasser.
	var scores: PackedFloat64Array = []
	for i: int in _order.size():
		var racer := _order[i]
		var score := FINISHED - racer.finish_time if racer.has_finished() else float(racer.progress())
		var place := i
		while place > 0 and scores[place - 1] < score:
			_order[place] = _order[place - 1]
			place -= 1
		_order[place] = racer
		scores.insert(place, score)
	for i: int in _order.size():
		var racer := _order[i]
		racer.rank = i + 1
		racer.kart.items.standing = float(i) / maxi(_order.size() - 1, 1)
		racer.kart.items.target_ahead = _order[i - 1].kart if i > 0 else null


## Deux files en quinconce derrière la ligne, le long de la route même si elle arrive en courbe.
func _place_on_grid(racer: Racer, place: int) -> void:
	var back := 6.0 + place * GRID_SPACING
	var last := builder.samples.size() - 1
	while builder.distances[-1] - builder.distances[last] < back:
		last -= 1
	var line := builder.samples[last].translated_local(Vector3(0, 0, back - builder.distances[-1] + builder.distances[last]))
	var side := GRID_WIDTH if place % 2 == 0 else -GRID_WIDTH
	racer.kart.teleport(line.translated_local(Vector3(side, 0.1, 0)))
	# Les karts partent de la fin du tracé : franchir la ligne ouvre le premier tour.
	racer.tracker.jump_to(_nearest_index(racer.kart.global_position))
	racer.tracker.lap = -1


func _nearest_index(position: Vector3) -> int:
	var best := 0
	for i: int in builder.samples.size():
		if position.distance_squared_to(builder.samples[i].origin) < position.distance_squared_to(builder.samples[best].origin):
			best = i
	return best
