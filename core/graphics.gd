class_name Graphics
## Réglages graphiques : listes de choix, préréglages et application immédiate. Les valeurs vivent dans GameSettings.

## Réglage -> choix proposés, dans l'ordre des valeurs enregistrées : ajouter à la fin, ne pas réordonner.
const CHOICES: Dictionary[String, Array] = {
	"resolution": ["Écran", "1440p", "1080p", "900p", "720p"],
	"quality": ["Fluide", "Équilibrée", "Nette", "Très nette", "Maximale", "Très fluide"],
	"adaptive": ["Non", "Oui"],
	"antialiasing": ["Non", "FXAA", "SMAA", "MSAA 2x", "MSAA 4x"],
	"shadows": ["Non", "Basses", "Moyennes", "Élevées"],
	"glow": ["Non", "Léger", "Fort"],
	"motion_blur": ["Non", "Léger", "Fort"],
	"depth_blur": ["Non", "Léger", "Fort"],
	"colors": ["Naturelles", "Vives"],
	"look": ["Naturel", "Arcade"],
	"fullscreen": ["Non", "Oui"],
	"vsync": ["Non", "Oui"],
	"show_fps": ["Non", "Oui"],
	"details": ["Allégés", "Complets"],
}
## Ordre affiché, quand ce n'est pas celui des valeurs.
const ORDER: Dictionary[String, Array] = {"quality": [5, 0, 1, 2, 3, 4]}
const PRESETS: Array[String] = ["Très bas", "Bas", "Moyen", "Élevé", "Ultra"]
const PRESET_VALUES: Dictionary[String, Array] = {
	"resolution": [4, 3, 2, 2, 0],
	"quality": [5, 0, 1, 2, 3],
	"antialiasing": [0, 1, 3, 3, 4],
	"shadows": [1, 1, 2, 2, 3],
	"glow": [0, 0, 0, 1, 1],
	"motion_blur": [0, 0, 1, 1, 1],
	"depth_blur": [0, 0, 0, 0, 1],
	"details": [0, 0, 1, 1, 1],
}
## Hauteur de l'image affichée (lignes, en 16:9) ; 0 : celle de la fenêtre.
const RESOLUTIONS: Array[int] = [0, 1440, 1080, 900, 720]
## Hauteur maximale de la 3D (lignes) ; l'interface garde la résolution de l'image.
const HEIGHTS: Array[int] = [720, 810, 900, 1080, 100000, 540]
const BASE := Vector2(1280, 720)
## Résolution adaptative : part de la définition choisie en dessous de laquelle on ne descend pas, et pas de réglage.
## Une image plus fine que nécessaire peut descendre plus bas, jusqu'à ADAPTIVE_LINES lignes ou la moitié.
const ADAPTIVE_LOWEST := 0.65
const ADAPTIVE_LINES := 640.0
const ADAPTIVE_STEP := 0.07
## Tolérance des niveaux de détail (pixels de la 3D) : 1 par défaut dans Godot ; l'écart ne se voit pas.
const LOD := 1.5
## Détails allégés : tolérance de l'écran partagé, et herbe moins loin (m).
const LIGHT_GRASS := 34.0
## Écran partagé : tolérance des niveaux de détail (pixels) ; les vues sont petites, l'écart ne se voit pas.
const SPLIT_LOD := 2.0
const SHADOW_SIZES: Array[int] = [1024, 1024, 2048, 4096]
const SHADOW_RANGES: Array[float] = [40.0, 40.0, 60.0, 110.0]


## Vues 3D dessinées à chaque image (écran partagé), et part de la définition choisie (résolution adaptative).
static var views: int = 1
static var adapted: float = 1.0
## La définition est au plus bas et le GPU ne suit toujours pas : le flou de mouvement, calculé à la définition de l'écran, s'efface.
static var strained: bool = false
## Le soleil projette des ombres en direct.
static var casting: bool = true


## Petite configuration : moins de détails au loin, et aucune passe plein écran.
static func is_light() -> bool:
	return GameSettings.values.details == 0


