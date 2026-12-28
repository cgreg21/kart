class_name TelemetryRecorder
extends Node
## Enregistre les commandes (JSON) et les mesures (CSV) à chaque pas physique, puis les rejoue.
## Un enregistrement commence toujours à l'arrêt : la relecture part ainsi du même état.

const DIRECTORY := "user://runs"
const COLUMNS := ["time", "throttle", "brake", "steer", "drift_held", "speed", "lateral_speed", "acceleration",
	"yaw_rate_deg", "slip_deg", "drift_state", "charge", "charge_level", "boost_multiplier", "boost_remaining",
	"grounded", "pos_x", "pos_y", "pos_z", "normal_x", "normal_y", "normal_z", "up_x", "up_y", "up_z",
	"camera_x", "camera_y", "camera_z", "fov", "pitch", "gliding", "in_water"]

var kart: KartController
var camera_rig: RacingCameraRig
var recording: bool = false
var replaying: bool = false
var last_file: String = ""

var _start: Transform3D
var _frames: Array = []
var _rows: Array[Array] = []
var _live_source: CommandSource


func _ready() -> void:
	process_physics_priority = 10 # Après le kart.


func _physics_process(delta: float) -> void:
	if recording or replaying:
		_frames.append(kart.command.to_array())
		_rows.append(_measure(_rows.size() * delta))


func toggle_recording() -> void:
	if recording:
		stop_recording()
	elif not replaying:
		start_recording()


func start_recording() -> void:
	_begin(kart.global_transform)
	recording = true


func stop_recording() -> void:
	recording = false
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	last_file = "%s/%s" % [DIRECTORY, Time.get_datetime_string_from_system().replace(":", "-")]
	var file := FileAccess.open(last_file + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"tick_rate": Engine.physics_ticks_per_second,
		"start": var_to_str(_start),
		"commands": _frames,
	}, "", true, true))
	_write_csv(last_file + ".csv")
	print("Enregistrement : ", ProjectSettings.globalize_path(last_file + ".json"))


func replay_last() -> void:
	if last_file == "":
		last_file = _find_latest()
	if last_file != "" and not recording and not replaying:
		replay(last_file + ".json")


func replay(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if int(data.tick_rate) != Engine.physics_ticks_per_second:
		push_warning("Enregistrement réalisé à un autre pas physique : relecture non comparable.")
	last_file = path.get_basename()
	var source := ReplaySource.new()
	source.frames = data.commands
	add_child(source)
	source.finished.connect(_end_replay.bind(source))
	_live_source = kart.command_source
	kart.command_source = source
	_begin(str_to_var(data.start))
	replaying = true


func rows() -> Array[Array]:
	return _rows


func _begin(start: Transform3D) -> void:
	_start = start
	_frames = []
	_rows = []
	kart.teleport(start)


func _end_replay(source: ReplaySource) -> void:
	replaying = false
	kart.command_source = _live_source
	source.queue_free()
	_write_csv(last_file + "_replay.csv")


func _measure(time: float) -> Array:
	var p := kart.global_position
	var n := kart.ground_normal
	var g := kart.gravity.up
	var c := camera_rig.global_position if camera_rig else Vector3.ZERO
	var command := kart.command
	return [time, command.throttle, command.brake, command.steer, int(command.drift), kart.forward_speed,
		kart.lateral_speed, kart.acceleration, rad_to_deg(kart.yaw_rate), rad_to_deg(kart.drift.slip_angle),
		DriftController.State.keys()[kart.drift.state], kart.drift.charge, kart.drift.level,
		kart.boost.speed_multiplier(), kart.boost.remaining(), int(kart.grounded), p.x, p.y, p.z,
		n.x, n.y, n.z, g.x, g.y, g.z, c.x, c.y, c.z, camera_rig.camera.fov if camera_rig else 0.0,
		command.pitch, int(kart.glide.active), int(kart.in_water())]


func _write_csv(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_csv_line(PackedStringArray(COLUMNS))
	for row: Array in _rows:
		file.store_csv_line(PackedStringArray(row.map(func(value: Variant) -> String:
			return "%.5f" % value if value is float else str(value))))


func _find_latest() -> String:
	if not DirAccess.dir_exists_absolute(DIRECTORY):
		return ""
	var files := Array(DirAccess.get_files_at(DIRECTORY)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	return "" if files.is_empty() else DIRECTORY + "/" + (files[-1] as String).get_basename()
