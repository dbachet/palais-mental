class_name Couture
extends RefCounted
## Les vêtements faits par code (lot 3 de la feuille de route 2, demande de l'enfant : « nouveaux
## vêtements ») : robe, jupe plissée, T-shirt, sweat, pyjama, short, salopette, baskets, ballerines ;
## et pour la piscine (lot 10) : maillot de bain une pièce, short de bain, tongs.
## Le pack Quaternius gratuit n'a que deux tenues (Peasant, Ranger) : le reste est cousu ici, sur le
## corps de base du pack (Superhero_Female_FullBody), dans son repère de liaison (adulte, pose en T).
##
## Deux façons de faire une pièce, toutes deux skinnées sur le squelette de 65 os avec le Skin commun
## (pieces/skin.res) :
##   - une « coque » : une partie de la peau du corps, découpée par des plans ou des poids d'os (bords
##     nets : les triangles coupés sont refendus), écartée le long des normales lissées. Les sommets
##     gardent les poids du corps : la coque suit chaque mouvement comme la peau, sans la traverser ;
##   - une jupe : un cône posé autour de l'enveloppe convexe des hanches et des cuisses (pas de pli
##     entre les jambes). Ses poids passent du corps (à la taille) au bassin puis aux cuisses : chaque
##     panneau suit sa cuisse (marche, course, saut, assise), la bande du milieu suit les deux à
##     moitié ; derrière, elle reste près du corps (assise, allongée : rien sous les fesses).
## La peau visible (bras, jambes, mains, pieds) est un maillage à part, découpé en zones (peau.res) :
## PersonnageQuaternius n'affiche que les zones qu'aucune pièce portée ne couvre.
##
## Couleurs de sommet (shader tissu.gdshader) : alpha 1 = tissu (rgb : nuance, ex. bords côtelés plus
## sombres) ; alpha 0 = couleur fixe rgb (semelles blanches, boutons) ; entre les deux : mélange. UV : coordonnées des motifs, en
## mètres du personnage fini (cylindres autour du tronc, des bras et des jambes), pour des pois de
## même taille partout. Préparé une fois par outils/preparer_personnage.gd (genere/couture/).

const DOSSIER := "res://assets/quaternius/genere/couture/"
const PEAU_RES := DOSSIER + "peau.res"
const SHADER := "res://scripts/perso/tissu.gdshader"
## Motifs par mètre (repère du personnage fini) ; le shader reprend la même valeur.
const DENSITE := 26.0
## Les motifs (index du shader), dans l'ordre de garde_robe.cfg ([motifs]).
const MOTIFS := {"": 0, "rayures": 1, "pois": 2, "etoiles": 3, "coeurs": 4}

## Les pièces : emplacement (haut, bas, chaussures), ce qu'elles couvrent de la peau (« bras » :
## |x| couvert jusqu'à cette valeur ; « jambes » : hauteurs couvertes), et « robe » (le bas n'est pas
## montré) ; « dessous » : épaisseur de tissu sous elle, assise ou allongée (m, personnage fini :
## PersonnageQuaternius.epaisseur_dessous). Repère de liaison du corps (adulte, en mètres).
const PIECES := {
	"tshirt": {"emplacement": "haut", "bras": 0.32},
	"sweat": {"emplacement": "haut", "bras": 0.62},
	"pyjama_haut": {"emplacement": "haut", "bras": 0.62},
	"robe": {"emplacement": "haut", "bras": 0.245, "jambes": Vector2(0.76, 2.0), "robe": true, "dessous": 0.018},
	"robe_ete": {"emplacement": "haut", "bras": 0.245, "jambes": Vector2(0.76, 2.0), "robe": true, "dessous": 0.018},
	"jupe": {"emplacement": "bas", "jambes": Vector2(0.76, 2.0), "dessous": 0.015},
	"short": {"emplacement": "bas", "jambes": Vector2(0.69, 2.0)},
	"pyjama_bas": {"emplacement": "bas", "jambes": Vector2(0.13, 2.0)},
	"salopette": {"emplacement": "bas", "jambes": Vector2(0.13, 2.0)},
	"baskets": {"emplacement": "chaussures", "jambes": Vector2(-1.0, 0.145)},
	"ballerines": {"emplacement": "chaussures"},
	# Lot 10 (la piscine) : le maillot une pièce (une « robe » : le bas ne se voit pas ; échancré sur les
	# hanches, au-dessus de la première zone des jambes), le short de bain, les tongs (la peau des pieds
	# se voit dessus).
	"maillot": {"emplacement": "haut", "jambes": Vector2(0.86, 2.0), "robe": true, "dessous": 0.004},
	"short_bain": {"emplacement": "bas", "jambes": Vector2(0.80, 2.0)},
	"tongs": {"emplacement": "chaussures"},
}

## Zones de la peau : limites des jambes (hauteurs) et des bras (|x|), repère de liaison.
const JAMBES_Y: PackedFloat32Array = [0.86, 0.80, 0.70, 0.60, 0.53, 0.45, 0.36, 0.25, 0.14, 0.06]
const BRAS_X: PackedFloat32Array = [0.19, 0.24, 0.31, 0.42, 0.52, 0.615]
## Le tronc (jamais montré : toute tenue le couvre) : au-dessus de JAMBES_Y[0], et les bras plus près
## du corps que BRAS_X[0].
const HAUT_BRAS := 1.15

## Axe du tronc (x = 0) et des jambes, épaules ; échelles du personnage fini par partie
## (ModificateurChibi × échelle globale) pour des motifs de même taille partout.
const AXE_TRONC := Vector2(0.0, -0.03)
const AXE_JAMBE := Vector2(0.105, -0.045)
const AXE_BRAS := Vector2(1.418, -0.055)
## PersonnageQuaternius.echelle_globale.
const ECHELLE_GLOBALE := 0.72
const ECHELLE_TRONC := 0.72 * 0.7
const ECHELLE_JAMBE := 0.72 * 0.5
const ECHELLE_BRAS := 0.72 * 0.62
## Les jupes : le tour suit le bassin (× 0,85), la hauteur se tasse avec les cuisses (× 0,5) ;
## sans cela, les motifs de la jupe s'étirent en largeur.
const ECHELLE_JUPE_TOUR := 0.72 * 0.85
const ECHELLE_JUPE_PENTE := 0.72 * 0.55
const RAYON_TRONC := 0.15
const RAYON_JAMBE := 0.075
const RAYON_BRAS := 0.05

## Couleurs fixes (alpha 0 : pas teintes).
const BLANC := Color(1.0, 1.0, 1.0, 0.0)
const CREME := Color(1.0, 0.97, 0.9, 0.0)
const DORE := Color(1.0, 0.82, 0.4, 0.0)
## Nuances du tissu (alpha 1).
const TISSU := Color(1.0, 1.0, 1.0, 1.0)
const COTES := Color(0.86, 0.86, 0.86, 1.0)
## Plus clair : mêlé de blanc (alpha entre 0 et 1 : blanc × (1 - a) + tissu × a).
const CLAIR := Color(1.0, 1.0, 1.0, 0.5)


static func chemin(id: String) -> String:
	return DOSSIER + "%s.res" % id


static func existe(id: String) -> bool:
	return PIECES.has(id)


