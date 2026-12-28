extends SceneTree
## Captures du Physics Lab en pilotage automatique (nécessite un affichage, par ex. xvfb-run) :
##   godot --path . --fixed-fps 60 --script res://tools/capture.gd -- <dossier> <secondes> <section>...

const INTERVAL := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder := arguments[0]
	var duration := float(arguments[1])
	DirAccess.make_dir_recursive_absolute(folder)
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	root.add_child(lab)
	lab.set_autopilot(true)
	# KART_CAMERA=1..3 : variante de caméra à photographier.
	for i: int in int(OS.get_environment("KART_CAMERA")):
		lab.calibration.cycle("caméra")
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
