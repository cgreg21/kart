extends TestCase
## Cylindrées : mêmes karts et mêmes sauts, à une autre vitesse.


func test_faster_and_faster() -> void:
	var before := 0.0
	for level: int in EngineClass.NAMES.size():
		var stats := EngineClass.tune(KartCatalog.stats(0), level as EngineClass.Level)
		check(stats.max_speed > before, "%s plus rapide : %.1f m/s" % [EngineClass.NAMES[level], stats.max_speed])
		before = stats.max_speed
	check(EngineClass.tune(KartCatalog.stats(3), EngineClass.Level.CC150) == KartCatalog.stats(3), "150cc : réglages de base")


## Portée d'un saut à plat : vitesse × temps de vol, soit v × 2 vy / g avec vy proportionnel à v.
func test_jumps_keep_their_length() -> void:
	var reference := KartCatalog.stats(0)
	for level: int in EngineClass.NAMES.size():
		var stats := EngineClass.tune(reference, level as EngineClass.Level)
		check_near(stats.max_speed * stats.max_speed / stats.gravity, reference.max_speed * reference.max_speed / reference.gravity, 0.01, "saut à %s" % EngineClass.NAMES[level])
		check_near(stats.max_speed / stats.glide_sink, reference.max_speed / reference.glide_sink, 0.01, "vol plané à %s" % EngineClass.NAMES[level])


func test_catalog_is_untouched() -> void:
	var speed := KartCatalog.stats(1).max_speed
	EngineClass.tune(KartCatalog.stats(1), EngineClass.Level.CC200)
	check(KartCatalog.stats(1).max_speed == speed, "les réglages du catalogue ne changent pas")


func test_one_record_per_engine() -> void:
	var paths: Dictionary[String, bool] = {}
	for level: int in EngineClass.NAMES.size():
		paths[TrackCatalog.ghost_path(0, level as EngineClass.Level)] = true
	check(paths.size() == EngineClass.NAMES.size(), "un fichier par cylindrée")
	check(TrackCatalog.ghost_path(0) == "user://ghosts/circuit_one.ghost", "les anciens records restent ceux de 150cc")