# ---------------------------------------------------------------------------------------
# Maillage de travail
# ---------------------------------------------------------------------------------------

## Un maillage en tableaux simples (4 influences par sommet) : facile à couper et à écarter.
class Maille:
	extends RefCounted
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var os := PackedInt32Array()
	var pd := PackedFloat32Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func nb() -> int:
		return pos.size()

	## Ajoute un sommet ; renvoie son numéro.
	func ajouter(p: Vector3, n: Vector3, o: PackedInt32Array, w: PackedFloat32Array, c := TISSU) -> int:
		pos.append(p)
		nor.append(n)
		os.append_array(o)
		pd.append_array(w)
		col.append(c)
		uv.append(Vector2.ZERO)
		return pos.size() - 1

	## Copie le sommet `i` de `m` ; renvoie son numéro ici.
	func copier(m: Maille, i: int) -> int:
		pos.append(m.pos[i])
		nor.append(m.nor[i])
		for k in 4:
			os.append(m.os[i * 4 + k])
			pd.append(m.pd[i * 4 + k])
		col.append(m.col[i])
		uv.append(m.uv[i])
		return pos.size() - 1

	## Poids total du sommet `i` sur les liaisons `liens` (index du Skin).
	func poids_sur(i: int, liens: PackedInt32Array) -> float:
		var t := 0.0
		for k in 4:
			if pd[i * 4 + k] > 0.0 and os[i * 4 + k] in liens:
				t += pd[i * 4 + k]
		return t

	func poids_dico(i: int) -> Dictionary:
		var d := {}
		for k in 4:
			var w := pd[i * 4 + k]
			if w > 0.0:
				d[os[i * 4 + k]] = float(d.get(os[i * 4 + k], 0.0)) + w
		return d


## Les 4 plus fortes influences d'un dictionnaire liaison -> poids, normalisées.
static func _quatre(d: Dictionary) -> Array:
	var liste: Array = []
	for b in d:
		if float(d[b]) > 0.0:
			liste.append([float(d[b]), int(b)])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var o := PackedInt32Array([0, 0, 0, 0])
	var w := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var total := 0.0
	for k in mini(4, liste.size()):
		total += liste[k][0]
	for k in mini(4, liste.size()):
		o[k] = liste[k][1]
		w[k] = liste[k][0] / total
	if liste.is_empty():
		w[0] = 1.0
	return [o, w]


## Mélange de deux dictionnaires de poids : a × (1 - t) + b × t.
static func _melange(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var d := {}
	for k in a:
		d[k] = float(a[k]) * (1.0 - t)
	for k in b:
		d[k] = float(d.get(k, 0.0)) + float(b[k]) * t
	return d


## Un sommet au milieu de l'arête (a, b) de `m`, à la fraction t, ajouté à `sortie`.
static func _entre(m: Maille, a: int, b: int, t: float, sortie: Maille) -> int:
	var q := _quatre(_melange(m.poids_dico(a), m.poids_dico(b), t))
	var n := m.nor[a].lerp(m.nor[b], t)
	var i := sortie.ajouter(m.pos[a].lerp(m.pos[b], t), n.normalized() if n.length() > 0.0001 else m.nor[a], q[0], q[1],
			m.col[a].lerp(m.col[b], t))
	sortie.uv[i] = m.uv[a].lerp(m.uv[b], t)
	return i


## Garde la partie de `m` où f(m, i) ≥ 0 ; les triangles coupés sont refendus sur la ligne f = 0.
static func couper(m: Maille, f: Callable) -> Maille:
	var valeurs := PackedFloat32Array()
	valeurs.resize(m.nb())
	for i in m.nb():
		valeurs[i] = f.call(m, i)
	var sortie := Maille.new()
	# Dictionnaires (et non tableaux compacts) : les lambdas les partagent au lieu de les copier.
	var nouveau := {}
	var aretes := {}
	var garder := func(i: int) -> int:
		if not nouveau.has(i):
			nouveau[i] = sortie.copier(m, i)
		return nouveau[i]
	var couper_arete := func(a: int, b: int) -> int:
		var cle := Vector2i(mini(a, b), maxi(a, b))
		if not aretes.has(cle):
			var t := valeurs[cle.x] / (valeurs[cle.x] - valeurs[cle.y])
			aretes[cle] = _entre(m, cle.x, cle.y, t, sortie)
		return aretes[cle]
	for t in range(0, m.idx.size(), 3):
		var tri := [m.idx[t], m.idx[t + 1], m.idx[t + 2]]
		var dedans := 0
		for v in tri:
			if valeurs[v] >= 0.0:
				dedans += 1
		if dedans == 0:
			continue
		if dedans == 3:
			for v in tri:
				sortie.idx.append(garder.call(v))
			continue
		# Sutherland-Hodgman sur le triangle.
		var poly: Array = []
		for k in 3:
			var a: int = tri[k]
			var b: int = tri[(k + 1) % 3]
			var ia := valeurs[a] >= 0.0
			var ib := valeurs[b] >= 0.0
			if ia:
				poly.append(garder.call(a))
			if ia != ib:
				poly.append(couper_arete.call(a, b))
		for k in range(1, poly.size() - 1):
			sortie.idx.append_array([poly[0], poly[k], poly[k + 1]])
	return sortie


## Les deux côtés de la ligne f = 0, sommets du bord en double (zones de peau).
static func scinder(m: Maille, f: Callable) -> Maille:
	return fusionner([couper(m, f), couper(m, func(mm: Maille, i: int) -> float: return -f.call(mm, i))])


static func fusionner(liste: Array) -> Maille:
	var r := Maille.new()
	for m: Maille in liste:
		var d := r.nb()
		r.pos.append_array(m.pos)
		r.nor.append_array(m.nor)
		r.os.append_array(m.os)
		r.pd.append_array(m.pd)
		r.col.append_array(m.col)
		r.uv.append_array(m.uv)
		for i in m.idx:
			r.idx.append(i + d)
	return r


## Ajoute le triangle (a, b, c) tourné vers `dehors` (face avant de Godot : sens horaire vu de dehors).
static func triangle(m: Maille, a: int, b: int, c: int, dehors: Vector3) -> void:
	if (m.pos[b] - m.pos[a]).cross(m.pos[c] - m.pos[a]).dot(dehors) > 0.0:
		m.idx.append_array([a, c, b])
	else:
		m.idx.append_array([a, b, c])


## Normales lissées (moyennes des faces, pondérées par l'aire), sommets confondus réunis.
static func normales(m: Maille) -> void:
	var cumul := {}
	for t in range(0, m.idx.size(), 3):
		var a := m.pos[m.idx[t]]
		# Godot : face avant dans le sens des aiguilles d'une montre (vue de dehors).
		var n := (m.pos[m.idx[t + 2]] - a).cross(m.pos[m.idx[t + 1]] - a)
		for k in 3:
			var c := _cle(m.pos[m.idx[t + k]])
			cumul[c] = cumul.get(c, Vector3.ZERO) + n
	for i in m.nb():
		var n: Vector3 = cumul.get(_cle(m.pos[i]), Vector3.UP)
		m.nor[i] = n.normalized() if n.length() > 1e-9 else Vector3.UP


static func _cle(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 20000.0), roundi(p.y * 20000.0), roundi(p.z * 20000.0))


