extends TestCase
## Les treize karts : écarts documentés, équilibre.


func test_levels_and_ranges() -> void:
	check(is_equal_approx(KartCatalog.ratio(10.0, 1.0, 2.0, 3.0), 1.0), "niveau 10 : réglage de base")
	check_near(KartCatalog.ratio(1.0, 7.525, 7.75, 8.0), 0.971, 0.001, "vitesse au niveau 1")
	check_near(KartCatalog.ratio(20.0, 7.525, 7.75, 8.0), 1.032, 0.001, "vitesse au niveau 20")
	var base := KartCatalog.stats(0)
	for model: int in range(1, KartCatalog.NAMES.size()):
		var stats := KartCatalog.stats(model)
		check(stats != base and stats.mini_turbos[0] != base.mini_turbos[0], "réglages indépendants")
		check(is_equal_approx(stats.gravity, base.gravity), "le reste est commun")
	check(KartCatalog.stats(2).acceleration_response > base.acceleration_response * 1.3, "le Volt démarre vite")
	for model: int in KartCatalog.NAMES.size():
		check(is_equal_approx(KartCatalog.stats(model).size, KartCatalog.size(model)), "%s : même taille à l'écran et au contact" % KartCatalog.NAMES[model])
	check(KartCatalog.size(0) == 1.0 and KartCatalog.size(2) < 0.9 and KartCatalog.size(11) > 1.1, "le Volt est petit, Escarbille est grande")
	check(KartCatalog.stats(3).weight > KartCatalog.stats(2).weight * 4.0, "Mastoc bouscule le Volt")
	check(is_equal_approx(base.charge_thresholds[0], 256.0), "les réglages de base sont intacts")
