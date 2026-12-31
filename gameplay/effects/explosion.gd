class_name Explosion
extends Node3D
## Effet bref et sans influence sur le jeu : ce que laisse un objet qui éclate ou qui touche. Chaque genre a sa recette (_build), à partir des mêmes
## pièces : nuages en volume, débris qui rebondissent, traits lumineux, onde au sol, éclat, marque sur la route. Tout le mouvement est calculé
## par la carte graphique d'après le temps écoulé. Se supprime seul.

enum Style { BOMB, PUCK, HORNET, JELLY, INK, SNOW, BOX, GOLD_BOX, MIMIC, ANVIL, BOOMERANG, WAVE, BUBBLE, SWAP, STORM, CHILI, FEATHERS, SPLASH }
enum Chunk { SHARD, CUBE, PLANK, STONE, BLOB, STAR, PAPER, FEATHER, FANG }
## Façon de voler des débris : voir debris.gdshader.
enum Manner { BOUNCE, SPLAT, FLOAT }

## Durée du plus long effet (s) : les marques sur la route.
const LONGEST := 4.0
const FIRE := Color(1.0, 0.5, 0.12)
const SOOT := Color(0.2, 0.18, 0.18)
const DUST := Color(0.78, 0.72, 0.64)
const WHITE := Color(1.0, 1.0, 1.0)
const DARK := Color(0.1, 0.09, 0.11)

static var _shaders: Dictionary[StringName, ShaderMaterial] = {}
static var _meshes: Dictionary[StringName, Mesh] = {}

## Élan donné aux débris (m/s, dans le repère de la route) : celui du kart qui a causé le choc.
var _push := Vector3.ZERO
var _size: float = 1.0
## Hauteur du choc au-dessus de la route.
var _high: float = 0.0
var _clock: float = 0.0
var _life: float = 0.5
var _seed: float = randf()
## Pièces dont la matière suit l'horloge : `now` seul, ou `state` avec durée et taille.
var _timed: Array[GeometryInstance3D] = []
var _paced: Dictionary[GeometryInstance3D, Vector3] = {}


## `push` : vitesse du kart touché ou passé, pour que les débris l'accompagnent un peu.
static func burst(parent: Node, style: Style, at: Vector3, up: Vector3, size: float = 1.0, push: Vector3 = Vector3.ZERO) -> void:
	var explosion := Explosion.new()
	explosion.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(explosion)
	explosion._settle(at, up)
	explosion._size = size
	explosion._push = push * explosion.global_basis * 0.55
	explosion._build(style)
	explosion._process(0.0)


## L'objet `item` est détruit : il éclate à sa manière.
static func shatter(item: Node3D, up: Vector3, size: float = 0.8) -> void:
	var style := Style.PUCK
	if item is ItemTrap:
		style = Style.JELLY
	elif item is ItemMimic:
		style = Style.MIMIC
	elif item is ItemSnowball or item is ItemIce:
		style = Style.SNOW
	elif item is ItemBoomerang:
		style = Style.BOOMERANG
	elif item is ItemBomb or item is ItemFire:
		style = Style.CHILI
	elif item is ItemAnvil:
		style = Style.ANVIL
	elif item is ItemProjectile and (item as ItemProjectile).is_hornet():
		style = Style.HORNET
	burst(item.get_parent(), style, item.global_position, up, size)


## Une pièce de chaque matière, à montrer pendant le chargement pour que le premier choc ne fige pas l'image.
static func samples() -> Array[GeometryInstance3D]:
	var explosion := Explosion.new()
	explosion._billows(1, 0.1, 0.1, 1.0, 1.0, SOOT)
	explosion._debris(Chunk.CUBE, 1, 0.1, 0.1, [WHITE])
	explosion._shock(0.1, WHITE)
	explosion._flash(0.1, WHITE)
	explosion._mark(0.1, false)
	explosion._streaks(1, 0.1, WHITE, 0.1)
	explosion._clock = 0.05
	explosion._process(0.0)
	var result: Array[GeometryInstance3D] = []
	for part: Node in explosion.get_children():
		explosion.remove_child(part)
		result.append(part as GeometryInstance3D)
	explosion.free()
	return result


func _process(delta: float) -> void:
	_clock += delta
	for part: GeometryInstance3D in _timed:
		part.set_instance_shader_parameter(&"now", _clock)
	for part: GeometryInstance3D in _paced:
		var pace := _paced[part]
		part.visible = _clock < pace.x
		part.set_instance_shader_parameter(&"state", Vector4(_clock, pace.x, pace.y, pace.z))
	if _clock > _life:
		queue_free()


