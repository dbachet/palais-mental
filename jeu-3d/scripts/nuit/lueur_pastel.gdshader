// Matière des petits monstres de la nuit et des compagnons (lot 7 de la feuille de route 2) :
// les couleurs des sommets, comme le StandardMaterial3D des compagnons (rugosité 0,7, lisière claire),
// plus une lueur pastel douce : la couleur elle-même brille (`lueur`), un peu plus sur les bords
// (comme un halo). Les yeux noirs restent noirs (la lueur suit la couleur). De jour, lueur = 0 : même
// rendu qu'avant. Aucune lumière ajoutée : seulement une émission, bon marché sur l'iPad.
shader_type spatial;
render_mode cull_back;

uniform float lueur = 0.0;
uniform float lisiere = 0.35;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.7;
	RIM = lisiere;
	RIM_TINT = 0.6;
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = COLOR.rgb * lueur * (0.55 + 0.9 * bord);
}
