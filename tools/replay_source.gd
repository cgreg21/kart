class_name ReplaySource
extends CommandSource
## Rejoue une suite de commandes enregistrées, une par pas physique.

signal finished

var frames: Array = []
var _cursor: int = 0


func fill(command: KartCommand, _delta: float) -> void:
	if _cursor < frames.size():
		command.from_array(frames[_cursor])
		_cursor += 1
		if _cursor == frames.size():
			finished.emit.call_deferred()