## Se pose sur la route, sous le choc ; au-dessus du vide, les débris tombent sans la rencontrer.
func _settle(at: Vector3, up: Vector3) -> void:
	global_transform = Transform3D(KartMath.align_up(Basis.IDENTITY, up).orthonormalized(), at)
	var road := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + up * 0.6, at - up * 5.0, KartController.LAYER_TRACK))
	if road:
		global_transform = Transform3D(KartMath.align_up(Basis.IDENTITY, road.normal).orthonormalized(), road.position)
		_high = maxf((at - global_position).dot(global_basis.y), 0.0)
	else:
		_high = 30.0
		global_position -= up * _high


func _build(style: Style) -> void:
	var s := _size
	match style:
		Style.BOMB: # Le souffle : l'onde s'arrête à sa portée réelle.
			_boom(1.0)
			_flash(8.0 * s, FIRE)
			_billows(7, 1.5 * s, 1.5 * s, 1.0, 1.0, SOOT, 1.0, 0.25)
			_billows(12, 3.1 * s, 0.9 * s, 0.85, 1.0, SOOT, 0.35, 0.0)
			_billows(4, 0.9 * s, 1.1 * s, 1.25, 0.75, SOOT, 2.2, 0.35)
			_debris(Chunk.STONE, 10, 0.32 * s, 9.0, [DARK, Color(0.25, 0.24, 0.26), Color(0.85, 0.16, 0.1)])
			_streaks(26, 15.0 * s, FIRE, 0.12)
			_shock(ItemBomb.BLAST_RADIUS * s, Color(1.0, 0.72, 0.35), 0.5)
			_mark(3.2 * s, false)
		Style.PUCK:
			var green := ItemCatalog.COLORS[ItemCatalog.Kind.PUCK]
			_boom(s * 0.7)
			_flash(3.6 * s, green)
			_billows(5, 0.9 * s, 0.5 * s, 0.5, 0.0, green.lerp(WHITE, 0.6), 0.5)
			_debris(Chunk.SHARD, 12, 0.38 * s, 7.5, [green, green.darkened(0.35), Color(0.97, 1.0, 0.95)], Manner.BOUNCE, Vector2(0.25, 0.25))
			_streaks(14, 11.0 * s, green, 0.08)
			_shock(2.6 * s, green, 0.35)
		Style.HORNET: # Une petite charge, et sa carapace rayée.
			var yellow := ItemCatalog.COLORS[ItemCatalog.Kind.HORNET]
			_boom(s)
			_flash(5.0 * s, yellow)
			_billows(8, 1.5 * s, 0.8 * s, 0.8, 0.9, SOOT, 0.9, 0.1)
			_debris(Chunk.STONE, 12, 0.32 * s, 8.5, [yellow, DARK, yellow, Color(0.8, 0.93, 1.0)], Manner.BOUNCE, Vector2(0.3, 0.15))
			_streaks(18, 13.0 * s, yellow, 0.09)
			_shock(3.6 * s, yellow, 0.4)
			_mark(1.6 * s, false)
		Style.JELLY:
			_splat(ItemCatalog.COLORS[ItemCatalog.Kind.JELLY], s)
		Style.INK:
			_splat(Color(0.13, 0.045, 0.24), s)
		Style.SNOW:
			var cold := ItemCatalog.COLORS[ItemCatalog.Kind.SNOWBALL]
			_flash(3.4 * s, cold)
			_billows(13, 1.7 * s, 0.62 * s, 0.75, 0.0, Color(0.93, 0.97, 1.0), 0.7, 0.05)
			_debris(Chunk.STONE, 14, 0.38 * s, 6.5, [WHITE, Color(0.85, 0.94, 1.0)], Manner.BOUNCE, Vector2(0.9, 0.12))
			_debris(Chunk.SHARD, 8, 0.32 * s, 8.0, [Color(0.6, 0.88, 1.0), Color(0.8, 0.96, 1.0)], Manner.BOUNCE, Vector2(0.1, 0.3))
			_shock(2.8 * s, cold, 0.4)
		Style.BOX:
			_unwrap(Color(0.25, 0.65, 1.0), [Color(0.35, 0.75, 1.0), Color(1.0, 0.85, 0.25), Color(1.0, 0.4, 0.55), WHITE], s)
		Style.GOLD_BOX:
			_unwrap(Color(1.0, 0.72, 0.2), [Color(1.0, 0.75, 0.25), Color(1.0, 0.93, 0.6), Color(0.35, 0.75, 1.0), WHITE], s)
		Style.MIMIC:
			var purple := ItemCatalog.COLORS[ItemCatalog.Kind.MIMIC]
			_flash(4.4 * s, purple)
			_billows(8, 1.3 * s, 0.7 * s, 0.8, 0.0, Color(0.42, 0.14, 0.42), 1.0)
			_debris(Chunk.PLANK, 10, 0.54 * s, 7.5, [purple, purple.darkened(0.4), Color(0.3, 0.1, 0.35)])
			_debris(Chunk.FANG, 8, 0.38 * s, 7.0, [Color(1.0, 0.97, 0.88)], Manner.BOUNCE, Vector2(0.3, 0.12))
			_shock(2.8 * s, purple, 0.4)
		Style.ANVIL: # Pas de feu : du bitume fendu et de la poussière chassée à ras de terre.
			_boom(1.0)
			_flash(4.6 * s, Color(0.85, 0.9, 1.0))
			_billows(17, 3.3 * s, 0.7 * s, 0.85, 0.0, DUST, 0.35, 0.0)
			_debris(Chunk.STONE, 16, 0.38 * s, 8.0, [Color(0.2, 0.2, 0.22), Color(0.32, 0.31, 0.33), Color(0.45, 0.43, 0.42)], Manner.BOUNCE, Vector2(0.95, 0.0))
			_streaks(14, 11.0 * s, Color(1.0, 0.8, 0.4), 0.07)
			_shock(4.6 * s, Color(0.95, 0.9, 0.82), 0.45)
			_mark(3.4 * s, true)
		Style.BOOMERANG:
			var orange := ItemCatalog.COLORS[ItemCatalog.Kind.BOOMERANG]
			_flash(4.0 * s, orange)
			_debris(Chunk.STAR, 6, 0.48 * s, 6.0, [Color(1.0, 0.9, 0.3), orange], Manner.BOUNCE, Vector2(0.4, 0.5))
			_streaks(16, 12.0 * s, orange, 0.09)
			_billows(4, 0.8 * s, 0.4 * s, 0.4, 0.0, Color(1.0, 0.93, 0.82), 0.3)
		Style.WAVE:
			_flash(5.0 * s, WHITE)
			_shock(ItemController.WAVE_RADIUS * s, Color(1.0, 0.95, 0.85), 0.5)
			_billows(28, 5.5 * s, 0.24 * s, 0.45, 0.0, Color(1.0, 0.98, 0.94), 0.3, 0.0)
			_streaks(28, 18.0 * s, Color(1.0, 0.9, 0.65), 0.1)
		Style.BUBBLE:
			var blue := ItemCatalog.COLORS[ItemCatalog.Kind.BUBBLE]
			_shock(2.2 * s, blue, 0.35)
			_debris(Chunk.BLOB, 12, 0.13 * s, 5.0, [blue, Color(0.8, 0.95, 1.0)], Manner.SPLAT, Vector2(0.05, 0.35), 0.8)
		Style.SWAP:
			var teal := ItemCatalog.COLORS[ItemCatalog.Kind.SWAP]
			_flash(4.4 * s, teal)
			_billows(8, 1.2 * s, 0.55 * s, 0.55, 0.0, Color(0.75, 1.0, 0.96), 1.2, 0.1)
			_debris(Chunk.STAR, 10, 0.38 * s, 5.5, [teal, WHITE, Color(1.0, 0.85, 0.3)], Manner.BOUNCE, Vector2(0.4, 0.5))
			_shock(3.0 * s, teal, 0.45)
		Style.STORM:
			var pale := Color(1.0, 0.92, 0.45)
			_flash(6.0 * s, pale)
			_streaks(30, 14.0 * s, pale, 0.08)
			_billows(6, 1.1 * s, 0.55 * s, 0.8, 0.0, SOOT, 1.3, 0.0)
			_shock(3.6 * s, pale, 0.35)
			_mark(1.7 * s, false)
		Style.CHILI:
			_flash(3.4 * s, FIRE)
			_billows(8, 1.0 * s, 0.6 * s, 0.75, 1.0, SOOT, 1.4, 0.1)
			_streaks(16, 9.0 * s, FIRE, 0.08)
			_shock(2.4 * s, FIRE, 0.35)
		Style.SPLASH: # Le Requin fend la route comme de l'eau.
			_billows(14, 1.7 * s, 0.36 * s, 0.5, 0.0, Color(0.8, 0.94, 1.0), 1.5, 0.05)
			_debris(Chunk.BLOB, 34, 0.15 * s, 8.0, [Color(0.35, 0.72, 1.0), Color(0.7, 0.9, 1.0), WHITE], Manner.SPLAT, Vector2(0.1, 0.25), 1.0)
			_shock(3.4 * s, Color(0.8, 0.95, 1.0), 0.5)
		Style.FEATHERS:
			_debris(Chunk.FEATHER, 14, 0.48 * s, 5.5, [Color(1.0, 0.85, 0.25), Color(1.0, 0.94, 0.6), WHITE], Manner.FLOAT, Vector2(0.9, 0.12), 1.5)


