// Les « z » qui montent au-dessus des animaux endormis (lot 7 de la feuille de route 2) : un quad
// tourné vers la caméra par animal et par « z », qui monte doucement, grandit, puis s'efface ; la
// phase est dans INSTANCE_CUSTOM.x. Un seul MultiMesh pour tout le village (un appel de dessin).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 couleur : source_color = vec4(0.97, 0.95, 1.0, 1.0);
uniform sampler2D forme : source_color, filter_linear_mipmap;
uniform float duree = 2.6;

varying float alpha;

void vertex() {
	float u = fract(TIME / duree + INSTANCE_CUSTOM.x);
	float taille = length(MODEL_MATRIX[0].xyz) * (0.55 + 0.6 * u);
	vec3 centre = MODEL_MATRIX[3].xyz + vec3(sin(u * 5.0 + INSTANCE_CUSTOM.x * 9.0) * 0.06 + u * 0.12, u * 0.42, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * taille, INV_VIEW_MATRIX[1] * taille,
			INV_VIEW_MATRIX[2] * taille, vec4(centre, 1.0));
	alpha = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.65, 1.0, u));
}

void fragment() {
	vec4 t = texture(forme, UV);
	ALBEDO = couleur.rgb * t.rgb;
	ALPHA = t.a * alpha * couleur.a;
}