static func vers_tableaux(m: Maille) -> Array:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = m.pos
	t[Mesh.ARRAY_NORMAL] = m.nor
	t[Mesh.ARRAY_COLOR] = m.col
	t[Mesh.ARRAY_TEX_UV] = m.uv
	t[Mesh.ARRAY_BONES] = m.os
	t[Mesh.ARRAY_WEIGHTS] = m.pd
	t[Mesh.ARRAY_INDEX] = m.idx
	return t


static func depuis_tableaux(t: Array) -> Maille:
	var m := Maille.new()
	m.pos = t[Mesh.ARRAY_VERTEX]
	m.nor = t[Mesh.ARRAY_NORMAL]
	m.os = t[Mesh.ARRAY_BONES]
	m.pd = t[Mesh.ARRAY_WEIGHTS]
	m.idx = t[Mesh.ARRAY_INDEX]
	if t[Mesh.ARRAY_COLOR] != null:
		m.col = t[Mesh.ARRAY_COLOR]
	else:
		m.col.resize(m.nb())
		m.col.fill(TISSU)
	if t[Mesh.ARRAY_TEX_UV] != null:
		m.uv = t[Mesh.ARRAY_TEX_UV]
	else:
		m.uv.resize(m.nb())
	return m


# ---------------------------------------------------------------------------------------
# Le corps de base
# ---------------------------------------------------------------------------------------

static var _corps: Maille
static var _skin: Skin
static var _grille := {}


static func skin() -> Skin:
	if _skin == null:
		_skin = PersonnageQuaternius.calculer_skin()
	return _skin


## Index de liaison des os `noms` dans le Skin commun.
static func liens(noms: Array) -> PackedInt32Array:
	var r := PackedInt32Array()
	var s := skin()
	for b in s.get_bind_count():
		if String(s.get_bind_name(b)) in noms:
			r.append(b)
	return r


static func lien(nom: String) -> int:
	var l := liens([nom])
	return l[0] if not l.is_empty() else 0


## Le corps de base sans la tête ni le cou, sommets confondus réunis (une seule surface fermée,
## sans couture de texture), normales lissées. Couleurs : tissu ; UV : à calculer.
static func corps() -> Maille:
	if _corps != null:
		return _corps
	var instance := (load(PersonnageQuaternius.CORPS) as PackedScene).instantiate()
	var mi := instance.get_node("Armature/Skeleton3D/Superhero_Female") as MeshInstance3D
	var t := mi.mesh.surface_get_arrays(0)
	instance.free()
	var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
	var os: PackedInt32Array = t[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = t[Mesh.ARRAY_WEIGHTS]
	var largeur := os.size() / sommets.size()
	var m := Maille.new()
	var par_position := {}
	var numero := PackedInt32Array()
	numero.resize(sommets.size())
	for v in sommets.size():
		var c := _cle(sommets[v])
		if par_position.has(c):
			numero[v] = par_position[c]
			continue
		var d := {}
		for k in largeur:
			var w := poids[v * largeur + k]
			if w > 0.0:
				d[os[v * largeur + k]] = float(d.get(os[v * largeur + k], 0.0)) + w
		var q := _quatre(d)
		numero[v] = m.ajouter(sommets[v], Vector3.UP, q[0], q[1])
		par_position[c] = numero[v]
	for i in t[Mesh.ARRAY_INDEX]:
		m.idx.append(numero[i])
	_buste_enfant(m)
	_lisser_buste(m)
	normales(m)
	var tete := liens(["Head", "neck_01"])
	_corps = couper(m, func(mm: Maille, i: int) -> float: return 0.5 - mm.poids_sur(i, tete))
	for i in _corps.nb():
		_grille_ajouter(i)
	return _corps


## Le buste plat d'une enfant de 11 ans (le corps du pack est adulte) : devant la poitrine, ce qui
## dépasse du plan z = BUSTE["plan"] est ramené à BUSTE["reste"] de sa saillie, en fondu.
const BUSTE := {"plan": 0.086, "reste": 0.1, "y0": 1.12, "y1": 1.44, "fondu": 0.05, "demi_largeur": 0.17}


static func _buste_enfant(m: Maille) -> void:
	for i in m.nb():
		var p := m.pos[i]
		if p.z <= BUSTE["plan"] or absf(p.x) > BUSTE["demi_largeur"] or p.y < BUSTE["y0"] or p.y > BUSTE["y1"]:
			continue
		var w := _lisse(BUSTE["y0"], BUSTE["y0"] + BUSTE["fondu"], p.y) * _lisse(BUSTE["y1"], BUSTE["y1"] - BUSTE["fondu"], p.y) \
				* _lisse(BUSTE["demi_largeur"], BUSTE["demi_largeur"] - 0.04, absf(p.x))
		var z: float = BUSTE["plan"] + (p.z - BUSTE["plan"]) * BUSTE["reste"]
		m.pos[i] = Vector3(p.x, p.y, lerpf(p.z, z, w))


## Le buste aplati garde les plis du dessous de la poitrine (un plateau aux coins arrondis, qui se
## devine sous un sweat) : lissage laplacien de l'avant du buste (positions vers la moyenne des
## voisins), en fondu vers les bras, le cou et la taille.
const LISSAGE_BUSTE := {"y0": 1.1, "y1": 1.43, "fondu": 0.06, "x_plein": 0.12, "x_bord": 0.18, "passes": 40}


static func _lisser_buste(m: Maille) -> void:
	var poids := PackedFloat32Array()
	poids.resize(m.nb())
	for i in m.nb():
		var p := m.pos[i]
		poids[i] = _lisse(LISSAGE_BUSTE["y0"], LISSAGE_BUSTE["y0"] + LISSAGE_BUSTE["fondu"], p.y) \
				* _lisse(LISSAGE_BUSTE["y1"], LISSAGE_BUSTE["y1"] - LISSAGE_BUSTE["fondu"], p.y) \
				* _lisse(LISSAGE_BUSTE["x_bord"], LISSAGE_BUSTE["x_plein"], absf(p.x)) * _lisse(-0.04, 0.02, p.z)
	var voisins := {}
	for t in range(0, m.idx.size(), 3):
		for k in 3:
			var a := m.idx[t + k]
			if poids[a] <= 0.0:
				continue
			if not voisins.has(a):
				voisins[a] = {}
			voisins[a][m.idx[t + (k + 1) % 3]] = true
			voisins[a][m.idx[t + (k + 2) % 3]] = true
	for passe in int(LISSAGE_BUSTE["passes"]):
		var nouvelles := m.pos.duplicate()
		for a: int in voisins:
			var somme := Vector3.ZERO
			for b: int in voisins[a]:
				somme += m.pos[b]
			var moyenne: Vector3 = somme / float(voisins[a].size())
			nouvelles[a] = m.pos[a].lerp(moyenne, 0.5 * poids[a])
		m.pos = nouvelles


static func _case(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / 0.04), floori(p.y / 0.04), floori(p.z / 0.04))


static func _grille_ajouter(i: int) -> void:
	var c := _case(_corps.pos[i])
	if not _grille.has(c):
		_grille[c] = PackedInt32Array()
	_grille[c].append(i)


