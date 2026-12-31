class_name DriverStyles
extends RefCounted
## Les pilotes et leur caractère. Dans les boucles, `i` vaut 0 à gauche, 1 à droite, et `side` -1 ou 1.


## `pilot` : modèle du pilote dans assets/karts.
static func of(pilot: String) -> DriverStyle:
	match pilot:
		"pilote_raton": return Raccoon.new()
		"pilote_lapine": return Rabbit.new()
		"pilote_robot": return Robot.new()
		"pilote_bouc": return Goat.new()
		"pilote_chat": return Cat.new()
		"pilote_fennec": return Fennec.new()
		"pilote_loutre": return Otter.new()
		"pilote_vipere": return Viper.new()
		"pilote_sanglier": return Boar.new()
		"pilote_nocturne": return Bat.new()
		"pilote_crabe": return Crab.new()
		"pilote_salamandre": return Salamander.new()
		"pilote_hibou": return Owl.new()
	return DriverStyle.new()


## Raton laveur, malin : surveille tout du coin de l'œil et se frotte les mains.
class Raccoon extends DriverStyle:
	func _init() -> void:
		figures = [Figure.WHIP, Figure.SPIN, Figure.BACKFLIP]
		mouth = Vector3(0, 0.15, -0.24)
		tail_rate = 1.4
		tail_swing = 1.5
		tic_every = 6.0
		tic_time = 2.0

	func habit(p: DriverPose) -> void:
		p.head.y = 0.16 * whim(now, 1.1) * (1.0 - absf(drift))
		p.both_ears(Vector3(0.35 * boost, 0.25 * whim(now, 0.9, 3.0), 0))

	func tic(p: DriverPose, t: float) -> void:
		_scheme(p, t)
		p.head = Vector3(-0.08, 0.75 * bump(t, 0.2, 1.1) - 0.75 * bump(t, 1.0, 1.9), 0)

	func joy(p: DriverPose, t: float) -> void:
		var turn := fmod(t, 2.2)
		if turn < 0.75: # Bras au ciel, puis il savoure son mauvais coup.
			for i: int in 2:
				p.reach(i, Vector3(0.4, 0.85 + 0.1 * beat(t, 4.0, i * 0.5), -0.1))
			p.head.x = 0.22
		else:
			_scheme(p, t)
			p.head = Vector3(0.1 + 0.06 * beat(t, 5.0), 0, 0.2 * beat(t, 0.9))
		p.tail_sway = 0.3
		p.both_ears(Vector3(-0.15, 0, 0.1 * beat(t, 5.0)))

	func sulk(p: DriverPose, t: float) -> void:
		super(p, t)
		p.touch(1, mouth + Vector3(0.05, 0.12, 0.0)) # Se cache les yeux.

	func _scheme(p: DriverPose, t: float) -> void:
		p.torso.x = -0.12
		p.lift.y = 0.012
		for i: int in 2:
			p.touch(i, Vector3(0.045, -0.02 + (i * 2 - 1) * 0.035 * beat(t, 3.2), -0.33 + (i * 2 - 1) * 0.03 * beat(t, 3.2, 0.25)))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.SPIN: # Se frotte les mains la tête en bas.
			_scheme(p, t)
			p.lift.y = 0.08
			return
		p.reach(0, Vector3(0.5, 0.8, 0.0)) # Un pied de nez, l'autre bras au ciel.
		p.touch(1, mouth + Vector3(0.02, 0.05, -0.1 - 0.05 * bounce(t, 3.0)), Vector3(1, 0.1, 0))
		p.tail_lift = 0.4
		p.tail_sway = 0.4

	func _toss(p: DriverPose, t: float) -> void: # En douce, sous le coude, en regardant ailleurs.
		p.reach(1, Vector3(0.2, -0.3, -0.35).lerp(Vector3(0.6, -0.15, 0.55), smoothstep(0.05, 0.2, t)), Vector3(1, 0.2, 0))
		p.head = Vector3(0.18, 0.75, 0.12)
		p.tail_lift = 0.35


## Lapine, impatiente : sautille sur son siège, tambourine sur le volant, et ses oreilles suivent avec retard.
class Rabbit extends DriverStyle:
	func _init() -> void:
		figures = [Figure.FRONTFLIP, Figure.SPIN, Figure.BACKFLIP]
		mouth = Vector3(0, 0.11, -0.16)
		stiffness = 150.0
		damping = 9.0
		breath_rate = 4.2
		ear_stiffness = 70.0
		ear_damping = 5.0
		tic_every = 5.0
		tic_time = 1.5

	func habit(p: DriverPose) -> void:
		var hop := bounce(now, 2.6)
		p.lift.y = 0.014 * hop * (1.0 - air)
		p.head.x = 0.04 * hop
		p.both_ears(Vector3(0.35 * speed + 0.35 * boost, 0, -0.12 - 0.35 * speed - 0.55 * boost - 0.5 * air - 0.12 * hop))

	func tic(p: DriverPose, t: float) -> void:
		for i: int in 2:
			p.taps[i] = 0.085 * bounce(t, 5.0, i * 0.5)
		p.lift.y = 0.03 * bounce(t, 5.0)
		p.head = Vector3(0.1 * beat(t, 2.5), 0, 0.16 * beat(t, 1.25))
		p.both_ears(Vector3(0, 0, -0.35 * bounce(t, 2.5)))

	func joy(p: DriverPose, t: float) -> void:
		var hop := bounce(t, 2.6)
		p.lift.y = 0.1 * hop
		p.head = Vector3(0.15, 0, 0.14 * beat(t, 1.3))
		for i: int in 2: # Agite les deux bras en sautant.
			p.reach(i, Vector3(0.45 + 0.25 * beat(t, 2.6, i * 0.5), 0.85, -0.05))
			p.ears[i] = Vector3(0, 0, -1.1 * hop + 0.2)

	func sulk(p: DriverPose, t: float) -> void:
		super(p, t)
		p.both_ears(Vector3(-0.4, 0, 0.35))
		p.taps[1] = 0.05 * bounce(t, 3.0) # Pianote, vexée.

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		p.lift.y = 0.13 * bump(t, -0.1, 0.8) # Saute de son siège.
		p.head.x = 0.2
		for i: int in 2:
			if figure == Figure.SPIN:
				p.reach(i, Vector3(0.95, 0.15 + 0.12 * beat(t, 3.0, i * 0.5), 0.1))
			else:
				p.reach(i, Vector3(0.35, 0.92, 0.0))
			p.ears[i] = Vector3(0, 0, -0.9)

	func _throw(p: DriverPose, t: float, back: bool) -> void: # À deux mains, en sautant.
		var out := smoothstep(0.08, 0.2, t)
		for i: int in 2:
			p.reach(i, Vector3(0.05, 0.9, 0.3 if not back else -0.3).lerp(Vector3(0.0, 0.55, 0.75) if back else Vector3(0.0, 0.35, -0.9), out))
		p.lift.y = 0.12 * bump(t, 0.0, 0.4)
		p.torso.x = lerpf(0.15, -0.2, out) * (-1.0 if back else 1.0)
		p.both_ears(Vector3(0, 0, -0.8 * out))


