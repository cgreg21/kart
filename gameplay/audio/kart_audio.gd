class_name KartAudio
extends AudioStreamPlayer3D
## Sons d'un kart : écoute ses signaux et lit son état, sans jamais le modifier.
## Ce lecteur joue les sons ponctuels ; les sons continus ont chacun le leur.
## Niveaux et hauteurs estimés, à régler à l'oreille.

signal played(title: StringName)

## Au-delà, un kart ne joue plus rien (m).
const HEARING := 45.0
## Un même son ne repart pas avant ce délai : une plaque ou une aspiration se redéclenche sans cesse.
const REPEAT_DELAY := 0.2
## Les autres karts restent derrière celui que l'on suit.
const FAR_LEVEL := 0.55
const ENGINE_LEVEL := 0.32
const ENGINE_PITCH := Vector2(0.62, 1.75)
const WATER_FILTER := 0

## Kart suivi par la caméra : ses sons ne dépendent pas de la distance.
var close_up: bool = false:
	set(value):
		close_up = value
		for player: AudioStreamPlayer3D in [self, _engine, _skid, _dirt, _wind]:
			_tune(player)

var _kart: KartController
var _engine := AudioStreamPlayer3D.new()
var _skid := AudioStreamPlayer3D.new()
var _dirt := AudioStreamPlayer3D.new()
var _wind := AudioStreamPlayer3D.new()
## Régime moteur : 0 au ralenti, 1 à la vitesse maximale.
var _revs: float = 0.0
var _was_in_water: bool = false
var _last_time: Dictionary[StringName, float] = {}
var _time: float = 0.0


func _ready() -> void:
	_kart = get_parent() as KartController
	for title: StringName in SoundBank.SHOTS: # Rien à charger en pleine course.
		SoundBank.sound(title)
	_skid.stream = SoundBank.loop(&"skid")
	_dirt.stream = SoundBank.loop(&"dirt")
	_wind.stream = SoundBank.loop(&"wind")
	var visuals := _kart.get_node("Visuals") as KartVisuals
	_engine.stream = SoundBank.loop("engine_%d" % visuals.model)
	for player: AudioStreamPlayer3D in [_engine, _skid, _dirt, _wind]:
		add_child(player)
	var shots := AudioStreamPolyphonic.new()
	shots.polyphony = 8
	stream = shots
	close_up = close_up # Applique les réglages aux lecteurs.
	if not _kart.is_node_ready():
		await _kart.ready
	_listen()


func _exit_tree() -> void:
	if close_up:
		_muffle(false)


func _process(delta: float) -> void:
	_time += delta
	var in_water := _kart.in_water()
	if in_water != _was_in_water:
		_was_in_water = in_water
		_shot(&"splash", 1.0 if in_water else 0.6)
		if close_up:
			_muffle(in_water)
	if not _can_be_heard():
		for player: AudioStreamPlayer3D in [_engine, _skid, _dirt, _wind]:
			player.stop()
		return
	var pace := absf(_kart.forward_speed) / _kart.stats.max_speed
	_update_engine(pace, delta)
	var surface := _kart.surface()
	var rolling := smoothstep(0.05, 0.5, pace) if _kart.grounded else 0.0
	var sliding := 1.0 if _kart.drift.is_drifting() else smoothstep(3.0, 9.0, absf(_kart.lateral_speed))
	_skid.pitch_scale = 1.0 + 0.1 * _kart.drift.level
	_fade(_skid, sliding * rolling * 0.15, delta)
	_fade(_dirt, rolling * 0.45 if surface and surface.is_offroad() else 0.0, delta)
	if close_up:
		_wind.pitch_scale = clampf(0.7 + 0.4 * pace, 0.7, 1.4)
		_fade(_wind, 0.35 if _kart.glide.active else smoothstep(0.8, 1.4, pace) * 0.25, delta)


