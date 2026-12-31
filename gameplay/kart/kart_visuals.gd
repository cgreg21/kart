class_name KartVisuals
extends Node3D
## Assemble et anime le kart : caisse, roues, pilote, équipements. Purement cosmétique : lit le KartController, ne le modifie pas. Particules et traces : KartEffects.

const LEVEL_COLORS: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.2, 0.55, 1.0), Color(1.0, 0.5, 0.05), Color(0.75, 0.2, 1.0)]

## Mesurés sur vidéo : culbute de 32 images, aile presque verticale en virage soutenu.
const TUMBLE_TIME := 0.55
## Durée d'une figure (s) ; si la route arrive avant la fin, elle s'achève en LANDING_TIME.
const FIGURE_TIME := 0.5
const LANDING_TIME := 0.1
## Hauteur gagnée au milieu d'une figure qui met le kart sur la tranche ou à l'envers (m).
const FIGURE_LIFT := 0.45
## Objet utilisé : poussée donnée à la caisse, en tangage (rad/s, positif : le nez se lève) et en hauteur (m/s).
const KICKS: Dictionary[ItemCatalog.Kind, Vector2] = {
	ItemCatalog.Kind.TURBINE: Vector2(3.4, 0.0), ItemCatalog.Kind.PUCK: Vector2(1.7, 0.0), ItemCatalog.Kind.HORNET: Vector2(2.2, 0.0),
	ItemCatalog.Kind.JELLY: Vector2(-1.9, 0.5), ItemCatalog.Kind.BUBBLE: Vector2(0.0, 1.1), ItemCatalog.Kind.WAVE: Vector2(-0.8, -2.2),
	ItemCatalog.Kind.TRIO: Vector2(0.0, 0.8), ItemCatalog.Kind.BOMB: Vector2(-2.4, -0.6), ItemCatalog.Kind.COMET: Vector2(3.0, 0.9),
	ItemCatalog.Kind.MAGNET: Vector2(-2.6, 0.0), ItemCatalog.Kind.STORM: Vector2(0.9, 0.7), ItemCatalog.Kind.GHOST: Vector2(0.0, 1.4),
	ItemCatalog.Kind.BOOMERANG: Vector2(-1.6, 0.0), ItemCatalog.Kind.SPRING: Vector2(1.6, -2.4), ItemCatalog.Kind.INK: Vector2(-1.2, -0.9),
	ItemCatalog.Kind.MIMIC: Vector2(-1.9, 0.5),
	ItemCatalog.Kind.GIANT: Vector2(0.6, 1.8), ItemCatalog.Kind.TORNADO: Vector2(-2.2, 0.4), ItemCatalog.Kind.ICE: Vector2(1.4, 0.3),
	ItemCatalog.Kind.SWAP: Vector2(0.0, 1.0), ItemCatalog.Kind.SHARK: Vector2(3.2, 1.0), ItemCatalog.Kind.ANVIL: Vector2(0.8, 0.8),
	ItemCatalog.Kind.DIZZY: Vector2(0.0, 1.2),
	ItemCatalog.Kind.CHILI: Vector2(2.8, 0.6), ItemCatalog.Kind.SNOWBALL: Vector2(1.9, -0.6), ItemCatalog.Kind.HOURGLASS: Vector2(0.8, 0.9)}
const GLIDE_BANK := deg_to_rad(65.0)
## Au-delà (m), l'ombre portée se confond avec l'ombre de contact : inutile de redessiner le kart pour elle.
const SHADOW_RANGE := 32.0
## Sous l'eau, le kart porte à peine sur ses roues : hauteur moyenne (m) et balancement (rad).
## La hauteur dépasse toujours ce que le roulis et le ballant font descendre.
const FLOAT_LIFT := 0.17
const FLOAT_BOB := 0.055
const FLOAT_TILT := 0.035
const CONTACT_HEIGHT := 0.03
## Lueur des roues repliées en antigravité.
const HOVER := Color(0.15, 0.8, 1.0)
## Antigravité : hauteur prise par le kart, balancement (m), retard des roues arrière (s) et inclinaison des roues en virage (rad).
const HOVER_LIFT := 0.29
const HOVER_BOB := 0.03
const REAR_FOLD_DELAY := 0.09
const HOVER_TILT := 0.13
## Repliées, les roues descendent près de la route : hauteur de leur dessous (m), à laquelle s'ajoute celle du kart.
const FOLDED_GAP := 0.045
## Écart de pente rattrapé, au plus (rad).
const ROAD_TILT := 0.4
## Les pneus s'écrasent un peu sous le poids (m).
const TYRE_SQUASH := 0.015