## Zap, robot : gestes par crans, tête qui fait des tours complets, court-circuit quand on le cogne.
class Robot extends DriverStyle:
	const STEP := 0.28

	func _init() -> void:
		figures = [Figure.SPIN, Figure.TABLE, Figure.ROLL]
		mouth = Vector3(0, 0.17, -0.29)
		stiffness = 260.0
		damping = 26.0
		breath = 0.0
		head_follow = 0.0
		snap = 45.0
		ear_stiffness = 500.0
		ear_damping = 40.0
		tic_every = 6.0
		tic_time = 1.7

	func habit(p: DriverPose) -> void:
		p.head = Vector3(0, 0.14 * whim(now, 0.8), 0.09 * whim(now, 1.7, 2.0))
		for i: int in 2: # Antennes : l'une puis l'autre, comme des sémaphores.
			p.ears[i] = Vector3(0.45 * boost + (0.35 if whim(now, 0.45, i) > 0.7 else 0.0), 0, 0)
		if shock > 0.0:
			p.head += Vector3(whim(now, 0.03), whim(now, 0.03, 1.0), whim(now, 0.03, 2.0)) * 0.45 * shock
			p.torso.z = 0.15 * whim(now, 0.05, 3.0) * shock

	func tic(p: DriverPose, t: float) -> void:
		p.spin = _notched(t / 1.5, 8) * TAU # Balaie l'horizon.
		p.both_ears(Vector3(0.4 * roundf(bounce(t, 3.0)), 0, 0))

	func joy(p: DriverPose, t: float) -> void:
		var move := floori(t / STEP)
		var elbow := Vector3(1, -0.1, 0)
		for i: int in 2: # Danse du robot : un avant-bras en l'air, l'autre en bas.
			if (move + i) % 2 == 0:
				p.reach(i, Vector3(0.62, 0.62, -0.12), elbow)
			else:
				p.reach(i, Vector3(0.62, -0.35, -0.3), elbow)
			p.ears[i] = Vector3(0.4 if (move + i) % 2 == 0 else -0.3, 0, 0)
		p.torso.z = 0.12 if move % 2 == 0 else -0.12
		p.spin = _notched(fmod(t, 2.0) / 1.1, 6) * TAU

	func sulk(p: DriverPose, t: float) -> void:
		p.torso.x = -0.2 # Mise en veille, avec un sursaut.
		p.head = Vector3(-0.32 + 0.2 * (1.0 if fmod(t, 1.1) < 0.09 else 0.0), 0, 0.12)
		p.both_ears(Vector3(0.9, 0, 0))

	## Avance de 0 à 1 par crans.
	func _notched(share: float, notches: int) -> float:
		var at := clampf(share, 0.0, 1.0) * notches
		return (floorf(at) + smoothstep(0.55, 1.0, fmod(at, 1.0))) / notches

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		p.spin = smoothstep(0.0, 0.6, t) * TAU * (2.0 if figure == Figure.SPIN else 1.0)
		for i: int in 2:
			if figure == Figure.TABLE: # Un bras en haut, l'autre en bas.
				p.reach(i, Vector3(0.62, 0.62 - 1.1 * i, -0.1), Vector3(1, -0.1, 0))
			else:
				p.reach(i, Vector3(0.95, 0.1, 0))

	func attack(p: DriverPose, t: float, kind: ItemCatalog.Kind, back: bool) -> void:
		super(p, t, kind, back)
		p.head = Vector3.ZERO
		if kind == ItemCatalog.Kind.WAVE or kind == ItemCatalog.Kind.BUBBLE:
			p.spin = smoothstep(0.0, 0.55, t) * TAU
		p.ears[0] = Vector3(0.5 * roundf(bounce(t, 6.0)), 0, 0) # Il transmet l'ordre.
		p.ears[1] = Vector3(0.5 - p.ears[0].x, 0, 0)

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Bras de catapulte.
		p.reach(1, Vector3(0.2, 0.3, 0.9 if not back else -0.9).lerp(Vector3(0.2, 0.3, -0.95 if not back else 0.95), smoothstep(0.06, 0.12, t)), Vector3(0.4, 1, 0))


