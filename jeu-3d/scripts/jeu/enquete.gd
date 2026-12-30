class_name Enquete
extends Node
## L'enquête de l'école : « Le mystère de la mascotte » (lot 12 de la feuille de route 2, demande de
## l'enfant : « école avec une prof et une enquête » ; donnees/enquete.cfg).
##
## Noisette, le hamster de la classe, a quitté son panier. La maîtresse (Ecole) explique en deux ou trois
## phrases, la joueuse choisit une de ses listes (CarteEnquete), puis suit des indices qui brillent, un à
## la fois : le premier au panier, dans la classe, puis trois lieux du village tirés au hasard. À chaque
## indice, une question de sa liste dans la carte d'Interrogation (CarteRappel, les mêmes règles :
## SeRappeler.noter()) : la dictée au clavier pour les mots et la langue, l'auto-évaluation pour les
## questions et les leçons. Toute réponse fait avancer (une réponse fausse montre la bonne, gentiment) :
## jamais d'échec. Pas de chronomètre, sauf la barre de temps de la dictée (ChronoDictee, demande de
## Damien, déc. 2026, réglable dans l'espace parents) : à zéro, la réponse tapée compte. L'indice montre alors un dessin et une phrase courte qui mène au
## lieu suivant ; le dernier mène à Noisette, endormie dans la cachette de l'histoire. « Réveiller
## Noisette » : elle saute de joie, on la ramène à l'école, la maîtresse remercie, et la fin (terminer()) :
## les étoiles (celles des mots, déjà données à chaque mot juste ; une révision : celles d'une session
## d'Interrogation), une séance de jeu (+5 min, TempsJeu.gagner_seance()) et, la première fois, le badge
## de détective. L'enquête ne change pas le niveau de la liste (comme « M'interroger sur ceux-là »).
##
## Rejouable : une autre histoire que la dernière (trois, chacune avec sa cachette), d'autres lieux
## (Sauvegarde.enquetes()["derniers_lieux"]), d'autres questions, une autre liste si on veut.
## Types de listes (PartieCartes.exercice_de()) : une question d'une liste « QCM » se pose en une carte de
## QCM ; d'une liste « Relier les réponses », en une petite manche de 3 à 5 paires (la question de
## l'indice et d'autres questions de la liste, tirées au hasard) ; QCM + relier : en alternance (indices
## 1 et 3 en QCM, 2 et 4 en relier). Juste du premier coup = 1 point ; les autres paires sont notées
## aussi ; boîte au plus à « ça vient ». Une leçon garde la carte d'Interrogation. Avec des propositions
## entre crochets, l'indice prend les mêmes : QCM avec ses propositions, relier avec d'autres questions du
## même bloc (_groupe()).
## Une enquête en cours n'est pas sauvegardée : quitter le jeu la perd (les boîtes et les étoiles, elles,
## sont écrites à chaque réponse). Sortir, entrer ailleurs, « Plus tard » : l'indice attend, rien ne bloque.
##
## Le repère de l'indice (repere()) : un petit objet au sol (graines, traces de pattes, noisette ; ou
## Noisette elle-même), des étoiles qui scintillent (un MultiMesh) et un point doré qu'on voit à travers
## les murs (repere_point.gdshader) ; trois ou quatre appels de dessin (Noisette : les siens).

signal etape_changee

