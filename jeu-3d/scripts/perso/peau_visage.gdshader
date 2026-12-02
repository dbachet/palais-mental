// Peau et visage kawaii de la tête (étape 6, voir scripts/perso/visage_kawaii.gd).
// UV  : la texture de peau claire du pack (T_Peau_Claire.png, outils/visages.py), teintée.
// UV2 : le « repère du visage » (vue de face) ; hors de [0, 1], rien n'est dessiné.
// Couches, dans l'ordre : peau, blush, fard, sourcils, yeux et bouche, rouge à lèvres, paillettes.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D texture_peau : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 teinte_peau : source_color = vec4(1.0, 0.87, 0.78, 1.0);
// Peau unie (sans les yeux, lèvres et sourcils peints du pack) dans l'ellipse du visage.
uniform vec4 peau_unie : source_color = vec4(0.975, 0.95, 0.93, 1.0);
// Hors du visage aussi, la peau tend vers la peau unie (correctif du retour iPad) : les ombres
// peintes du visage d'origine (mâchoire, pommettes) ne tombent plus sur la tête kawaii et, vues
// de profil, dessinaient une arête de la mâchoire jusque sous l'oreille.
uniform float peau_unie_hors_visage : hint_range(0.0, 1.0) = 0.8;
uniform sampler2D visage_couleur : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D visage_masques : filter_linear_mipmap, repeat_disable;
uniform sampler2D visage_sourcils : filter_linear_mipmap, repeat_disable;
uniform vec4 couleur_sourcils : source_color = vec4(0.45, 0.28, 0.2, 1.0);
uniform vec4 couleur_blush : source_color = vec4(1.0, 0.52, 0.6, 1.0);
uniform float force_blush : hint_range(0.0, 1.0) = 0.35;
uniform vec4 couleur_fard : source_color = vec4(0.8, 0.65, 0.95, 1.0);
uniform float force_fard : hint_range(0.0, 1.0) = 0.0;
uniform vec4 couleur_levres : source_color = vec4(0.95, 0.4, 0.5, 1.0);
uniform float force_levres : hint_range(0.0, 1.0) = 0.0;
uniform float force_paillettes : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 f = UV2;
	float dedans = step(0.0, f.x) * step(f.x, 1.0) * step(0.0, f.y) * step(f.y, 1.0);
	vec3 peau = texture(texture_peau, UV).rgb;
	vec2 e = (f - vec2(0.5, 0.5)) / vec2(0.36, 0.44);
	float zone = dedans * (1.0 - smoothstep(0.8, 1.0, length(e)));
	peau = mix(peau, peau_unie.rgb, max(zone, peau_unie_hors_visage));
	vec3 c = peau * teinte_peau.rgb;
	float rugosite = 0.78;
	vec3 lueur = vec3(0.0);
	if (dedans > 0.5) {
		vec4 m = texture(visage_masques, f);
		c = mix(c, couleur_blush.rgb * mix(vec3(1.0), teinte_peau.rgb, 0.25), m.r * force_blush);
		c = mix(c, couleur_fard.rgb, m.g * force_fard);
		float sourcil = texture(visage_sourcils, f).r;
		c = mix(c, couleur_sourcils.rgb * 0.8, sourcil * 0.92);
		vec4 dessin = texture(visage_couleur, f);
		c = mix(c, dessin.rgb, dessin.a);
		c = mix(c, couleur_levres.rgb, m.b * force_levres * 0.75);
		c = mix(c, vec3(1.0, 0.97, 0.82), m.a * force_paillettes);
		// Yeux brillants : moins rugueux, reflets blancs un peu lumineux.
		rugosite = mix(rugosite, 0.25, dessin.a);
		float blanc = smoothstep(0.92, 0.99, min(dessin.r, min(dessin.g, dessin.b))) * dessin.a;
		lueur = vec3(1.0) * blanc * 0.35 + vec3(1.0, 0.95, 0.75) * m.a * force_paillettes * 0.5;
	}
	ALBEDO = c;
	ROUGHNESS = rugosite;
	SPECULAR = 0.35;
	EMISSION = lueur;
}
