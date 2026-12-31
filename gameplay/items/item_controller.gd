class_name ItemController
extends Node
## Objets portés par un kart : tirage, deux emplacements, utilisation, et effets qui durent (bulle, palets en orbite, comète…).
## Purement jeu : ShieldBubble et ItemAura dessinent ces effets.

signal picked_up
signal received(kind: ItemCatalog.Kind)
signal used(kind: ItemCatalog.Kind)
signal shield_changed(active: bool)
## Palet en orbite perdu, lancé ou brisé.
signal orbit_changed
## Le Fantôme rapporte un objet pris à `victim`.
signal stolen(victim: KartController)
## La foudre vient de tomber sur ce kart ; `blocked` : une protection l'a encaissée.
signal struck_down(blocked: bool)
## L'encre d'un poulpe vient de recouvrir ce kart.
signal splashed
## Ce kart vient d'échanger sa place avec un autre.
signal swapped

const SLOTS := 2
const ROULETTE_TIME := 1.3
const SHIELD_TIME := 8.0
const WAVE_RADIUS := 10.0
const TURBINE := preload("res://resources/boosts/turbine.tres")
const COMET := preload("res://resources/boosts/comet.tres")
const MAGNET := preload("res://resources/boosts/magnet.tres")

const TRIO := 3
## Distance (m) à laquelle un palet en orbite frappe un voisin, et répit entre deux coups (s).
const ORBIT_REACH := 2.7
const ORBIT_REST := 0.4
const COMET_REACH := 2.3
const GHOST_TIME := 5.0
## Portée de l'Aimant, distance où il lâche sa cible (m), et vitesse gardée par celle-ci.
const MAGNET_RANGE := 90.0
const MAGNET_RELEASE := 3.5
const MAGNET_HOLD := 0.88
## Orage : le nuage se forme, puis la foudre ralentit et rapetisse le kart.
const STORM_DELAY := 0.8
const STRUCK_TIME := 4.0
const STRUCK_PACE := 0.76
## Un boomerang rattrapé se relance.
const THROWS := 2
## Ressort : élan vers le haut (m/s), durée au plus, et portée de l'écrasement sous le kart (à plat, puis en hauteur).
const SPRING_SPEED := 14.0
const SPRING_TIME := 1.4
const STOMP := Vector2(2.5, 2.3)
## Encre : le poulpe gonfle, puis arrose ; un turbo sèche les taches plus vite.
const INK_DELAY := 0.4
const INK_TIME := 5.0
const INK_DRYING := 2.5
## Géant : taille atteinte et portée à laquelle il aplatit les autres (m) ; aplati, on reste une galette un moment.
const GIANT := preload("res://resources/boosts/giant.tres")
const GIANT_SIZE := 1.7
const GIANT_REACH := 3.0
const FLAT_TIME := 2.6
const FLAT_PACE := 0.85
## Givre : adhérence gardée sur le verglas, et temps qu'elle met à revenir.
const ICE_GRIP := 0.13
const SLIP_TIME := 0.7
## Durée de la fumée après une brûlure (s).
const SINGE_TIME := 2.2
## Échange : un signe avant de permuter, et distance au plus (m).
const SWAP_DELAY := 0.55
const SWAP_RANGE := 90.0
## Requin : durée, vitesse (m/s), vitesse à laquelle il rend le kart, et portée de ses coups de nez.
const SHARK_TIME := 4.5
const SHARK_SPEED := 50.0
const SHARK_RELEASE := 33.0
const SHARK_REACH := 2.9
## Vertige : rayon (m) et durée (s) ; la direction d'un joueur s'inverse, l'IA titube.
const DIZZY_RANGE := 26.0
const DIZZY_TIME := 3.5

## Sablier : allure gardée dans le dôme.
const BOG_PACE := 0.42
const PEPPER := preload("res://resources/boosts/pepper.tres")

