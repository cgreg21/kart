class_name ItemAura
extends Node3D
## Effets d'objets portés par un kart : palets en orbite, éclat de la Comète, voile du Fantôme et son vol, Aimant, nuage d'orage.
## Encre, poulpe, Ressort et souffle du Piment s'y ajoutent, ainsi que le Requin (SharkRide). Lit ItemController sans le modifier. Enfant de KartVisuals. Tout est caché, et rien n'est calculé, tant qu'aucun effet ne dure.

const ORBIT_RADIUS := 1.85
const ORBIT_SPEED := 5.5
const CLOUD_HEIGHT := 2.5
const MAGNET_HEIGHT := 2.15
const FLASH_TIME := 0.35
const STEAL_TIME := 0.7
## Anneaux qui remontent de la cible vers l'Aimant, et longueur sur laquelle ils s'étalent (m).
const RINGS := 6
const RING_SPAN := 16.0
## Le poulpe gonfle, arrose, puis disparaît (s).
const SQUIRT_TIME := 1.1
## Le ressort se détend sous le kart, puis se replie (s).
const COIL_TIME := 0.6

var _kart: KartController
## Temps (s) et images passés depuis la dernière mise à jour (RacingCameraRig.rhythm).
var _waited: float = 0.0
var _skipped: int = 0
var _items: ItemController
## Pièces du kart et du pilote -> matière d'origine.
var _skins: Dictionary[GeometryInstance3D, Material] = {}
var _pucks: Array[Node3D] = []
var _comet := ShaderMaterial.new()
var _stars: StarTrail
var _veils: Array[ShaderMaterial] = []
var _thief: Node3D
var _magnet: Node3D
var _rings: Array[MeshInstance3D] = []
var _cloud: Node3D
var _bolt: MeshInstance3D
var _time: float = randf() * 10.0
var _shining: bool = false
var _veiled: bool = false
var _flash: float = 0.0
var _theft: float = 0.0
var _victim: KartController
var _turned: float = 0.0
var _ink := ShaderMaterial.new()
var _stained: bool = false
var _squid: Node3D
var _spray: CPUParticles3D
var _squirt: float = 0.0
var _coil: Node3D
var _frost := ShaderMaterial.new()
var _frozen: bool = false
var _chips: CPUParticles3D
var _char := ShaderMaterial.new()
var _charred: bool = false
var _fumes: PuffTrail
var _flask: Node3D
var _drunk: float = 0.0
var _arrows: Node3D
## Requin : KartVisuals y lit si le kart est avalé, et où s'assoit le pilote.
var shark: SharkRide
var _chicks: Node3D
var _sands := ShaderMaterial.new()
var _slowed: bool = false
var _pepper: Node3D
var _breath: ExhaustJet


