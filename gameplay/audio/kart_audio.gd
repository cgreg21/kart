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
## Assez bas pour laisser les graves à la musique.
const ENGINE_LEVEL := 0.19
const ENGINE_PITCH := Vector2(0.62, 1.75)
## Emballement du moteur au départ d'un boost, du plus faible au plus fort ; il retombe en une demi-seconde.
const FLARE := Vector2(0.12, 0.32)
## Crissement en dérapage, du virage large au virage serré.
const SKID_LEVEL := Vector2(0.24, 0.40)
const WATER_FILTER := 0
## Alerte du Frelon : distance où elle commence (m), et délai entre deux signaux, de loin à tout près (s).
const ALERT_RANGE := 70.0
const ALERT_DELAY := Vector2(0.65, 0.22)

## Kart suivi par la caméra : ses sons ne dépendent pas de la distance.
var close_up: bool = false:
	set(value):
		close_up = value
		_tune(self)
		for player: AudioStreamPlayer3D in _loops:
			_tune(player)

## Joueurs qui partagent les haut-parleurs : chacun joue moins fort, et l'eau n'étouffe plus tout le monde.
var listeners: int = 1

var _kart: KartController
var _engine := AudioStreamPlayer3D.new()
var _skid := AudioStreamPlayer3D.new()
var _dirt := AudioStreamPlayer3D.new()
var _wind := AudioStreamPlayer3D.new()
var _sparks := AudioStreamPlayer3D.new()
var _loops: Array[AudioStreamPlayer3D] = [_engine, _skid, _dirt, _wind, _sparks]
## Couches grave et brillante du moteur, lues en phase.
var _engine_layers := AudioStreamSynchronized.new()
## Régime moteur : 0 au ralenti, 1 à la vitesse maximale.
var _revs: float = 0.0
## Accélérateur adouci, et emballement passager après un boost.
var _load: float = 0.0
var _flare: float = 0.0
var _was_in_water: bool = false
var _last_time: Dictionary[StringName, float] = {}
var _time: float = 0.0
var _next_alert: float = 0.0


func _ready() -> void:
	_kart = get_parent() as KartController
	for title: StringName in SoundBank.SHOTS: # Rien à charger en pleine course.
		SoundBank.sound(title)
	_skid.stream = SoundBank.loop(&"skid")
	_dirt.stream = SoundBank.loop(&"dirt")
	_wind.stream = SoundBank.loop(&"wind")
	var visuals := _kart.get_node("Visuals") as KartVisuals
	_sparks.stream = SoundBank.loop(&"sparks")
	_engine_layers.stream_count = 2
	_engine_layers.set_sync_stream(0, SoundBank.loop("engine_%d" % visuals.model))
	_engine_layers.set_sync_stream(1, SoundBank.loop("engine_%d_high" % visuals.model))
	_engine.stream = _engine_layers
	for player: AudioStreamPlayer3D in _loops:
		add_child(player)
	var shots := AudioStreamPolyphonic.new()
	shots.polyphony = 8
	stream = shots
	close_up = close_up # Applique les réglages aux lecteurs.
	if not _kart.is_node_ready():
		await _kart.ready
	_listen()


func _exit_tree() -> void:
	if close_up and listeners == 1:
		_muffle(false)


func _process(delta: float) -> void:
	_time += delta
	var in_water := _kart.in_water()
	if in_water != _was_in_water:
		_was_in_water = in_water
		_shot(&"splash", 1.0 if in_water else 0.6)
		if close_up and listeners == 1:
			_muffle(in_water)
	if not _can_be_heard():
		for player: AudioStreamPlayer3D in _loops:
			player.stop()
		return
	var pace := absf(_kart.forward_speed) / _kart.stats.max_speed
	_update_engine(pace, delta)
	var surface := _kart.surface()
	var rolling := smoothstep(0.05, 0.5, pace) if _kart.grounded else 0.0
	_update_tyres(surface, rolling, delta)
	if close_up:
		_wind.pitch_scale = clampf(0.7 + 0.4 * pace, 0.7, 1.4)
		_fade(_wind, 0.35 if _kart.glide.active else smoothstep(0.8, 1.4, pace) * 0.25, delta)


