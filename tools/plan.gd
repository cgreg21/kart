extends SceneTree
## Vérifie les tracés sans les construire : longueurs, courbes, pentes, écart entre deux niveaux qui se croisent.
##   godot --headless --path . --script res://tools/plan.gd -- <sortie.json> [identifiants…]


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var plans := {}
	for index: int in TrackCatalog.IDS.size():
		var id := TrackCatalog.IDS[index]
		if arguments.size() > 1 and id not in arguments.slice(1):
			continue
		var track := TrackCatalog.lay_out(index)
		var roads: Array = []
		for ribbon: RibbonBuilder in track.ribbons():
			roads.append(_describe(ribbon, ribbon == track))
		for i: int in track.forks.size():
			roads[i + 1]["first"] = track.forks[i].first
			roads[i + 1]["last"] = track.forks[i].last
			roads[i + 1]["main"] = track.distances[track.forks[i].last] - track.distances[track.forks[i].first]
		plans[id] = roads
	var file := FileAccess.open(arguments[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(plans))
	quit()


func _describe(ribbon: RibbonBuilder, closed: bool) -> Dictionary:
	var points: Array = []
	for sample: Transform3D in ribbon.samples:
		points.append([snappedf(sample.origin.x, 0.01), snappedf(sample.origin.y, 0.01), snappedf(sample.origin.z, 0.01), snappedf(sample.basis.y.y, 0.01)])
	var sections: Array = []
	for segment: RibbonBuilder.Segment in ribbon.segments:
		sections.append([segment.name, segment.first, segment.last, segment.style.width / 2.0 + segment.style.shoulder, segment.style.antigravity, segment.style.trick])
	return {"points": points, "sections": sections, "closed": closed, "length": ribbon.distances[-1]}
