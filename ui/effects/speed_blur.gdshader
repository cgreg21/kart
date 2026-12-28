shader_type canvas_item;
// Flou de mouvement de la caméra : filé radial avec la vitesse, horizontal dans les virages.
// Le centre bas, où se trouve le kart suivi, reste net.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform float turn = 0.0;
// Point de fuite, en part de l'écran.
uniform vec2 focus = vec2(0.5, 0.42);

const int TAPS = 7;

void fragment() {
	vec2 away = SCREEN_UV - focus;
	vec2 kart = (SCREEN_UV - vec2(0.5, 0.68)) * vec2(1.7, 1.35);
	float edge = smoothstep(0.16, 0.62, length(away)) * smoothstep(0.24, 0.5, length(kart));
	vec3 total = textureLod(screen, SCREEN_UV, 0.0).rgb;
	if (edge > 0.02) { // Un tiers de l'image reste net : inutile d'y lire sept fois l'écran.
		vec2 smear = (away * strength + vec2(turn, 0.0)) * edge;
		// Décalage pseudo-aléatoire : remplace les fantômes répétés par un grain fin.
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		for (int i = 1; i < TAPS; i++) {
			float t = (float(i) + jitter) / float(TAPS) - 0.5;
			total += textureLod(screen, SCREEN_UV - smear * t, 0.0).rgb;
		}
		total /= float(TAPS);
	}
	COLOR = vec4(total, 1.0);
}