## Le sommet du corps le plus proche de p (recherche par cases de 4 cm).
static func plus_proche(p: Vector3) -> int:
	var m := corps()
	var c := _case(p)
	var meilleur := -1
	var d_min := INF
	for rayon in 4:
		for dx in range(-rayon, rayon + 1):
			for dy in range(-rayon, rayon + 1):
				for dz in range(-rayon, rayon + 1):
					if maxi(absi(dx), maxi(absi(dy), absi(dz))) != rayon:
						continue
					for i in _grille.get(c + Vector3i(dx, dy, dz), PackedInt32Array()):
						var d := m.pos[i].distance_squared_to(p)
						if d < d_min:
							d_min = d
							meilleur = i
		if meilleur != -1 and sqrt(d_min) < rayon * 0.04:
			break
	return maxi(meilleur, 0)


# ---------------------------------------------------------------------------------------
# Peau en zones
# ---------------------------------------------------------------------------------------

## Zone d'un point (centre d'un triangle) : 0 le tronc ; 1 à 10 les jambes (de haut en bas, 10 :
## le pied) ; 20 à 25 les bras (de l'épaule à la main, 25 : la main).
static func zone(p: Vector3) -> int:
	if p.y > HAUT_BRAS and absf(p.x) >= BRAS_X[0]:
		var k := 0
		while k < BRAS_X.size() - 1 and absf(p.x) >= BRAS_X[k + 1]:
			k += 1
		return 20 + k
	if p.y >= JAMBES_Y[0]:
		return 0
	var j := 0
	while j < JAMBES_Y.size() - 1 and p.y < JAMBES_Y[j + 1]:
		j += 1
	return 1 + j


## Étendue d'une zone : [« bras » ou « jambes », début, fin] (|x| ou hauteur).
static func etendue_zone(z: int) -> Array:
	if z >= 20:
		var k := z - 20
		return ["bras", BRAS_X[k], BRAS_X[k + 1] if k + 1 < BRAS_X.size() else INF]
	var j := z - 1
	return ["jambes", JAMBES_Y[j + 1] if j + 1 < JAMBES_Y.size() else -1.0, JAMBES_Y[j]]


## La peau des bras et des jambes (sans le tronc), refendue aux limites des zones ; la zone de
## chaque triangle est dans la métadonnée « zones ».
static func calculer_peau() -> ArrayMesh:
	var m := corps()
	m = couper(m, func(mm: Maille, i: int) -> float:
		var p := mm.pos[i]
		return 1.0 if p.y > HAUT_BRAS and absf(p.x) > BRAS_X[0] - 0.03 else JAMBES_Y[0] + 0.03 - p.y)
	for y in JAMBES_Y:
		m = scinder(m, func(mm: Maille, i: int) -> float: return mm.pos[i].y - y if mm.pos[i].y < 1.0 else 1.0)
	for x in BRAS_X:
		m = scinder(m, func(mm: Maille, i: int) -> float: return absf(mm.pos[i].x) - x if mm.pos[i].y > 1.1 else -1.0)
	var zones := PackedByteArray()
	var gardes := PackedInt32Array()
	for t in range(0, m.idx.size(), 3):
		var c := (m.pos[m.idx[t]] + m.pos[m.idx[t + 1]] + m.pos[m.idx[t + 2]]) / 3.0
		var z := zone(c)
		if z == 0:
			continue
		zones.append(z)
		gardes.append_array([m.idx[t], m.idx[t + 1], m.idx[t + 2]])
	m.idx = gardes
	m = _compacter(m)
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, vers_tableaux(m))
	r.surface_set_name(0, "peau")
	r.set_meta("zones", zones)
	return r


static var _peau_tableaux: Array = []
static var _peau_zones := PackedByteArray()
static var _peau_cache := {}


## La peau des zones `zones` (liste d'entiers), depuis peau.res ; null si aucune.
static func peau(zones: Array) -> ArrayMesh:
	zones = zones.duplicate()
	zones.sort()
	var cle := str(zones)
	if _peau_cache.has(cle):
		return _peau_cache[cle]
	if _peau_tableaux.is_empty():
		var source := load(PEAU_RES) as ArrayMesh
		_peau_tableaux = source.surface_get_arrays(0)
		_peau_zones = source.get_meta("zones", PackedByteArray())
	var m := depuis_tableaux(_peau_tableaux)
	var gardes := PackedInt32Array()
	for t in _peau_zones.size():
		if int(_peau_zones[t]) in zones:
			gardes.append_array([m.idx[t * 3], m.idx[t * 3 + 1], m.idx[t * 3 + 2]])
	var r: ArrayMesh = null
	if not gardes.is_empty():
		m.idx = gardes
		r = ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, vers_tableaux(_compacter(m)))
		r.surface_set_name(0, "peau")
	_peau_cache[cle] = r
	return r


## Toutes les zones de peau.
static func toutes_les_zones() -> Array:
	var r: Array = []
	for j in JAMBES_Y.size():
		r.append(1 + j)
	for k in BRAS_X.size():
		r.append(20 + k)
	return r


## Les zones visibles quand les pièces couvrent `couverts` : [{« bras »: x, « jambes »: Vector2}, …].
static func zones_visibles(couverts: Array) -> Array:
	var r: Array = []
	for z: int in toutes_les_zones():
		var e := etendue_zone(z)
		var cachee := false
		for c: Dictionary in couverts:
			if e[0] == "bras" and c.has("bras") and e[2] <= float(c["bras"]) + 0.0001:
				cachee = true
			if e[0] == "jambes" and c.has("jambes"):
				var j: Vector2 = c["jambes"]
				if e[1] >= j.x - 0.0001 and e[2] <= j.y + 0.0001:
					cachee = true
		if not cachee:
			r.append(z)
	return r


## Retire les sommets inutilisés.
static func _compacter(m: Maille) -> Maille:
	var r := Maille.new()
	var nouveau := {}
	for i in m.idx:
		if not nouveau.has(i):
			nouveau[i] = r.copier(m, i)
		r.idx.append(nouveau[i])
	return r


# ---------------------------------------------------------------------------------------
# Coques
# ---------------------------------------------------------------------------------------

## Une partie du corps (contraintes f ≥ 0, chacune une coupe nette), écartée de `epaisseur`
## (nombre, ou Callable(p: Vector3) -> float), couleur `couleur` (ou Callable(p) -> Color).
static func coque(contraintes: Array, epaisseur: Variant, couleur: Variant = TISSU) -> Maille:
	var m := corps()
	for f: Callable in contraintes:
		m = couper(m, f)
	m = _compacter(m)
	for i in m.nb():
		var p := m.pos[i]
		var e: float = epaisseur.call(p) if epaisseur is Callable else float(epaisseur)
		m.col[i] = couleur.call(p) if couleur is Callable else couleur
		m.pos[i] = p + m.nor[i] * e
	return m


## Contraintes courantes (repère de liaison).
static func sous(y: float) -> Callable:
	return func(m: Maille, i: int) -> float: return y - m.pos[i].y


static func dessus(y: float) -> Callable:
	return func(m: Maille, i: int) -> float: return m.pos[i].y - y


