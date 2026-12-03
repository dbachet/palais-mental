class_name ObjetsDehors
extends Node3D
## Lot « Sac à dos, valise, cuisine et salle de bain » : les objets qu'elle a sortis de son sac dans un
## lieu du dehors (Bagages.dehors(lieu)) : posés par terre, ils y restent (sauvegardés) jusqu'à ce
## qu'elle les remette dans un sac (« Remettre dans le sac », près d'eux). Un seul maillage pour tous
## (un appel de dessin par matière), refait quand les bagages changent. Pas de collision : on marche à
## travers, comme les objets posés de Ma maison. Enfant du lieu (son repère).
## Demande du parent (3 déc. 2026) : une bonbonnière sortie ici garde « Prendre un bonbon »
## (elements_actions(), donnés aux actions du lieu à chaque changement : signal `change`).
## Demande du parent (3 déc. 2026, « pouvoir sortir les objets dans la montagne, à la piscine aussi, et
## une fois sortis, on doit pouvoir soit utiliser (manger, jouer, petite animation) soit les remettre
## dans le sac ») :
## - un nœud par lieu : le village (Bagages.LIEU_VILLAGE), la piscine et la montagne (leur numéro) ;
##   `sol_lieu` donne la hauteur du sol, et un objet posé sur un rocher de la montagne garde sa hauteur ;
## - chaque objet sorti a l'action de son genre (ActionsMaison.action_de, la même table que dans Ma
##   maison) : « Manger » (une gourmandise : elle la mange, puis elle revient à sa place, rien n'est
##   perdu ; cacher() la cache le temps de la manger), « Jouer de la musique » (radio, enceinte),
##   « Allumer » (lampe), « Prendre un bonbon » (bonbonnière), « Toucher » (le reste, avec de petites
##   paillettes).

signal change

## Taille d'un objet sorti (m, son plus grand côté pour une gourmandise ; la place d'une case de Ma
## maison pour un petit meuble) : comme posé au sol dans Ma maison.
const COTE_CASE := 0.75
## Distance (m, à plat) en dessous de laquelle « Remettre dans le sac » est proposé.
const PORTEE := 1.3
## Les actions qu'un objet sorti propose (les autres, propres aux grands meubles, jamais dehors).
const ACTIONS: PackedStringArray = ["manger", "bonbon", "allumer", "musique", "toucher"]

## Le lieu (numéro de Bagages : 0 le village, Piscine.NUMERO, Montagne.NUMERO).
var lieu := Bagages.LIEU_VILLAGE
## La hauteur du sol du lieu en (x, z) de son repère : Callable(Vector2) -> float (vide : 0).
var sol_lieu := Callable()
var _maillage: MeshInstance3D
## Ce qui est montré : [{ cle, position (Vector2), angle, hauteur, transformation }].
var objets: Array[Dictionary] = []
## Les objets cachés un instant (en train d'être mangés) : id de leur élément -> vrai.
var caches := {}


## Les objets sortis du lieu `numero_lieu`, dans le repère de son nœud ; `sol` : la hauteur de son sol.
static func creer(numero_lieu: int, sol: Callable) -> ObjetsDehors:
	var o := ObjetsDehors.new()
	o.name = "ObjetsDehors"
	o.lieu = numero_lieu
	o.sol_lieu = sol
	return o


func _ready() -> void:
	Sauvegarde.bagages_changes.connect(reconstruire)
	Sauvegarde.rechargee.connect(reconstruire)
	reconstruire()


## La hauteur du sol du lieu en (x, z).
func sol(p: Vector2) -> float:
	return float(sol_lieu.call(p)) if sol_lieu.is_valid() else 0.0


## La transformation (repère du lieu) de `cle` posé par terre en `p` (x, z), tourné de `angle`.
static func transformation(cle: String, p: Vector3, angle: float) -> Transform3D:
	var boite := Assembleur.boite_modele(MaMaison.chemin_modele(cle))
	var echelle: float
	if MaMaison.est_food(cle):
		echelle = MaMaison.TAILLE_OBJET / maxf(maxf(boite.size.x, maxf(boite.size.y, boite.size.z)), 0.01)
	else:
		echelle = minf(MaMaison.ECHELLE_MAX, COTE_CASE * MaMaison.REMPLISSAGE / maxf(maxf(boite.size.x, boite.size.z), 0.01))
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, p + Vector3(0, MaMaison.DECOLLEMENT, 0) - base * centre_bas)