func _init(kart: KartController, items: ItemController, parts: Array[GeometryInstance3D]) -> void:
	_kart = kart
	_items = items
	for part: GeometryInstance3D in parts:
		_skins[part] = part.material_override
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i: int in ItemController.TRIO:
		_pucks.append(_hidden(ItemModels.instance(&"puck")))
	_comet.shader = preload("res://gameplay/effects/comet.gdshader")
	_stars = StarTrail.new(40)
	add_child(_stars)
	_thief = _hidden(ItemModels.instance(&"ghost"))
	_thief.top_level = true
	_magnet = _hidden(ItemModels.instance(&"magnet"))
	_magnet.position = Vector3(0, MAGNET_HEIGHT, -0.4) # Au-dessus du pilote : devant, le kart le cacherait.
	_magnet.rotation.x = 1.0 # Relevé : de dos, on voit le fer à cheval.
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.82
	hoop.outer_radius = 1.0
	hoop.rings = 20
	hoop.ring_segments = 6
	for i: int in RINGS:
		var ring := MeshInstance3D.new()
		ring.mesh = hoop
		ring.material_override = _glow(Color(1.0, 0.25, 0.25, 0.7) if i % 2 else Color(0.3, 0.6, 1.0, 0.7))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(_hidden(ring))
		ring.top_level = true
	_cloud = _hidden(ItemModels.instance(&"cloud"))
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _zigzag()
	_bolt.material_override = _glow(Color(1.0, 0.95, 0.5))
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hidden(_bolt)
	_ink.shader = preload("res://gameplay/effects/ink.gdshader")
	_squid = _hidden(ItemModels.instance(&"squid"))
	_squid.position = Vector3(0, MAGNET_HEIGHT - 0.35, -0.2)
	_spray = Puffs.emitter(Puffs.smoke_material(), 36, 0.7, 0.55, 1.6, Puffs.gradient(
			[0.0, 0.5, 1.0], [Color(0.3, 0.1, 0.5), Color(0.16, 0.05, 0.28), Color(0.12, 0.04, 0.2, 0)]))
	_spray.direction = Vector3(0, 0.75, -1)
	_spray.spread = 28.0
	_spray.initial_velocity_min = 7.0
	_spray.initial_velocity_max = 15.0
	_spray.gravity = Vector3(0, -14, 0)
	_spray.position = Vector3(0, MAGNET_HEIGHT + 0.1, -0.5)
	add_child(_spray)
	_coil = _hidden(ItemModels.instance(&"spring"))
	_coil.top_level = true
	_frost.shader = _ink.shader
	_frost.set_shader_parameter(&"tint", Color(0.5, 0.86, 1.0))
	_chips = Puffs.emitter(Puffs.solid_material(), 34, 0.45, 0.09, 0.4, Puffs.gradient([0.0, 1.0], [Color(0.95, 1.0, 1.0), Color(0.55, 0.85, 1.0)]))
	_chips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_chips.emission_box_extents = Vector3(0.65, 0.03, 0.15)
	_chips.position = Vector3(0, 0.08, 0.7)
	_chips.direction = Vector3(0, 0.8, 1.0)
	_chips.spread = 35.0
	_chips.initial_velocity_min = 2.0
	_chips.initial_velocity_max = 5.5
	add_child(_chips)
	_char.shader = _ink.shader
	_char.set_shader_parameter(&"tint", Color(0.05, 0.035, 0.03))
	_fumes = PuffTrail.new(44)
	add_child(_fumes)
	_flask = _hidden(ItemModels.instance(&"potion"))
	_arrows = _hidden(ItemModels.instance(&"swap"))
	_chicks = _hidden(ItemModels.instance(&"chicks"))
	_sands.shader = _ink.shader
	_sands.set_shader_parameter(&"tint", Color(1.0, 0.74, 0.3))
	_sands.set_shader_parameter(&"power", 0.6)
	_pepper = _hidden(ItemModels.instance(&"chili"))
	_breath = ExhaustJet.new(Vector3(0, 0.95, -0.85), 0.42)
	_breath.rotation.y = PI
	add_child(_breath)
	shark = SharkRide.new(_kart, _items)
	add_child(shark)


func _ready() -> void:
	_warm_up()
	_items.stolen.connect(func(victim: KartController) -> void:
		_victim = victim
		_theft = 1.0)
	_items.used.connect(func(kind: ItemCatalog.Kind) -> void:
		if kind == ItemCatalog.Kind.INK:
			_squirt = 1.0
		elif kind == ItemCatalog.Kind.GIANT:
			_drunk = 1.0)
	_items.swapped.connect(func() -> void:
		Explosion.burst(_kart.get_parent(), Explosion.Style.SWAP, _kart.global_position + _kart.up() * 0.5, _kart.up(), 1.0, _kart.velocity))
	_items.splashed.connect(func() -> void:
		Explosion.burst(_kart.get_parent(), Explosion.Style.INK, _kart.global_position + _kart.up() * 0.8, _kart.up(), 1.0, _kart.velocity))
	_items.struck_down.connect(func(_blocked: bool) -> void:
		_flash = 1.0
		# Juste derrière le kart : en son centre, le halo le couperait en deux.
		Explosion.burst(_kart.get_parent(), Explosion.Style.STORM, _kart.global_position - _kart.forward() * 1.5, _kart.up(), 1.0, _kart.velocity))


