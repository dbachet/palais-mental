// Scintillement doux des objets à trouver (étape 4), pour un MultiMesh de petits carrés :
// chaque instance est une étoile (star_06.png du Kenney Particle Pack) tournée vers la caméra,
// qui grandit et pâlit lentement, chacune à son rythme.
// Données par instance (INSTANCE_CUSTOM) : x = phase (0 à 1), y = taille (0 : éteinte), z = vitesse.
// Tout le scintillement de la pièce tient en un seul appel de dessin.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D etoile : source_color, filter_linear_mipmap;
uniform vec4 teinte : source_color = vec4(1.0, 0.9, 0.55, 1.0);
uniform float force = 1.4;

varying float eclat;

void vertex() {
	float t = TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x * 6.2832;
	// Une onde douce, plus longtemps petite que grande : un éclat de temps en temps.
	float onde = 0.5 + 0.5 * sin(t);
	eclat = onde * onde;
	float taille = INSTANCE_CUSTOM.y * (0.55 + 0.45 * eclat);
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Petite rotation de l'étoile pour qu'elle vive.
	float a = t * 0.25;
	vec2 coin = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	VERTEX = centre + vec3(coin * taille, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(etoile, UV);
	float a = c.a * c.r * (0.45 + 0.55 * eclat) * force;
	ALBEDO = teinte.rgb * a;
	ALPHA = 1.0;
}
