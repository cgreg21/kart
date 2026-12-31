class_name AIController
extends CommandSource
## Pilote automatique : vise un point du tracé et dérape dans les virages serrés.
## Avec les valeurs par défaut il valide la piste ; en course, RaceManager règle voie et rythme.

## Sous l'eau, parts du retard de direction : visée allongée, contre-braquage, et fin de dérapage avancée. Réglées par mesure sur les murs touchés.
const SWIM_LOOK := 0.5
const SWIM_COUNTER := 0.5
const SWIM_DRIFT_LOOK := 1.5
## Points après lesquels une autre route est séparée du tracé.
const ON_FORK := 20
## Portée du regard (m), rafraîchi dix fois par seconde.
const SIGHT := Vector2(4.0, 45.0)
const LOOK_INTERVAL := 0.1
## Une boîte trop décalée de la trajectoire ne vaut pas l'écart (m).
const BOX_REACH := 5.0
const DOUBLE_WORTH := 2.0
## Encre dans les yeux : ampleur des zigzags et part de l'accélérateur.
const INK_SWAY := 0.3
const INK_PACE := 0.93
## Marge laissée au centre d'un piège (m), et vitesse de changement de voie (m/s).
const TRAP_MARGIN := 2.8
const SWERVE_SPEED := 9.0

var kart: KartController
var tracker: RouteTracker
@export var use_drift: bool = true
## Décalage latéral visé par rapport au centre de la piste (m).
@export var lane: float = 0.0
## Part de la vitesse maximale recherchée.
@export_range(0.5, 1.0, 0.01) var pace: float = 1.0

var skill := Difficulty.level(Difficulty.Level.NORMAL)
## Raccourcis pris quand une Turbine est prête.
var use_shortcuts: bool = true
## Choisit au hasard entre le tracé et chaque autre route.
var use_forks: bool = false
var detour: RibbonBuilder.Cut

## Voie suivie en ce moment : `lane`, une boîte à prendre ou un écart devant un piège.
var line: float = 0.0
var _goal: float = 0.0
## Il décide un pas de physique sur deux, chacun son tour : temps écoulé depuis la dernière décision (s).
var _waited: float = 0.0
var _resting: bool = false
var _look_time: float = 0.0
## Pièges déjà aperçus -> vu à temps ou non.
var _noticed: Dictionary[int, bool] = {}
var _drifting: bool = false
var _item_delay: float = 2.0
var random := RandomNumberGenerator.new()
## Embranchements en vue, déjà tranchés.
var _decided: Array[RibbonBuilder.Cut] = []


func fill(command: KartCommand, delta: float) -> void:
	_waited += delta
	_resting = not _resting
	if not _resting:
		return
	delta = _waited
	_waited = 0.0
	_update_detour()
	_look_time -= delta
	if _look_time <= 0.0:
		_look_time = LOOK_INTERVAL
		_goal = _choose_line()
	line = move_toward(line, _goal, SWERVE_SPEED * delta)
	var speed := maxf(kart.forward_speed, 0.0)
	# Sous l'eau, le kart tarde à tourner puis à se redresser : viser plus loin et contre-braquer à l'avance.
	var lag := 1.0 / kart.stats.water_steer_response if kart.in_water() else 0.0
	var near := _angle_to(8.0 + speed * (0.35 + SWIM_LOOK * lag)) - SWIM_COUNTER * lag * kart.yaw_rate
	var far := _angle_to(12.0 + speed * (0.9 + SWIM_DRIFT_LOOK * lag))
	command.throttle = pace
	command.brake = 0.0
	command.steer = clampf(near * 3.0, -1.0, 1.0)

	var can_drift := use_drift and kart.surface() != null and not kart.surface().antigravity
	if not _drifting:
		_drifting = can_drift and kart.grounded and absf(far) > deg_to_rad(24.0) and signf(near) == signf(far) \
				and absf(command.steer) > 0.35 and speed > kart.stats.max_speed * 0.7
	elif kart.drift.is_drifting():
		# Sens déjà fixé : le stick ne fait plus que resserrer ou élargir.
		var direction := kart.drift.direction
		command.steer = clampf(direction * (near * direction - deg_to_rad(12.0)) * 5.0, -1.0, 1.0)
		_drifting = can_drift and far * direction > deg_to_rad(7.0)
	elif kart.drift.state != DriftController.State.HOP and kart.command.drift:
		_drifting = false
	command.drift = _drifting
	if kart.items.inked > 0.0 or kart.items.dizzy > 0.0: # L'encre dans les yeux ou pris de vertige, il zigzague et lève un peu le pied.
		command.steer = clampf(command.steer + INK_SWAY * sin((kart.items.inked + kart.items.dizzy) * 5.0), -1.0, 1.0)
		command.throttle *= INK_PACE
	_use_items(command, delta, absf(far))