## Le moteur suit la vitesse, monte un peu à l'accélérateur et s'emballe roues en l'air.
func _update_engine(pace: float, delta: float) -> void:
	var target := _kart.held_throttle * 0.7 # Sur la grille, on peut faire ronfler le moteur.
	if not _kart.locked:
		target = pace * 0.88 + _kart.command.throttle * 0.12
		if not _kart.grounded and not _kart.glide.active:
			target += 0.12
	_revs = KartMath.damp(_revs, target, 7.0, delta)
	_engine.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, minf(_revs, 1.5))
	_fade(_engine, ENGINE_LEVEL * lerpf(0.6, 1.0, maxf(_kart.held_throttle, minf(_revs, 1.0) * 0.5)), delta)


## Amène un son continu vers un niveau ; éteint, il ne coûte plus rien.
func _fade(player: AudioStreamPlayer3D, level: float, delta: float) -> void:
	var current := player.volume_linear if player.playing else 0.0
	current = KartMath.damp(current, level if close_up else level * FAR_LEVEL, 14.0, delta)
	if current < 0.004:
		player.stop()
		return
	player.volume_linear = current
	if not player.playing:
		player.play(randf() * player.stream.get_length()) # Deux moteurs identiques ne démarrent pas en phase.


func _listen() -> void:
	_kart.landed.connect(func(speed: float) -> void:
		if speed > 3.0:
			_shot(&"land", remap(minf(speed, 14.0), 3.0, 14.0, 0.35, 1.0)))
	_kart.wall_hit.connect(func(speed: float) -> void: _shot(&"wall", remap(clampf(speed, 2.0, 16.0), 2.0, 16.0, 0.3, 1.0)))
	_kart.bumped.connect(func(_other: KartController) -> void: _shot(&"bump"))
	_kart.spun_out.connect(_shot.bind(&"spin"))
	_kart.trick_performed.connect(_shot.bind(&"trick"))
	_kart.glide.deployed.connect(_shot.bind(&"glide"))
	_kart.drift.hopped.connect(_shot.bind(&"hop"))
	_kart.drift.charge_level_changed.connect(func(level: int) -> void:
		if level > 0:
			_shot(&"charge", 1.0, pow(2.0, (level - 1) / 4.0)))
	_kart.boost.boost_started.connect(func(spec: BoostSpec) -> void:
		var strength := clampf(remap(spec.speed_multiplier, 1.1, 1.35, 0.0, 1.0), 0.0, 1.0)
		_shot(&"boost", lerpf(0.6, 1.0, strength), lerpf(1.15, 0.95, strength)))
	_kart.items.picked_up.connect(_shot.bind(&"pickup"))
	_kart.items.received.connect(func(_kind: ItemCatalog.Kind) -> void:
		if close_up:
			_shot(&"ready"))
	_kart.items.shield_changed.connect(func(active: bool) -> void: _shot(&"shield" if active else &"pop"))
	_kart.items.used.connect(_on_item_used)


## La Turbine et la Bulle s'entendent déjà par le boost et le bouclier.
func _on_item_used(kind: ItemCatalog.Kind) -> void:
	match kind:
		ItemCatalog.Kind.PUCK, ItemCatalog.Kind.HORNET:
			_shot(&"launch")
		ItemCatalog.Kind.JELLY:
			_shot(&"drop")
		ItemCatalog.Kind.WAVE:
			_shot(&"wave")


func _shot(title: StringName, level: float = 1.0, pitch: float = 1.0) -> void:
	if not can_process() or not _can_be_heard() or _time - _last_time.get(title, -INF) < REPEAT_DELAY:
		return
	_last_time[title] = _time
	if not playing:
		play()
	var gain := SoundBank.SHOTS[title] + linear_to_db(level if close_up else level * FAR_LEVEL)
	(get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(SoundBank.sound(title), 0.0, gain, pitch)
	played.emit(title)


func _can_be_heard() -> bool:
	if close_up:
		return true
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(_kart.global_position) < HEARING


func _tune(player: AudioStreamPlayer3D) -> void:
	player.bus = &"Engines" if player == _engine else &"Effects"
	player.max_distance = 0.0 if close_up else HEARING
	player.unit_size = 7.0
	player.attenuation_model = ATTENUATION_DISABLED if close_up else ATTENUATION_INVERSE_DISTANCE
	player.attenuation_filter_cutoff_hz = 20500.0 # Filtre de distance coupé.
	player.panning_strength = 0.0 if close_up else 1.0


func _muffle(active: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"World"), WATER_FILTER, active)
