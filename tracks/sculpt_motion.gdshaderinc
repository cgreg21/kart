// Vie du décor : tous les mouvements sont calculés ici, sans rien demander au processeur.
// Les sommets sont en unités du modèle (le vingtième en général) : `unit` les ramène en mètres.
#include "res://tracks/waves.gdshaderinc"
uniform int motion = 0; // DecorSculpt.Motion
uniform float unit = 20.0;
uniform float reach = 0.0; // Rayon d'un cercle, demi-longueur d'une promenade, ampleur d'un balancement (m ou radians).
uniform float pace = 1.0; // Vitesse (m/s ou battements).
uniform float pivot = 0.0; // Hauteur du point d'attache (m).
uniform float alarm = 0.0; // Pigeons : 0 au sol, de 0 à 1 le temps d'un envol. Voir Flock.

vec2 turned(vec2 p, float angle) {
	return vec2(p.x * cos(angle) - p.y * sin(angle), p.x * sin(angle) + p.y * cos(angle));
}

float chance(vec3 at) {
	return fract(sin(dot(floor(at * 3.0), vec3(12.99, 37.72, 78.23))) * 43758.5);
}

// Tourne le modèle vers sa marche sur un cercle et l'y place. `n` : normale.
void on_circle(inout vec3 p, inout vec3 n, float radius, float angle) {
	p.xz = turned(p.xz, angle);
	n.xz = turned(n.xz, angle);
	p.xz += vec2(cos(angle), sin(angle)) * radius;
}

