class_name DriverStyle
extends RefCounted
## Caractère d'un pilote : son port, ses manies et ses gestes, que KartDriver ajoute à la conduite. Un personnage par classe de DriverStyles.
## Les gestes reçoivent `t`, le temps écoulé (s), et remplissent une DriverPose remise à zéro ; KartDriver adoucit leur début et leur fin.

enum Act { NONE, TIC, JOY, TRICK, SULK, ANGER, ATTACK }
## Figures du kart entier, jouées par KartVisuals : toupie, tonneau, saltos arrière et avant, coup de l'arrière, kart couché.
enum Figure { SPIN, ROLL, BACKFLIP, FRONTFLIP, WHIP, TABLE }

## Ressort du buste : raide pour un lourdaud ou un robot, souple pour un nonchalant.
var stiffness: float = 110.0
var damping: float = 12.0
## Respiration : rythme (rad/s) et ampleur.
var breath_rate: float = 2.4
var breath: float = 1.0
## Part du balancement du buste que la tête reprend ; négatif : elle reste droite.
var head_follow: float = 0.5
## Regard en arrière : cap de la tête et du buste (rad).
var look_head: float = 1.5
var look_torso: float = 0.5
## Vitesse à laquelle il passe d'une pose à l'autre.
var snap: float = 16.0
## Ressort des oreilles : faible, elles ballottent.
var ear_stiffness: float = 220.0
var ear_damping: float = 13.0
## Queue : rythme et ampleur de ses battements.
var tail_rate: float = 1.0
var tail_swing: float = 1.0
## Manie : attente (s), comptée seulement quand la conduite est calme, et durée (s).
var tic_every: float = 7.0
var tic_time: float = 1.6
## Ses figures, dans l'ordre où il les enchaîne : trois, pour que deux sauts de suite diffèrent.
var figures: Array[Figure] = [Figure.SPIN, Figure.ROLL, Figure.BACKFLIP]
## Bouche vue du cou (m), dans le kart.
var mouth := Vector3(0, 0.12, -0.24)

## État du kart, tenu à jour par KartDriver. `now` diffère d'un pilote à l'autre.
var now: float = 0.0
## Vitesse en part du maximum ; boost et vol de 0 à 1 ; dérapage de -1 à 1.
var speed: float = 0.0
var boost: float = 0.0
var air: float = 0.0
var drift: float = 0.0
## Chute ou saut en cours, hors vol plané, de 0 à 1.
var fall: float = 0.0
## Choc récent, de 1 à 0.
var shock: float = 0.0


## Port permanent, ajouté à la conduite. Les mains restent sur le volant : seulement `taps`.
func habit(_p: DriverPose) -> void:
	pass


## Manie, en conduite calme, sur la grille et au menu.
func tic(_p: DriverPose, _t: float) -> void:
	pass


## Adversaire touché, belle arrivée, kart choisi au menu : le geste signature. Doit tenir au moins 1,6 s et se prolonger jusqu'à 3 s.
func joy(p: DriverPose, t: float) -> void:
	for i: int in 2:
		p.reach(i, Vector3(0.45, 0.8 + 0.15 * beat(t, 3.0, i * 0.2), -0.1))


## Figure en l'air (0,7 s) ; `figure` : celle du kart, pour accorder le geste.
func trick(p: DriverPose, _t: float, _figure: Figure) -> void:
	for i: int in 2:
		p.reach(i, Vector3(0.45, 0.85, -0.05))


## Saut sans figure : décollé du siège, il cherche la route des yeux. Ajouté à la conduite, mains sur le volant.
func hang(p: DriverPose) -> void:
	p.lift.y += 0.05 * fall
	p.torso.x -= 0.06 * fall
	p.head.x -= 0.12 * fall
	p.both_ears(Vector3(-0.3, 0, -0.45) * fall)