## Indice dans KartCatalog. À régler avant l'ajout à la scène.
@export var model: int = 0
@export var body_color: Color = Color(0.9, 0.16, 0.14)
@export var suit_color: Color = Color(0.13, 0.42, 0.75)
@export_range(0.0, 30.0, 0.5, "suffix:°") var lean_angle: float = 7.0
@export_range(0.0, 0.3, 0.01, "suffix:m") var suspension_travel: float = 0.12

## Aspect fantôme : matière transparente, sans ombre. À régler avant l'ajout à la scène.
var translucent: bool = false

var _kart: KartController
## Temps (s) et images passés depuis la dernière mise à jour (RacingCameraRig.rhythm).
var _waited: float = 0.0
var _skipped: int = 0
## Échelle du kart et de son pilote, posée sur ce nœud : tout ce qui est modelé ici garde ses cotes d'origine.
var _size: float = 1.0
var _paint := PartMesh.material(true)
var _chassis: Node3D
var _driver: KartDriver
var _wheels: Array[Node3D] = []
var _wheel_radii: Array[float] = []
## Descente de chaque roue une fois repliée (m).
var _wheel_drops: Array[float] = []
## Normale de la route dans le repère du kart.
var _road_up: Vector3 = Vector3.UP
## Distance roulée : chaque roue tourne selon son rayon.
var _rolled: float = 0.0
var _suspension: float = 0.0
var _suspension_speed: float = 0.0
var _lean: float = 0.0
var _wheel_fold: float = 0.0
## Figure en cours, avancement de 0 à 1 et côté : -1 à gauche, 1 à droite.
var _figure := DriverStyle.Figure.SPIN
var _figure_time: float = 1.0
var _figure_side: float = 1.0
## Contrecoup d'un objet : tangage de la caisse et sa vitesse.
var _kick: float = 0.0
var _kick_speed: float = 0.0
## Traînée de couleur derrière la main qui lance.
var _streak: CPUParticles3D
var _wing: Node3D
var _wing_open: float = 0.0
var _glide_pitch: float = 0.0
var _glide_bank: float = 0.0
## Équipement de plongée, de 0 (rangé) à 1 (sorti).
var _dive: float = 0.0
var _propeller: Node3D
var _fins: Array[Node3D] = []
var _halos: Array[MeshInstance3D] = []
var _halo_material: ShaderMaterial
var _field: HoverField
## Repli de chaque roue et sa vitesse ; il dépasse un peu son but, puis s'y pose.
var _folds: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _fold_speeds: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _fold_time: float = 1.0
var _floating: bool = false
var _time: float = 0.0
## Deux karts côte à côte ne se balancent pas ensemble.
var _phase: float = randf() * 60.0
var _contact: MeshInstance3D
var _contact_material := ShaderMaterial.new()
var _spin_out: float = 0.0
## Culbutes subies : chacune diffère de la précédente.
var _crashes: int = randi() % 4
## Pièces qui portent ombre, et état actuel.
var _casters: Array[GeometryInstance3D] = []
var _casting: bool = true
## Aucune ombre portée dans les réglages : l'ombre de contact s'élargit.
var _alone: bool = false
## Tout ce qui n'est pas le pilote : caché dans le ventre du Requin.
var _hull: Array[Node3D] = []
var _swallowed: bool = false
## Autres effets d'objets ; null pour le fantôme du contre-la-montre.
var _aura: ItemAura
var _wave: MeshInstance3D
var _wave_time: float = 0.0
## Turbine accrochée à l'arrière tant qu'elle pousse.
var _turbine: Node3D
var _turbine_time: float = 0.0
## Groupe mobile -> mesh en construction.
var _parts: Dictionary[Node3D, PartMesh] = {}