## Bras jusqu'à |x| = x (le tronc entier compris).
static func bras_jusqua(x: float) -> Callable:
	return func(m: Maille, i: int) -> float: return x - absf(m.pos[i].x) if m.pos[i].y > 1.1 else 1.0


## Pas de bras du tout (|x| < x au-dessus de la taille).
static func sans_bras(x := 0.2) -> Callable:
	return bras_jusqua(x)


## Sous le col : le poids du cou (neck_01, Head) en dessous de `seuil`, et y < y_max.
static func col(seuil := 0.12, y_max := 1.5) -> Callable:
	var cou := liens(["neck_01", "Head"])
	return func(m: Maille, i: int) -> float:
		return minf(seuil - m.poids_sur(i, cou), (y_max - m.pos[i].y) * 0.2)


static func _lisse(a: float, b: float, x: float) -> float:
	if is_equal_approx(a, b):
		return 1.0 if x >= b else 0.0
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Couleur d'une bande (côtes) : `nuance` entre deux hauteurs ou deux |x|, tissu ailleurs.
static func bande_y(y0: float, y1: float, nuance: Color, sinon := TISSU) -> Callable:
	return func(p: Vector3) -> Color: return nuance if p.y >= y0 and p.y <= y1 else sinon


# ---------------------------------------------------------------------------------------
# Jupes
# ---------------------------------------------------------------------------------------

## Rayon de l'enveloppe convexe de la tranche du corps à la hauteur y (épaisseur ±dy), autour de
## AXE_TRONC, pour `n` angles (0 : devant, sens de x positif).
static func enveloppe(y: float, n: int, dy := 0.025) -> PackedFloat32Array:
	var m := corps()
	var points: Array[Vector2] = []
	for i in m.nb():
		var p := m.pos[i]
		if absf(p.y - y) <= dy and not (p.y > 1.1 and absf(p.x) > 0.2):
			points.append(Vector2(p.x - AXE_TRONC.x, p.z - AXE_TRONC.y))
	var directions := 96
	var appui := PackedFloat32Array()
	appui.resize(directions)
	for j in directions:
		var a := TAU * j / directions
		var u := Vector2(sin(a), cos(a))
		var h := 0.0
		for q in points:
			h = maxf(h, q.dot(u))
		appui[j] = h
	var r := PackedFloat32Array()
	r.resize(n)
	for k in n:
		var theta := TAU * k / n
		var best := INF
		for j in directions:
			var c := cos(TAU * j / directions - theta)
			if c > 0.05:
				best = minf(best, appui[j] / c)
		r[k] = best
	return r


## Une jupe de y_haut à y_bas : `ample` (évasement de l'ourlet), `aisance` (écart au corps), `plis`
## (nombre de plis, 0 : lisse), `volants` (hauteur d'un volant du bas, 0 : aucun).
static func jupe(y_haut: float, y_bas: float, ample: float, aisance: float, plis := 0, profondeur_plis := 0.0,
		couleur_ourlet := TISSU) -> Maille:
	var n := 64
	var anneaux := 14
	var m := Maille.new()
	var cuisse_g := lien("thigh_l")
	var cuisse_d := lien("thigh_r")
	var bassin := lien("pelvis")
	var precedent := PackedFloat32Array()
	for k in anneaux + 1:
		var u := float(k) / anneaux
		var y := lerpf(y_haut, y_bas, u)
		var env := enveloppe(y, n)
		if precedent.is_empty():
			precedent = env.duplicate()
		for j in n:
			# Devant et côtés : jamais plus près que plus haut (la jupe tombe des hanches) ; derrière :
			# près du corps (rien sous les fesses une fois assise ou allongée).
			precedent[j] = maxf(precedent[j], env[j])
		for j in n + 1:
			var theta := TAU * float(j % n) / n
			var derriere := _lisse(-0.15, -0.75, cos(theta))
			var r := lerpf(precedent[j % n], env[j % n], derriere * _lisse(0.2, 0.55, u))
			r += maxf(aisance * (1.0 - 0.45 * derriere * u), 0.009) + ample * pow(u, 1.25) * (1.0 - 0.75 * derriere)
			# Un peu bouffante devant, à hauteur des hanches : accroupie (atterrissage d'un saut), le
			# haut des cuisses ne la traverse pas.
			r += 0.02 * maxf(cos(theta), 0.0) * _lisse(0.0, 0.12, u) * _lisse(0.5, 0.25, u)
			if plis > 0:
				r += profondeur_plis * u * absf(sin(theta * plis * 0.5))
			var p := Vector3(AXE_TRONC.x + r * sin(theta), y, AXE_TRONC.y + r * cos(theta))
			# Poids : ceux du corps tout en haut, puis le bassin, puis chaque cuisse de son côté (la
			# bande du milieu : les deux à moitié).
			var proche := plus_proche(p)
			var corps_proche := corps().poids_dico(proche)
			# Là où elle frôle le corps (derrière, sur les fesses), elle le suit comme une coque.
			var colle := _lisse(0.045, 0.02, corps().pos[proche].distance_to(p)) * derriere
			# Sur les côtés, un peu moins les cuisses : une jambe écartée ne relève pas la jupe.
			var t := _lisse(0.995, 0.9, y) * (0.85 + 0.15 * absf(cos(theta)))
			var s := _lisse(-0.08, 0.08, p.x)
			var jambes := {bassin: 1.0 - t, cuisse_g: t * s, cuisse_d: t * (1.0 - s)}
			var q := _quatre(_melange(corps_proche, jambes, _lisse(0.0, 0.06, y_haut - y) * (1.0 - colle)))
			var c := couleur_ourlet if u > 0.93 else TISSU
			m.ajouter(p, Vector3.UP, q[0], q[1], c)
	for k in anneaux:
		for j in n:
			var a := k * (n + 1) + j
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			var p := m.pos[a]
			var dehors := Vector3(p.x - AXE_TRONC.x, 0.0, p.z - AXE_TRONC.y)
			triangle(m, a, c, b, dehors)
			triangle(m, b, c, d, dehors)
	_coordonnees_cone(m, anneaux, n, y_haut)
	_normales_grille(m)
	return m


## Normales d'une grille (sans réunir les sommets du raccord, qui ont les mêmes positions).
static func _normales_grille(m: Maille) -> void:
	normales(m)


# ---------------------------------------------------------------------------------------
# Petites formes (boutons, nœuds)
# ---------------------------------------------------------------------------------------

## Un disque bombé (bouton) posé sur le corps en `centre`, tourné selon `normale`.
static func bouton(m: Maille, centre: Vector3, normale: Vector3, rayon: float, couleur: Color) -> void:
	var q := _quatre(corps().poids_dico(plus_proche(centre)))
	var n := normale.normalized()
	var a := n.cross(Vector3.UP).normalized() if absf(n.y) < 0.9 else n.cross(Vector3.RIGHT).normalized()
	var b := n.cross(a)
	var milieu := m.ajouter(centre + n * rayon * 0.45, n, q[0], q[1], couleur)
	var cotes := 10
	var debut := m.nb()
	for k in cotes:
		var ang := TAU * k / cotes
		var d := a * cos(ang) + b * sin(ang)
		m.ajouter(centre + d * rayon, (d * 0.6 + n).normalized(), q[0], q[1], couleur)
	for k in cotes:
		triangle(m, milieu, debut + k, debut + (k + 1) % cotes, n)


