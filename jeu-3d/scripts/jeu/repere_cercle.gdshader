// Cercle doux posé sur la cachette en mode « Se rappeler » (étape 5) : un anneau à plat qui
// pulse lentement, de la couleur de l'instance (MultiMesh.use_colors), comme repere_point.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

varying vec4 couleur;
varying float souffle;

void vertex() {
	couleur = COLOR;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Rendu Mobile (iPad) : la couleur de l'instance est donnée en sRVB ; sans cette conversion,
	// l'orange « à revoir » y paraît pêche pâle (il reste vif en Compatibility, rendu des captures).
	couleur.rgb = mix(pow((couleur.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), couleur.rgb * (1.0 / 12.92), lessThan(couleur.rgb, vec3(0.04045)));
#endif
	souffle = 0.5 + 0.5 * sin(TIME * 1.6 + float(INSTANCE_ID) * 1.7);
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float r = 0.78 + 0.08 * souffle;
	float anneau = 1.0 - smoothstep(0.0, 0.14, abs(d - r));
	float fond = (1.0 - smoothstep(0.0, r, d)) * 0.18;
	ALBEDO = couleur.rgb;
	ALPHA = max(anneau * 0.85, fond) * couleur.a;
}