func _ready() -> void:
	_kart = get_parent() as KartController
	# Le corps parent est interpolé ; les décalages locaux sont recalculés à chaque image.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build()
	_commit_parts()
	if not translucent:
		_aura = ItemAura.new(_kart, _kart.get_node("Items") as ItemController, _casters)
		add_child(_aura)
		for part: Node in _chassis.get_children():
			if part is MeshInstance3D:
				_hull.append(part)
		_hull.append_array(_wheels)
	if not _kart.is_node_ready():
		await _kart.ready
	_driver.listen()
	_kart.landed.connect(func(speed: float) -> void: _suspension_speed -= minf(speed, 14.0) * 0.16)
	_kart.trick_performed.connect(_on_trick)
	_kart.spun_out.connect(func() -> void:
		_spin_out = 1.0
		_crashes += 1)
	_kart.items.used.connect(func(kind: ItemCatalog.Kind) -> void:
		_kick_speed += KICKS[kind].x
		_suspension_speed += KICKS[kind].y
		if _streak:
			_streak.color = ItemCatalog.COLORS[kind]
			_streak.restart()
		if kind == ItemCatalog.Kind.WAVE:
			_wave_time = 1.0
		elif kind == ItemCatalog.Kind.TURBINE:
			_turbine_time = ItemController.TURBINE.duration)
	_kart.teleported.connect(_on_teleported)


func _process(delta: float) -> void:
	_waited += delta
	_skipped += 1
	if _skipped < RacingCameraRig.rhythm(_kart):
		return
	delta = _waited
	_waited = 0.0
	_skipped = 0
	var drift := _kart.drift
	_spin_out = move_toward(_spin_out, 0.0, delta / _kart.stats.hit_spin_time)
	_figure_time = move_toward(_figure_time, 1.0, delta / (LANDING_TIME if _kart.grounded else FIGURE_TIME))
	_follow_road(delta)
	_place(-drift.slip_angle)
	transform = Transform3D(Basis(Quaternion(Vector3.UP, _road_up)), Vector3.ZERO) * transform
	_float()
	_wave_time = move_toward(_wave_time, 0.0, delta / 0.4)
	_wave.visible = _wave_time > 0.0
	_wave.set_instance_shader_parameter(&"left", _wave_time)
	_turbine_time = move_toward(_turbine_time, 0.0, delta)
	_turbine.visible = _turbine_time > 0.0
	if _turbine.visible: # S'accroche d'un coup, tremble, puis se détache.
		var fresh := ItemController.TURBINE.duration - _turbine_time
		_turbine.scale = Vector3.ONE * smoothstep(0.0, 0.12, fresh) * smoothstep(0.0, 0.15, _turbine_time) * (1.0 + 0.04 * sin(_time * 70.0)) + Vector3.ONE * 0.01
	_wave.scale = Vector3.ONE * lerpf(ItemController.WAVE_RADIUS, 0.5, _wave_time) / _size # Portée réelle, quel que soit le kart.

	# Suspension : ressort amorti intégré par petits pas pour rester stable à bas FPS.
	var steps := maxi(ceili(delta * 120.0), 1)
	for i: int in steps:
		_suspension_speed += (-_suspension * 260.0 - _suspension_speed * 16.0) * delta / steps
		_suspension += _suspension_speed * delta / steps
		_kick_speed += (-_kick * 170.0 - _kick_speed * 15.0) * delta / steps
		_kick += _kick_speed * delta / steps
	_suspension = clampf(_suspension, -suspension_travel, suspension_travel)

	_lean = KartMath.damp(_lean, _kart.yaw_rate / 1.4 * (1.0 + 0.7 * _dive), lerpf(10.0, 3.0, _dive), delta) # L'eau freine le roulis et le fait durer.
	_chassis.position.y = _suspension + _rumble()
	_chassis.rotation = Vector3(
			clampf(_kart.acceleration * 0.0012, -0.06, 0.06) + _kick,
			0.0,
			_lean * deg_to_rad(lean_angle))

	var gliding := _kart.glide.is_open()
	_wing_open = KartMath.damp(_wing_open, 1.0 if gliding else 0.0, 12.0, delta)
	_wing.visible = _wing_open > 0.02
	_wing.scale = Vector3(maxf(_wing_open, 0.01), 1.0, lerpf(0.4, 1.0, _wing_open))
	_glide_pitch = KartMath.damp(_glide_pitch, _kart.command.pitch if gliding else 0.0, 6.0, delta)
	_chassis.rotation.x += deg_to_rad(14.0) * _glide_pitch
	_glide_bank = KartMath.damp(_glide_bank, _kart.command.steer if gliding else 0.0, 2.5, delta)
	_chassis.rotation.z -= _glide_bank * GLIDE_BANK
	_contact.visible = _kart.grounded and not translucent

	_fold_wheels(delta)
	_rolled += _kart.forward_speed * delta
	var steer := -_kart.command.steer * 0.45
	for i: int in _wheels.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var steering := Basis(Vector3.UP, steer * (1.0 - _wheel_fold) if i < 2 else 0.0)
		var fold := Basis(Vector3.BACK, side * _folds[i] * PI / 2.0 + _wheel_fold * _kart.command.steer * -HOVER_TILT) # Elles se couchent dans le virage, comme des réacteurs.
		_wheels[i].position.y = _wheel_radii[i] - lerpf(TYRE_SQUASH, _wheel_drops[i], _folds[i])
		_wheels[i].basis = steering * fold * Basis(Vector3.RIGHT, -fmod(_rolled / (_wheel_radii[i] * _size), TAU))
	_time += delta
	_update_shadow()
	_driver.animate(delta, _suspension)
	if _streak and _streak.emitting:
		_streak.emission_points = [_chassis.transform * _driver.hand()]
	_update_hover(delta)
	_update_diving(delta)
	if _aura:
		_ride_shark()


