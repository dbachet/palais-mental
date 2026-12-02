class_name VisageKawaii
extends RefCounted
## Le visage kawaii de la fille (étape 6).
##
## Le visage du corps Quaternius est réaliste (nez, lèvres, yeux en amande, sourcils sévères).
## On le rend mignon sans nouveau modèle 3D, en deux temps :
##
## 1. Préparation (une fois, outils/preparer_personnage.gd -> genere/tete.res) :
##    - le devant du visage est « lissé » : dans une ellipse qui couvre yeux, nez et bouche,
##      chaque sommet est ramené sur une surface douce (un dôme du second degré ajusté sur le
##      pourtour du visage), avec un fondu vers le bord ; les sommets creux (intérieur de la
##      bouche, des narines, des paupières) passent juste derrière. Les normales suivent le dôme :
##      plus d'ombre de nez ni de lèvres ;
##    - les globes des yeux sont aplatis sur ce dôme et fusionnés dans la tête (une seule surface,
##      donc un seul appel de dessin) ; les sourcils et cils d'origine ne sont plus affichés ;
##    - chaque sommet reçoit une 2e coordonnée de texture (UV2) : sa position vue de face, dans la
##      fenêtre FENETRE (le « repère du visage »). Les sommets qui ne regardent pas vers l'avant
##      sont rejetés loin hors de [0, 1] : le visage ne se dessine pas à l'arrière de la tête.
## 2. Affichage (shader peau_visage.gdshader) : peau claire teintée, puis, par UV2, les couches
##    dessinées par outils/visages.py : maquillage (blush, fard, rouge à lèvres, paillettes),
##    sourcils de la couleur des cheveux, grands yeux et petite bouche.
## Avantages : aucun Decal (le rendu Compatibility des captures ne les dessine pas), aucun
## appel de dessin en plus, rien ne flotte devant le visage quand la tête tourne.

## Fenêtre du visage dans le repère du modèle adulte au repos (m) : x de -0,09 à 0,09 (u de 0 à 1),
## y de 1,72 (v = 0) à 1,54 (v = 1). Les textures de outils/visages.py sont dessinées dedans.
const FENETRE := {"x0": -0.09, "x1": 0.09, "y_haut": 1.72, "y_bas": 1.54}
## Ellipse lissée (centre et demi-axes, m) et largeur du fondu (en rayons d'ellipse).
const ELLIPSE := {"cx": 0.0, "cy": 1.612, "rx": 0.066, "ry": 0.080}
const FONDU_INTERIEUR := 0.9
const FONDU_EXTERIEUR := 1.25
## Seul le devant de la tête est lissé (correctif du retour iPad) : l'ellipse ne regarde que x et y,
## or l'arrière du crâne et les côtés sous les oreilles ont les mêmes x et y que le visage. Sans
## cette borne, ils étaient tous ramenés sur le dôme, à l'avant : la tête n'avait plus d'arrière
## et, de dos, on voyait le visage par le creux. On garde donc le poids plein jusqu'à « plein » m
## derrière le dôme (creux de la bouche, des narines, des paupières), nul au-delà de « nul » m,
## et seulement devant le plan z = « z_nul » (fondu jusqu'à « z_plein ») pour épargner les côtés.
## Sur les côtés du visage (|x| de « cote_debut » à « cote_fin »), ces deux profondeurs se
## réduisent à « plein_cote » et « nul_cote » : le flanc de la joue n'a pas de creux, et ses
## sommets de derrière, tirés vers l'avant pendant que ceux de devant reculaient sur le dôme,
## croisaient ces derniers et pliaient la joue en arête sous l'oreille (vue de profil).
const PROFONDEUR := {"plein": 0.045, "nul": 0.07, "z_nul": -0.05, "z_plein": -0.015,
		"cote_debut": 0.045, "cote_fin": 0.065, "plein_cote": 0.0, "nul_cote": 0.025}