const FICHIER := "res://donnees/enquete.cfg"
## Relier dans l'enquête : la question de l'indice et 3 autres (4 paires : une petite manche).
const PAIRES_ENQUETE := 4
## Le numéro de l'école (comme une maison : son intérieur est donnees/maisons/maison_11.cfg).
const NUMERO_ECOLE := 11
const TEXTURE_ETOILE := preload("res://assets/kenney/particle-pack/star_06.png")
const SHADER_SCINTILLEMENT := preload("res://scripts/jeu/scintillement.gdshader")
const SHADER_POINT := preload("res://scripts/jeu/repere_point.gdshader")
## Le point doré au-dessus de l'indice, et ses étoiles.
const COULEUR_POINT := Color(1.0, 0.8, 0.25, 1.0)
const HAUTEUR_POINT := 1.15
const ETINCELLES := 9
## Noisette est un peu plus grosse qu'un vrai hamster : on la voit bien, de loin et dans l'herbe.
const ECHELLE_NOISETTE := 1.3
## Endormie dehors, encore un peu plus grosse (au milieu des fleurs ou de l'herbe haute).
const ECHELLE_ENDORMIE := 1.8
## La suite des indices (types de donnees/enquete.cfg, [types]).
const SUITE_TYPES: Array[String] = ["graine", "patte", "noisette", "patte", "graine", "noisette"]

## "" (pas d'enquête), « en_cours » (des indices à suivre), « retrouvee » (Noisette trouvée : la fin).
var etat := ""
## La maison de la liste choisie (1 à 5) et sa liste (Listes.liste_de_maison()).
var maison := 0
var liste: Dictionary = {}
## Les éléments demandés, un par indice (indices dans liste.items).
var questions: Array[int] = []
## Les lieux, dans l'ordre : le panier (dans la classe), les lieux du village, puis la cachette de
## Noisette : { id, nom, vers, position (Vector2, repère du lieu), lieu (0 : le village ; 11 : la classe) }.
var lieux: Array[Dictionary] = []
## Le type de chaque indice (graine, patte, noisette).
var types: Array[String] = []
## L'histoire tirée (donnees/enquete.cfg, [histoires]).
var histoire: Dictionary = {}
## L'indice à trouver (0 à nombre_indices() - 1) ; nombre_indices() : Noisette.
var etape := 0
## L'indice dont la question est ouverte (-1 : aucune).
var question_ouverte := -1
## Réponses, réponses justes, étoiles gagnées (mots : à chaque mot juste), liste devenue Ninja.
var reponses := 0
var justes := 0
var etoiles := 0
var devenue_ninja := false
var niveau := 0
var niveau_max := 0
## Ce que la dernière réponse a montré : { juste, etoiles, icone, phrase } (tests, carte).
var dernier_indice := {}
## Le hasard de l'enquête (lieux, questions, histoire) et des lettres montrées.
var alea := RandomNumberGenerator.new()
## Ce que dit donnees/enquete.cfg.
var reglages := {}
var lieux_possibles: Array[Dictionary] = []
var histoires: Array[Dictionary] = []
var types_possibles := {}
## Le repère de l'indice en cours, dans le lieu où il est (null : ailleurs, ou pas d'enquête).
var repere_noeud: Node3D
## Noisette dans le repère de la fin (pour la faire sauter de joie).
var mascotte: Animal
## Le numéro du lieu où le repère est posé (0 : le village).
var _lieu_repere := -1


func _init() -> void:
	name = "Enquete"
	# Noisette saute de joie pendant la petite scène de la fin, monde figé.
	process_mode = Node.PROCESS_MODE_ALWAYS
	alea.randomize()
	_lire()


func _process(delta: float) -> void:
	if mascotte and is_instance_valid(mascotte) and mascotte.is_inside_tree():
		mascotte.poser(delta)


func _lire() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER) != OK:
		push_error("Enquête : impossible de lire %s" % FICHIER)
		return
	for cle in cfg.get_section_keys("enquete"):
		reglages[cle] = cfg.get_value("enquete", cle)
	for l: Dictionary in cfg.get_value("lieux", "liste", []):
		lieux_possibles.append(l)
	for h: Dictionary in cfg.get_value("histoires", "liste", []):
		histoires.append(h)
	for t in cfg.get_section_keys("types"):
		types_possibles[t] = cfg.get_value("types", t)


func nombre_indices() -> int:
	return int(reglages.get("indices", 4))


func portee() -> float:
	return float(reglages.get("portee", 2.0))


func en_cours() -> bool:
	return etat != ""