## Utilise un objet (0,6 s). L'objet part tout de suite : le geste l'accompagne, sans le retarder. `back` : vers l'arrière.
func attack(p: DriverPose, t: float, kind: ItemCatalog.Kind, back: bool) -> void:
	match kind:
		ItemCatalog.Kind.TURBINE: _hold_tight(p, t)
		ItemCatalog.Kind.PUCK: _throw(p, t, back)
		ItemCatalog.Kind.HORNET: _point(p, t)
		ItemCatalog.Kind.JELLY: _toss(p, t)
		ItemCatalog.Kind.BUBBLE: _dome(p, t)
		ItemCatalog.Kind.WAVE: _slam(p, t)
		ItemCatalog.Kind.TRIO: _dome(p, t)
		ItemCatalog.Kind.BOMB: _throw(p, t, back)
		ItemCatalog.Kind.COMET: joy(p, t) # Son geste signature : chacun a le sien.
		ItemCatalog.Kind.MAGNET: _tug(p, t)
		ItemCatalog.Kind.STORM: _summon(p, t)
		ItemCatalog.Kind.GHOST: _haunt(p, t)
		ItemCatalog.Kind.BOOMERANG: _throw(p, t, back)
		ItemCatalog.Kind.SPRING: _bound(p, t)
		ItemCatalog.Kind.INK: _squeeze(p, t)
		ItemCatalog.Kind.MIMIC: _toss(p, t)
		ItemCatalog.Kind.GIANT: _drink(p, t)
		ItemCatalog.Kind.TORNADO: _whirl(p, t)
		ItemCatalog.Kind.ICE: _toss(p, t)
		ItemCatalog.Kind.SWAP: _point(p, t)
		ItemCatalog.Kind.SHARK: joy(p, t)
		ItemCatalog.Kind.ANVIL: _summon(p, t)
		ItemCatalog.Kind.DIZZY: _whirl(p, t)
		ItemCatalog.Kind.CHILI: _bite(p, t)
		ItemCatalog.Kind.SNOWBALL: _heave(p, t)
		ItemCatalog.Kind.HOURGLASS: _turn_over(p, t)


## Turbine : arc-bouté sur le volant, la tête rejetée par la poussée.
func _hold_tight(p: DriverPose, t: float) -> void:
	p.torso.x = -0.24 * bump(t, -0.1, 0.25) + 0.16 * smoothstep(0.1, 0.25, t)
	p.head = Vector3(0.2 * smoothstep(0.1, 0.25, t), 0, 0.04 * beat(t, 14.0))
	p.both_ears(Vector3(0.8, 0, 0.2))


## Palet : lancé du revers, à plat, comme un disque.
func _throw(p: DriverPose, t: float, back: bool) -> void:
	var out := smoothstep(0.06, 0.2, t)
	var way := Vector3(0.75, 0.35, 0.55) if back else Vector3(0.6, 0.25, -0.72)
	p.reach(1, Vector3(-0.25, 0.25, -0.6).lerp(way, out), Vector3(1, 0.2, 0))
	p.torso = Vector3(0, lerpf(0.4, -0.45, out), -0.08 * out)
	p.head.y = -p.torso.y * 0.8


## Frelon : il l'envoie du bras tendu, puis montre sa cible.
func _point(p: DriverPose, t: float) -> void:
	var out := smoothstep(0.08, 0.2, t)
	p.reach(1, Vector3(0.3, 0.9, 0.25).lerp(Vector3(0.05, 0.4, -0.9), out))
	p.torso.x = lerpf(0.12, -0.16, out)
	p.head.x = 0.1


## Gelée : jetée par-dessus l'épaule, avec un coup d'œil derrière.
func _toss(p: DriverPose, t: float) -> void:
	var out := smoothstep(0.06, 0.2, t)
	p.reach(1, Vector3(0.1, 0.3, -0.6).lerp(Vector3(0.45, 0.75, 0.5), out), Vector3(1, 0.1, -0.2))
	p.torso.y = -0.4 * out
	p.head = Vector3(0.08, -1.0 * out, 0)


