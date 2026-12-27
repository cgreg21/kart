class_name KartMath
## Fonctions pures partagées par la physique et la caméra.


## Part du chemin parcourue en `delta` par un amortissement exponentiel.
static func damp_weight(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)


static func damp(from: float, to: float, response: float, delta: float) -> float:
	return lerpf(from, to, damp_weight(response, delta))


## Amortit une direction unitaire. `fallback_axis` lève l'ambiguïté d'un demi-tour exact.
static func damp_direction(from: Vector3, to: Vector3, response: float, delta: float, fallback_axis: Vector3) -> Vector3:
	var angle := from.angle_to(to)
	if angle < 0.0001:
		return to
	var axis := from.cross(to)
	axis = axis.normalized() if axis.length() > 0.001 else fallback_axis.normalized()
	return from.rotated(axis, angle * damp_weight(response, delta)).normalized()


## Réoriente `basis` par la plus petite rotation qui amène son axe Y sur `up`.
static func align_up(basis: Basis, up: Vector3) -> Basis:
	var axis := basis.y.cross(up)
	if axis.length() < 0.000001:
		return basis
	return (Basis(axis.normalized(), basis.y.angle_to(up)) * basis).orthonormalized()


## Projette un vecteur sur le plan de normale `normal` en conservant sa longueur.
static func redirect_on_plane(vector: Vector3, normal: Vector3) -> Vector3:
	return vector.slide(normal).normalized() * vector.length()


## Zone morte remise à l'échelle, puis courbe de puissance (exposant 1 = linéaire).
static func stick_response(raw: float, deadzone: float, exponent: float) -> float:
	var amount := clampf((absf(raw) - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	return signf(raw) * pow(amount, exponent)


## Interpolation en trois points : t = -1 -> low, 0 -> mid, 1 -> high.
static func lerp3(low: float, mid: float, high: float, t: float) -> float:
	return lerpf(mid, high, t) if t >= 0.0 else lerpf(mid, low, -t)
