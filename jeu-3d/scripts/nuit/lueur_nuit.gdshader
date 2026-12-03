// Les petites lumières de la nuit (lot 7 de la feuille de route 2) : étoiles, halos des lanternes,
// flaques de lumière au sol, fenêtres allumées, lucioles. Tout est « ajouté » à l'image (blend_add),
// sans lumière du moteur ni ombre : quelques appels de dessin (un MultiMesh par sorte), même rendu en
// Compatibility et en Mobile.
// - `face_camera` : chaque quad se tourne vers la caméra (étoiles, halos, lucioles) ;
// - `voltige` (m) : chaque quad flotte doucement autour de sa place (lucioles) ;
// - `scintille` : l'éclat varie lentement (étoiles, lucioles) ;
// - `nuit` (0 jour, 1 nuit) règle l'intensité : rien de jour.
// Les fenêtres et le verre des lanternes, eux, sont des surfaces chaudes opaques (DecorNuit).
// La phase de chaque quad est dans INSTANCE_CUSTOM.x (MultiMesh.use_custom_data).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 couleur : source_color = vec4(1.0, 0.85, 0.55, 1.0);
uniform float intensite = 1.0;
uniform float nuit = 0.0;
uniform sampler2D forme : source_color, filter_linear_mipmap;
uniform bool face_camera = false;
uniform float voltige = 0.0;
uniform float scintille = 0.0;
// Vrai : chaque quad a sa couleur (MultiMesh.use_colors, dans COLOR).
uniform bool couleurs_instances = false;

varying float eclat;

void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	vec3 centre = MODEL_MATRIX[3].xyz;
	if (voltige > 0.0) {
		centre += vec3(sin(TIME * 0.45 + ph * 6.1) * voltige, sin(TIME * 0.9 + ph * 3.7) * voltige * 0.35,
				cos(TIME * 0.37 + ph * 4.3) * voltige);
	}
	if (face_camera) {
		float taille = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * taille, INV_VIEW_MATRIX[1] * taille,
				INV_VIEW_MATRIX[2] * taille, vec4(centre, 1.0));
	} else if (voltige > 0.0) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(MODEL_MATRIX[0], MODEL_MATRIX[1], MODEL_MATRIX[2], vec4(centre, 1.0));
	}
	eclat = 1.0 - scintille * (0.5 + 0.5 * sin(TIME * (1.1 + fract(ph * 7.3)) + ph * 40.0));
}

void fragment() {
	vec4 t = texture(forme, UV);
	vec3 c = couleurs_instances ? couleur.rgb * COLOR.rgb : couleur.rgb;
	ALBEDO = c * t.rgb * t.a * intensite * nuit * eclat;
}
