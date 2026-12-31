shader_type spatial;
render_mode cull_back, shadows_disabled;
// Cristaux au bord du verglas (ItemIce) : ils poussent d'un coup, puis fondent. INSTANCE_CUSTOM : instant de la pousse (s), phase, durée (s).

uniform float now = 0.0;

varying float tall;

void vertex() {
	float age = now - INSTANCE_CUSTOM.r;
	float grown = clamp(age / 0.22, 0.0, 1.0);
	float size = grown * (1.0 + 0.35 * exp(-age * 9.0) * sin(age * 26.0)) * smoothstep(INSTANCE_CUSTOM.b, INSTANCE_CUSTOM.b - 1.4, age);
	tall = VERTEX.y;
	VERTEX *= vec3(mix(0.5, 1.0, size), size, mix(0.5, 1.0, size)) * step(0.001, size);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 color = mix(vec3(0.1, 0.42, 0.72), vec3(0.72, 0.94, 1.0), smoothstep(0.0, 0.75, tall));
	ALBEDO = color;
	EMISSION = color * 0.16 + vec3(0.55, 0.85, 1.0) * rim * 0.45;
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
}
