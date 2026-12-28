extends SceneTree
## Synthétise les sons du jeu dans resources/sounds. Aucun échantillon extérieur.
##   godot --headless --path . --script res://tools/make_sounds.gd
## Un fichier peut être remplacé par un autre WAV du même nom ; ne plus relancer l'outil ensuite.

const RATE := 32000
const FOLDER := "res://resources/sounds/"
const LOOP_TIME := 2.0

## Un moteur par kart, dans l'ordre de KartCatalog : explosions par seconde (entier, pour boucler),
## résonance de l'échappement (Hz), durée d'une explosion (s), irrégularité, souffle, sifflement (Hz).
const ENGINES: Array[Array] = [
	[84, 210.0, 0.012, 0.25, 0.15, 0.0],
	[128, 420.0, 0.007, 0.12, 0.10, 0.0],
	[104, 520.0, 0.006, 0.20, 0.12, 0.0],
	[52, 110.0, 0.022, 0.35, 0.20, 0.0],
	[96, 330.0, 0.010, 0.15, 0.10, 1430.0],
	[66, 160.0, 0.016, 0.45, 0.30, 0.0],
]

var _random := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for i: int in ENGINES.size():
		_save("engine_%d" % i, _engine(ENGINES[i]))
	_make_loops()
	_make_driving()
	_make_items()
	_make_race()
	quit()


func _make_loops() -> void:
	# Crissement : trois bandes étroites désaccordées sur un fond de souffle.
	var low := _noise(2.3, func(t: float) -> float: return 930.0 + sin(t * 23.0) * 40.0, 0.06)
	var middle := _noise(2.3, func(t: float) -> float: return 1240.0 + sin(t * 31.0) * 60.0, 0.06)
	var hiss := _noise(2.3, func(_t: float) -> float: return 3200.0, 1.0)
	_save("skid", _seamless(_render(2.3, func(_t: float, i: int) -> float: return low[i] + middle[i] * 0.7 + hiss[i] * 0.25)))
	# Terre : grondement sourd et gravillons.
	var rumble := _noise(2.3, func(_t: float) -> float: return 150.0, 0.7)
	var grit := _noise(2.3, func(_t: float) -> float: return 1500.0, 0.5)
	var grain := _noise(2.3, func(_t: float) -> float: return 25.0, 0.5)
	_save("dirt", _seamless(_render(2.3, func(_t: float, i: int) -> float: return rumble[i] + grit[i] * maxf(grain[i], 0.0) * 1.6)))
	var wind := _noise(2.3, func(t: float) -> float: return 560.0 + sin(t * 5.0) * 160.0, 0.6)
	_save("wind", _seamless(wind))
	# Bourdonnement des projectiles : dents de scie battantes, fréquences entières.
	_save("hum", _render(LOOP_TIME, func(t: float, _i: int) -> float:
		return (_saw(t * 150.0) + _saw(t * 154.0) + _saw(t * 301.0) * 0.4) * (0.7 + 0.3 * sin(t * TAU * 14.0))))


func _make_driving() -> void:
	var rush := _noise(1.0, func(t: float) -> float: return 500.0 + 2600.0 * sin(minf(t * 4.0, 1.0) * PI * 0.75), 0.5)
	_save("boost", _render(1.0, func(t: float, i: int) -> float:
		return rush[i] * _envelope(t, 0.03, 0.3) + sin(TAU * _sweep(t, 150.0, 48.0, 0.3)) * _envelope(t, 0.005, 0.12) * 0.8 \
				+ _saw(_sweep(t, 110.0, 330.0, 0.5)) * _envelope(t, 0.05, 0.2) * 0.2))
	var spark := _noise(0.4, func(_t: float) -> float: return 5200.0, 0.4)
	_save("charge", _render(0.4, func(t: float, i: int) -> float:
		return _bell(t, 784.0, 0.12) + _bell(t - 0.05, 1176.0, 0.12) + spark[i] * _envelope(t, 0.002, 0.05) * 0.5))
	_save("hop", _render(0.16, func(t: float, _i: int) -> float:
		return sin(TAU * _sweep(t, 210.0, 460.0, 0.12)) * _envelope(t, 0.01, 0.05)))
	var thud := _noise(0.5, func(t: float) -> float: return 700.0 - t * 1000.0, 0.8)
	_save("land", _render(0.3, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 125.0, 50.0, 0.15)) * _envelope(t, 0.003, 0.07) + thud[i] * _envelope(t, 0.002, 0.04) * 0.6))
	_save("wall", _render(0.5, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 170.0, 45.0, 0.15)) * _envelope(t, 0.002, 0.08) + thud[i] * _envelope(t, 0.001, 0.07) \
				+ (sin(TAU * 410.0 * t) + sin(TAU * 683.0 * t) + sin(TAU * 1130.0 * t)) * _envelope(t, 0.001, 0.09) * 0.2))
	_save("bump", _render(0.3, func(t: float, _i: int) -> float:
		return sin(TAU * _sweep(t, 330.0, 130.0, 0.2) + sin(TAU * 28.0 * t) * 1.2) * _envelope(t, 0.004, 0.08)))
	var twirl := _noise(0.6, func(t: float) -> float: return 700.0 + t * 4200.0, 0.4)
	_save("trick", _render(0.6, func(t: float, i: int) -> float:
		return _tune(t, [[0.0, 587.0], [0.07, 740.0], [0.14, 988.0]], 0.14) + twirl[i] * _envelope(t, 0.15, 0.1) * 0.5))
	_save("glide", _render(0.6, func(t: float, i: int) -> float:
		return twirl[i] * _envelope(t, 0.02, 0.2) * (0.6 + 0.4 * sin(TAU * 17.0 * t)) + thud[mini(i, thud.size() - 1)] * _envelope(t, 0.002, 0.05)))
	var spray := _noise(0.9, func(t: float) -> float: return 1900.0 * exp(-t * 2.5) + 300.0, 0.9)
	_save("splash", _render(0.9, func(t: float, i: int) -> float:
		return spray[i] * _envelope(t, 0.01, 0.2) + sin(TAU * _sweep(fmod(t, 0.17), 300.0, 800.0, 0.17)) * _envelope(t, 0.2, 0.15) * 0.3))
	_save("spin", _render(1.0, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 950.0, 230.0, 1.0) + sin(TAU * 9.0 * t) * 4.0) * _envelope(t, 0.01, 0.4) \
				+ spray[mini(i, spray.size() - 1)] * _envelope(t, 0.002, 0.08) * 0.7))


