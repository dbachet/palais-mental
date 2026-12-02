class_name MasqueCorps
extends RefCounted
## Découpe un maillage skinné pour n'en garder que la partie portée par certains os.
##
## Sert à ne garder du corps de base Quaternius (Superhero_Female_FullBody) que la tête et
## le cou : la tenue a son propre corps (bras, mains, jambes), et le corps nu en dessous
## traverserait les vêtements à chaque mouvement.
##
## Pourquoi par les poids d'os plutôt qu'un shader qui jette des fragments :
## - les poids disent exactement quelle partie suit la tête ou le cou, quelle que soit la pose ;
## - les triangles retirés ne coûtent plus rien (ni sommets, ni fragments, ni ombre) ;
## - aucun shader spécial : le matériau d'origine du pack reste utilisé tel quel.
## Le calcul est fait une fois, en ligne de commande (outils/preparer_personnage.gd),
## et le résultat est enregistré dans assets/quaternius/genere/.

## Os gardés par défaut : la tête et le cou.
const OS_TETE: PackedStringArray = ["Head", "neck_01"]


## Renvoie un nouveau maillage (une surface par surface d'origine) qui ne garde que les
## triangles dont au moins 2 sommets sur 3 ont un poids total ≥ `seuil` sur `os_gardes`.
## `skin` donne le nom de l'os de chaque index de ARRAY_BONES (les index du maillage sont
## ceux des liaisons du Skin, pas ceux du squelette). Les sommets inutilisés sont retirés.
## `garder_aussi` (facultatif) : position -> vrai pour garder aussi ce sommet.
## Avec `inverser`, garde au contraire tous les autres triangles (le complément exact).
## Les matériaux des surfaces ne sont pas copiés (on les reprend du modèle importé).
static func garder_os(maillage: Mesh, skin: Skin, os_gardes: PackedStringArray = OS_TETE,
		seuil := 0.5, inverser := false, garder_aussi := Callable()) -> ArrayMesh:
	# Index de liaison du Skin -> l'os fait-il partie des os gardés ?
	var liaison_gardee := PackedByteArray()
	liaison_gardee.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		liaison_gardee[i] = 1 if String(skin.get_bind_name(i)) in os_gardes else 0
	var resultat := ArrayMesh.new()
	for s in maillage.get_surface_count():
		var tableaux := maillage.surface_get_arrays(s)
		var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		var nb_sommets := sommets.size()
		var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
		var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
		var par_sommet := os.size() / nb_sommets  # 4 ou 8 influences par sommet
		# 1. Quels sommets suivent surtout les os gardés ?
		var sommet_garde := PackedByteArray()
		sommet_garde.resize(nb_sommets)
		for v in nb_sommets:
			var total := 0.0
			for k in par_sommet:
				var i := v * par_sommet + k
				if poids[i] > 0.0 and liaison_gardee[os[i]] == 1:
					total += poids[i]
			sommet_garde[v] = 1 if total >= seuil or (garder_aussi.is_valid() and garder_aussi.call(sommets[v])) else 0
		# 2. Triangles gardés, avec renumérotation compacte des sommets.
		var index: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
		var nouveau_numero := PackedInt32Array()
		nouveau_numero.resize(nb_sommets)
		nouveau_numero.fill(-1)
		var anciens := PackedInt32Array()  # anciens numéros, dans l'ordre des nouveaux
		var nouveaux_index := PackedInt32Array()
		for t in range(0, index.size(), 3):
			var a := index[t]
			var b := index[t + 1]
			var c := index[t + 2]
			if (sommet_garde[a] + sommet_garde[b] + sommet_garde[c] >= 2) == inverser:
				continue
			for v in [a, b, c]:
				if nouveau_numero[v] == -1:
					nouveau_numero[v] = anciens.size()
					anciens.append(v)
				nouveaux_index.append(nouveau_numero[v])
		if nouveaux_index.is_empty():
			continue
		# 3. Copie des tableaux par sommet (les tableaux « custom » du pack ne servent pas).
		var nouveaux := []
		nouveaux.resize(Mesh.ARRAY_MAX)
		for type in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR,
				Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			if tableaux[type] != null:
				nouveaux[type] = _extraire(tableaux[type], anciens, nb_sommets)
		nouveaux[Mesh.ARRAY_INDEX] = nouveaux_index
		var drapeaux := 0
		if par_sommet == 8:
			drapeaux = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, nouveaux, [], {}, drapeaux)
		resultat.surface_set_name(resultat.get_surface_count() - 1, maillage.surface_get_name(s))
	return resultat


## Copie du maillage avec des niveaux de détail (LOD) générés comme à l'import d'un glTF :
## de loin, Godot dessine automatiquement une version allégée (moins de triangles).
static func avec_lods(maillage: ArrayMesh) -> ArrayMesh:
	var importeur := ImporterMesh.new()
	for s in maillage.get_surface_count():
		importeur.add_surface(Mesh.PRIMITIVE_TRIANGLES, maillage.surface_get_arrays(s), [], {}, null,
				maillage.surface_get_name(s), maillage.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	# Angles par défaut de l'import de scènes de Godot.
	importeur.generate_lods(60.0, 25.0, [])
	return importeur.get_mesh()


## Fusionne plusieurs surfaces (tableaux de surface_get_arrays, même Skin) en une : les sommets
## à la suite, les index décalés. Seuls les tableaux présents dans toutes les surfaces sont gardés.
static func fusionner_tableaux(liste: Array) -> Array:
	var resultat := []
	resultat.resize(Mesh.ARRAY_MAX)
	if liste.is_empty():
		return resultat
	var types := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR,
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
	types = types.filter(func(t: int) -> bool: return liste.all(func(a: Array) -> bool: return a[t] != null))
	var index := PackedInt32Array()
	var decalage := 0
	for a: Array in liste:
		for t in types:
			if resultat[t] == null:
				resultat[t] = a[t].duplicate()
			else:
				resultat[t].append_array(a[t])
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(i + decalage)
		decalage += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	resultat[Mesh.ARRAY_INDEX] = index
	return resultat


## Nombre total de triangles d'un maillage (toutes surfaces).
static func nombre_triangles(maillage: Mesh) -> int:
	var total := 0
	for s in maillage.get_surface_count():
		var n: int = maillage.surface_get_array_index_len(s)
		total += (n if n > 0 else maillage.surface_get_array_len(s)) / 3
	return total


## Copie les éléments des sommets `anciens` (dans cet ordre) d'un tableau par sommet,
## qu'il ait un élément par sommet (Vector3, Color…) ou plusieurs (tangentes, os, poids).
static func _extraire(source: Variant, anciens: PackedInt32Array, nb_sommets: int) -> Variant:
	var largeur: int = source.size() / nb_sommets
	var sortie: Variant = source.duplicate()
	sortie.resize(anciens.size() * largeur)
	for n in anciens.size():
		var depart := anciens[n] * largeur
		for k in largeur:
			sortie[n * largeur + k] = source[depart + k]
	return sortie
