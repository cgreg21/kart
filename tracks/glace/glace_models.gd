class_name GlaceModels
extends ThemeModels
## Palais de glace : château de cristal, arche au flocon, stalactites, congères, oriflammes rouges.

const ICE_BLUE := Color(0.42, 0.78, 0.98)
const PALE := Color(0.72, 0.92, 1.0)
const SNOW := Color(0.92, 0.96, 1.0)
const RED := Color(0.74, 0.1, 0.14)
const ROCK := Color(0.42, 0.52, 0.72)
const WARM := Color(1.0, 0.74, 0.34)


static func _shard(parts: PartMesh, at: Vector3, height: float, width: float, color: Color, lean: Vector2 = Vector2.ZERO) -> void:
	parts.lathe([Vector2(-1.0, width * 0.85), Vector2(height * 0.72, width), Vector2(height, 0.0)], color, at, Vector3(lean.y, 0, PI / 2.0 - lean.x), 6)


## Arche de blocs de glace, neige sur le dos, grand flocon au sommet.
static func ice_arch(half: float) -> Mesh:
	var parts := begin(0.15)
	parts.finish = F.ICE
	var reach := half + 3.4
	for i: int in 15:
		var angle := PI * i / 14.0
		var thick := lerpf(3.4, 2.2, sin(angle))
		var at := Vector3(-cos(angle) * reach, sin(angle) * 13.4 + 0.6, 0)
		parts.box(Vector3(thick * 1.5, thick * 1.9, 5.2 + 0.8 * sin(i * 2.0)), at, ICE_BLUE.lightened(0.12 * (i % 3)), Vector3(0.1 * sin(i * 3.0), 0.12 * cos(i * 2.0), PI / 2.0 - angle + PI / 2.0))
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			_shard(parts, Vector3(side * (reach + 1.4 + i * 1.1), 0, (i % 3 - 1) * 2.2), 7.5 - i * 1.1, 1.1, PALE.darkened(0.08 * (i % 2)), Vector2(side * 0.12, 0.05 * (i % 2)))
	parts.shade = 0.0
	for i: int in 9: # Stalactites, loin au-dessus des karts.
		var angle := PI * (0.24 + 0.52 * i / 8.0)
		var long := 1.6 + 1.3 * fposmod(i * 0.618, 1.0)
		parts.cylinder(0.0, 0.42, long, Vector3(-cos(angle) * (reach - 2.0), sin(angle) * 11.6 - long * 0.4, sin(i * 2.0) * 1.4), PALE, Vector3.ZERO, 6)
	parts.finish = F.MATTE
	for i: int in 11:
		var angle := PI * (0.1 + 0.8 * i / 10.0)
		parts.blob(Vector3(2.4, 0.9, 3.1), Vector3(-cos(angle) * (reach + 1.1), sin(angle) * 14.6 + 1.0, 0), SNOW, 0.16, 9, 5, i)
	parts.finish = F.PAINT
	for z: float in [-3.0, 3.0]:
		snowflake(parts, 3.4, Vector3(0, 14.8, z), Color(0.9, 0.97, 1.0), 0.6)
	return parts.commit()


## Tour ronde du château, toit en aiguille, fenêtre en ogive allumée.
static func _spire(parts: PartMesh, at: Vector3, radius: float, height: float, variant: int = 0) -> void:
	parts.finish = F.ICE
	parts.lathe([Vector2(-2.0, radius * 1.1), Vector2(height, radius), Vector2(height, radius * 1.25), Vector2(height + radius * 0.5, radius * 1.25), Vector2(height + radius * 0.5, radius * 0.95), Vector2(height + radius * 3.6, 0.0)], ICE_BLUE.lightened(0.08 * (variant % 3)), at, STAND, 8)
	parts.finish = F.LAMP
	for i: int in 4:
		var angle := TAU * i / 4.0 + 0.4
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.box(Vector3(radius * 0.5, radius * 1.2, 0.3), at + out * radius * 0.97 + Vector3.UP * height * 0.74, WARM, Vector3(0, PI / 2.0 - angle, 0))
	parts.finish = F.MATTE
	parts.lathe([Vector2(height + radius * 0.5, radius * 1.3), Vector2(height + radius * 0.75, radius * 1.1), Vector2(height + radius * 0.75, 0.0)], SNOW, at, STAND, 8)


