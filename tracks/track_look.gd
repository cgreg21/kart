class_name TrackLook
extends RefCounted
## Habillage d'un circuit : route, barrières, sol, ciel, lumière et particules. Les valeurs par défaut sont celles du plein jour
## d'origine (daylight.tscn) ; un circuit à thème met `themed` à vrai et ne change que ce qui le distingue.

## Même ordre que `kind` dans road.gdshader.
enum Road { ASPHALT, STONES, PLANKS, PLATES, ICE, LAPIS }
## Même ordre que `kind` dans barrier_themed.gdshader ; BLOCKS garde barrier.gdshader.
enum Barrier { BLOCKS, LIGHT_PANELS, LOGS, BALUSTRADE, MESH, CHEVRONS, ROPE, WINGS, WAVES, LATTICE }
enum Weather { NONE, SNOW, PETALS, EMBERS, BUBBLES, SPORES, FIREFLIES }

## Écart entre deux poteaux (m), commun aux barrières et à Scenery.posts().
const BAY := 5.0

var themed: bool = false

var road: Road = Road.ASPHALT
var roughness: float = 0.85
var wetness: float = 0.0
var line_color := Color(0.95, 0.95, 0.9)
var kerb_color := Color(0.85, 0.12, 0.09)
var kerb_light := Color(0.95, 0.95, 0.9)
var kerb_width: float = 0.6
## Ligne du bord allumée ; noir : simple peinture.
var edge_glow := Color.BLACK
## Tirets au milieu et lignes du bord.
var dashes: bool = true
var borders: bool = true
## Chevrons jaunes peints sur la chaussée.
var arrows: bool = false

var barrier: Barrier = Barrier.BLOCKS
var barrier_height: float = 0.7
var barrier_base := Color(0.4, 0.38, 0.45)
var barrier_accent := Color(0.88, 0.16, 0.14)
var barrier_light := Color(1.0, 0.65, 0.1)
## Au-delà de 1, la variante la plus éclairée de la barrière.
var barrier_glow: float = 1.0
## La même barrière sur les parties antigravité, au lieu des blocs bleus.
var barrier_everywhere: bool = false

## Dalles jointes au lieu d'un sol nu (hors herbe).
var paved_ground: bool = false
var water_level: float = Landmarks.WATER

var sky_top := Color(0.07, 0.33, 0.83)
var sky_horizon := Color(0.7, 0.87, 0.97)
var cloud_color := Color(1.0, 0.99, 0.96)
var cloud_shadow := Color(0.66, 0.76, 0.9)
var sky_ground := Color(0.34, 0.38, 0.3)
## Bas : couvert ; haut : dégagé.
var cloud_edge: float = 0.515
var sun_disc_color := Color(1.0, 0.92, 0.7)
## Rayon apparent du disque (degrés).
var sun_size: float = 3.1
var sun_halo: float = 0.22
var sun_spread: float = 90.0
## Hauteur et direction de l'astre dessiné (degrés) ; nul : dans l'axe de la lumière.
var sun_place := Vector2.ZERO
var moon: bool = false
var stars: float = 0.0
var aurora: float = 0.0

## Hauteur de la lumière au-dessus de l'horizon et direction d'où elle vient (degrés).
var light_from := Vector2(36.0, 37.0)
var light_color := Color(1.0, 0.94, 0.82)
var light_energy: float = 1.7
var ambient_color := Color(0.62, 0.72, 0.9)
var ambient_energy: float = 0.62
var ambient_sky: float = 0.35
var fog_color := Color(0.68, 0.84, 0.97)
var fog_density: float = 0.00042
var fog_sky: float = 0.0
var exposure: float = 1.12

## Éclat des lampes et fenêtres du décor.
var lamps: float = 0.6
var window_warm := Color(1.0, 0.62, 0.2)
var window_cool := Color(0.15, 0.75, 1.0)

var weather: Weather = Weather.NONE
var weather_color := Color.WHITE


## Vecteur unitaire vers un point du ciel ; direction 0 au nord (-Z), 90 à l'est.
static func toward(place: Vector2) -> Vector3:
	var high := deg_to_rad(place.x)
	var around := deg_to_rad(place.y)
	return Vector3(sin(around) * cos(high), sin(high), -cos(around) * cos(high))


## Route éclairée, mouillée ou pavée : réglages de road.gdshader communs à toutes les sections.
func dress_road(material: ShaderMaterial) -> void:
	material.set_shader_parameter("kind", road)
	material.set_shader_parameter("wetness", wetness)
	material.set_shader_parameter("line_color", line_color)
	material.set_shader_parameter("kerb_color", kerb_color)
	material.set_shader_parameter("kerb_light", kerb_light)
	material.set_shader_parameter("kerb_width", kerb_width)
	material.set_shader_parameter("edge_glow", edge_glow)
	material.set_shader_parameter("dashes", 1.0 if dashes else 0.0)
	material.set_shader_parameter("borders", 1.0 if borders else 0.0)
	material.set_shader_parameter("arrows", 1.0 if arrows else 0.0)
	material.set_shader_parameter("water_level", water_level)


func barrier_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/barrier_themed.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("kind", barrier)
	material.set_shader_parameter("top", barrier_height)
	material.set_shader_parameter("base_color", barrier_base)
	material.set_shader_parameter("accent_color", barrier_accent)
	material.set_shader_parameter("light_color", barrier_light)
	material.set_shader_parameter("light", barrier_glow)
	material.set_shader_parameter("bay", BAY)
	return material


## Ciel et brouillard, à partir d'un environnement qui n'est pas modifié (il sert aussi au menu).
func dress_environment(base: Environment) -> Environment:
	var environment := base.duplicate() as Environment
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/sky.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("top_color", sky_top)
	material.set_shader_parameter("horizon_color", sky_horizon)
	material.set_shader_parameter("cloud_color", cloud_color)
	material.set_shader_parameter("cloud_shadow", cloud_shadow)
	material.set_shader_parameter("ground_color", sky_ground)
	material.set_shader_parameter("cloud_edge", cloud_edge)
	material.set_shader_parameter("sun_color", sun_disc_color)
	material.set_shader_parameter("sun_disc", cos(deg_to_rad(sun_size)))
	material.set_shader_parameter("sun_halo", sun_halo)
	material.set_shader_parameter("sun_spread", sun_spread)
	material.set_shader_parameter("sun_place", toward(sun_place) if sun_place != Vector2.ZERO else Vector3.ZERO)
	material.set_shader_parameter("moon", 1.0 if moon else 0.0)
	material.set_shader_parameter("stars", stars)
	material.set_shader_parameter("aurora", aurora)
	sky.sky_material = material
	environment.sky = sky
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = ambient_energy
	environment.ambient_light_sky_contribution = ambient_sky
	environment.fog_light_color = fog_color
	environment.fog_density = fog_density
	environment.fog_sky_affect = fog_sky
	environment.tonemap_exposure = exposure
	return environment


func dress_sun(sun: DirectionalLight3D) -> void:
	sun.look_at_from_position(Vector3.ZERO, -toward(light_from))
	sun.light_color = light_color
	sun.light_energy = light_energy


func dress_scenery(material: ShaderMaterial) -> void:
	material.set_shader_parameter("lamps", lamps)
	material.set_shader_parameter("window_warm", window_warm)
	material.set_shader_parameter("window_cool", window_cool)