func reset() -> void:
	_resting = false # Les commandes viennent d'être effacées : il décide dès le prochain pas.
	_drifting = false
	detour = null
	_decided.clear()
	line = lane
	_goal = lane


## Voie à suivre : éviter un piège passe avant prendre une boîte.
func _choose_line() -> float:
	if detour and not detour.paved:
		return lane
	var wanted := _held_lane()
	if skill.seeks_boxes and kart.items.can_pick_up():
		var closest := BOX_REACH
		for box: Node in get_tree().get_nodes_in_group("item_boxes"):
			var place := _on_track(box as Node3D)
			if not (box as Node3D).visible or not is_finite(place):
				continue
			var effort := absf(place - line)
			if (box as ItemBox).double and kart.items.held.is_empty(): # Elle vaut un plus grand écart.
				effort -= DOUBLE_WORTH
			if effort < closest:
				closest = effort
				wanted = place
	for trap: Node in get_tree().get_nodes_in_group("traps") + get_tree().get_nodes_in_group("hazards"):
		var place := _on_track(trap as Node3D)
		if is_finite(place) and absf(place - wanted) < TRAP_MARGIN and _notices(trap):
			var side := 1.0 if wanted >= place else -1.0
			var room := _half_width() - 1.5
			if absf(place + side * TRAP_MARGIN) > room:
				side = -side
			wanted = place + side * TRAP_MARGIN
	return wanted


func _half_width() -> float:
	return (detour.path.segments[0] if detour else tracker.builder.segments[tracker.segment_index()]).style.width / 2.0


## Sur une autre route, plus étroite, la voie se resserre.
func _held_lane() -> float:
	return lane * 0.45 if detour else lane


func _notices(trap: Node) -> bool:
	var id := trap.get_instance_id()
	if id not in _noticed:
		_noticed[id] = random.randf() < skill.vigilance
	return _noticed[id]


## Écart latéral (m) d'un objet à l'axe de la piste, ou INF s'il n'est pas en vue.
func _on_track(object: Node3D) -> float:
	var offset := object.global_position - kart.global_position
	if offset.length_squared() > SIGHT.y * SIGHT.y or offset.dot(kart.forward()) < SIGHT.x:
		return INF
	var sample := _road_ahead(offset.dot(kart.forward()))
	var local := sample.affine_inverse() * object.global_position
	return local.x if absf(local.y) < 3.0 and absf(local.z) < 8.0 else INF


func _update_detour() -> void:
	if not detour and tracker.route and tracker.route.paved and tracker.route_index > ON_FORK:
		detour = tracker.route # Remis en piste ou poussé sur une autre route : il la suit jusqu'au bout.
	if detour:
		if posmod(tracker.index - detour.first + 60, tracker.builder.samples.size()) > detour.last - detour.first + 60:
			detour = null
		return
	if use_forks:
		for fork: RibbonBuilder.Cut in tracker.builder.forks:
			var before := posmod(fork.first - tracker.index, tracker.builder.samples.size())
			if before > 50 or before < 15:
				_decided.erase(fork)
			elif fork not in _decided:
				_decided.append(fork)
				if random.randf() < fork.share:
					detour = fork
					return
	if _has_turbine():
		# Décidé trop tard, le kart manquerait l'entrée et finirait contre le poteau.
		detour = _shortcut_within(30, 20)