## Prépare les matières de la Comète, du Fantôme et du Sablier pendant le chargement : sinon, leur première utilisation figeait l'image.
func _warm_up() -> void:
	_make_veils()
	var spares: Array[GeometryInstance3D] = []
	for i: int in _skins.size():
		var part := _skins.keys()[i] as MeshInstance3D
		if part == null:
			continue
		for material: Material in [_veils[i], _comet, _ink, _frost, _char, _sands]:
			var spare := MeshInstance3D.new()
			spare.mesh = part.mesh
			spare.material_override = material
			spare.scale = Vector3.ONE * 0.001
			spare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(spare)
			spares.append(spare)
	var wind := Whirlwind.new() # Tornade.
	wind.scale = Vector3.ONE * 0.001
	add_child(wind)
	for sample: GeometryInstance3D in ItemFire.samples() + ItemIce.samples() + Explosion.samples() + [ItemHourglass.wall(false), ItemHourglass.wall(true)]:
		sample.scale = Vector3.ONE * 0.001
		add_child(sample)
		spares.append(sample)
	for i: int in 3:
		await get_tree().process_frame
	wind.queue_free()
	for spare: GeometryInstance3D in spares:
		spare.queue_free()


## Taille du kart selon les objets subis : foudroyé, Géant, ou aplati en galette.
func proportions() -> Vector3:
	var size := Vector3.ONE * _shrink() * _items.bulk()
	if _items.giant > 0.0: # Il grandit par à-coups.
		size *= 1.0 + 0.12 * sin((ItemController.GIANT.duration - _items.giant) * 38.0) * smoothstep(0.6, 0.2, ItemController.GIANT.duration - _items.giant)
	if _items.flat > 0.0:
		var pressed := smoothstep(0.0, 0.3, _items.flat)
		size *= Vector3(1.0 + 0.3 * pressed, lerpf(1.0, 0.24, pressed), 1.0 + 0.2 * pressed)
	return size


func _shrink() -> float:
	var left := _items.struck
	return lerpf(1.0, 0.62, smoothstep(0.0, 0.35, left) * smoothstep(0.0, 0.25, ItemController.STRUCK_TIME - left)) if left > 0.0 else 1.0


func _process(delta: float) -> void:
	_waited += delta
	_skipped += 1
	if _skipped < RacingCameraRig.rhythm(_kart):
		return
	delta = _waited
	_waited = 0.0
	_skipped = 0
	_time += delta
	_update_orbit(delta)
	_update_comet()
	_update_veil()
	_update_magnet()
	_update_coil()
	_update_swap()
	shark.animate(delta)
	_update_chicks()
	_update_pepper()
	_sow(delta)
	if _drunk > 0.0:
		_update_flask(delta)
	if _squirt > 0.0:
		_update_squid(delta)
	if _items.cloud > 0.0 or _flash > 0.0 or _cloud.visible:
		_update_cloud(delta)
	if _theft > 0.0:
		_update_theft(delta)


func _update_orbit(delta: float) -> void:
	if _items.orbit == 0 and not _pucks[0].visible:
		return
	_turned += delta * ORBIT_SPEED
	for i: int in _pucks.size():
		_pucks[i].visible = i < _items.orbit
		if _pucks[i].visible:
			var angle := _turned + TAU * i / _items.orbit
			_pucks[i].position = Vector3(cos(angle) * ORBIT_RADIUS, 0.5 + 0.06 * sin(_time * 5.0 + i * 2.0), -sin(angle) * ORBIT_RADIUS)
			_pucks[i].rotation.y = _time * 12.0


