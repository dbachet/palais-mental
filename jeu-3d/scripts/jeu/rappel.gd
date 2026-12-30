class_name SeRappeler
extends Node3D
## Le mode « Interrogation » dans une maison (étape 5, d'abord appelé « Se rappeler » ; renommé après le retour de
## Damien sur l'iPad ; PLAN §3, « Révision : Se rappeler » de l'app web, js/revision.js, et, depuis
## l'étape 5b, la dictée des mots de js/app.js, avec sa barre de temps depuis déc. 2026 : ChronoDictee). Le nom interne (SeRappeler,
## rappel.gd, mode « rappel ») reste, pour ne rien casser.
## Comme dans la pièce de l'app web (renderPieceSession()), les objets sont là : chaque cachette
## porte le même objet qu'en « Apprendre » (ObjetsATrouver, écrit dans la sauvegarde), point
## d'appui de la mémoire. Un repère d'état l'accompagne : à faire, un halo doux qui respire (un
## point au-dessus et un cercle dessous) ; « à revoir » (boîte 1), orange ; réussi, une coche verte ;
## raté pendant la session, orange (plus à toucher). La joueuse touche l'objet (ou « M'interroger »
## à 2 m ou moins) : la scène principale fige le monde et ouvre la carte d'interrogation
## (CarteRappel) ; elle répond, la boîte change tout de suite (verdict()).
##
## Une session = les éléments d'une pièce (12 au plus) ; une liste de plus de 12 éléments se fait
## en deux paquets, comme les étages de l'app web (ouvrirPaquet()) : la 2e pièce n'étant pas encore
## construite, le 2e paquet reprend les mêmes cachettes. Quand tout est fait : la fin
## (terminer()), avec les points, le niveau, les étoiles, le meuble offert, le coffre rare.
## « M'interroger sur ceux-là » : seulement les éléments à revoir (partiel) ; une révision n'y change pas
## de niveau, une liste de mots si (startInterrogationOnWords() de l'app web).
## Mots et langue : chaque réponse est notée (essais, réussites : « à revoir » sous 80 %), chaque mot
## juste rapporte starsPerWord(), et un paquet sans faute (5 mots au moins) le bonus et un coffre rare.
##
## Types de listes (PLAN, Journal, « Types de listes : Questions, QCM, Relier ») : une liste « QCM »,
## « Relier les réponses » ou « QCM + relier » (PartieCartes.exercice_de()) pose ses questions avec
## EcranExercice au lieu de « Je savais / À revoir » : QCM, un objet = une carte ;
## relier, une manche de 3 à 5 questions pas encore faites du paquet (manche_relier()) ; mixte, en
## alternance (un QCM, puis une manche de relier tant qu'il reste 3 questions). Juste = 1 point, faux
## = 0 ; la boîte monte au plus à « ça vient » (BOITE_MAX_QCM). Les leçons gardent leur carte
## (indice, « Voir le cours », 0 / ½ / 1). Le niveau suit la même règle (80 % des points).
## Propositions entre crochets : un bloc « [ … ] » + questions se relie par manches de 5 au plus face à
## ses propositions (_manche_propositions()) ; en QCM + relier, une ligne « [ … ] question : réponse »
## (ou un bloc d'une question) est un QCM, un bloc de plusieurs questions un relier.
##
## Budget (PLAN §7) : les objets en un maillage, tous les points en un MultiMesh, tous les cercles
## en un autre.

signal compteur_change(faits: int, total: int)

## Distance (m, à plat) en dessous de laquelle « M'interroger » apparaît (comme Decouvrir.PORTEE).
const PORTEE := 2.0
const TEXTURE_COCHE := preload("res://assets/kenney/ui-pack/icon_checkmark.png")
const SHADER_POINT := preload("res://scripts/jeu/repere_point.gdshader")
const SHADER_CERCLE := preload("res://scripts/jeu/repere_cercle.gdshader")
## Couleurs des repères : à faire, à revoir (orange), réussi (éteint : la coche suffit), raté
## pendant la session (orange, un peu plus pâle : il est à revoir, mais ne se touche plus).
const COULEUR_A_FAIRE := Color(1.0, 0.82, 0.92, 0.95)
const COULEUR_A_REVOIR := Color(1.0, 0.55, 0.12, 1.0)
const COULEUR_FAIT := Color(1.0, 1.0, 1.0, 0.0)
const COULEUR_RATE := Color(1.0, 0.55, 0.12, 0.6)
## Hauteur du point lumineux au-dessus du haut de l'objet.
const HAUTEUR_POINT := 0.16

