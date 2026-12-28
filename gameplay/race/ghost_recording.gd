class_name GhostRecording
extends RefCounted
## Trajet d'un tour chronométré : poses échantillonnées, donc insensible aux réglages de conduite.

const VERSION := 1
## Une pose tous les 6 pas physiques (20 par seconde), interpolée à la lecture.
const INTERVAL := 6
## Position (3), rotation (4), glisse, progression, états.
const STRIDE := 10
const GLIDING := 1
const ANTIGRAVITY := 2
const WATER := 4

var time: float = 0.0
var lap_times: PackedFloat32Array = []
var track_length: float = 0.0
## Indice dans KartCatalog.
var model: int = 0

var _data: PackedFloat32Array = []


func add(kart: KartController, progress: int) -> void:
	var p := kart.global_position
	var q := kart.global_basis.get_rotation_quaternion()
	var flags := (GLIDING if kart.glide.is_open() else 0) | (ANTIGRAVITY if kart.gravity.antigravity else 0) \
			| (WATER if kart.in_water() else 0)
	# Une réapparition ne doit pas faire reculer la progression : elle sert à comparer les temps.
	var furthest := maxf(progress, progress_at(count() - 1)) if count() > 0 else float(progress)
	_data.append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, kart.drift.slip_angle, furthest, flags])


func count() -> int:
	return _data.size() / STRIDE


func progress_at(index: int) -> float:
	return _data[index * STRIDE + 8]


## Place `kart` comme il était au pas `tick`. Faux une fois le trajet terminé.
func apply(kart: KartController, tick: int) -> bool:
	var index := tick / INTERVAL
	if index + 1 >= count():
		return false
	var weight := float(tick % INTERVAL) / INTERVAL
	var from := _pose(index)
	var to := _pose(index + 1)
	var speed := from.origin.distance_to(to.origin) * Engine.physics_ticks_per_second / INTERVAL
	kart.global_transform = from.interpolate_with(to, weight)
	kart.forward_speed = speed
	kart.drift.slip_angle = lerp_angle(_data[index * STRIDE + 7], _data[(index + 1) * STRIDE + 7], weight)
	var flags := int(_data[index * STRIDE + 9])
	kart.glide.active = flags & GLIDING != 0
	kart.glide.flight = GlideController.OPEN_DELAY # L'enregistrement ne note que l'aile ouverte.
	kart.gravity.antigravity = flags & ANTIGRAVITY != 0
	kart.water_zones = 1 if flags & WATER else 0
	return true


func save(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Fantôme non enregistré : %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var({"version": VERSION, "time": time, "laps": lap_times, "track_length": track_length, "model": model, "data": _data})


## Retourne null si le fichier manque, est illisible ou correspond à un autre parcours.
static func load_from(path: String, expected_length: float, laps: int) -> GhostRecording:
	if not FileAccess.file_exists(path):
		return null
	var content: Variant = FileAccess.open(path, FileAccess.READ).get_var()
	if not content is Dictionary or content.get("version") != VERSION:
		return null
	if content.laps.size() != laps or absf(content.track_length - expected_length) > 0.5:
		return null
	var ghost := GhostRecording.new()
	ghost.time = content.time
	ghost.lap_times = content.laps
	ghost.track_length = content.track_length
	ghost.model = clampi(content.get("model", 0), 0, KartCatalog.NAMES.size() - 1) # Absent des premiers fantômes.
	ghost._data = content.data
	return ghost


func _pose(index: int) -> Transform3D:
	var i := index * STRIDE
	var rotation := Quaternion(_data[i + 3], _data[i + 4], _data[i + 5], _data[i + 6]).normalized()
	return Transform3D(Basis(rotation), Vector3(_data[i], _data[i + 1], _data[i + 2]))