## Avalé par le Requin, le kart disparaît ; le pilote grimpe dans la bouée, sur son dos.
func _ride_shark() -> void:
	var ride := _aura.shark
	if ride.swallowed != _swallowed:
		_swallowed = ride.swallowed
		for part: Node3D in _hull:
			part.visible = not _swallowed
		_field.visible = not _swallowed
	if _swallowed:
		_contact.visible = false
		for part: Node3D in [_propeller, _fins[0], _fins[1]]:
			part.visible = false
	_driver.transform = _chassis.transform.affine_inverse() * ride.seat(_driver.hips()) if ride.climb > 0.0 else Transform3D.IDENTITY


func _update_shadow() -> void:
	if _alone == Graphics.casting:
		_alone = not Graphics.casting
		_contact_material.set_shader_parameter(&"alone", 1.0 if _alone else 0.0)
	var casting := RacingCameraRig.nearest_squared(self) < SHADOW_RANGE * SHADOW_RANGE
	if casting == _casting:
		return
	_casting = casting
	for part: GeometryInstance3D in _casters:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casting else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Les roues se replient d'un coup sec, avec un peu d'élan : l'avant d'abord, puis l'arrière.
func _fold_wheels(delta: float) -> void:
	var floating := _kart.gravity.antigravity
	if floating != _floating:
		_floating = floating
		_fold_time = 0.0
		if floating:
			_field.burst()
	_fold_time += delta
	var steps := maxi(ceili(delta * 120.0), 1)
	for i: int in _folds.size():
		var target := 1.0 if floating == (_fold_time > (0.0 if i < 2 else REAR_FOLD_DELAY)) else 0.0
		for step: int in steps:
			_fold_speeds[i] += ((target - _folds[i]) * 330.0 - _fold_speeds[i] * 21.0) * delta / steps
			_folds[i] += _fold_speeds[i] * delta / steps
	_contact_material.set_shader_parameter(&"folds", Vector2(_folds[0], _folds[2]))
	_wheel_fold = KartMath.damp(_wheel_fold, 1.0 if floating else 0.0, 9.0, delta)


## Lumière des roues repliées, couleur du boost comprise.
func _update_hover(delta: float) -> void:
	var boost := _kart.boost.current
	var color := boost.color if boost else HOVER
	_field.animate(delta, _folds, _hover_lift(), color, _kart, _rolled)
	for halo: MeshInstance3D in _halos:
		halo.visible = _wheel_fold > 0.05
	if _wheel_fold > 0.05:
		_halo_material.set_shader_parameter(&"tint", color)
		_halo_material.set_shader_parameter(&"power", _wheel_fold * (0.88 + 0.12 * sin(_rolled * 0.9 + _time * 6.0)) * (1.25 if boost else 1.0))


## Le kart se soulève et respire au-dessus de la route (m, à l'échelle du kart).
func _hover_lift() -> float:
	var sunk := _aura.shark.climb if _aura else 0.0 # Le Requin, lui, nage dans la route.
	return _wheel_fold * (1.0 - sunk) * (HOVER_LIFT + HOVER_BOB * sin((_time + _phase) * 4.2))


