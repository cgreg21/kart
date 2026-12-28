class_name TimeTrial
extends Node
## Contre-la-montre : temps par tour, meilleur trajet conservé et rejoué en fantôme.

signal lap_completed(number: int, time: float)

const TURBINES := 3
## Le fantôme s'efface quand il gênerait la vue (distance au kart ou à la caméra).
const FADE_RANGE := Vector2(2.0, 7.0)
const GHOST_ALPHA := 0.4

var race: Race
var run := GhostRecording.new()
## Meilleur trajet avant cette course, ou null.
var best: GhostRecording
var new_record: bool = false
## Avance (négative) ou retard sur le fantôme, en secondes.
var gap: float = 0.0

var _ghost: KartController
var _ghost_visuals: KartVisuals
var _tick: int = 0
var _cursor: int = 0
var _done: bool = false


func _ready() -> void:
	process_physics_priority = 20 # Après RaceManager.
	run.track_length = race.builder.distances[-1]
	run.model = race.viewed.model
	race.viewed.kart.items.held.resize(TURBINES)
	race.viewed.kart.items.held.fill(ItemCatalog.Kind.TURBINE)
	best = GhostRecording.load_from(race.ghost_path, run.track_length, race.laps)
	if best:
		_create_ghost()


## Kart fantôme en piste, ou null.
func ghost() -> KartController:
	return _ghost if _ghost and _ghost.visible else null


func _physics_process(_delta: float) -> void:
	if race.manager.state == RaceManager.State.COUNTDOWN:
		return
	if _ghost:
		_ghost.visible = best.apply(_ghost, _tick)
	if not _done:
		_record()
	_tick += 1


func _process(_delta: float) -> void:
	if _ghost == null:
		return
	var at := _ghost.global_position
	var distance := minf(at.distance_to(race.viewed.kart.global_position), at.distance_to(race.camera_rig.camera.global_position))
	_ghost_visuals.set_opacity(GHOST_ALPHA * smoothstep(FADE_RANGE.x, FADE_RANGE.y, distance))


func _record() -> void:
	var racer := race.viewed
	if _tick % GhostRecording.INTERVAL == 0:
		run.add(racer.kart, racer.progress())
		if best:
			_compare(racer.progress())
	if racer.tracker.lap > run.lap_times.size():
		var previous := 0.0
		for lap_time: float in run.lap_times:
			previous += lap_time
		run.lap_times.append(race.manager.time - previous)
		lap_completed.emit(run.lap_times.size(), run.lap_times[-1])
	if racer.has_finished():
		_finish(racer.finish_time)


func _compare(progress: int) -> void:
	while _cursor < best.count() - 1 and best.progress_at(_cursor) < progress:
		_cursor += 1
	gap = float(_tick - _cursor * GhostRecording.INTERVAL) / Engine.physics_ticks_per_second


func _finish(time: float) -> void:
	_done = true
	run.time = time
	new_record = best == null or time < best.time
	if best:
		gap = time - best.time
	if new_record:
		run.save(race.ghost_path)


## Un kart ordinaire sans physique ni collision : le fantôme garde ainsi le même aspect que le joueur.
func _create_ghost() -> void:
	_ghost = (preload("res://gameplay/kart/kart.tscn") as PackedScene).instantiate() as KartController
	_ghost_visuals = _ghost.get_node("Visuals") as KartVisuals
	_ghost_visuals.translucent = true
	_ghost_visuals.model = best.model
	_ghost.get_node("Audio").process_mode = Node.PROCESS_MODE_DISABLED # Un fantôme muet.
	_ghost.collision_layer = 0
	_ghost.collision_mask = 0
	race.add_child(_ghost)
	_ghost.remove_from_group("karts")
	_ghost.set_physics_process(false)
	best.apply(_ghost, 0)
	_ghost.reset_physics_interpolation()
