class_name SpeedWidget
extends HudWidget
## Compteur : vitesse, boost en cours et charge du dérapage.

const RADIUS := 74.0
const FROM := deg_to_rad(140.0)
const SWEEP := deg_to_rad(260.0)
const MAX_KMH := 160.0

var _shown: float = 0.0
var _flash: float = 0.0


func _process(delta: float) -> void:
	_shown = KartMath.damp(_shown, absf(viewed.kart.forward_speed) * 3.6, 14.0, delta)
	_flash = move_toward(_flash, 1.0 if viewed.kart.boost.is_active() else 0.0, delta * 5.0)
	super(delta)


func _state() -> Array:
	var kart := viewed.kart
	return [roundi(_shown * 2.0), _flash, kart.drift.is_drifting(), kart.drift.charge if kart.drift.is_drifting() else 0.0]


func _draw() -> void:
	var kart := viewed.kart
	var center := Vector2(size.x - 104.0, size.y - 98.0)
	disc(center, RADIUS + 13.0, INK)
	var ratio := clampf(_shown / MAX_KMH, 0.0, 1.0)
	var boost_color := kart.boost.current.color if kart.boost.is_active() else ACCENT
	var color := PAPER.lerp(ACCENT, smoothstep(0.35, 0.75, ratio)).lerp(boost_color, _flash)
	draw_arc(center, RADIUS, FROM, FROM + SWEEP, 48, Color(1, 1, 1, 0.14), 11.0, true)
	if ratio > 0.005:
		if _flash > 0.0:
			draw_arc(center, RADIUS, FROM, FROM + SWEEP * ratio, 48, Color(color, 0.3 * _flash), 21.0, true)
		draw_arc(center, RADIUS, FROM, FROM + SWEEP * ratio, 48, color, 11.0, true)
	for mark: int in range(0, int(MAX_KMH) + 1, 20):
		var way := Vector2.from_angle(FROM + SWEEP * mark / MAX_KMH)
		draw_line(center + way * (RADIUS - 11.0), center + way * (RADIUS - (18.0 if mark % 40 == 0 else 14.0)), FADED, 2.0, true)
	digits(center + Vector2(0, 14), str(roundi(_shown)), 42, PAPER, 0.5)
	text(center + Vector2(0, 36), "km/h", 15, FADED, 0.5, 0)
	if kart.drift.is_drifting():
		_draw_charge(center, kart)


## Trois arcs autour du compteur : un par niveau de mini-turbo.
func _draw_charge(center: Vector2, kart: KartController) -> void:
	var thresholds := kart.stats.charge_thresholds
	var previous := 0.0
	for level: int in thresholds.size():
		var start := FROM + SWEEP * level / thresholds.size() + 0.03
		var span := SWEEP / thresholds.size() - 0.06
		var filled := clampf(inverse_lerp(previous, thresholds[level], kart.drift.charge), 0.0, 1.0)
		draw_arc(center, RADIUS + 19.0, start, start + span, 20, INK, 10.0, true)
		if filled > 0.02:
			draw_arc(center, RADIUS + 19.0, start, start + span * filled, 20, KartVisuals.LEVEL_COLORS[level + 1], 7.0, true)
		previous = thresholds[level]