## Une phrase de donnees/enquete.cfg ([enquete]).
func phrase(cle: String) -> String:
	return str(reglages.get(cle, ""))


# --- Commencer -------------------------------------------------------------------------------

## Les listes qu'on peut prendre pour une enquête : [{ maison, liste }] (maisons 1 à 5, au moins un élément).
static func listes_possibles() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for n in range(Reglages.MAISON_MIN, Reglages.MAISON_MAX + 1):
		var l = Listes.liste_de_maison(n)
		if l is Dictionary and not (l.get("items", []) as Array).is_empty():
			r.append({"maison": n, "liste": l})
	return r


## Commence une enquête avec la liste de la maison `n` ; `panier` : la place du panier dans la classe.
## Faux si la maison n'a pas de liste.
func commencer(n: int, panier: Vector2) -> bool:
	var l = Listes.liste_de_maison(n)
	if not l is Dictionary or (l.get("items", []) as Array).is_empty() or histoires.is_empty():
		return false
	maison = n
	liste = l
	niveau = Listes.niveau(n)
	niveau_max = Listes.niveau_max(n)
	etape = 0
	question_ouverte = -1
	reponses = 0
	justes = 0
	etoiles = 0
	devenue_ninja = false
	dernier_indice = {}
	var avant: Array = Sauvegarde.enquetes()["derniers_lieux"]
	if histoire.is_empty():
		histoire = _choisir_histoire(avant)
	lieux.clear()
	lieux.append({"id": "panier", "nom": "Le panier", "vers": "vers le panier de Noisette", "position": panier, "lieu": NUMERO_ECOLE})
	for l2 in _choisir_lieux(avant):
		var d := l2.duplicate()
		d["lieu"] = 0
		lieux.append(d)
	lieux.append({"id": "histoire:" + str(histoire["id"]), "nom": str(histoire["nom"]), "vers": str(histoire["vers"]),
			"position": histoire["position"], "lieu": 0})
	questions = _choisir_questions()
	types.clear()
	var depart := alea.randi_range(0, 2)
	for k in nombre_indices():
		types.append(SUITE_TYPES[(depart + k) % SUITE_TYPES.size()])
	etat = "en_cours"
	etape_changee.emit()
	return true


## L'histoire de la prochaine enquête (la maîtresse en dit l'intro avant le choix de la liste) : une autre
## que la dernière.
func choisir_histoire() -> Dictionary:
	if etat == "" and histoire.is_empty():
		histoire = _choisir_histoire(Sauvegarde.enquetes()["derniers_lieux"])
	return histoire


func _choisir_histoire(avant: Array) -> Dictionary:
	var possibles: Array[Dictionary] = []
	for h in histoires:
		if not avant.has("histoire:" + str(h["id"])):
			possibles.append(h)
	if possibles.is_empty():
		possibles = histoires.duplicate()
	return possibles[alea.randi_range(0, possibles.size() - 1)]


## Les lieux du village : loin de la cachette et les uns des autres (`ecart`), pas ceux de la dernière
## enquête quand il en reste assez ; dans l'ordre du plus court chemin depuis l'école.
func _choisir_lieux(avant: Array) -> Array[Dictionary]:
	var n := nombre_indices() - 1
	var ecart := float(reglages.get("ecart", 8.0))
	var cachette: Vector2 = histoire["position"]
	var loin: Array[Dictionary] = []
	for l in lieux_possibles:
		if (l["position"] as Vector2).distance_to(cachette) >= ecart:
			loin.append(l)
	var neufs := loin.filter(func(l: Dictionary) -> bool: return not avant.has(str(l["id"])))
	var tirage: Array = neufs if neufs.size() >= n else loin
	tirage = tirage.duplicate()
	_melanger(tirage)
	var pris: Array[Dictionary] = []
	for mini_ecart in [ecart, ecart * 0.5, 0.0]:
		pris.clear()
		for l: Dictionary in tirage:
			if pris.size() >= n:
				break
			var assez := true
			for p in pris:
				if (p["position"] as Vector2).distance_to(l["position"]) < mini_ecart:
					assez = false
			if assez:
				pris.append(l)
		if pris.size() >= n:
			break
	# Le plus court chemin : chaque fois le plus proche du lieu d'avant, en partant de l'école.
	var ordre: Array[Dictionary] = []
	var ici := Vector2(-16.3, 16.3)
	while not pris.is_empty():
		var meilleur := 0
		for k in pris.size():
			if (pris[k]["position"] as Vector2).distance_to(ici) < (pris[meilleur]["position"] as Vector2).distance_to(ici):
				meilleur = k
		ici = pris[meilleur]["position"]
		ordre.append(pris[meilleur])
		pris.remove_at(meilleur)
	return ordre


