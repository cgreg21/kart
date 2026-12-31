class_name InkWidget
extends HudWidget
## Encre du poulpe sur l'écran du joueur : des taches éclatent, coulent, puis sèchent. Le bas du milieu reste dégagé : on devine toujours la route.
## Les formes sont tirées au sort à chaque jet ; ink_widget.gdshader les fond, les fait couler et les fait briller.

## Place (part de l'écran) et rayon (part de sa hauteur) de chaque tache ; bougés à chaque jet.
const SPOTS: Array[Vector3] = [Vector3(0.45, 0.29, 0.155), Vector3(0.22, 0.3, 0.145), Vector3(0.74, 0.27, 0.15), Vector3(0.27, 0.63, 0.1),
	Vector3(0.75, 0.6, 0.115), Vector3(0.08, 0.55, 0.11), Vector3(0.93, 0.5, 0.11), Vector3(0.6, 0.11, 0.075), Vector3(0.34, 0.09, 0.08)]
## Rayons, coulures et gouttes par tache, comme dans la matière.
const RAYS := 6
const DRIPS := 3
const DROPS := 4
const FADE := 1.1

var _since: float = INF
var _last: float = 0.0
var _hazards: PackedFloat32Array = []
## Place prise par chaque tache, au plus juste, en rayons : tout ce qu'elle couvre est calculé.
var _areas: Array[Rect2] = []
var _ink := ShaderMaterial.new()
## Images pendant lesquelles il se dessine, minuscule, pour que le premier jet ne fige rien.
var _warming: int = 3


func _init() -> void:
	_ink.shader = preload("res://ui/hud/ink_widget.gdshader")
	_ink.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
	material = _ink
	clip_contents = true # En écran partagé, rien ne déborde chez le voisin.


func _process(delta: float) -> void:
	var left := viewed.kart.items.inked
	_since += delta
	if left > _last: # Nouveau jet.
		_since = 0.0
		_spill()
	_last = left
	if _warming > 0:
		_warming -= 1
	visible = left > 0.0 or _warming > 0
	if visible:
		_flow()
	super(delta)


func _state() -> Array:
	return [_hazards, size, _last > 0.0]


## Tire au sort la forme de chaque tache.
func _spill() -> void:
	var limbs: PackedVector4Array = []
	_hazards.clear()
	_areas.clear()
	for i: int in SPOTS.size():
		_hazards.append(randf())
		var start := randf() * TAU
		var area := Rect2(-1, -1, 2, 2)
		var way := randf() * TAU # Sens du jet : les rayons y sont plus longs.
		for k: int in RAYS:
			var angle := start + TAU * (k + randf_range(-0.32, 0.32)) / RAYS
			var reach := randf_range(0.7, 1.12) + maxf(cos(angle - way), 0.0) * randf_range(0.0, 0.65)
			var tip := Vector2.from_angle(angle) * reach
			limbs.append(Vector4(tip.x, tip.y, randf_range(0.07, 0.26), randf_range(0.18, 0.46)))
			area = area.merge(Rect2(tip, Vector2.ZERO).grow(limbs[-1].z + 0.08))
		for k: int in DRIPS:
			limbs.append(Vector4((k - 1) * 0.42 + randf_range(-0.14, 0.14), randf_range(0.4, 1.4), randf_range(0.05, 0.1), randf_range(0.1, 0.9)))
			area = area.expand(Vector2(0, 0.6 + limbs[-1].y))
		for k: int in DROPS:
			var out := Vector2.from_angle(way + randf_range(-1.3, 1.3) if k < 3 else randf() * TAU) * randf_range(1.35, 1.85)
			limbs.append(Vector4(out.x, out.y, randf_range(0.04, 0.13), 0.0))
			area = area.merge(Rect2(out, Vector2.ZERO).grow(limbs[-1].z + 0.04))
		_areas.append(area.grow_individual(area.position.x * -0.12, area.position.y * -0.12, area.end.x * 0.12, 0.05)) # Le rebond la dépasse un instant.
	_ink.set_shader_parameter(&"limbs", limbs)


func _flow() -> void:
	var fade := smoothstep(0.0, FADE, _last)
	var blots: PackedVector4Array = []
	for i: int in SPOTS.size():
		var age := _since - 0.05 * i
		# Elle s'écrase avec un léger rebond.
		var spread := smoothstep(0.0, 0.1, age) * (1.0 + 0.16 * exp(-age * 9.0) * cos(age * 26.0))
		blots.append(Vector4(age if _last > 0.0 else 0.0, spread, 1.0 - fade, _hazards[i] if i < _hazards.size() else 0.0))
	_ink.set_shader_parameter(&"blots", blots)


func _draw() -> void:
	var scales: PackedFloat32Array = []
	for i: int in SPOTS.size():
		var luck := _hazards[i] if i < _hazards.size() else 0.0
		var wander := Vector2.from_angle(luck * 50.0) * 0.045
		var radius := SPOTS[i].z * size.y * (0.88 + 0.24 * fposmod(luck * 7.0, 1.0)) if _last > 0.0 else 1.0
		var center := Vector2(SPOTS[i].x + wander.x, SPOTS[i].y + wander.y) * size
		var area := _areas[i] if i < _areas.size() else Rect2(-1, -1, 2, 2)
		scales.append(maxf(radius * get_screen_transform().get_scale().y, 1.0))
		var corners: PackedVector2Array = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		var places: PackedVector2Array = []
		for corner: Vector2 in corners:
			places.append(center + corner * radius)
		for k: int in corners.size(): # Le numéro de la tache voyage dans l'abscisse.
			corners[k].x += i * 8.0 + 4.0
		draw_polygon(places, [Color.WHITE], corners)
	_ink.set_shader_parameter(&"scales", scales)