func _has_turbine() -> bool:
	return kart.items.next() == ItemCatalog.Kind.TURBINE


## Raccourci dont l'entrée se trouve devant, entre `least` et `reach` échantillons.
func _shortcut_within(reach: int, least: int = 1) -> RibbonBuilder.Cut:
	if use_shortcuts:
		for shortcut: RibbonBuilder.Cut in tracker.builder.shortcuts:
			if shortcut.first - tracker.index >= least and shortcut.first - tracker.index <= reach:
				return shortcut
	return null


## Attend un moment, puis utilise l'objet dès que la situation s'y prête.
func _use_items(command: KartCommand, delta: float, curve: float) -> void:
	command.use_item = false
	command.look_back = false
	var ready := kart.items.next()
	if ready < 0:
		_item_delay = random.randf_range(skill.item_delay.x, skill.item_delay.y)
		return
	_item_delay -= delta
	if _item_delay > 0.0:
		return
	match ready:
		ItemCatalog.Kind.TURBINE:
			if detour: # Au début du chemin, là où la terre freine le plus.
				command.use_item = tracker.index > detour.first + 3
			else: # Garde la Turbine si un raccourci approche.
				command.use_item = curve < deg_to_rad(12.0) and kart.grounded and _shortcut_within(130) == null
				if _shortcut_within(130):
					return
		ItemCatalog.Kind.PUCK:
			var behind := _rival_near(-18.0, -3.0, 2.0)
			command.use_item = behind or _rival_near(4.0, 25.0, 2.0)
			command.look_back = behind
		ItemCatalog.Kind.JELLY, ItemCatalog.Kind.MIMIC:
			command.use_item = _rival_near(-20.0, -3.0, 4.0)
		ItemCatalog.Kind.WAVE:
			command.use_item = _rival_near(-7.0, 7.0, 7.0)
		ItemCatalog.Kind.BOMB:
			var chased := _rival_near(-16.0, -4.0, 3.0)
			command.use_item = chased or _rival_near(12.0, 40.0, 5.0)
			command.look_back = chased
		ItemCatalog.Kind.MAGNET:
			var ahead := kart.items.target_ahead
			command.use_item = ahead != null and curve < deg_to_rad(20.0) and ahead.global_position.distance_to(kart.global_position) < 60.0
		ItemCatalog.Kind.STORM, ItemCatalog.Kind.INK, ItemCatalog.Kind.TORNADO:
			command.use_item = kart.items.standing > 0.3
		ItemCatalog.Kind.SHARK: # Le grand rattrapage : pas la peine d'attendre.
			command.use_item = kart.grounded and kart.items.standing > 0.3
		ItemCatalog.Kind.ANVIL:
			if kart.items.leader() == null:
				return
			command.use_item = true
		ItemCatalog.Kind.DIZZY:
			command.use_item = _rival_near(-20.0, 20.0, 8.0)
		ItemCatalog.Kind.ICE:
			command.use_item = _rival_near(-22.0, -3.0, 5.0)
		ItemCatalog.Kind.CHILI: # Un turbo d'abord, et tant mieux si quelqu'un suit.
			command.use_item = curve < deg_to_rad(12.0) and kart.grounded
		ItemCatalog.Kind.SNOWBALL:
			command.use_item = kart.grounded and _rival_near(-60.0, -6.0, 9.0)
		ItemCatalog.Kind.HOURGLASS:
			command.use_item = kart.grounded and _rival_near(-28.0, -5.0, 9.0)
		ItemCatalog.Kind.SWAP:
			if not kart.items.can_swap():
				return
			command.use_item = kart.items.target_ahead.global_position.distance_to(kart.global_position) > 12.0
		ItemCatalog.Kind.BOOMERANG:
			command.use_item = _rival_near(4.0, 30.0, 3.0)
		ItemCatalog.Kind.SPRING: # Jamais là où un bond le jetterait hors de la route.
			if not kart.grounded or curve > deg_to_rad(15.0) or kart.gravity.antigravity or kart.in_water() or not _flat_ahead():
				return
			command.use_item = _rival_near(1.5, 7.0, 1.6) or _trap_near(12.0)
		_:
			command.use_item = true
	# Rien ne se présente : on finit par libérer l'emplacement.
	command.use_item = command.use_item or _item_delay < -8.0
	if command.use_item:
		_item_delay = random.randf_range(skill.item_delay.x, skill.item_delay.y)


