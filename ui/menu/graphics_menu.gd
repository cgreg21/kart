class_name GraphicsMenu
extends MenuList
## Graphismes avancés. Chaque changement s'applique aussitôt, y compris derrière le menu de pause.

signal closed

const LABELS: Dictionary[String, String] = {"resolution": "Résolution", "quality": "Netteté de la 3D", "adaptive": "Résolution adaptative", "antialiasing": "Anticrénelage",
	"shadows": "Ombres", "glow": "Halo lumineux", "motion_blur": "Flou de mouvement", "depth_blur": "Flou du lointain",
	"look": "Rendu", "colors": "Couleurs", "details": "Détails", "vsync": "Synchro verticale", "show_fps": "Afficher les images/s"}

var _preset: MenuChoice
var _rows: Dictionary[String, MenuChoice] = {}


func _init() -> void:
	super(560.0, true)
	_preset = add_choice("Préréglage", Graphics.PRESETS, Graphics.preset(), func(index: int) -> void:
		Graphics.use_preset(index)
		_apply())
	for key: String in LABELS:
		var order := _order(key)
		var names := PackedStringArray(order.map(func(value: int) -> String: return Graphics.CHOICES[key][value]))
		_rows[key] = add_choice(LABELS[key], names, order.find(GameSettings.values[key]), func(place: int) -> void:
			GameSettings.values[key] = order[place]
			_apply())
	add_action("Retour", close)


func close() -> void:
	GameSettings.save_file()
	hide()
	closed.emit()


func open() -> void:
	_refresh()
	super()


func _apply() -> void:
	Graphics.apply_all(get_tree())
	Graphics.apply_vsync()
	_refresh()


func _refresh() -> void:
	_preset.value = Graphics.preset()
	_preset.queue_redraw()
	for key: String in _rows:
		_rows[key].value = _order(key).find(GameSettings.values[key])
		_rows[key].queue_redraw()


## Valeurs d'un réglage, dans l'ordre où le menu les propose.
func _order(key: String) -> Array:
	return Graphics.ORDER.get(key, range(Graphics.CHOICES[key].size()))
