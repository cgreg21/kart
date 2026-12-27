class_name GravityController
extends Node
## Fournit la verticale locale du kart. Sur une surface antigravité elle suit la normale ;
## en l'air elle reste figée ; sur une surface ordinaire elle revient à la verticale du monde.

var up: Vector3 = Vector3.UP
var antigravity: bool = false


func step(delta: float, surface: TrackSurface, normal: Vector3, response: float, fallback_axis: Vector3) -> void:
	if surface:
		antigravity = surface.antigravity
	var target := Vector3.UP
	if antigravity:
		target = normal if surface else up
	up = KartMath.damp_direction(up, target, response, delta, fallback_axis)


func reset(new_up: Vector3) -> void:
	up = new_up
	antigravity = false
