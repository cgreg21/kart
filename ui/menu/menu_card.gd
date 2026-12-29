class_name MenuCard
extends HudWidget
## Titre et fiches du menu principal : logo, statistiques du kart, longueur et record du circuit.

var menu: MainMenu


func _init() -> void:
	rate = 0.0 # L'écran de chargement doit apparaître avant que l'image se fige.


func _draw() -> void:
	match menu.screen:
		MainMenu.Screen.TITLE:
			_draw_logo()
		MainMenu.Screen.KART:
			_heading("CHOISIS TON KART")
			_draw_kart()
		MainMenu.Screen.TRACK:
			_heading("CHOISIS LE CIRCUIT")
			_draw_track()
		MainMenu.Screen.CUP:
			_heading("CHOISIS LA COUPE")
			_draw_cup()
		MainMenu.Screen.LOBBY:
			_heading("QUI JOUE ?")
			text(Vector2(70, size.y - 26), "← → changer de kart   ·   A ou Entrée valider   ·   B ou Échap annuler, quitter", 16, PAPER, 0.0, 4)
			return
		MainMenu.Screen.RULES:
			_heading("À PLUSIEURS")
		MainMenu.Screen.OPTIONS:
			_heading("OPTIONS")
		MainMenu.Screen.GRAPHICS:
			_heading("GRAPHISMES")
		MainMenu.Screen.LOADING:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.14))
			text(size / 2.0, "CHARGEMENT…", 40, PAPER, 0.5)
			return
	text(Vector2(70, size.y - 26), "↑ ↓ choisir   ·   ← → régler   ·   Entrée ou A valider   ·   Échap ou B retour", 16, PAPER, 0.0, 4)


func _draw_logo() -> void:
	for i: int in 3:
		slab(Rect2(62 - i * 14, 74 + i * 38, 330 + i * 26, 30), Color(ACCENT, 0.9 - i * 0.22))
	text(Vector2(70, 186), "KART", 150, PAPER, 0.0, 22)


func _heading(title: String) -> void:
	slab(Rect2(54, 60, text_width(title, 40) + 70, 64), ACCENT)
	text(Vector2(84, 107), title, 40)


func _draw_kart() -> void:
	var model := GameSettings.values.kart
	slab(Rect2(54, 408, 440, 190), INK, ACCENT)
	text(Vector2(112, 444), KartCatalog.TAGLINES[model], 19)
	stat_bars(Vector2(104, 476), model)


func _draw_track() -> void:
	slab(Rect2(54, 352, 440, 104), INK, ACCENT)
	text(Vector2(100, 390), "Longueur", 19, FADED, 0.0, 0)
	text(Vector2(450, 390), "%d m" % menu.track_length, 21, PAPER, 1.0, 0)
	text(Vector2(90, 430), "Record, 3 tours", 19, FADED, 0.0, 0)
	digits(Vector2(442, 430), format_time(menu.record) if menu.record > 0.0 else "—", 21, ACCENT, 1.0)


func _draw_cup() -> void:
	var tracks := TrackCatalog.CUPS[GameSettings.values.cup]
	slab(Rect2(54, 352, 440, 30 + tracks.size() * 38), INK, ACCENT)
	for i: int in tracks.size():
		var y := 390 + i * 38
		text(Vector2(98 - i * 6, y), str(i + 1), 21, ACCENT)
		text(Vector2(134 - i * 6, y), TrackCatalog.NAMES[tracks[i]], 21)
