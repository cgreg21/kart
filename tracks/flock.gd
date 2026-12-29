class_name Flock
extends MultiMeshInstance3D
## Pigeons posés près de la route : ils picorent, s'envolent au passage d'un kart, font un tour et reviennent.
## Le vol est dans sculpt_motion.gdshaderinc ; ici, seulement l'alarme.

## Distance (m) où un kart les effraie, et durée (s) d'un envol.
const FRIGHT := 26.0
const FLIGHT := 6.5
const VISIBLE_TO := 130.0

var _middle: Vector3
var _wait: float = 0.0
var _alarm: Tween


## `places` : un repère par oiseau, en mètres.
static func settle(scenery: Scenery, places: Array[Transform3D]) -> void:
	if places.is_empty():
		return
	var flock := Flock.new()
	var birds := MultiMesh.new()
	birds.transform_format = MultiMesh.TRANSFORM_3D
	birds.use_colors = true
	birds.mesh = DecorSculpt.meshes("pigeon")[0]
	birds.instance_count = places.size()
	var scaled: Array[Transform3D] = []
	for i: int in places.size():
		scaled.append(places[i].scaled_local(Vector3.ONE * DecorSculpt.scale_of("pigeon")))
		birds.set_instance_transform(i, scaled[i])
		birds.set_instance_color(i, [Color.WHITE, Color(0.72, 0.72, 0.76), Color(1.35, 1.3, 1.25), Color(0.95, 0.85, 0.8)][i % 4])
		flock._middle += places[i].origin / places.size()
	flock.multimesh = birds
	flock.material_override = scenery.sculpt().material("pigeon").duplicate() # Chaque volée a son alarme.
	(flock.material_override as ShaderMaterial).set_shader_parameter("alarm", 0.0)
	flock.visibility_range_end = VISIBLE_TO
	flock.extra_cull_margin = DecorSculpt.LIFE["pigeon"][3]
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.set_meta(&"places", scaled)
	flock.set_meta(&"rail", false)
	flock.set_meta(&"level", 0)
	scenery.parent().add_child(flock)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.12
	for kart: Node in get_tree().get_nodes_in_group("karts"):
		if (kart as Node3D).global_position.distance_squared_to(_middle) < FRIGHT * FRIGHT:
			_fly()
			return


func _fly() -> void:
	_wait = FLIGHT + 0.5
	var skin := material_override as ShaderMaterial
	if _alarm:
		_alarm.kill()
	_alarm = create_tween()
	_alarm.tween_property(skin, "shader_parameter/alarm", 1.0, FLIGHT).from(0.0)
	_alarm.tween_callback(func() -> void: skin.set_shader_parameter("alarm", 0.0))
