class_name RaceAudio
extends AudioStreamPlayer
## Signaux de course : compte à rebours, tours et arrivée des participants suivis.

signal played(title: StringName)

@export var race: Race

var _laps: Dictionary[Racer, int] = {}


func _ready() -> void:
	max_polyphony = 2
	# La course finit de se préparer après ses enfants : on attend une image.
	await get_tree().process_frame
	race.manager.countdown_changed.connect(func(number: int) -> void: _announce(&"beep" if number > 0 else &"go"))
	race.manager.racer_finished.connect(func(racer: Racer) -> void:
		if racer in _followed():
			_announce(&"finish"))


func _process(_delta: float) -> void:
	if race.viewed == null:
		return
	for racer: Racer in _followed():
		var lap := racer.tracker.lap
		if lap <= _laps.get(racer, 0):
			continue
		_laps[racer] = lap
		if lap > 0 and lap < race.manager.laps:
			_announce(&"last_lap" if lap == race.manager.laps - 1 else &"lap")


func _followed() -> Array[Racer]:
	return race.manager.humans if race.is_split() else [race.viewed] as Array[Racer]


func _announce(title: StringName) -> void:
	if not can_process():
		return
	stream = SoundBank.sound(title)
	volume_db = SoundBank.SHOTS[title]
	pitch_scale = SoundBank.pitch(title)
	play()
	played.emit(title)