## Gelée ou encre : des gouttes qui s'écrasent en flaques luisantes.
func _splat(color: Color, s: float) -> void:
	_flash(3.0 * s, color.lerp(WHITE, 0.25))
	_debris(Chunk.BLOB, 10, 0.42 * s, 5.0, [color, color.lightened(0.15)], Manner.SPLAT, Vector2(0.18, 0.1), 1.6)
	_debris(Chunk.BLOB, 18, 0.2 * s, 7.5, [color, color.lightened(0.25)], Manner.SPLAT, Vector2(0.18, 0.1), 1.3)
	_shock(2.4 * s, color.lerp(WHITE, 0.2), 0.4)


## Caisse ouverte : ses pans de verre et une poignée de confettis.
func _unwrap(glass: Color, colors: Array[Color], s: float) -> void:
	_flash(3.0 * s, glass)
	_debris(Chunk.SHARD, 10, 0.42 * s, 6.0, [glass, glass.lightened(0.4)], Manner.BOUNCE, Vector2(0.08, 0.3), 0.9)
	_debris(Chunk.PAPER, 26, 0.15 * s, 7.0, colors, Manner.FLOAT, Vector2(0.7, 0.3), 1.2)
	_debris(Chunk.STAR, 4, 0.42 * s, 5.0, [Color(1.0, 0.88, 0.3)], Manner.BOUNCE, Vector2(0.4, 0.5), 0.9)