var held: Array[ItemCatalog.Kind] = []
## Renseignés par RaceManager : place (0 = premier, 1 = dernier), kart à rattraper, tracé.
var standing: float = 0.5
var target_ahead: KartController
var tracker: RouteTracker
var random := RandomNumberGenerator.new()
var roulette: float = 0.0
## Objets que donnera le tirage en cours : deux pour une double caisse.
var pending: int = 0
## Temps restant (s) de chaque effet ; 0 : inactif.
var shield: float = 0.0
var comet: float = 0.0
var ghost: float = 0.0
var magnet: float = 0.0
var cloud: float = 0.0
var struck: float = 0.0
## Temps pendant lequel l'Aimant d'un autre retient ce kart.
var dragged: float = 0.0
var magnet_target: KartController
## Palets en orbite ; ils occupent un emplacement et partent un par un.
var orbit: int = 0
## Lancers restants du boomerang en main (0 : il est neuf) et boomerangs en l'air, dont l'emplacement reste réservé.
var throws: int = 0
var flying: int = 0
var spring: float = 0.0
var inked: float = 0.0
var giant: float = 0.0
var flat: float = 0.0
var slippery: float = 0.0
var dizzy: float = 0.0
var shark: float = 0.0
## Temps pendant lequel il crache encore le feu.
var spicy: float = 0.0
## Fumée d'un kart brûlé par un Piment : sans effet sur la conduite.
var singed: float = 0.0
## Pris dans le dôme d'un Sablier.
var bogged: float = 0.0
## Route que suit le Requin, et écart à son axe.
var guide: RouteGuide
var guide_side: float = 0.0
## Échange en cours : temps avant la permutation, chez les deux karts ; seul le lanceur a un partenaire.
var swapping: float = 0.0
var swap_partner: KartController
## Course finie : plus personne ne prend sa place.
var retired: bool = false

var _kart: KartController
var _was_pressed: bool = false
var _orbit_rest: float = 0.0
var _ink_due: float = 0.0


func _ready() -> void:
	_kart = get_parent() as KartController
	_kart.spun_out.connect(func() -> void:
		magnet = 0.0
		spicy = 0.0)


func step(delta: float, command: KartCommand) -> void:
	if roulette > 0.0:
		roulette -= delta
		if roulette <= 0.0:
			_deal()
	if shield > 0.0:
		shield -= delta
		if shield <= 0.0:
			shield_changed.emit(false)
	comet = maxf(comet - delta, 0.0)
	ghost = maxf(ghost - delta, 0.0)
	struck = maxf(struck - delta, 0.0)
	dragged = maxf(dragged - delta, 0.0)
	giant = maxf(giant - delta, 0.0)
	flat = maxf(flat - delta, 0.0)
	slippery = maxf(slippery - delta, 0.0)
	dizzy = maxf(dizzy - delta, 0.0)
	spicy = maxf(spicy - delta, 0.0)
	singed = maxf(singed - delta, 0.0)
	bogged = maxf(bogged - delta, 0.0)
	if swapping > 0.0:
		_count_swap(delta)
	_orbit_rest = maxf(_orbit_rest - delta, 0.0)
	if shark > 0.0:
		_swim(delta)
	if comet > 0.0:
		_ram(COMET_REACH)
	elif giant > 0.0:
		_flatten()
	elif orbit > 0 and _orbit_rest <= 0.0 and _ram(ORBIT_REACH):
		_spend_orbiter()
	if magnet > 0.0:
		_pull(delta)
	if spring > 0.0:
		_fall_on(delta)
	inked = maxf(inked - delta * (INK_DRYING if _kart.boost.is_active() else 1.0), 0.0)
	if _ink_due > 0.0:
		_ink_due -= delta
		if _ink_due <= 0.0:
			_splash()
	if cloud > 0.0:
		cloud -= delta
		if cloud <= 0.0:
			_strike()
	if command.use_item and not _was_pressed:
		if orbit > 0:
			_launch(null, command.look_back)
			orbit -= 1
			orbit_changed.emit()
			used.emit(ItemCatalog.Kind.PUCK)
		elif not held.is_empty() and _is_usable(held[0]): # Sans partenaire ou sans cible, l'objet reste en main.
			_use(held.pop_front(), command.look_back)
	_was_pressed = command.use_item


## Objet que donnera le prochain appui, ou -1.
func next() -> int:
	return ItemCatalog.Kind.PUCK if orbit > 0 else (-1 if held.is_empty() else held[0])


func can_pick_up() -> bool:
	return roulette <= 0.0 and _free_slots() > 0


## Lance le tirage de `count` objets, autant qu'il y a d'emplacements libres.
func pick_up(count: int = 1) -> void:
	if can_pick_up():
		pending = mini(count, _free_slots())
		roulette = ROULETTE_TIME
		picked_up.emit()


func give(kind: ItemCatalog.Kind) -> void:
	if held.size() < SLOTS:
		held.append(kind)
		received.emit(kind)