func _make_items() -> void:
	_save("pickup", _render(0.6, func(t: float, _i: int) -> float:
		return _tune(t, [[0.0, 1319.0], [0.04, 1760.0], [0.08, 2217.0], [0.12, 2637.0]], 0.12)))
	_save("ready", _render(0.4, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 740.0], [0.09, 1109.0]], 0.12)))
	var jet := _noise(1.1, func(t: float) -> float: return 3200.0 * exp(-t * 3.0) + 150.0, 0.5)
	_save("launch", _render(0.4, func(t: float, i: int) -> float:
		return jet[i] * _envelope(t, 0.005, 0.1) + _saw(_sweep(t, 700.0, 160.0, 0.3)) * _envelope(t, 0.004, 0.1) * 0.5))
	_save("drop", _render(0.35, func(t: float, _i: int) -> float:
		return sin(TAU * _sweep(t, 420.0, 130.0, 0.1)) * _envelope(t, 0.005, 0.05) \
				+ sin(TAU * _sweep(maxf(t - 0.12, 0.0), 160.0, 520.0, 0.12)) * _envelope(t - 0.12, 0.01, 0.05)))
	_save("shield", _render(0.8, func(t: float, _i: int) -> float:
		return (sin(TAU * _sweep(t, 440.0, 880.0, 0.5)) + sin(TAU * _sweep(t, 660.0, 1320.0, 0.5)) * 0.6) \
				* _envelope(t, 0.08, 0.22) * (0.75 + 0.25 * sin(TAU * 12.0 * t))))
	_save("pop", _render(0.25, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 600.0, 1700.0, 0.07)) * _envelope(t, 0.002, 0.03) + jet[i] * _envelope(t, 0.001, 0.03)))
	_save("wave", _render(1.1, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 190.0, 36.0, 0.6)) * _envelope(t, 0.01, 0.3) + jet[i] * _envelope(t, 0.02, 0.25)))


func _make_race() -> void:
	_save("tick", _render(0.08, func(t: float, _i: int) -> float: return _bell(t, 1480.0, 0.015)))
	_save("confirm", _render(0.3, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.05, 1319.0]], 0.08)))
	_save("beep", _render(0.35, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 440.0]], 0.16)))
	_save("go", _render(0.9, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.0, 1109.0], [0.0, 1319.0]], 0.35)))
	_save("lap", _render(0.6, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.12, 1175.0]], 0.2)))
	_save("last_lap", _render(1.3, func(t: float, _i: int) -> float:
		return _tune(t, [[0.0, 740.0], [0.1, 880.0], [0.2, 1109.0], [0.4, 740.0], [0.5, 880.0], [0.6, 1109.0], [0.7, 1480.0]], 0.2)))
	_save("finish", _render(2.4, func(t: float, _i: int) -> float:
		return _tune(t, [[0.0, 587.0], [0.16, 740.0], [0.32, 880.0], [0.56, 784.0], [0.72, 988.0],
				[0.96, 587.0], [0.96, 880.0], [0.96, 1175.0], [0.96, 1480.0]], 0.45)))


