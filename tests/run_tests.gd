extends SceneTree
## Lance toutes les méthodes test_* des fichiers tests/test_*.gd. Code de sortie : nombre d'échecs.
##   godot --headless --path . --fixed-fps 120 --script res://tests/run_tests.gd [-- filtre]


func _initialize() -> void:
	_run.call_deferred()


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
	print("\n%d réussis, %d échoués" % [passed, failed])
	quit(mini(failed, 100) if passed > 0 else 1)