## Un petit nœud (deux ailes et un centre) en `centre`, à plat face à `normale`.
static func petit_noeud(m: Maille, centre: Vector3, normale: Vector3, taille: float, couleur: Color) -> void:
	var q := _quatre(corps().poids_dico(plus_proche(centre)))
	var n := normale.normalized()
	var a := Vector3.RIGHT
	var b := n.cross(a).normalized()
	for cote in [-1.0, 1.0]:
		var pts := [centre, centre + a * cote * taille + b * taille * 0.55, centre + a * cote * taille * 1.05 - b * taille * 0.5]
		var debut := m.nb()
		for p: Vector3 in pts:
			m.ajouter(p + n * taille * 0.15, n, q[0], q[1], couleur)
		triangle(m, debut, debut + 1, debut + 2, n)
	bouton(m, centre + n * taille * 0.12, n, taille * 0.3, couleur)


# ---------------------------------------------------------------------------------------
# Coordonnées des motifs
# ---------------------------------------------------------------------------------------

## UV en mètres du personnage fini : cylindres autour du tronc (couture au milieu du dos), des
## jambes (couture à l'intérieur) et des bras (couture dessous). `tronc_seul` : tout autour du tronc
## (jupes, robes).
static func coordonnees(m: Maille, tronc_seul := false) -> Maille:
	var tours := {}
	var partie := PackedInt32Array()
	partie.resize(m.nb())
	for i in m.nb():
		var p := m.pos[i]
		var u := 0.0
		var v := 0.0
		var tour := 0.0
		if not tronc_seul and p.y > 1.15 and absf(p.x) > 0.17:
			var dy := p.y - AXE_BRAS.x
			var dz := p.z - AXE_BRAS.y
			tour = _tour(RAYON_BRAS, ECHELLE_BRAS)
			u = atan2(dz, dy) / TAU * tour
			v = -(absf(p.x) - 0.15) * ECHELLE_BRAS
			partie[i] = 2
		elif not tronc_seul and p.y < 0.86 and absf(p.x) > 0.01:
			var cote := signf(p.x)
			var dx := (p.x - cote * AXE_JAMBE.x) * cote
			var dz := p.z - AXE_JAMBE.y
			tour = _tour(RAYON_JAMBE, ECHELLE_JAMBE)
			u = atan2(dz, dx) / TAU * tour * cote
			v = (p.y - 0.86) * ECHELLE_JAMBE
			partie[i] = 1
		else:
			tour = _tour(RAYON_TRONC, ECHELLE_TRONC)
			u = atan2(p.x - AXE_TRONC.x, p.z - AXE_TRONC.y) / TAU * tour
			v = (p.y - 1.0) * ECHELLE_TRONC
			partie[i] = 0
		tours[partie[i]] = tour
		m.uv[i] = Vector2(u, -v)
	# Raccord : un triangle à cheval sur la couture prend des copies décalées d'un tour.
	var copies := {}
	for t in range(0, m.idx.size(), 3):
		var tri := [m.idx[t], m.idx[t + 1], m.idx[t + 2]]
		var tour: float = tours.get(partie[tri[0]], 1.0)
		var umin := INF
		var umax := -INF
		for i in tri:
			umin = minf(umin, m.uv[i].x)
			umax = maxf(umax, m.uv[i].x)
		if umax - umin <= tour * 0.5:
			continue
		for k in 3:
			var i: int = tri[k]
			if m.uv[i].x < 0.0:
				if not copies.has(i):
					var c := m.copier(m, i)
					m.uv[c] = m.uv[i] + Vector2(tour, 0.0)
					copies[i] = c
				m.idx[t + k] = copies[i]
	return m


## Un tour du cylindre, arrondi à un nombre entier de motifs (pas de motif coupé à la couture).
static func _tour(rayon: float, echelle: float) -> float:
	return maxf(1.0, roundf(TAU * rayon * echelle * DENSITE)) / DENSITE


## La pose debout du personnage fini (Idle, corps chibi), pour déplier les jupes : la transformation
## (pose de l'os × pose de liaison, repère du squelette) de chaque liaison du Skin commun. Donnée par
## outils/preparer_personnage.gd avant de coudre ; vide : le repère de liaison (adulte), corrigé par
## les échelles moyennes ECHELLE_JUPE_*.
static var pose_debout: Array = []


## La pose debout du personnage fini (Idle, au début) : un personnage assemblé un instant sous
## `parent` (dans l'arbre), sans sa tenue gardée.
static func calculer_pose_debout(parent: Node) -> Array:
	var modele := ModelePersonnage.new()
	modele.porter_tenue_gardee = false
	parent.add_child(modele)
	await parent.get_tree().process_frame
	var p := modele.personnage
	var sq := p.squelette
	p.lecteur.play("Idle")
	p.lecteur.seek(0.0, true)
	p.lecteur.pause()
	var poses: Array = []
	sq.skeleton_updated.connect(func() -> void:
		if poses.is_empty():
			for i in sq.get_bone_count():
				poses.append(sq.get_bone_global_pose(i)), CONNECT_ONE_SHOT)
	for k in 30:
		if not poses.is_empty():
			break
		await parent.get_tree().process_frame
	var s := skin()
	var r: Array = []
	for b in s.get_bind_count():
		r.append((poses[sq.find_bone(s.get_bind_name(b))] as Transform3D) * s.get_bind_pose(b))
	modele.free()
	return r


## Un sommet de `m` dans la pose debout (repère du squelette).
static func _pose(m: Maille, i: int) -> Vector3:
	var r := Vector3.ZERO
	for k in 4:
		var w := m.pd[i * 4 + k]
		if w > 0.0:
			r += w * ((pose_debout[m.os[i * 4 + k]] as Transform3D) * m.pos[i])
	return r


