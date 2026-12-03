shader_type spatial;
// L'eau douce de la mare (et plus tard de la piscine), lot 5 de la feuille de route 2 (ZoneEau).
// Bon marché pour le rendu Mobile de l'iPad : ni lecture de l'écran, ni de la profondeur, ni texture.
// - transparence et teinte : plus claire au bord, plus bleue où c'est profond (UV.y : profondeur relative) ;
// - petites vagues lentes (sommets), et des rides fines dans la normale (pixels) ;
// - un liseré d'écume au bord (UV.x : distance au bord en mètres) qui ondule doucement ;
// - quelques reflets qui scintillent, très doux, et un éclat doux du côté du soleil.
// Sans éclairage du moteur (unshaded) : une lumière douce faite ici, la même en Compatibility et en
// Mobile, sans reflets durs du ciel qui faisaient des taches.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 couleur_bord : source_color = vec4(0.62, 0.9, 0.97, 1.0);
uniform vec4 couleur_fond : source_color = vec4(0.36, 0.7, 0.92, 1.0);
uniform vec4 couleur_ecume : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Opacité au bord et au plus profond.
uniform float opacite_bord = 0.35;
uniform float opacite_fond = 0.66;
// Hauteur des vagues (m) et largeur de l'écume (m).
uniform float amplitude = 0.012;
uniform float ecume = 0.14;
// Direction vers le soleil (monde) et couleur du ciel reflété à l'horizon.
uniform vec3 soleil = vec3(0.45, 0.75, 0.48);
uniform vec4 couleur_ciel : source_color = vec4(0.86, 0.94, 1.0, 1.0);

varying vec3 monde;

float vague(vec2 p, float t) {
	return sin(p.x * 2.1 + t * 1.3) * 0.5 + sin(p.y * 1.7 - t * 1.1) * 0.5 + sin((p.x + p.y) * 3.3 + t * 2.0) * 0.25;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Pas de vague tout au bord : l'eau reste posée contre la rive.
	float calme = clamp(UV.x / 0.5, 0.0, 1.0);
	VERTEX.y += vague(w.xz, TIME) * amplitude * calme;
	float e = 0.05;
	float dx = (vague(w.xz + vec2(e, 0.0), TIME) - vague(w.xz - vec2(e, 0.0), TIME)) / (2.0 * e);
	float dz = (vague(w.xz + vec2(0.0, e), TIME) - vague(w.xz - vec2(0.0, e), TIME)) / (2.0 * e);
	NORMAL = normalize(vec3(-dx * amplitude * calme * 0.5, 1.0, -dz * amplitude * calme * 0.5));
	monde = w;
}

void fragment() {
	float t = TIME;
	// Rides fines : une petite pente qui bouge, ajoutée à la pente des vagues (repère du monde).
	vec2 p = monde.xz * 4.0;
	vec2 ride = vec2(sin(p.x + t * 1.7) + sin(p.y * 1.3 - t * 1.2), cos(p.y + t * 1.5) + cos(p.x * 1.2 + t * 0.9));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(ride.x, 0.0, ride.y) * 0.04);
	float profond = UV.y;
	vec3 couleur = mix(couleur_bord.rgb, couleur_fond.rgb, smoothstep(0.0, 1.0, profond));
	// Lumière douce : un peu plus clair face au soleil, et un éclat très doux autour de son reflet.
	vec3 vers_oeil = normalize(CAMERA_POSITION_WORLD - monde);
	float lumiere = 0.86 + 0.14 * clamp(dot(n, soleil), 0.0, 1.0);
	float eclat = pow(clamp(dot(reflect(-soleil, n), vers_oeil), 0.0, 1.0), 24.0) * 0.35;
	// Écume : au bord, plus un petit liseré qui va et vient.
	float d = UV.x;
	float bord = 1.0 - smoothstep(0.0, ecume, d);
	float va_vient = ecume * (1.6 + 0.6 * sin(t * 0.9 + monde.x * 1.3 + monde.z * 0.7));
	float lisere = smoothstep(0.035, 0.0, abs(d - va_vient)) * 0.55;
	float blanc = clamp(bord + lisere, 0.0, 1.0);
	// Reflets : quelques points qui scintillent lentement.
	vec2 g = monde.xz * 7.0;
	float s = sin(g.x * 1.7 + t * 0.6) * sin(g.y * 2.1 - t * 0.8) * sin((g.x - g.y) * 1.3 + t * 0.5);
	float paillette = smoothstep(0.9, 0.98, s) * (1.0 - blanc);
	// Plus opaque vu de côté (comme une vraie surface), plus transparente vue d'en haut.
	float rasant = pow(1.0 - clamp(dot(n, vers_oeil), 0.0, 1.0), 3.0);
	vec3 c = mix(couleur * lumiere, couleur_ecume.rgb, blanc);
	ALBEDO = c + vec3(eclat + paillette * 0.5) + couleur_ciel.rgb * rasant * 0.25;
	ALPHA = clamp(mix(opacite_bord, opacite_fond, profond) + rasant * 0.2 + blanc * 0.6 + eclat, 0.0, 0.95);
}
