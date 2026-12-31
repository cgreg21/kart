class_name SunShade
## Ombres du décor immobile, calculées d'avance par tools/bake_shadows.sh et rangées dans assets/ombres : une texture par circuit.
## Les matériaux du décor et des karts la lisent (sun_shade.gdshaderinc) ; seuls les karts et ce qui bouge projettent encore une ombre en direct.
## Si le décor a changé depuis le calcul, le circuit garde ses ombres en direct et prévient : relancer l'outil.

const FOLDER := "res://assets/ombres/"
## Taille d'un texel (m), et débord autour du tracé (m).
const TEXEL := 0.14
const MARGIN := 48.0
## Matières qui ne portent pas d'ombre : eau, lumière, brins d'herbe.
const CLEAR: Array[String] = ["beam", "bubbles", "sun_shafts", "sea", "water_surface", "verge_grass", "arrows", "dirt", "weather", "cloud_floor", "dome_glass", "tube", "sky", "water_trail"]

## Faux : ombres en direct partout, pour comparer.
static var enabled: bool = true

static var _current: SunBake
## Matière simple -> son double.
static var _doubles: Dictionary[Material, ShaderMaterial] = {}
## Shader -> le même, compilé avec la lecture des ombres (SUN_MAP) : les autres circuits n'en paient pas le prix.
static var _shaded: Dictionary[Shader, Shader] = {}
## Matière qui porte une variante -> son shader d'origine, rendu en quittant la course : beaucoup sont partagées entre circuits.
static var _worn: Dictionary[ShaderMaterial, Shader] = {}


static func _is_mobile(node: Node) -> bool:
	while node:
		if _is_mobile_itself(node):
			return true
		node = node.get_parent()
	return false


static func _is_mobile_itself(node: Node) -> bool:
	return node.has_meta(&"moves") or node is KartController or node is Pico or node is ItemBox or node is PathFollow3D or node is TrackHazard


## Tout ce qui porte une ombre et ne bouge pas, dans une scène de circuit : la version la plus fine de chaque modèle.
static func casters(parent: Node, area: Rect2) -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	_gather(parent, area, result)
	return result


## À poser sur ce qui bouge sans que ses parents le disent.
static func moves(node: Node) -> void:
	node.set_meta(&"moves", true)


static func _gather(node: Node, area: Rect2, into: Array[GeometryInstance3D]) -> void:
	if _is_mobile_itself(node):
		return
	if node is GeometryInstance3D and not node is GPUParticles3D and not node is CPUParticles3D:
		var instance := node as GeometryInstance3D
		if instance.get_meta(&"level", 0) == 0 and _is_solid(instance):
			var box := instance.global_transform * _box_of(instance)
			var middle := box.get_center()
			if area.has_point(Vector2(middle.x, middle.z)) or box.size.x * box.size.z > 40000.0:
				into.append(instance)
	for child: Node in node.get_children():
		_gather(child, area, into)


static func _is_solid(instance: GeometryInstance3D) -> bool:
	var skin := skin_of(instance)
	if skin is StandardMaterial3D:
		var plain := skin as StandardMaterial3D
		return plain.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if skin is ShaderMaterial:
		var shader := skin as ShaderMaterial
		var motion: Variant = shader.get_shader_parameter("motion")
		return (_worn.get(shader, shader.shader) as Shader).resource_path.get_file().get_basename() not in CLEAR and (motion == null or motion == 0)
	return false


static func skin_of(instance: GeometryInstance3D) -> Material:
	if instance.material_override:
		return instance.material_override
	var mesh := mesh_of(instance)
	return mesh.surface_get_material(0) if mesh and mesh.get_surface_count() > 0 else null


static func mesh_of(instance: GeometryInstance3D) -> Mesh:
	if instance is MeshInstance3D:
		return (instance as MeshInstance3D).mesh
	if instance is MultiMeshInstance3D and (instance as MultiMeshInstance3D).multimesh:
		return (instance as MultiMeshInstance3D).multimesh.mesh
	return null


## Encombrement local, exemplaires compris : tiré des places notées à la pose, car sans affichage un MultiMesh n'en retient aucune.
static func _box_of(instance: GeometryInstance3D) -> AABB:
	var places := instance.get_meta(&"places", []) as Array
	if not instance is MultiMeshInstance3D or places.is_empty():
		return instance.get_aabb()
	var one := mesh_of(instance).get_aabb()
	var all := (places[0] as Transform3D) * one
	for place: Transform3D in places:
		all = all.merge(place * one)
	return all