## UV d'une jupe (anneaux de n + 1 sommets, le premier et le dernier confondus devant) : la jupe
## dépliée à plat comme un tissu coupé en cône (secteur de disque), telle qu'on la voit debout
## (bassin, cuisses écartées et raccourcies par le corps chibi). Une jupe qui s'évase plus vers le
## bas n'est pas un cône exact : le dépliage est conforme (les pois restent ronds, leur taille varie
## un peu) : φ (angle autour de la taille, le long de l'anneau) et t = ∫ ds / r le long de la pente
## (r : rayon de l'anneau) vont au point R (sin(c φ), cos(c φ)) du tissu, R = R0 exp(c t), avec
## c = sin β (β : demi-angle du cône moyen) ; pour un vrai cône, c'est le cône déplié. Le raccord
## est au milieu du dos.
static func _coordonnees_cone(m: Maille, anneaux: int, n: int, y_haut: float) -> void:
	var posee := not pose_debout.is_empty()
	var e_tour := ECHELLE_GLOBALE if posee else ECHELLE_JUPE_TOUR
	var e_pente := ECHELLE_GLOBALE if posee else ECHELLE_JUPE_PENTE
	var points := PackedVector3Array()
	points.resize(m.nb())
	for i in m.nb():
		points[i] = _pose(m, i) if posee else m.pos[i]
	# Par anneau : longueurs le long de l'anneau ; par colonne : longueur le long de la pente.
	var angles := PackedFloat32Array()
	angles.resize(m.nb())
	var pentes := PackedFloat32Array()
	pentes.resize(m.nb())
	var conformes := PackedFloat32Array()
	conformes.resize(m.nb())
	var rayons := PackedFloat32Array()
	for k in anneaux + 1:
		var debut := k * (n + 1)
		var longueurs := PackedFloat32Array([0.0])
		for j in n:
			longueurs.append(longueurs[j] + points[debut + j].distance_to(points[debut + j + 1]))
		rayons.append(longueurs[n] / TAU * e_tour)
		for j in n + 1:
			# φ = 0 devant ; le raccord (φ = ±π) au milieu du dos.
			var phi := TAU * longueurs[j] / longueurs[n]
			angles[debut + j] = phi if phi <= PI else phi - TAU
			if k > 0:
				var ds := points[debut + j].distance_to(points[debut - (n + 1) + j]) * e_pente
				pentes[debut + j] = pentes[debut - (n + 1) + j] + ds
				conformes[debut + j] = conformes[debut - (n + 1) + j] + ds / ((rayons[k] + rayons[k - 1]) * 0.5)
	var longueur := 0.0
	for j in n:
		longueur += pentes[anneaux * (n + 1) + j] / n
	var sin_beta := clampf((rayons[anneaux] - rayons[0]) / maxf(longueur, 0.001), 0.05, 1.0)
	var sommet := rayons[0] / sin_beta
	var tissu := func(phi: float, t: float) -> Vector2:
		var a := phi * sin_beta
		var d := sommet * exp(sin_beta * t)
		return Vector2(d * sin(a), d * cos(a) - sommet + (1.0 - y_haut) * ECHELLE_TRONC)
	var nb := m.nb()
	for i in nb:
		m.uv[i] = tissu.call(angles[i], conformes[i])
	# Les triangles à cheval sur le raccord du dos prennent des copies de leurs sommets de droite
	# (φ près de π), dépliées de l'autre côté (φ - 2π).
	var copies := {}
	for t in range(0, m.idx.size(), 3):
		var amin := INF
		var amax := -INF
		for k in 3:
			amin = minf(amin, angles[m.idx[t + k]])
			amax = maxf(amax, angles[m.idx[t + k]])
		if amax - amin <= PI:
			continue
		for k in 3:
			var i := m.idx[t + k]
			if angles[i] > 0.0:
				if not copies.has(i):
					copies[i] = m.copier(m, i)
					m.uv[copies[i]] = tissu.call(angles[i] - TAU, conformes[i])
				m.idx[t + k] = copies[i]


# ---------------------------------------------------------------------------------------
# Les pièces
# ---------------------------------------------------------------------------------------

## La pièce `id` (PIECES) : un ArrayMesh d'une surface (tissu), avec ses niveaux de détail.
static func construire(id: String) -> ArrayMesh:
	var morceaux: Array = []
	match id:
		"tshirt":
			morceaux.append(coordonnees(_haut(0.97, 0.32, 0.012, 0.0, 0.0)))
		"sweat":
			var m := coordonnees(_haut(0.95, 0.625, 0.017, 0.04, 0.04, COTES, 0.014))
			morceaux.append(m)
			# Poche kangourou.
			var poche := coque([sous(1.075), dessus(0.99), func(mm: Maille, i: int) -> float: return 0.085 - absf(mm.pos[i].x),
					func(mm: Maille, i: int) -> float: return mm.pos[i].z - 0.02],
					func(p: Vector3) -> float: return 0.024 + 0.014 * _lisse(1.15, 1.0, p.y), Color(0.93, 0.93, 0.93, 1.0))
			morceaux.append(coordonnees(poche))
		"pyjama_haut":
			morceaux.append(coordonnees(_haut(0.95, 0.6, 0.016, 0.03, 0.035, CLAIR, 0.01)))
			var col_pyjama := coque([sous(1.5), dessus(1.36), col(0.2), func(mm: Maille, i: int) -> float: return mm.pos[i].z - 0.0,
					func(mm: Maille, i: int) -> float: return 0.09 - absf(mm.pos[i].x)], 0.022, CREME)
			morceaux.append(coordonnees(col_pyjama))
			var b := Maille.new()
			for y in [1.3, 1.2, 1.1, 1.0]:
				var c := plus_proche(Vector3(0.0, y, 0.15))
				bouton(b, corps().pos[c] + corps().nor[c] * (0.019 + 0.01 * _lisse(1.15, 1.0, y)), corps().nor[c], 0.011, CREME)
			morceaux.append(b)
		"robe", "robe_ete":
			var ete := id == "robe_ete"
			var haut := coque([sous(1.5), dessus(1.0), col(0.12), bras_jusqua(0.28 if not ete else 0.235)],
					func(p: Vector3) -> float: return 0.012 + (0.012 * _lisse(0.19, 0.27, absf(p.x)) if p.y > 1.15 else 0.0),
					func(p: Vector3) -> Color: return (CLAIR if ete else COTES) if p.y < 1.045 else TISSU)
			morceaux.append(coordonnees(haut))
			var j := jupe(1.03, 0.64, 0.12 if not ete else 0.11, 0.016, 0 if not ete else 0, 0.0,
					CLAIR if not ete else TISSU)
			morceaux.append(j)
			morceaux.append(coordonnees(_culotte()))
			if not ete:
				var n := Maille.new()
				var c := plus_proche(Vector3(0.0, 1.02, -0.2))
				petit_noeud(n, corps().pos[c] + corps().nor[c] * 0.03, corps().nor[c], 0.045, CREME)
				morceaux.append(n)
			else:
				var n := Maille.new()
				var c := plus_proche(Vector3(0.0, 1.38, 0.2))
				petit_noeud(n, corps().pos[c] + corps().nor[c] * 0.02, corps().nor[c], 0.03, BLANC)
				morceaux.append(n)
		"jupe":
			# Plus épaisse derrière : le haut de la jupe (sur l'enveloppe du creux des reins) reste dessous.
			var ceinture := coque([sous(1.05), dessus(0.965)], func(p: Vector3) -> float: return lerpf(0.016, 0.026, _lisse(0.0, -0.08, p.z)), COTES)
			morceaux.append(coordonnees(ceinture))
			morceaux.append(jupe(1.0, 0.64, 0.1, 0.009, 16, 0.02))
			morceaux.append(coordonnees(_culotte()))
		"short":
			morceaux.append(coordonnees(coque([sous(1.03), dessus(0.69), sans_bras()],
					func(p: Vector3) -> float: return 0.008 + 0.016 * _lisse(0.86, 0.69, p.y) if p.y < 0.96 else 0.008,
					func(p: Vector3) -> Color: return COTES if p.y < 0.72 or p.y > 1.0 else TISSU)))
		"pyjama_bas":
			morceaux.append(coordonnees(coque([sous(1.03), dessus(0.115), sans_bras()],
					func(p: Vector3) -> float: return 0.008 + 0.016 * _lisse(0.96, 0.5, p.y),
					func(p: Vector3) -> Color: return CLAIR if p.y < 0.15 or p.y > 1.0 else TISSU)))
		"salopette":
			morceaux.append_array(_salopette())
		"baskets":
			morceaux.append(coordonnees(coque([sous(0.15)],
					func(p: Vector3) -> float: return lerpf(0.003, 0.012, _lisse(0.0, 0.03, p.y)),
					func(p: Vector3) -> Color:
						if p.y < 0.022:
							return BLANC
						if p.z > 0.1 and p.y < 0.06:
							return BLANC
						return COTES if p.y > 0.13 else TISSU)))
			var lacets := Maille.new()
			for k in 3:
				var c := plus_proche(Vector3(0.11, 0.085 - k * 0.018, 0.035 + k * 0.03))
				var c2 := plus_proche(Vector3(-0.11, 0.085 - k * 0.018, 0.035 + k * 0.03))
				bouton(lacets, corps().pos[c] + corps().nor[c] * 0.013, corps().nor[c], 0.011, BLANC)
				bouton(lacets, corps().pos[c2] + corps().nor[c2] * 0.013, corps().nor[c2], 0.011, BLANC)
			morceaux.append(lacets)
		"ballerines":
			morceaux.append(coordonnees(coque([func(mm: Maille, i: int) -> float:
						var p := mm.pos[i]
						return 0.045 + 0.035 * _lisse(0.03, 0.1, p.z) - p.y],
					func(p: Vector3) -> float: return lerpf(0.003, 0.009, _lisse(0.0, 0.03, p.y)),
					func(p: Vector3) -> Color: return COTES if p.y < 0.012 else TISSU)))
			var noeuds := Maille.new()
			for cote in [-1.0, 1.0]:
				var c := plus_proche(Vector3(cote * 0.11, 0.07, 0.1))
				petit_noeud(noeuds, corps().pos[c] + corps().nor[c] * 0.012, corps().nor[c], 0.022, TISSU)
			morceaux.append(noeuds)
		"maillot":
			# Une pièce sans manches : tout le tronc (il n'a pas de peau dessous), un liseré clair au col et aux
			# emmanchures, les jambes échancrées (plus haut sur les côtés), un petit nœud sur la poitrine.
			morceaux.append(coordonnees(coque([col(0.12), sans_bras(0.2),
					func(mm: Maille, i: int) -> float:
						var p := mm.pos[i]
						return p.y - (0.775 + 0.075 * _lisse(0.03, 0.15, absf(p.x)))],
					func(p: Vector3) -> float: return 0.006 + 0.004 * _lisse(1.2, 1.0, p.y),
					func(p: Vector3) -> Color:
						if p.y > 1.15 and absf(p.x) > 0.175:
							return CLAIR
						return CLAIR if p.y < 0.79 + 0.075 * _lisse(0.03, 0.15, absf(p.x)) else TISSU)))
			var n := Maille.new()
			var c := plus_proche(Vector3(0.0, 1.36, 0.2))
			petit_noeud(n, corps().pos[c] + corps().nor[c] * 0.016, corps().nor[c], 0.03, BLANC)
			morceaux.append(n)
		"short_bain":
			# Un short ample et court, une bande claire sur les côtés et une ceinture côtelée.
			morceaux.append(coordonnees(coque([sous(1.02), dessus(0.75), sans_bras()],
					func(p: Vector3) -> float: return 0.01 + 0.018 * _lisse(0.9, 0.75, p.y),
					func(p: Vector3) -> Color:
						if p.y > 0.985:
							return COTES
						return CLAIR if absf(p.x) > 0.13 and absf(p.z) < 0.03 else TISSU)))
		"tongs":
			# Une semelle sous le pied et une bride en V sur le dessus : la peau du pied se voit.
			morceaux.append(coordonnees(coque([sous(0.016)], 0.007, TISSU)))
			morceaux.append(coordonnees(coque([sous(0.075), func(mm: Maille, i: int) -> float:
						var p := mm.pos[i]
						return 0.012 - absf(p.z - 0.07 + 0.25 * absf(absf(p.x) - 0.11))],
					0.008, COTES)))
		_:
			push_warning("Pièce cousue inconnue : %s" % id)
			return null
	var tout := fusionner(morceaux)
	var tableaux := vers_tableaux(tout)
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	r.surface_set_name(0, PIECES[id]["emplacement"])
	return MasqueCorps.avec_lods(r)


