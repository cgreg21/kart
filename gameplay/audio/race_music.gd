class_name RaceMusic
extends AudioStreamPlayer
## Musique de la course : le thème part au signal, s'enrichit quand un joueur mène, accélère au dernier tour
## et laisse la place à la boucle du tableau d'arrivée. Fichiers composés par tools/make_music.py.
## Actif aussi en pause (réglé dans la scène, pour que les tests puissent le couper) : la musique baisse sans s'arrêter.

enum Phase { WAITING, COURSE, LAST_LAP_CALL, FINAL, ARRIVED, RESULTS }

## Tonalité de chaque circuit, en demi-tons depuis ré majeur, celle des bruitages accordés (SoundBank.TUNED).
## Un mode mineur prend celle de son relatif majeur.
const KEYS: Array[int] = [0, -4, -5, 0, 3, -4, 5, 2, 3, 5, 1, -2, 1, 2]
## La version du dernier tour est un demi-ton plus haut.
const FINAL_SHIFT := 1
const LEVEL := -5.0
const PAUSED_LEVEL := -17.0
## Silences laissés aux annonces du dernier tour et de l'arrivée (s).
const LAST_LAP_CALL := 1.5
const FINISH_CALL := 2.3
const FADE_OUT := 0.25
## Temps passé en tête avant l'entrée des percussions, puis durée de leur fondu (s).
const LEAD_DELAY := 3.0
const LEAD_FADE := 1.5

@export var race: Race

var phase: Phase = Phase.WAITING
## Présence de la couche de tête, de 0 à 1.
var lead: float = 0.0

var _course: AudioStreamSynchronized
var _final: AudioStreamSynchronized
var _results: AudioStream
var _age: float = 0.0
var _leading: float = 0.0


func _ready() -> void:
	bus = &"Music"
	volume_db = LEVEL
	# La course finit de se préparer après ses enfants : on attend une image.
	await get_tree().process_frame
	var title := TrackCatalog.IDS[race.track]
	_course = _layers(title) # Tout est chargé avant le départ.
	_final = _layers(title + "_final")
	_results = SoundBank.music(&"results")
	SoundBank.tuning = _semitones(KEYS[race.track])
	race.manager.started.connect(_enter.bind(Phase.COURSE))


func _exit_tree() -> void:
	SoundBank.tuning = 1.0


func _process(delta: float) -> void:
	if get_tree().paused:
		volume_db = move_toward(volume_db, PAUSED_LEVEL, delta * 60.0)
		return
	_age += delta
	match phase:
		Phase.COURSE, Phase.FINAL:
			volume_db = move_toward(volume_db, LEVEL, delta * 60.0)
			_mix_lead(delta)
			if _everyone_home():
				_enter(Phase.ARRIVED)
			elif phase == Phase.COURSE and _last_lap_begun():
				_enter(Phase.LAST_LAP_CALL)
		Phase.LAST_LAP_CALL:
			_fade_out()
			if _age >= LAST_LAP_CALL:
				_enter(Phase.FINAL)
		Phase.ARRIVED:
			_fade_out()
			if _age >= FINISH_CALL:
				_enter(Phase.RESULTS)
		Phase.RESULTS:
			volume_db = move_toward(volume_db, LEVEL, delta * 60.0)


func _enter(next: Phase) -> void:
	phase = next
	_age = 0.0
	match next:
		Phase.COURSE:
			_start(_course)
		Phase.FINAL:
			SoundBank.tuning = _semitones(KEYS[race.track] + FINAL_SHIFT)
			_start(_final)
		Phase.RESULTS:
			SoundBank.tuning = 1.0
			_start(_results)


func _start(music: AudioStream) -> void:
	stream = music
	volume_db = LEVEL
	if can_process():
		play()


func _fade_out() -> void:
	volume_db = LEVEL + linear_to_db(maxf(1.0 - _age / FADE_OUT, 0.0001))
	if _age >= FADE_OUT:
		stop()


## À plusieurs, la musique suit le joueur le mieux placé. Seul contre la montre, personne à devancer.
func _mix_lead(delta: float) -> void:
	var ahead := race.trial == null and _followed().any(func(racer: Racer) -> bool: return racer.rank == 1 and not racer.has_finished())
	_leading = _leading + delta if ahead else 0.0
	lead = move_toward(lead, 1.0 if _leading > LEAD_DELAY else 0.0, delta / LEAD_FADE)
	(stream as AudioStreamSynchronized).set_sync_stream_volume(1, linear_to_db(maxf(lead, 0.0001)))


func _last_lap_begun() -> bool:
	return race.manager.laps > 1 and _followed().any(func(racer: Racer) -> bool: return racer.tracker.lap >= race.manager.laps - 1)


func _everyone_home() -> bool:
	return _followed().all(func(racer: Racer) -> bool: return racer.has_finished())


func _followed() -> Array[Racer]:
	return race.manager.humans if race.is_split() else [race.viewed] as Array[Racer]


## Boucle et couche de tête, lues ensemble à l'échantillon près.
static func _layers(title: String) -> AudioStreamSynchronized:
	var layers := AudioStreamSynchronized.new()
	layers.stream_count = 2
	layers.set_sync_stream(0, SoundBank.music(title))
	layers.set_sync_stream(1, SoundBank.music(title + "_lead"))
	layers.set_sync_stream_volume(1, -80.0)
	return layers


static func _semitones(count: int) -> float:
	return pow(2.0, count / 12.0)