## Préréglage conseillé pour une carte graphique : intégrée, « Bas » ; sans carte, « Très bas » ; sinon « Élevé ».
static func suggested(adapter: RenderingDevice.DeviceType) -> int:
	match adapter:
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return 1
		RenderingDevice.DEVICE_TYPE_CPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
			return 0
	return 3


static func apply_all(tree: SceneTree) -> void:
	apply_window(tree.root)
	for grass: Node in tree.get_nodes_in_group("verge_grass"):
		(grass as VergeGrass).apply()
	for daylight: Node in tree.get_nodes_in_group("daylight"):
		apply_light(daylight.get_node("Sun") as DirectionalLight3D)
		apply_environment((daylight.get_node("Environment") as WorldEnvironment).environment)
	for rig: Node in tree.get_nodes_in_group("camera_rigs"):
		apply_camera(rig as RacingCameraRig)
	for split: Node in tree.get_nodes_in_group("split_screens"):
		(split as SplitScreen).apply()


static func apply_window(window: Window) -> void:
	var lines := RESOLUTIONS[GameSettings.values.resolution]
	var factor := lines / BASE.y if lines > 0 else 1.0
	# En mode « viewport », tout est dessiné à cette taille puis étiré à celle de la fenêtre.
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if lines > 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size = Vector2i(BASE * factor)
	window.content_scale_factor = factor
	apply_scale(window)
	window.mesh_lod_threshold = SPLIT_LOD if is_light() else LOD
	var antialiasing: int = GameSettings.values.antialiasing
	window.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA,
			Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED][antialiasing]
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED,
			Viewport.MSAA_2X, Viewport.MSAA_4X][antialiasing]


static func apply_scale(window: Window) -> void:
	window.scaling_3d_scale = scale_for(render_height(window.size))


static func apply_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if GameSettings.values.vsync else DisplayServer.VSYNC_DISABLED)


static func apply_fullscreen(window: Window) -> void:
	window.mode = Window.MODE_FULLSCREEN if GameSettings.values.fullscreen else Window.MODE_WINDOWED


static func apply_light(sun: DirectionalLight3D) -> void:
	var level: int = GameSettings.values.shadows
	SunShade.refresh()
	# Ombres basses : celles du décor, calculées d'avance, suffisent là où elles existent ; les karts gardent leur ombre de contact.
	casting = level > 1 or level == 1 and not SunShade.is_active()
	sun.shadow_enabled = casting
	# Les ombres sont recalculées pour chaque vue : à plusieurs, seules les plus proches sont gardées.
	sun.directional_shadow_max_distance = SHADOW_RANGES[level] if views == 1 else minf(SHADOW_RANGES[level], 40.0)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level == 3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZES[level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if level == 3 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)


static func apply_environment(environment: Environment) -> void:
	var glow: int = GameSettings.values.glow
	environment.glow_enabled = glow > 0
	environment.glow_intensity = [0.0, 0.5, 1.0][glow]
	environment.glow_bloom = [0.0, 0.04, 0.12][glow]
	environment.glow_hdr_threshold = 0.95
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var arcade: bool = GameSettings.values.look > 0
	if arcade: # Halo franc autour de ce qui brille, sans voile sur le reste : l'image de SpeedBlur doit rester nette.
		environment.glow_intensity *= 1.3
		environment.glow_bloom = 0.0
	# À trois ou quatre, ou en détails allégés, pas de passe plein écran par vue : ces réglages gratuits s'en approchent.
	var plain := arcade and (views > 2 or is_light())
	environment.adjustment_enabled = GameSettings.values.colors > 0 or plain
	environment.adjustment_saturation = 1.15 if plain else (1.07 if arcade else 1.2) # Le rendu arcade avive déjà les couleurs.
	environment.adjustment_contrast = 1.0 if arcade and not plain else 1.06


