extends TestCase
## Fichiers sonores valides, bon son au bon moment, fantôme muet.


## Lit le WAV d'origine : l'import le compresse.
func _samples(title: String) -> PackedFloat32Array:
	var stream := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(SoundBank.FOLDER + title + ".wav"))
	var samples := PackedFloat32Array()
	for i: int in range(0, stream.data.size(), 2):
		samples.append(stream.data.decode_s16(i) / 32768.0)
	return samples


func _titles() -> Array[StringName]:
	var titles: Array[StringName] = []
	titles.append_array(SoundBank.SHOTS.keys())
	titles.append_array(SoundBank.LOOPS)
	for i: int in KartCatalog.NAMES.size():
		titles.append(StringName("engine_%d" % i))
	return titles


func test_files() -> void:
	for title: StringName in _titles():
		var samples := _samples(title)
		var peak := 0.0
		var steepest := 0.0
		for i: int in range(1, samples.size()):
			peak = maxf(peak, absf(samples[i]))
			steepest = maxf(steepest, absf(samples[i] - samples[i - 1]))
		check(peak > 0.5 and peak < 0.95, "%s : crête %.2f" % [title, peak])
		var seam := absf(samples[0] - samples[-1])
		if title in SoundBank.SHOTS:
			check(absf(samples[-1]) < 0.01, "%s : finit dans le silence" % title)
		else:
			check(seam <= steepest, "%s : boucle sans clic, saut %.3f" % [title, seam])
			check(SoundBank.loop(title).loop_end > 60000, "%s : boucle entière" % title)


func _record(kart: KartController) -> Array[StringName]:
	var heard: Array[StringName] = []
	kart.audio.close_up = true
	kart.audio.played.connect(func(title: StringName) -> void: heard.append(title))
	return heard


func _check_heard(heard: Array[StringName], expected: Array, moment: String) -> void:
	check(", ".join(heard) == ", ".join(expected), "%s : %s" % [moment, heard])


func test_driving_sounds() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.5)
	var engine := kart.audio.get_child(0) as AudioStreamPlayer3D
	var idle := engine.pitch_scale
	check(engine.playing, "le moteur tourne au ralenti")
	controls(kart).throttle = 1.0
	await seconds(3.0)
	check(engine.pitch_scale > idle * 2.0, "le moteur monte : %.2f puis %.2f" % [idle, engine.pitch_scale])
	check(heard.is_empty(), "rien d'autre en ligne droite : %s" % [heard])
	controls(kart).drift = true
	controls(kart).steer = 1.0
	await seconds(4.5)
	var skid := kart.audio.get_child(1) as AudioStreamPlayer3D
	check(skid.playing, "les pneus crissent en dérapage")
	controls(kart).drift = false
	controls(kart).steer = 0.0
	await seconds(1.0)
	check(heard.count(&"charge") == 3, "un son par palier : %s" % [heard])
	check(heard.find(&"hop") == 0 and heard[-1] == &"boost", "saut puis boost : %s" % [heard])
	check(not skid.playing, "les pneus se taisent ensuite")
	kart.take_hit()
	check(heard[-1] == &"spin", "tête-à-queue")


func test_item_sounds() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.3)
	kart.items.pick_up()
	await seconds(ItemController.ROULETTE_TIME + 0.1)
	_check_heard(heard, [&"pickup", &"ready"], "boîte puis objet")
	var expected: Dictionary[ItemCatalog.Kind, StringName] = {ItemCatalog.Kind.TURBINE: &"boost", ItemCatalog.Kind.PUCK: &"launch",
		ItemCatalog.Kind.JELLY: &"drop", ItemCatalog.Kind.BUBBLE: &"shield", ItemCatalog.Kind.WAVE: &"wave"}
	for kind: ItemCatalog.Kind in expected:
		kart.items.held.assign([kind])
		heard.clear()
		controls(kart).use_item = true
		await seconds(0.05)
		controls(kart).use_item = false
		await seconds(0.3)
		_check_heard(heard, [expected[kind]], ItemCatalog.NAMES[kind])


## Une plaque se redéclenche à chaque passage de roue : un seul son.
func test_no_machine_gun() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.2)
	for i: int in 10:
		kart.boost.trigger(load("res://resources/boosts/pad.tres") as BoostSpec)
	check(heard.count(&"boost") == 1, "un seul boost : %s" % [heard])


func test_water_muffles() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.2)
	var bus := AudioServer.get_bus_index(&"World")
	kart.water_zones = 1
	await seconds(0.1)
	check(AudioServer.is_bus_effect_enabled(bus, KartAudio.WATER_FILTER), "étouffé sous l'eau")
	check(&"splash" in heard, "plongeon")
	kart.free()
	check(not AudioServer.is_bus_effect_enabled(bus, KartAudio.WATER_FILTER), "rétabli en quittant la scène")


## Loin de la caméra, un kart ne joue rien ; le fantôme, jamais.
func test_silence() -> void:
	add_floor()
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var near := add_kart(Transform3D(Basis.IDENTITY, Vector3(5, 0, 0)))
	var far := add_kart(Transform3D(Basis.IDENTITY, Vector3(KartAudio.HEARING + 5.0, 0, 0)))
	var ghost := add_kart(Transform3D(Basis.IDENTITY, Vector3(-5, 0, 0)))
	ghost.audio.process_mode = Node.PROCESS_MODE_DISABLED
	await seconds(0.5)
	var playing: Array = [near, far, ghost].map(func(kart: KartController) -> bool: return (kart.audio.get_child(0) as AudioStreamPlayer3D).playing)
	check(playing == [true, false, false], "proche, loin, fantôme : %s" % [playing])


func test_race_sounds() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	var heard: Array[StringName] = []
	(race.get_node("Audio") as RaceAudio).played.connect(func(title: StringName) -> void: heard.append(title))
	add_child(race)
	await seconds(RaceManager.COUNTDOWN_TIME + 1.5)
	_check_heard(heard, [&"beep", &"beep", &"beep", &"go"], "compte à rebours")
	heard.clear()
	for lap: int in [1, 2, 3]:
		race.viewed.tracker.lap = lap
		await seconds(0.1)
	_check_heard(heard, [&"lap", &"last_lap", &"finish"], "tours et arrivée")


func test_mute() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_M
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await ticks(2)
	check(AudioServer.is_bus_mute(0), "M coupe le son")
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await ticks(2)
	check(not AudioServer.is_bus_mute(0), "M le rétablit")
