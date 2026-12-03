shader_type spatial;
// Le tissu des vêtements cousus par code (Couture, lot 3) : une couleur de la palette, un motif
// (rayures, pois, étoiles, cœurs) d'une deuxième couleur, dessiné ici (aucune texture).
// UV : coordonnées en mètres du personnage fini (Couture.coordonnees) ; `densite` motifs par mètre.
// Couleur de sommet : alpha 1 = tissu × rgb (nuance des bords côtelés) ; alpha 0 = rgb fixe
// (semelles, boutons) ; entre les deux, mélange (bords plus clairs).
// Deux faces : on voit l'intérieur d'une jupe ou d'une manche par en dessous.
render_mode cull_disabled;

uniform vec4 couleur : source_color = vec4(1.0, 0.74, 0.84, 1.0);
uniform vec4 couleur_motif : source_color = vec4(0.93, 0.93, 0.97, 1.0);
// 0 : uni, 1 : rayures, 2 : pois, 3 : étoiles, 4 : cœurs (Couture.MOTIFS).
uniform int motif = 0;
uniform float densite = 26.0;
uniform float rugosite = 0.85;

float sd_etoile(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float carre(vec2 v) {
	return dot(v, v);
}

float sd_coeur(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return sqrt(carre(p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
	}
	return sqrt(min(carre(p - vec2(0.0, 1.0)), carre(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}

void fragment() {
	vec3 tissu = couleur.rgb;
	if (motif > 0) {
		vec2 q = UV * densite;
		float d;
		float aa;
		if (motif == 1) {
			// Rayures horizontales (le long du corps : anneaux autour des bras et des jambes).
			d = abs(fract(q.y) - 0.5) - 0.22;
			aa = fwidth(q.y);
		} else {
			// Une rangée sur deux décalée d'une demi-case.
			float rangee = floor(q.y);
			q.x += 0.5 * mod(rangee, 2.0);
			vec2 c = fract(q) - 0.5;
			c.y = -c.y;  // UV.y descend : le haut du motif vers le haut du vêtement
			aa = fwidth(q.x) + fwidth(q.y);
			if (motif == 2) {
				d = length(c) - 0.2;
			} else if (motif == 3) {
				d = sd_etoile(c, 0.3, 0.45);
			} else {
				d = sd_coeur((c + vec2(0.0, 0.27)) * 2.3) / 2.3;
			}
		}
		float m = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, d);
		tissu = mix(tissu, couleur_motif.rgb, m);
	}
	vec3 nuance = COLOR.a > 0.999 ? COLOR.rgb : vec3(1.0);
	ALBEDO = mix(COLOR.rgb, tissu * nuance, COLOR.a);
	ROUGHNESS = rugosite;
}
