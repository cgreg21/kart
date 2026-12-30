shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Bassin des mirages : eau presque immobile où se reflète le couchant. Des facettes irisées flottent sous la surface.
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.16, 0.3);
uniform vec3 sky_low : source_color = vec3(1.0, 0.55, 0.3);
uniform vec3 sky_high : source_color = vec3(0.42, 0.3, 0.68);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 a = texture(ripples, world.xz / 9.0 + TIME * vec2(0.012, 0.007)).rg - 0.5;
	vec2 b = texture(ripples, world.xz / 3.7 - TIME * vec2(0.017, 0.022)).rg - 0.5;
	float calm = smoothstep(140.0, 10.0, length(VERTEX));
	vec3 up = normalize(vec3((a.x + b.x) * 0.16 * calm, 1.0, (a.y + b.y) * 0.16 * calm));
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(-VERTEX, 0.0)).xyz);
	float fresnel = pow(1.0 - max(dot(eye, up), 0.0), 3.0);
	vec3 bounce = reflect(-eye, up);
	vec3 sky = mix(sky_low, sky_high, smoothstep(0.02, 0.55, bounce.y));
	ALBEDO = deep;
	EMISSION = mix(deep * 0.35, sky * 0.8, 0.16 + 0.7 * fresnel);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ALPHA = 0.8 + 0.2 * fresnel;
}