var numero := 0
var liste: Dictionary = {}
var interieur: Interieur
## Les paquets (un par pièce) : indices dans liste.items, dans l'ordre du texte.
var paquets: Array = []
var paquet := 0
## Une entrée par cachette du paquet : { cachette, nom, position (base de l'objet), centre (de
## l'objet), hauteur, objet (identifiant Food Kit), elements: [indices], zone: Area3D, coche: Sprite3D }.
var cachettes: Array[Dictionary] = []
## Objet de chaque élément (indice dans liste.items -> identifiant Food Kit), comme Decouvrir.objets.
var objets: Array[String] = []
## Éléments faits pendant la session : indice -> points (1, 0,5 ou 0).
var faits := {}
## Session (S de js/revision.js) : points, total, à retravailler (indices), partielle ?
var points := 0.0
var total := 0
var justes := 0
var a_revoir: Array = []
var partiel := false
var niveau_depart := 0
var niveau_max := 0
var devenue_ninja := false
## Étoiles gagnées pendant la session (mots : à chaque mot su).
var etoiles_gagnees := 0
var finie := false
## Le résultat de terminer() (pour l'écran de fin).
var resultat := {}
## Hasard des lettres montrées (createWordPattern() : le bloc caché commence au hasard).
var alea := RandomNumberGenerator.new()
## Interrogation complète (mots : tout au niveau Ninja, 2 + niveau étoiles par mot, 80 % : Ninja).
## Le jeu ne la propose pas encore devant la porte ; les règles sont prêtes (ReglesRappel).
var complet := false
## Mots et langue : la réponse de chaque élément raté { saisie, attendu, motif } (pour la fin).
var reponses := {}
## Mots et langue : bonus des paquets sans faute, et coffres rares ouverts pendant la session.
var bonus_sans_faute := 0
var coffres: Array = []
## L'exercice de la session (PartieCartes.exercice_de() : « questions », « qcm », « paires », « mixte »)
## et, en mixte, le dernier joué (« qcm » ou « paires »).
var exercice := PartieCartes.EXERCICE_QUESTIONS
var dernier_exercice := ""

var _points: MultiMeshInstance3D
var _cercles: MultiMeshInstance3D
## Les objets du paquet (un seul maillage, refait à chaque paquet).
var _objets: MeshInstance3D
var _zones: Array[Area3D] = []
var _coches: Array[Sprite3D] = []


## Prépare la session dans la maison `n` (liste lue par l'autoload Listes) ; `ids` : seulement ces
## éléments (« M'interroger sur ceux-là », session partielle).
static func creer(piece: Interieur, n: int, l: Dictionary, ids: Array = []) -> SeRappeler:
	var r := SeRappeler.new()
	r.name = "SeRappeler"
	r.numero = n
	r.liste = l
	r.interieur = piece
	r.partiel = not ids.is_empty()
	r.niveau_depart = Listes.niveau(n)
	r.niveau_max = Listes.niveau_max(n)
	r.alea.randomize()
	r.exercice = PartieCartes.exercice_de(l)
	r._preparer_paquets(ids)
	r._lire_objets()
	r._construire_reperes()
	r._ouvrir_paquet(0)
	return r


func type_liste() -> String:
	return str(liste.get("type", ""))


func total_paquet() -> int:
	return paquets[paquet].size() if paquet < paquets.size() else 0


func faits_paquet() -> int:
	var n := 0
	if paquet < paquets.size():
		for i: int in paquets[paquet]:
			if faits.has(i):
				n += 1
	return n


func paquet_fait() -> bool:
	return total_paquet() > 0 and faits_paquet() >= total_paquet()


func id_de(i: int) -> int:
	return int(liste["elements"][i]["id"])


func boite_de(i: int) -> int:
	return Listes.boite(numero, id_de(i))


