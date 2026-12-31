class_name MenuCard
extends HudWidget
## Habillage du menu principal : bandeau du titre, aide en bas, fiches du pilote, du circuit et de la coupe, écran de chargement.

## Clic sur « Retour » dans l'aide.
signal back_asked

const HEADER := 72.0
const FOOTER := 46.0
const TITLES: Dictionary[MainMenu.Screen, String] = {MainMenu.Screen.MODE: "CHOISIS L'ÉPREUVE", MainMenu.Screen.ENGINE: "CHOISIS LA CYLINDRÉE", MainMenu.Screen.KART: "CHOISIS TON PILOTE",
	MainMenu.Screen.TRACK: "CHOISIS LE CIRCUIT", MainMenu.Screen.CUP: "CHOISIS LA COUPE", MainMenu.Screen.LOBBY: "QUI JOUE ?", MainMenu.Screen.OPTIONS: "OPTIONS", MainMenu.Screen.GRAPHICS: "GRAPHISMES"}

var menu: MainMenu
var _back := Button.new()
## Coin de la page de 1280 × 720 au milieu de la fenêtre.
var _corner: Vector2


func _init() -> void:
	rate = 0.0 # L'écran de chargement doit apparaître avant que l'image se fige.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	super()
	_back.flat = true
	_back.focus_mode = Control.FOCUS_NONE
	_back.z_index = 2
	add_child(_back)
	_back.pressed.connect(back_asked.emit)


func _state() -> Array:
	var values := GameSettings.values
	return [menu.screen, menu.on_gamepad, size, values.kart, values.track, values.cup, values.engine, menu.track_length, menu.record, _hint(),
		Engine.get_process_frames() if menu.screen == MainMenu.Screen.TITLE else 0]


func _draw() -> void:
	_corner = ((size - MenuPage.SIZE) / 2.0).round()
	_back.visible = menu.screen not in [MainMenu.Screen.TITLE, MainMenu.Screen.LOADING, MainMenu.Screen.LOBBY]
	match menu.screen:
		MainMenu.Screen.TITLE:
			_draw_title()
			return
		MainMenu.Screen.LOADING:
			_draw_loading()
			return
		MainMenu.Screen.HOME:
			MenuArt.logo(self, _corner + Vector2(176, 6), 320.0)
		MainMenu.Screen.KART:
			_draw_kart(_corner)
		MainMenu.Screen.TRACK:
			_draw_track(_corner)
		MainMenu.Screen.CUP:
			_draw_cup(_corner)
	if menu.screen in TITLES:
		_draw_header(TITLES[menu.screen])
	_draw_footer()


func _draw_title() -> void:
	MenuArt.logo(self, _corner + Vector2(24, 92 + 5.0 * sin(Time.get_ticks_msec() / 700.0)), 630.0) # Il flotte à peine.
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
	var label := "Appuie sur A" if menu.on_gamepad else "Appuie sur Entrée"
	var wide := text_width(label, 34) + 90.0
	var at := Rect2(size.x / 2.0 - wide / 2.0, size.y - 118.0, wide, 62)
	MenuArt.panel(self, at, 31.0, Color(MenuArt.NIGHT, 0.78), Color(MenuArt.NIGHT, 0.78))
	MenuArt.ring(self, at, 31.0, 3.0, Color(MenuArt.FOCUS, 0.35 + 0.65 * pulse))
	text(Vector2(size.x / 2.0, size.y - 75.0), label, 34, PAPER.lerp(MenuArt.FOCUS, pulse), 0.5)


## Bandeau : titre à gauche, choix déjà faits à droite, et un filet en damier.
func _draw_header(title: String) -> void:
	draw_rect(Rect2(0, 0, size.x, HEADER - 10.0), Color(MenuArt.NIGHT, 0.94))
	draw_rect(Rect2(0, HEADER - 10.0, size.x, 10.0), RED)
	MenuArt.checkers(self, Rect2(0, HEADER - 10.0, size.x, 10.0), 5.0, PAPER)
	draw_rect(Rect2(0, HEADER, size.x, 3.0), MenuArt.NIGHT)
	var wide := text_width(title, 36) + 90.0
	draw_colored_polygon([Vector2(0, 0), Vector2(_corner.x + wide + 14.0, 0), Vector2(_corner.x + wide, HEADER - 10.0), Vector2(0, HEADER - 10.0)], RED.darkened(0.1))
	draw_line(Vector2(_corner.x + wide + 14.0, 0), Vector2(_corner.x + wide, HEADER - 10.0), RIM, 5.0, true)
	MenuArt.headline(self, Vector2(_corner.x + 44, 45), title, 36)
	var right := size.x - _corner.x - 40.0
	if _has_mode():
		if menu.screen != MainMenu.Screen.ENGINE:
			var engine := GameSettings.values.engine
			right = _chip(right, EngineClass.NAMES[engine], EngineClass.COLORS[engine])
		_chip(right, MainMenu.MODE_NAMES[menu.mode()], menu.mode_color())