## Sous l'eau, une hélice sort à l'arrière et deux ailerons se déplient sur les côtés.
func _update_diving(delta: float) -> void:
	_dive = KartMath.damp(_dive, 1.0 if _kart.in_water() else 0.0, 9.0, delta)
	var out := _dive > 0.02
	_propeller.visible = out
	for fin: Node3D in _fins:
		fin.visible = out
	if not out:
		return
	_propeller.scale = Vector3.ONE * _dive
	_propeller.rotation.z = fmod(_propeller.rotation.z - (5.0 + absf(_kart.forward_speed) * 0.9) * delta, TAU)
	for i: int in 2:
		var side := i * 2.0 - 1.0
		_fins[i].scale = Vector3.ONE * _dive
		_fins[i].rotation = Vector3(side * _kart.command.steer * 0.45, 0, side * lerpf(1.7, 0.12, _dive))


func _on_trick() -> void:
	_figure = _driver.figure()
	_figure_time = 0.0
	var steer := _kart.command.steer
	_figure_side = signf(steer) if absf(steer) > 0.2 else -_figure_side


## Rotation du kart à l'avancement `t` d'une figure ; elle finit toujours comme elle a commencé.
func _figure_turn(t: float) -> Basis:
	var round := smoothstep(0.0, 1.0, t) * TAU
	var swing := sin(t * PI)
	match _figure:
		DriverStyle.Figure.ROLL: return Basis(Vector3.BACK, -_figure_side * round)
		DriverStyle.Figure.BACKFLIP: return Basis(Vector3.RIGHT, round)
		DriverStyle.Figure.FRONTFLIP: return Basis(Vector3.RIGHT, -round)
		DriverStyle.Figure.WHIP: return Basis.from_euler(Vector3(0.25 * swing, _figure_side * 1.5 * swing, -_figure_side * 0.45 * swing))
		DriverStyle.Figure.TABLE: return Basis.from_euler(Vector3(0.35 * swing, _figure_side * 0.35 * swing, -_figure_side * 1.4 * swing))
	return Basis(Vector3.UP, -_figure_side * round) * Basis(Vector3.RIGHT, 0.3 * swing) # Toupie, le nez levé.


## Touché : saltos, tonneaux d'un côté puis de l'autre.
func _crash_turn(t: float) -> Basis:
	var round := smoothstep(0.0, 1.0, t) * TAU
	match _crashes % 4:
		1: return Basis(Vector3.BACK, round) * Basis(Vector3.UP, 0.5 * sin(t * PI))
		2: return Basis(Vector3.RIGHT, -round)
		3: return Basis(Vector3.BACK, -round) * Basis(Vector3.UP, -0.5 * sin(t * PI))
	return Basis(Vector3.RIGHT, round)


## En antigravité, la verticale du kart suit la route avec un peu de retard : les roues, au ras du sol, s'y enfonceraient dans une boucle ou un dévers.
## Le kart affiché en épouse donc la pente exacte ; la conduite n'est pas touchée.
func _follow_road(delta: float) -> void:
	var target := Vector3.UP
	if _kart.grounded and _kart.gravity.antigravity:
		target = _kart.global_basis.inverse() * _kart.ground_normal
		target = Vector3.UP.slerp(target.normalized(), minf(1.0, ROAD_TILT / maxf(Vector3.UP.angle_to(target), 0.001)))
	_road_up = _road_up.lerp(target, KartMath.damp_weight(25.0, delta)).normalized()


## Angle de glisse, figure et, touché par un objet, une culbute : le kart retombe puis reste immobile.
func _place(yaw: float) -> void:
	var t := clampf((1.0 - _spin_out) * _kart.stats.hit_spin_time / TUMBLE_TIME, 0.0, 1.0)
	var turn := Basis.IDENTITY
	var lift := 0.0
	if _spin_out > 0.0 and t < 1.0:
		turn = _crash_turn(t)
		lift = sin(t * PI) * 1.3
	elif _figure_time < 1.0:
		turn = _figure_turn(_figure_time)
		lift = sin(_figure_time * PI) * FIGURE_LIFT * _size
	var center := Vector3(0, 0.6 * _size, 0)
	basis = Basis(Vector3.UP, yaw) * turn
	position = center - basis * center + Vector3.UP * (lift + _hover_lift() * _size)
	basis = basis.scaled(_size * (_aura.proportions() if _aura else Vector3.ONE))


