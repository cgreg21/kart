class_name ShieldBubble
extends MeshInstance3D
## Bulle de protection d'un kart : elle gonfle d'un coup en tremblant, s'use à vue d'œil sur la fin, puis éclate en gouttelettes.

## Assez large pour les pneus du plus trapu et la tête de son pilote (m, avant l'échelle du kart).
const RADII := Vector3(1.66, 1.45, 1.9)
const CENTER := Vector3(0, 0.72, 0)
const SWELL_TIME := 0.45
const BURST_TIME := 0.2
## Déviation de l'image au bord de la lentille (m), et distances à la caméra entre lesquelles elle s'éteint (m).
const BEND := 0.8
const LENS_FADE := Vector2(12.0, 20.0)
## Elle s'use pendant les dernières secondes.
const WORN_TIME := 2.0

var _items: ItemController
var _material := ShaderMaterial.new()
## Réfraction : dessinée avant la paroi et les effets, qu'elle ne peut donc pas effacer.
var _lens := MeshInstance3D.new()
var _glass := ShaderMaterial.new()
var _drops: CPUParticles3D
var _age: float = 0.0
## Éclatement, de 0 à 1.
var _burst: float = 0.0
var _jelly: float = 0.0


func _init() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	mesh = sphere
	_material.shader = preload("res://gameplay/effects/shield_bubble.gdshader")
	_material.set_shader_parameter(&"tint", ItemCatalog.COLORS[ItemCatalog.Kind.BUBBLE])
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.shader = preload("res://gameplay/effects/shield_lens.gdshader")
	_glass.render_priority = -10
	_lens.mesh = sphere
	_lens.material_override = _glass
	_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lens)
	position = CENTER
	visible = false


func _ready() -> void:
	set_process(false) # Rangée, elle ne calcule rien ; dans _init(), Godot l'annulerait à l'entrée en scène.


## `drops` : sœur de la bulle, qui projette les gouttelettes.
func setup(items: ItemController, drops: CPUParticles3D) -> void:
	_items = items
	_drops = drops
	items.shield_changed.connect(_on_changed)


static func droplets() -> CPUParticles3D:
	var drops := Puffs.emitter(Puffs.bubble_material(), 26, 0.55, 0.22, 0.3, Puffs.gradient(
			[0.0, 0.6, 1.0], [Color(1.3, 1.3, 1.3), Color(1.2, 1.2, 1.2, 0.9), Color(1, 1, 1, 0)]))
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.local_coords = true # Elles accompagnent le kart au lieu de rester sur la route.
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	drops.emission_sphere_radius = 1.35
	drops.position = CENTER
	drops.direction = Vector3.UP
	drops.spread = 120.0
	drops.initial_velocity_min = 1.0
	drops.initial_velocity_max = 3.2
	drops.gravity = Vector3.DOWN * 9.0
	return drops


func _on_changed(active: bool) -> void:
	if active:
		_age = 0.0
		_burst = 0.0
		_jelly = 1.0
	elif visible:
		_burst = 0.001
		_drops.restart()
	visible = active or _burst > 0.0
	set_process(visible)
	if visible:
		_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	if _burst > 0.0:
		_burst += delta / BURST_TIME
		if _burst >= 1.0:
			visible = false
			set_process(false)
			return
	_jelly = KartMath.damp(_jelly, 0.0, 3.0, delta)
	var worn := smoothstep(WORN_TIME, 0.0, _items.shield) if _burst <= 0.0 else 0.0
	# Gonfle au-delà de sa taille, puis se stabilise.
	var t := clampf(_age / SWELL_TIME, 0.0, 1.0)
	var swell := 1.0 - pow(1.0 - t, 3.0) * cos(t * 7.0)
	scale = RADII * maxf(swell, 0.05) * (1.0 + 0.14 * _burst)
	_material.set_shader_parameter(&"jelly", maxf(_jelly, worn * 0.5))
	_material.set_shader_parameter(&"worn", worn)
	_material.set_shader_parameter(&"burst", _burst)
	_refract()


## La copie de l'écran coûte cher : pas de lentille au loin, ni à trois ou quatre joueurs.
func _refract() -> void:
	var near := smoothstep(LENS_FADE.y, LENS_FADE.x, sqrt(maxf(RacingCameraRig.nearest_squared(self), 0.0)))
	_lens.visible = near > 0.0 and Graphics.views < 3
	if _lens.visible:
		_glass.set_shader_parameter(&"bend", BEND * near)
		_glass.set_shader_parameter(&"jelly", _jelly)
		_glass.set_shader_parameter(&"burst", _burst)