## Boules de fumée, brûlantes au départ si `heat` vaut 1. `lift` : montée finale ; `dome` : 0 à ras de terre, 1 vers le ciel ; `reach` : chemin parcouru.
func _billows(count: int, reach: float, radius: float, life: float, heat: float, color: Color, lift: float = 0.8, dome: float = 0.15) -> void:
	var cloud := _swarm(&"billow", shape(&"ball"), count)
	for i: int in count:
		var angle := TAU * (i + randf_range(-0.3, 0.3)) / count
		var way := Vector3(cos(angle), dome + randf_range(0.0, 0.5) * minf(lift, 1.0), sin(angle)) * reach * randf_range(0.65, 1.1)
		var own := radius * randf_range(0.7, 1.15)
		cloud.multimesh.set_instance_transform(i, Transform3D(Basis(way + _push * 0.12, Vector3.UP * own, Vector3.BACK), Vector3(0, minf(_high, 1.5) * 0.7 + own * 0.45, 0)))
		cloud.multimesh.set_instance_color(i, color.lightened(randf() * 0.12).srgb_to_linear())
		cloud.multimesh.set_instance_custom_data(i, Color(randf() * 0.07, life * randf_range(0.75, 1.0), randf(), heat))
	cloud.set_instance_shader_parameter(&"rise", lift)
	_outlive(life + 0.1)


func _debris(chunk: Chunk, count: int, size: float, speed: float, colors: Array[Color], manner: Manner = Manner.BOUNCE, look: Vector2 = Vector2(0.55, 0.08), life: float = 1.1) -> void:
	var pieces := _swarm(&"debris", _chunk(chunk), count)
	for i: int in count:
		var angle := TAU * (i + randf_range(-0.4, 0.4)) / count
		var climb := randf_range(0.45, 1.25)
		var own := Vector3(cos(angle), climb, sin(angle)).normalized() * speed * randf_range(0.55, 1.1) + _push
		var axis := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1) + 0.01).normalized() * randf_range(5.0, 16.0)
		var from := Vector3(cos(angle) * size, _high, sin(angle) * size)
		pieces.multimesh.set_instance_transform(i, Transform3D(Basis(own, Vector3.UP * size * randf_range(0.6, 1.25), axis), from))
		pieces.multimesh.set_instance_color(i, colors[i % colors.size()].srgb_to_linear())
		pieces.multimesh.set_instance_custom_data(i, Color(life * randf_range(0.7, 1.0), _high, randf(), 0.0))
	pieces.set_instance_shader_parameter(&"manner", float(manner))
	pieces.set_instance_shader_parameter(&"look", look)
	_outlive(life)