## Flottement sous l'eau : le kart monte, descend et se balance sur des rythmes qui ne retombent jamais ensemble.
## L'ombre de contact reste au sol. La conduite n'est pas touchée.
func _float() -> void:
	if _dive < 0.002:
		_contact.transform = Transform3D(Basis.IDENTITY, Vector3.UP * (CONTACT_HEIGHT - _hover_lift()))
		return
	var now := _time + _phase
	var tilt := Basis.from_euler(FLOAT_TILT * _dive * Vector3(
			sin(now * 1.55) + 0.35 * sin(now * 2.9),
			0.6 * sin(now * 0.83),
			0.9 * sin(now * 1.17 + 1.3) + 0.35 * sin(now * 2.3)))
	var drift := Vector3(0.05 * sin(now * 0.71), FLOAT_LIFT + FLOAT_BOB * (sin(now * 1.9) + 0.4 * sin(now * 3.1 + 0.8)), 0.0)
	var afloat := Transform3D(tilt, drift * _dive)
	transform *= afloat
	_contact.transform = afloat.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3.UP * CONTACT_HEIGHT)


## Secousse sur l'herbe, la terre ou le sable, selon la distance roulée et le nombre de roues dehors.
func _rumble() -> float:
	if not _kart.grounded or _kart.in_water():
		return 0.0
	var loose := 0
	for ground: TrackSurface in _kart.probe.wheels:
		loose += 1 if ground != null and ground.is_loose() else 0
	return sin(_rolled * 5.3) * sin(_rolled * 1.9) * 0.0075 * loose


## Arrivée : le pilote exulte à sa façon, ou boude si `won` est faux.
func celebrate(won: bool = true) -> void:
	_driver.play(DriverStyle.Act.JOY if won else DriverStyle.Act.SULK, 3.0)


## Podium du menu : le pilote se présente, puis enchaîne ses manies.
func greet() -> void:
	_driver.present()


func set_opacity(alpha: float) -> void:
	_paint.albedo_color.a = alpha


func _on_teleported() -> void:
	_suspension = 0.0
	_suspension_speed = 0.0
	_lean = 0.0
	_kick = 0.0
	_kick_speed = 0.0
	_figure_time = 1.0
	_road_up = Vector3.UP


func _build() -> void:
	_size = KartCatalog.size(model)
	_chassis = Node3D.new()
	add_child(_chassis)
	_parts[_chassis] = PartMesh.new()
	var body := KartBody.build(model, _parts[_chassis], body_color, suit_color)
	if body.sculpted_chassis:
		_chassis.add_child(_sculpt(body.sculpted_chassis))
	_driver = KartDriver.new(_kart, body, _paint if translucent or not body.sculpted_driver else null)
	_chassis.add_child(_driver)
	var axles: Array[Vector4] = []
	for axle: Array[float] in [body.front, body.rear]:
		axles.append(Vector4(axle[0], axle[1], axle[2], axle[3] / 2.0) * _size)
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * axle[0], axle[2], axle[1])
			add_child(pivot)
			_wheels.append(pivot)
			_wheel_radii.append(axle[2])
			_wheel_drops.append(maxf(axle[2] - axle[3] / 2.0 - FOLDED_GAP, 0.0))
			if body.sculpted_wheel:
				var wheel := _sculpt(body.sculpted_wheel)
				wheel.scale = Vector3(axle[3], axle[2], axle[2])
				wheel.rotation.y = PI if side < 0.0 else 0.0 # Le beau côté de la jante est vers +X.
				pivot.add_child(wheel)
			else:
				_parts[pivot] = PartMesh.new()
				KartBody.build_wheel(model, _parts[pivot], axle[2], axle[3], body_color)

	_kart.set_axles(axles)

	_wing = Node3D.new()
	_wing.position = Vector3(0, body.mast, 0.3)
	_chassis.add_child(_wing)
	_parts[_wing] = PartMesh.new()
	KartBody.build_glider(_parts[_wing], body_color)
	_propeller = _mobile(Vector3(0, 0.52, body.stern + 0.34))
	KartBody.build_propeller(_parts[_propeller], body_color)
	for side: float in [-1.0, 1.0]:
		_fins.append(_mobile(Vector3(side * body.flank, 0.44, 0.02)))
		KartBody.build_fin(_parts[_fins[-1]], side, body_color)
	_turbine = ItemModels.instance(&"turbine")
	_turbine.position = Vector3(0, 0.62, body.stern + 0.22)
	_turbine.visible = false
	_chassis.add_child(_turbine)
	_contact = _contact_shadow(body)
	_build_hover([body.front[3], body.front[3], body.rear[3], body.rear[3]])
	if not translucent:
		var bubble := ShieldBubble.new()
		var drops := ShieldBubble.droplets()
		add_child(bubble)
		add_child(drops)
		bubble.setup(_kart.get_node("Items") as ItemController, drops)
	_wave = _translucent_sphere(1.0, ItemCatalog.COLORS[ItemCatalog.Kind.WAVE], 0.35)
	var dome := ShaderMaterial.new()
	dome.shader = preload("res://gameplay/effects/shock_dome.gdshader")
	dome.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
	_wave.material_override = dome
	if not translucent:
		add_child(KartEffects.new(_kart, body, _chassis, _size))
		_streak = Puffs.emitter(Puffs.glow_material(), 26, 0.3, 0.24, 0.15, Puffs.gradient(
				[0.0, 0.35, 1.0], [Color(1.6, 1.6, 1.6), Color(1.3, 1.3, 1.3, 0.8), Color(1, 1, 1, 0)]))
		_streak.one_shot = true
		_streak.explosiveness = 0.3
		_streak.spread = 180.0
		_streak.initial_velocity_max = 0.8
		_streak.local_coords = true # Sinon elle reste sur la route, loin derrière.
		_streak.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		add_child(_streak)