## Bouc, un roc : à peine secoué par les virages, il baisse les cornes pour charger et se frappe la poitrine.
class Goat extends DriverStyle:
	func _init() -> void:
		figures = [Figure.TABLE, Figure.FRONTFLIP, Figure.WHIP]
		mouth = Vector3(0, 0.19, -0.29)
		stiffness = 210.0
		damping = 28.0
		breath_rate = 1.5
		breath = 1.6
		snap = 10.0
		tic_every = 9.0
		tic_time = 1.2

	func habit(p: DriverPose) -> void:
		p.torso.x = -0.12 * boost
		p.head.x = 0.05 - 0.38 * boost
		for i: int in 2:
			p.ears[i] = Vector3(0, 0, 0.55 * bump(fmod(now + i * 1.3, 3.1), 0.0, 0.25))

	func tic(p: DriverPose, t: float) -> void:
		p.torso.x = 0.12 * bump(t, 0.0, 0.7) - 0.3 * bump(t, 0.5, 1.1) # Coup de cornes.
		p.head.x = 0.25 * bump(t, 0.0, 0.7) - 0.55 * bump(t, 0.5, 1.1)

	func joy(p: DriverPose, t: float) -> void:
		var turn := fmod(t, 3.0)
		p.torso.x = 0.1
		if turn < 1.1:
			for i: int in 2:
				var hit := bounce(t, 2.4, i * 0.5)
				p.touch(i, Vector3(0.1 + 0.1 * hit, -0.14, -0.25 - 0.14 * hit), Vector3(1, 0.1, 0.1))
			p.head.x = 0.15
		else: # Le poing monte lentement ; la tête suit.
			p.reach(1, Vector3(0.25, lerpf(0.2, 0.98, smoothstep(1.1, 1.6, turn)), -0.15))
			p.touch(0, Vector3(0.08, -0.16, -0.27))
			p.head = Vector3(0.25, -0.2, 0)

	func anger(p: DriverPose, t: float, i: int) -> void:
		p.head = Vector3(-0.5 * bounce(t, 1.6), 0, (i * 2 - 1) * -0.3) # Répond d'un coup de tête.
		p.torso.z = (i * 2 - 1) * -0.18 * bounce(t, 1.6)

	func sulk(p: DriverPose, t: float) -> void:
		p.head = Vector3(-0.12, 0.28 * beat(t, 0.5), 0) # Non, lentement.
		for i: int in 2: # Bras croisés.
			p.touch(i, Vector3(-0.1, -0.2 + 0.05 * i, -0.3), Vector3(1, -0.4, 0))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.FRONTFLIP: # Cornes en avant.
			p.torso.x = -0.3
			p.head.x = -0.45
			for i: int in 2:
				p.reach(i, Vector3(0.5, -0.1, 0.7))
			return
		p.reach(1, Vector3(0.25, 0.95, -0.1)) # Poing levé, l'autre sur le cœur.
		p.touch(0, Vector3(0.08, -0.16, -0.27))
		p.head = Vector3(0.2, 0, 0.1 * beat(t, 1.5))

	func _throw(p: DriverPose, t: float, back: bool) -> void:
		if back:
			super(p, t, back)
		else:
			_butt(p, t)

	func _slam(p: DriverPose, t: float) -> void:
		super(p, t)
		p.head.x = lerpf(0.35, -0.6, smoothstep(0.1, 0.18, t))

	## Il renvoie l'objet d'un coup de cornes.
	func _butt(p: DriverPose, t: float) -> void:
		var hit := smoothstep(0.08, 0.17, t)
		p.torso.x = lerpf(0.22, -0.34, hit)
		p.head.x = lerpf(0.35, -0.5, hit)
		p.lift.y = 0.03 * hit


## Chat, nonchalant : enfoncé dans son siège, il fait sa toilette en pleine course.
class Cat extends DriverStyle:
	func _init() -> void:
		figures = [Figure.ROLL, Figure.TABLE, Figure.SPIN]
		mouth = Vector3(0, 0.11, -0.25)
		stiffness = 55.0
		damping = 9.0
		breath_rate = 1.6
		breath = 1.4
		snap = 8.0
		tail_rate = 0.5
		tail_swing = 2.6
		tic_every = 7.0
		tic_time = 2.6

	func habit(p: DriverPose) -> void:
		p.torso = Vector3(0.09, 0, 0.05 * sin(now * 0.8))
		p.head = Vector3(-0.05, 0, 0.09 * sin(now * 0.8 - 0.9))
		for i: int in 2:
			p.ears[i] = Vector3(0.75 * boost + 0.8 * shock, 0.5 * bump(fmod(now + i * 2.3, 4.7), 0.0, 0.3), 0)

	func tic(p: DriverPose, t: float) -> void:
		p.head = Vector3(-0.12, -0.18, -0.16)
		if t < 1.35: # Se lèche la patte…
			p.touch(1, mouth + Vector3(0.05, -0.05 + 0.03 * beat(t, 2.2), -0.07))
			p.head.x += 0.1 * beat(t, 2.2, 0.25)
		else: # … puis la passe derrière l'oreille.
			p.touch(1, Vector3(0.28, 0.2 + 0.12 * beat(t, 1.6), -0.12), Vector3(1, -0.2, 0))
			p.head.z = -0.3
			p.ears[1] = Vector3(0.5 + 0.4 * beat(t, 1.6), 0, 0)

	func joy(p: DriverPose, t: float) -> void:
		p.torso.x = 0.16
		p.head = Vector3(0.12, -0.2, -0.14)
		if fmod(t, 3.2) < 1.6: # Petit salut, l'autre patte sur le volant.
			p.reach(1, Vector3(0.45 + 0.16 * beat(t, 1.7), 0.8, -0.2))
		else: # Les deux pattes derrière la tête.
			for i: int in 2:
				p.touch(i, Vector3(0.24, 0.2, 0.2), Vector3(1, 0.3, 0.1))
		p.tail_sway = 0.2

	func anger(p: DriverPose, _t: float, i: int) -> void:
		var side := i * 2 - 1
		p.head = Vector3(0.22, side * 1.9, side * 0.12) # L'ignore, menton levé.
		p.both_ears(Vector3(0.9, 0, 0.2))

	func sulk(p: DriverPose, t: float) -> void:
		p.head = Vector3(0.15, 0.7, 0.1)
		p.reach(1, Vector3(0.75, 0.05 + 0.1 * smoothstep(0.2, 0.6, t), -0.4)) # « Et alors ? »
		p.both_ears(Vector3(0.7, 0, 0.2))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.TABLE: # Couché sur le côté, la joue sur la patte.
			p.touch(1, Vector3(0.2, 0.12, -0.1), Vector3(1, 0, 0))
			p.head = Vector3(0.05, 0, -0.35)
			p.reach(0, Vector3(0.8, 0.2, 0.2))
		else: # S'étire.
			for i: int in 2:
				p.reach(i, Vector3(0.4, 0.88, 0.2 * beat(t, 1.0, i * 0.5)))
			p.torso.x = 0.2
			p.head.x = 0.3
		p.tail_lift = 0.4

	func _throw(p: DriverPose, t: float, back: bool) -> void: # D'une pichenette, sans regarder.
		super(p, t, back)
		p.torso *= 0.4
		p.head = Vector3(0.15, 0.7, 0.1)

	func _toss(p: DriverPose, t: float) -> void: # Pousse la chose du bord, comme un verre sur une table.
		p.reach(1, Vector3(0.35, -0.05, -0.5).lerp(Vector3(0.92, -0.1, 0.1), smoothstep(0.08, 0.35, t)))
		p.head = Vector3(-0.1, -0.7, -0.1)
		p.tail_sway = 0.3