## Les éléments demandés : un tirage sans remise (une petite liste recommence au début).
func _choisir_questions() -> Array[int]:
	var tous: Array = range((liste["items"] as Array).size())
	_melanger(tous)
	var r: Array[int] = []
	for k in nombre_indices():
		r.append(int(tous[k % tous.size()]))
	return r


func _melanger(t: Array) -> void:
	for k in range(t.size() - 1, 0, -1):
		var j := alea.randi_range(0, k)
		var x = t[k]
		t[k] = t[j]
		t[j] = x


# --- Suivre les indices ------------------------------------------------------------------------

## Le lieu de l'indice à trouver (ou de Noisette) ; {} sans enquête en cours.
func lieu_actuel() -> Dictionary:
	if etat != "en_cours" or etape >= lieux.size():
		return {}
	return lieux[etape]


## Vrai quand il ne reste plus qu'à réveiller Noisette.
func a_noisette() -> bool:
	return etat == "en_cours" and etape >= nombre_indices()


## Le gros bouton près de l'indice.
func texte_bouton() -> String:
	return "Réveiller Noisette" if a_noisette() else "Regarder l'indice"


## Le haut de la carte de la question : « Indice 2 sur 4 ».
func entete() -> String:
	return "Indice %d sur %d" % [etape + 1, nombre_indices()]


## L'élément demandé à l'indice en cours, et les cases de sa dictée (mots et langue ; {} pour une révision).
func question() -> int:
	return questions[etape] if etape < questions.size() else -1


func motif_question() -> Dictionary:
	if str(liste.get("type", "")) == "revision" or question() < 0:
		return {}
	return SeRappeler.motif_de(SeRappeler.mot_de(liste, question()), niveau, niveau_max, alea)


## Comment se pose la question de l'indice en cours : « carte » (la carte d'Interrogation), « qcm »
## ou « paires ».
func exercice_question() -> String:
	var i := question()
	if i < 0 or str(liste.get("type", "")) != "revision" or liste["items"][i].get("kind") == "lecon":
		return "carte"
	match PartieCartes.exercice_de(liste):
		PartieCartes.QCM, PartieCartes.PAIRES:
			return PartieCartes.exercice_de(liste)
		PartieCartes.EXERCICE_MIXTE:
			# Propositions entre crochets : comme en Interrogation (une ligne ou un bloc d'une question :
			# QCM ; un bloc de plusieurs questions : relier).
			if PartieCartes.a_propositions(liste["items"][i]):
				return PartieCartes.PAIRES if _groupe(i).size() > 1 else PartieCartes.QCM
			return PartieCartes.QCM if etape % 2 == 0 else PartieCartes.PAIRES
	return "carte"


## Les questions reliées avec l'élément `i` par les propositions de leur bloc (SeRappeler.groupe()).
func _groupe(i: int) -> Array:
	var items: Array = liste["items"]
	var r: Array = []
	for j in items.size():
		if j == i or PartieCartes.meme_groupe(items[i], items[j]):
			r.append(j)
	return r