func _sculpt(name: String) -> MeshInstance3D:
	var instance := KartSculpt.instance(name, body_color)
	if translucent:
		instance.material_override = _paint
	return instance


## Pièce mobile rangée au départ, fixée au châssis.
func _mobile(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.visible = false
	_chassis.add_child(pivot)
	_parts[pivot] = PartMesh.new()
	return pivot


func _build_hover(widths: Array[float]) -> void:
	var places: Array[Vector3] = []
	_halo_material = ShaderMaterial.new()
	_halo_material.shader = preload("res://gameplay/effects/hover_rim.gdshader")
	for i: int in _wheels.size():
		places.append(_wheels[i].position + Vector3.DOWN * _wheel_drops[i])
		var disc := QuadMesh.new()
		disc.size = Vector2.ONE * _wheel_radii[i] * 2.0
		disc.orientation = PlaneMesh.FACE_X
		var halo := MeshInstance3D.new()
		halo.mesh = disc
		halo.material_override = _halo_material
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position.x = signf(_wheels[i].position.x) * (widths[i] / 2.0 + 0.015) # Contre la jante : repliée, elle regarde le ciel.
		halo.visible = false
		_wheels[i].add_child(halo)
		_halos.append(halo)
	_field = HoverField.new(places, _wheel_radii, widths)
	add_child(_field)


## Ombre sous le châssis et surtout au pied de chaque pneu, là où la lumière du ciel n'entre pas : le kart est posé, il ne flotte pas.
func _contact_shadow(body: KartBody) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0 * maxf(body.front[0], body.rear[0]) + 1.4, body.rear[1] - body.front[1] + 2.0)
	plane.center_offset.z = (body.front[1] + body.rear[1]) / 2.0
	_contact_material.shader = preload("res://gameplay/kart/contact_shadow.gdshader")
	_contact_material.set_shader_parameter(&"front", Vector4(body.front[0], body.front[1], body.front[2], body.front[3] / 2.0))
	_contact_material.set_shader_parameter(&"rear", Vector4(body.rear[0], body.rear[1], body.rear[2], body.rear[3] / 2.0))
	var instance := MeshInstance3D.new()
	instance.mesh = plane
	instance.material_override = _contact_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = CONTACT_HEIGHT
	add_child(instance)
	return instance


func _translucent_sphere(radius: float, color: Color, alpha: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := TrackProps.visual(mesh, Color(color, alpha))
	var material := instance.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = 0.6
	instance.visible = false
	add_child(instance)
	return instance


## Un seul appel de rendu par groupe mobile : indispensable avec douze karts.
func _commit_parts() -> void:
	if translucent:
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paint.emission_texture = null # Lueur unie : les parties sombres resteraient invisibles sur le bitume.
		_paint.emission = Color(0.2, 0.45, 0.75)
	for parent: Node3D in _parts:
		var mesh := _parts[parent].commit()
		if mesh.get_surface_count() == 0: # Remplacé par un modèle sculpté.
			continue
		var instance := MeshInstance3D.new()
		instance.mesh = PartMesh.with_lods(mesh)
		instance.material_override = _paint
		parent.add_child(instance)
	_parts.clear()
	for instance: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		if translucent:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_casters.append(instance)