## Arrondi du bas du visage (arrondir()) : le menton remonte de « remontee » m entre « haut » et
## « bas » (y), les joues s'élargissent de « joues » (part de x).
const MENTON := {"haut": 1.615, "bas": 1.50, "remontee": 0.024, "joues": 0.1}
## Forme de tête « cœur » (atelier) : sous les pommettes, le bas du visage se resserre vers le menton
## (« resserre » : part de x retirée au menton, entre « haut » et « bas » en y) et les pommettes
## s'élargissent un peu (« pommettes », vers y = « y_pommettes »). Seul le devant bouge (fondu de
## z = « z_nul » à « z_plein »), au-dessus du cou (comme arrondir()) : l'arrière du crâne reste plein.
const COEUR := {"haut": 1.592, "bas": 1.515, "resserre": 0.36, "pommettes": 0.05, "y_pommettes": 1.615, "z_nul": -0.085, "z_plein": -0.015}
## Visage bombé (retour iPad après l'étape 8 : « la forme plate devant fait bizarre »). Le dôme
## ajusté sur le pourtour du visage est presque un plan incliné de 27° (il prend le dessous du
## menton et le cou dans son pourtour) : le front avance de 1,5 cm sur celui d'origine, le bas du
## visage et les joues reculent de 2 à 4 cm ; de profil, une ligne droite du front au menton, de
## trois quarts, un plan avec une arête vers la joue. On lui ajoute des bosses douces, chacune
## h (1 - u)², u = (dx / rx)² + (dy / ry)² (nulle et sans pente pour u = 1 ; « ry_bas » sous le
## centre, s'il est donné) :
## - « joues » : joues pleines et bas du visage arrondi, raccord doux vers les côtés ; elle
##   s'éteint avant le bord du lissage sous le menton (ry_bas), sans arête sous la mâchoire ;
## - « front » (négative) : le haut du front recule vers celui d'origine.
## De profil, le visage est le plus en avant vers le nez et s'arrondit vers le front et le menton.
const BOMBES := [
	{"cx": 0.0, "cy": 1.575, "rx": 0.09, "ry": 0.085, "ry_bas": 0.06, "hauteur": 0.03},
	{"cx": 0.0, "cy": 1.70, "rx": 0.08, "ry": 0.05, "hauteur": -0.012},
]
## Les yeux dessinés (pixels de la texture 512, comme YEUX de outils/visages.py).
const YEUX_TEXTURE := {"dx": 84, "y": 218, "rx": 46, "ry": 54}
const COTE_TEXTURE := 512.0

const SHADER := "res://scripts/perso/peau_visage.gdshader"
const TEXTURE_PEAU := "res://assets/quaternius/genere/T_Peau_Claire.png"
const TEXTURE_COULEUR := "res://assets/quaternius/genere/visage_couleur.png"
const TEXTURE_MASQUES := "res://assets/quaternius/genere/visage_masques.png"
const TEXTURE_SOURCILS := "res://assets/quaternius/genere/visage_sourcils.png"
## Couleur moyenne de T_Peau_Claire.png sur les joues (avant la teinte) : la peau unie du visage.
const PEAU_UNIE := Color(0.975, 0.95, 0.93)


## Point du repère du modèle (adulte, au repos) -> coordonnées dans la texture du visage.
static func uv_visage(p: Vector3) -> Vector2:
	return Vector2((p.x - FENETRE["x0"]) / (FENETRE["x1"] - FENETRE["x0"]),
			(FENETRE["y_haut"] - p.y) / (FENETRE["y_haut"] - FENETRE["y_bas"]))


## Coordonnées dans la texture du visage -> (x, y) du repère du modèle.
static func point_visage(uv: Vector2) -> Vector2:
	return Vector2(FENETRE["x0"] + uv.x * (FENETRE["x1"] - FENETRE["x0"]),
			FENETRE["y_haut"] - uv.y * (FENETRE["y_haut"] - FENETRE["y_bas"]))


