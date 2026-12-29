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
		titles.append(StringName("engine_%d_high" % i))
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
	var layers := engine.stream as AudioStreamSynchronized
	var dull := layers.get_sync_stream_volume(1)
	check(engine.playing, "le moteur tourne au ralenti")
	controls(kart).throttle = 1.0
	await seconds(3.0)
	check(engine.pitch_scale > idle * 2.0, "le moteur monte : %.2f puis %.2f" % [idle, engine.pitch_scale])
	check(layers.get_sync_stream_volume(1) > dull + 6.0, "le moteur s'éclaircit : %.1f puis %.1f dB" % [dull, layers.get_sync_stream_volume(1)])
	check(heard.is_empty(), "rien d'autre en ligne droite : %s" % [heard])
	controls(kart).drift = true
	controls(kart).steer = 1.0
	await seconds(4.5)
	var skid := kart.audio.get_child(1) as AudioStreamPlayer3D
	check(skid.playing, "les pneus crissent en dérapage")
	var sparks := kart.audio.get_child(4) as AudioStreamPlayer3D
	check(sparks.playing, "les étincelles crépitent")
	check(heard.count(&"screech") == 1, "une seule morsure de pneu : %s" % [heard])
	controls(kart).drift = false
	controls(kart).steer = 0.0
	await seconds(1.0)
	check(heard.count(&"charge") == 3, "un son par palier : %s" % [heard])
	check(heard.find(&"hop") == 0 and heard[-1] == &"boost", "saut puis boost : %s" % [heard])
	check(not skid.playing and not sparks.playing, "pneus et étincelles se taisent ensuite")
	kart.take_hit()
	check(heard[-1] == &"spin", "tête-à-queue")


func test_item_sounds() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.3)
	kart.items.pick_up()
	await seconds(ItemController.ROULETTE_TIME + 0.1)
	_check_heard(heard, [&"pickup", &"roulette", &"ready"], "boîte, tirage puis objet")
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
	check(AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), KartAudio.WATER_FILTER), "musique étouffée aussi")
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


## Boucles entières, assez fortes, et couches de même longueur : elles sont lues ensemble.
func test_music_files() -> void:
	for id: String in TrackCatalog.IDS:
		for version: String in ["", "_final"]:
			var length := SoundBank.music(id + version).get_length()
			check(length > 30.0, "%s : %.1f s" % [id + version, length])
			check_near(SoundBank.music(id + version + "_lead").get_length(), length, 0.0001, "couche de %s" % (id + version))
		check_near(SoundBank.music(id).get_length() / SoundBank.music(id + "_final").get_length(), 1.2, 0.001, "tempo du dernier tour")
	check(SoundBank.music(&"menu").loop and SoundBank.music(&"results").loop, "les musiques bouclent")
	check(RaceMusic.KEYS.size() == TrackCatalog.IDS.size(), "une tonalité par circuit")


func test_music_follows_the_race() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	race.track = 1
	add_child(race)
	var music := race.get_node("Music") as RaceMusic
	await seconds(1.0)
	check(not music.playing and music.phase == RaceMusic.Phase.WAITING, "silence sur la grille")
	await seconds(RaceManager.COUNTDOWN_TIME + 0.5)
	check(music.playing and music.phase == RaceMusic.Phase.COURSE, "le thème part au signal")
	check_near(SoundBank.tuning, pow(2.0, -4.0 / 12.0), 0.001, "bruitages dans la tonalité du circuit")
	check(music.lead == 0.0, "pas de percussions tant que l'on suit")
	race.viewed.tracker.lap = 1
	await seconds(RaceMusic.LEAD_DELAY + RaceMusic.LEAD_FADE + 0.5)
	check(race.viewed.rank == 1 and music.lead == 1.0, "percussions en tête : %.2f" % music.lead)
	get_tree().paused = true
	for i: int in 40:
		await get_tree().process_frame
	check(music.playing and music.volume_db < RaceMusic.LEVEL - 3.0, "plus bas en pause : %.1f dB" % music.volume_db)
	get_tree().paused = false
	race.viewed.tracker.lap = 2
	await seconds(0.6)
	check(music.phase == RaceMusic.Phase.LAST_LAP_CALL and not music.playing, "silence pour l'annonce")
	await seconds(RaceMusic.LAST_LAP_CALL)
	check(music.phase == RaceMusic.Phase.FINAL and music.playing, "version rapide")
	check_near(SoundBank.tuning, pow(2.0, -3.0 / 12.0), 0.001, "un demi-ton plus haut")
	race.viewed.tracker.lap = 3
	await seconds(RaceMusic.FINISH_CALL + 0.4)
	check(music.phase == RaceMusic.Phase.RESULTS and music.playing, "musique du tableau d'arrivée")
	race.free()
	check(SoundBank.tuning == 1.0, "accord rétabli en quittant la course")


## Le Frelon prévient sa cible, de plus en plus vite, et seulement si c'est un joueur.
func test_hornet_warns_its_target() -> void:
	add_floor()
	var kart := add_kart()
	var heard := _record(kart)
	await seconds(0.2)
	kart.audio.warn(KartAudio.ALERT_RANGE + 1.0)
	check(heard.is_empty(), "trop loin")
	var counts: Array[int] = []
	for distance: float in [60.0, 5.0]:
		heard.clear()
		for i: int in 120:
			kart.audio.warn(distance)
			await ticks(1)
		counts.append(heard.count(&"alert"))
	check(counts[0] >= 1 and counts[1] > counts[0], "de plus en plus serré : %s" % [counts])
	heard.clear()
	kart.audio.close_up = false
	await seconds(0.5)
	kart.audio.warn(5.0)
	check(heard.is_empty(), "muet pour les autres karts")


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
