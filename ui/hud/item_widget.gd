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
	var held := viewed.kart.items.held.size() + viewed.kart.items.orbit
	if held > _count:
		_pop = 1.0
	_count = held
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	super(delta)


## Un objet tenu bouge ; un emplacement vide, non.
func _state() -> Array:
	var items := viewed.kart.items
	var still := items.held.is_empty() and items.roulette <= 0.0 and items.shield <= 0.0 \
			and items.orbit == 0 and items.comet <= 0.0 and items.ghost <= 0.0 and items.giant <= 0.0 \
			and items.shark <= 0.0 and items.dizzy <= 0.0 and items.spicy <= 0.0 and _pop <= 0.0
	return [0] if still else super()


func _draw() -> void:
	var items := viewed.kart.items
	# Des objets identiques à la suite forment une seule pile.
	var stacks: Array[Vector2i] = []
	if items.orbit > 0: # Les palets en orbite partent avant le reste.
		stacks.append(Vector2i(ItemCatalog.Kind.PUCK, items.orbit))
	for kind: ItemCatalog.Kind in items.held:
		if race.trial and not stacks.is_empty() and stacks[-1].x == kind:
			stacks[-1].y += 1
		else:
			stacks.append(Vector2i(kind, 1))
	if not items.held.is_empty() and items.held[0] == ItemCatalog.Kind.BOOMERANG and items.orbit == 0: # Lancers restants.
		stacks[0].y = items.throws if items.throws > 0 else ItemController.THROWS
	var ready := Vector2(size.x / 2.0 - 22.0, 66.0)
	var spare := ready + Vector2(88.0, -14.0)
	_slot(spare, SPARE_RADIUS, stacks[1] if stacks.size() > 1 else Vector2i(-1, 0), items.roulette if stacks.size() == 1 or items.pending > 1 else 0.0)
	_slot(ready, READY_RADIUS * (1.0 + 0.18 * _pop), stacks[0] if not stacks.is_empty() else Vector2i(-1, 0), items.roulette if stacks.is_empty() else 0.0)
	if not stacks.is_empty():
		text(ready + Vector2(0, READY_RADIUS + 30.0), ItemCatalog.NAMES[stacks[0].x].to_upper(), 17, ItemCatalog.COLORS[stacks[0].x].lightened(0.3), 0.5)
	# Temps restant de la Bulle, de la Comète et du Fantôme autour de l'emplacement.
	_timer(ready, 12.0, items.shield / ItemController.SHIELD_TIME, ItemCatalog.Kind.BUBBLE)
	_timer(ready, 18.0, items.comet / ItemController.COMET.duration, ItemCatalog.Kind.COMET)
	_timer(ready, 18.0, items.giant / ItemController.GIANT.duration, ItemCatalog.Kind.GIANT)
	_timer(ready, 18.0, items.shark / ItemController.SHARK_TIME, ItemCatalog.Kind.SHARK)
	_timer(ready, 18.0, items.spicy / ItemController.PEPPER.duration, ItemCatalog.Kind.CHILI)
	_timer(ready, 24.0, items.dizzy / ItemController.DIZZY_TIME, ItemCatalog.Kind.DIZZY)
	_timer(ready, 18.0, items.ghost / ItemController.GHOST_TIME, ItemCatalog.Kind.GHOST)


func _timer(center: Vector2, gap: float, left: float, kind: ItemCatalog.Kind) -> void:
	if left > 0.0:
		draw_arc(center, READY_RADIUS + gap, -PI / 2.0, -PI / 2.0 + TAU * left, 48, NIGHT, 8.0, true)
		draw_arc(center, READY_RADIUS + gap, -PI / 2.0, -PI / 2.0 + TAU * left, 48, ItemCatalog.COLORS[kind], 5.0, true)


func _slot(center: Vector2, radius: float, stack: Vector2i, roulette: float) -> void:
	var filled := stack.x >= 0
	var color := ItemCatalog.COLORS[stack.x] if filled else TEAL
	disc(center, radius, INK)
	draw_arc(center, radius + 2.0, 0.0, TAU, 48, NIGHT, 11.0, true)
	draw_arc(center, radius, 0.0, TAU, 48, color, 5.0, true)
	draw_arc(center, radius + 5.0, 0.0, TAU, 48, RIM, 3.0, true)
	if filled:
		ItemIcons.paint(self, stack.x as ItemCatalog.Kind, center, radius * 0.6, _time)
		if stack.y > 1:
			text(center + Vector2(radius * 0.62, radius * 0.86), "×%d" % stack.y, 24, PAPER, 0.5)
	elif roulette > 0.0:
		var step := _time * 11.0
		var kind := int(step) % ItemCatalog.NAMES.size()
		ItemIcons.paint(self, kind as ItemCatalog.Kind, center + Vector2(0, (fposmod(step, 1.0) - 0.5) * radius * 0.35), radius * 0.56, _time)
