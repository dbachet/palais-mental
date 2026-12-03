shader_type spatial;
// Ronds dans l'eau autour de la joueuse (lot 5, EffetsEau) : trois cercles qui s'élargissent et
// s'effacent, sur un carré posé à plat à la surface. `intensite` (0 à 1) : au sec 0, elle patauge,
// elle nage, elle avance. Sans lumière, sans texture.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float intensite = 0.0;
uniform vec4 couleur : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float phase = fract(TIME * 0.55 + float(i) / 3.0);
		float rayon = 0.22 + phase * 0.72;
		float epaisseur = 0.03 + phase * 0.03;
		a += (1.0 - phase) * smoothstep(epaisseur, 0.0, abs(r - rayon));
	}
	ALBEDO = couleur.rgb;
	ALPHA = clamp(a * intensite * 0.75, 0.0, 1.0) * smoothstep(1.0, 0.85, r);
}