## Terrain du circuit vu de dessus.
static func area_of(builder: RibbonBuilder) -> Rect2:
	var first := builder.samples[0].origin
	var area := Rect2(first.x, first.z, 0, 0)
	for sample: Transform3D in builder.samples:
		area = area.expand(Vector2(sample.origin.x, sample.origin.z))
	return area.grow(MARGIN)


## Empreinte du décor : nombre de pièces, d'exemplaires, et sommes de leurs places. Change dès qu'une pièce bouge, apparaît ou disparaît.
static func print_of(found: Array[GeometryInstance3D]) -> PackedFloat64Array:
	var count := 0
	var places := Vector3.ZERO
	var sizes := 0.0
	for instance: GeometryInstance3D in found:
		var box := _box_of(instance)
		if instance is MultiMeshInstance3D:
			var many := (instance as MultiMeshInstance3D).multimesh
			count += many.instance_count
		else:
			count += 1
		places += (instance.global_transform * box.get_center()).abs()
		sizes += box.size.length() * instance.global_basis.get_scale().x
	return PackedFloat64Array([found.size(), count, places.x, places.y, places.z, sizes])


static func same_print(a: PackedFloat64Array, b: PackedFloat64Array) -> bool:
	if a.size() != b.size():
		return false
	for i: int in a.size():
		if absf(a[i] - b[i]) > (0.0 if i < 2 else 0.5):
			return false
	return true


static func path_of(id: String) -> String:
	return FOLDER + id + ".res"


