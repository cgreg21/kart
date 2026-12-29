shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// Paroi de verre d'un tunnel : reflets au ras du regard et joints tous les quatre mètres. UV.x : tour ; UV.y : mètres.

uniform vec3 color : source_color = vec3(0.35, 0.75, 1.0);

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float streak = smoothstep(0.42, 0.5, abs(fract(UV.x * 3.0 + UV.y * 0.012) - 0.5));
	ALBEDO = color * (0.02 + 0.16 * rim + 0.05 * streak);
	FOG = vec4(0.0);
}