static func apply_camera(rig: RacingCameraRig) -> void:
	if rig.underwater:
		apply_environment(rig.underwater)
	var blur: int = GameSettings.values.depth_blur
	var attributes: CameraAttributesPractical = null
	if blur > 0:
		attributes = CameraAttributesPractical.new()
		attributes.dof_blur_far_enabled = true
		attributes.dof_blur_far_distance = [0.0, 90.0, 45.0][blur]
		attributes.dof_blur_far_transition = 120.0
		attributes.dof_blur_amount = [0.0, 0.05, 0.1][blur]
		# Forme la plus rapide : le flou haut de gamme coûtait 10 ms par image sur un GPU intégré.
		RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_BOX)
		RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_VERY_LOW, false)
	rig.camera.attributes = attributes


## Hauteur réellement dessinée : l'image s'agrandit au-delà du 16:9 pour remplir la fenêtre.
static func render_height(window: Vector2i) -> int:
	var lines := RESOLUTIONS[GameSettings.values.resolution]
	if lines == 0:
		return window.y
	return roundi(lines * maxf(BASE.aspect() / maxf(Vector2(window).aspect(), 0.1), 1.0))


static func scale_for(lines: int) -> float:
	return clampf(float(HEIGHTS[GameSettings.values.quality]) / maxf(lines, 1.0), 0.25, 1.0) * adapted


## Vrai quand même la définition la plus basse n'y suffit pas ; reste vrai tant qu'elle n'est pas remontée.
static func is_strained(current: float, frame: float, gpu: float, budget: float, floor_share: float) -> bool:
	return current <= floor_share + 0.001 and (strained or frame > budget * 1.06 and gpu > frame * 0.5)


## Part la plus basse que la résolution adaptative s'autorise, pour cette fenêtre.
static func lowest(lines: int) -> float:
	return clampf(ADAPTIVE_LINES / maxf(minf(lines, HEIGHTS[GameSettings.values.quality]), 1.0), 0.5, ADAPTIVE_LOWEST)


## Nouvelle part de la définition, d'après le temps d'une image et la part du GPU (ms). Baisse quand l'image est en retard et que le GPU
## en prend plus de la moitié ; nettement libre, il n'est pas la cause d'un retard, et la définition remonte. Entre les deux, rien ne bouge.
## Un GPU intégré passe encore 3 à 5 ms à afficher l'image, que cette mesure ne voit pas : attendre qu'il remplisse le budget serait trop tard.
static func adapt(current: float, frame: float, gpu: float, budget: float, floor_share: float = ADAPTIVE_LOWEST) -> float:
	if frame > budget * 1.06 and gpu > budget * 0.62 and gpu > frame * 0.5:
		return maxf(current - ADAPTIVE_STEP * (2.0 if gpu > budget * 1.5 else 1.0), floor_share) # Loin du compte, à grands pas.
	if frame < budget * 1.2 and gpu < budget * 0.47:
		return minf(current + ADAPTIVE_STEP, 1.0)
	return current


## Lissage d'une vue de l'écran partagé : à trois ou quatre, MSAA coûterait plus cher que le décor.
static func apply_view(view: SubViewport, window: Window) -> void:
	var multisampled := window.msaa_3d != Viewport.MSAA_DISABLED
	view.msaa_3d = window.msaa_3d if views < 3 else Viewport.MSAA_DISABLED
	view.screen_space_aa = window.screen_space_aa if views < 3 or not multisampled else Viewport.SCREEN_SPACE_AA_FXAA
	view.mesh_lod_threshold = SPLIT_LOD


## Pixels à calculer pour une vue qui occupe `share` de l'écran : le plafond de la 3D vaut pour l'écran entier.
static func view_size(window: Window, share: Vector2) -> Vector2i:
	var lines := render_height(window.size)
	var height := lines * scale_for(lines)
	return Vector2i((Vector2(height * Vector2(window.size).aspect(), height) * share).round()).max(Vector2i(2, 2))


## Préréglage qui correspond exactement aux valeurs actuelles, ou -1.
static func preset() -> int:
	for i: int in PRESETS.size():
		if PRESET_VALUES.keys().all(func(key: String) -> bool: return GameSettings.values[key] == PRESET_VALUES[key][i]):
			return i
	return -1


static func use_preset(index: int) -> void:
	for key: String in PRESET_VALUES:
		GameSettings.values[key] = PRESET_VALUES[key][index]