## Étoiles de la Comète, fumée du kart brûlé, langues de feu au bout du souffle : ce qui reste derrière dans le monde.
func _sow(delta: float) -> void:
	var frame := _kart.global_transform
	var up := _kart.up()
	if _shining:
		for i: int in _stars.due(34.0, delta):
			var own := Vector3(randf_range(-2.4, 2.4), randf_range(1.0, 4.0), randf_range(0.0, 3.0))
			_stars.throw(frame * Vector3(randf_range(-0.6, 0.6), 0.7, 0.8), up, frame.basis * own + _kart.velocity * 0.6, randf_range(0.22, 0.4), 0.7, Color.from_hsv(randf(), 0.6, 1.0))
	if _charred:
		for i: int in _fumes.due(40.0, delta):
			_fumes.puff(frame * Vector3(randf_range(-0.4, 0.4), 0.6, randf_range(-0.2, 0.8)), up, up * randf_range(0.6, 1.2) + _kart.velocity * 0.3, randf_range(0.3, 0.5), 0.8, Explosion.SOOT, 0.42 * randf())
	if _breath.lit:
		for i: int in _fumes.due(26.0, delta):
			var life := randf_range(0.26, 0.4)
			_fumes.puff(frame * Vector3(randf_range(-0.12, 0.12), 0.95, -1.7), up, (_kart.velocity + frame.basis * Vector3(randf_range(-1.5, 1.5), randf_range(-0.5, 1.5), -7.0)) * life, randf_range(0.16, 0.3), life, Explosion.SOOT, 1.0)
	_stars.animate(delta)
	_fumes.animate(delta)
	_breath.animate(delta, _kart.yaw_rate)


func _update_comet() -> void:
	var shining := _items.comet > 0.0
	var stained := _items.inked > 0.0 and not shining
	var charred := _items.singed > 0.0 and not shining and not stained
	var frozen := _items.slippery > 0.0 and not shining and not stained and not charred
	var slowed := _items.bogged > 0.0 and not shining and not stained and not charred and not frozen
	if charred != _charred or shining != _shining or stained != _stained or frozen != _frozen or slowed != _slowed:
		_charred = charred
		_frozen = frozen
		_slowed = slowed
		_shining = shining
		_stained = stained
		for part: GeometryInstance3D in _skins:
			part.material_overlay = _comet if shining else (_ink if stained else (_char if charred else (_frost if frozen else (_sands if slowed else null))))
	_chips.emitting = _items.slippery > 0.0 and _kart.grounded and absf(_kart.forward_speed) > 4.0
	if _chips.emitting:
		_chips.gravity = _kart.up() * -16.0
	if charred:
		_char.set_shader_parameter(&"power", 0.85 * smoothstep(0.0, 1.0, _items.singed))
	if frozen:
		_frost.set_shader_parameter(&"power", 0.75 * smoothstep(0.0, ItemController.SLIP_TIME, _items.slippery))
	if stained:
		_ink.set_shader_parameter(&"power", smoothstep(0.0, 1.5, _items.inked) * smoothstep(-0.05, 0.15, ItemController.INK_TIME - _items.inked))
	if shining: # Clignote pendant la dernière seconde.
		_comet.set_shader_parameter(&"power", 1.0 if _items.comet > 1.0 else 0.55 + 0.45 * sin(_items.comet * 26.0))


func _update_veil() -> void:
	var veiled := _items.ghost > 0.0
	if veiled != _veiled:
		_veiled = veiled
		var i := 0
		for part: GeometryInstance3D in _skins:
			if veiled:
				_skins[part] = part.material_override # Habillée entre-temps par SunShade.
			part.material_override = _veils[i] if veiled else _skins[part]
			i += 1
	if veiled:
		var power := smoothstep(0.0, 0.5, _items.ghost) * smoothstep(0.0, 0.3, ItemController.GHOST_TIME - _items.ghost)
		for veil: ShaderMaterial in _veils:
			veil.set_shader_parameter(&"power", power)


func _make_veils() -> void:
	for part: GeometryInstance3D in _skins:
		var veil := ShaderMaterial.new()
		veil.shader = preload("res://gameplay/effects/ghost.gdshader")
		var skin := part.material_override as ShaderMaterial
		if skin:
			veil.set_shader_parameter(&"couleur", skin.get_shader_parameter(&"couleur"))
		_veils.append(veil)


