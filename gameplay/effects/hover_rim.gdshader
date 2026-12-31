shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Jante allumée d'une roue repliée : anneau néon au bord du pneu, et pales de lumière qui tournent avec elle.

uniform vec3 tint = vec3(0.15, 0.8, 1.0);
uniform float power = 0.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float d = length(at);
	float angle = atan(at.y, at.x);
	float blade = fract((angle + d * 1.6) * 5.0 / TAU);
	float blades = smoothstep(0.45, 1.0, blade) * smoothstep(0.2, 0.34, d) * smoothstep(0.62, 0.52, d);
	float ring = smoothstep(0.05, 0.0, abs(d - 0.66));
	float bead = smoothstep(0.045, 0.0, abs(d - 0.93)) * 0.8;
	float halo = smoothstep(0.24, 0.0, abs(d - 0.68)) * 0.28;
	float light = blades * 0.75 + ring * 1.25 + bead + halo;
	ALBEDO = mix(tint, vec3(1.0), smoothstep(0.8, 1.5, light) * 0.7) * light;
	ALPHA = power;
}