## Vrai si une protection a encaissé le choc à la place du kart.
func absorb_hit() -> bool:
	if _is_unstoppable():
		return true
	if orbit > 0:
		_spend_orbiter()
		return true
	if shield <= 0.0:
		return false
	shield = 0.0
	shield_changed.emit(false)
	_pop(Explosion.Style.BUBBLE) # La bulle éclate d'elle-même : ShieldBubble.
	return true


## Part de la vitesse que laissent la foudre, l'Aimant d'un autre et le Sablier.
func pace() -> float:
	return (STRUCK_PACE if struck > 0.0 else 1.0) * (MAGNET_HOLD if dragged > 0.0 else 1.0) * (FLAT_PACE if flat > 0.0 else 1.0) \
			* (BOG_PACE if bogged > 0.0 else 1.0)


## Part d'adhérence que laisse le verglas ; elle revient peu à peu.
func grip() -> float:
	return lerpf(1.0, ICE_GRIP, minf(slippery / SLIP_TIME * 2.0, 1.0)) if slippery > 0.0 else 1.0


## Taille du kart sous l'effet du Géant : 1 à GIANT_SIZE.
func bulk() -> float:
	if giant <= 0.0:
		return 1.0
	return lerpf(1.0, GIANT_SIZE, smoothstep(0.0, 0.5, GIANT.duration - giant) * smoothstep(0.0, 0.4, giant))


## Roule sur du verglas.
func slip() -> void:
	if not _is_unstoppable():
		slippery = SLIP_TIME


## Pris dans le dôme d'un Sablier ; appelé à chaque pas tant qu'il y roule. Sans effet dans l'élan d'un saut.
func bog_down() -> void:
	if not _is_unstoppable() and not (tracker and tracker.nears_gap()):
		bogged = 0.15


func _is_unstoppable() -> bool:
	return comet > 0.0 or ghost > 0.0 or giant > 0.0 or shark > 0.0


## Les deux karts doivent rouler, en course, et pas trop loin l'un de l'autre : on ne se retrouve ni en vol, ni au bout du treuil.
func can_swap() -> bool:
	return swapping <= 0.0 and tracker != null and not retired and _may_swap(_kart) and target_ahead != null and not target_ahead.items.retired \
			and target_ahead.items.tracker != null and target_ahead.items.swapping <= 0.0 and _may_swap(target_ahead) \
			and target_ahead.global_position.distance_to(_kart.global_position) < SWAP_RANGE


static func _may_swap(kart: KartController) -> bool:
	return kart.grounded and not kart.carried and kart.items.shark <= 0.0


func _is_usable(kind: ItemCatalog.Kind) -> bool:
	match kind:
		ItemCatalog.Kind.SWAP: return can_swap()
		ItemCatalog.Kind.SHARK: return tracker != null
		ItemCatalog.Kind.ANVIL: return leader() != null
	return true


## Le mieux placé des autres karts encore en course.
func leader() -> KartController:
	var best: KartController = null
	for other: KartController in _others():
		if not other.items.retired and not other.carried and (best == null or other.items.standing < best.items.standing):
			best = other
	return best


## Foudre annoncée par un nuage. Un Fantôme ou une Comète passent au travers.
func gather_cloud() -> void:
	if cloud <= 0.0 and not _kart.carried:
		cloud = STORM_DELAY


func _free_slots() -> int:
	return SLOTS - held.size() - (1 if orbit > 0 else 0) - flying


## Le boomerang revient : il reprend la première place, sauf s'il est usé ou si les mains sont pleines.
func catch_boomerang(left: int) -> void:
	if left > 0 and held.size() < SLOTS:
		throws = left
		held.push_front(ItemCatalog.Kind.BOOMERANG)
		received.emit(ItemCatalog.Kind.BOOMERANG)


## Perd l'objet prêt à servir ; -1 : il n'y en avait pas.
func lose_item() -> int:
	if held.is_empty():
		return -1
	if held[0] == ItemCatalog.Kind.BOOMERANG:
		throws = 0
	return held.pop_front()


## Le poulpe d'un autre va arroser ce kart.
func await_ink() -> void:
	if not _kart.carried:
		_ink_due = INK_DELAY


