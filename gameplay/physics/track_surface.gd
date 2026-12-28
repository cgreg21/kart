class_name TrackSurface
extends StaticBody3D
## Propriétés de conduite d'une surface roulable.

@export var surface_name: String = "asphalt"
## Vitesse maximale relative sur cette surface.
@export_range(0.1, 1.0, 0.01) var speed_factor: float = 1.0
## Adhérence latérale relative (1 = bitume sec).
@export_range(0.05, 1.0, 0.01) var grip_factor: float = 1.0
## La gravité locale suit la normale de cette surface.
@export var antigravity: bool = false
## Autorise une figure aérienne en quittant cette surface.
@export var trick_ramp: bool = false

## Poussière soulevée par les roues ; transparente sur un sol dur.
@export var dust: Color = Color.TRANSPARENT
## Brins d'herbe arrachés ; transparent sur la terre et le sable, qui projettent des grains.
@export var blades: Color = Color.TRANSPARENT


func is_loose() -> bool:
	return dust.a > 0.0


func is_offroad() -> bool:
	return speed_factor < 0.9
