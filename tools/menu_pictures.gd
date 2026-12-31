extends SceneTree
## Images du menu, rendues par le jeu puis rangées dans assets/menu. À relancer quand un pilote ou un décor change (nécessite un affichage) :
##   godot --path . --fixed-fps 60 --script res://tools/menu_pictures.gd -- portraits
##   … -- circuits [nom]... : une vue par circuit, au point donné par VIEWS
##   … -- vues <dossier> <nom> [point:écart:hauteur:recul:regard]... : essais de cadrage

const FOLDER := "res://assets/menu"
const PORTRAIT := 256
## Recul de l'appareil et hauteur visée (m), pour les têtes plus petites ou plus grandes que celle du K-01.
const FRAMING: Dictionary[int, Vector2] = {2: Vector2(1.08, 0.1), 3: Vector2(0.72, 0.03), 5: Vector2(0.66, 0.02), 7: Vector2(0.95, 0.06), 8: Vector2(0.66, 0.04), 10: Vector2(0.82, 0.02),
	11: Vector2(0.62, 0.0), 12: Vector2(0.84, 0.0)}
const PHOTO := Vector2i(768, 432)
## Point de vue de chaque circuit : place le long du tracé (0 à 1), écart à droite, hauteur, recul (m) et regard tourné (°).
const VIEWS: Dictionary[String, Array] = {
	"circuit_one": [0.27, 8.0, 16.0, 20.0, 0.0],
	"circuit_two": [0.78, -8.0, 13.0, 18.0, 0.0],
	"neopolis": [0.6, 10.0, 18.0, 22.0, 0.0],
	"oasis": [0.6, 10.0, 18.0, 22.0, 0.0],
	"cathedrale": [0.42, -10.0, 14.0, 20.0, 0.0],
	"serre": [0.6, 10.0, 18.0, 22.0, 0.0],
	"fonderie": [0.27, 8.0, 16.0, 20.0, 0.0],
	"station": [0.42, -10.0, 14.0, 20.0, 0.0],
	"pontons": [0.27, 8.0, 16.0, 20.0, 0.0],
	"mine": [0.6, 10.0, 18.0, 22.0, 0.0],
	"courrier": [0.12, -6.0, 12.0, 18.0, 0.0],
	"cerisiers": [0.42, -10.0, 14.0, 20.0, 0.0],
	"pirates": [0.78, -8.0, 13.0, 18.0, 0.0],
	"glace": [0.42, -10.0, 14.0, 20.0, 0.0]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	GameSettings.path = "user://capture.cfg" # Ne touche pas aux réglages du joueur.
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	Graphics.apply_all(self)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var arguments := OS.get_cmdline_user_args()
	match arguments[0]:
		"portraits":
			await _portraits()
		"circuits":
			var names := arguments.slice(1) if arguments.size() > 1 else PackedStringArray(VIEWS.keys())
			for id: String in names:
				await _photos(id, [VIEWS[id]], [ProjectSettings.globalize_path("%s/%s.webp" % [FOLDER, id])])
		"vues":
			var views: Array[Array] = []
			var paths: PackedStringArray = []
			for i: int in arguments.size() - 3:
				views.append(Array(arguments[i + 3].split_floats(":")))
				paths.append("%s/%s_%d.webp" % [arguments[1], arguments[2], i])
			await _photos(arguments[2], views, paths)
	print("CAPTURES FINIES")
	quit()


## Chaque pilote de trois quarts, sur fond transparent.
func _portraits() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i.ONE * PORTRAIT * 2 # Réduit ensuite : bords plus doux.
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.78, 0.95)
	world.environment.ambient_light_energy = 0.75
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	viewport.add_child(world)
	for light: Array in [[Vector3(-35, 150, 0), Color(1, 0.95, 0.85), 1.6], [Vector3(-20, -30, 0), Color(0.6, 0.8, 1.0), 1.1]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 24.0
	viewport.add_child(camera)
	for model: int in KartCatalog.NAMES.size():
		var kart := KartStage.display(model, KartCatalog.livery(model, Race.COLORS[0]))
		viewport.add_child(kart)
		await create_timer(1.2).timeout # Planeur replié, salut terminé.
		var driver := kart.find_children("*", "KartDriver", true, false)[0] as KartDriver
		var head := driver.global_transform * driver.get_bone_global_pose(KartDriver.Bone.HEAD).origin + Vector3.UP * 0.2 * KartCatalog.size(model)
		var framing: Vector2 = FRAMING.get(model, Vector2(0.88, 0.02))
		head.y += framing.y
		var reach := 3.1 * KartCatalog.size(model) * framing.x
		camera.look_at_from_position(head + Vector3(0.42, 0.12, -1.0).normalized() * reach, head + Vector3(0, -0.04, 0))
		for i: int in 4:
			await process_frame
		var image := viewport.get_texture().get_image()
		image.resize(PORTRAIT, PORTRAIT, Image.INTERPOLATE_LANCZOS)
		image.save_webp(ProjectSettings.globalize_path("%s/pilote_%d.webp" % [FOLDER, model]), true, 0.92)
		kart.free()
	viewport.free()


func _photos(id: String, views: Array[Array], paths: PackedStringArray) -> void:
	root.size = PHOTO * 2
	var scene := Node3D.new()
	root.add_child(scene)
	var daylight := (load("res://tracks/daylight.tscn") as PackedScene).instantiate()
	daylight.name = "Daylight"
	scene.add_child(daylight)
	var track := TrackCatalog.build(TrackCatalog.IDS.find(id), scene, true)
	if SunShade.apply(id, scene, track):
		(daylight as Daylight).tighten_shadows()
		SunShade.dress(scene)
	var camera := Camera3D.new()
	camera.fov = 58.0
	camera.far = 4000.0
	scene.add_child(camera)
	camera.make_current()
	for i: int in views.size():
		var view := views[i]
		var sample := track.samples[roundi(view[0] * (track.samples.size() - 1))]
		var ahead := -sample.basis.z.slide(Vector3.UP).normalized()
		var right := ahead.cross(Vector3.UP)
		var eye: Vector3 = sample.origin + right * view[1] + Vector3.UP * view[2] - ahead * view[3]
		var sight := ahead.rotated(Vector3.UP, deg_to_rad(-view[4]))
		camera.look_at_from_position(eye, eye + sight * 40.0 - Vector3.UP * view[2] * 0.75)
		for frame: int in 20:
			await process_frame
		var image := root.get_texture().get_image()
		image.resize(PHOTO.x, PHOTO.y, Image.INTERPOLATE_LANCZOS)
		image.save_webp(paths[i], true, 0.86)
	SunShade.clear()
	scene.free()
