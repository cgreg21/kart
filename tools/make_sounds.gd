extends SceneTree
## Synthétise les sons du jeu dans resources/sounds. Aucun échantillon extérieur.
##   godot --headless --path . --script res://tools/make_sounds.gd
## Un fichier peut être remplacé par un autre WAV du même nom ; ne plus relancer l'outil ensuite.

const RATE := 32000
const FOLDER := "res://resources/sounds/"
const LOOP_TIME := 2.0

## Un moteur par kart, dans l'ordre de KartCatalog : explosions par seconde (entier, pour boucler),
## résonance de l'échappement (Hz), durée d'une explosion (s), irrégularité, souffle, sifflement (Hz), note de la transmission (Hz).
const ENGINES: Array[Array] = [
	[84, 210.0, 0.012, 0.25, 0.15, 0.0, 330.0],
	[128, 420.0, 0.007, 0.12, 0.10, 0.0, 440.0],
	[104, 520.0, 0.006, 0.20, 0.12, 0.0, 466.0],
	[52, 110.0, 0.022, 0.35, 0.20, 0.0, 220.0],
	[96, 330.0, 0.010, 0.15, 0.10, 1430.0, 392.0],
	[66, 160.0, 0.016, 0.45, 0.30, 0.0, 262.0],
	[110, 380.0, 0.008, 0.14, 0.12, 1180.0, 415.0],
	[88, 190.0, 0.014, 0.30, 0.22, 0.0, 294.0],
	[48, 120.0, 0.024, 0.40, 0.28, 0.0, 208.0],
	[92, 240.0, 0.011, 0.18, 0.14, 880.0, 349.0],
	[60, 145.0, 0.018, 0.30, 0.34, 620.0, 247.0],
	[36, 170.0, 0.030, 0.30, 0.55, 0.0, 196.0],
	[76, 260.0, 0.012, 0.28, 0.13, 0.0, 311.0],
]

var _random := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var only := -1 # « -- moteurs=6 » : seulement les moteurs à partir du sixième, sans refaire les autres sons.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("moteurs="):
			only = int(argument.get_slice("=", 1))
	for i: int in range(maxi(only, 0), ENGINES.size()):
		_save("engine_%d" % i, _engine(ENGINES[i], false))
		_save("engine_%d_high" % i, _engine(ENGINES[i], true))
	if only >= 0:
		quit()
		return
	_make_loops()
	_make_driving()
	_make_items()
	_make_race()
	quit()


