class_name Puffs
## Particules partagées par les effets : bouffées opaques (fumée, feu) et lueurs additives (flammes, étincelles).

static var _smoke: StandardMaterial3D
static var _glow: StandardMaterial3D
static var _bubble: StandardMaterial3D
static var _solid: StandardMaterial3D


static func smoke_material() -> StandardMaterial3D:
	if _smoke == null:
		_smoke = _material(ImageTexture.create_from_image(_puff_image()))
	return _smoke


static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = _material(radial([0.0, 0.3, 1.0], [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]))
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return _glow


static func bubble_material() -> StandardMaterial3D:
	if _bubble == null:
		_bubble = _material(ImageTexture.create_from_image(_bubble_image()))
		_bubble.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED # Le reflet reste en haut à gauche.
	return _bubble


## Bulle : paroi mince, reflet du soleil et son renvoi du côté opposé.
static func _bubble_image() -> Image:
	const SIZE := 64
	var image := Image.create(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var at := Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE
			var r := at.length()
			var shell := smoothstep(0.55, 0.9, r) * smoothstep(1.0, 0.92, r)
			var shine := smoothstep(0.32, 0.1, at.distance_to(Vector2(-0.36, -0.42)))
			var back := shell * smoothstep(0.2, 0.9, at.normalized().dot(Vector2(0.6, 0.8)))
			var alpha := clampf(0.12 * smoothstep(1.0, 0.92, r) + 0.6 * shell + shine + 0.35 * back, 0.0, 1.0)
			image.set_pixel(x, y, Color(Color(0.68, 0.9, 1.0).lerp(Color.WHITE, maxf(shine, back)), alpha))
	image.generate_mipmaps()
	return image


## Brins d'herbe et grains : opaques, éclairés comme le sol.
static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = _material(null)
		_solid.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _solid


## Dégradé du centre vers le bord.
static func radial(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = gradient(offsets, colors)
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


static func gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> Gradient:
	var result := Gradient.new()
	result.offsets = offsets
	result.colors = colors
	return result


## Émetteur éteint. `growth` : taille à la fin rapportée à celle du départ.
static func emitter(material: Material, amount: int, life: float, size: float, growth: float, ramp: Gradient) -> CPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	var scale := Curve.new()
	scale.max_value = maxf(growth, 1.0)
	scale.add_point(Vector2(0, 1))
	scale.add_point(Vector2(1, growth))
	var particles := CPUParticles3D.new()
	particles.mesh = quad
	particles.amount = amount
	particles.lifetime = life
	particles.scale_amount_curve = scale
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.2
	particles.color_ramp = ramp
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.gravity = Vector3.ZERO
	particles.local_coords = false
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


static func _material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	return material


## Nuage irrégulier : un disque rongé et ombré par du bruit.
static func _puff_image() -> Image:
	const SIZE := 64
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var at := Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE
			var billow := noise.get_noise_2d(x, y)
			var body := 1.0 - at.length() + billow * 0.7
			var light := clampf(0.88 + billow * 0.5 - at.y * 0.08, 0.0, 1.0)
			image.set_pixel(x, y, Color(light, light, light, smoothstep(0.05, 0.6, body) * smoothstep(1.0, 0.75, at.length())))
	image.generate_mipmaps()
	return image