## Bulle : les deux bras dessinent le dôme, du bas vers le haut puis sur les côtés.
func _dome(p: DriverPose, t: float) -> void:
	var angle := lerpf(-0.6, 2.4, smoothstep(0.0, 0.42, t))
	for i: int in 2:
		var open := maxf(angle - 1.45, 0.0)
		p.reach(i, Vector3(0.12 + 0.75 * sin(open), 0.92 * sin(minf(angle, 1.45)) * cos(open * 0.7), -0.75 * cos(minf(angle, 1.45))))
	p.head.x = 0.25 * bump(t, 0.05, 0.55)


## Onde : les deux poings s'abattent.
func _slam(p: DriverPose, t: float) -> void:
	var down := smoothstep(0.1, 0.18, t)
	for i: int in 2:
		p.reach(i, Vector3(0.3, 0.92, -0.05).lerp(Vector3(0.25, 0.0, -0.75), down))
	p.lift.y = lerpf(0.07, -0.02, down)
	p.torso.x = lerpf(0.12, -0.26, down)
	p.head.x = lerpf(0.2, -0.15, down)


## Aimant : il tend les bras vers sa cible, puis tire à lui comme sur une corde.
func _tug(p: DriverPose, t: float) -> void:
	var pull := smoothstep(0.2, 0.42, t)
	for i: int in 2:
		p.reach(i, Vector3(0.15, 0.3, -0.95).lerp(Vector3(0.3, 0.2, -0.35), pull))
	p.torso.x = lerpf(-0.22, 0.2, pull)
	p.head.x = lerpf(0.15, -0.1, pull)


## Orage : un poing levé vers le ciel, qui s'abat.
func _summon(p: DriverPose, t: float) -> void:
	var down := smoothstep(0.32, 0.42, t)
	p.reach(1, Vector3(0.12, 1.0, 0.05).lerp(Vector3(0.3, 0.25, -0.8), down))
	p.head.x = lerpf(0.35, -0.1, down)
	p.torso.x = lerpf(0.1, -0.2, down)
	p.both_ears(Vector3(-0.4, 0, 0) * (1.0 - down))


## Fantôme : les mains pendantes, il ondule en faisant « bouh ».
func _haunt(p: DriverPose, t: float) -> void:
	for i: int in 2:
		p.reach(i, Vector3(0.3, 0.55 + 0.12 * beat(t, 3.5, i * 0.5), -0.6), Vector3(1, 0.6, 0))
	p.torso.z = 0.16 * beat(t, 2.0)
	p.head = Vector3(0.15, 0, -0.2 * beat(t, 2.0))


## Ressort : tassé sur son siège, puis bras au ciel.
func _bound(p: DriverPose, t: float) -> void:
	var up := smoothstep(0.08, 0.22, t)
	for i: int in 2:
		p.reach(i, Vector3(0.3, 0.05, -0.5).lerp(Vector3(0.4, 0.95, -0.05), up))
	p.lift.y = lerpf(-0.05, 0.08, up)
	p.head.x = lerpf(-0.2, 0.25, up)
	p.both_ears(Vector3(0, 0, -0.4) * up)


## Encre : il presse le poulpe à deux mains au-dessus de sa tête, par petits coups.
func _squeeze(p: DriverPose, t: float) -> void:
	var press := bounce(t, 5.0)
	for i: int in 2:
		p.reach(i, Vector3(lerpf(0.36, 0.14, press), 0.95, -0.1))
	p.lift.y = 0.03 * press
	p.head = Vector3(0.3, 0, 0.1 * beat(t, 2.5))


## Géant : la fiole bue d'un trait, tête renversée, puis les biceps.
func _drink(p: DriverPose, t: float) -> void:
	var strong := smoothstep(0.3, 0.42, t)
	for i: int in 2:
		var flex := Vector3(0.62, 0.55 + 0.06 * beat(t, 5.0), 0.0)
		p.reach(i, (Vector3(0.05, 0.62, -0.32) if i == 1 else Vector3(0.3, 0.1, -0.55)).lerp(flex, strong))
	p.head.x = lerpf(0.45, 0.1, strong)
	p.torso.x = 0.1