func _make_loops() -> void:
	# Crissement : deux pneus qui accrochent et glissent par à-coups (dents de scie à la hauteur tremblante),
	# noyés dans le frottement de la gomme. Trop pur, il sifflerait.
	var shake := _noise(2.3, func(_t: float) -> float: return 26.0, 0.9)
	var grab := _noise(2.3, func(_t: float) -> float: return 11.0, 0.9)
	var scrub := _noise(2.3, func(t: float) -> float: return 1150.0 + sin(t * 17.0) * 200.0, 0.9)
	var hiss := _noise(2.3, func(_t: float) -> float: return 3300.0, 0.9)
	var rub := _noise(2.3, func(_t: float) -> float: return 320.0, 0.9)
	var turns: Array[float] = [0.0, 0.0]
	_save("skid", _soften(_seamless(_render(2.3, func(_t: float, i: int) -> float:
		turns[0] += (655.0 * (1.0 + 0.08 * shake[i])) / RATE
		turns[1] += (802.0 * (1.0 + 0.10 * shake[(i + 9000) % shake.size()])) / RATE
		var left := _saw(turns[0]) * clampf(0.55 + 1.3 * grab[i], 0.05, 1.0)
		var right := _saw(turns[1]) * clampf(0.45 + 1.3 * grab[(i + 21000) % grab.size()], 0.0, 1.0)
		return tanh((left + right * 0.8) * 0.62 + scrub[i] * 0.7 + hiss[i] * 0.3 + rub[i] * 0.6))), 3800.0))
	# Étincelles : une dizaine de décharges par seconde sur un grésillement électrique, bouclées exactement.
	var arc := _noise(2.3, func(_t: float) -> float: return 2300.0, 0.6)
	var fizz := _noise(2.3, func(_t: float) -> float: return 5200.0, 0.8)
	_save("sparks", _soften(_seamless(_render(2.3, func(t: float, i: int) -> float:
		var beat := fmod(t * 11.0, 1.0) / 11.0
		var snap := exp(-beat / 0.016) + 0.45 * exp(-maxf(beat - 0.031, 0.0) / 0.010) * float(beat > 0.031)
		var buzz := _saw(t * 120.0) * 0.5 + 0.5
		return arc[i] * snap * 1.5 + fizz[i] * (0.22 + 0.5 * snap) * (0.5 + 0.5 * buzz) + sin(TAU * 1175.0 * t) * snap * 0.10)), 5000.0))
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
				+ _saw(_sweep(t, 110.0, 330.0, 0.5)) * _envelope(t, 0.05, 0.2) * 0.2 \
				+ _whistle(t, 880.0, 620.0, 0.75) * _envelope(t, 0.06, 0.28) * 0.34))
	var spark := _noise(0.4, func(_t: float) -> float: return 5200.0, 0.4)
	_save("charge", _render(0.4, func(t: float, i: int) -> float:
		return _bell(t, 784.0, 0.12) + _bell(t - 0.05, 1176.0, 0.12) + spark[i] * _envelope(t, 0.002, 0.05) * 0.5))
	# Morsure du pneu au début du dérapage : le crissement monte d'un coup puis s'installe.
	var bite := _noise(0.4, func(t: float) -> float: return 900.0 + 900.0 * exp(-t * 9.0), 0.5)
	_save("screech", _render(0.4, func(t: float, i: int) -> float:
		return tanh((_saw(_sweep(t, 980.0, 660.0, 0.22)) * 0.4 + bite[i] * 1.5) * _envelope(t, 0.012, 0.09))))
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
		return _tune(t, [[0.0, 1175.0], [0.04, 1480.0], [0.08, 1760.0], [0.12, 2349.0]], 0.12)))
	# Tirage d'objet : pentatonique de ré qui tourne puis ralentit, sur la durée d'ItemController.ROULETTE_TIME.
	var spin: Array[Array] = []
	var at := 0.0
	while at < 1.2:
		spin.append([at, [1175.0, 1480.0, 1760.0, 1976.0, 1760.0, 1319.0][spin.size() % 6]])
		at += 0.065 + 0.06 * at * at
	_save("roulette", _render(1.3, func(t: float, _i: int) -> float: return _tune(t, spin, 0.03)))
	# Frelon en approche : deux notes brèves et nasillardes, faciles à distinguer de la musique.
	_save("alert", _render(0.18, func(t: float, _i: int) -> float:
		return _saw(t * (1245.0 if t < 0.07 else 1568.0)) * _envelope(fmod(t, 0.07) if t < 0.14 else t - 0.07, 0.004, 0.035)))
	_save("ready", _render(0.4, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.09, 1175.0]], 0.12)))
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
	var blast := _noise(1.2, func(t: float) -> float: return 1500.0 * exp(-t * 5.0) + 110.0, 0.9)
	var debris := _noise(1.2, func(_t: float) -> float: return 2600.0, 0.8)
	_save("explosion", _render(1.2, func(t: float, i: int) -> float:
		return tanh(blast[i] * _envelope(t, 0.002, 0.28) * 2.6 + sin(TAU * _sweep(t, 140.0, 34.0, 0.35)) * _envelope(t, 0.002, 0.22) * 1.3) \
				+ debris[i] * _envelope(t, 0.001, 0.05) * 0.8))
	_save("wave", _render(1.1, func(t: float, i: int) -> float:
		return sin(TAU * _sweep(t, 190.0, 36.0, 0.6)) * _envelope(t, 0.01, 0.3) + jet[i] * _envelope(t, 0.02, 0.25)))


func _make_race() -> void:
	_save("tick", _render(0.08, func(t: float, _i: int) -> float: return _bell(t, 1480.0, 0.015)))
	_save("confirm", _render(0.3, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.05, 1319.0]], 0.08)))
	_save("beep", _render(0.35, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 440.0]], 0.16)))
	_save("go", _render(0.9, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.0, 1175.0], [0.0, 1480.0], [0.0, 1760.0]], 0.35)))
	_save("lap", _render(0.6, func(t: float, _i: int) -> float: return _tune(t, [[0.0, 880.0], [0.12, 1175.0]], 0.2)))
	_save("last_lap", _render(1.6, func(t: float, _i: int) -> float:
		return _fanfare(t, [[0.0, 587.0, 0.1], [0.12, 587.0, 0.1], [0.24, 740.0, 0.1], [0.36, 880.0, 0.3], [0.36, 587.0, 0.3],
				[0.72, 740.0, 0.1], [0.84, 880.0, 0.1], [0.96, 1175.0, 0.45], [0.96, 880.0, 0.45], [0.96, 740.0, 0.45]])))
	_save("finish", _render(2.4, func(t: float, _i: int) -> float:
		return _fanfare(t, [[0.0, 587.0, 0.14], [0.16, 740.0, 0.14], [0.32, 880.0, 0.22], [0.56, 784.0, 0.14], [0.56, 988.0, 0.14],
				[0.72, 880.0, 0.2], [0.72, 1109.0, 0.2], [0.96, 587.0, 1.0], [0.96, 740.0, 1.0], [0.96, 880.0, 1.0], [0.96, 1175.0, 1.0]])))


