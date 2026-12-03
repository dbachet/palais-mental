class_name Bagages
extends RefCounted
## Lot « Sac à dos, valise, cuisine et salle de bain » (demande de l'enfant : « ajouter la possibilité de
## mettre des choses dans un sac à dos et une valise ») : les règles des bagages, sur la Sauvegarde
## (clé « bagages », schéma 10). Rien d'affiché ici (SuiteBagages, PanneauSac, ObjetsDehors).
##
## - Deux bagages, gratuits : le sac à dos (6 objets) et la valise (12 objets). Elle les prend dans Ma
##   maison (le coin des bagages, près du miroir) ou au Magasin de meubles ; elle peut porter les deux.
##   Un bagage qu'elle ne porte pas est rangé dans Ma maison, avec ce qu'il contient.
## - « Mettre dans le sac » : un petit objet de Ma maison (gourmandise, petit objet, vaisselle…), ou un
##   objet qu'elle a sorti dehors, va dans le sac à dos s'il y a de la place, sinon dans la valise.
## - « Sortir » (panneau du sac) : dans Ma maison, l'objet est posé devant elle comme avec Décorer (au
##   sol, ou sur le meuble devant elle) ; dans le village, il est posé par terre devant elle et y reste
##   (sauvegardé : « dehors ») jusqu'à ce qu'elle le remette dans un sac ; ailleurs (maisons de
##   révision, magasins, école), on ne sort rien.
## - Demande du parent (3 déc. 2026, « pouvoir sortir les objets dans la montagne, à la piscine
##   aussi ») : la piscine et la montagne sont aussi des lieux « dehors » (LIEUX), chacun avec ses
##   objets et son maximum (Reglages.BAGAGES_DEHORS_MAX_LIEUX). À la montagne, un objet peut être posé
##   sur un rocher : sa hauteur est gardée (« hauteur », m, repère du lieu).
## - Les comptes de Ma maison : un objet de Décorer est toujours à un seul endroit : posé, dans la
##   réserve de Décorer, dans un sac, ou dehors. La réserve (MaMaison.disponibles()) retire ce qui est
##   dans les sacs et dehors (hors_maison()) : rien ne se perd, rien ne se double.
## - Demande du parent (3 déc. 2026, « mettre la bonbonnière dans la valise ») : les gros objets
##   (VALISE_D_ABORD : la bonbonnière) vont dans la valise quand elle la porte et qu'il y a de la place,
##   sinon dans le sac à dos comme les autres.
## Toutes les clés sont des clés de Décorer (« offert:id », « meuble:id », « deco:id », « objet:id »).

const SAC := "sac_a_dos"
const VALISE := "valise"
## Dans l'ordre où ils se remplissent (le sac à dos d'abord).
const IDS: PackedStringArray = ["sac_a_dos", "valise"]
const CAPACITE := Reglages.BAGAGES_CAPACITE
## Les noms lus par l'enfant (« mon sac à dos »), et le texte du bouton « Mettre dans … ».
const NOMS := {"sac_a_dos": "le sac à dos", "valise": "la valise"}
const DANS := {"sac_a_dos": "Mettre dans le sac", "valise": "Mettre dans la valise"}
## Les objets qui vont d'abord dans la valise (quand elle la porte, avec de la place).
const VALISE_D_ABORD: PackedStringArray = ["deco:bonbonniere"]
## Les lieux où l'on peut sortir un objet par terre : numéro de lieu (0 : le village ; sinon le numéro de
## l'intérieur, Piscine.NUMERO et Montagne.NUMERO).
const LIEU_VILLAGE := 0
const LIEU_PISCINE := 9
const LIEU_MONTAGNE := 10
const LIEUX: PackedInt32Array = [0, 9, 10]
## Objets posés dehors au plus dans le village (son budget) ; les autres lieux : dehors_max().
const DEHORS_MAX := Reglages.BAGAGES_DEHORS_MAX


static func _d() -> Dictionary:
	return Sauvegarde.donnees["bagages"]


static func _ecrire() -> void:
	Sauvegarde.garder_bagages(_d())


static func connu(id: String) -> bool:
	return IDS.has(id)


## Les bagages qu'elle a pris au moins une fois.
static func possedes() -> Array:
	return _d()["possedes"].duplicate()


## Les bagages qu'elle porte (sac à dos d'abord).
static func portes() -> Array:
	var r: Array = []
	for id in IDS:
		if _d()["portes"].has(id):
			r.append(id)
	return r


static func porte(id: String) -> bool:
	return _d()["portes"].has(id)


static func porte_un_bagage() -> bool:
	return not _d()["portes"].is_empty()