## Fennec, pile électrique : ses oreilles tournent chacune de leur côté et se couchent dans le vent.
class Fennec extends DriverStyle:
	func _init() -> void:
		figures = [Figure.BACKFLIP, Figure.SPIN, Figure.ROLL]
		mouth = Vector3(0, 0.07, -0.17)
		stiffness = 170.0
		damping = 11.0
		breath_rate = 5.5
		breath = 0.7
		snap = 24.0
		ear_stiffness = 160.0
		ear_damping = 8.0
		tail_rate = 1.9
		tail_swing = 1.2
		tic_every = 4.5
		tic_time = 1.6

	func habit(p: DriverPose) -> void:
		var flat := maxf(boost, 0.35 * speed)
		p.lift.y = 0.004 * beat(now, 6.0)
		p.head = Vector3(0, 0.13 * whim(now, 0.6), 0.08 * whim(now, 0.7, 4.0))
		for i: int in 2:
			p.ears[i] = Vector3(0.95 * flat, (0.9 * whim(now, 0.75, 5.0 + i)) * (1.0 - flat), 0.3 * flat)

	func tic(p: DriverPose, t: float) -> void: # La patte en visière, il cherche l'horizon.
		p.lift.y = 0.02
		p.touch(1, Vector3(0.13, 0.17, -0.22), Vector3(1, -0.1, 0))
		p.head = Vector3(0.05, 0.6 * beat(t, 0.65), 0)
		p.both_ears(Vector3(-0.2, 0.4, -0.1))

	func joy(p: DriverPose, t: float) -> void:
		p.lift.y = 0.06 * bounce(t, 5.0)
		p.torso.y = 0.3 * beat(t, 1.6)
		p.head = Vector3(0.15, 0, 0.22 * beat(t, 3.2))
		for i: int in 2:
			var turn := (t * 1.9 + i * 0.5) * TAU # Moulinets.
			p.reach(i, Vector3(0.5 + 0.28 * cos(turn), 0.62 + 0.32 * sin(turn), -0.2))
			p.ears[i] = Vector3(0.4 * beat(t, 3.8, i * 0.5), 0, 0.25 * beat(t, 3.8))
		p.tail_sway = 0.35

	func sulk(p: DriverPose, t: float) -> void:
		super(p, t)
		p.both_ears(Vector3(0.6, 0, 0.75))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		var rate := 3.4 if figure == Figure.SPIN else 2.2
		for i: int in 2: # Moulinets des deux bras.
			var turn := (t * rate + i * 0.5) * TAU
			p.reach(i, Vector3(0.7, 0.4 + 0.5 * sin(turn), 0.5 * cos(turn)))
			p.ears[i] = Vector3(0, 0.6, -0.5)
		p.lift.y = 0.07
		p.head.x = 0.2

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Fait tourner son bras avant de lâcher.
		if t > 0.24:
			super(p, t, back)
			return
		var turn := t / 0.24 * TAU * (-1.0 if back else 1.0)
		p.reach(1, Vector3(0.45, 0.6 * cos(turn), -0.7 * sin(turn)))
		p.lift.y = 0.03


## Loutre, joueuse : ondule comme dans l'eau, nage dans les airs et tambourine sur son ventre.
class Otter extends DriverStyle:
	func _init() -> void:
		figures = [Figure.ROLL, Figure.FRONTFLIP, Figure.SPIN]
		mouth = Vector3(0, 0.17, -0.22)
		stiffness = 65.0
		damping = 8.0
		breath_rate = 2.0
		tail_rate = 1.2
		tail_swing = 1.8
		tic_every = 6.0
		tic_time = 1.8

	func habit(p: DriverPose) -> void:
		p.torso.z = 0.075 * sin(now * 2.1)
		p.head = Vector3(0.05 * sin(now * 4.2), 0, 0.12 * sin(now * 2.1 - 1.0))
		p.both_ears(Vector3(0, 0, 0.5 * bump(fmod(now, 2.7), 0.0, 0.3)))

	func tic(p: DriverPose, t: float) -> void:
		p.torso.x = 0.16
		p.head = Vector3(-0.1, 0, 0.16 * beat(t, 1.2))
		for i: int in 2:
			if t < 1.0:
				p.touch(i, Vector3(0.07, -0.3, -0.24 - 0.1 * bounce(t, 3.6, i * 0.5)))
			else: # Et plouf !
				p.reach(i, Vector3(0.65, 0.75, -0.1))

	func joy(p: DriverPose, t: float) -> void:
		_swim(p, t, 1.4)
		p.tail_sway = 0.3

	func _swim(p: DriverPose, t: float, rate: float) -> void: # Crawl.
		var stroke := t * rate * TAU
		p.torso = Vector3(-0.08, -0.32 * sin(stroke), 0.12 * cos(stroke))
		p.head = Vector3(0.1, 0.35 * sin(stroke), 0.1 * cos(stroke))
		for i: int in 2:
			var turn := stroke + i * PI
			p.reach(i, Vector3(0.35, 0.35 + 0.55 * sin(turn), -0.3 - 0.6 * cos(turn)))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.FRONTFLIP: # Plongeon : bras joints devant.
			for i: int in 2:
				p.reach(i, Vector3(-0.15, 0.55, -0.8))
			p.torso.x = -0.25
			p.head.x = 0.1
		else:
			_swim(p, t, 1.7)
		p.tail_lift = 0.3

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Fait des ricochets.
		super(p, t, back)
		p.torso.z = -0.22 * smoothstep(0.06, 0.2, t)

	func _dome(p: DriverPose, t: float) -> void: # Souffle sa bulle entre ses pattes.
		for i: int in 2:
			p.touch(i, mouth + Vector3(0.02 + 0.22 * smoothstep(0.1, 0.45, t), -0.03, -0.08 - 0.1 * smoothstep(0.1, 0.45, t)), Vector3(1, -0.3, 0))
		p.torso.x = lerpf(0.12, -0.12, smoothstep(0.05, 0.25, t))
		p.head.x = 0.08


