// Maisons du Fantasy Town Kit teintées en pastel, en gardant la colormap du pack.
// La colormap est une palette : 8 colonnes × 4 rangées de cases de 64 × 128 px.
// On repère la case par les UV (exact, même après compression de la texture) et on
// remplace la couleur de quelques cases par la couleur de la maison, en gardant le
// dégradé de la case (rapport de luminosité avec la couleur de référence).
shader_type spatial;
render_mode cull_back;

uniform sampler2D colormap : source_color, filter_linear_mipmap;
uniform vec3 couleur_murs : source_color = vec3(1.0);
uniform vec3 couleur_toit : source_color = vec3(1.0, 0.6, 0.7);
uniform vec3 couleur_bois : source_color = vec3(1.0, 0.95, 0.88);
uniform vec3 couleur_porte : source_color = vec3(0.75, 0.5, 0.4);
// Liste Ninja (étape 5) : 1 = la maison est dorée (teinte or qui garde le relief, reflets doux).
uniform float doree = 0.0;
const vec3 OR = vec3(1.0, 0.78, 0.3);
// Cases repérées sur les pièces utilisées (wall, wall-door, wall-window-shutters, toits) :
// (1, 2) murs de pierre ; (0, 3) et (1, 3) pentes des toits ; (4, 3) poutres, cadres et pignons ;
// (5, 3) battant de la porte.

// Couleurs de référence des cases (sRGB du pack, converties en linéaire).
const vec3 REF_MURS = vec3(160.0, 168.0, 201.0) / 255.0;
const vec3 REF_TOIT_ROUGE = vec3(195.0, 73.0, 92.0) / 255.0;
const vec3 REF_TOIT_VERT = vec3(81.0, 178.0, 150.0) / 255.0;
const vec3 REF_BOIS = vec3(197.0, 130.0, 98.0) / 255.0;
const vec3 REF_PORTE = vec3(154.0, 89.0, 66.0) / 255.0;

vec3 lineaire(vec3 c) {
	return pow(c, vec3(2.2));
}

float luminosite(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

vec3 teinter(vec3 texel, vec3 reference, vec3 couleur) {
	float rapport = luminosite(texel) / max(luminosite(lineaire(reference)), 0.001);
	return couleur * clamp(rapport, 0.55, 1.15);
}

void fragment() {
	vec3 texel = texture(colormap, UV).rgb;
	vec2 cas = floor(UV * vec2(8.0, 4.0));
	vec3 couleur = texel;
	if (cas == vec2(1.0, 2.0)) {
		// Un peu plus sombre : les murs clairs, en plein soleil, perdraient leur couleur.
		couleur = teinter(texel, REF_MURS, couleur_murs) * 0.86;
	} else if (cas == vec2(0.0, 3.0)) {
		couleur = teinter(texel, REF_TOIT_ROUGE, couleur_toit);
	} else if (cas == vec2(1.0, 3.0)) {
		couleur = teinter(texel, REF_TOIT_VERT, couleur_toit);
	} else if (cas == vec2(4.0, 3.0)) {
		couleur = teinter(texel, REF_BOIS, couleur_bois);
	} else if (cas == vec2(5.0, 3.0)) {
		couleur = teinter(texel, REF_PORTE, couleur_porte);
	}
	vec3 or_teinte = OR * clamp(luminosite(couleur) * 1.6 + 0.3, 0.45, 1.15);
	ALBEDO = mix(couleur, or_teinte, doree);
	// Peu métallique : un métal plein paraît brun sans reflets (rendu Mobile sans sonde) ; une
	// légère émission garde l'or lumineux, même à l'ombre.
	METALLIC = 0.2 * doree;
	ROUGHNESS = mix(0.85, 0.45, doree);
	EMISSION = or_teinte * 0.12 * doree;
}
