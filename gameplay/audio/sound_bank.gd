class_name SoundBank
## Accès aux fichiers de resources/sounds, synthétisés par tools/make_sounds.gd.

const FOLDER := "res://resources/sounds/"
## Sons continus, avec un moteur par kart (engine_0 à engine_5).
const LOOPS: Array[StringName] = [&"skid", &"dirt", &"wind", &"hum"]
## Sons ponctuels et leur niveau en décibels.
const SHOTS: Dictionary[StringName, float] = {
	&"boost": -5.0, &"charge": -9.0, &"hop": -12.0, &"land": -7.0, &"wall": -4.0, &"bump": -6.0, &"trick": -8.0,
	&"glide": -7.0, &"splash": -5.0, &"spin": -5.0,
	&"pickup": -11.0, &"ready": -10.0, &"launch": -6.0, &"drop": -6.0, &"shield": -9.0, &"pop": -6.0, &"wave": -3.0,
	&"beep": -8.0, &"go": -7.0, &"lap": -8.0, &"last_lap": -7.0, &"finish": -6.0,
	&"tick": -14.0, &"confirm": -9.0,
}

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}


static func sound(title: StringName) -> AudioStreamWAV:
	if title not in _cache:
		_cache[title] = load(FOLDER + title + ".wav")
	return _cache[title]


static func loop(title: StringName) -> AudioStreamWAV:
	var stream := sound(title)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