## Vipère, hypnotique : la tête ondule, la langue darde, puis elle frappe.
class Viper extends DriverStyle:
	func _init() -> void:
		figures = [Figure.ROLL, Figure.WHIP, Figure.TABLE]
		mouth = Vector3(0, 0.18, -0.33)
		stiffness = 80.0
		damping = 14.0
		breath_rate = 1.8
		tail_rate = 0.8
		tail_swing = 1.9
		tic_every = 6.5
		tic_time = 2.4

	func habit(p: DriverPose) -> void:
		p.torso.z = 0.06 * sin(now * 1.5)
		p.head = Vector3(0, 0.1 * sin(now * 0.75), -0.17 * sin(now * 1.5 - 0.5))
		p.tongue = _flick(fmod(now, 2.3))

	func tic(p: DriverPose, t: float) -> void:
		var sway := sin(t * 5.0)
		p.torso.z = 0.17 * sway
		p.head = Vector3(0.12, 0.22 * sway, -0.42 * sway)
		p.tongue = _flick(fmod(t, 0.8))

	func joy(p: DriverPose, t: float) -> void:
		var strike := bump(fmod(t, 1.5), 0.85, 1.35)
		p.torso.x = lerpf(0.14, -0.28, strike)
		p.head = Vector3(lerpf(0.1, 0.25, strike), 0.2 * sin(t * 4.0), -0.25 * sin(t * 4.0) * (1.0 - strike))
		for i: int in 2: # Les bras dansent comme deux serpents.
			p.reach(i, Vector3(0.5 + 0.22 * sin(t * 4.5 + i * PI), 0.72 + 0.12 * sin(t * 9.0), -0.25 - 0.2 * strike))
		p.tongue = maxf(strike, _flick(fmod(t, 0.6)))
		p.tail_lift = 0.15

	func anger(p: DriverPose, t: float, i: int) -> void:
		var side := i * 2 - 1
		var strike := bounce(t, 2.2)
		p.torso = Vector3(-0.1, 0, side * -0.25 * strike) # Mord dans le vide, vers l'autre.
		p.head = Vector3(0.1 - 0.2 * strike, 0, side * 0.15)
		p.tongue = strike

	func _flick(t: float) -> float:
		return maxf(bump(t, 0.0, 0.22), bump(t, 0.24, 0.5))

	func trick(p: DriverPose, t: float, _figure: Figure) -> void: # S'enroule en vrille.
		for i: int in 2:
			var turn := t * 2.0 * TAU + i * PI
			p.reach(i, Vector3(0.35 + 0.25 * cos(turn), 0.75, 0.3 * sin(turn)))
		p.torso.z = 0.18 * beat(t, 2.0)
		p.head = Vector3(0.15, 0.3 * beat(t, 2.0, 0.25), -0.3 * beat(t, 2.0))
		p.tongue = 1.0
		p.tail_lift = 0.3

	func attack(p: DriverPose, t: float, kind: ItemCatalog.Kind, back: bool) -> void:
		super(p, t, kind, back)
		p.tongue = bump(t, 0.05, 0.5)

	func _throw(p: DriverPose, t: float, back: bool) -> void:
		if back:
			super(p, t, back)
		else:
			_strike(p, t)

	func _point(p: DriverPose, t: float) -> void:
		super(p, t)
		_strike(p, t)

	## Se ramasse, puis mord droit devant.
	func _strike(p: DriverPose, t: float) -> void:
		var bite := smoothstep(0.08, 0.16, t)
		p.torso.x = lerpf(0.25, -0.36, bite)
		p.head.x = lerpf(-0.2, 0.3, bite)
		p.lift.y = 0.03


