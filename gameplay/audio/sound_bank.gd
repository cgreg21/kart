class_name SoundBank
## Accès aux fichiers de resources/sounds (tools/make_sounds.gd) et de resources/music (tools/make_music.py).

const FOLDER := "res://resources/sounds/"
const MUSIC := "res://resources/music/"
## Sons continus, avec un moteur par kart en deux couches (engine_0 et engine_0_high, etc.).
const LOOPS: Array[StringName] = [&"skid", &"sparks", &"dirt", &"wind", &"hum"]
## Sons ponctuels et leur niveau en décibels.
const SHOTS: Dictionary[StringName, float] = {
	&"boost": -5.0, &"charge": -9.0, &"hop": -12.0, &"land": -7.0, &"wall": -4.0, &"bump": -6.0, &"trick": -8.0,
	&"glide": -7.0, &"splash": -5.0, &"spin": -5.0, &"screech": -9.0,
	&"pickup": -11.0, &"ready": -10.0, &"launch": -6.0, &"drop": -6.0, &"shield": -9.0, &"pop": -6.0, &"wave": -3.0,
	&"roulette": -13.0, &"alert": -7.0, &"explosion": -3.0,
	&"beep": -8.0, &"go": -7.0, &"lap": -8.0, &"last_lap": -7.0, &"finish": -6.0,
	&"tick": -14.0, &"confirm": -9.0,
}

## Bruitages mélodiques, écrits en ré majeur et transposés dans la tonalité de la musique en cours.
const TUNED: Array[StringName] = [&"charge", &"trick", &"pickup", &"ready", &"roulette", &"beep", &"go", &"lap", &"last_lap", &"finish"]

## Transposition des sons accordés ; tenue par RaceMusic.
static var tuning: float = 1.0

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}


static func sound(title: StringName) -> AudioStreamWAV:
	if title not in _cache:
		_cache[title] = load(FOLDER + title + ".wav")
	return _cache[title]


static func pitch(title: StringName) -> float:
	return tuning if title in TUNED else 1.0


static func music(title: String) -> AudioStreamOggVorbis:
	var stream := load(MUSIC + title + ".ogg") as AudioStreamOggVorbis
	stream.loop = true
	return stream


static func loop(title: StringName) -> AudioStreamWAV:
	var stream := sound(title)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