## Centre (x, y) des yeux dessinés dans le repère du modèle : côté +1 (gauche de la fille) ou -1.
static func centre_oeil(cote: int) -> Vector2:
	var px := COTE_TEXTURE * 0.5 + cote * YEUX_TEXTURE["dx"]
	return point_visage(Vector2(px, YEUX_TEXTURE["y"]) / COTE_TEXTURE)


## Rayon des yeux dessinés (m), en x et en y.
static func rayon_oeil() -> Vector2:
	return Vector2(YEUX_TEXTURE["rx"] / COTE_TEXTURE * (FENETRE["x1"] - FENETRE["x0"]),
			YEUX_TEXTURE["ry"] / COTE_TEXTURE * (FENETRE["y_haut"] - FENETRE["y_bas"]))


static func _ellipse(p: Vector3) -> float:
	return Vector2((p.x - ELLIPSE["cx"]) / ELLIPSE["rx"], (p.y - ELLIPSE["cy"]) / ELLIPSE["ry"]).length()


## Poids du lissage : 1 dans l'ellipse, 0 au-delà du fondu.
static func poids(p: Vector3) -> float:
	return 1.0 - smoothstep(FONDU_INTERIEUR, FONDU_EXTERIEUR, _ellipse(p))


## Poids du lissage d'un sommet de la tête : poids() borné au devant du visage (voir PROFONDEUR).
static func poids_devant(coef: PackedFloat64Array, p: Vector3) -> float:
	var w := poids(p)
	if w <= 0.0:
		return 0.0
	var cote := smoothstep(PROFONDEUR["cote_debut"], PROFONDEUR["cote_fin"], absf(p.x))
	var derriere := hauteur_dome(coef, p.x, p.y) - p.z
	w *= 1.0 - smoothstep(lerpf(PROFONDEUR["plein"], PROFONDEUR["plein_cote"], cote),
			lerpf(PROFONDEUR["nul"], PROFONDEUR["nul_cote"], cote), derriere)
	return w * smoothstep(PROFONDEUR["z_nul"], PROFONDEUR["z_plein"], p.z)


static func _termes(x: float, y: float) -> PackedFloat64Array:
	var dy := y - ELLIPSE["cy"]
	return PackedFloat64Array([1.0, x, dy, x * x, x * dy, dy * dy])


## Dôme z = f(x, y) (second degré) ajusté par moindres carrés sur le pourtour du visage :
## les sommets entre 1 et 1,5 rayon d'ellipse, tournés vers l'avant.
static func ajuster_dome(sommets: PackedVector3Array, normales: PackedVector3Array) -> PackedFloat64Array:
	var ata := []
	for i in 6:
		var ligne := []
		ligne.resize(7)
		ligne.fill(0.0)
		ata.append(ligne)
	for v in sommets.size():
		var p := sommets[v]
		var e := _ellipse(p)
		if e <= 1.0 or e >= 1.5 or normales[v].z <= 0.2:
			continue
		var t := _termes(p.x, p.y)
		for i in 6:
			for j in 6:
				ata[i][j] += t[i] * t[j]
			ata[i][6] += t[i] * p.z
	# Élimination de Gauss avec pivot partiel.
	for c in 6:
		var pivot := c
		for r in range(c + 1, 6):
			if absf(ata[r][c]) > absf(ata[pivot][c]):
				pivot = r
		var tmp = ata[c]
		ata[c] = ata[pivot]
		ata[pivot] = tmp
		if absf(ata[c][c]) < 1e-12:
			continue
		for r in 6:
			if r == c:
				continue
			var k: float = ata[r][c] / ata[c][c]
			for j in range(c, 7):
				ata[r][j] -= k * ata[c][j]
	var coef := PackedFloat64Array()
	for i in 6:
		coef.append(ata[i][6] / ata[i][i] if absf(ata[i][i]) > 1e-12 else 0.0)
	return coef