## Un haut : tronc de y_bas au col, manches jusqu'à |x| = manches, écart `epaisseur`, bord côtelé
## en bas (hauteur `cotes_bas`) et aux poignets (largeur `cotes_poignets`).
## `ample` : écart de plus vers le bas du ventre (un sweat tombe droit, il ne colle pas aux hanches).
static func _haut(y_bas: float, manches: float, epaisseur: float, cotes_bas: float, cotes_poignets: float,
		nuance_cotes := COTES, ample := 0.0) -> Maille:
	return coque([dessus(y_bas), col(0.12), bras_jusqua(manches)],
			func(p: Vector3) -> float:
				var e := epaisseur + (0.012 if p.y < y_bas + cotes_bas else 0.0)
				return e + (ample * _lisse(1.15, 1.0, p.y) if absf(p.x) < 0.2 or p.y < 1.1 else 0.0),
			func(p: Vector3) -> Color:
				if p.y < 1.1 and p.y < y_bas + cotes_bas:
					return nuance_cotes
				if p.y > 1.15 and absf(p.x) > manches - cotes_poignets:
					return nuance_cotes
				return TISSU)


## La culotte sous les jupes et les robes (rien ne se voit entre les jambes).
static func _culotte() -> Maille:
	return coque([sous(0.985), dessus(0.745), sans_bras()], 0.003, COTES)


## La salopette : pantalon, bavette, bretelles, boutons et poche.
static func _salopette() -> Array:
	var r: Array = []
	var pantalon := coque([sous(1.065), dessus(0.115), sans_bras()],
			func(p: Vector3) -> float: return 0.02 + 0.008 * _lisse(0.86, 0.5, p.y),
			func(p: Vector3) -> Color: return CLAIR if p.y < 0.16 else TISSU)
	r.append(coordonnees(pantalon))
	var bavette := coque([sous(1.27), dessus(1.0), func(m: Maille, i: int) -> float: return 0.095 - absf(m.pos[i].x),
			func(m: Maille, i: int) -> float: return m.pos[i].z - 0.0], 0.024)
	r.append(coordonnees(bavette))
	var poche := coque([sous(1.2), dessus(1.11), func(m: Maille, i: int) -> float: return 0.05 - absf(m.pos[i].x),
			func(m: Maille, i: int) -> float: return m.pos[i].z - 0.0], 0.028, COTES)
	r.append(coordonnees(poche))
	for cote in [-1.0, 1.0]:
		var bretelle := coque([func(m: Maille, i: int) -> float: return 0.017 - absf(m.pos[i].x - cote * 0.072),
				func(m: Maille, i: int) -> float:
					var p := m.pos[i]
					return p.y - (1.25 if p.z > -0.01 else 1.03),
				col(0.3), sans_bras()], 0.026)
		r.append(coordonnees(bretelle))
		var c := plus_proche(Vector3(cote * 0.072, 1.255, 0.15))
		var b := Maille.new()
		bouton(b, corps().pos[c] + corps().nor[c] * 0.03, corps().nor[c], 0.014, DORE)
		r.append(b)
	return r
