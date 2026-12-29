class_name Variety
extends RefCounted
## Écarts d'un exemplaire à l'autre, pour qu'un alignement ne paraisse pas copié. Voir Scenery.line, along et mixed.

## Rotation (rad) de part et d'autre de la pose normale ; PI : n'importe comment.
var yaw: float = 0.0
## Une fois sur deux, demi-tour : l'autre face vers la route.
var flips: bool = false
var sizes: Vector2 = Vector2.ONE
## Écart de proportion, en hauteur puis en largeur.
var stretch: Vector2 = Vector2.ZERO
## Inclinaison (rad) d'un arbre poussé au vent.
var lean: float = 0.0
## Décalages (m) le long de la route, et vers le dehors seulement.
var shift: Vector2 = Vector2.ZERO


static func of(yaw_: float, sizes_: Vector2, stretch_: Vector2 = Vector2.ZERO, shift_: Vector2 = Vector2.ZERO, lean_: float = 0.0, flips_: bool = false) -> Variety:
	var made := Variety.new()
	made.yaw = yaw_
	made.sizes = sizes_
	made.stretch = stretch_
	made.shift = shift_
	made.lean = lean_
	made.flips = flips_
	return made


static func tree() -> Variety:
	return of(PI, Vector2(0.72, 1.32), Vector2(0.16, 0.1), Vector2(2.2, 3.0), 0.05)


static func house() -> Variety:
	return of(0.09, Vector2(0.92, 1.14), Vector2(0.1, 0.09), Vector2(2.0, 2.5))


static func wall() -> Variety:
	return of(0.035, Vector2(0.96, 1.04), Vector2(0.16, 0.05), Vector2(0.4, 0.5), 0.0, true)


## Caisses, pots, tables.
static func thing() -> Variety:
	return of(PI, Vector2(0.78, 1.28), Vector2(0.08, 0.05), Vector2(2.0, 0.6))


## `place` : -Z vers la route.
func vary(place: Transform3D, luck: RandomNumberGenerator) -> Transform3D:
	var turn := luck.randf_range(-yaw, yaw) + (PI if flips and luck.randf() < 0.5 else 0.0)
	var size := luck.randf_range(sizes.x, sizes.y)
	var wide := size * (1.0 + luck.randf_range(-stretch.y, stretch.y))
	var high := size * (1.0 + luck.randf_range(-stretch.x, stretch.x))
	var tilt := Basis(Vector3.RIGHT.rotated(Vector3.UP, luck.randf() * TAU), luck.randf_range(0.0, lean)) if lean > 0.0 else Basis.IDENTITY
	var moved := place.translated_local(Vector3(luck.randf_range(-shift.x, shift.x), 0, luck.randf_range(0.0, shift.y)))
	return moved * Transform3D(tilt * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(wide, high, size)), Vector3.ZERO)


## Le même sans rotation ni décalage autres que ceux de sa pose : dernier recours quand l'écart fait toucher la route.
func calm() -> Variety:
	return of(minf(yaw, 0.02), Vector2(minf(sizes.x, 1.0), 1.0), stretch * 0.5, Vector2.ZERO, 0.0, flips)
