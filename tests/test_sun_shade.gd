extends TestCase
## Ombres calculées d'avance (SunShade) : à jour, justes, et sans effet sur les circuits qui n'en ont pas.


func _race(track: int) -> Race:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.track = track
	race.kart_count = 2
	race.random_seed = 1
	add_child(race)
	return race


## Circuits essayés qui ont leurs ombres calculées.
func _shaded() -> Array:
	return circuits().filter(func(track: int) -> bool: return ResourceLoader.exists(SunShade.path_of(TrackCatalog.IDS[track])))


func test_shadows_are_up_to_date() -> void:
	var source := FileAccess.get_file_as_string("res://tracks/sun_shade.gdshaderinc")
	var texels := source.get_slice("SUN_TEXELS = ", 1).to_float()
	check_near(texels * SunShade.TEXEL, 1.0, 0.0001, "taille d'un texel, la même dans le shader")
	for track: int in _shaded():
		var id := TrackCatalog.IDS[track]
		var bake := load(SunShade.path_of(id)) as SunBake
		for with_items: bool in [false, true]:
			var parent := Node3D.new()
			add_child(parent)
			var builder := TrackCatalog.build(track, parent, with_items)
			var found := SunShade.casters(parent, SunShade.area_of(builder))
			check(SunShade.same_print(bake.footprint, SunShade.print_of(found)), "%s : décor changé, relancer tools/bake_shadows.sh %s" % [id, id])
			if not with_items:
				_check_road(id, bake, builder)
			parent.free()


## La route ne se fait pas d'ombre à elle-même : sur la carte, elle est à sa place, ou cachée par quelque chose de nettement au-dessus.
func _check_road(id: String, bake: SunBake, builder: RibbonBuilder) -> void:
	var map := bake.map.get_image()
	var total := 0
	var seen := 0
	var wrong := 0
	for i: int in range(0, builder.samples.size(), 2):
		for x: float in [-4.0, 0.0, 4.0]:
			var place := builder.samples[i]
			var at := bake.space * (place * Vector3(x, 0.05, 0))
			if absf((bake.space.basis * place.basis.y).z) < 0.3:
				continue # Soleil trop rasant : un texel couvre plus que la marge.
			var under := at.z - map.get_pixel(int(at.x), int(at.y)).r * bake.depth
			total += 1
			seen += 1 if under < 0.16 else 0
			wrong += 1 if under > 0.16 and under < 0.35 else 0
	check(seen > total / 3, "%s : route au soleil en %d points sur %d" % [id, seen, total])
	check(wrong < total / 50, "%s : profondeur fausse en %d points sur %d" % [id, wrong, total])


func test_still_decor_casts_no_live_shadow() -> void:
	for track: int in _shaded():
		var race := _race(track)
		check(SunShade.is_active(), "ombres calculées en service")
		var found := SunShade.casters(race, SunShade.area_of(race.builder))
		var places: Array[Transform3D] = []
		for instance: GeometryInstance3D in found:
			places.append(instance.global_transform)
		check(found.all(func(instance: GeometryInstance3D) -> bool: return instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "plus d'ombre en direct")
		for racer: Racer in race.manager.racers:
			var parts := racer.kart.find_children("*", "GeometryInstance3D", true, false)
			check(parts.any(func(part: Node) -> bool: return (part as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "%s garde la sienne" % racer.name)
		await seconds(4.0)
		for i: int in found.size():
			if not found[i].global_transform.is_equal_approx(places[i]):
				check(false, "%s bouge : SunShade.moves() manque" % found[i].name)
		race.manager.respawn(race.manager.racers[1])
		check(_is_dressed(race.manager._picos[0]), "Pico passe à l'ombre du décor")
		race.free()
		check(not SunShade.is_active(), "éteint en quittant la course")


## Vrai si toutes les matières sculptées sous `node` lisent les ombres.
func _is_dressed(node: Node) -> bool:
	for part: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var skin := SunShade.skin_of(part as GeometryInstance3D) as ShaderMaterial
		if skin and not "#define SUN_MAP" in skin.shader.code:
			return false
	return true


func test_shared_materials_are_given_back() -> void:
	for track: int in _shaded():
		for time: int in 2:
			var race := _race(track)
			var skins: Array[ShaderMaterial] = []
			for part: Node in race.find_children("*", "GeometryInstance3D", true, false):
				var skin := SunShade.skin_of(part as GeometryInstance3D) as ShaderMaterial
				if skin and skin not in skins:
					skins.append(skin)
			check(skins.all(func(skin: ShaderMaterial) -> bool: return skin.shader.code.count("#define SUN_MAP") == 1), "une seule variante, course %d" % (time + 1))
			race.free()
			check(skins.all(func(skin: ShaderMaterial) -> bool: return not "#define SUN_MAP" in skin.shader.code), "shaders d'origine rendus, course %d" % (time + 1))