func _update_magnet() -> void:
	var pulling := _items.magnet > 0.0
	if not pulling and not _magnet.visible:
		return
	_magnet.visible = pulling
	var since := ItemController.MAGNET.duration - _items.magnet
	_magnet.scale = Vector3.ONE * smoothstep(0.0, 0.15, since) * smoothstep(0.0, 0.15, _items.magnet) * (1.0 + 0.05 * sin(_time * 40.0)) + Vector3.ONE * 0.01
	var target := _items.magnet_target
	var from := _magnet.global_position
	var gap := (target.get_global_transform_interpolated().origin + target.up() * 0.6 - from) if target else Vector3.ZERO
	var span := minf(gap.length(), RING_SPAN)
	for i: int in _rings.size():
		_rings[i].visible = pulling and target != null and span > 1.5
		if not _rings[i].visible:
			continue
		var t := fposmod(float(i) / RINGS - _time * 1.6, 1.0) # Ils viennent vers le kart.
		var ahead := gap.normalized()
		var aside := ahead.cross(_kart.up()).normalized()
		var width := lerpf(0.35, 1.25, t) * smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.85, t)
		_rings[i].global_transform = Transform3D(Basis(aside, ahead, aside.cross(ahead)).scaled(Vector3.ONE * maxf(width, 0.01)), from + ahead * span * t)


## Le poulpe aspire, joues gonflées, puis se vide par saccades.
func _update_squid(delta: float) -> void:
	_squirt = maxf(_squirt - delta / SQUIRT_TIME, 0.0)
	var t := 1.0 - _squirt
	_squid.visible = _squirt > 0.0
	var shown := smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.85, t)
	var swell := 0.35 * smoothstep(0.05, 0.3, t) * smoothstep(0.75, 0.33, t)
	var jolt := 0.12 * sin(t * 60.0) * smoothstep(0.33, 0.4, t) * smoothstep(0.85, 0.6, t)
	_squid.scale = Vector3(1.0 + swell + jolt, 1.0 + swell * 0.5 - jolt * 1.4, 1.0 + swell + jolt) * maxf(shown, 0.01) * 0.95
	_spray.emitting = t > 0.33 and t < 0.75


## Poussins autour de la tête de qui a le vertige.
func _update_chicks() -> void:
	var left := _items.dizzy
	if left <= 0.0 and not _chicks.visible:
		return
	if left > 0.0 and not _chicks.visible:
		Explosion.burst(_kart.get_parent(), Explosion.Style.FEATHERS, _kart.global_position + _kart.up() * 1.9, _kart.up(), 1.0, _kart.velocity)
	_chicks.visible = left > 0.0
	_chicks.scale = Vector3.ONE * (1.15 * smoothstep(0.0, 0.25, left) * smoothstep(ItemController.DIZZY_TIME, ItemController.DIZZY_TIME - 0.2, left) + 0.01)
	_chicks.position = Vector3(0, 1.85 + 0.05 * sin(_time * 9.0), 0.1)
	_chicks.rotation = Vector3(0.1 * sin(_time * 3.0), _time * 4.5, 0.1 * cos(_time * 3.0))


## Le piment tombe dans la bouche du pilote, qui souffle aussitôt le feu devant lui.
func _update_pepper() -> void:
	var left := _items.spicy
	if left <= 0.0 and not _breath.lit and not _pepper.visible:
		return
	var since := ItemController.PEPPER.duration - left
	_pepper.visible = left > 0.0 and since < 0.3
	_pepper.position = Vector3(0, lerpf(2.1, 1.15, smoothstep(0.08, 0.3, since)), -0.3)
	_pepper.scale = Vector3.ONE * (0.8 * smoothstep(0.0, 0.08, since) * smoothstep(0.32, 0.2, since) + 0.01)
	if left > 0.0 and since > 0.25:
		_breath.blow(Explosion.FIRE, 2.1)
	else:
		_breath.feed(null)


## La fiole se vide au-dessus du pilote, puis le kart grandit.
func _update_flask(delta: float) -> void:
	_drunk = maxf(_drunk - delta / 0.5, 0.0)
	var t := 1.0 - _drunk
	_flask.visible = _drunk > 0.0
	_flask.position = Vector3(0, 2.0, -0.15)
	_flask.rotation.x = lerpf(0.3, -2.3, smoothstep(0.1, 0.45, t))
	_flask.scale = Vector3.ONE * 0.75 * smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.8, t) + Vector3.ONE * 0.01