static func hauteur_dome(coef: PackedFloat64Array, x: float, y: float) -> float:
	var t := _termes(x, y)
	var z := 0.0
	for i in 6:
		z += coef[i] * t[i]
	return z


static func normale_dome(coef: PackedFloat64Array, x: float, y: float) -> Vector3:
	var dy := y - ELLIPSE["cy"]
	var dzdx := coef[1] + 2.0 * coef[3] * x + coef[4] * dy
	var dzdy := coef[2] + coef[4] * x + 2.0 * coef[5] * dy
	return Vector3(-dzdx, -dzdy, 1.0).normalized()


## Les bosses du visage bombé (m, vers l'avant) en (x, y) ; voir BOMBES.
static func bombe(x: float, y: float) -> float:
	var z := 0.0
	for b: Dictionary in BOMBES:
		var ry: float = b["ry_bas"] if y < b["cy"] and b.has("ry_bas") else b["ry"]
		var u := Vector2((x - b["cx"]) / b["rx"], (y - b["cy"]) / ry).length_squared()
		if u < 1.0:
			z += b["hauteur"] * (1.0 - u) * (1.0 - u)
	return z


## La surface du visage : le dôme plus les bosses.
static func hauteur_visage(coef: PackedFloat64Array, x: float, y: float) -> float:
	return hauteur_dome(coef, x, y) + bombe(x, y)


## Normale de hauteur_visage() (pente du dôme et de la bosse).
static func normale_visage(coef: PackedFloat64Array, x: float, y: float) -> Vector3:
	var dy := y - ELLIPSE["cy"]
	var h := 0.0005
	var dzdx := coef[1] + 2.0 * coef[3] * x + coef[4] * dy + (bombe(x + h, y) - bombe(x - h, y)) / (2.0 * h)
	var dzdy := coef[2] + coef[4] * x + 2.0 * coef[5] * dy + (bombe(x, y + h) - bombe(x, y - h)) / (2.0 * h)
	return Vector3(-dzdx, -dzdy, 1.0).normalized()


## Visage plus rond, comme un dessin d'enfant : le menton remonte (bas du visage plus court) et
## les joues s'élargissent un peu. Seul le devant du bas du visage bouge, en douceur.
static func arrondir(p: Vector3) -> Vector3:
	var devant := smoothstep(-0.05, 0.03, p.z)
	# Plein effet sur le menton, rien sur le cou (sous 1,47 m) : la jonction avec le col ne bouge pas.
	var bas := smoothstep(MENTON["haut"], MENTON["bas"], p.y) * smoothstep(1.47, 1.505, p.y)
	var q := p
	q.y += MENTON["remontee"] * bas * devant
	var joue := smoothstep(1.50, 1.56, p.y) * (1.0 - smoothstep(1.60, 1.66, p.y))
	q.x *= 1.0 + MENTON["joues"] * joue * devant
	return q


## Facteur de largeur (x) de la forme « cœur » au point `p` (1 : rien ne bouge).
static func largeur_coeur(p: Vector3) -> float:
	var devant := smoothstep(COEUR["z_nul"], COEUR["z_plein"], p.z)
	var menton := smoothstep(COEUR["haut"], COEUR["bas"], p.y) * smoothstep(1.47, 1.505, p.y)
	var pommettes := 1.0 - smoothstep(0.0, 0.035, absf(p.y - COEUR["y_pommettes"]))
	return 1.0 + (COEUR["pommettes"] * pommettes - COEUR["resserre"] * menton) * devant


## Forme « cœur » appliquée au sommet `p` de normale `n` : [position, normale]. La normale suit
## la déformation (transposée inverse de sa jacobienne, x' = x × largeur_coeur(y)).
static func en_coeur(p: Vector3, n: Vector3) -> Array:
	var l := largeur_coeur(p)
	var h := 0.001
	var dl_dy := (largeur_coeur(p + Vector3(0, h, 0)) - largeur_coeur(p - Vector3(0, h, 0))) / (2.0 * h)
	var q := Vector3(p.x * l, p.y, p.z)
	var m := Vector3(n.x / l, n.y - p.x * dl_dy * n.x / l, n.z).normalized()
	return [q, m]


