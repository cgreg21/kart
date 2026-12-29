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
const STUCK_TIME := 2.5
## Une IA qui roule sans avancer sur le tracé (tombée sous la boucle, par exemple) est replacée.
const IDLE_TIME := 6.0

var builder: RibbonBuilder
var racers: Array[Racer] = []
## Participants conduits par un joueur, dans l'ordre des places.
var humans: Array[Racer] = []
var laps: int = 3
var skill := Difficulty.level(Difficulty.Level.NORMAL)
var state: State = State.WAITING
var time: float = 0.0
var contacts := KartContacts.new()

var _countdown: float = 0.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	process_physics_priority = 10 # Après les karts et leurs contacts.
	add_child(contacts)


## `racers` est ordonné de la première à la dernière place de la grille.
func prepare(race_racers: Array[Racer], random_seed: int = 1) -> void:
	_random.seed = random_seed
	racers = race_racers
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
	racer.tracker.step(delta, kart.global_position)
	if not racer.has_finished() and racer.tracker.lap >= laps:
		_finish(racer)
	if not racer.is_player:
		racer.ai.pace = _pace(racer)
	racer.stuck_time = racer.stuck_time + delta if absf(kart.forward_speed) < 1.5 and kart.command.throttle > 0.0 else 0.0
	racer.idle_time += delta
	if racer.progress() > racer.furthest:
		racer.furthest = racer.progress()
		racer.idle_time = 0.0
	var stranded := kart.global_position.y < FALL_LIMIT \
			or (kart.air_time > MAX_AIR_TIME and not kart.glide.active) \
			or racer.stuck_time > STUCK_TIME \
			or racer.tracker.offset > OFF_TRACK \
			or (racer.idle_time > IDLE_TIME and not racer.is_player)
	if stranded:
		respawn(racer)


## Replace le kart au milieu de la piste, au dernier point atteint, sans modifier ses tours.
func respawn(racer: Racer) -> void:
	racer.respawns += 1
	racer.stuck_time = 0.0
	racer.kart.teleport(racer.tracker.place().translated_local(Vector3.UP * 0.1))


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
	racer_finished.emit(racer)
	if racer.is_player:
		# L'IA prend le relais pour le tour d'honneur.
		racer.kart.command_source = racer.ai
		if everyone_home():
			state = State.FINISHED


func _update_ranks() -> void:
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.has_finished() or b.has_finished():
			return a.has_finished() and (not b.has_finished() or a.finish_time < b.finish_time)
		return a.progress() > b.progress())
	for i: int in order.size():
		var racer := order[i] as Racer
		racer.rank = i + 1
		racer.kart.items.standing = float(i) / maxi(order.size() - 1, 1)
		racer.kart.items.target_ahead = (order[i - 1] as Racer).kart if i > 0 else null


## Deux files en quinconce derrière la ligne.
func _place_on_grid(racer: Racer, place: int) -> void:
	var line := builder.samples[0]
	var side := GRID_WIDTH if place % 2 == 0 else -GRID_WIDTH
	racer.kart.teleport(line.translated_local(Vector3(side, 0.1, 6.0 + place * GRID_SPACING)))
	# Les karts partent de la fin du tracé : franchir la ligne ouvre le premier tour.
	racer.tracker.jump_to(_nearest_index(racer.kart.global_position))
	racer.tracker.lap = -1


func _nearest_index(position: Vector3) -> int:
	var best := 0
	for i: int in builder.samples.size():
		if position.distance_squared_to(builder.samples[i].origin) < position.distance_squared_to(builder.samples[best].origin):
			best = i
	return best
