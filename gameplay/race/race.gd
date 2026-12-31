class_name Race
extends Node3D
## Course : le joueur part dernier face à onze IA, enchaîne un Grand Prix ou roule seul contre la montre.
## De deux à quatre joueurs peuvent se partager l'écran.

const COLORS: Array[Color] = [Color(0.9, 0.16, 0.14), Color(0.15, 0.45, 0.9), Color(0.98, 0.78, 0.12), Color(0.2, 0.7, 0.3),
	Color(0.62, 0.28, 0.85), Color(1.0, 0.5, 0.1), Color(0.95, 0.45, 0.7), Color(0.15, 0.75, 0.75),
	Color(0.55, 0.35, 0.2), Color(0.85, 0.87, 0.9), Color(0.25, 0.27, 0.32), Color(0.65, 0.85, 0.2)]
const NAMES: Array[String] = ["Joueur", "Azur", "Citron", "Menthe", "Prune", "Mandarine", "Rose", "Lagon", "Noisette", "Givre", "Ombre", "Pomme"]

const RESULTS_PATH := "user://results.jsonl"

@export var kart_count: int = 12
@export var laps: int = 3
## Sans joueur, toutes les places sont tenues par l'IA (tests).
@export var with_player: bool = true
## 0 : tirages différents à chaque course.
@export var random_seed: int = 0
@export var time_trial: bool = false
@export var grand_prix: bool = false
## Indice dans TrackCatalog ; imposé par la coupe du Grand Prix.
@export var track: int = 0
## Vide : un fichier par circuit.
@export var ghost_path: String = ""

## Circuit choisi dans le menu ; survit au rechargement de la scène.
static var chosen_track: int = -1
## Cylindrée, choisie dans le menu. Sans menu, 150cc : les réglages de base.
static var chosen_engine: EngineClass.Level = EngineClass.Level.CC150
## Niveau des adversaires.
static var chosen_difficulty: Difficulty.Level = Difficulty.Level.NORMAL
## Kart du joueur, indice dans KartCatalog.
static var chosen_kart: int = 0
## Multijoueur local : un Seat par joueur ; vide à un joueur. Survit au rechargement de la scène.
static var party: Array[Seat] = []

## Places de cette course, à modifier avant l'ajout à la scène.
var seats: Array[Seat] = party.duplicate()

var builder: RibbonBuilder
var manager := RaceManager.new()
var camera_rig: RacingCameraRig
## Commandes de chaque joueur.
var inputs: Array[PlayerInput] = []
## Null à un joueur.
var split: SplitScreen
## Participant suivi par la caméra et le HUD : le premier joueur, sinon le dernier de la grille.
var viewed: Racer
## Null hors contre-la-montre.
var trial: TimeTrial
## Null hors Grand Prix.
var cup: GrandPrix

## Dernière manche du Grand Prix terminée : le classement final est affiché.
var gp_over: bool = false

## Nombre de fois où le joueur a été touché.
var _hits: int = 0


func _ready() -> void:
	if grand_prix:
		if GrandPrix.current == null:
			GrandPrix.current = GrandPrix.new()
		cup = GrandPrix.current
		track = cup.track()
	elif chosen_track >= 0:
		track = chosen_track
	if ghost_path.is_empty():
		ghost_path = TrackCatalog.ghost_path(track, chosen_engine)
	builder = TrackCatalog.build(track, self, not time_trial)
	if SunShade.apply(TrackCatalog.IDS[track], self, builder):
		($Daylight as Daylight).tighten_shadows()
	manager.builder = builder
	manager.laps = laps
	manager.air_limit /= EngineClass.RATIOS[chosen_engine]
	manager.skill = Difficulty.level(chosen_difficulty)
	add_child(manager)
	manager.prepare(_create_racers(), random_seed if random_seed != 0 else randi_range(1, 1000000))
	SunShade.dress(self)
	viewed = manager.player() if with_player else manager.racers[-1]
	if is_split():
		_share_screen()
	else:
		viewed.kart.audio.close_up = true
		camera_rig = RacingCameraRig.new()
		camera_rig.kart = viewed.kart
		camera_rig.settings = preload("res://resources/camera/default.tres")
		camera_rig.underwater = preload("res://resources/camera/underwater.tres")
		add_child(camera_rig)
	if time_trial:
		trial = TimeTrial.new()
		trial.race = self
		add_child(trial)
	manager.racer_finished.connect(func(racer: Racer) -> void: (racer.kart.get_node("Visuals") as KartVisuals).celebrate(racer.rank <= ceili(manager.racers.size() / 2.0)))
	if with_player and not is_split():
		viewed.kart.spun_out.connect(func() -> void: _hits += 1)
		manager.racer_finished.connect(func(racer: Racer) -> void:
			if racer.is_player:
				_save_result())


func is_split() -> bool:
	return with_player and seats.size() > 1


func _share_screen() -> void:
	for human: Racer in manager.humans:
		human.kart.audio.listeners = seats.size()
		human.kart.audio.close_up = true
	split = SplitScreen.new(manager.humans)
	add_child(split)
	camera_rig = split.rigs[0]