## Le circuit vient d'être construit dans `parent` : ses ombres calculées remplacent celles du décor.
static func apply(id: String, parent: Node3D, builder: RibbonBuilder) -> bool:
	clear()
	if not enabled or not ResourceLoader.exists(path_of(id)):
		return false
	var found := casters(parent, area_of(builder))
	var bake := load(path_of(id)) as SunBake
	if not same_print(bake.footprint, print_of(found)):
		push_warning("Ombres de « %s » à recalculer : tools/bake_shadows.sh %s" % [id, id])
		return false
	for instance: GeometryInstance3D in found:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for level: Node in instance.get_children():
			if level.get_meta(&"level", 0) > 0:
				(level as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: Node in parent.get_children(): # Versions simplifiées des modèles posés en nombre.
		if node is MultiMeshInstance3D and node.get_meta(&"level", 0) > 0 and _is_solid(node as GeometryInstance3D):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_current = bake
	_light_rooms(parent)
	refresh()
	return true


## Lampes des salles, de même couleur : les matières les recalculent là où l'ombre les éteindrait.
static func _light_rooms(parent: Node3D) -> void:
	var rooms: Array[Array] = [[], []]
	var tone := Vector4.ZERO
	for child: Node in parent.get_children():
		var lamp := child as OmniLight3D
		if lamp == null:
			continue
		var color := lamp.light_color.srgb_to_linear() * lamp.light_energy
		tone = Vector4(color.r, color.g, color.b, lamp.omni_attenuation)
		for room: Array in rooms:
			if room.is_empty() or room.size() < 4 and lamp.global_position.distance_to((room[-1] as OmniLight3D).global_position) < lamp.omni_range * 2.0:
				room.append(lamp)
				break
	for i: int in 2:
		var columns: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		var ball := Vector4.ZERO
		if not rooms[i].is_empty():
			var middle := ((rooms[i][0] as Node3D).global_position + (rooms[i][-1] as Node3D).global_position) * 0.5
			ball = Vector4(middle.x, middle.y, middle.z, 0.0)
			for j: int in rooms[i].size():
				var lamp := rooms[i][j] as OmniLight3D
				var at := lamp.global_position
				columns[j] = Vector4(at.x, at.y, at.z, lamp.omni_range)
				ball.w = maxf(ball.w, middle.distance_to(at) + lamp.omni_range)
		var which: String = ["first", "next"][i]
		RenderingServer.global_shader_parameter_set("sun_lamps_" + which, Projection(columns[0], columns[1], columns[2], columns[3]))
		RenderingServer.global_shader_parameter_set("sun_room_" + which, ball)
	RenderingServer.global_shader_parameter_set(&"sun_lamp_color", tone)


static func is_active() -> bool:
	return _current != null


## Suit le réglage « Ombres » : sur « Non », le décor n'en a pas non plus.
static func refresh() -> void:
	if _current == null:
		return
	var size := _current.map.get_size()
	RenderingServer.global_shader_parameter_set(&"sun_map", _current.map)
	RenderingServer.global_shader_parameter_set(&"sun_space", Projection(_current.space))
	RenderingServer.global_shader_parameter_set(&"sun_map_size", Vector4(size.x, size.y, _current.depth, 1.0 if GameSettings.values.shadows > 0 else 0.0))


static func clear() -> void:
	_current = null
	for material: ShaderMaterial in _worn:
		material.shader = _worn[material]
	_worn.clear()
	_doubles.clear()
	_shaded.clear()
	RenderingServer.global_shader_parameter_set(&"sun_map_size", Vector4(1, 1, 1, 0))


## Double d'une matière simple qui lit les ombres du décor ; les autres sont rendues telles quelles.
static func dressed(skin: Material, planted: bool = true) -> Material:
	var plain := skin as StandardMaterial3D
	if plain == null or plain.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
			or plain.albedo_texture or plain.normal_enabled or plain.next_pass:
		return skin
	if plain in _doubles:
		return _doubles[plain]
	var result := ShaderMaterial.new()
	result.shader = preload("res://tracks/plain.gdshader")
	result.set_shader_parameter("albedo", plain.albedo_color)
	result.set_shader_parameter("vertex_colors", 1.0 if plain.vertex_color_use_as_albedo else 0.0)
	result.set_shader_parameter("roughness", plain.roughness)
	result.set_shader_parameter("metallic", plain.metallic)
	result.set_shader_parameter("finish", plain.roughness_texture)
	if plain.clearcoat_enabled:
		result.set_shader_parameter("clearcoat", plain.clearcoat)
		result.set_shader_parameter("clearcoat_roughness", plain.clearcoat_roughness)
		result.set_shader_parameter("varnish", plain.clearcoat_texture)
	if plain.rim_enabled:
		result.set_shader_parameter("rim", plain.rim)
		result.set_shader_parameter("rim_tint", plain.rim_tint)
	if plain.emission_enabled:
		result.set_shader_parameter("emission", plain.emission)
		result.set_shader_parameter("emission_energy", plain.emission_energy_multiplier)
		result.set_shader_parameter("glow", plain.emission_texture)
		result.set_shader_parameter("glow_added", 1.0 if plain.emission_texture and plain.emission_operator == BaseMaterial3D.EMISSION_OP_ADD else 0.0)
	result.set_shader_parameter("planted", 1.0 if planted else 0.0)
	_doubles[plain] = result
	return result


## Donne à tout ce qui se voit sous `node`, karts compris, la matière qui lit les ombres calculées.
static func dress(node: Node) -> void:
	if _current == null:
		return
	# Le moteur dessine dans l'ordre de création des shaders. Toutes les matières ont leur variante, même la mer qui n'en a pas besoin,
	# créées dans l'ordre des originales : sinon la mer passerait avant la route, et serait peinte sous tout le décor.
	var plain: Array[Shader] = []
	for part: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var skin := skin_of(part as GeometryInstance3D) as ShaderMaterial
		if skin and skin not in _worn and skin.shader not in plain:
			plain.append(skin.shader)
	plain.sort_custom(func(a: Shader, b: Shader) -> bool: return a.get_rid().get_id() < b.get_rid().get_id())
	for shader: Shader in plain:
		_variant(shader)
	for part: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var instance := part as GeometryInstance3D
		if instance.material_override:
			instance.material_override = dressed(instance.material_override, not _is_mobile(instance))
			_shade(instance.material_override)
		var mesh := mesh_of(instance)
		if mesh and instance.material_override == null:
			for surface: int in mesh.get_surface_count():
				_shade(mesh.surface_get_material(surface))


## Pour ce qui arrive en course ; avant dress(), qui doit créer les variantes dans l'ordre, ne fait rien.
static func dress_late(node: Node) -> void:
	if not _shaded.is_empty():
		dress(node)


static func _shade(skin: Material) -> void:
	var material := skin as ShaderMaterial
	if material == null or material in _worn:
		return
	_worn[material] = material.shader
	material.shader = _variant(material.shader)


static func _variant(plain: Shader) -> Shader:
	if plain not in _shaded:
		var shaded := Shader.new()
		var mode := "\n#define SUN_MAP" + ("\n#define SUN_FINE" if GameSettings.values.shadows > 2 else "")
		shaded.code = plain.code.replace("shader_type spatial;", "shader_type spatial;" + mode)
		shaded.resource_name = plain.resource_path.get_file()
		shaded.get_rid() # Le crée tout de suite.
		_shaded[plain] = shaded
	return _shaded[plain]