## La route reste-t-elle plane et d'un seul tenant sur la longueur d'un bond ? Ni boucle, ni vrille, ni vide.
func _flat_ahead() -> bool:
	var before := _road_ahead(0.0)
	for step: int in range(1, 10):
		var point := _road_ahead(step * 5.0)
		if point.basis.y.dot(kart.up()) < 0.94 or absf((point.origin - before.origin).dot(kart.up())) > 1.6:
			return false
		before = point
	return true


## Un piège se trouve-t-il droit devant, à moins de `reach` mètres ?
func _trap_near(reach: float) -> bool:
	for trap: Node in get_tree().get_nodes_in_group("traps"):
		var offset := (trap as Node3D).global_position - kart.global_position
		var along := offset.dot(kart.forward())
		if along > 3.0 and along < reach and (offset - kart.forward() * along).length() < 2.0:
			return true
	return false


## Un autre kart se trouve-t-il entre ces distances devant (ou derrière, en négatif) ?
func _rival_near(from: float, to: float, half_width: float) -> bool:
	for node: Node in get_tree().get_nodes_in_group("karts"):
		if node == kart:
			continue
		var offset := (node as KartController).global_position - kart.global_position
		var along := offset.dot(kart.forward())
		if along > from and along < to and (offset - kart.forward() * along).length() < half_width:
			return true
	return false


## Point de la route suivie, `distance` mètres devant.
func _road_ahead(distance: float) -> Transform3D:
	if not detour or not detour.paved:
		return tracker.builder.samples[tracker.distance_ahead(tracker.index, distance)]
	var path := detour.path
	var count := tracker.builder.samples.size()
	# Négatif avant l'entrée, même si la ligne de départ se trouve entre les deux.
	var here := tracker.route_index if tracker.route == detour else detour.path_index(posmod(tracker.index - detour.first + 60, count) - 60 + detour.first)
	if here >= 0 and here < path.samples.size(): # Les vides des tremplins comptent dans la distance.
		var target := path.distances[here] + distance
		if target <= path.distances[-1]:
			return path.samples[mini(path.distances.bsearch(target), path.samples.size() - 1)]
		return tracker.builder.samples[(detour.last + roundi((target - path.distances[-1]) / RibbonBuilder.STEP)) % count]
	here += roundi(distance / RibbonBuilder.STEP)
	if here < 0:
		# Se range du bon côté de la route avant l'entrée.
		return tracker.builder.samples[posmod(detour.first + here, count)].translated_local(Vector3(detour.side * 4.0, 0, 0))
	return path.samples[mini(here, path.samples.size() - 1)]


## Angle signé (rad, positif à droite) vers le tracé, `distance` mètres plus loin.
func _angle_to(distance: float) -> float:
	var target := _detour_target(distance) if detour and not detour.paved else _road_ahead(distance) * Vector3(line, 0, 0)
	var offset := (target - kart.global_position).slide(kart.up())
	return -kart.forward().signed_angle_to(offset, kart.up())


## Point visé quand on passe par un raccourci : route, chemin, puis route.
func _detour_target(distance: float) -> Vector3:
	var path := detour.path.samples
	var ahead := roundi(distance / RibbonBuilder.STEP)
	var position := tracker.index - detour.first
	if position > 0:
		position = roundi(float(position) * (path.size() - 1) / (detour.last - detour.first))
	position += ahead
	if position < 0:
		# Se range du bon côté de la route avant l'entrée.
		return tracker.builder.samples[detour.first + position] * Vector3(detour.side * 4.0, 0, 0)
	if position < path.size():
		return path[position].origin
	return tracker.builder.samples[(detour.last + position - path.size()) % tracker.builder.samples.size()] * Vector3(lane, 0, 0)
