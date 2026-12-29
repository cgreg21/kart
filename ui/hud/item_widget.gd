class_name ItemWidget
extends HudWidget
## Deux emplacements d'objet : le premier est prêt, le second en réserve.

const READY_RADIUS := 46.0
const SPARE_RADIUS := 30.0

var _time: float = 0.0
var _pop: float = 0.0
var _count: int = 0


func _process(delta: float) -> void:
	_time += delta
	var held := viewed.kart.items.held.size()
	if held > _count:
		_pop = 1.0
	_count = held
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	super(delta)


## Un objet tenu bouge ; un emplacement vide, non.
func _state() -> Array:
	var items := viewed.kart.items
	var still := items.held.is_empty() and items.roulette <= 0.0 and items.shield <= 0.0 and _pop <= 0.0
	return [0] if still else super()


func _draw() -> void:
	var items := viewed.kart.items
	# Des objets identiques à la suite forment une seule pile.
	var stacks: Array[Vector2i] = []
	for kind: ItemCatalog.Kind in items.held:
		if race.trial and not stacks.is_empty() and stacks[-1].x == kind:
			stacks[-1].y += 1
		else:
			stacks.append(Vector2i(kind, 1))
	var ready := Vector2(size.x / 2.0 - 22.0, 66.0)
	var spare := ready + Vector2(78.0, -14.0)
	_slot(spare, SPARE_RADIUS, stacks[1] if stacks.size() > 1 else Vector2i(-1, 0), items.roulette if stacks.size() == 1 else 0.0)
	_slot(ready, READY_RADIUS * (1.0 + 0.18 * _pop), stacks[0] if not stacks.is_empty() else Vector2i(-1, 0), items.roulette if stacks.is_empty() else 0.0)
	if not stacks.is_empty():
		text(ready + Vector2(0, READY_RADIUS + 24.0), ItemCatalog.NAMES[stacks[0].x].to_upper(), 17, ItemCatalog.COLORS[stacks[0].x].lightened(0.3), 0.5)
	if items.shield > 0.0: # Temps restant de la Bulle autour de l'emplacement.
		draw_arc(ready, READY_RADIUS + 7.0, -PI / 2.0, -PI / 2.0 + TAU * items.shield / ItemController.SHIELD_TIME, 48,
				ItemCatalog.COLORS[ItemCatalog.Kind.BUBBLE], 5.0, true)


func _slot(center: Vector2, radius: float, stack: Vector2i, roulette: float) -> void:
	var filled := stack.x >= 0
	var color := ItemCatalog.COLORS[stack.x] if filled else FADED
	_hexagon(center, radius, INK)
	_hexagon(center, radius, Color(color, 1.0 if filled else 0.45), 3.5)
	if filled:
		ItemIcons.paint(self, stack.x as ItemCatalog.Kind, center, radius * 0.6, _time)
		if stack.y > 1:
			text(center + Vector2(radius * 0.62, radius * 0.86), "×%d" % stack.y, 24, PAPER, 0.5)
	elif roulette > 0.0:
		var step := _time * 11.0
		var kind := int(step) % ItemCatalog.NAMES.size()
		ItemIcons.paint(self, kind as ItemCatalog.Kind, center + Vector2(0, (fposmod(step, 1.0) - 0.5) * radius * 0.35), radius * 0.56, _time)


func _hexagon(center: Vector2, radius: float, color: Color, width: float = 0.0) -> void:
	var points: PackedVector2Array = []
	for i: int in 6:
		points.append(center + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * radius)
	if width == 0.0:
		shape(points, color)
	else:
		points.append(points[0])
		points.append(points[1])
		draw_polyline(points, color, width, true)
