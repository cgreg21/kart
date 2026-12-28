extends SceneTree
## Lance toutes les méthodes test_* des fichiers tests/test_*.gd. Code de sortie : nombre d'échecs.
##   godot --headless --path . --fixed-fps 120 --script res://tests/run_tests.gd [-- filtre]


var _draws_hud: bool = false
var _plays_audio: bool = false


func _initialize() -> void:
	node_added.connect(_mute_hud)
	node_added.connect(_mute_audio)
	process_frame.connect(_slow_down)
	_run.call_deferred()


## Redessiner le HUD à chaque pas allonge la suite d'un tiers : seul test_hud le garde actif.
func _mute_hud(node: Node) -> void:
	if node is HudWidget and not _draws_hud:
		(node as HudWidget).hide()
		node.set_process.call_deferred(false)


## Godot 4.8 libère les volumes d'un lecteur deux images après leur remplacement. À des milliers d'images/s,
## son fil audio peut encore les lire et plante. Seul test_audio garde donc le son, à un rythme réaliste.
func _mute_audio(node: Node) -> void:
	if (node is AudioStreamPlayer3D or node is AudioStreamPlayer) and not _plays_audio:
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.call(&"stop")


func _slow_down() -> void:
	if _plays_audio:
		OS.delay_msec(4)


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var filter := arguments[0] if arguments.size() > 0 else ""
	var passed := 0
	var failed := 0
	for file: String in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			print("ÉCHEC  %s : script invalide" % file)
			failed += 1
			continue
		_draws_hud = file == "test_hud.gd"
		_plays_audio = file == "test_audio.gd"
		for method: Dictionary in script.get_script_method_list():
			var title := "%s.%s" % [file.get_basename(), method.name]
			if not (method.name as String).begins_with("test_") or (filter != "" and not title.begins_with(filter)):
				continue
			var test := script.new() as TestCase
			root.add_child(test)
			await test.call(method.name)
			if test.failures.is_empty():
				passed += 1
				print("ok     ", title)
			else:
				failed += 1
				for failure: String in test.failures:
					print("ÉCHEC  %s : %s" % [title, failure])
			test.queue_free()
			await process_frame
		for i: int in 25 if _plays_audio else 0: # Laisse le fil audio rendre les derniers sons.
			await process_frame
	print("\n%d réussis, %d échoués" % [passed, failed])
	quit(mini(failed, 100) if passed > 0 else 1)