## Château entier sur sa butte à terrasses. Base de 45 m de rayon.
static func castle() -> Mesh:
	var parts := begin(0.15)
	for i: int in 4:
		var rings: Array[PackedVector3Array] = []
		for point: Vector2 in [Vector2(1.0, 0.0), Vector2(0.94, 0.75), Vector2(0.9, 1.0), Vector2(0.0, 1.0)]:
			var ring: PackedVector3Array = []
			for j: int in 22:
				var angle := TAU * j / 22.0
				var r := (45.0 - i * 6.5) * point.x * (1.0 + 0.07 * sin(angle * 4.0 + i) + 0.04 * sin(angle * 9.0))
				ring.append(Vector3(cos(angle) * r, i * 6.5 + point.y * 6.5 - 1.5, -sin(angle) * r))
			rings.append(ring)
		parts.skin(rings, ROCK.lightened(0.08 * (i % 2)))
		for j: int in 14: # Neige sur chaque terrasse et cristaux au pied.
			var angle := TAU * (j + 0.5 * (i % 2)) / 14.0
			var r := 43.0 - i * 6.5
			parts.blob(Vector3(7.4, 1.5, 4.0), Vector3(cos(angle) * (r - 3.0), i * 6.5 + 5.4, sin(angle) * (r - 3.0)), SNOW, 0.14, 8, 4, j)
			if j % 3 == i % 3:
				parts.finish = F.ICE
				_shard(parts, Vector3(cos(angle), 0, sin(angle)) * (r + 1.0) + Vector3.UP * (i * 6.5 - 1.0), 9.0 + 3.0 * sin(j * 2.0), 1.5, PALE, Vector2(cos(angle) * 0.2, 0))
				parts.finish = F.MATTE
	parts.shade = 0.0
	var top := 24.0
	parts.finish = F.ICE
	parts.box(Vector3(30, 14, 18), Vector3(0, top + 6.0, 0), ICE_BLUE)
	parts.box(Vector3(12, 24, 20), Vector3(0, top + 11.0, 0), ICE_BLUE.lightened(0.12))
	for i: int in 9:
		for z: float in [-1.0, 1.0]:
			_shard(parts, Vector3((i - 4) * 3.6, top + 12.0, z * 8.6), 6.0 + (4.5 if i == 4 else 1.5 * (i % 2)), 0.9, PALE)
	for z: float in [-10.2, 10.2]:
		parts.finish = F.LAMP
		plate(parts, [Vector2(-3.4, -6.0), Vector2(3.4, -6.0), Vector2(3.4, 2.0), Vector2(1.9, 5.4), Vector2(0, 7.6), Vector2(-1.9, 5.4), Vector2(-3.4, 2.0)], 0.4, Vector3(0, top + 13.0, z), WARM)
		plate(parts, [Vector2(-2.6, -2.8), Vector2(2.6, -2.8), Vector2(2.6, 1.0), Vector2(0, 3.8), Vector2(-2.6, 1.0)], 0.4, Vector3(0, top + 2.8, z), WARM)
		for side: float in [-1.0, 1.0]:
			for k: int in 2:
				plate(parts, [Vector2(-1.3, -3.0), Vector2(1.3, -3.0), Vector2(1.3, 1.0), Vector2(0, 3.2), Vector2(-1.3, 1.0)], 0.4, Vector3(side * (8.4 + k * 4.0), top + 7.0, z * 0.9), WARM)
		parts.finish = F.ICE
		for x: float in [-1.15, 1.15]:
			parts.box(Vector3(0.35, 12.0, 0.4), Vector3(x, top + 13.0, z * 1.03), PALE)
		for y: float in [9.0, 12.4, 15.8]:
			parts.box(Vector3(6.8, 0.35, 0.4), Vector3(0, top + y, z * 1.03), PALE)
	for spot: Array in [[Vector3(-16, top - 3, -9), 3.0, 21.0], [Vector3(16, top - 3, -9), 3.0, 21.0], [Vector3(-16, top - 3, 9), 3.0, 24.0], [Vector3(16, top - 3, 9), 3.0, 24.0], [Vector3(-7, top, -9), 1.8, 26.0], [Vector3(7, top, -9), 1.8, 26.0], [Vector3(0, top, 4), 3.4, 33.0],
			[Vector3(-28, top - 9, -14), 3.2, 16.0], [Vector3(28, top - 9, -14), 3.2, 16.0], [Vector3(-29, top - 9, 14), 3.2, 18.0], [Vector3(29, top - 9, 14), 3.2, 18.0]]:
		_spire(parts, spot[0], spot[1], spot[2], roundi(spot[1] * 3.0))
	parts.finish = F.PAINT
	snowflake(parts, 4.6, Vector3(0, top + 27.0, -9.6), Color(0.86, 0.96, 1.0), 0.7)
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(2.4, 8.0, 0.3), Vector3(side * 4.8, top + 6.0, -10.4), RED)
		parts.box(Vector3(2.4, 8.0, 0.3), Vector3(side * 4.8, top + 6.0, 10.4), RED)
	return parts.commit()


