extends SceneTree
## Mesure les images/s en pilotage automatique, sans synchro verticale (fenêtre visible requise).
##   godot --path . --disable-vsync --script res://tools/benchmark.gd -- [actuel|details|graphismes]
## « graphismes », avec BENCH_SCENE=race, chiffre chaque option du menu (BENCH_ONLY=glow : une seule).
## « details » coupe chaque effet tour à tour pour en connaître le coût.

## Plus d'une seconde : le moniteur de physique garde le pic du chargement pendant une seconde.
var _warmup := 1.5
var _duration := 2.6
## Section de départ, modifiable par BENCH_SECTION. 7 = épingle, avec beaucoup de piste visible.
var _section := int(OS.get_environment("BENCH_SECTION")) if OS.has_environment("BENCH_SECTION") else 7

var _lab: PhysicsLab
var _sun: DirectionalLight3D
var _environment: Environment


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("BENCH_SCENE") == "race":
		await _measure_race()
		quit()
		return
	_lab = (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	root.add_child(_lab)
	_lab.set_autopilot(true)
	_sun = _lab.get_node("Daylight/Sun")
	_environment = (_lab.get_node("Daylight/Environment") as WorldEnvironment).environment
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await _measure("réglages actuels")
	print("%s, fenêtre %s, échelle 3D %.2f" % [RenderingServer.get_current_rendering_method(), root.size, root.scaling_3d_scale])
	if "details" in OS.get_cmdline_user_args():
		var msaa := root.msaa_3d
		var glow := _environment.glow_enabled
		root.msaa_3d = Viewport.MSAA_DISABLED
		await _measure("sans anticrénelage")
		root.msaa_3d = Viewport.MSAA_2X
		await _measure("MSAA 2x")
		root.msaa_3d = msaa
		_environment.glow_enabled = false
		await _measure("sans halo")
		_environment.glow_enabled = glow
		_sun.shadow_enabled = false
		await _measure("sans ombres")
		_sun.shadow_enabled = true
		var scale := root.scaling_3d_scale
		root.scaling_3d_scale = scale * 0.75
		await _measure("3D à 75 %")
		root.scaling_3d_scale = scale
		_lab.get_node("HUD").process_mode = Node.PROCESS_MODE_DISABLED
		await _measure("HUD figé")
		_lab.get_node("HUD").process_mode = Node.PROCESS_MODE_ALWAYS
		root.msaa_3d = Viewport.MSAA_DISABLED
		_environment.glow_enabled = false
		_sun.shadow_enabled = false
		await _measure("tout coupé")
	quit()


## Douze karts groupés, vus depuis le dernier, juste après le départ.
func _measure_race() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.with_player = false
	race.track = int(OS.get_environment("BENCH_TRACK"))
	race.random_seed = 1
	root.add_child(race)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if "graphismes" in OS.get_cmdline_user_args():
		await _measure_graphics(race)
		return
	await create_timer(4.0).timeout
	await _measure("course, 12 karts")


## Coût de chaque réglage graphique sur une même image figée, à pleine vitesse. Rien n'est enregistré.
func _measure_graphics(race: Race) -> void:
	_warmup = 0.8
	_duration = 1.6
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	GameSettings.values.motion_blur = 0
	while race.manager.time < 10.8:
		await process_frame
	paused = true
	Graphics.apply_all(self)
	await _measure("référence")
	var reference := GameSettings.values.duplicate()
	for change: Array in [["motion_blur", 1], ["glow", 1], ["depth_blur", 1], ["colors", 1], ["shadows", 3],
			["antialiasing", 0], ["antialiasing", 4], ["quality", 0], ["quality", 1], ["quality", 3],
			["resolution", 0], ["resolution", 3], ["motion_blur", 2], ["depth_blur", 2], ["details", 0], ["preset", 0], ["preset", 1], ["preset", 2], ["preset", 3], ["preset", 4]]:
		var key: String = change[0]
		if OS.has_environment("BENCH_ONLY") and key != OS.get_environment("BENCH_ONLY"):
			continue
		if key == "preset":
			Graphics.use_preset(change[1])
		else:
			GameSettings.values[key] = change[1]
		Graphics.apply_all(self)
		await _measure("%s : %s" % [key, Graphics.PRESETS[change[1]] if key == "preset" else Graphics.CHOICES[key][change[1]]])
		GameSettings.values = reference.duplicate()
	Graphics.apply_all(self)
	await _measure("référence, à la fin")


func _measure(title: String) -> void:
	if _lab:
		_lab.go_to_section(_section)
	await create_timer(_warmup).timeout
	var frames: Array[float] = []
	var gpu := 0.0
	var cpu := 0.0
	var physics := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < _duration * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var count := frames.size()
	frames.sort()
	print("%-20s %5.0f images/s | pire 1 %% : %5.1f ms | GPU %5.2f ms, rendu CPU %5.2f ms, physique %5.2f ms | %d appels" % [
		title, count / _duration, frames[int(count * 0.99)], gpu / count, cpu / count, physics / count,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