## Tornade : le bras fait tournoyer l'air au-dessus de sa tête, puis la lâche devant.
func _whirl(p: DriverPose, t: float) -> void:
	var out := smoothstep(0.38, 0.5, t)
	var round := Vector3(0.1 + 0.28 * beat(t, 4.0), 0.92, 0.28 * beat(t, 4.0, 0.25))
	p.reach(1, round.lerp(Vector3(0.1, 0.4, -0.9), out))
	p.torso.z = 0.12 * beat(t, 4.0) * (1.0 - out)
	p.torso.x = -0.15 * out


## Piment : croqué d'un coup, puis il souffle le feu, penché en avant, les mains qui s'éventent.
func _bite(p: DriverPose, t: float) -> void:
	var hot := smoothstep(0.16, 0.26, t)
	for i: int in 2:
		var fan := Vector3(0.42 + 0.08 * beat(t, 9.0, i * 0.5), 0.5, -0.32)
		p.reach(i, (Vector3(0.04, 0.5, -0.4) if i == 1 else Vector3(0.3, 0.1, -0.55)).lerp(fan, hot))
	p.head = Vector3(lerpf(0.25, -0.12, hot), 0.14 * beat(t, 11.0) * hot, 0)
	p.torso.x = lerpf(0.14, -0.26, hot)
	p.both_ears(Vector3(-0.6, 0, -0.3) * hot)


## Boule de neige : soulevée à deux mains, basculée par-dessus la tête.
func _heave(p: DriverPose, t: float) -> void:
	var over := smoothstep(0.14, 0.3, t)
	for i: int in 2:
		p.reach(i, Vector3(0.26, 0.15, -0.7).lerp(Vector3(0.24, 0.95, 0.42), over))
	p.torso.x = lerpf(-0.2, 0.26, over)
	p.head.x = lerpf(-0.1, 0.4, over)
	p.lift.y = 0.06 * bump(t, 0.1, 0.4)


## Sablier : tenu entre les paumes, retourné d'un tour de poignets.
func _turn_over(p: DriverPose, t: float) -> void:
	var angle := PI * smoothstep(0.1, 0.4, t)
	for i: int in 2:
		var side := 1.0 if i == 1 else -1.0
		p.reach(i, Vector3(0.12, 0.55 + 0.26 * cos(angle) * side, -0.6))
	p.head = Vector3(0.05, 0, 0.35 * sin(angle))


## Mauvaise arrivée.
func sulk(p: DriverPose, t: float) -> void:
	p.torso.x = -0.14
	p.head = Vector3(-0.3, 0.2 * beat(t, 0.8), 0)
	p.both_ears(Vector3(0.6, 0, 0.3))
	p.tail_lift = -0.2


## Heurté par un kart : `i` est la main de ce côté (0 à gauche, 1 à droite).
func anger(p: DriverPose, t: float, i: int) -> void:
	p.reach(i, Vector3(0.4, 0.75 + 0.18 * beat(t, 3.4), -0.15))
	p.head.x = 0.1 * beat(t, 2.6)


## Oscillation de -1 à 1, `hertz` fois par seconde.
static func beat(t: float, hertz: float, phase: float = 0.0) -> float:
	return sin((t * hertz + phase) * TAU)


## Va-et-vient de 0 à 1.
static func bounce(t: float, hertz: float, phase: float = 0.0) -> float:
	return absf(sin((t * hertz + phase) * PI))


## Bosse de 0 à 1 puis 0, entre `a` et `b`.
static func bump(t: float, a: float, b: float) -> float:
	return pow(sin(clampf((t - a) / (b - a), 0.0, 1.0) * PI), 2.0)


## Valeur au hasard entre -1 et 1, tenue pendant `hold` secondes.
static func whim(t: float, hold: float, salt: float = 0.0) -> float:
	return fposmod(sin(floorf(t / hold) * 12.9898 + salt * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