## Fin du tirage ; une double caisse donne deux objets différents.
func _deal() -> void:
	var first := ItemCatalog.draw(random, standing)
	give(first)
	if pending > 1:
		var second := ItemCatalog.draw(random, standing)
		while second == first:
			second = ItemCatalog.draw(random, standing)
		give(second)
	pending = 0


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
		ItemCatalog.Kind.TRIO:
			orbit = TRIO
			_orbit_rest = ORBIT_REST
			orbit_changed.emit()
		ItemCatalog.Kind.BOMB:
			ItemBomb.throw(_kart, backwards)
		ItemCatalog.Kind.COMET:
			comet = COMET.duration
			struck = 0.0
			_kart.boost.trigger(COMET)
		ItemCatalog.Kind.MAGNET:
			_grab()
		ItemCatalog.Kind.STORM:
			for other: KartController in _others():
				if other.items.standing < standing:
					other.items.gather_cloud()
		ItemCatalog.Kind.GHOST:
			ghost = GHOST_TIME
			_steal()
		ItemCatalog.Kind.BOOMERANG:
			var left := (throws if throws > 0 else THROWS) - 1
			throws = 0
			ItemBoomerang.throw(_kart, left, backwards)
		ItemCatalog.Kind.SPRING:
			spring = SPRING_TIME
			_kart.leap(SPRING_SPEED)
		ItemCatalog.Kind.INK:
			for other: KartController in _others():
				if other.items.standing < standing:
					other.items.await_ink()
		ItemCatalog.Kind.MIMIC:
			ItemMimic.drop(_kart)
		ItemCatalog.Kind.GIANT:
			giant = GIANT.duration
			struck = 0.0
			flat = 0.0
			_kart.boost.trigger(GIANT)
		ItemCatalog.Kind.TORNADO:
			ItemTornado.release(_kart, tracker)
		ItemCatalog.Kind.ICE:
			ItemIce.spread(_kart)
		ItemCatalog.Kind.SWAP:
			if can_swap():
				swap_partner = target_ahead
				swapping = SWAP_DELAY
				swap_partner.items.swapping = SWAP_DELAY
		ItemCatalog.Kind.SHARK:
			if tracker:
				_board_shark()
		ItemCatalog.Kind.ANVIL:
			var first := leader()
			if first:
				ItemAnvil.drop(_kart, first)
		ItemCatalog.Kind.DIZZY:
			for other: KartController in _others():
				if other.global_position.distance_to(_kart.global_position) < DIZZY_RANGE and not other.carried and not other.items.absorb_hit():
					other.items.dizzy = DIZZY_TIME
		ItemCatalog.Kind.CHILI:
			spicy = PEPPER.duration
			_kart.boost.trigger(PEPPER)
			ItemFire.trail(_kart)
		ItemCatalog.Kind.SNOWBALL:
			ItemSnowball.roll(_kart, tracker)
		ItemCatalog.Kind.HOURGLASS:
			ItemHourglass.drop(_kart)
	used.emit(kind)


func _launch(target: KartController, backwards: bool) -> void:
	var projectile := ItemProjectile.new()
	projectile.setup(_kart, target, tracker, backwards)
	_kart.get_parent().add_child(projectile)
	SunShade.dress_late(projectile)


## Repousse les karts proches et détruit projectiles et pièges.
func _wave() -> void:
	_pop(Explosion.Style.WAVE)
	for other: KartController in _others():
		if other.global_position.distance_to(_kart.global_position) < WAVE_RADIUS:
			other.take_hit(_kart)
	for node: Node in get_tree().get_nodes_in_group("items"):
		if (node as Node3D).global_position.distance_to(_kart.global_position) < WAVE_RADIUS:
			Explosion.shatter(node as Node3D, _kart.up())
			node.queue_free()


func _others() -> Array[KartController]:
	var result: Array[KartController] = []
	for node: Node in get_tree().get_nodes_in_group("karts"):
		if node != _kart:
			result.append(node as KartController)
	return result


## Renverse les karts à portée ; vrai si l'un d'eux a été touché.
func _ram(reach: float) -> bool:
	var hit := false
	for other: KartController in _others():
		if other.global_position.distance_squared_to(_kart.global_position) < reach * reach and other.is_vulnerable():
			other.take_hit(_kart)
			hit = true
	return hit


func _spend_orbiter() -> void:
	orbit -= 1
	_orbit_rest = ORBIT_REST
	_pop(Explosion.Style.PUCK, 0.7)
	orbit_changed.emit()


