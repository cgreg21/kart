class_name TrackCatalog
## Circuits disponibles, dans l'ordre du Grand Prix.

const BUILDERS: Array[Script] = [preload("res://tracks/circuit_one/circuit_one.gd"), preload("res://tracks/circuit_two/circuit_two.gd")]
const NAMES: Array[String] = ["Circuit 1", "Lagune"]
## Noms de fichier des fantômes : ne pas les changer.
const IDS: Array[String] = ["circuit_one", "circuit_two"]


static func ghost_path(index: int) -> String:
	return "user://ghosts/%s.ghost" % IDS[index]


static func build(index: int, parent: Node3D, with_items: bool) -> RibbonBuilder:
	return BUILDERS[index].call("build", parent, with_items)


static func lay_out(index: int) -> RibbonBuilder:
	return BUILDERS[index].call("lay_out")
