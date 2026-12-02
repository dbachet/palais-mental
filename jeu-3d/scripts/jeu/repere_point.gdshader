// Repère doux d'une cible à toucher (étape 5) : un point lumineux rond, tourné vers la caméra,
// qui respire lentement. Il se dessine SANS test de profondeur et garde la même taille à l'écran :
// on le voit à travers les meubles et la joueuse, pour savoir où toucher (retour de Damien sur
// l'iPad : des objets cachés par une table ou posés en hauteur étaient difficiles à trouver).
// Une instance par cible dans un seul MultiMesh ; la couleur de l'instance (use_colors) dit son
// état (crème rosé à faire, orange « à revoir », doré en Découvrir, alpha 0 : fait).
// Dessiné de façon procédurale (aucune texture).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;

// Taille à l'écran : fraction de la distance à la caméra (0,065 = environ 44 px de haut à 1180 × 820).
uniform float taille_ecran = 0.065;

varying vec4 couleur;
varying float souffle;

void vertex() {
	couleur = COLOR;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Rendu Mobile (iPad) : la couleur de l'instance est donnée en sRVB ; sans cette conversion,
	// l'orange « à revoir » y paraît pêche pâle (il reste vif en Compatibility, rendu des captures).
	couleur.rgb = mix(pow((couleur.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), couleur.rgb * (1.0 / 12.92), lessThan(couleur.rgb, vec3(0.04045)));
#endif
	float phase = float(INSTANCE_ID) * 1.7;
	souffle = 0.5 + 0.5 * sin(TIME * 1.6 + phase);
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float taille = taille_ecran * max(-centre.z, 0.3);
	VERTEX = centre + vec3(VERTEX.xy * taille * (0.9 + 0.15 * souffle), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	// Un cœur plein de la couleur de l'état, un liseré prune fin (lisible sur les murs roses comme
	// sur le parquet) et un halo blanc qui s'efface.
	float coeur = 1.0 - smoothstep(0.36, 0.42, d);
	float lisere = 1.0 - smoothstep(0.0, 0.05, abs(d - 0.46));
	float halo = (1.0 - smoothstep(0.45, 1.0, d)) * (0.3 + 0.25 * souffle);
	float a = max(max(coeur, lisere * 0.85), halo) * couleur.a;
	vec3 teinte = mix(vec3(1.0), couleur.rgb, step(d, 0.5));
	ALBEDO = mix(teinte, vec3(0.45, 0.24, 0.42), lisere * (1.0 - coeur));
	ALPHA = a;
}