## Aimant : le kart de devant le tire, et peine à avancer.
func _grab() -> void:
	magnet_target = target_ahead
	if magnet_target and magnet_target.global_position.distance_to(_kart.global_position) > MAGNET_RANGE:
		magnet_target = null
	magnet = MAGNET.duration
	_kart.boost.trigger(MAGNET)


func _pull(delta: float) -> void:
	magnet = maxf(magnet - delta, 0.0)
	if magnet_target == null:
		return
	magnet_target.items.dragged = 0.1
	var gap := (magnet_target.global_position - _kart.global_position).dot(_kart.forward())
	var near := magnet_target.global_position.distance_to(_kart.global_position) < MAGNET_RELEASE * 3.0
	if near and gap < MAGNET_RELEASE: # Rattrapé ou dépassé.
		magnet = 0.0
		_kart.boost.cancel(MAGNET)


func _strike() -> void:
	cloud = 0.0
	if giant > 0.0: # La foudre rend sa taille au Géant, sans plus.
		giant = 0.0
		_kart.boost.cancel(GIANT)
		struck_down.emit(true)
		return
	if _kart.carried or absorb_hit():
		struck_down.emit(true)
		return
	struck = STRUCK_TIME
	struck_down.emit(false)


## Le Géant roule sur les autres : ils repartent plats comme des galettes.
func _flatten() -> void:
	for other: KartController in _others():
		if other.global_position.distance_squared_to(_kart.global_position) < GIANT_REACH * GIANT_REACH and other.is_vulnerable() and other.take_hit(_kart):
			other.items.flat = FLAT_TIME


func _board_shark() -> void:
	var road := tracker.nearest()
	guide_side = road.basis.x.dot(_kart.global_position - road.origin)
	guide = RouteGuide.new(_kart, tracker, _kart.global_position - road.basis.x * guide_side)
	shark = SHARK_TIME
	struck = 0.0
	flat = 0.0
	dizzy = 0.0
	_kart.board()


## Le Requin renverse ce qu'il croise, et ne lâche le kart que sur une route d'un seul tenant.
func _swim(delta: float) -> void:
	shark -= delta
	_ram(SHARK_REACH)
	if shark <= 0.0:
		if guide.is_steady():
			shark = 0.0
			guide = null
			_kart.leave()
		else:
			shark = 0.01


func shark_speed() -> float:
	return lerpf(SHARK_RELEASE, SHARK_SPEED, smoothstep(0.0, 0.7, shark))


func _count_swap(delta: float) -> void:
	swapping = maxf(swapping - delta, 0.0)
	if swapping > 0.0 or swap_partner == null:
		return
	var partner := swap_partner
	swap_partner = null
	partner.items.swapping = 0.0
	# Tout a pu changer pendant le signe : chute, arrivée, bulle.
	if retired or partner.items.retired or not _may_swap(_kart) or not _may_swap(partner) or partner.items.absorb_hit():
		return
	_kart.trade_places(partner)
	tracker.trade(partner.items.tracker)
	for kart: KartController in [_kart, partner]:
		kart.items.swapped.emit()


func _splash() -> void:
	if _kart.carried or absorb_hit():
		return
	inked = INK_TIME
	splashed.emit()


## Ressort : en retombant, le kart écrase ceux qui passent dessous.
func _fall_on(delta: float) -> void:
	spring = maxf(spring - delta, 0.0)
	if _kart.grounded:
		if spring < SPRING_TIME - 0.2:
			spring = 0.0
		return
	if _kart.velocity.dot(_kart.up()) > 0.0:
		return
	for other: KartController in _others():
		var gap := other.global_position - _kart.global_position
		var below := -gap.dot(_kart.up())
		if below > 0.4 and below < STOMP.y and gap.slide(_kart.up()).length() < STOMP.x:
			other.take_hit(_kart)


## Prend le premier objet du plus proche des karts qui en portent un.
func _steal() -> void:
	var victim: KartController = null
	for other: KartController in _others():
		if other.items.held.is_empty() or other.items.ghost > 0.0:
			continue
		if victim == null or other.global_position.distance_squared_to(_kart.global_position) < victim.global_position.distance_squared_to(_kart.global_position):
			victim = other
	if victim:
		give(victim.items.lose_item() as ItemCatalog.Kind)
		stolen.emit(victim)


func _pop(style: Explosion.Style, size: float = 1.0) -> void:
	Explosion.burst(_kart.get_parent(), style, _kart.global_position + _kart.up() * 0.4, _kart.up(), size, _kart.velocity)