## Elle prend le bagage `id` (dans Ma maison ou au magasin) : il est à elle et elle le porte, avec ce
## qu'il contenait. Faux s'il est déjà sur elle (rien n'est écrit).
static func porter(id: String) -> bool:
	if not connu(id) or porte(id):
		return false
	var d := _d()
	if not d["possedes"].has(id):
		d["possedes"].append(id)
	d["portes"].append(id)
	_ecrire()
	return true


## Elle laisse le bagage `id` dans Ma maison (son coin), avec ce qu'il contient.
static func laisser(id: String) -> bool:
	if not porte(id):
		return false
	_d()["portes"].erase(id)
	_ecrire()
	return true


## Ce que contient le bagage `id` (copie), dans l'ordre où elle l'y a mis.
static func contenu(id: String) -> Array:
	return (_d()["contenus"].get(id, []) as Array).duplicate()


static func place(id: String) -> int:
	return int(CAPACITE.get(id, 0)) - contenu(id).size()


## Le bagage porté qui reçoit le prochain objet (le sac à dos tant qu'il a de la place, puis la valise ;
## la valise d'abord pour `cle` dans VALISE_D_ABORD), ou "" (aucun bagage porté, ou tout est plein).
static func pour_mettre(cle := "") -> String:
	if VALISE_D_ABORD.has(cle) and porte(VALISE) and place(VALISE) > 0:
		return VALISE
	for id in portes():
		if place(id) > 0:
			return id
	return ""


## Met `cle` dans le bagage `id` (porté, avec de la place). Vrai si c'est fait (écrit tout de suite).
static func mettre(id: String, cle: String) -> bool:
	if not porte(id) or place(id) <= 0 or not cle.contains(":"):
		return false
	_d()["contenus"][id].append(cle)
	_ecrire()
	return true


## Sort l'objet de rang `k` du bagage `id` ; renvoie sa clé ("" si rien). Écrit tout de suite.
static func retirer(id: String, k: int) -> String:
	var liste: Array = _d()["contenus"].get(id, [])
	if k < 0 or k >= liste.size():
		return ""
	var cle := str(liste[k])
	liste.remove_at(k)
	_ecrire()
	return cle


## Remet `cle` au rang `k` du bagage `id` (un objet sorti qu'on n'a pas pu poser).
static func remettre(id: String, k: int, cle: String) -> void:
	var liste: Array = _d()["contenus"][id]
	liste.insert(clampi(k, 0, liste.size()), cle)
	_ecrire()


## Combien d'exemplaires de `cle` sont hors de Ma maison : dans un bagage (porté ou non) ou dehors.
static func hors_maison(cle: String) -> int:
	var n := 0
	for id in IDS:
		n += (_d()["contenus"].get(id, []) as Array).count(cle)
	for o: Dictionary in _d()["dehors"]:
		if o["cle"] == cle:
			n += 1
	return n


# --- Dehors (le village, la piscine, la montagne) ---------------------------------------

## Les objets posés dehors dans le lieu `lieu` : [{ cle, lieu, position: [x, z], angle (, hauteur) }] (copie).
static func dehors(lieu := LIEU_VILLAGE) -> Array:
	var r: Array = []
	for o: Dictionary in _d()["dehors"]:
		if int(o["lieu"]) == lieu:
			r.append(o.duplicate(true))
	return r


## Objets posés au plus dans le lieu `lieu` (0 pour un lieu inconnu).
static func dehors_max(lieu := LIEU_VILLAGE) -> int:
	return int(Reglages.BAGAGES_DEHORS_MAX_LIEUX.get(lieu, 0))


static func dehors_plein(lieu := LIEU_VILLAGE) -> bool:
	return dehors(lieu).size() >= dehors_max(lieu)


## Pose `cle` dehors en (x, z) du lieu `lieu`, tourné de `angle` (radians) ; `hauteur` (m, repère du lieu) :
## gardée seulement si c'est un nombre (la montagne : sur un rocher). Faux si c'est plein.
static func deposer(cle: String, lieu: int, position: Vector2, angle: float, hauteur := NAN) -> bool:
	if dehors_plein(lieu):
		return false
	var o := {"cle": cle, "lieu": lieu, "position": [position.x, position.y], "angle": angle}
	if not is_nan(hauteur):
		o["hauteur"] = hauteur
	_d()["dehors"].append(o)
	_ecrire()
	return true


## Reprend l'objet posé dehors en (x, z) du lieu `lieu` (le plus proche, à 5 cm près) ; renvoie sa
## clé ("" si rien). Écrit tout de suite.
static func reprendre(lieu: int, position: Vector2) -> String:
	var liste: Array = _d()["dehors"]
	for k in liste.size():
		var o: Dictionary = liste[k]
		if int(o["lieu"]) == lieu and Vector2(float(o["position"][0]), float(o["position"][1])).distance_to(position) < 0.05:
			liste.remove_at(k)
			_ecrire()
			return str(o["cle"])
	return ""
