class_name ThemedCircuit
extends RefCounted
## Socle des circuits à thème : sections courantes, accessoires de course et sol. Chaque circuit fournit son habillage (TrackLook),
## son tracé et son décor.

var road := RibbonBuilder.Style.new()
## Pont, rampe : la route sans bas-côtés.
var elevated := RibbonBuilder.Style.new()
var antigrav := RibbonBuilder.Style.new()
## Tremplin ou envol : une figure est possible.
var ramp := RibbonBuilder.Style.new()
## Autre route (RibbonBuilder.add_fork) : plus étroite, sur pont ou collée à une paroi.
var side: RibbonBuilder.Style
var wall: RibbonBuilder.Style
var track := RibbonBuilder.new(Vector3.ZERO)


## `shoulder` : largeur (m) des bas-côtés, 0 sur l'eau ou dans le ciel.
func _init(look: TrackLook, width: float, color: Color, shoulder: float) -> void:
	look.themed = true
	track.look = look
	for style: RibbonBuilder.Style in [road, elevated, ramp]:
		style.width = width
		style.color = color
		style.shoulder = 0.0
	road.shoulder = shoulder
	ramp.trick = true
	antigrav.surface_name = "antigravité"
	antigrav.color = Color(0.44, 0.46, 0.52)
	antigrav.width = width - 2.0
	antigrav.shoulder = 0.0
	antigrav.antigravity = true
	antigrav.glow = 0.5
	side = elevated.duplicate_style()
	side.width = 10.0
	side.color = color.lerp(Color(0.75, 0.62, 0.4), 0.22)
	wall = antigrav.duplicate_style()
	wall.width = 10.0


## Construit la route et ses accessoires. `pads` : [section, place, écart] ; `rows` : [section, place]. Plaques, panneaux et
## anneaux des sections de saut se déduisent du tracé. `ground` : faux quand la route survole l'eau ou le vide.
static func equip(parent: Node3D, track: RibbonBuilder, pads: Array, rows: Array, with_items: bool, ground: bool = true, ground_visible: bool = false) -> TrackProps:
	track.build(parent)
	var props := TrackProps.new(parent, track)
	var pad := preload("res://resources/boosts/pad.tres") as BoostSpec
	props.add_arch(track.samples[0])
	if ground:
		var area := Rect2(track.samples[0].origin.x, track.samples[0].origin.z, 0, 0)
		for sample: Transform3D in track.samples:
			area = area.expand(Vector2(sample.origin.x, sample.origin.z))
		area = area.grow(170.0)
		props.add_ground(Vector3(area.get_center().x, 0, area.get_center().y), area.size, ground_visible)
	for trench: Rect2 in track.trenches:
		props.flood(trench)
	for place: Array in pads:
		props.add_boost_pad(place[0], place[1], place[2], pad)
	for ribbon: RibbonBuilder in track.ribbons():
		for segment: RibbonBuilder.Segment in ribbon.segments:
			if not segment.style.trick:
				continue
			props.add_boost_pad(segment.name, 0.25, 0.0, pad)
			var glides := segment.name.begins_with("Envol")
			if glides:
				props.add_glide_gate(segment.name, 0.8)
			props.add_panel(segment.name, TrackProps.BLUE if glides else TrackProps.ORANGE)
	props.add_antigravity_panels()
	props.add_fork_signs()
	if with_items:
		for row: Array in rows:
			props.add_item_row(row[0], row[1])
	if track.look.weather != TrackLook.Weather.NONE:
		parent.add_child(WeatherCloud.new(track.look))
	return props