func _has_mode() -> bool:
	return menu.screen in [MainMenu.Screen.ENGINE, MainMenu.Screen.KART, MainMenu.Screen.TRACK, MainMenu.Screen.CUP]


## Pastille calée à droite ; retourne la place restante.
func _chip(right: float, label: String, color: Color) -> float:
	var wide := text_width(label, 19) + 32.0
	MenuArt.sticker(self, Rect2(right - wide, 15, wide, 31), 15.0, color.lightened(0.12), color.darkened(0.18), RIM, 1.8)
	text(Vector2(right - wide / 2.0, 38), label, 19, PAPER, 0.5)
	return right - wide - 16.0


## Aide : ce que fait la tuile choisie, puis les touches de l'appareil utilisé.
func _draw_footer() -> void:
	var top := size.y - FOOTER
	draw_rect(Rect2(0, top, size.x, FOOTER), Color(MenuArt.NIGHT, 0.94))
	draw_rect(Rect2(0, top - 3.0, size.x, 3.0), RIM)
	text(Vector2(_corner.x + 44, top + 30.0), _hint(), 19, PAPER, 0.0, 0)
	var x := size.x - _corner.x - 40.0
	var keys: Array[Array] = [["B", "Échap", "Retour", RED], ["A", "Entrée", "Valider", Color(0.36, 0.66, 0.16)]]
	for i: int in keys.size():
		var end := x
		x -= text_width(keys[i][2], 18)
		text(Vector2(x, top + 30.0), keys[i][2], 18, PAPER, 0.0, 0)
		if menu.on_gamepad:
			x -= 24.0
			disc(Vector2(x + 4.0, top + 23.0), 13.0, keys[i][3])
			text(Vector2(x + 3.0, top + 29.5), keys[i][0], 17, PAPER, 0.5, 0)
			x -= 14.0
		else:
			var wide := text_width(keys[i][1], 15) + 18.0
			x -= wide + 8.0
			MenuArt.panel(self, Rect2(x, top + 10.0, wide, 26), 6.0, PAPER, PAPER.darkened(0.22))
			text(Vector2(x + wide / 2.0 - 1.0, top + 28.5), keys[i][1], 15, MenuArt.NIGHT, 0.5, 0)
		if i == 0:
			_back.position = Vector2(x - 4.0, top)
			_back.size = Vector2(end - x + 8.0, FOOTER)
		x -= 26.0


func _hint() -> String:
	if menu.screen in [MainMenu.Screen.OPTIONS, MainMenu.Screen.GRAPHICS]:
		return "Gauche et droite pour régler ; tout s'applique aussitôt"
	if menu.screen == MainMenu.Screen.LOBBY:
		return "Gauche et droite pour changer de pilote"
	var tile := get_viewport().gui_get_focus_owner() as MenuTile
	if tile:
		return tile.hint
	return "Gauche et droite : niveau des adversaires" if menu.screen == MainMenu.Screen.ENGINE else ""


func _draw_kart(at: Vector2) -> void:
	var model := GameSettings.values.kart
	var card := Rect2(at + Vector2(48, 462), Vector2(570, 164))
	MenuArt.sticker(self, card, 16.0, HudWidget.ROAD.darkened(0.45), MenuArt.NIGHT)
	var color := KartCatalog.livery(model, KartStage.PAINT)
	MenuArt.panel(self, Rect2(card.position, Vector2(214, 164)), 16.0, color.lightened(0.1), color.darkened(0.35))
	text(card.position + Vector2(107, 74), KartCatalog.NAMES[model], 27, PAPER, 0.5)
	var weight: int = KartCatalog.LEVELS[model][2]
	text(card.position + Vector2(107, 108), "Léger" if weight < 9 else "Moyen" if weight < 14 else "Lourd", 18, PAPER, 0.5, 4)
	stat_bars(card.position + Vector2(248, 32), model)