## Congère arrondie.
static func snow_bank() -> Mesh:
	var parts := begin(0.22)
	for i: int in 4:
		parts.blob(Vector3(2.2 - 0.3 * i, 1.3 - 0.15 * i, 1.7 - 0.2 * i), Vector3(sin(i * 2.4) * 2.0, 0.1, cos(i * 2.4) * 0.9), SNOW.darkened(0.02 * i), 0.1, 10, 5, i)
	return parts.commit()


## Paroi rocheuse à corniche de neige et longues stalactites, face vers -Z.
static func icicle_cliff() -> Mesh:
	var parts := begin(0.25)
	for i: int in 5:
		var x := (i - 2) * 5.4
		for k: int in 3:
			parts.blob(Vector3(4.2 - 0.3 * k, 3.6, 3.8 - 0.3 * k), Vector3(x + sin(i + k * 2.0), 1.4 + k * 4.4, 1.4 + 0.6 * k + cos(i * 2.0 + k) * 0.6), ROCK.darkened(0.07 * ((i + k) % 3)), 0.22, 9, 5, i * 1.7 + k)
		parts.blob(Vector3(4.6, 1.7, 5.0), Vector3(x, 13.6, 0.2), SNOW, 0.14, 10, 5, i)
	parts.finish = F.ICE
	parts.shade = 0.0
	for i: int in 15:
		var long := 2.4 + 5.0 * fposmod(i * 0.618, 1.0)
		parts.cylinder(0.0, 0.62, long, Vector3((i - 7) * 1.7, 12.6 - long / 2.0, -4.0 + 0.6 * sin(i * 2.0)), PALE.darkened(0.08 * (i % 3)), Vector3.ZERO, 6)
	return parts.commit()


## Poteau rouge à flocon et chapeau d'or, coiffé de neige.
static func gate_post() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.box(Vector3(0.62, 1.95, 0.62), Vector3(0, 0.6, 0), RED)
	parts.finish = F.METAL
	parts.box(Vector3(0.78, 0.16, 0.78), Vector3(0, 1.62, 0), GOLD)
	parts.lathe([Vector2(0.0, 0.5), Vector2(0.42, 0.05)], GOLD, Vector3(0, 1.7, 0), STAND, 4)
	parts.finish = F.MATTE
	parts.blob(Vector3(0.36, 0.1, 0.36), Vector3(0, 1.74, 0), SNOW, 0.1, 7, 4)
	return parts.commit()


## Mât rouge et longue flamme.
static func pennon() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.cylinder(0.2, 0.16, 7.6, Vector3(0, 3.2, 0), RED, Vector3.ZERO, 8)
	parts.finish = F.METAL
	for y: float in [1.4, 6.2]:
		parts.lathe([Vector2(y, 0.26), Vector2(y + 0.35, 0.26)], GOLD, Vector3.ZERO, STAND, 8)
	parts.sphere(0.34, 0.6, Vector3(0, 7.2, 0), GOLD, 9)
	parts.finish = F.MATTE
	parts.blob(Vector3(0.34, 0.16, 0.34), Vector3(0, 7.5, 0), SNOW, 0.1, 7, 4)
	parts.sway = 0.16
	plate(parts, [Vector2(-0.1, 1.0), Vector2(-0.1, -0.7), Vector2(-1.8, -0.35), Vector2(-3.4, -0.8), Vector2(-5.2, -0.5), Vector2(-4.4, 0.0), Vector2(-5.3, 0.4), Vector2(-3.4, 0.4), Vector2(-1.8, 0.9)], 0.06, Vector3(0, 5.8, 0), RED)
	return parts.commit()