## Le pneu crisse plus fort et plus haut quand le virage se resserre ; l'herbe et le sable raclent au lieu de crisser,
## et les roues repliées de l'antigravité frottent à peine. Les étincelles suivent la charge du mini-turbo.
func _update_tyres(surface: TrackSurface, rolling: float, delta: float) -> void:
	var drift := _kart.drift
	var drifting := drift.is_drifting()
	var tightness := clampf(_kart.command.steer * drift.direction, -1.0, 1.0) * 0.5 + 0.5 if drifting else 0.0
	var sliding := 1.0 if drifting else smoothstep(3.0, 9.0, absf(_kart.lateral_speed))
	var loose := surface != null and surface.is_offroad()
	var bite := 0.15 if loose else 0.4 if surface != null and surface.antigravity else 1.0
	var pitch := 0.9 + 0.12 * tightness + 0.05 * drift.level + 0.02 * sin(_time * 9.0)
	_skid.pitch_scale = KartMath.damp(_skid.pitch_scale, pitch, 10.0, delta)
	_fade(_skid, sliding * rolling * bite * lerpf(SKID_LEVEL.x, SKID_LEVEL.y, tightness), delta)
	_fade(_dirt, rolling * lerpf(0.42, 0.6, sliding) if loose else 0.0, delta)
	_sparks.pitch_scale = 0.8 + 0.18 * drift.level
	_fade(_sparks, 0.26 + 0.1 * drift.level if drifting and drift.level > 0 else 0.0, delta)


## Le moteur suit la vitesse, monte un peu à l'accélérateur et s'emballe roues en l'air.
func _update_engine(pace: float, delta: float) -> void:
	var target := _kart.held_throttle * 0.7 # Sur la grille, on peut faire ronfler le moteur.
	if not _kart.locked:
		target = pace * 0.88 + _kart.command.throttle * 0.12
		if not _kart.grounded and not _kart.glide.active:
			target += 0.12
		if _kart.drift.is_drifting(): # Les roues patinent.
			target += 0.06
	_revs = KartMath.damp(_revs, target, 7.0 if target > _revs else 4.5, delta)
	_load = KartMath.damp(_load, _kart.held_throttle, 9.0, delta)
	_flare = KartMath.damp(_flare, 0.0, 5.0, delta)
	var revs := minf(_revs + _flare, 1.5)
	# Au ralenti, un moteur n'est jamais tout à fait régulier.
	var tremble := sin(_time * 31.0) * sin(_time * 19.0) * 0.03 * maxf(1.0 - revs * 2.0, 0.0)
	_engine.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, revs) * (1.0 + tremble)
	# Pied levé, l'éclat disparaît et il ne reste que le grondement.
	var shine := (0.25 + 0.6 * minf(revs, 1.0)) * lerpf(0.4, 1.0, _load)
	_engine_layers.set_sync_stream_volume(0, linear_to_db(1.0 - 0.45 * minf(revs, 1.0)))
	_engine_layers.set_sync_stream_volume(1, linear_to_db(shine))
	var level := ENGINE_LEVEL * lerpf(0.6, 1.0, maxf(_kart.held_throttle, minf(_revs, 1.0) * 0.5))
	_fade(_engine, level * (0.8 if _kart.drift.is_drifting() else 1.0), delta) # Laisse entendre les pneus.


## Amène un son continu vers un niveau ; éteint, il ne coûte plus rien.
func _fade(player: AudioStreamPlayer3D, level: float, delta: float) -> void:
	var current := player.volume_linear if player.playing else 0.0
	current = KartMath.damp(current, level * _presence(), 14.0, delta)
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
	_kart.drift.drift_started.connect(func(_direction: int) -> void:
		var surface := _kart.surface()
		if surface == null or not (surface.is_offroad() or surface.antigravity):
			_shot(&"screech", 0.8, randf_range(0.94, 1.06)))
	_kart.drift.charge_level_changed.connect(func(level: int) -> void:
		if level > 0:
			_shot(&"charge", 1.0, pow(2.0, (level - 1) / 4.0)))
	_kart.boost.boost_started.connect(func(spec: BoostSpec) -> void:
		var strength := clampf(remap(spec.speed_multiplier, 1.1, 1.35, 0.0, 1.0), 0.0, 1.0)
		_flare = lerpf(FLARE.x, FLARE.y, strength)
		_shot(&"boost", lerpf(0.6, 1.0, strength), lerpf(1.15, 0.95, strength)))
	_kart.items.picked_up.connect(func() -> void:
		_shot(&"pickup")
		if close_up:
			_shot(&"roulette"))
	_kart.items.received.connect(func(_kind: ItemCatalog.Kind) -> void:
		if close_up:
			_shot(&"ready"))
	_kart.items.shield_changed.connect(func(active: bool) -> void: _shot(&"shield" if active else &"pop"))
	_kart.items.used.connect(_on_item_used)
	_kart.items.struck_down.connect(func(_blocked: bool) -> void: _shot(&"wave", 1.0, 1.6))
	_kart.items.swapped.connect(func() -> void: _shot(&"trick", 1.0, 0.8))
	_kart.items.splashed.connect(func() -> void: _shot(&"splash", 1.0, 0.8))


