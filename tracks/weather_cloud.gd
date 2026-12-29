class_name WeatherCloud
extends MeshInstance3D
## Particules de l'ambiance (neige, pétales, braises…) : un seul mesh qui se répète autour de chaque caméra (weather.gdshader).

const COUNT := 420


func _init(look: TrackLook) -> void:
	mesh = _grains()
	custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0) # Toujours autour de la caméra.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/weather.gdshader")
	material.set_shader_parameter("tint", look.weather_color)
	for key: String in _settings(look.weather):
		material.set_shader_parameter(key, _settings(look.weather)[key])
	material_override = material


static func _settings(kind: TrackLook.Weather) -> Dictionary:
	match kind:
		TrackLook.Weather.SNOW:
			return {"drift": Vector3(0.8, -1.7, 0.4), "size": 0.1, "swing": 0.9}
		TrackLook.Weather.PETALS:
			return {"drift": Vector3(1.5, -0.9, 0.7), "size": 0.17, "swing": 1.4, "shape": 1, "spin": 1.6}
		TrackLook.Weather.EMBERS:
			return {"drift": Vector3(0.7, 1.5, 0.2), "size": 0.07, "swing": 1.1, "glow": 2.2}
		TrackLook.Weather.BUBBLES:
			return {"drift": Vector3(0.1, 1.3, 0.1), "size": 0.16, "swing": 0.5, "shape": 2, "spin": 0.0}
		TrackLook.Weather.SPORES:
			return {"drift": Vector3(0.25, 0.18, 0.15), "size": 0.07, "swing": 1.2, "glow": 1.3}
	return {"drift": Vector3(0.1, 0.05, 0.1), "size": 0.08, "swing": 1.8, "glow": 2.0}


static func _grains() -> Mesh:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in COUNT:
		tool.set_color(Color(random.randf(), random.randf(), random.randf(), random.randf()))
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			tool.set_uv(corner)
			tool.add_vertex(Vector3.ZERO)
	return tool.commit()