## Sanglier, bougon : vibre avec son moteur, s'ébroue et cogne du poing dans sa paume.
class Boar extends DriverStyle:
	func _init() -> void:
		figures = [Figure.BACKFLIP, Figure.WHIP, Figure.TABLE]
		mouth = Vector3(0, 0.09, -0.25)
		stiffness = 150.0
		damping = 18.0
		breath_rate = 3.0
		breath = 2.2
		tic_every = 6.5
		tic_time = 1.2

	func habit(p: DriverPose) -> void:
		p.lift.y = 0.0035 * beat(now, 11.0)
		p.torso.x = -0.05
		p.head.x = -0.06 - 0.16 * boost + 0.02 * beat(now, 11.0, 0.3)
		for i: int in 2:
			p.ears[i] = Vector3(0, 0, 0.7 * bump(fmod(now + i * 0.9, 2.4), 0.0, 0.22))

	func tic(p: DriverPose, t: float) -> void: # S'ébroue.
		var force := sin(clampf(t / 1.1, 0.0, 1.0) * PI)
		p.head = Vector3(-0.15 * force, 0.5 * beat(t, 5.0) * force, 0.16 * beat(t, 5.0, 0.25) * force)
		p.torso.y = -0.12 * beat(t, 5.0) * force
		p.both_ears(Vector3(0, 0, 0.8 * beat(t, 5.0, 0.4) * force))

	func joy(p: DriverPose, t: float) -> void:
		if fmod(t, 2.4) < 1.0:
			var hit := bounce(t, 2.0, 0.5)
			p.touch(0, Vector3(0.03, -0.12, -0.34))
			p.touch(1, Vector3(0.05 + 0.24 * hit, -0.12, -0.3), Vector3(1, 0, 0.1))
			p.head.x = -0.14 * (1.0 - hit)
		else: # Montre ses muscles.
			for i: int in 2:
				p.reach(i, Vector3(0.62, 0.5 + 0.08 * beat(t, 2.0), -0.05), Vector3(1, -0.3, 0))
			p.head = Vector3(0.12, 0.35 * beat(t, 0.8), 0)
			p.torso.x = 0.1

	func anger(p: DriverPose, t: float, i: int) -> void:
		for k: int in 2: # Les deux poings sur le volant.
			p.reach(k, Vector3(0.1, 0.05 + 0.5 * bounce(t, 3.0), -0.72))
		p.head = Vector3(0.1, (i * 2 - 1) * -0.3, 0.1 * beat(t, 4.0))

	func sulk(p: DriverPose, t: float) -> void:
		anger(p, t, 0)
		p.head = Vector3(-0.3 * bounce(t, 3.0), 0, 0)

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.WHIP: # Fait tournoyer son poing.
			var turn := t * 2.4 * TAU
			p.reach(1, Vector3(0.35 + 0.3 * cos(turn), 0.8, 0.3 * sin(turn)))
			p.torso.z = 0.12
		else: # Muscles.
			for i: int in 2:
				p.reach(i, Vector3(0.62, 0.52, -0.05), Vector3(1, -0.3, 0))
			p.torso.x = 0.12
		p.head = Vector3(0.15, 0, 0.08 * beat(t, 5.0))

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Tout le corps dans le lancer.
		super(p, t, back)
		p.torso *= 1.4
		p.torso.x = -0.24 * smoothstep(0.06, 0.2, t)
		p.lift.y = 0.03

	func _slam(p: DriverPose, t: float) -> void: # Cogne trois fois.
		for i: int in 2:
			p.reach(i, Vector3(0.2, 0.05 + 0.75 * bounce(t, 5.0, 0.4), -0.6))
		p.torso.x = -0.2
		p.head.x = 0.2 * beat(t, 5.0)


## Chauve-souris, théâtrale : se drape dans ses manches, puis se dévoile, ailes déployées.
class Bat extends DriverStyle:
	func _init() -> void:
		figures = [Figure.BACKFLIP, Figure.TABLE, Figure.ROLL]
		mouth = Vector3(0, 0.06, -0.24)
		breath_rate = 1.7
		breath = 1.5
		snap = 13.0
		ear_stiffness = 180.0
		ear_damping = 9.0
		tic_every = 7.5
		tic_time = 2.2

	func habit(p: DriverPose) -> void:
		p.wings = 0.18 * beat(now, 0.9 + 1.5 * speed) + 0.35 * boost + air * (0.35 + 0.45 * beat(now, 4.5))
		p.head.x = 0.05
		for i: int in 2:
			p.ears[i] = Vector3(0.55 * boost, 0.45 * whim(now, 1.3, i), 0.2 * boost)

	func tic(p: DriverPose, t: float) -> void:
		p.touch(1, mouth + Vector3(-0.1, 0.0, -0.1), Vector3(1, 0.2, -0.3)) # Le regard par-dessus la manche.
		p.torso.x = -0.06
		p.head = Vector3(-0.16, 0.55 * bump(t, 0.3, 1.2) - 0.55 * bump(t, 1.1, 2.0), 0)
		p.wings = 0.4
		p.both_ears(Vector3(0.35, 0, 0))

	func joy(p: DriverPose, t: float) -> void:
		var turn := fmod(t, 3.0)
		if turn < 0.55:
			for i: int in 2:
				p.touch(i, mouth + Vector3(-0.08, 0.02 - 0.06 * i, -0.09 - 0.03 * i), Vector3(1, 0.1, -0.3))
			p.head.x = -0.25
			p.wings = -0.4
		elif turn < 2.2: # Rire renversé, bras grands ouverts.
			for i: int in 2:
				p.reach(i, Vector3(0.68, 0.72 + 0.08 * beat(t, 4.0), -0.08))
			p.torso.x = 0.12
			p.head = Vector3(0.28 + 0.07 * beat(t, 4.0), 0, 0)
			p.wings = 0.6 + 0.45 * beat(t, 3.0)
		else: # Révérence.
			p.touch(1, Vector3(0.0, -0.2, -0.24))
			p.reach(0, Vector3(0.9, 0.2, 0.15))
			p.torso.x = -0.26
			p.head.x = -0.35
			p.wings = 0.7

	func sulk(p: DriverPose, _t: float) -> void:
		for i: int in 2:
			p.touch(i, mouth + Vector3(-0.08, 0.02 - 0.06 * i, -0.09 - 0.03 * i), Vector3(1, 0.1, -0.3))
		p.head.x = -0.3
		p.wings = -0.4
		p.both_ears(Vector3(0.6, 0, 0.35))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.ROLL: # Se drape dans ses manches, comme pour dormir.
			for i: int in 2:
				p.touch(i, mouth + Vector3(-0.08, 0.02 - 0.06 * i, -0.09 - 0.03 * i), Vector3(1, 0.1, -0.3))
			p.wings = -0.4
			return
		for i: int in 2:
			p.reach(i, Vector3(0.92, 0.3 + 0.2 * beat(t, 4.0), 0))
		p.wings = 0.6 + 0.6 * beat(t, 4.0)
		p.lift.y = 0.06

	func attack(p: DriverPose, t: float, kind: ItemCatalog.Kind, back: bool) -> void:
		super(p, t, kind, back)
		p.wings = lerpf(-0.4, 1.0, smoothstep(0.05, 0.2, t))

	func _point(p: DriverPose, t: float) -> void: # Lâche son serviteur d'un revers de manche.
		var out := smoothstep(0.08, 0.24, t)
		p.touch(1, mouth + Vector3(-0.1, 0.0, -0.1), Vector3(1, 0.2, -0.3))
		if out > 0.0:
			p.reach(1, Vector3(-0.3, 0.3, -0.5).lerp(Vector3(0.8, 0.45, -0.4), out), Vector3(1, 0.2, 0))
		p.torso.y = lerpf(0.3, -0.3, out)
		p.head = Vector3(lerpf(-0.2, 0.15, out), 0, 0)


