class_name AIController
extends CommandSource
## Pilote automatique : vise un point du tracé et dérape dans les virages serrés.
## Avec les valeurs par défaut il valide la piste ; en course, RaceManager règle voie et rythme.

var kart: KartController
var tracker: RouteTracker
@export var use_drift: bool = true
## Décalage latéral visé par rapport au centre de la piste (m).
@export var lane: float = 0.0
## Part de la vitesse maximale recherchée.
@export_range(0.5, 1.0, 0.01) var pace: float = 1.0

## Raccourcis pris quand une Turbine est prête.
var use_shortcuts: bool = true
var detour: RibbonBuilder.Cut

var _drifting: bool = false
var _item_delay: float = 2.0
var random := RandomNumberGenerator.new()


func fill(command: KartCommand, delta: float) -> void:
	_update_detour()
	var speed := maxf(kart.forward_speed, 0.0)
	var near := _angle_to(8.0 + speed * 0.35)
	var far := _angle_to(12.0 + speed * 0.9)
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
	_use_items(command, delta, absf(far))


func reset() -> void:
	_drifting = false
	detour = null


func _update_detour() -> void:
	if detour:
		if tracker.index >= detour.last or tracker.index < detour.first - 60:
			detour = null
	elif _has_turbine():
		detour = _shortcut_within(18)


func _has_turbine() -> bool:
	return not kart.items.held.is_empty() and kart.items.held[0] == ItemCatalog.Kind.TURBINE


## Raccourci dont l'entrée se trouve à moins de `reach` échantillons devant.
func _shortcut_within(reach: int) -> RibbonBuilder.Cut:
	if use_shortcuts:
		for shortcut: RibbonBuilder.Cut in tracker.builder.shortcuts:
			if shortcut.first > tracker.index and shortcut.first - tracker.index <= reach:
				return shortcut
	return null


## Attend un moment, puis utilise l'objet dès que la situation s'y prête.
func _use_items(command: KartCommand, delta: float, curve: float) -> void:
	command.use_item = false
	command.look_back = false
	if kart.items.held.is_empty():
		_item_delay = random.randf_range(1.0, 4.0)
		return
	_item_delay -= delta
	if _item_delay > 0.0:
		return
	match kart.items.held[0]:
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
		ItemCatalog.Kind.JELLY:
			command.use_item = _rival_near(-20.0, -3.0, 4.0)
		ItemCatalog.Kind.WAVE:
			command.use_item = _rival_near(-7.0, 7.0, 7.0)
		_:
			command.use_item = true
	# Rien ne se présente : on finit par libérer l'emplacement.
	command.use_item = command.use_item or _item_delay < -8.0
	if command.use_item:
		_item_delay = random.randf_range(1.0, 4.0)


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


## Angle signé (rad, positif à droite) vers le tracé, `distance` mètres plus loin.
func _angle_to(distance: float) -> float:
	var target := _detour_target(distance) if detour else \
			tracker.builder.samples[tracker.distance_ahead(tracker.index, distance)] * Vector3(lane, 0, 0)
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
		return tracker.builder.samples[detour.first + position].origin
	if position < path.size():
		return path[position].origin
	return tracker.builder.samples[(detour.last + position - path.size()) % tracker.builder.samples.size()] * Vector3(lane, 0, 0)
