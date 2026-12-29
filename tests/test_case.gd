class_name TestCase
extends Node
## Base minimale des tests : assertions et kart posé sur un sol plat.

var failures: PackedStringArray = []


class ScriptedSource extends CommandSource:
	var command := KartCommand.new()

	func fill(target: KartCommand, _delta: float) -> void:
		target.from_array(command.to_array())


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s : obtenu %.4f, attendu %.4f ± %.4f" % [message, actual, expected, tolerance])


## Circuits à essayer : tous, ou celui de la variable CIRCUIT (tools/test.sh en lance un par processus).
func circuits() -> Array:
	var only := OS.get_environment("CIRCUIT")
	return [only.to_int()] if only.is_valid_int() else range(TrackCatalog.BUILDERS.size())


func ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func seconds(duration: float) -> void:
	await ticks(roundi(duration * Engine.physics_ticks_per_second))


## Pas de course (120 Hz) laissés à un kart pour un tour, départ compris : large, mais proportionné au circuit.
func lap_limit(builder: RibbonBuilder) -> int:
	return roundi(120 * (RaceManager.COUNTDOWN_TIME + 1.0 + builder.distances[-1] / 20.0))


func add_floor(antigravity: bool = false, at: Transform3D = Transform3D.IDENTITY, size: Vector3 = Vector3(4000, 2, 4000)) -> TrackSurface:
	var body := TrackSurface.new()
	body.antigravity = antigravity
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = -size.y / 2.0
	body.add_child(collision)
	body.transform = at
	add_child(body)
	return body


func add_wall(at: Vector3, yaw_degrees: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = KartController.LAYER_WALLS
	var shape := BoxShape3D.new()
	shape.size = Vector3(400, 6, 1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	body.rotation_degrees.y = yaw_degrees
	add_child(body)


func add_kart(at: Transform3D = Transform3D.IDENTITY) -> KartController:
	var kart := (load("res://gameplay/kart/kart.tscn") as PackedScene).instantiate() as KartController
	var source := ScriptedSource.new()
	kart.command_source = source
	kart.add_child(source)
	add_child(kart)
	kart.teleport(at)
	return kart


func controls(kart: KartController) -> KartCommand:
	return (kart.command_source as ScriptedSource).command


## Kart déjà lancé à pleine vitesse vers -Z.
func add_fast_kart() -> KartController:
	var kart := add_kart()
	controls(kart).throttle = 1.0
	await ticks(4)
	kart.velocity = kart.forward() * kart.stats.max_speed
	await ticks(2)
	return kart


## Avance le Physics Lab jusqu'à la fin du tour ; `on_tick` est appelé à chaque pas.
## Abandonne si le kart ne progresse plus pendant 6 s.
func drive_one_lap(lab: PhysicsLab, on_tick: Callable = Callable()) -> bool:
	var furthest := 0
	var stalled := 0
	while lab.tracker.lap < 1:
		await ticks(1)
		if on_tick.is_valid():
			on_tick.call()
		stalled += 1
		if lab.tracker.index > furthest:
			furthest = lab.tracker.index
			stalled = 0
		if stalled > 6 * 120:
			var kart := lab.kart
			check(false, "bloqué dans « %s » : position %s, vitesse %.1f, au sol %s, commande %s" % [
				lab.tracker.segment_name(), kart.global_position, kart.forward_speed, kart.grounded, kart.command.to_array()])
			return false
	return true