func _draw_track(at: Vector2) -> void:
	for cup: int in TrackCatalog.CUPS.size():
		var head := Rect2(at + Vector2(44 + cup * 184, 98), Vector2(174, 84))
		var color := MenuArt.CUP_COLORS[cup]
		var is_lit: bool = GameSettings.values.track in TrackCatalog.CUPS[cup]
		MenuArt.sticker(self, head, 14.0, color.lightened(0.1) if is_lit else HudWidget.ROAD.darkened(0.3), color.darkened(0.25) if is_lit else MenuArt.NIGHT, RIM, 2.6)
		MenuIcons.cup(self, head.position + Vector2(40, 42), 31.0, cup)
		text(head.position + Vector2(80, 49), TrackCatalog.CUP_NAMES[cup], 19)
	var index := GameSettings.values.track
	var photo := Rect2(at + Vector2(800, 98), Vector2(436, 246))
	MenuArt.sticker(self, Rect2(photo.position, Vector2(436, 552)), 18.0, HudWidget.ROAD.darkened(0.45), MenuArt.NIGHT)
	MenuArt.picture(self, MenuArt.photo(index), photo, 18.0)
	MenuArt.title(self, photo.position + Vector2(22, 228), TrackCatalog.NAMES[index], 36)
	text(at + Vector2(824, 380), "Longueur", 17, FADED, 0.0, 0)
	text(at + Vector2(1000, 380), "%d m" % menu.track_length, 20, PAPER, 1.0, 0)
	text(at + Vector2(1030, 380), "Record", 17, FADED, 0.0, 0)
	digits(at + Vector2(1214, 380), format_time(menu.record) if menu.record > 0.0 else "—", 20, ACCENT, 1.0)


## Les circuits de la coupe, dans l'ordre des courses.
func _draw_cup(at: Vector2) -> void:
	var tracks := TrackCatalog.CUPS[GameSettings.values.cup]
	var left := 640.0 - (tracks.size() * 290.0 - 20.0) / 2.0
	MenuArt.sticker(self, Rect2(at + Vector2(left - 20.0, 390), Vector2(tracks.size() * 290.0 + 20.0, 224)), 20.0, HudWidget.ROAD.darkened(0.45), MenuArt.NIGHT)
	for i: int in tracks.size():
		var photo := Rect2(at + Vector2(left + i * 290.0, 410), Vector2(270, 152))
		MenuArt.picture(self, MenuArt.photo(tracks[i]), photo, 14.0)
		MenuArt.ring(self, photo.grow(-1.0), 14.0, 3.0, RIM)
		disc(photo.position + Vector2(22, 22), 17.0, MenuArt.CUP_COLORS[GameSettings.values.cup])
		text(photo.position + Vector2(21, 29), str(i + 1), 20, PAPER, 0.5)
		text(photo.position + Vector2(135, 183), TrackCatalog.NAMES[tracks[i]], 20, PAPER, 0.5)


func _draw_loading() -> void:
	var is_race := menu.mode() >= 0
	var values := GameSettings.values
	draw_rect(Rect2(Vector2.ZERO, size), MenuArt.NIGHT)
	var title := "Terrain d'essai"
	if is_race:
		var is_cup := menu.mode() == 0
		var track: int = TrackCatalog.CUPS[values.cup][0] if is_cup else values.track
		MenuArt.picture(self, MenuArt.photo(track), Rect2(Vector2.ZERO, size), 0.0)
		title = TrackCatalog.NAMES[track]
	draw_colored_polygon([Vector2(0, size.y - 170), Vector2(size.x, size.y - 210), size, Vector2(0, size.y)], Color(MenuArt.NIGHT, 0.88))
	draw_line(Vector2(0, size.y - 170), Vector2(size.x, size.y - 210), RED, 18.0, true)
	for i: int in 48: # Damier du logo, le long de la pente.
		var from := Vector2(0, size.y - 170).lerp(Vector2(size.x, size.y - 210), i / 48.0)
		var step := Vector2(size.x, -40.0) / 48.0
		var row := Vector2(0, -4.5 if i % 2 == 0 else 4.5)
		draw_line(from + row, from + step + row, RIM, 9.0)
	MenuArt.logo(self, Vector2(_corner.x + 40, 26), 250.0)
	MenuArt.title(self, Vector2(_corner.x + 60, size.y - 80), title, 64)
	if is_race:
		var label := "%s  ·  %s" % [MainMenu.MODE_NAMES[menu.mode()], EngineClass.NAMES[values.engine]]
		text(Vector2(_corner.x + 62, size.y - 38), label, 25, MenuArt.FOCUS)
	text(Vector2(size.x - _corner.x - 60, size.y - 50), "Chargement…", 30, PAPER, 1.0)