## Les cartes de l'exercice de l'indice en cours (identifiants) : la question seule pour un QCM ; pour
## un relier, elle d'abord, puis d'autres questions de la liste aux réponses différentes, tirées au
## hasard (PAIRES_ENQUETE paires au plus, 3 au moins).
func ids_exercice(jeu: String) -> Array:
	var id := int(liste["elements"][question()]["id"])
	if jeu != PartieCartes.PAIRES:
		return [id]
	var ids: Array = [id]
	# Avec les propositions d'un bloc : la question de l'indice et d'autres questions du même bloc
	# (tirées au hasard, PAIRES_ENQUETE au plus), face aux mêmes propositions.
	if PartieCartes.a_propositions(liste["items"][question()]):
		var autres_bloc := _groupe(question()).filter(func(j: int) -> bool: return j != question())
		_melanger(autres_bloc)
		for j: int in autres_bloc.slice(0, PAIRES_ENQUETE - 1):
			ids.append(int(liste["elements"][j]["id"]))
		return ids
	var prises := {}
	var autres: Array = []
	for c: Dictionary in PartieCartes.cartes_de(liste):
		if int(c["id"]) == id:
			prises[PartieCartes.cle_choix(c["a"])] = true
		elif not PartieCartes.a_propositions(c):
			autres.append(c)
	_melanger(autres)
	for c: Dictionary in autres:
		if ids.size() >= PAIRES_ENQUETE:
			break
		var cle := PartieCartes.cle_choix(c["a"])
		if not prises.has(cle):
			prises[cle] = true
			ids.append(int(c["id"]))
	for c: Dictionary in autres + PartieCartes.cartes_de(liste):
		if ids.size() >= Reglages.CARTES_MIN_PAIRES:
			break
		if not ids.has(int(c["id"])):
			ids.append(int(c["id"]))
	return ids


## Une autre paire du relier de l'indice : notée comme en Interrogation (sans étoile ni niveau).
func noter_autre(id: int, juste: bool) -> void:
	var note := SeRappeler.noter(maison, id, "revision", 1.0 if juste else 0.0, niveau, false, Reglages.BOITE_MAX_QCM)
	if note["ninja"]:
		devenue_ninja = true


## La question de l'indice en cours s'ouvre (la scène principale ouvre la carte).
func ouvrir_question() -> bool:
	if etat != "en_cours" or a_noisette():
		return false
	question_ouverte = etape
	return true


## « Plus tard » : la question se ferme sans réponse, l'indice attend.
func fermer_question() -> void:
	question_ouverte = -1


## La réponse à la question ouverte (`points` : 1, 0,5 ou 0 ; `reponse` : la dictée, pour mémoire) : les
## mêmes règles qu'en Interrogation (SeRappeler.noter()), puis l'indice se montre et le suivant s'allume.
## Renvoie { juste, etoiles, icone, phrase } ({} si aucune question n'était ouverte).
func repondre(points: float, _reponse := {}, boite_max := Reglages.BOITE_MAITRISEE) -> Dictionary:
	if etat != "en_cours" or question_ouverte < 0 or question_ouverte != etape:
		return {}
	var i := question()
	var id := int(liste["elements"][i]["id"])
	var note := SeRappeler.noter(maison, id, str(liste.get("type", "")), points, niveau, false, boite_max)
	etoiles += int(note["etoiles"])
	if note["ninja"]:
		devenue_ninja = true
	reponses += 1
	if points >= 1.0:
		justes += 1
	var t: Dictionary = types_possibles.get(types[etape], {"icone": "patte", "phrase": "Va voir %s."})
	var suivant: Dictionary = lieux[etape + 1]
	dernier_indice = {"juste": points >= 1.0, "etoiles": int(note["etoiles"]), "icone": str(t["icone"]),
			"phrase": str(t["phrase"]) % str(suivant["vers"])}
	question_ouverte = -1
	etape += 1
	etape_changee.emit()
	return dernier_indice


## « Réveiller Noisette » : elle est retrouvée (la fin se joue à l'école).
func retrouver() -> bool:
	if not a_noisette():
		return false
	etat = "retrouvee"
	if mascotte:
		mascotte.rejouir()
	etape_changee.emit()
	return true