# --- Paquets et repères -------------------------------------------------------------

## L'objet de chaque élément : le même qu'en « Apprendre » (Sauvegarde.objets_de, écrit une fois).
func _lire_objets() -> void:
	var elements: Array = liste.get("elements", [])
	var ids: Array = []
	for e: Dictionary in elements:
		ids.append(int(e["id"]))
	var par_id := Sauvegarde.objets_de(numero, ids, ObjetsATrouver.catalogue())
	objets.clear()
	for e: Dictionary in elements:
		objets.append(par_id[int(e["id"])])


## paquetsDe() : un paquet par pièce (cachettes 0 à 11, puis 12 à 23), dans l'ordre du texte.
func _preparer_paquets(ids: Array) -> void:
	var par_piece := {}
	var elements: Array = liste.get("elements", [])
	for i in elements.size():
		if not ids.is_empty() and not ids.has(int(elements[i]["id"])):
			continue
		var piece := int(elements[i]["cachette"]) / Reglages.CACHETTES_PAR_PIECE
		if not par_piece.has(piece):
			par_piece[piece] = []
		par_piece[piece].append(i)
	var pieces := par_piece.keys()
	pieces.sort()
	paquets = []
	for p in pieces:
		paquets.append(par_piece[p])


func _construire_reperes() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere_point := ShaderMaterial.new()
	matiere_point.shader = SHADER_POINT
	matiere_point.render_priority = 10
	quad.material = matiere_point
	_points = MultiMeshInstance3D.new()
	_points.name = "Points"
	_points.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_points.multimesh = _multimesh(quad)
	add_child(_points)
	var disque := QuadMesh.new()
	disque.size = Vector2(0.62, 0.62)
	disque.orientation = PlaneMesh.FACE_Y
	var matiere_cercle := ShaderMaterial.new()
	matiere_cercle.shader = SHADER_CERCLE
	disque.material = matiere_cercle
	_cercles = MultiMeshInstance3D.new()
	_cercles.name = "Cercles"
	_cercles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cercles.multimesh = _multimesh(disque)
	add_child(_cercles)


