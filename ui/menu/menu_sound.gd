class_name MenuSound
extends AudioStreamPlayer
## Bruitages des menus : un seul à la fois, muet quand le menu est en pause.


func shot(title: StringName) -> void:
	if is_inside_tree() and can_process():
		stream = SoundBank.sound(title)
		volume_db = SoundBank.SHOTS[title]
		play()