## La fin, une seule fois : étoiles de la session (révision : celles d'une Interrogation ; mots : déjà
## données à chaque mot juste), coffre rare si la liste est devenue Ninja, une séance de jeu, le badge
## la première fois. Renvoie { etoiles, minutes, badge (nouveau), justes, total, coffre } ({} sinon).
func terminer() -> Dictionary:
	if etat != "retrouvee":
		return {}
	var bonus := 0
	if str(liste.get("type", "")) == "revision":
		bonus = Reglages.ETOILES_SESSION_RAPPEL
		Sauvegarde.ajouter_etoiles(bonus)
	var coffre := {}
	if devenue_ninja:
		coffre = Sauvegarde.ouvrir_coffre_rare()
	var badge := not Sauvegarde.a_le_badge()
	var ids: Array = []
	for l in lieux:
		if str(l["id"]) != "panier":
			ids.append(str(l["id"]))
	Sauvegarde.finir_enquete(ids)
	var r := {"etoiles": etoiles + bonus + int(coffre.get("etoiles", 0)), "minutes": TempsJeu.gagner_seance(),
			"badge": badge, "justes": justes, "total": reponses, "coffre": coffre}
	_vider()
	return r


## Arrêter l'enquête (auprès de la maîtresse) : rien n'est perdu de ce qui a été gagné.
func abandonner() -> void:
	_vider()


func _vider() -> void:
	etat = ""
	histoire = {}
	etape = 0
	question_ouverte = -1
	lieux.clear()
	questions.clear()
	_retirer_repere()
	etape_changee.emit()


# --- Le repère de l'indice -----------------------------------------------------------------------

## Pose le repère de l'indice en cours dans le lieu `numero` (0 : le village), enfant de `parent`, à la
## hauteur du sol donnée par `sol` (Callable(Vector2) -> float, ou vide : 0). Sans indice ici : rien.
func poser_repere(numero: int, parent: Node3D, sol := Callable()) -> void:
	var l := lieu_actuel()
	if l.is_empty() or int(l["lieu"]) != numero or parent == null:
		_retirer_repere()
		return
	if repere_noeud and is_instance_valid(repere_noeud) and _lieu_repere == numero and repere_noeud.get_meta("etape", -1) == etape \
			and repere_noeud.get_parent() == parent:
		return
	_retirer_repere()
	var p: Vector2 = l["position"]
	var y := float(sol.call(p)) if sol.is_valid() else 0.0
	repere_noeud = creer_repere(types[etape] if etape < types.size() else "", a_noisette())
	repere_noeud.set_meta("etape", etape)
	repere_noeud.position = Vector3(p.x, y, p.y)
	# Face à l'école (ou au milieu du village) : Noisette regarde par où l'on arrive.
	repere_noeud.rotation.y = atan2(-p.x, -p.y)
	parent.add_child(repere_noeud)
	mascotte = repere_noeud.get_node_or_null("Noisette") as Animal
	_lieu_repere = numero


func _retirer_repere() -> void:
	if repere_noeud and is_instance_valid(repere_noeud):
		repere_noeud.queue_free()
	repere_noeud = null
	mascotte = null
	_lieu_repere = -1


## Le point (monde) du repère en cours, ou Vector3.INF.
func point_repere() -> Vector3:
	if repere_noeud and is_instance_valid(repere_noeud) and repere_noeud.is_inside_tree():
		return repere_noeud.global_position
	return Vector3.INF


## Un repère : le petit objet de l'indice (ou Noisette endormie), les étoiles et le point doré.
static func creer_repere(type: String, avec_noisette: bool) -> Node3D:
	var r := Node3D.new()
	r.name = "IndiceEnquete"
	# Il vit pendant la petite scène de la fin (le monde est figé).
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	if avec_noisette:
		var a := Animal.new()
		a.name = "Noisette"
		a.espece = "hamster"
		a.promeneur = Promeneur.new()
		a.promeneur.geste = "dort"
		a.construire()
		a.scale *= ECHELLE_ENDORMIE
		r.add_child(a)
		r.set_meta("noisette", true)
	else:
		var objet := _objet_indice(type)
		if objet:
			r.add_child(objet)
	r.add_child(_etincelles(0.55 if avec_noisette else 0.45))
	r.add_child(_point(HAUTEUR_POINT if not avec_noisette else HAUTEUR_POINT + 0.2))
	return r