## Crabe : ses yeux regardent chacun où ils veulent, ses pinces claquent toutes seules.
class Crab extends DriverStyle:
	func _init() -> void:
		figures = [Figure.ROLL, Figure.WHIP, Figure.SPIN]
		mouth = Vector3(0, 0.15, -0.2)
		stiffness = 140.0
		damping = 16.0
		breath_rate = 2.0
		breath = 1.5
		ear_stiffness = 130.0
		ear_damping = 7.0
		tic_every = 5.0
		tic_time = 1.5

	func habit(p: DriverPose) -> void:
		for i: int in 2:
			p.ears[i] = Vector3(0.22 * whim(now, 1.1, i * 7.0) + 0.6 * boost, 0.35 + 0.45 * whim(now, 0.9, 2.0 + i), 0.16 * whim(now, 1.3, 9.0 + i) + 0.35 * shock)
			p.claws[i] = _snap(fmod(now + i * 1.4, 2.8))

	func tic(p: DriverPose, t: float) -> void:
		for i: int in 2:
			p.reach(i, Vector3(0.45, 0.28 + 0.12 * beat(t, 1.3, i * 0.5), -0.7))
			p.claws[i] = _clack(t, i)
			p.ears[i] = Vector3(-0.3, -0.05, 0.25) # Regarde ses pinces.
		p.torso.z = 0.08 * beat(t, 1.3)

	func joy(p: DriverPose, t: float) -> void:
		p.torso.z = 0.24 * beat(t, 1.3) # Danse de côté, castagnettes en l'air.
		p.lift.x = -0.05 * beat(t, 1.3)
		p.lift.y = 0.03 * bounce(t, 2.6)
		for i: int in 2:
			p.reach(i, Vector3(0.5, 0.78 + 0.16 * beat(t, 1.3, i * 0.5), -0.15), Vector3(1, -0.2, 0))
			p.claws[i] = _clack(t, i)
			p.ears[i] = Vector3(0, 0, 0.35 * beat(t, 2.6, i * 0.5))

	func anger(p: DriverPose, t: float, i: int) -> void:
		p.reach(i, Vector3(0.85, 0.3, -0.3 - 0.2 * bounce(t, 2.5)))
		p.claws[i] = _clack(t, 0)
		p.both_ears(Vector3(-0.3, 0, 0))

	func sulk(p: DriverPose, t: float) -> void:
		p.torso.x = -0.12
		p.head.y = 0.2 * beat(t, 0.7)
		p.both_ears(Vector3(-0.5, 0, 0.7))

	func _clack(t: float, i: int) -> float:
		return lerpf(-0.6, 1.0, bounce(t, 4.0, i * 0.5))

	## Deux claquements rapprochés.
	func _snap(t: float) -> float:
		return maxf(bump(t, 0.0, 0.25), bump(t, 0.25, 0.5))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		joy(p, t)
		if figure == Figure.ROLL: # Pinces grandes ouvertes de chaque côté.
			for i: int in 2:
				p.reach(i, Vector3(0.92, 0.25, 0), Vector3(1, -0.2, 0))

	func attack(p: DriverPose, t: float, kind: ItemCatalog.Kind, back: bool) -> void:
		super(p, t, kind, back)
		for i: int in 2: # Serrées, puis ouvertes d'un coup : il lâche.
			p.claws[i] = lerpf(-0.6, 1.2, smoothstep(0.1, 0.17, t))
			p.ears[i] = Vector3(0.7 if back or kind == ItemCatalog.Kind.JELLY else -0.35, 0, 0)

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Des deux pinces, de côté.
		var out := smoothstep(0.06, 0.18, t)
		for i: int in 2:
			p.reach(i, Vector3(0.6, 0.5, 0.3).lerp(Vector3(0.25, 0.25, 0.8 if back else -0.88), out), Vector3(1, 0, 0))
		p.torso.z = 0.18 * beat(t, 1.6)


