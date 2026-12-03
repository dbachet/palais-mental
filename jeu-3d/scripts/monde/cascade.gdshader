// La petite cascade de la montagne (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu
// de camp ») : un ruban posé sur la butte, du haut (UV.y = 0) jusqu'à l'étang (UV.y = 1). Des traînées
// claires descendent doucement ; les bords s'effacent. Sans texture, sans lumière du moteur (même rendu en
// Compatibility et en Mobile) ; `lumiere` l'assombrit la nuit (Montagne, avec le cycle du jour).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 eau : source_color = vec4(0.66, 0.88, 1.0, 1.0);
uniform vec4 ecume : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float lumiere = 1.0;

void fragment() {
	float y = UV.y * 7.0 - TIME * 1.4;
	float raies = 0.5 + 0.5 * sin(y * 6.2831 + sin(UV.x * 11.0 + UV.y * 3.0) * 1.6);
	raies *= 0.5 + 0.5 * sin(UV.x * 17.0 - y * 2.0);
	float bords = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	// Plus d'écume en bas, là où l'eau tombe dans l'étang.
	float bas = smoothstep(0.75, 1.0, UV.y);
	vec3 c = mix(eau.rgb, ecume.rgb, clamp(raies * 0.7 + bas * 0.5, 0.0, 1.0));
	ALBEDO = c * lumiere;
	ALPHA = (0.6 + 0.3 * raies) * bords * (1.0 - smoothstep(0.96, 1.0, UV.y) * 0.6);
}
