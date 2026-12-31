class_name KartContacts
extends Node
## Chocs et aspiration entre karts, traités par paires. Le corps physique d'un kart ignore les
## autres karts : le choc reste ainsi arcade, sans blocage ni montée d'un kart sur l'autre.

## Encombrement d'une paire de karts de taille normale, en largeur et en longueur (m).
const CONTACT_WIDTH := 1.35
const CONTACT_LENGTH := 2.2
const CONTACT_HEIGHT := 1.4
## Mesuré sur vidéo : les karts s'écartent de plus d'une largeur en 10 images, sans perdre vitesse ni dérapage.
const MIN_BUMP_SPEED := 7.0
const RESTITUTION := 0.7
const BUMP_COOLDOWN := 0.25
## Appel d'air, valeurs estimées : distance derrière l'autre kart et écart de côté (m).
const DRAFT_RANGE := Vector2(2.0, 14.0)
const DRAFT_HALF_WIDTH := 1.8
## Temps passé derrière un kart avant de déclencher l'aspiration.
const DRAFT_TIME := 0.9
## Sorti du sillage, la charge se vide en ce temps : un écart bref ne la perd pas.
const DRAFT_FADE := 0.6

var karts: Array[KartController] = []

var _cooldowns: Dictionary[int, float] = {}
var _slipstream := preload("res://resources/boosts/slipstream.tres") as BoostSpec
var _antigravity_bump := preload("res://resources/boosts/antigravity_bump.tres") as BoostSpec


func _ready() -> void:
	process_physics_priority = 5 # Après les karts.


func _physics_process(delta: float) -> void:
	for key: int in _cooldowns.keys():
		_cooldowns[key] -= delta
		if _cooldowns[key] <= 0.0:
			_cooldowns.erase(key)
	var drafting: Dictionary[KartController, bool] = {}
	var positions: PackedVector3Array = [] # Lues une fois : 66 paires, presque toutes trop éloignées.
	for kart: KartController in karts:
		positions.append(kart.global_position)
	var reach := DRAFT_RANGE.y * DRAFT_RANGE.y
	for i: int in karts.size():
		for j: int in range(i + 1, karts.size()):
			var offset := positions[j] - positions[i]
			if offset.length_squared() > reach:
				continue
			var a := karts[i]
			var b := karts[j]
			if a.carried or b.carried or a.items.ghost > 0.0 or b.items.ghost > 0.0 or a.items.shark > 0.0 or b.items.shark > 0.0: # On traverse un Fantôme ; un Requin renverse.
				continue
			_collide(a, b, offset, i * 64 + j)
			positions[i] = a.global_position # Le choc a pu les écarter.
			positions[j] = b.global_position
			if _is_behind(a, offset):
				drafting[a] = true
			elif _is_behind(b, -offset):
				drafting[b] = true
	for kart: KartController in karts:
		_draft(kart, kart in drafting, delta)


func _collide(a: KartController, b: KartController, offset: Vector3, key: int) -> void:
	var size := (a.stats.size * a.items.bulk() + b.stats.size * b.items.bulk()) / 2.0
	if offset.length_squared() > CONTACT_LENGTH * CONTACT_LENGTH * size * size + CONTACT_HEIGHT * CONTACT_HEIGHT:
		return # Trop loin, dans tous les sens.
	var up := a.up()
	if absf(offset.dot(up)) > CONTACT_HEIGHT:
		return
	var flat := offset.slide(up)
	var along := flat.dot(a.forward())
	var side := flat - a.forward() * along
	# Distance dans une ellipse plus longue que large : 1 = contact.
	var reach := Vector2(along / CONTACT_LENGTH, side.length() / CONTACT_WIDTH).length() / size
	if reach >= 1.0:
		return
	var normal := flat.normalized() if flat.length() > 0.05 else a.global_basis.x
	var share := b.stats.weight / (a.stats.weight + b.stats.weight)
	var overlap := minf((1.0 - reach) * CONTACT_WIDTH * size, 0.12) # Séparation progressive.
	a.move_and_collide(-normal * overlap * share)
	b.move_and_collide(normal * overlap * (1.0 - share))
	if key in _cooldowns:
		return
	_cooldowns[key] = BUMP_COOLDOWN
	var closing := (a.velocity - b.velocity).dot(normal)
	var strength := maxf(closing * (1.0 + RESTITUTION), MIN_BUMP_SPEED)
	a.bump(-normal * strength * share, b)
	b.bump(normal * strength * (1.0 - share), a)
	if a.gravity.antigravity and b.gravity.antigravity:
		a.boost.trigger(_antigravity_bump)
		b.boost.trigger(_antigravity_bump)


func _is_behind(kart: KartController, offset: Vector3) -> bool:
	var ahead := offset.dot(kart.forward())
	return ahead > DRAFT_RANGE.x and ahead < DRAFT_RANGE.y \
			and (offset - kart.forward() * ahead).length() < DRAFT_HALF_WIDTH \
			and kart.forward_speed > kart.stats.max_speed * 0.8


func _draft(kart: KartController, active: bool, delta: float) -> void:
	# Pas de charge pendant un boost : sinon un peloton s'aspirerait sans interruption.
	if kart.boost.is_active():
		kart.draft = 0.0
		return
	kart.draft = maxf(kart.draft + (delta / DRAFT_TIME if active else -delta / DRAFT_FADE), 0.0)
	if kart.draft >= 1.0:
		kart.draft = 0.0
		kart.boost.trigger(_slipstream)