## Salamandre, mécanicienne de locomotive : gestes vifs entrecoupés d'arrêts, comme un lézard, et corde du sifflet.
class Salamander extends DriverStyle:
	func _init() -> void:
		figures = [Figure.WHIP, Figure.BACKFLIP, Figure.SPIN]
		mouth = Vector3(0, 0.15, -0.2)
		stiffness = 200.0
		damping = 20.0
		breath_rate = 3.4
		head_follow = 0.2
		snap = 30.0
		tail_rate = 0.8
		tail_swing = 1.5
		tic_every = 6.0
		tic_time = 1.7

	func habit(p: DriverPose) -> void:
		p.head = Vector3(0.1 * whim(now, 0.7, 1.0), 0.24 * whim(now, 0.7) * (1.0 - absf(drift)), 0.14 * whim(now, 1.4, 2.0))
		p.lift.y = 0.006 * bounce(now, 2.0 + 3.0 * speed) # Au rythme des bielles.

	func tic(p: DriverPose, t: float) -> void:
		_whistle(p, t)

	func joy(p: DriverPose, t: float) -> void:
		if fmod(t, 3.0) < 1.3: # Imite les bielles.
			for i: int in 2:
				var turn := (t * 2.2 + i * 0.5) * TAU
				p.reach(i, Vector3(0.3, -0.18 + 0.24 * sin(turn), -0.38 + 0.26 * cos(turn)), Vector3(0.6, -0.3, 0.8))
			p.lift.y = 0.025 * bounce(t, 4.4)
			p.head.x = 0.12 * beat(t, 2.2)
		else:
			_whistle(p, fmod(t, 3.0) - 1.3)
			p.reach(0, Vector3(0.5, 0.75 + 0.15 * beat(t, 3.0), -0.1))

	func _whistle(p: DriverPose, t: float) -> void:
		var pull := maxf(bump(t, 0.2, 0.8), bump(t, 0.75, 1.55))
		p.reach(1, Vector3(0.3, 0.95 - 0.55 * pull, -0.12))
		p.torso.z = -0.12 * pull
		p.head = Vector3(0.26, -0.3, 0)

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.SPIN:
			for i: int in 2: # Les bielles s'emballent.
				var turn := (t * 3.2 + i * 0.5) * TAU
				p.reach(i, Vector3(0.45, 0.25 + 0.3 * sin(turn), -0.35 + 0.3 * cos(turn)), Vector3(0.6, -0.3, 0.8))
			p.lift.y = 0.05
			return
		_whistle(p, t + 0.2)
		p.reach(0, Vector3(0.75, 0.6, 0.0))
		p.tail_lift = 0.35

	func _hold_tight(p: DriverPose, t: float) -> void: # Pleine vapeur : la corde du sifflet.
		_whistle(p, t + 0.2)

	func _throw(p: DriverPose, t: float, back: bool) -> void: # Pelletée de charbon, à deux mains.
		var out := smoothstep(0.06, 0.2, t)
		var from := Vector3(0.1, -0.3, 0.3)
		for i: int in 2:
			p.reach(i, from.lerp(Vector3(0.1 + 0.25 * i, 0.6, 0.6) if back else Vector3(0.1, 0.35, -0.85), out))
		p.torso = Vector3(lerpf(-0.2, 0.1, out), 0.35 * (1.0 - out), 0)


## Hibou, digne : la tête reste droite quoi qu'il arrive, tourne jusque dans son dos, et il salue en militaire.
class Owl extends DriverStyle:
	func _init() -> void:
		figures = [Figure.TABLE, Figure.SPIN, Figure.BACKFLIP]
		mouth = Vector3(0, 0.17, -0.25)
		stiffness = 120.0
		damping = 20.0
		breath_rate = 1.4
		breath = 1.3
		head_follow = -0.85
		look_head = 3.0
		look_torso = 0.0
		snap = 12.0
		tic_every = 7.0
		tic_time = 2.0

	func habit(p: DriverPose) -> void:
		p.torso.x = 0.04
		p.head = Vector3(0, 0.34 * whim(now, 1.9), 0.12 * whim(now, 2.6, 3.0))
		p.both_ears(Vector3(0.6 * boost, 0, -0.3 * shock))

	func tic(p: DriverPose, t: float) -> void:
		p.head.y = 2.9 * (smoothstep(0.1, 0.45, t) - smoothstep(1.2, 1.7, t)) # Regarde derrière lui sans bouger le buste.
		p.head.z = 0.2 * bump(t, 0.5, 1.2)

	func joy(p: DriverPose, t: float) -> void:
		var turn := fmod(t, 3.0)
		if turn < 1.0: # Salut réglementaire.
			p.touch(1, Vector3(0.2, 0.3, -0.2), Vector3(1, 0.1, 0))
			p.torso.x = 0.08
			p.head.x = 0.08
		else: # Puis il bat des ailes, tout de même.
			var flap := beat(t, 2.4)
			for i: int in 2:
				p.reach(i, Vector3(0.9, 0.3 + 0.5 * flap, 0.0))
			p.lift.y = -0.04 * flap + 0.03
			p.head.x = 0.1
		p.both_ears(Vector3(0, 0, -0.35))

	func anger(p: DriverPose, _t: float, i: int) -> void:
		p.head = Vector3(-0.12, (i * 2 - 1) * -0.5, 0) # Toise l'autre, une aile levée.
		p.reach(i, Vector3(0.75, 0.6, -0.1))
		p.both_ears(Vector3(-0.2, 0, -0.4))

	func trick(p: DriverPose, t: float, figure: Figure) -> void:
		if figure == Figure.SPIN: # Salut impeccable pendant que tout tourne.
			p.touch(1, Vector3(0.2, 0.3, -0.2), Vector3(1, 0.1, 0))
			p.torso.x = 0.08
			return
		for i: int in 2:
			p.reach(i, Vector3(0.92, 0.35 + 0.4 * beat(t, 2.6, 0.25), 0))
		p.lift.y = 0.04

	func _toss(p: DriverPose, t: float) -> void: # Sa tête fait demi-tour, le buste reste digne.
		p.reach(1, Vector3(0.3, 0.1, -0.5).lerp(Vector3(0.7, 0.35, 0.5), smoothstep(0.06, 0.2, t)), Vector3(1, 0.1, 0))
		p.head.y = -2.7 * smoothstep(0.0, 0.2, t)

	func _slam(p: DriverPose, t: float) -> void: # Un seul grand battement d'ailes.
		for i: int in 2:
			p.reach(i, Vector3(0.75, lerpf(0.65, -0.35, smoothstep(0.1, 0.24, t)), -0.1))
		p.lift.y = 0.08 * bump(t, 0.1, 0.5)
