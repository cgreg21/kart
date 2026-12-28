class_name Graphics
## Réglages graphiques : listes de choix, préréglages et application immédiate. Les valeurs vivent dans GameSettings.

## Réglage -> choix proposés, dans l'ordre des valeurs enregistrées : ajouter à la fin, ne pas réordonner.
const CHOICES: Dictionary[String, Array] = {
	"resolution": ["Écran", "1440p", "1080p", "900p", "720p"],
	"quality": ["Fluide", "Équilibrée", "Nette", "Très nette", "Maximale"],
	"antialiasing": ["Non", "FXAA", "SMAA", "MSAA 2x", "MSAA 4x"],
	"shadows": ["Non", "Basses", "Moyennes", "Élevées"],
	"glow": ["Non", "Léger", "Fort"],
	"motion_blur": ["Non", "Léger", "Fort"],
	"depth_blur": ["Non", "Léger", "Fort"],
	"colors": ["Naturelles", "Vives"],
	"fullscreen": ["Non", "Oui"],
	"vsync": ["Non", "Oui"],
	"show_fps": ["Non", "Oui"],
}
const PRESETS: Array[String] = ["Bas", "Moyen", "Élevé", "Ultra"]
const PRESET_VALUES: Dictionary[String, Array] = {
	"resolution": [3, 2, 2, 0],
	"quality": [0, 1, 2, 3],
	"antialiasing": [1, 3, 3, 4],
	"shadows": [1, 2, 2, 3],
	"glow": [0, 0, 1, 1],
	"motion_blur": [0, 1, 1, 1],
	"depth_blur": [0, 0, 0, 1],
}
## Hauteur de l'image affichée (lignes, en 16:9) ; 0 : celle de la fenêtre.
const RESOLUTIONS: Array[int] = [0, 1440, 1080, 900, 720]
## Hauteur maximale de la 3D (lignes) ; l'interface garde la résolution de l'image.
const HEIGHTS: Array[int] = [720, 810, 900, 1080, 100000]
const BASE := Vector2(1280, 720)
const SHADOW_SIZES: Array[int] = [1024, 1024, 2048, 4096]
const SHADOW_RANGES: Array[float] = [40.0, 40.0, 60.0, 110.0]


static func apply_all(tree: SceneTree) -> void:
	apply_window(tree.root)
	for daylight: Node in tree.get_nodes_in_group("daylight"):
		apply_light(daylight.get_node("Sun") as DirectionalLight3D)
		apply_environment((daylight.get_node("Environment") as WorldEnvironment).environment)
	for rig: Node in tree.get_nodes_in_group("camera_rigs"):
		apply_camera(rig as RacingCameraRig)


static func apply_window(window: Window) -> void:
	var lines := RESOLUTIONS[GameSettings.values.resolution]
	var factor := lines / BASE.y if lines > 0 else 1.0
	# En mode « viewport », tout est dessiné à cette taille puis étiré à celle de la fenêtre.
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if lines > 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size = Vector2i(BASE * factor)
	window.content_scale_factor = factor
	apply_scale(window)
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
	sun.shadow_enabled = level > 0
	sun.directional_shadow_max_distance = SHADOW_RANGES[level]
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
	environment.adjustment_enabled = GameSettings.values.colors > 0
	environment.adjustment_saturation = 1.2
	environment.adjustment_contrast = 1.06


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
	return clampf(float(HEIGHTS[GameSettings.values.quality]) / maxf(lines, 1.0), 0.25, 1.0)


## Préréglage qui correspond exactement aux valeurs actuelles, ou -1.
static func preset() -> int:
	for i: int in PRESETS.size():
		if PRESET_VALUES.keys().all(func(key: String) -> bool: return GameSettings.values[key] == PRESET_VALUES[key][i]):
			return i
	return -1


static func use_preset(index: int) -> void:
	for key: String in PRESET_VALUES:
		GameSettings.values[key] = PRESET_VALUES[key][index]
