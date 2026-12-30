shader_type spatial;
// Câble enroulé sur le tambour du treuil : spires côte à côte, brins torsadés qui défilent avec la rotation.

uniform float turn = 0.0;

void fragment() {
	float coils = UV.y * 2.0 * 11.0; // Le flanc d'un CylinderMesh occupe la moitié haute des UV.
	float round_ = abs(sin(coils * PI));
	float strand = 0.5 + 0.5 * sin((UV.x * 26.0 + coils * 2.0) * TAU * 0.5 + turn * 26.0);
	ALBEDO = vec3(0.46, 0.48, 0.52) * (0.25 + 0.75 * sqrt(round_)) * (0.7 + 0.45 * strand);
	ROUGHNESS = 0.45;
	METALLIC = 0.3;
}