## La Turbine, la Comète, l'Aimant et la Bulle s'entendent déjà par le boost et le bouclier.
func _on_item_used(kind: ItemCatalog.Kind) -> void:
	match kind:
		ItemCatalog.Kind.PUCK, ItemCatalog.Kind.HORNET:
			_shot(&"launch")
		ItemCatalog.Kind.JELLY:
			_shot(&"drop")
		ItemCatalog.Kind.WAVE:
			_shot(&"wave")
		ItemCatalog.Kind.BOMB:
			_shot(&"launch", 1.0, 0.75)
		ItemCatalog.Kind.TRIO:
			_shot(&"shield", 1.0, 1.35)
		ItemCatalog.Kind.STORM:
			_shot(&"wave", 0.8, 0.7)
		ItemCatalog.Kind.GHOST:
			_shot(&"glide", 1.0, 0.7)
		ItemCatalog.Kind.BOOMERANG:
			_shot(&"launch", 1.0, 1.3)
		ItemCatalog.Kind.SPRING:
			_shot(&"hop", 1.0, 0.7)
		ItemCatalog.Kind.INK:
			_shot(&"splash", 0.8, 1.3)
		ItemCatalog.Kind.MIMIC:
			_shot(&"drop", 1.0, 0.75)
		ItemCatalog.Kind.GIANT:
			_shot(&"shield", 1.0, 0.6)
		ItemCatalog.Kind.TORNADO:
			_shot(&"wave", 0.8, 1.3)
		ItemCatalog.Kind.ICE:
			_shot(&"ready", 1.0, 1.6)
		ItemCatalog.Kind.SWAP:
			_shot(&"glide", 1.0, 1.4)
		ItemCatalog.Kind.SHARK:
			_shot(&"boost", 1.0, 0.7)
		ItemCatalog.Kind.ANVIL:
			_shot(&"launch", 1.0, 0.55)
		ItemCatalog.Kind.DIZZY:
			_shot(&"trick", 1.0, 1.4)
		ItemCatalog.Kind.CHILI:
			_shot(&"launch", 1.0, 0.65)
		ItemCatalog.Kind.SNOWBALL:
			_shot(&"drop", 1.0, 0.6)
		ItemCatalog.Kind.HOURGLASS:
			_shot(&"glide", 1.0, 0.45)


## Un Frelon vise ce kart : signaux de plus en plus serrés. Appelé par le projectile à chaque pas.
func warn(distance: float) -> void:
	if not close_up or distance > ALERT_RANGE or _time < _next_alert:
		return
	_next_alert = _time + lerpf(ALERT_DELAY.y, ALERT_DELAY.x, distance / ALERT_RANGE)
	_shot(&"alert")


func _shot(title: StringName, level: float = 1.0, pitch: float = 1.0) -> void:
	if not can_process() or not _can_be_heard() or _time - _last_time.get(title, -INF) < REPEAT_DELAY:
		return
	_last_time[title] = _time
	if not playing:
		play()
	var gain := SoundBank.SHOTS[title] + linear_to_db(level * _presence())
	(get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(SoundBank.sound(title), 0.0, gain, pitch * SoundBank.pitch(title))
	played.emit(title)


func _can_be_heard() -> bool:
	if close_up:
		return true
	var distance := RacingCameraRig.nearest_squared(_kart)
	return distance >= 0.0 and distance < HEARING * HEARING


## À plusieurs, la somme des karts suivis garde à peu près le niveau d'un seul.
func _presence() -> float:
	return 1.0 / sqrt(listeners) if close_up else FAR_LEVEL


func _tune(player: AudioStreamPlayer3D) -> void:
	player.bus = &"Engines" if player == _engine else &"Effects"
	player.max_distance = 0.0 if close_up else HEARING
	player.unit_size = 7.0
	player.attenuation_model = ATTENUATION_DISABLED if close_up else ATTENUATION_INVERSE_DISTANCE
	player.attenuation_filter_cutoff_hz = 20500.0 # Filtre de distance coupé.
	player.panning_strength = 0.0 if close_up else 1.0


func _muffle(active: bool) -> void:
	for bus_name: StringName in [&"World", &"Music"]:
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(bus_name), WATER_FILTER, active)