## Les flèches tournent de plus en plus vite au-dessus des deux karts qui vont permuter.
func _update_swap() -> void:
	var left := _items.swapping
	if left <= 0.0 and not _arrows.visible:
		return
	_arrows.visible = left > 0.0
	var t := 1.0 - left / ItemController.SWAP_DELAY
	_arrows.position = Vector3(0, lerpf(2.6, 1.0, t * t), 0)
	_arrows.rotation.y = -14.0 * t * t
	_arrows.scale = Vector3.ONE * lerpf(1.3, 3.2, t) * smoothstep(0.0, 0.15, t) + Vector3.ONE * 0.01


## Il s'étire entre la route et le kart, puis se replie sous lui.
func _update_coil() -> void:
	var since := ItemController.SPRING_TIME - _items.spring
	var shown := _items.spring > 0.0 and since < COIL_TIME
	if not shown and not _coil.visible:
		return
	_coil.visible = shown
	if not shown:
		return
	var up := _kart.up()
	var high := _kart.probe.height if _kart.probe.hit else 1.7
	var length := clampf(high, 0.12, 1.7) * smoothstep(COIL_TIME, COIL_TIME * 0.55, since) + 0.05
	var at := _kart.get_global_transform_interpolated()
	_coil.global_transform = Transform3D(at.basis * Basis.from_scale(Vector3(1.15, length, 1.15)), at.origin - up * (length - 0.15))


## Le nuage enfle au-dessus de la tête, suit le kart avec un temps de retard, puis frappe.
func _update_cloud(delta: float) -> void:
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	var grown := smoothstep(ItemController.STORM_DELAY, ItemController.STORM_DELAY * 0.5, _items.cloud) if _items.cloud > 0.0 else smoothstep(0.0, 0.6, _flash)
	_cloud.visible = grown > 0.0
	var tremble := 0.06 * sin(_time * 60.0) * grown
	_cloud.position = Vector3(tremble, CLOUD_HEIGHT + 0.08 * sin(_time * 7.0), 0)
	_cloud.scale = Vector3.ONE * maxf(grown, 0.01) * 1.25
	_bolt.visible = _flash > 0.25 and fmod(_flash, 0.3) > 0.1 # Deux éclats.
	_bolt.position.y = 0.1
	_bolt.rotation.y = roundf(_flash * 4.0) * 1.9


## Le revenant part de la victime, l'objet sous le bras, et rejoint son maître.
func _update_theft(delta: float) -> void:
	_theft = maxf(_theft - delta / STEAL_TIME, 0.0)
	_thief.visible = _theft > 0.0 and is_instance_valid(_victim)
	if not _thief.visible:
		return
	var t := smoothstep(1.0, 0.0, _theft)
	var from := _victim.get_global_transform_interpolated().origin
	var to := global_position
	var at := from.lerp(to, t) + _kart.up() * (1.1 + 1.6 * sin(t * PI))
	var way := (to - from).slide(_kart.up())
	var frame := Basis.looking_at(way if way.length() > 0.5 else _kart.forward(), _kart.up())
	_thief.global_transform = Transform3D((frame * Basis(Vector3.BACK, 0.3 * sin(_time * 14.0))).scaled(Vector3.ONE * (0.4 + sin(t * PI))), at)


func _hidden(node: Node3D) -> Node3D:
	node.visible = false
	add_child(node)
	return node


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


## Éclair de bande dessinée, du nuage jusqu'au kart : deux lames croisées, visibles de partout.
static func _zigzag() -> ArrayMesh:
	const LINE: Array[Vector2] = [Vector2(0.1, 2.7), Vector2(-0.38, 1.75), Vector2(0.12, 1.85), Vector2(-0.28, 0.9), Vector2(0.2, 1.0), Vector2(0.0, 0.0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for i: int in LINE.size() - 1:
			var wide := [lerpf(0.3, 0.03, float(i) / LINE.size()), lerpf(0.3, 0.03, float(i + 1) / LINE.size())]
			var corners: Array[Vector3] = []
			for k: int in 2:
				for way: float in [-1.0, 1.0]:
					corners.append(side * (LINE[i + k].x + way * wide[k]) + Vector3.UP * LINE[i + k].y)
			for index: int in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(corners[index])
	return tool.commit()