func _multimesh(maillage: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maillage
	return mm


## Les cachettes du paquet `p` : repères, zones à toucher, coches.
func _ouvrir_paquet(p: int) -> void:
	paquet = p
	for z in _zones:
		z.queue_free()
	for c in _coches:
		c.queue_free()
	_zones.clear()
	_coches.clear()
	cachettes.clear()
	if p >= paquets.size():
		return
	var par_cachette := {}
	for i: int in paquets[p]:
		var c := int(liste["elements"][i]["cachette"]) % Reglages.CACHETTES_PAR_PIECE
		if c >= interieur.cachettes.size():
			continue
		if not par_cachette.has(c):
			par_cachette[c] = []
		par_cachette[c].append(i)
	var numeros := par_cachette.keys()
	numeros.sort()
	for c: int in numeros:
		var info: Dictionary = interieur.cachettes[c]
		var base: Vector3 = info["position"]
		# L'objet de la cachette : celui de son premier élément du paquet (pour une liste de 12
		# éléments au plus, exactement celui d'« Apprendre »).
		var objet := objets[par_cachette[c][0]]
		var hauteur := ObjetsATrouver.hauteur(objet)
		cachettes.append({"cachette": c, "nom": info["nom"], "position": base, "centre": base + Vector3(0, hauteur * 0.5, 0),
				"hauteur": hauteur, "objet": objet, "elements": par_cachette[c]})
	if is_instance_valid(_objets):
		remove_child(_objets)
		_objets.queue_free()
	_objets = ObjetsATrouver.instance(cachettes)
	if _objets:
		add_child(_objets)
	_points.multimesh.instance_count = cachettes.size()
	_cercles.multimesh.instance_count = cachettes.size()
	for k in cachettes.size():
		var c := cachettes[k]
		var base: Vector3 = c["position"]
		var haut := base + Vector3(0, float(c["hauteur"]), 0)
		_points.multimesh.set_instance_transform(k, Transform3D(Basis(), haut + Vector3(0, HAUTEUR_POINT, 0)))
		_cercles.multimesh.set_instance_transform(k, Transform3D(Basis(), base + Vector3(0, 0.015, 0)))
		var zone := Area3D.new()
		zone.name = "Repere%d" % k
		zone.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = false
		zone.set_meta("cachette", k)
		var forme := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = maxf(0.3, float(c["hauteur"]) * 0.75)
		forme.shape = sphere
		zone.add_child(forme)
		zone.position = c["centre"]
		add_child(zone)
		_zones.append(zone)
		c["zone"] = zone
		var coche := Sprite3D.new()
		coche.name = "Coche%d" % k
		coche.texture = TEXTURE_COCHE
		coche.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		coche.pixel_size = 0.16 / TEXTURE_COCHE.get_width()
		coche.shaded = false
		coche.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		coche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coche.position = haut + Vector3(0, 0.14, 0)
		coche.visible = false
		add_child(coche)
		_coches.append(coche)
		c["coche"] = coche
	_mettre_a_jour_reperes()
	compteur_change.emit(faits_paquet(), total_paquet())


## L'état d'une cachette (comme renderPieceSession() en interrogation) : "a_faire", "a_revoir" (un
## élément à faire est « à revoir »), "reussi" (tous ses éléments faits et sus), "rate" (tous
## faits, au moins un raté).
func etat_cachette(k: int) -> String:
	var a_faire := false
	var orange := false
	var tout_su := true
	for i: int in cachettes[k]["elements"]:
		if faits.has(i):
			tout_su = tout_su and float(faits[i]) >= 1.0
			continue
		a_faire = true
		if Listes.est_a_revoir(numero, id_de(i)):
			orange = true
	if not a_faire:
		return "reussi" if tout_su else "rate"
	return "a_revoir" if orange else "a_faire"


## Vrai si tous les éléments de la cachette `k` sont faits (réussis ou ratés) : elle ne se touche plus.
func est_faite(k: int) -> bool:
	var etat := etat_cachette(k)
	return etat == "reussi" or etat == "rate"


## La couleur du repère de la cachette `k` (pour les tests et les captures).
func couleur_repere(k: int) -> Color:
	return cachettes[k].get("couleur", Color.TRANSPARENT)


## Le maillage des objets du paquet (pour les tests), ou null.
func maillage_objets() -> MeshInstance3D:
	return _objets if is_instance_valid(_objets) else null


func _mettre_a_jour_reperes() -> void:
	for k in cachettes.size():
		var etat := etat_cachette(k)
		var couleur := COULEUR_A_FAIRE
		match etat:
			"reussi":
				couleur = COULEUR_FAIT
			"rate":
				couleur = COULEUR_RATE
			"a_revoir":
				couleur = COULEUR_A_REVOIR
		cachettes[k]["couleur"] = couleur
		_points.multimesh.set_instance_color(k, couleur)
		_cercles.multimesh.set_instance_color(k, couleur)
		(cachettes[k]["coche"] as Sprite3D).visible = etat == "reussi"


# --- Ce qui est proche -----------------------------------------------------------------

## La cachette à se rappeler la plus proche de `p` (à plat), à moins de `portee`, qui a encore un
## élément à faire : { "type": "rappel", "indice", "distance" }, ou {}.
func cible_proche(p: Vector3, portee := PORTEE, devant := Vector3.ZERO) -> Dictionary:
	var meilleure := {}
	var meilleur_score := INF
	for k in cachettes.size():
		if est_faite(k):
			continue
		var cible: Vector3 = cachettes[k]["centre"]
		var d := Vector2(p.x, p.z).distance_to(Vector2(cible.x, cible.z))
		if d >= portee:
			continue
		var score := d
		if devant != Vector3.ZERO and d > 0.01:
			var vers := Vector2(cible.x - p.x, cible.z - p.z).normalized()
			score = d * (1.25 - 0.5 * maxf(0.0, vers.dot(Vector2(devant.x, devant.z).normalized())))
		if score < meilleur_score:
			meilleur_score = score
			meilleure = {"type": "rappel", "indice": k, "distance": d}
	return meilleure


## Les cibles à toucher (cachettes qui ont encore un élément à faire), pour la sélection en
## espace écran : [{ "type": "cachette", "indice", "position" }].
func cibles() -> Array:
	var resultat: Array = []
	for k in cachettes.size():
		if not est_faite(k):
			resultat.append({"type": "cachette", "indice": k, "position": cachettes[k]["centre"]})
	return resultat


## L'élément à se rappeler sur la cachette `k` : le premier pas encore fait, ou -1.
func element_a_montrer(k: int) -> int:
	if k < 0 or k >= cachettes.size():
		return -1
	for i: int in cachettes[k]["elements"]:
		if not faits.has(i):
			return i
	return -1


## Le mot à écrire de l'élément `i` (la traduction pour une liste de langue).
func mot_a_ecrire(i: int) -> String:
	return mot_de(liste, i)


## Le mot à écrire de l'élément `i` de la liste `l` (lot 12 : l'enquête de l'école s'en sert aussi).
static func mot_de(l: Dictionary, i: int) -> String:
	var item: Dictionary = l["items"][i]
	return str(item.get("vers", "")) if str(l.get("type", "")) == "langue" else str(item.get("mot", ""))


## Les cases de la dictée (createWordPattern()) pour l'élément `i`, au niveau de la session.
## Il porte aussi de quoi écrire la ligne du niveau : niveau, niveau_max, complet, etoiles (par mot).
func motif(i: int) -> Dictionary:
	return motif_de(mot_a_ecrire(i), niveau_depart, niveau_max, alea, complet)


## Les cases de la dictée du mot `mot`, au niveau `niveau` (lot 12 : partagé avec l'enquête).
static func motif_de(mot: String, niveau: int, maximum: int, hasard: RandomNumberGenerator, entier := false) -> Dictionary:
	var m := ReglesRappel.motif_mot(mot, niveau, maximum, hasard, entier)
	m["niveau"] = niveau
	m["niveau_max"] = maximum
	m["complet"] = entier
	m["etoiles"] = ReglesRappel.etoiles_par_mot(niveau, entier)
	return m


# --- Exercice choisi : QCM, relier ----------------------------------------------------------

## Vrai si l'élément `i` est une question (pas une leçon).
func est_question(i: int) -> bool:
	return liste["items"][i].get("kind") != "lecon"


## Comment se joue l'élément `i` : « carte » (la carte d'Interrogation : questions, leçons, mots),
## « qcm » ou « paires ».
func exercice_pour(i: int) -> String:
	if type_liste() != "revision" or not est_question(i):
		return "carte"
	match exercice:
		PartieCartes.QCM, PartieCartes.PAIRES:
			return exercice
		PartieCartes.EXERCICE_MIXTE:
			# Propositions entre crochets : une ligne « [ … ] question : réponse », ou un bloc d'une seule
			# question, donne un QCM ; un bloc de propositions et plusieurs questions, une manche de relier.
			if PartieCartes.a_propositions(liste["items"][i]):
				return PartieCartes.PAIRES if groupe(i).size() > 1 else PartieCartes.QCM
			if dernier_exercice == PartieCartes.QCM and questions_a_faire(i).filter(func(j: int) -> bool:
					return not PartieCartes.a_propositions(liste["items"][j])).size() >= Reglages.CARTES_MIN_PAIRES:
				return PartieCartes.PAIRES
			return PartieCartes.QCM
	return "carte"


## Les questions pas encore faites du paquet, en commençant par `i` puis dans l'ordre des cachettes.
func questions_a_faire(i: int) -> Array:
	var ordre: Array = paquets[paquet] if paquet < paquets.size() else []
	var depart := maxi(0, ordre.find(i))
	var r: Array = []
	for k in ordre.size():
		var j: int = ordre[(depart + k) % ordre.size()]
		if not faits.has(j) and est_question(j):
			r.append(j)
	return r


## La manche de relier ouverte depuis l'élément `i` : { ids (identifiants, `i` en premier), comptees
## (ceux qui seront notés) }. Elle prend `i` et les questions suivantes pas encore faites, en manches
## de tailles voisines (splitRounds() : 12 questions = 4 + 4 + 4, 5 au plus) ; s'il en reste moins
## de 3, d'autres questions de la liste (déjà faites) complètent la manche sans être notées.
func manche_relier(i: int) -> Dictionary:
	var items: Array = liste["items"]
	if PartieCartes.a_propositions(items[i]):
		return _manche_propositions(i)
	# Sans propositions : les questions sans crochets seulement (les autres ont leurs manches).
	var a_faire := questions_a_faire(i).filter(func(j: int) -> bool: return not PartieCartes.a_propositions(items[j]))
	var taille := a_faire.size()
	if taille > Reglages.PAIRES_PAR_MANCHE:
		taille = ceili(taille / ceilf(taille / float(Reglages.PAIRES_PAR_MANCHE)))
	var ids: Array = []
	for j: int in a_faire.slice(0, taille):
		ids.append(id_de(j))
	var comptees := ids.duplicate()
	var reponses_prises := {}
	for id in ids:
		reponses_prises[PartieCartes.cle_choix(str(liste["items"][indice_de(id)].get("a", "")))] = true
	var sans_crochets := PartieCartes.cartes_de(liste).filter(func(c: Dictionary) -> bool: return not PartieCartes.a_propositions(c))
	for c: Dictionary in sans_crochets + PartieCartes.cartes_de(liste):
		if ids.size() >= Reglages.CARTES_MIN_PAIRES:
			break
		var cle := PartieCartes.cle_choix(c["a"])
		if not ids.has(int(c["id"])) and not reponses_prises.has(cle):
			ids.append(int(c["id"]))
			reponses_prises[cle] = true
	for c: Dictionary in PartieCartes.cartes_de(liste):
		if ids.size() >= Reglages.CARTES_MIN_PAIRES:
			break
		if not ids.has(int(c["id"])):
			ids.append(int(c["id"]))
	return {"ids": ids, "comptees": comptees}


## Les questions de la liste reliées avec l'élément `i` (PartieCartes.meme_groupe() : le même bloc de
## propositions), dans l'ordre du texte ; [i] pour une ligne de QCM ; [] sans propositions.
func groupe(i: int) -> Array:
	var items: Array = liste["items"]
	if not PartieCartes.a_propositions(items[i]):
		return []
	var r: Array = []
	for j in items.size():
		if j == i or PartieCartes.meme_groupe(items[i], items[j]):
			r.append(j)
	return r


## Une manche de relier avec les propositions du bloc de l'élément `i` : `i` puis les questions du même
## bloc pas encore faites du paquet (5 au plus par manche, de tailles voisines : 8 = 4 + 4) ; la colonne
## de droite est celle des propositions (PartieCartes.reponses_manche), qui servent plusieurs fois. Pas
## de question ajoutée pour compléter : toutes sont notées.
func _manche_propositions(i: int) -> Dictionary:
	var du_groupe := groupe(i)
	var a_faire := questions_a_faire(i).filter(func(j: int) -> bool: return du_groupe.has(j))
	var taille := a_faire.size()
	if taille > Reglages.PAIRES_PAR_MANCHE:
		taille = ceili(taille / ceilf(taille / float(Reglages.PAIRES_PAR_MANCHE)))
	var ids: Array = []
	for j: int in a_faire.slice(0, maxi(1, taille)):
		ids.append(id_de(j))
	return {"ids": ids, "comptees": ids.duplicate()}


## L'indice (dans liste.items) de l'élément d'identifiant `id`, ou -1.
func indice_de(id: int) -> int:
	var elements: Array = liste.get("elements", [])
	for k in elements.size():
		if int(elements[k]["id"]) == id:
			return k
	return -1


## Les réponses d'un QCM ou d'une manche de relier (`resultats` : identifiant -> juste du premier coup),
## pour les éléments `comptees` : 1 point ou 0, boîte au plus à « ça vient ». Renvoie le nombre noté.
func verdict_exercice(jeu: String, resultats: Dictionary, comptees: Array) -> int:
	var n := 0
	for id in comptees:
		var i := indice_de(int(id))
		if i < 0 or not resultats.has(int(id)):
			continue
		if not verdict(i, 1.0 if resultats[int(id)] else 0.0, {}, Reglages.BOITE_MAX_QCM).is_empty():
			n += 1
	dernier_exercice = jeu
	return n


# --- Verdict ------------------------------------------------------------------------------

## verdict() : `points` (1, 0,5 ou 0) pour l'élément `i` (révision : son auto-évaluation ; mots et
## langue : 1 si la dictée est juste, sinon 0, avec `reponse` = { saisie, attendu, motif }). La boîte
## change (et, pour un mot, ses essais) et la sauvegarde est écrite tout de suite.
## Renvoie { boite, etoiles (gagnées tout de suite) } ou {}.
func verdict(i: int, pts: float, reponse: Dictionary = {}, boite_max := Reglages.BOITE_MAITRISEE) -> Dictionary:
	if faits.has(i) or finie:
		return {}
	var note := noter(numero, id_de(i), type_liste(), pts, niveau_depart, complet, boite_max)
	var boite: int = note["boite"]
	var gain: int = note["etoiles"]
	if note["ninja"]:
		devenue_ninja = true
	points += pts
	total += 1
	if pts >= 1.0:
		justes += 1
		etoiles_gagnees += gain
	else:
		a_revoir.append(i)
		if not reponse.is_empty():
			reponses[i] = reponse
	faits[i] = pts
	if type_liste() != "revision" and paquet_fait():
		_fin_paquet_mots()
	_mettre_a_jour_reperes()
	compteur_change.emit(faits_paquet(), total_paquet())
	return {"boite": boite, "etoiles": gain}


## La réponse `pts` à l'élément `id` de la liste de la maison `n` (de type `type`) : sa boîte change
## (Ninja quand toute la liste y arrive), un mot note son essai, et un mot juste rapporte tout de suite
## starsPerWord() (1 étoile, plus le niveau de la liste). Tout est écrit tout de suite. Partagé avec
## l'enquête de l'école (lot 12), pour que les règles soient les mêmes partout.
## `boite_max` : BOITE_MAX_QCM pour une réponse choisie (QCM, relier).
## Renvoie { boite, ninja (la liste vient de passer Ninja), etoiles (gagnées) }.
static func noter(n: int, id: int, type: String, pts: float, niveau: int, entier := false, boite_max := Reglages.BOITE_MAITRISEE) -> Dictionary:
	var boite := ReglesRappel.boite_apres_verdict(Listes.boite(n, id), pts, boite_max)
	var ninja := Listes.regler_boite(n, id, boite)
	var gain := 0
	if type != "revision":
		Listes.noter_mot(n, id, pts >= 1.0)
		if pts >= 1.0:
			gain = ReglesRappel.etoiles_par_mot(niveau, entier)
			Sauvegarde.ajouter_etoiles(gain)
	return {"boite": boite, "ninja": ninja, "etoiles": gain}


## finishInterrogationLevel() : un paquet de mots sans faute (5 mots au moins) donne
## bonusSansFaute + niveau étoiles et un coffre rare.
func _fin_paquet_mots() -> void:
	var justes_paquet := 0
	for i: int in paquets[paquet]:
		if float(faits.get(i, 0.0)) >= 1.0:
			justes_paquet += 1
	var bonus := ReglesRappel.bonus_sans_faute(justes_paquet, total_paquet(), niveau_depart)
	if bonus <= 0:
		return
	bonus_sans_faute += bonus
	etoiles_gagnees += bonus
	Sauvegarde.ajouter_etoiles(bonus)
	var c: Dictionary = Sauvegarde.ouvrir_coffre_rare()
	etoiles_gagnees += int(c["etoiles"])
	coffres.append(c)


## paquetFini() : passe au paquet suivant s'il y en a un. Vrai si un nouveau paquet commence.
func paquet_suivant() -> bool:
	if paquet + 1 < paquets.size():
		_ouvrir_paquet(paquet + 1)
		return true
	return false


func tout_fait() -> bool:
	return paquet_fait() and paquet + 1 >= paquets.size()


## finRappel() / showResultsScreen() : étoiles, niveau (révision : 80 % sur toute la liste, jamais
## en session partielle ; mots : 80 % de la session, même partielle), meuble offert pour un niveau
## gagné, coffre rare pour Ninja (et, pour les mots, pour chaque paquet sans faute, déjà ouvert).
## Tout est sauvegardé. Renvoie le résultat pour l'écran de fin :
## { type, points, total, etoiles, monte, ninja, devenue_ninja, ligne_niveau, sous_titre, meuble,
##   coffres: [{ etoiles, objet }], coffre (le premier, ou {}), a_retravailler: [textes], parfait, partiel }.
func terminer() -> Dictionary:
	if finie:
		return resultat
	finie = true
	var r := {"type": type_liste(), "points": points, "total": total, "partiel": partiel, "meuble": "", "coffres": [],
			"a_retravailler": textes_a_retravailler(), "parfait": is_equal_approx(points, float(total))}
	var fin: Dictionary
	if type_liste() == "revision":
		fin = ReglesRappel.fin_rappel(niveau_depart, points, total, partiel, devenue_ninja)
		if fin["niveau_a_enregistrer"] >= 0:
			Listes.regler_niveau(numero, fin["niveau_a_enregistrer"], fin["niveau_a_enregistrer"] >= ReglesRappel.NINJA_REVISION)
		Sauvegarde.ajouter_etoiles(fin["etoiles"])
		etoiles_gagnees += fin["etoiles"]
		r["ligne_niveau"] = ReglesRappel.texte_niveau_revision(fin, niveau_depart, partiel)
		r["sous_titre"] = ReglesRappel.sous_titre_niveau_revision(fin["apres"]) if fin["monte"] else ""
		r["devenue_ninja"] = fin["coffre_rare"]
	else:
		fin = ReglesRappel.fin_mots(niveau_depart, niveau_max, justes, total, complet)
		if fin["monte"]:
			Listes.regler_niveau(numero, fin["apres"])
		r["ligne_niveau"] = ReglesRappel.texte_niveau_mots(fin, niveau_depart, niveau_max)
		r["sous_titre"] = ReglesRappel.sous_titre_niveau_mots(fin["apres"], niveau_max) if fin["monte"] else ""
		r["devenue_ninja"] = fin["devenu_ninja"]
		# Les coffres des paquets sans faute sont déjà ouverts ; Ninja en donne un s'il n'y en a pas eu.
		r["coffres"] = coffres.duplicate()
		fin["coffre_rare"] = fin["devenu_ninja"] and coffres.is_empty()
	r["monte"] = fin["monte"]
	r["ninja"] = fin["ninja"]
	r["apres"] = fin["apres"]
	if fin["monte"]:
		r["meuble"] = Sauvegarde.gagner_meuble_niveau()
	if fin["coffre_rare"]:
		var c: Dictionary = Sauvegarde.ouvrir_coffre_rare()
		etoiles_gagnees += int(c["etoiles"])
		r["coffres"].append(c)
	r["coffre"] = r["coffres"][0] if not r["coffres"].is_empty() else {}
	r["etoiles"] = etoiles_gagnees
	Sauvegarde.rappel_fini(numero)
	resultat = r
	return r


## Les éléments à retravailler, en texte (resultats() de js/revision.js).
func textes_a_retravailler() -> Array:
	var textes: Array = []
	for i: int in a_revoir:
		var it: Dictionary = liste["items"][i]
		match type_liste():
			"mots", "langue":
				# showResultsScreen() : « mot de départ → mot », « Il fallait : … », « Tu as écrit : … ».
				var mot := mot_a_ecrire(i)
				var titre := "%s → %s" % [it.get("de", ""), mot] if type_liste() == "langue" else mot
				var detail := ""
				if reponses.has(i):
					var rep: Dictionary = reponses[i]
					var ecrit := str(rep.get("saisie", ""))
					detail = "Il fallait : %s\nTu as écrit : %s" % [rep.get("attendu", ""), ecrit if ecrit != "" else "(rien)"]
				textes.append({"titre": titre, "detail": detail})
			_:
				if it.get("kind") == "lecon":
					var titre := str(it.get("titre", "")) if it.get("titre") != null else ""
					var texte := str(it.get("texte", "")) if it.get("texte") != null else ""
					var nom := titre if titre != "" else ReglesRappel.resume(texte, 8)
					textes.append({"titre": nom if nom != "" else "Image", "detail": ""})
				else:
					textes.append({"titre": str(it.get("q", "")), "detail": "Réponse : %s" % it.get("a", "")})
	return textes
