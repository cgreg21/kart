class_name MenuTile
extends Button
## Grande tuile colorée du menu. Choisie, elle grossit et son liseré crème passe à l'or et palpite ; `painter` en dessine le contenu.

const GROWTH := 0.05
const RADIUS := 18.0

## Aide affichée en bas de l'écran.
var hint: String = ""
var color: Color
## Remplit la tuile à la place de la couleur.
var picture: Texture2D
## Appelé avec la tuile, une fois le fond dessiné.
var painter: Callable
## Place dans la page, hors animation.
var place: Rect2

var _lift: float = 0.0
var _time: float = 0.0


func _init(tile_color: Color, paint: Callable, tile_hint: String = "") -> void:
	color = tile_color
	painter = paint
	hint = tile_hint
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	focus_entered.connect(func() -> void:
		_time = 0.0
		z_index = 1)
	focus_exited.connect(func() -> void: z_index = 0)


func _process(delta: float) -> void:
	var before := _lift
	_lift = move_toward(_lift, 1.0 if has_focus() else 0.0, delta * 8.0)
	if has_focus() or _lift != before:
		_time += delta
		scale = Vector2.ONE * (1.0 + GROWTH * ease(_lift, 0.4) - (0.03 if button_pressed else 0.0))
		queue_redraw()


## Entre en glissant vers le haut, `delay` secondes après les premières.
func enter(delay: float) -> void:
	size = place.size
	pivot_offset = size / 2.0
	position = place.position + Vector2(0, 46)
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", place.position, 0.28).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.14).set_delay(delay)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var radius := minf(RADIUS, size.y * 0.2)
	var beat := 0.5 + 0.5 * sin(_time * 6.0)
	var rim := HudWidget.RIM.lerp(MenuArt.FOCUS.lerp(Color.WHITE, beat * 0.3), _lift)
	# Les petites tuiles sont serrées : liseré plus fin.
	MenuArt.sticker(self, rect, radius, color.lightened(0.14), color.darkened(0.22), rim, (4.0 if size.y > 110.0 else 2.6) + _lift * (1.4 + beat))
	if picture:
		MenuArt.picture(self, picture, rect, radius)
	else: # Reflet du haut, comme sur les lettres et la route du logo.
		MenuArt.panel(self, Rect2(6, 5, size.x - 12, minf(size.y * 0.3, 44.0)), radius - 4.0, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.02))
	painter.call(self)
