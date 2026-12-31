extends SceneTree
## Photographie un circuit depuis son soleil, tuile par tuile, et enregistre la profondeur de ce qu'il éclaire (SunShade). Voir bake_shadows.sh.

const TILE := 2048


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in OS.get_cmdline_user_args():
		await _bake(id)
	quit()


func _bake(id: String) -> void:
	var parent := Node3D.new()
	var daylight := (load("res://tracks/daylight.tscn") as PackedScene).instantiate() as Node3D
	parent.add_child(daylight)
	root.add_child(parent)
	var builder := TrackCatalog.build(TrackCatalog.IDS.find(id), parent, false)
	await process_frame
	var toward := (daylight.get_node("Sun") as Node3D).global_basis.orthonormalized()
	var into := Transform3D(toward).affine_inverse()
	var found := SunShade.casters(parent, SunShade.area_of(builder))
	# Cadre : le tracé et ses abords ; en profondeur, tout ce qui peut faire de l'ombre.
	var frame := AABB(into * builder.samples[0].origin, Vector3.ZERO)
	for sample: Transform3D in builder.samples:
		frame = frame.expand(into * sample.origin)
	frame = frame.grow(SunShade.MARGIN)
	var near := frame.end.z
	for instance: GeometryInstance3D in found:
		var box := into * (instance.global_transform * instance.get_aabb())
		if box.size.length() < 400.0:
			near = maxf(near, box.end.z)
	var depth := near - frame.position.z + 40.0
	var size := Vector2i((Vector2(frame.size.x, frame.size.y) / SunShade.TEXEL).ceil())

	# Seuls restent les porteurs d'ombre, peints de leur profondeur.
	var kept := {}
	for instance: GeometryInstance3D in found:
		kept[instance] = true
	for node: Node in parent.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = 1 if node in kept else 0
	for instance: GeometryInstance3D in found:
		var ink := ShaderMaterial.new()
		ink.shader = load("res://tools/sun_depth.gdshader")
		ink.set_shader_parameter("range", depth)
		var skin := SunShade.skin_of(instance)
		if skin is ShaderMaterial and (skin as ShaderMaterial).get_shader_parameter("flared") != null:
			ink.set_shader_parameter("flared", (skin as ShaderMaterial).get_shader_parameter("flared"))
		instance.material_override = ink
		instance.visibility_range_begin = 0.0
		instance.visibility_range_end = 0.0
		instance.lod_bias = 100.0
		instance.extra_cull_margin = 0.0
	var view := SubViewport.new()
	view.size = Vector2i(TILE, TILE)
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = TILE * SunShade.TEXEL
	eye.near = 0.01
	eye.far = depth
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.WHITE
	eye.environment = plain
	view.world_3d = root.world_3d
	view.add_child(eye)

	var data := PackedByteArray()
	data.resize(size.x * size.y * 2)
	data.fill(255)
	for top: int in range(0, size.y, TILE):
		for left: int in range(0, size.x, TILE):
			var middle := Vector3(frame.position.x + (left + TILE * 0.5) * SunShade.TEXEL, frame.end.y - (top + TILE * 0.5) * SunShade.TEXEL, near)
			eye.global_transform = Transform3D(toward, toward * middle)
			for i: int in 3:
				await process_frame
			RenderingServer.force_draw()
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGF)
			# Premier canal arrondi : les demi-flottants de la vue s'y trompent de quelques centièmes, soit 20 cm.
			var pixels := shot.get_data().to_float32_array()
			for y: int in mini(TILE, size.y - top):
				for x: int in mini(TILE, size.x - left):
					var at := (y * TILE + x) * 2
					var value := minf((roundf(pixels[at] * 255.0) + pixels[at + 1]) / 255.0, 1.0) if pixels[at] < 0.9999 else 1.0
					data.encode_u16(((top + y) * size.x + left + x) * 2, roundi(value * 65535.0))
			print("tuile %d,%d" % [left, top])
	var bake := SunBake.new()
	bake.map = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R16, data))
	var scale := 1.0 / SunShade.TEXEL
	bake.space = Transform3D(Basis.from_scale(Vector3(scale, -scale, -1.0)), Vector3(-frame.position.x * scale, frame.end.y * scale, near)) * into
	bake.depth = depth
	bake.footprint = SunShade.print_of(found)
	DirAccess.make_dir_recursive_absolute(SunShade.FOLDER)
	ResourceSaver.save(bake, SunShade.path_of(id), ResourceSaver.FLAG_COMPRESS)
	if OS.has_environment("APERCU"):
		var look := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R16, data)
		look.convert(Image.FORMAT_L8)
		look.resize(size.x / 4, size.y / 4)
		look.save_png(OS.get_environment("APERCU"))
	print("ombres de %s : %d pièces, %d × %d texels, %.0f m de profondeur" % [id, found.size(), size.x, size.y, depth])
	parent.free()