## La tête kawaii : `tete` (la tête et le cou découpés, une surface) et `yeux` (le maillage des
## globes, une surface, même Skin) -> une seule surface lissée, avec UV2 (voir en tête du fichier).
## `coeur` : forme de tête « cœur » (menton fin, en_coeur()), appliquée après les UV2 : le visage
## dessiné suit la peau.
static func preparer(tete: ArrayMesh, yeux: ArrayMesh, coeur := false) -> ArrayMesh:
	var a := tete.surface_get_arrays(0)
	var b := yeux.surface_get_arrays(0)
	var coef := ajuster_dome(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL])
	var nb_tete: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nb_yeux: int = (b[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	# Fusion : les tableaux des yeux à la suite de ceux de la tête (mêmes liaisons du Skin).
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	for type in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV,
			Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if a[type] == null:
			continue
		var t: Variant = a[type].duplicate()
		var largeur: int = t.size() / nb_tete
		if b[type] != null and b[type].size() / nb_yeux == largeur:
			t.append_array(b[type])
		else:
			var complement: Variant = t.duplicate()
			complement.resize(nb_yeux * largeur)
			t.append_array(complement)
		tableaux[type] = t
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
	for i in b[Mesh.ARRAY_INDEX]:
		index.append(i + nb_tete)
	tableaux[Mesh.ARRAY_INDEX] = index
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
	var uv2 := PackedVector2Array()
	uv2.resize(sommets.size())
	for v in sommets.size():
		var p := sommets[v]
		var oeil := v >= nb_tete
		var w := 1.0 if oeil else poids_devant(coef, p)
		if w > 0.0:
			var z := hauteur_visage(coef, p.x, p.y)
			if oeil:
				z -= 0.0008
			elif p.z < hauteur_dome(coef, p.x, p.y) - 0.004 and _ellipse(p) < 0.95:
				z -= 0.0015  # creux (bouche, narines, paupières) : juste derrière la surface
			sommets[v] = Vector3(p.x, p.y, lerpf(p.z, z, w))
			normales[v] = normales[v].lerp(normale_visage(coef, p.x, p.y), w).normalized()
		if not oeil:
			sommets[v] = arrondir(sommets[v])
		var uv := uv_visage(sommets[v])
		if normales[v].z < 0.15:
			# Pas tourné vers l'avant : rejeté loin, vers l'extérieur (une interpolation vers un
			# sommet de face ne traverse jamais le milieu de la texture, qui seul est dessiné).
			var d := uv - Vector2(0.5, 0.5)
			uv = Vector2(0.5, 0.5) + d.normalized() * (d.length() + 4.0) if d.length() > 0.001 else Vector2(-4.0, -4.0)
		uv2[v] = uv
		if coeur:
			var pn := en_coeur(sommets[v], normales[v])
			sommets[v] = pn[0]
			normales[v] = pn[1]
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
	tableaux[Mesh.ARRAY_TEX_UV2] = uv2
	var resultat := ArrayMesh.new()
	resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {},
			tete.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	resultat.surface_set_name(0, "tete")
	return resultat


# ---------------------------------------------------------------------------------------
# Matériau
# ---------------------------------------------------------------------------------------

## Le matériau de la tête : peau claire teintée, visage et maquillage (réglés par definir_*).
static func materiau() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("texture_peau", load(TEXTURE_PEAU))
	m.set_shader_parameter("visage_couleur", load(TEXTURE_COULEUR))
	m.set_shader_parameter("visage_masques", load(TEXTURE_MASQUES))
	m.set_shader_parameter("visage_sourcils", load(TEXTURE_SOURCILS))
	m.set_shader_parameter("peau_unie", PEAU_UNIE)
	return m