## Deux couches de même longueur, donc toujours en phase : grondement grave, ou éclat (`bright`) des hauts régimes.
## Chaque explosion est un souffle filtré plus qu'une note, inégale et un peu décalée : c'est ce qui évite le bourdonnement.
func _engine(voice: Array, bright: bool) -> PackedFloat32Array:
	_random.seed = 7
	var size := int(LOOP_TIME * RATE)
	var burst := PackedFloat32Array() # Souffle des explosions, à filtrer.
	var body := PackedFloat32Array() # Coup sourd de chaque explosion.
	burst.resize(size)
	body.resize(size)
	var decay: float = voice[2]
	var cylinders: Array[float] = []
	for i: int in 4:
		cylinders.append(1.0 - _random.randf() * voice[3])
	var count := int(voice[0] * LOOP_TIME)
	for k: int in count:
		var start := posmod(int((k + _random.randf_range(-0.09, 0.09)) / count * size), size)
		# Une explosion sur deux plus forte : une octave de graves en plus.
		var strength := cylinders[k % 4] * _random.randf_range(0.7, 1.0) * (1.0 if k % 2 == 0 else 0.75)
		var pitch: float = voice[1] * _random.randf_range(0.88, 1.12)
		for j: int in int(decay * 6.0 * RATE):
			var t := float(j) / RATE
			var at := (start + j) % size
			burst[at] += _random.randf_range(-1.0, 1.0) * exp(-t / (decay * (0.5 if bright else 0.9))) * strength
			body[at] += sin(TAU * pitch * t * (1.0 + 0.35 * exp(-t / 0.004))) * exp(-t / decay) * strength
	for i: int in size: # Souffle continu de l'échappement, entre les explosions.
		burst[i] += _random.randf_range(-1.0, 1.0) * (0.22 + voice[4] * 0.5)
	burst = _soften(burst, 3000.0 if bright else 1500.0)
	var output := PackedFloat32Array()
	output.resize(size)
	# Résonances [fréquence, largeur, niveau] : le pot, puis la carrosserie et l'admission.
	var tones: Array = [[700.0 + voice[1], 0.7, 0.55], [1900.0, 0.8, 0.8], [3300.0, 0.9, 0.22]] if bright \
			else [[70.0, 0.8, 0.62], [voice[1] * 0.8, 0.9, 0.55], [620.0, 0.9, 0.42], [1500.0, 0.9, 0.30]]
	for tone: Array in tones:
		var band := _resonate(burst, tone[0], tone[1])
		for i: int in size:
			output[i] += band[i] * tone[2]
	var level := 0.0
	for sample: float in body:
		level += sample * sample
	level = (0.15 if bright else 0.26) / sqrt(level / size)
	for i: int in size:
		output[i] += body[i] * level
		if bright: # Note claire de la transmission, qui monte avec le régime.
			var angle: float = TAU * voice[6] * i / RATE + 0.5 * sin(TAU * 5.0 * i / RATE)
			output[i] += (sin(angle) + 0.5 * sin(angle * 2.0) + 0.25 * sin(angle * 3.0)) * 0.07 + sin(TAU * voice[5] * i / RATE) * (0.04 if voice[5] > 0.0 else 0.0)
		output[i] = tanh(output[i] * 1.5)
	return output


## Retire les aigus d'une boucle (deux pôles), sans clic au raccord.
func _soften(samples: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var output := samples.duplicate()
	var rate := 1.0 - exp(-TAU * cutoff / RATE)
	var first := 0.0
	var second := 0.0
	for turn: int in 2:
		for i: int in samples.size():
			first += rate * (samples[i] - first)
			second += rate * (first - second)
			output[i] = second
	return output


## Filtre en bande une boucle, ramenée à un niveau efficace de 0,3. Le premier passage met le filtre en régime :
## le second reprend exactement où il finit, donc sans clic.
func _resonate(samples: PackedFloat32Array, cutoff: float, width: float) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	output.resize(samples.size())
	var tuning := 2.0 * sin(PI * minf(cutoff, RATE / 6.5) / RATE)
	var low := 0.0
	var band := 0.0
	var energy := 0.0
	for turn: int in 2:
		energy = 0.0
		for i: int in samples.size():
			low += tuning * band
			band += tuning * (samples[i] - low - width * band)
			output[i] = band
			energy += band * band
	var gain := 0.3 / sqrt(energy / samples.size())
	for i: int in output.size():
		output[i] *= gain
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


## Sifflement de turbine : monte de `base` à `base + rise` puis redescend, avec deux harmoniques.
func _whistle(t: float, base: float, rise: float, duration: float) -> float:
	var moving := minf(t, duration)
	var phase := base * t + rise * duration / PI * (1.0 - cos(PI * moving / duration))
	return sin(TAU * phase) + sin(TAU * phase * 2.0) * 0.45 + sin(TAU * phase * 3.0) * 0.2


## Cuivres : notes [début, fréquence, durée], brillantes à l'attaque.
func _fanfare(t: float, notes: Array) -> float:
	var total := 0.0
	for note: Array in notes:
		var age: float = t - note[0]
		if age < 0.0 or age > note[2] + 0.4:
			continue
		var level := minf(age / 0.015, 1.0) * (1.0 if age < note[2] else exp(-(age - note[2]) / 0.07))
		var bright := 2.0 + 5.0 * minf(age / 0.04, 1.0) * exp(-age * 2.0)
		var phase: float = note[1] * (age + 0.0008 * sin(TAU * 5.5 * age) * minf(age / 0.3, 1.0))
		for k: int in range(1, 11):
			total += sin(TAU * phase * k) * exp(-(k - 1) / bright) * level
	return total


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