## Mêmes traits que les étincelles du dérapage, en plus longs.
func _streaks(count: int, speed: float, color: Color, width: float) -> void:
	var lines := _swarm(&"drift_sparks", shape(&"quad"), count)
	for i: int in count:
		var angle := TAU * randf()
		var own := Vector3(cos(angle), randf_range(0.1, 1.3), sin(angle)).normalized() * speed * randf_range(0.5, 1.0)
		lines.multimesh.set_instance_transform(i, Transform3D(Basis(_push, Vector3.UP, own), Vector3(0, _high, 0) + own * 0.03))
		lines.multimesh.set_instance_color(i, color)
		lines.multimesh.set_instance_custom_data(i, Color(0.0, randf_range(0.25, 0.6), _high, width * randf_range(0.6, 1.1)))
	lines.set_instance_shader_parameter(&"longest", 1.1)
	_outlive(0.6)


## Onde qui court sur la route jusqu'à `radius`.
func _shock(radius: float, color: Color, life: float = 0.45) -> void:
	if _high < 4.0:
		_pace(&"shock_wave", shape(&"collar"), life, radius, color).position.y = 0.05


func _flash(width: float, color: Color) -> void:
	_pace(&"flash", shape(&"quad"), 0.13, width * 0.5, color).position.y = _high + 0.3


## Suie, ou bitume fendu.
func _mark(radius: float, split: bool) -> void:
	if _high < 4.0:
		var mark := _pace(&"road_mark", shape(&"plane"), LONGEST, 1.0 if split else 0.0, WHITE)
		mark.scale = Vector3.ONE * radius
		mark.position.y = 0.035


func _pace(shader: StringName, form: Mesh, life: float, amount: float, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = form
	_dress(part, shader)
	if shader != &"road_mark":
		part.set_instance_shader_parameter(&"tint", color)
	_paced[part] = Vector3(life, amount, _seed)
	_outlive(life)
	return part


func _swarm(shader: StringName, form: Mesh, count: int) -> MultiMeshInstance3D:
	var swarm := MultiMeshInstance3D.new()
	swarm.multimesh = MultiMesh.new()
	swarm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	swarm.multimesh.use_colors = true
	swarm.multimesh.use_custom_data = true
	swarm.multimesh.mesh = form
	swarm.multimesh.instance_count = count
	_dress(swarm, shader)
	_timed.append(swarm)
	return swarm


func _dress(part: GeometryInstance3D, shader: StringName) -> void:
	part.material_override = matter(shader)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0) # Le mouvement est dans la matière.
	add_child(part)


func _outlive(life: float) -> void:
	_life = maxf(_life, life)


## Matière commune à toutes les pièces d'un même shader ; sert aussi aux traînées (SwarmTrail).
static func matter(shader: StringName) -> ShaderMaterial:
	if shader not in _shaders:
		var material := ShaderMaterial.new()
		material.shader = load("res://gameplay/effects/%s.gdshader" % shader)
		if shader in [&"billow", &"smoke", &"shock_wave", &"road_mark"]:
			material.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
		if shader == &"road_mark":
			material.set_shader_parameter(&"cracks", preload("res://gameplay/effects/cracks.tres"))
			material.render_priority = -1 # Sous l'ombre des karts.
		_shaders[shader] = material
	return _shaders[shader]


static func _chunk(chunk: Chunk) -> Mesh:
	return shape(StringName((Chunk.keys()[chunk] as String).to_lower()))


## Pièces larges d'environ 1 m, partagées par toutes les explosions.
static func shape(name: StringName) -> Mesh:
	if name not in _meshes:
		_meshes[name] = _make(name)
	return _meshes[name]


