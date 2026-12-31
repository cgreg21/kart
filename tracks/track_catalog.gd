class_name TrackCatalog
## Circuits disponibles et coupes du Grand Prix.

const BUILDERS: Array[Script] = [preload("res://tracks/circuit_one/circuit_one.gd"), preload("res://tracks/circuit_two/circuit_two.gd"),
	preload("res://tracks/neopolis/neopolis.gd"), preload("res://tracks/oasis/oasis.gd"), preload("res://tracks/cathedrale/cathedrale.gd"),
	preload("res://tracks/serre/serre.gd"), preload("res://tracks/fonderie/fonderie.gd"), preload("res://tracks/station/station.gd"),
	preload("res://tracks/pontons/pontons.gd"), preload("res://tracks/mine/mine.gd"), preload("res://tracks/courrier/courrier.gd"),
	preload("res://tracks/cerisiers/cerisiers.gd"), preload("res://tracks/pirates/pirates.gd"), preload("res://tracks/glace/glace.gd")]
const NAMES: Array[String] = ["Riviera", "Lagune", "Néopolis", "Oasis du soleil", "Cathédrale", "Serre carnivore", "Fonderie", "Station abyssale",
	"Pontons du lagon", "Mine de cuivre", "Postes du ciel", "Port aux cerisiers", "Port pirate", "Palais de glace"]
## Noms de fichier des fantômes et des musiques : ne pas les changer, ajouter à la fin.
const IDS: Array[String] = ["circuit_one", "circuit_two", "neopolis", "oasis", "cathedrale", "serre", "fonderie", "station",
	"pontons", "mine", "courrier", "cerisiers", "pirates", "glace"]
## Coupes du Grand Prix : chaque circuit appartient à une seule.
const CUP_NAMES: Array[String] = ["Vagues", "Cimes", "Braises", "Minuit"]
const CUPS: Array[Array] = [[0, 1, 8, 11], [9, 10, 13], [3, 5, 6, 12], [2, 4, 7]]


## Un record par circuit et par cylindrée ; celui de 150cc garde le nom d'avant les cylindrées.
static func ghost_path(index: int, engine: EngineClass.Level = EngineClass.Level.CC150) -> String:
	return "user://ghosts/%s%s.ghost" % [IDS[index], "" if engine == EngineClass.Level.CC150 else "_" + EngineClass.NAMES[engine]]


## `parent` : la course. Son nœud Daylight prend le ciel et la lumière du circuit.
static func build(index: int, parent: Node3D, with_items: bool) -> RibbonBuilder:
	var track := BUILDERS[index].call("build", parent, with_items) as RibbonBuilder
	var daylight := parent.get_node_or_null("Daylight") as Daylight
	if daylight and track.look.themed:
		daylight.wear(track.look)
	return track


static func lay_out(index: int) -> RibbonBuilder:
	return BUILDERS[index].call("lay_out")
