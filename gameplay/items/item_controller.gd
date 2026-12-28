class_name ItemController
extends Node
## Objets portés par un kart : tirage, deux emplacements, utilisation et bouclier.

signal picked_up
signal received(kind: ItemCatalog.Kind)
signal used(kind: ItemCatalog.Kind)
signal shield_changed(active: bool)

const SLOTS := 2
const ROULETTE_TIME := 1.3
const SHIELD_TIME := 8.0
const WAVE_RADIUS := 10.0
const TURBINE := preload("res://resources/boosts/turbine.tres")

var held: Array[ItemCatalog.Kind] = []
## Renseignés par RaceManager : place (0 = premier, 1 = dernier), kart à rattraper, tracé.
var standing: float = 0.5
var target_ahead: KartController
var tracker: RouteTracker
var random := RandomNumberGenerator.new()
var roulette: float = 0.0
var shield: float = 0.0

var _kart: KartController
var _was_pressed: bool = false


func _ready() -> void:
	_kart = get_parent() as KartController


func step(delta: float, command: KartCommand) -> void:
	if roulette > 0.0:
		roulette -= delta
		if roulette <= 0.0:
			give(ItemCatalog.draw(random, standing))
	if shield > 0.0:
		shield -= delta
		if shield <= 0.0:
			shield_changed.emit(false)
	if command.use_item and not _was_pressed and not held.is_empty():
		_use(held.pop_front(), command.look_back)
	_was_pressed = command.use_item


func can_pick_up() -> bool:
	return roulette <= 0.0 and held.size() < SLOTS


## Lance le tirage si un emplacement est libre.
func pick_up() -> void:
	if can_pick_up():
		roulette = ROULETTE_TIME
		picked_up.emit()


func give(kind: ItemCatalog.Kind) -> void:
	if held.size() < SLOTS:
		held.append(kind)
		received.emit(kind)


## Vrai si le bouclier a encaissé le choc à la place du kart.
func absorb_hit() -> bool:
	if shield <= 0.0:
		return false
	shield = 0.0
	shield_changed.emit(false)
	_pop(ItemCatalog.Kind.BUBBLE, 0.8)
	return true


func _use(kind: ItemCatalog.Kind, backwards: bool) -> void:
	match kind:
		ItemCatalog.Kind.TURBINE:
			_kart.boost.trigger(TURBINE)
		ItemCatalog.Kind.PUCK:
			_launch(null, backwards)
		ItemCatalog.Kind.HORNET:
			_launch(target_ahead, false)
		ItemCatalog.Kind.JELLY:
			ItemTrap.drop(_kart)
		ItemCatalog.Kind.BUBBLE:
			shield = SHIELD_TIME
			shield_changed.emit(true)
		ItemCatalog.Kind.WAVE:
			_wave()
	used.emit(kind)


func _launch(target: KartController, backwards: bool) -> void:
	var projectile := ItemProjectile.new()
	projectile.setup(_kart, target, tracker, backwards)
	_kart.get_parent().add_child(projectile)


## Repousse les karts proches et détruit projectiles et pièges.
func _wave() -> void:
	_pop(ItemCatalog.Kind.WAVE, 1.8)
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var other := node as KartController
		if other != _kart and other.global_position.distance_to(_kart.global_position) < WAVE_RADIUS:
			other.take_hit(_kart)
	for node: Node in get_tree().get_nodes_in_group("items"):
		if (node as Node3D).global_position.distance_to(_kart.global_position) < WAVE_RADIUS:
			Explosion.blast(node.get_parent(), (node as Node3D).global_position, _kart.up(), 0.5)
			node.queue_free()


func _pop(kind: ItemCatalog.Kind, size: float) -> void:
	Explosion.pop(_kart.get_parent(), _kart.global_position, _kart.up(), ItemCatalog.COLORS[kind], size)