static func flake_banner() -> Mesh:
	return banner(RED, RED.darkened(0.1), GOLD, star(6, 0.24, 0.8), F.PAINT)


## Chalet enneigé, fenêtres chaudes.
static func chalet() -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(9, 4.6, 7.4), Vector3(0, 1.9, 0), Color(0.42, 0.26, 0.2))
	for y: int in 6:
		parts.box(Vector3(9.2, 0.14, 7.6), Vector3(0, 0.2 + y * 0.75, 0), Color(0.32, 0.19, 0.15))
	var roof := PrismMesh.new()
	roof.size = Vector3(7.3, 3.6, 8.9)
	parts.add(roof, Vector3(0, 6.0, 0), Color(0.42, 0.26, 0.2), ACROSS)
	parts.shade = 0.05
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(11.0, 0.8, 6.0), Vector3(0, 6.2, side * 2.4), SNOW, Vector3(side * 0.78, 0, 0))
	parts.blob(Vector3(5.6, 0.6, 1.1), Vector3(0, 8.1, 0), SNOW, 0.06, 10, 4)
	parts.box(Vector3(1.2, 4.0, 1.2), Vector3(2.8, 8.4, 1.4), ROCK)
	parts.finish = F.LAMP
	for x: float in [-2.8, 0.0, 2.8]:
		parts.box(Vector3(1.4, 1.5, 0.2), Vector3(x, 2.6, -3.75), WARM)
	return parts.commit()


## Stalactite qui tombe : pointe au sol, à l'origine. 6 m de haut.
static func falling_icicle() -> Mesh:
	var parts := begin()
	parts.finish = F.ICE
	parts.lathe([Vector2(0.0, 0.0), Vector2(1.6, 0.7), Vector2(3.6, 1.35), Vector2(5.4, 1.9), Vector2(6.0, 1.7), Vector2(6.2, 0.0)], PALE, Vector3.ZERO, STAND, 7)
	for i: int in 5:
		var angle := TAU * i / 5.0
		parts.lathe([Vector2(1.6 + 0.5 * (i % 2), 0.0), Vector2(3.4, 0.4), Vector2(5.8, 0.75), Vector2(6.1, 0.0)], ICE_BLUE, Vector3(cos(angle) * 1.55, 0, sin(angle) * 1.55), STAND, 5)
	return parts.commit()


## Portail du palais, en glace taillée : deux tours et une ogive. `half` : demi-largeur libre. Posé au niveau de la route.
static func palace_gate(half: float) -> Mesh:
	var parts := begin(0.06)
	for side: float in [-1.0, 1.0]:
		parts.finish = F.ICE
		parts.lathe([Vector2(-20, 5.0), Vector2(0, 4.0), Vector2(17, 3.4), Vector2(18, 4.6), Vector2(20.5, 4.6), Vector2(20.5, 3.2)], ICE_BLUE, Vector3(side * (half + 4.8), 0, 0), STAND, 10)
		parts.lathe([Vector2(20.5, 4.2), Vector2(26, 2.2), Vector2(35, 0.05)], PALE, Vector3(side * (half + 4.8), 0, 0), STAND, 10)
		parts.finish = F.LAMP
		for y: float in [5.0, 11.0]:
			parts.box(Vector3(1.4, 2.8, 0.3), Vector3(side * (half + 4.8), y, -3.85), WARM)
		parts.finish = F.METAL
		snowflake(parts, 1.7, Vector3(side * (half + 4.8), 37.2, 0), GOLD)
	parts.finish = F.ICE
	rib(parts, vault(half + 2.4, 16.5, 0.6, 3.0, 18, 6.0), 3.4, 1.6, PALE)
	rib(parts, vault(half + 5.6, 20.0, 0.6, 8.0, 18, 9.0), 2.2, 1.0, ICE_BLUE)
	for i: int in 9:
		var x := (i - 4) * half * 0.21
		parts.cylinder(0.05, 0.55, 2.4 + (i % 3), Vector3(x, 14.8 - absf(i - 4) * 1.25, 0), PALE, Vector3.ZERO, 6)
	return parts.commit()
