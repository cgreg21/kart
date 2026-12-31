class_name Daylight
extends Node3D
## Soleil et ciel communs à toutes les scènes ; suivent les réglages graphiques.


func _ready() -> void:
	add_to_group("daylight")
	Graphics.apply_light($Sun as DirectionalLight3D)
	Graphics.apply_environment(($Environment as WorldEnvironment).environment)


## Habille la scène aux couleurs d'un circuit à thème.
func wear(look: TrackLook) -> void:
	var world := $Environment as WorldEnvironment
	world.environment = look.dress_environment(world.environment)
	look.dress_sun($Sun as DirectionalLight3D)
	Graphics.apply_environment(world.environment)


## Vers l'astre dessiné dans le ciel, qui n'est pas toujours là d'où vient la lumière.
func sun_direction() -> Vector3:
	var place: Variant = _sky_value("sun_place")
	if place is Vector3 and place != Vector3.ZERO:
		return place
	return ($Sun as Node3D).global_basis.z


func sun_color() -> Color:
	return ($Sun as DirectionalLight3D).light_color


## Part d'éblouissement : une lune éclaire à peine.
func sun_strength() -> float:
	var moon: Variant = _sky_value("moon")
	return 0.35 if moon is float and moon > 0.5 else 1.0


func _sky_value(key: String) -> Variant:
	var sky := ($Environment as WorldEnvironment).environment.sky
	return (sky.sky_material as ShaderMaterial).get_shader_parameter(key) if sky else null


## Ombres du décor calculées d'avance : il ne reste que les karts et ce qui bouge, dont l'ombre peut partir du pied des roues sans moirer le terrain.
func tighten_shadows() -> void:
	Graphics.apply_light($Sun as DirectionalLight3D) # En ombres basses, celles du décor suffisent.
	($Sun as DirectionalLight3D).shadow_normal_bias = 1.6
	($Sun as DirectionalLight3D).shadow_bias = 0.06