## L'identifiant de l'objet `o` (ses éléments d'action, cacher()).
static func id_de(o: Dictionary) -> String:
	var xz: Vector2 = o["position"]
	return "dehors:%s@%.2f,%.2f" % [o["cle"], xz.x, xz.y]


func reconstruire() -> void:
	objets.clear()
	for o: Dictionary in Bagages.dehors(lieu):
		var cle := str(o["cle"])
		if not Assembleur.modele_existe(MaMaison.chemin_modele(cle)):
			continue
		var xz := Vector2(float(o["position"][0]), float(o["position"][1]))
		var y := float(o["hauteur"]) if o.has("hauteur") else sol(xz)
		var t := transformation(cle, Vector3(xz.x, y, xz.y), float(o["angle"]))
		objets.append({"cle": cle, "position": xz, "angle": float(o["angle"]), "hauteur": y, "transformation": t})
	# Un objet caché qui n'est plus là (remis dans un sac) n'est plus caché.
	for id: String in caches.keys():
		if not objets.any(func(o: Dictionary) -> bool: return id_de(o) == id):
			caches.erase(id)
	_dessiner()
	change.emit()


## Le maillage de tous les objets montrés (sauf ceux qui sont cachés).
func _dessiner() -> void:
	if is_instance_valid(_maillage):
		remove_child(_maillage)
		_maillage.queue_free()
	_maillage = null
	var a := Assembleur.new()
	a.couleurs = Interieur.PALETTE_MEUBLES
	var palette := ObjetsATrouver.palette()
	if palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	var n := 0
	for o in objets:
		if caches.has(id_de(o)):
			continue
		var cle: String = o["cle"]
		a.ajouter_modele(MaMaison.chemin_modele(cle), o["transformation"], Color.WHITE, palette if MaMaison.est_food(cle) else null)
		n += 1
	if n > 0:
		_maillage = a.instance("Objets")
		if _maillage:
			add_child(_maillage)


## Cache (ou remontre) un instant l'objet d'identifiant `id` (une gourmandise qu'elle mange) ; rien
## n'est écrit.
func cacher(id: String, oui: bool) -> void:
	if oui == caches.has(id):
		return
	if oui:
		caches[id] = true
	else:
		caches.erase(id)
	_dessiner()


## Ce dont on se sert parmi les objets sortis (ActionsMaison, même format que ses `elements`, repère du
## lieu) : chaque objet avec l'action de son genre (ACTIONS) ; « cle » et « cacheur » servent à manger.
func elements_actions() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for o in objets:
		var gi := MaMaison.decouper(o["cle"])
		var action := ActionsMaison.action_de(gi[0], gi[1])
		if not ACTIONS.has(action):
			continue
		var t: Transform3D = o["transformation"]
		var devant := Vector3(t.basis.z.x, 0.0, t.basis.z.z).normalized()
		var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele(o["cle"]))
		liste.append({"id": id_de(o), "action": action, "modele": gi[1], "cle": o["cle"],
				"objet": -1, "sur_meuble": false, "boite": boite, "devant": devant, "tete": -devant, "dessus": boite.end.y,
				"cacheur": cacher})
	return liste


## L'objet posé dehors le plus proche de `p` (monde), à moins de PORTEE à plat :
## { indice, cle, position (Vector2, repère du lieu), distance, transformation (monde, centre du
## modèle) } ou {}.
func proche(p: Vector3) -> Dictionary:
	var local := to_local(p)
	var meilleur := {}
	for k in objets.size():
		var xz: Vector2 = objets[k]["position"]
		var d := xz.distance_to(Vector2(local.x, local.z))
		if d < PORTEE and (meilleur.is_empty() or d < float(meilleur["distance"])):
			var t: Transform3D = objets[k]["transformation"]
			var centre := Assembleur.boite_modele(MaMaison.chemin_modele(objets[k]["cle"])).get_center()
			meilleur = {"indice": k, "cle": objets[k]["cle"], "position": xz, "distance": d,
					"transformation": global_transform * Transform3D(t.basis, t * centre)}
	return meilleur
