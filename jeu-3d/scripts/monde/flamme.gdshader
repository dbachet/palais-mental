// Les flammes du feu de camp (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu de
// camp ») : trois quads croisés (FeuDeCamp), sans texture. Chaque quad dessine une flamme en goutte qui
// ondule doucement (deux sinus lents qui montent), jaune pâle au cœur, orange puis rose corail au bout.
// Couleurs douces et mouvement lent : un feu chaleureux, jamais inquiétant. `force` (0 : éteint, 1 :
// bien pris) règle sa hauteur ; UV.y va de 0 (en bas) à 1 (en haut). Même rendu en Compatibility et en
// Mobile (aucune lumière du moteur, rien de l'écran lu).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float force = 1.0;
uniform vec4 coeur : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform vec4 milieu : source_color = vec4(1.0, 0.74, 0.32, 1.0);
uniform vec4 bout : source_color = vec4(1.0, 0.48, 0.42, 1.0);

varying float phase;

void vertex() {
	// Chaque quad a sa propre phase (sa direction dans le plan), pour qu'ils ne dansent pas ensemble.
	phase = atan(NORMAL.z, NORMAL.x) * 2.3;
}

void fragment() {
	float h = UV.y;
	float t = TIME * 2.2 + phase;
	float x = (UV.x - 0.5) * 2.0;
	// Ondulation qui monte, plus forte en haut.
	x += (sin(h * 5.5 - t * 1.6) * 0.13 + sin(h * 10.0 - t * 2.7) * 0.05) * h;
	float hauteur = force * (0.84 + 0.08 * sin(t * 1.3) + 0.05 * sin(t * 3.1 + 1.7));
	float hn = h / max(hauteur, 0.01);
	float largeur = 0.78 * pow(max(1.0 - hn, 0.0), 0.6) * smoothstep(-0.05, 0.14, hn);
	float d = abs(x) / max(largeur, 0.001);
	float a = (1.0 - smoothstep(0.5, 1.0, d)) * (1.0 - step(1.0, hn));
	float centre = 1.0 - smoothstep(0.0, 0.75, d * 0.8 + hn * 0.75);
	vec3 c = mix(bout.rgb, milieu.rgb, smoothstep(0.15, 0.65, 1.0 - hn));
	c = mix(c, coeur.rgb, centre);
	ALBEDO = c;
	ALPHA = a * 0.95 * smoothstep(0.0, 0.1, force);
}
