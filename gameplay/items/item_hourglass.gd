class_name ItemHourglass
extends Node3D
## Sablier : posé derrière le kart, il ouvre un dôme où le temps ralentit. Son auteur y échappe ; les autres y rampent.

const RADIUS := 11.0
const LIFETIME := 7.0
const OPEN_TIME := 0.5
const SIZE := 2.3
const AMBER: Array[Color] = [Color(1.0, 0.74, 0.25), Color(1.0, 0.86, 0.45), Color(0.9, 0.55, 0.14)]
## L'image ondule derrière la paroi jusqu'à cette distance de la caméra (m), de l'extérieur seulement : c'est coûteux.
const LENS_RANGE := 38.0

static var _sphere: SphereMesh
static var _air: ShaderMaterial
static var _bent: ShaderMaterial

var _owner: KartController
var _age: float = 0.0
var _glass: Node3D
var _dome: MeshInstance3D
var _lens: MeshInstance3D
var _sand := Swirl.new(Explosion.shape(&"stone"), 130, AMBER, Vector2(0.07, 0.17), RADIUS * 0.95, RADIUS * 0.95, 0.16, -0.035, 1.2, 0.55, true)


static func drop(kart: KartController) -> void:
	var hourglass := ItemHourglass.new()
	hourglass._owner = kart
	hourglass.transform = ItemTrap.place_behind(kart, 7.0).orthonormalized()
	kart.get_parent().add_child(hourglass)
	SunShade.dress_late(hourglass)


func _ready() -> void:
	add_to_group("items")
	_glass = ItemModels.instance(&"hourglass")
	_glass.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_glass)
	_dome = wall(false)
	_lens = wall(true)
	add_child(_lens)
	add_child(_sand)
	add_child(_dome)
	var ticking := AudioStreamPlayer3D.new()
	ticking.stream = SoundBank.loop(&"hum")
	ticking.bus = &"Effects"
	ticking.pitch_scale = 0.3
	ticking.volume_db = -4.0
	ticking.unit_size = 7.0
	ticking.max_distance = KartAudio.HEARING
	ticking.autoplay = true
	add_child(ticking)
	reset_physics_interpolation()
	_process(0.0)


## Paroi du dôme, de rayon 1, ou la lentille qui déforme l'image derrière elle.
static func wall(lens: bool) -> MeshInstance3D:
	if _air == null:
		_air = ShaderMaterial.new()
		_air.shader = preload("res://gameplay/effects/time_dome.gdshader")
		_air.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
		_bent = ShaderMaterial.new()
		_bent.shader = preload("res://gameplay/effects/time_lens.gdshader")
		_bent.render_priority = -10 # Avant la paroi et les autres effets, qu'elle effacerait.
	var part := MeshInstance3D.new()
	part.mesh = dome_mesh()
	part.material_override = _bent if lens else _air
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return part


static func dome_mesh() -> SphereMesh:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 40
		_sphere.rings = 20
	return _sphere


func _process(delta: float) -> void:
	var open := opening()
	_dome.scale = Vector3.ONE * RADIUS * maxf(open, 0.01)
	_dome.set_instance_shader_parameter(&"power", smoothstep(0.0, 0.4, open))
	_lens.scale = _dome.scale
	_lens.set_instance_shader_parameter(&"bend", open)
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(global_position) if camera else INF
	_lens.visible = away > RADIUS * open and away < LENS_RANGE
	_sand.scale = Vector3.ONE * maxf(open, 0.01)
	_sand.animate(delta)
	# Il se retourne d'un coup sec toutes les deux secondes, et flotte entre-temps.
	var turn := floorf(_age / 2.0) + smoothstep(0.75, 1.0, fposmod(_age / 2.0, 1.0))
	var size := SIZE * maxf(minf(open * 1.4, 1.0), 0.01)
	var pose := Basis(Vector3.UP, 0.5 * sin(_age * 0.9)) * Basis(Vector3.BACK, PI * turn)
	_glass.transform = Transform3D(pose * size, Vector3(0, 1.9 + 0.15 * sin(_age * 2.0), 0) - pose.y * size * 0.5)


## Ouverture du dôme : 0 à 1, puis il se referme.
func opening() -> float:
	return smoothstep(0.0, OPEN_TIME, _age) * smoothstep(LIFETIME, LIFETIME - OPEN_TIME, _age)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		queue_free()
		return
	var reach := RADIUS * opening()
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart != _owner and kart.global_position.distance_to(global_position) < reach:
			kart.items.bog_down()