// `facing` : axe X du modèle dans le monde.
void moved(inout vec3 p, inout vec3 n, vec3 home, vec3 facing, float now) {
	float luck = chance(home);
	float phase = luck * TAU;
	if (motion == 1 || motion == 2) { // À flot ; 2 : sous voile, en grand cercle.
		// La coque suit la vague qui passe dessous, vue dans son propre repère.
		vec2 slope;
		vec2 push;
		float lift = swell_at(home.xz, now, slope, push);
		vec2 ahead = normalize(vec2(facing.z, -facing.x)); // Cap : son -Z dans le monde.
		float roll = sin(now * 0.9 + phase) * 0.03 + dot(slope, vec2(-ahead.y, ahead.x)) * 0.5;
		float pitch = dot(slope, ahead) * -0.45;
		if (motion == 2) {
			roll += 0.13;
		}
		p.xy = turned(p.xy, roll);
		n.xy = turned(n.xy, roll);
		p.yz = turned(p.yz, pitch);
		p.y += lift * 0.8;
		if (motion == 2) {
			on_circle(p, n, reach, phase - now * pace / reach);
		}
	} else if (motion == 3) { // Oiseaux qui planent en cercle et battent des ailes par moments.
		float wide = reach * (0.55 + 0.9 * luck);
		float beat = smoothstep(-0.2, 0.5, sin(now * 0.6 + phase * 3.0));
		float tip = abs(p.x);
		p.y += tip * (0.12 + sin(now * 9.0 + phase - tip * 1.6) * 0.75 * beat);
		p.xy = turned(p.xy, 0.35);
		p.y += sin(now * 0.45 + phase) * 1.8;
		on_circle(p, n, wide, phase - now * pace / wide);
	} else if (motion == 4) { // Public : une place tous les mètres et demi, chacun sa joie, et une vague qui passe.
		float seat = floor(p.x / 1.5 + 0.5);
		float own = fract(sin(seat * 17.3 + luck * 91.0) * 437.5);
		float along = home.x * 0.09 + home.z * 0.09 + seat * 0.13;
		float joy = smoothstep(0.1, 0.9, sin(now * (0.5 + own * 0.5) + own * 40.0)) + 1.3 * smoothstep(0.86, 1.0, sin(now * 0.8 - along));
		float hop = abs(sin(now * (5.0 + own * 2.0) + own * 9.0));
		float side = p.x - seat * 1.5;
		if (p.y > 0.85 && abs(side) > 0.25) {
			p.x += sin(now * 7.0 + own * 20.0) * 0.16 * joy * (p.y - 0.85);
		}
		p.x += sin(now * 1.7 + own * 30.0) * 0.05 * p.y;
		p.y += hop * 0.24 * joy;
	} else if (motion == 5) { // Pendu à `pivot`.
		float angle = sin(now * pace + phase) * reach;
		p.y -= pivot;
		p.yz = turned(p.yz, angle);
		n.yz = turned(n.yz, angle);
		p.xy = turned(p.xy, angle * 0.4 * cos(now * pace * 0.7));
		p.y += pivot;
	} else if (motion == 6) { // Pavillon tenu par un mât le long de Y.
		float free = max(p.x - 0.12, 0.0);
		float wave = now * 5.5 + phase - free * 4.2 + p.y * 0.5;
		p.z += sin(wave) * 0.17 * free;
		p.y += cos(wave * 0.7) * 0.05 * free;
		n = normalize(n + vec3(cos(wave) * 0.6 * min(free, 1.0), 0.0, 0.0) * sign(n.z));
	} else if (motion == 7) { // Linge : libre en bas, tenu par le fil.
		float free = max(2.5 - p.y, 0.0) * step(abs(p.x), 2.7);
		float gust = 0.5 + 0.5 * sin(now * 0.7 + home.x * 0.05);
		p.z += free * (0.12 + 0.34 * gust + 0.12 * sin(now * 4.0 + p.x * 3.0 + phase));
		p.y += free * 0.08 * gust;
	} else if (motion == 8 || motion == 9) { // Passants ; 9 : sur place.
		float walk = motion == 8 ? 1.0 : 0.0;
		float lap = fract(now * pace * (0.8 + 0.4 * luck) / (reach * 4.0) + luck) * 4.0;
		float step_ = now * pace * 4.6 * (0.8 + 0.4 * luck) + phase;
		float way = p.x > 0.0 ? 1.0 : -1.0;
		bool arm = abs(p.x) > (p.y < 0.68 ? 0.35 : 0.33 - 0.08 * clamp((p.y - 0.7) * 2.0, 0.0, 1.0)); // Le panier suit le bras ; le ventre, non.
		if (p.y < 1.27 && arm) {
			float swing = walk > 0.0 ? -sin(step_) * way * 0.4 : 0.12 * sin(now * 1.3 + phase + way) - (way < 0.0 ? max(sin(now * 0.5 + phase) - 0.3, 0.0) * 1.6 : 0.0);
			p.yz = turned(p.yz - vec2(1.24, 0.0), swing) + vec2(1.24, 0.0);
		} else if (p.y < 0.78) {
			float leg = sin(step_) * way * 0.5 * walk * smoothstep(0.0, 0.07, abs(p.x));
			p.yz = turned(p.yz - vec2(0.78, 0.0), leg) + vec2(0.78, 0.0);
		} else if (p.y > 1.31) {
			float look = sin(now * 0.6 + phase) * 0.5;
			p.xz = turned(p.xz, look);
		}
		p.y += abs(cos(step_)) * 0.035 * walk + sin(now * 1.8 + phase) * 0.008 * p.y;
		if (walk > 0.0) { // Aller, demi-tour, retour.
			float back = smoothstep(1.93, 2.07, lap) - smoothstep(3.93, 4.0, lap);
			float at = lap < 2.0 ? lap - 1.0 : 3.0 - lap;
			p.xz = turned(p.xz, back * PI);
			n.xz = turned(n.xz, back * PI);
			p.z -= at * reach;
			p.x += (luck - 0.5) * 1.2;
		}
	} else if (motion == 10) { // Dauphin : un bond toutes les `pace` secondes, chaque fois ailleurs.
		float turn = now / pace + home.x * 0.004 + home.z * 0.004;
		float leap = fract(turn) * pace / 1.7;
		float heading = floor(turn) * 2.4;
		float bend = p.z * 0.28;
		p.y -= p.z * bend * 0.5;
		if (leap < 1.0) {
			float tilt = (0.5 - leap) * 2.1; // Le nez d'abord vers le ciel.
			p.yz = turned(p.yz, tilt);
			n.yz = turned(n.yz, tilt);
			p.y += 4.0 * leap * (1.0 - leap) * 3.6 - 1.5;
			p.z -= (leap - 0.5) * 9.0;
		} else {
			p.y -= 6.0;
		}
		on_circle(p, n, reach, heading);
	} else if (motion == 11) { // Pigeons : ils picorent, puis s'envolent, font un tour et reviennent se poser.
		float late = clamp((alarm - luck * 0.12) / 0.88, 0.0, 1.0);
		float air = smoothstep(0.0, 0.04, late) * (1.0 - smoothstep(0.96, 1.0, late));
		float side = sign(p.x);
		float tip = max(abs(p.x) - 0.06, 0.0);
		if (tip > 0.0 && p.y > 0.12) {
			vec2 folded = vec2(side * (0.07 + tip * 0.08), p.z * 0.6 + tip * 0.75);
			p.xz = mix(folded, p.xz, air);
			p.y += tip * sin(now * 26.0 + phase) * 1.3 * air - tip * 0.12 * (1.0 - air);
		}
		float peck = smoothstep(0.55, 0.9, sin(now * (1.4 + luck) + phase * 5.0)) * (0.75 + 0.25 * sin(now * 14.0)) * (1.0 - air);
		p.yz = turned(p.yz - vec2(0.1, 0.0), -peck * 0.9) + vec2(0.1, 0.0);
		float hand = luck > 0.5 ? 1.0 : -1.0;
		float angle = late * TAU * hand;
		float wide = reach * (0.6 + 0.8 * fract(luck * 7.0));
		p.xz = turned(p.xz, angle);
		n.xz = turned(n.xz, angle);
		p.x += (1.0 - cos(angle)) * wide * hand;
		p.z -= sin(abs(angle)) * wide;
		p.y += pow(sin(late * PI), 0.6) * (4.0 + 5.0 * luck);
	} else if (motion == 12) { // Bête assise : souffle, et la queue qui bat.
		if (p.x > 0.17 && p.y < 0.3) {
			p.z += sin(now * 1.6 + phase) * (p.x - 0.17) * 0.8;
		}
		if (p.y > 0.34) {
			p.xz = turned(p.xz, sin(now * 0.5 + phase) * 0.45);
		}
		p.xz *= 1.0 + 0.012 * sin(now * 2.4 + phase);
	} else if (motion == 13) { // Algues : le courant les couche, la houle les fait aller et venir, une onde remonte la lame. Le pied tient.
		float up = clamp(p.y / pivot, 0.0, 1.0);
		float bend = up * up * (1.4 - 0.4 * up);
		float across = home.x * 0.16 + home.z * 0.11; // La houle passe : les voisines suivent avec un léger retard.
		float turn = 0.6 + 0.5 * sin(now * 0.13 + across * 0.3);
		vec2 current = vec2(cos(turn), sin(turn));
		float surge = 0.35 + 0.75 * sin(now * 0.95 * pace - across) + 0.25 * sin(now * 0.41 * pace + phase);
		vec2 push = current * surge * reach * bend;
		float ripple = p.y * 2.3 / max(pivot, 0.5) * 2.0 - now * 2.1 * pace + phase + p.x * 1.5;
		push += vec2(-current.y, current.x) * sin(ripple) * reach * 0.3 * up;
		push += current * cos(ripple * 0.8 + p.z * 2.0) * reach * 0.16 * up;
		vec2 axis = normalize(facing.xz); // Du monde au modèle, tourné au hasard.
		vec2 local = vec2(dot(push, axis), dot(push, vec2(-axis.y, axis.x)));
		p.xz += local;
		p.y -= dot(local, local) * 0.32 / max(p.y, 0.3); // Une lame garde sa longueur : couchée, elle baisse.
	} else if (motion == 14) { // Bénitier : la valve du haut bat lentement, puis claque.
		vec2 hinge = vec2(0.4, 0.55); // y, z.
		vec2 q = p.yz - hinge;
		if (q.x > -q.y * 0.32 - 0.02 && length(vec3(p.x, p.y - 0.5, p.z + 0.02)) > 0.18) {
			float beat = fract(now * 0.11 * pace + luck);
			float open = smoothstep(0.0, 0.5, beat) * (1.0 - smoothstep(0.93, 0.97, beat));
			float angle = -(1.0 - open) * reach;
			q = turned(q, angle);
			n.yz = turned(n.yz, angle);
			p.yz = q + hinge;
		}
	} else if (motion == 15) { // Crabe : de petites courses de côté, des arrêts, et les pinces levées.
		float trip = now * 0.22 * pace + luck;
		float along = fract(trip) * 2.0;
		float there = along < 1.0 ? smoothstep(0.1, 0.45, along) : 1.0 - smoothstep(0.1, 0.45, along - 1.0);
		float hurry = step(0.1, fract(along)) * step(fract(along), 0.45);
		if (abs(p.x) > 0.26 && p.z > -0.2) {
			p.y += max(sin(now * 26.0 + p.z * 22.0 + sign(p.x) * 1.6), 0.0) * 0.1 * hurry * smoothstep(0.26, 0.45, abs(p.x));
		}
		if (p.z < -0.28) {
			p.y += (0.5 + 0.5 * sin(now * 2.3 + phase + sign(p.x) * 1.3)) * 0.14 * (1.0 - hurry) * smoothstep(0.28, 0.45, -p.z);
		}
		p.x += (there - 0.5) * reach;
	} else if (motion == 16) { // Banc : chaque poisson frétille, le banc se serre, s'étire et tourne en rond.
		float swim = phase - now * pace / reach;
		p.x += sin(now * 9.0 + p.z * 8.0 + p.y * 3.0) * 0.045;
		p.xy *= 1.0 + 0.16 * sin(now * 0.7 + phase + p.z);
		p.x -= p.z * p.z / reach * 0.5; // Le banc épouse son cercle.
		p.y += sin(now * 0.5 + phase * 3.0 + p.z * 0.4) * 0.5;
		on_circle(p, n, reach, swim);
	} else if (motion == 18) { // Dromadaire : l'amble, les deux pattes d'un côté ensemble, l'encolure qui avance et recule. `reach` nul : à l'arrêt.
		float walk = reach > 0.0 ? 1.0 : 0.0;
		float lap = fract(now * pace * (0.85 + 0.3 * luck) / max(reach * 4.0, 1.0) + luck) * 4.0;
		float step_ = now * pace * 2.3 + phase;
		float leg = smoothstep(1.5, 0.9, p.y) * smoothstep(0.08, 0.2, abs(p.x));
		p.z += sin(step_ + (p.x > 0.0 ? 0.0 : PI) + (p.z > 0.0 ? 0.5 : 0.0)) * 0.42 * walk * leg * (1.5 - p.y) / 1.5;
		float neck = smoothstep(-1.0, -1.9, p.z) * smoothstep(1.7, 2.4, p.y);
		p.z += sin(step_ * 2.0) * 0.09 * neck * walk;
		p.y += neck * (0.05 * sin(step_ * 2.0 + 1.0) * walk + (1.0 - walk) * 0.12 * sin(now * 0.4 + phase));
		p.x += neck * 0.25 * sin(now * 0.35 + phase) * (1.0 - 0.6 * walk);
		p.y += (abs(sin(step_)) * 0.05 * walk + sin(now * 1.3 + phase) * 0.012) * (1.0 - leg);
		if (walk > 0.0) { // Aller, demi-tour, retour.
			float back = smoothstep(1.9, 2.1, lap) - smoothstep(3.9, 4.0, lap);
			float at = lap < 2.0 ? lap - 1.0 : 3.0 - lap;
			p.xz = turned(p.xz, back * PI);
			n.xz = turned(n.xz, back * PI);
			p.z -= at * reach;
		}
	} else if (motion == 17) { // Tortue : elle plane sur ses palettes et donne un long coup de temps en temps.
		float stroke = sin(now * 1.5 + phase) * 0.8 + sin(now * 3.0 + phase) * 0.2;
		float tip = max(abs(p.x) - 0.42, 0.0);
		p.y += tip * (stroke * 0.55 + 0.1) * step(p.z, 0.3);
		p.z += tip * tip * (0.5 + 0.5 * cos(now * 1.5 + phase)) * 0.35 * step(p.z, 0.3);
		p.xy = turned(p.xy, 0.22); // Penchée vers le centre.
		n.xy = turned(n.xy, 0.22);
		p.y += sin(now * 0.4 + phase) * 0.6;
		on_circle(p, n, reach, phase - now * pace / reach);
	}
}