## Quitter une course entamée enregistre aussi où l'on en était.
func _exit_tree() -> void:
	SunShade.clear()
	if with_player and not is_split() and manager.state == RaceManager.State.RACING and manager.time > 10.0:
		_save_result()


## Une ligne JSON par course, pour régler la difficulté. Jamais écrit pendant les tests.
func _save_result() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file := FileAccess.open(RESULTS_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(RESULTS_PATH) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify({"mode": "contre-la-montre" if time_trial else "grand prix" if grand_prix else "course",
		"engine": EngineClass.NAMES[chosen_engine], "difficulty": Difficulty.NAMES[chosen_difficulty], "track": TrackCatalog.IDS[track], "kart": KartCatalog.NAMES[viewed.model], "date": Time.get_datetime_string_from_system(), "finished": viewed.has_finished(),
		"rank": viewed.rank, "lap": viewed.tracker.lap + 1, "time": snappedf(manager.time, 0.01),
		"best_time": snappedf(manager.racers.map(func(r: Racer) -> float: return r.finish_time if r.has_finished() else INF).min(), 0.01) if viewed.has_finished() else null,
		"hits": _hits, "respawns": viewed.respawns, "fps": Engine.get_frames_per_second()}))


func _unhandled_input(event: InputEvent) -> void:
	if time_trial and event.is_action_pressed("debug_reset"):
		get_tree().reload_current_scene() # Contre la montre, on recommence plutôt que de se replacer.
	elif event.is_action_pressed("debug_reset") and manager.state == RaceManager.State.RACING:
		for i: int in manager.humans.size():
			if inputs[i].owns(event) and not manager.humans[i].has_finished():
				manager.respawn(manager.humans[i])
	elif event.is_action_pressed("ui_accept") and _can_restart():
		if not grand_prix or close_round():
			get_tree().reload_current_scene()


## Attribue les points de la manche. Vrai s'il faut recharger la scène (manche suivante ou nouveau Grand Prix).
func close_round() -> bool:
	if gp_over:
		GrandPrix.current = null
		return true
	# Les karts encore en piste sont classés à leur place du moment.
	var order := manager.racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank < b.rank)
	var names: Array[String] = []
	for racer: Racer in order:
		names.append(racer.name)
	cup.finish_round(names)
	gp_over = cup.is_over()
	return not gp_over


## Espace et A servent aussi à conduire : on laisse le temps de les relâcher.
func _can_restart() -> bool:
	return manager.state == RaceManager.State.FINISHED and manager.humans.all(
			func(human: Racer) -> bool: return manager.time - human.finish_time > 2.5)


## Les joueurs partent derrière l'IA, sauf en cours de Grand Prix.
func _create_racers() -> Array[Racer]:
	var humans: Array[Racer] = []
	var racers: Array[Racer] = []
	var players := maxi(seats.size(), 1) if with_player else 0
	var rivals := _rival_models(players)
	for i: int in maxi(kart_count, players):
		var racer := Racer.new()
		racer.is_player = i < players
		racer.seat = i
		racer.name = "Joueur %d" % (i + 1) if racer.is_player and players > 1 else NAMES[i % NAMES.size()]
		racer.kart = (preload("res://gameplay/kart/kart.tscn") as PackedScene).instantiate() as KartController
		var visuals := racer.kart.get_node("Visuals") as KartVisuals
		racer.model = rivals[posmod(i - players, rivals.size())]
		if racer.is_player:
			racer.model = seats[i].model if players > 1 else chosen_kart
		racer.kart.stats = EngineClass.tune(KartCatalog.stats(racer.model), chosen_engine)
		visuals.model = racer.model
		racer.color = COLORS[i % COLORS.size()]
		if racer.is_player and players == 1: # À plusieurs, la couleur sert à se reconnaître.
			racer.color = KartCatalog.livery(racer.model, racer.color)
		visuals.body_color = racer.color
		visuals.suit_color = COLORS[(i + 4) % COLORS.size()]
		racer.ai = AIController.new()
		racer.kart.add_child(racer.ai)
		racer.kart.command_source = _input_for(i) if racer.is_player else racer.ai
		add_child(racer.kart)
		if racer.is_player:
			humans.append(racer)
		else:
			racers.append(racer)
	racers.append_array(humans)
	if grand_prix and not cup.grid.is_empty():
		var grid := cup.grid
		racers.sort_custom(func(a: Racer, b: Racer) -> bool: return grid.find(a.name) < grid.find(b.name))
	return racers


## Karts des adversaires, dans l'ordre : ceux que personne n'a choisis, à partir de celui qui suit le kart du premier joueur.
## Sans hasard : chacun garde le sien d'une manche à l'autre du Grand Prix.
func _rival_models(players: int) -> Array[int]:
	var taken: Array[int] = []
	for i: int in players:
		taken.append(seats[i].model if players > 1 else chosen_kart)
	var first := taken[0] + 1 if players > 0 else 0
	var result: Array[int] = []
	for i: int in KartCatalog.NAMES.size():
		var model := (first + i) % KartCatalog.NAMES.size()
		if model not in taken:
			result.append(model)
	return result


func _input_for(player: int) -> PlayerInput:
	var input := PlayerInput.new()
	if seats.size() > 1:
		input.device = seats[player].device
	inputs.append(input)
	add_child(input)
	return input
