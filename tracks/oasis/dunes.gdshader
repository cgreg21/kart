shader_type spatial;
// Désert du couchant : sable ridé par le vent, grès en strates, verdure autour de l'eau. Tout se lit dans la position (m).
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform sampler2D relief : repeat_disable, filter_linear_mipmap_anisotropic;
// Roche, verdure, ombre des creux.
uniform sampler2D masks : repeat_disable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sand : source_color = vec3(0.79, 0.47, 0.25);
uniform vec3 sand_light : source_color = vec3(0.95, 0.68, 0.42);
uniform vec3 stone : source_color = vec3(0.7, 0.36, 0.2);
uniform vec3 stone_light : source_color = vec3(0.93, 0.62, 0.38);
uniform vec3 plants : source_color = vec3(0.2, 0.34, 0.09);
uniform vec3 plants_light : source_color = vec3(0.5, 0.56, 0.18);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (world.xz - area.xy) / area.zw;
	float inside = step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
	vec3 mask = mix(vec3(0.0, 0.0, 1.0), texture(masks, uv).rgb, inside);
	vec2 lean = (texture(relief, uv).rg * 2.0 - 1.0) * inside; // La compression ne garde que deux composantes.
	vec3 up = vec3(lean.x, sqrt(max(1.0 - dot(lean, lean), 0.0)), lean.y);
	float wide = texture(noise, world.xz / 95.0).r;
	float near = smoothstep(120.0, 25.0, length(VERTEX));
	vec2 fine = texture(grain, world.xz / 1.3).rg * 2.0 - 1.0;
	// Rides fines, en travers du vent.
	float phase = dot(world.xz, vec2(0.8, 0.6)) / 0.42 + texture(noise, world.xz / 13.0).r * 14.0;
	float ripple = cos(phase) * near * (1.0 - mask.r) * smoothstep(0.75, 0.95, up.y);
	vec3 ground = mix(sand, sand_light, clamp(smoothstep(0.35, 0.65, wide) * 0.7 + 0.12 * ripple + 0.3 * (up.y - 0.8), 0.0, 1.0));
	ground *= 1.0 + 0.08 * (fine.x + fine.y) * near;
	// Strates : bandes de hauteur irrégulière, plus claires sur les corniches.
	float level = world.y + 5.0 * texture(noise, world.xz / 60.0).r + 1.2 * texture(noise, world.xz / 9.0).r;
	float strata = texture(noise, vec2(level / 19.0, 0.37)).r;
	float thin = texture(noise, vec2(level / 4.3, 0.71)).r;
	vec3 side = abs(up);
	float crack = side.x > side.z ? texture(noise, vec2(world.z, world.y * 0.35) / 11.0).r : texture(noise, vec2(world.x, world.y * 0.35) / 11.0).r;
	vec3 rock = mix(stone, stone_light, smoothstep(0.32, 0.68, strata * 0.65 + thin * 0.35));
	rock *= 0.72 + 0.56 * smoothstep(0.25, 0.6, crack);
	rock = mix(rock, ground, smoothstep(0.72, 0.92, up.y) * 0.75); // Sable posé sur les replats.
	vec3 color = mix(ground, rock, smoothstep(0.25, 0.7, mask.r + 0.25 * (thin - 0.5)));
	float tuft = texture(noise, world.xz / 3.1).r;
	float turf = smoothstep(0.3, 0.6, mask.g + 0.5 * (tuft - 0.5));
	color = mix(color, mix(plants, plants_light, smoothstep(0.3, 0.7, tuft + 0.2 * fine.x)), turf);
	ALBEDO = color * mix(0.55, 1.0, mask.b);
	AO = mask.b;
	AO_LIGHT_AFFECT = 0.4;
	vec3 bent = normalize(up + vec3(-0.8, 0.0, -0.6) * -sin(phase) * 0.22 * near * (1.0 - mask.r) + vec3(fine.x, 0.0, fine.y) * 0.13 * near);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	// Lisière dorée à contre-jour, comme du sable soulevé.
	RIM = 0.22 * (1.0 - mask.r);
	RIM_TINT = 0.7;
}
