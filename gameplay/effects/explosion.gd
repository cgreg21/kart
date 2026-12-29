class_name Explosion
extends Node3D
## Effet bref et sans influence sur le jeu : éclair, bouffées, éclats et onde au sol. Se supprime seul.

const LIFE := 1.3
const FIRE := Color(1.0, 0.45, 0.1)


## Explosion avec boules de feu qui finissent en fumée.
static func blast(parent: Node, at: Vector3, up: Vector3, size: float = 1.0) -> void:
	_spawn(parent, at, up, FIRE, size, true)


## Éclaboussure ou éclatement d'une seule couleur : gelée, bouclier, boîte.
static func pop(parent: Node, at: Vector3, up: Vector3, color: Color, size: float = 0.7) -> void:
	_spawn(parent, at, up, color, size, false)


static func _spawn(parent: Node, at: Vector3, up: Vector3, color: Color, size: float, fiery: bool) -> void:
	var explosion := Explosion.new()
	explosion.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(explosion)
	explosion.global_transform = Transform3D(KartMath.align_up(Basis.IDENTITY, up), at)
	explosion._build(color, size, fiery)


func _build(color: Color, size: float, fiery: bool) -> void:
	var pale := color.lerp(Color.WHITE, 0.6)
	if fiery:
		add_child(_boom(size))
		var fire := _burst(Puffs.smoke_material(), 18, 0.85, 0.85 * size, 1.9, 5.5 * size, Puffs.gradient(
				[0.0, 0.12, 0.28, 0.5, 1.0], [Color(1, 0.97, 0.75), Color(1, 0.72, 0.15), Color(1.0, 0.4, 0.07), Color(0.3, 0.27, 0.27, 0.6), Color(0.4, 0.4, 0.42, 0)]))
		fire.color_initial_ramp = Puffs.gradient([0.0, 1.0], [Color.WHITE, Color(0.85, 0.6, 0.5)])
	else:
		_burst(Puffs.smoke_material(), 10, 0.5, 0.7 * size, 1.5, 4.5 * size, Puffs.gradient(
				[0.0, 0.5, 1.0], [pale, color, Color(color, 0)]))
	var shards := _burst(Puffs.glow_material(), 18, 0.6, 0.3 * size, 0.2, 13.0 * size, Puffs.gradient(
			[0.0, 0.4, 1.0], [Color.WHITE, pale, Color(color, 0)]))
	shards.gravity = -global_basis.y * 18.0
	var flash := _burst(Puffs.glow_material(), 1, 0.2, 6.0 * size, 1.4, 0.0, Puffs.gradient([0.0, 1.0], [pale, Color(color, 0)]))
	flash.position.y = 0.6
	_ring(color, 4.5 * size)
	get_tree().create_timer(LIFE, false).timeout.connect(queue_free)


func _boom(size: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = SoundBank.sound(&"explosion")
	player.bus = &"Effects"
	player.volume_db = SoundBank.SHOTS[&"explosion"] + linear_to_db(clampf(size, 0.3, 1.0))
	player.pitch_scale = randf_range(0.92, 1.08)
	player.unit_size = 9.0
	player.max_distance = KartAudio.HEARING * 1.5
	player.autoplay = true
	return player


func _burst(material: Material, amount: int, life: float, size: float, growth: float, speed: float, ramp: Gradient) -> CPUParticles3D:
	var particles := Puffs.emitter(material, amount, life, size, growth, ramp)
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.direction = Vector3.UP
	particles.spread = 85.0
	particles.initial_velocity_min = speed * 0.35
	particles.initial_velocity_max = speed
	particles.damping_min = speed * 1.2
	particles.damping_max = speed * 1.6
	particles.position.y = 0.4
	add_child(particles)
	particles.emitting = true
	return particles


func _ring(color: Color, radius: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_texture = Puffs.radial([0.0, 0.62, 0.86, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 0.1), Color.WHITE, Color(1, 1, 1, 0)])
	material.albedo_color = color.lerp(Color.WHITE, 0.3)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = plane
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.08
	add_child(ring)
	var tween := ring.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "scale", Vector3.ONE, 0.45).from(Vector3.ONE * 0.15)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.45)