## Suite d'explosions amorties ajoutées en cercle : la boucle est parfaite par construction.
func _engine(voice: Array) -> PackedFloat32Array:
	_random.seed = 7
	var output := PackedFloat32Array()
	output.resize(int(LOOP_TIME * RATE))
	var decay: float = voice[2]
	var cylinders: Array[float] = []
	for i: int in 4:
		cylinders.append(1.0 - _random.randf() * voice[3])
	var count := int(voice[0] * LOOP_TIME)
	var breath := 0.0 # Bruit adouci : un souffle blanc sonnerait comme un sifflement.
	for k: int in count:
		var start := int(float(k) / count * output.size())
		var strength := cylinders[k % 4] * _random.randf_range(0.93, 1.0)
		for j: int in int(decay * 6.0 * RATE):
			var t := float(j) / RATE
			var angle: float = TAU * voice[1] * t
			breath += 0.25 * (_random.randf_range(-1.0, 1.0) - breath)
			var pulse: float = sin(angle) + 0.5 * sin(angle * 2.1) + breath * voice[4] * 2.5
			output[(start + j) % output.size()] += pulse * exp(-t / decay) * strength
	for i: int in output.size():
		output[i] = tanh(output[i] * 1.4)
		if voice[5] > 0.0:
			output[i] += sin(TAU * voice[5] * i / RATE) * 0.05
	return output


func _render(duration: float, voice: Callable) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	output.resize(int(duration * RATE))
	for i: int in output.size():
		output[i] = voice.call(float(i) / RATE, i)
	return output


## Bruit blanc filtré en bande (filtre à variable d'état), ramené à un niveau efficace de 0,3.
## `cutoff` donne la fréquence selon le temps ; `width` petit = bande étroite.
func _noise(duration: float, cutoff: Callable, width: float) -> PackedFloat32Array:
	_random.seed = 11
	var output := PackedFloat32Array()
	output.resize(int(duration * RATE))
	var low := 0.0
	var band := 0.0
	var energy := 0.0
	for i: int in output.size():
		var tuning := 2.0 * sin(PI * minf(cutoff.call(float(i) / RATE), RATE / 6.5) / RATE)
		low += tuning * band
		band += tuning * (_random.randf_range(-1.0, 1.0) - low - width * band)
		output[i] = band
		energy += band * band
	var gain := 0.3 / sqrt(energy / output.size())
	for i: int in output.size():
		output[i] *= gain
	return output


## Fond la fin dans le début pour boucler sans clic ; la durée revient à LOOP_TIME.
func _seamless(samples: PackedFloat32Array) -> PackedFloat32Array:
	var size := int(LOOP_TIME * RATE)
	var overlap := samples.size() - size
	for i: int in overlap:
		var weight := float(i) / overlap
		samples[i] = samples[i] * sqrt(weight) + samples[size + i] * sqrt(1.0 - weight)
	return samples.slice(0, size)


func _envelope(t: float, attack: float, decay: float) -> float:
	if t < 0.0:
		return 0.0
	return t / attack if t < attack else exp(-(t - attack) / decay)


## Phase (en tours) d'un glissando exponentiel, tenu sur sa dernière note.
func _sweep(t: float, from: float, to: float, duration: float) -> float:
	var rate := log(to / from) / duration
	var moving := minf(t, duration)
	return from * (exp(rate * moving) - 1.0) / rate + to * (t - moving)


## Dent de scie adoucie : six harmoniques, pour ne pas dépasser la moitié de RATE.
func _saw(phase: float) -> float:
	var total := 0.0
	for k: int in range(1, 7):
		total += sin(TAU * phase * k) / k
	return total * 0.6


func _bell(t: float, pitch: float, decay: float) -> float:
	if t < 0.0:
		return 0.0
	return (sin(TAU * pitch * t) + sin(TAU * pitch * 2.0 * t) * 0.35 + sin(TAU * pitch * 3.01 * t) * 0.15 * exp(-t * 12.0)) * _envelope(t, 0.004, decay)


## Notes [début, fréquence].
func _tune(t: float, notes: Array, decay: float) -> float:
	var total := 0.0
	for note: Array in notes:
		total += _bell(t - note[0], note[1], decay)
	return total


## Ramène la crête à 0,9 ; les sons courts s'éteignent sur 10 ms.
func _save(title: String, samples: PackedFloat32Array) -> void:
	var peak := 0.0
	for sample: float in samples:
		peak = maxf(peak, absf(sample))
	var looping := title.begins_with("engine") or title in SoundBank.LOOPS
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		var fade := 1.0 if looping else minf((samples.size() - 1 - i) / (0.01 * RATE), 1.0)
		bytes.encode_s16(i * 2, roundi(samples[i] / peak * 0.9 * fade * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	var error := stream.save_to_wav(FOLDER + title + ".wav")
	print("%-10s %.2f s %s" % [title, stream.get_length(), error_string(error)])
