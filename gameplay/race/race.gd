class_name Race
extends Node3D
## Course : le joueur part dernier face à onze IA, enchaîne un Grand Prix ou roule seul contre la montre.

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
## Indice dans TrackCatalog ; imposé par le Grand Prix.
@export var track: int = 0
## Vide : un fichier par circuit.
@export var ghost_path: String = ""

## Circuit choisi en jeu ; survit au rechargement de la scène.
static var chosen_track: int = -1
## Kart du joueur, indice dans KartCatalog.
static var chosen_kart: int = 0

var builder: RibbonBuilder
var manager := RaceManager.new()
var camera_rig: RacingCameraRig
var player_input := PlayerInput.new()
## Participant suivi par la caméra et le HUD : le joueur, sinon le dernier de la grille.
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
		track = cup.round_index
	elif chosen_track >= 0:
		track = chosen_track
	if ghost_path.is_empty():
		ghost_path = "user://ghosts/%s.ghost" % TrackCatalog.IDS[track]
	builder = TrackCatalog.build(track, self, not time_trial)
	manager.builder = builder
	manager.laps = laps
	add_child(manager)
	add_child(player_input)
	manager.prepare(_create_racers(), random_seed if random_seed != 0 else randi_range(1, 1000000))
	camera_rig = RacingCameraRig.new()
	viewed = manager.player() if with_player else manager.racers[-1]
	viewed.kart.audio.close_up = true
	camera_rig.kart = viewed.kart
	camera_rig.settings = preload("res://resources/camera/default.tres")
	camera_rig.underwater = preload("res://resources/camera/underwater.tres")
	add_child(camera_rig)
	if time_trial:
		trial = TimeTrial.new()
		trial.race = self
		add_child(trial)
	if with_player:
		viewed.kart.spun_out.connect(func() -> void: _hits += 1)
		manager.racer_finished.connect(func(racer: Racer) -> void:
			if racer.is_player:
				_save_result())


## Quitter une course entamée enregistre aussi où l'on en était.
func _exit_tree() -> void:
	if with_player and manager.state == RaceManager.State.RACING and manager.time > 10.0:
		_save_result()


## Une ligne JSON par course, pour régler la difficulté. Jamais écrit pendant les tests.
func _save_result() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file := FileAccess.open(RESULTS_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(RESULTS_PATH) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify({"mode": "contre-la-montre" if time_trial else "grand prix" if grand_prix else "course",
		"track": TrackCatalog.IDS[track], "kart": KartCatalog.NAMES[viewed.model], "date": Time.get_datetime_string_from_system(), "finished": viewed.has_finished(),
		"rank": viewed.rank, "lap": viewed.tracker.lap + 1, "time": snappedf(manager.time, 0.01),
		"best_time": snappedf(manager.racers.map(func(r: Racer) -> float: return r.finish_time if r.has_finished() else INF).min(), 0.01) if viewed.has_finished() else null,
		"hits": _hits, "respawns": viewed.respawns, "fps": Engine.get_frames_per_second()}))


func _unhandled_input(event: InputEvent) -> void:
	if time_trial and event.is_action_pressed("debug_reset"):
		get_tree().reload_current_scene() # Contre la montre, on recommence plutôt que de se replacer.
	elif event.is_action_pressed("debug_reset") and manager.state == RaceManager.State.RACING:
		manager.respawn(manager.player())
	elif event.is_action_pressed("ui_accept") and _can_restart():
		if not grand_prix or close_round():
			get_tree().reload_current_scene()
	elif event.is_action_pressed("debug_next_section") and not grand_prix and manager.state != RaceManager.State.RACING:
		chosen_track = (track + 1) % TrackCatalog.BUILDERS.size()
		get_tree().reload_current_scene()
	elif event.is_action_pressed("debug_prev_section") and can_change_kart():
		chosen_kart = (chosen_kart + 1) % KartCatalog.NAMES.size()
		get_tree().reload_current_scene()
	elif event.is_action_pressed("debug_switch_scene"):
		GrandPrix.current = null
		get_tree().change_scene_to_file("res://tracks/physics_lab/physics_lab.tscn" if time_trial else \
				"res://gameplay/race/time_trial.tscn" if grand_prix else "res://gameplay/race/grand_prix.tscn")


## Hors course ; en Grand Prix, seulement avant la première manche.
func can_change_kart() -> bool:
	if grand_prix and (manager.state == RaceManager.State.FINISHED or not cup.grid.is_empty()):
		return false
	return manager.state != RaceManager.State.RACING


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
	return manager.state == RaceManager.State.FINISHED and manager.time - manager.player().finish_time > 2.5


## Le joueur est créé en premier mais placé en dernier sur la grille, sauf en cours de Grand Prix.
func _create_racers() -> Array[Racer]:
	var racers: Array[Racer] = []
	for i: int in kart_count:
		var racer := Racer.new()
		racer.name = NAMES[i % NAMES.size()]
		racer.is_player = with_player and i == 0
		racer.kart = (preload("res://gameplay/kart/kart.tscn") as PackedScene).instantiate() as KartController
		var visuals := racer.kart.get_node("Visuals") as KartVisuals
		racer.model = chosen_kart if racer.is_player else i % KartCatalog.NAMES.size()
		racer.kart.stats = KartCatalog.stats(racer.model)
		visuals.model = racer.model
		racer.color = COLORS[i % COLORS.size()]
		visuals.body_color = racer.color
		visuals.suit_color = COLORS[(i + 4) % COLORS.size()]
		racer.ai = AIController.new()
		racer.kart.add_child(racer.ai)
		racer.kart.command_source = player_input if racer.is_player else racer.ai
		add_child(racer.kart)
		if racer.is_player:
			racers.append(racer)
		else:
			racers.insert(racers.size() - (1 if with_player else 0), racer)
	if grand_prix and not cup.grid.is_empty():
		var grid := cup.grid
		racers.sort_custom(func(a: Racer, b: Racer) -> bool: return grid.find(a.name) < grid.find(b.name))
	return racers
