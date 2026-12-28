class_name RaceAudio
extends AudioStreamPlayer
## Signaux de course : compte à rebours, tours et arrivée du participant suivi.

signal played(title: StringName)

@export var race: Race

var _lap: int = 0


func _ready() -> void:
	max_polyphony = 2
	# La course finit de se préparer après ses enfants : on attend une image.
	await get_tree().process_frame
	race.manager.countdown_changed.connect(func(number: int) -> void: _announce(&"beep" if number > 0 else &"go"))
	race.manager.racer_finished.connect(func(racer: Racer) -> void:
		if racer == race.viewed:
			_announce(&"finish"))


func _process(_delta: float) -> void:
	if race.viewed == null or race.viewed.tracker.lap <= _lap:
		return
	_lap = race.viewed.tracker.lap
	if _lap > 0 and _lap < race.manager.laps:
		_announce(&"last_lap" if _lap == race.manager.laps - 1 else &"lap")


func _announce(title: StringName) -> void:
	if not can_process():
		return
	stream = SoundBank.sound(title)
	volume_db = SoundBank.SHOTS[title]
	play()
	played.emit(title)
