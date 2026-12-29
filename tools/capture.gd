extends SceneTree
## Captures du Physics Lab en pilotage automatique (nécessite un affichage, par ex. xvfb-run) :
##   godot --path . --fixed-fps 60 --script res://tools/capture.gd -- <dossier> <secondes> <section>...|course
##   … -- <dossier> 0 circuit <nom> [« section:place[:écart:hauteur[:regard]] »...] : vues d'un circuit depuis la route ; sans place, une toutes les 100 m.

const INTERVAL := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder := arguments[0]
	var duration := float(arguments[1])
	DirAccess.make_dir_recursive_absolute(folder)
	if arguments[2] == "course":
		await _capture_race(folder, duration)
		quit()
		return
	if arguments[2] == "circuit":
		await _capture_track(folder, arguments[3], arguments.slice(4))
		print("CAPTURES FINIES") # Repère pour un script : la fenêtre met parfois longtemps à se fermer.
		quit()
		return
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	root.add_child(lab)
	lab.set_autopilot(true)
	# Seules les images enregistrées sont rendues : indispensable en rendu logiciel.
	RenderingServer.render_loop_enabled = false
	for section: String in arguments.slice(2):
		lab.go_to_section(int(section))
		for shot: int in int(duration / INTERVAL):
			for frame: int in int(INTERVAL * 60.0):
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg("%s/s%02d_%02d.jpg" % [folder, int(section), shot], 0.85)
	quit()


func _capture_race(folder: String, duration: float) -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.with_player = false
	race.random_seed = 1
	root.add_child(race)
	RenderingServer.render_loop_enabled = false
	for shot: int in int(duration / 3.0):
		for frame: int in 180:
			await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_jpg("%s/course_%02d.jpg" % [folder, shot], 0.85)


func _capture_track(folder: String, id: String, places: PackedStringArray) -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var daylight := (load("res://tracks/daylight.tscn") as PackedScene).instantiate()
	scene.add_child(daylight)
	var track := TrackCatalog.build(TrackCatalog.IDS.find(id), scene, true)
	var camera := Camera3D.new()
	camera.fov = 72.0
	camera.far = 4000.0
	scene.add_child(camera)
	camera.make_current()
	RenderingServer.render_loop_enabled = false
	if places.is_empty():
		var count := roundi(track.distances[-1] / 100.0)
		for i: int in count:
			var index := roundi(float(i) / count * track.samples.size())
			await _shoot(camera, track, index, Vector3(0, 2.4, 6.0), "%s/%s_%02d.jpg" % [folder, id, i])
		return
	for i: int in places.size():
		var parts := places[i].split(":")
		var offset := Vector3(float(parts[2]), float(parts[3]), 6.0) if parts.size() > 3 else Vector3(0, 2.4, 6.0)
		var ribbon := track.ribbon_of(parts[0])
		await _shoot(camera, ribbon, ribbon.index_at(parts[0], float(parts[1])), offset, "%s/%s_v%02d.jpg" % [folder, id, i], float(parts[4]) if parts.size() > 4 else 0.0)


func _shoot(camera: Camera3D, track: RibbonBuilder, index: int, offset: Vector3, path: String, turn: float = 0.0) -> void:
	var here := track.samples[index]
	var ahead := track.samples[(index + 12) % track.samples.size()] if track.samples[0].origin.distance_to(track.samples[-1].origin) < 5.0 else track.samples[mini(index + 12, track.samples.size() - 1)]
	camera.look_at_from_position(here * offset, ahead * Vector3(offset.x * 0.3, offset.y * 0.75, 0), here.basis.y)
	camera.rotate(Vector3.UP, deg_to_rad(turn)) # Regard de côté, en degrés vers la gauche.
	for frame: int in 4:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_jpg(path, 0.85)