## Le petit objet posé au sol : des graines, des traces de pattes, une noisette grignotée.
static func _objet_indice(type: String) -> MeshInstance3D:
	var a := Assembleur.new()
	var boule := SphereMesh.new()
	boule.radius = 0.5
	boule.height = 1.0
	boule.radial_segments = 10
	boule.rings = 5
	match type:
		"graine":
			var g := RandomNumberGenerator.new()
			g.seed = 12
			for k in 9:
				var p := Vector3(g.randf_range(-0.3, 0.3), 0.025, g.randf_range(-0.3, 0.3))
				var b := Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(0.05, 0.035, 0.1))
				a.ajouter_forme(boule, Transform3D(b, p), Color(0.42, 0.4, 0.44) if k % 2 == 0 else Color(0.96, 0.92, 0.82))
		"patte":
			for k in 4:
				var cote := -1.0 if k % 2 == 0 else 1.0
				var c := Vector3(cote * 0.08, 0.012, 0.36 - k * 0.24)
				a.ajouter_forme(boule, Transform3D(Basis.from_scale(Vector3(0.09, 0.02, 0.08)), c), Color(0.74, 0.55, 0.45))
				for d in 4:
					var ang := -0.9 + d * 0.6
					a.ajouter_forme(boule, Transform3D(Basis.from_scale(Vector3(0.035, 0.02, 0.035)), c + Vector3(sin(ang) * 0.07, 0, -cos(ang) * 0.07)),
							Color(0.74, 0.55, 0.45))
		_:
			a.ajouter_forme(boule, Transform3D(Basis.from_scale(Vector3(0.16, 0.15, 0.16)), Vector3(0, 0.075, 0)), Color(0.78, 0.55, 0.36))
			a.ajouter_forme(boule, Transform3D(Basis.from_scale(Vector3(0.17, 0.07, 0.17)), Vector3(0, 0.15, 0)), Color(0.6, 0.42, 0.3))
			for k in 5:
				var ang := k * 1.3
				a.ajouter_forme(boule, Transform3D(Basis.from_scale(Vector3(0.04, 0.025, 0.035)), Vector3(cos(ang) * 0.22, 0.012, sin(ang) * 0.22)),
						Color(0.88, 0.7, 0.5))
	var mi := a.instance("Objet")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Les étoiles dorées qui scintillent autour de l'indice (un seul appel de dessin).
static func _etincelles(rayon: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_SCINTILLEMENT
	matiere.set_shader_parameter("etoile", TEXTURE_ETOILE)
	matiere.set_shader_parameter("teinte", Color(1.0, 0.86, 0.45))
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = ETINCELLES
	var g := RandomNumberGenerator.new()
	g.seed = 31
	for e in ETINCELLES:
		var ang := TAU * e / ETINCELLES + g.randf() * 0.4
		var p := Vector3(cos(ang) * rayon * g.randf_range(0.5, 1.0), 0.1 + g.randf() * 0.75, sin(ang) * rayon * g.randf_range(0.5, 1.0))
		mm.set_instance_transform(e, Transform3D(Basis(), p))
		mm.set_instance_custom_data(e, Color(g.randf(), 0.16 + g.randf() * 0.12, 0.8 + g.randf() * 0.7, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Etincelles"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Le point doré au-dessus de l'indice, vu à travers tout (même taille à l'écran, il respire).
static func _point(hauteur: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_POINT
	matiere.render_priority = 10
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(), Vector3(0, hauteur, 0)))
	mm.set_instance_color(0, COULEUR_POINT)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Point"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