static func _make(name: StringName) -> Mesh:
	match name:
		&"ball": return _sphere(24, 14, 1.0)
		&"blob": return _sphere(10, 6, 0.5)
		&"quad": return QuadMesh.new()
		&"plane": return _sheet(Vector2(2, 2))
		&"paper": return _sheet(Vector2(1.0, 0.6))
		&"plank": return _box(Vector3(1.1, 0.13, 0.32))
		&"cube": return _box(Vector3(0.6, 0.6, 0.6))
		&"collar": return _collar()
		&"feather": return _facets([Vector3(0, 0, -0.6), Vector3(0.17, 0.05, -0.15), Vector3(0.13, 0.12, 0.35), Vector3(0, 0.2, 0.6), Vector3(-0.13, 0.12, 0.35), Vector3(-0.17, 0.05, -0.15)],
				[[0, 1, 5], [1, 2, 5], [2, 4, 5], [2, 3, 4]])
		&"shard": return _facets([Vector3(0, 0.62, 0), Vector3(0.24, 0.05, 0.06), Vector3(-0.05, -0.05, 0.2), Vector3(-0.22, 0.1, -0.08), Vector3(0.05, -0.42, -0.04)],
				[[0, 1, 2], [0, 2, 3], [0, 3, 1], [4, 2, 1], [4, 3, 2], [4, 1, 3]])
		&"stone": return _facets([Vector3(0, 0.42, 0.05), Vector3(0.46, 0.08, 0.05), Vector3(0.05, 0.02, 0.44), Vector3(-0.42, 0.1, 0.08), Vector3(-0.04, 0.06, -0.4), Vector3(0.06, -0.38, 0.0)],
				[[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [5, 2, 1], [5, 3, 2], [5, 4, 3], [5, 1, 4]])
		&"fang": return _facets([Vector3(0, 0.6, 0.08), Vector3(0.2, -0.3, 0.14), Vector3(-0.2, -0.3, 0.14), Vector3(0, -0.3, -0.2)], [[0, 1, 2], [0, 2, 3], [0, 3, 1], [1, 3, 2]])
	return _star()


static func _sphere(sides: int, rings: int, radius: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = sides
	ball.rings = rings
	ball.radius = radius
	ball.height = radius * 2.0
	return ball


static func _sheet(size: Vector2) -> PlaneMesh:
	var sheet := PlaneMesh.new()
	sheet.size = size
	return sheet


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


## Pièce à facettes nettes, éclairée des deux côtés.
static func _facets(points: Array[Vector3], faces: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in faces:
		var a := points[face[0]]
		var b := points[face[1]]
		var c := points[face[2]]
		for point: Vector3 in [a, b, c]:
			tool.set_normal((c - a).cross(b - a).normalized())
			tool.add_vertex(point)
	return tool.commit()


## Étoile à cinq branches, bombée des deux côtés.
static func _star() -> ArrayMesh:
	var points: Array[Vector3] = [Vector3(0, 0, 0.16), Vector3(0, 0, -0.16)]
	var faces := []
	for i: int in 10:
		var angle := TAU * i / 10.0
		points.append(Vector3(sin(angle), cos(angle), 0) * (0.55 if i % 2 == 0 else 0.25))
		faces.append([0, 2 + (i + 1) % 10, 2 + i])
		faces.append([1, 2 + i, 2 + (i + 1) % 10])
	return _facets(points, faces)


## Collerette de rayon 1, dont la crête se relève.
static func _collar() -> ArrayMesh:
	const SIDES := 40
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in SIDES + 1:
		var angle := TAU * side / SIDES
		for step: Vector3 in [Vector3(0.62, 0.0, 0.0), Vector3(0.9, 0.0, 0.5), Vector3(1.0, 0.13, 1.0)]:
			tool.set_uv(Vector2(float(side) / SIDES, step.z))
			tool.add_vertex(Vector3(cos(angle) * step.x, step.y, sin(angle) * step.x))
	for side: int in SIDES:
		for ring: int in 2:
			var a := side * 3 + ring
			for index: int in [a, a + 1, a + 3, a + 1, a + 4, a + 3]:
				tool.add_index(index)
	return tool.commit()


func _boom(force: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = SoundBank.sound(&"explosion")
	player.bus = &"Effects"
	player.volume_db = SoundBank.SHOTS[&"explosion"] + linear_to_db(clampf(force, 0.3, 1.0))
	player.pitch_scale = randf_range(0.92, 1.08)
	player.unit_size = 9.0
	player.max_distance = KartAudio.HEARING * 1.5
	player.autoplay = true
	add_child(player)
	_outlive(1.3)
