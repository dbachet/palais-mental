class_name ObjetsDehors
extends Node3D
## Lot « Sac à dos, valise, cuisine et salle de bain » : les objets qu'elle a sortis de son sac dans le
## village (Bagages.dehors()) : posés par terre, ils y restent (sauvegardés) jusqu'à ce qu'elle les
## remette dans un sac (« Mettre dans le sac », près d'eux). Un seul maillage pour tous (un appel de
## dessin par matière), refait quand les bagages changent. Pas de collision : on marche à travers,
## comme les objets posés de Ma maison. Enfant du village (repère du village).
## Demande du parent (3 déc. 2026) : une bonbonnière sortie ici garde « Prendre un bonbon »
## (elements_actions(), donnés aux actions du village à chaque changement : signal `change`).

signal change

## Taille d'un objet sorti (m, son plus grand côté pour une gourmandise ; la place d'une case de Ma
## maison pour un petit meuble) : comme posé au sol dans Ma maison.
const COTE_CASE := 0.75
## Distance (m, à plat) en dessous de laquelle « Mettre dans le sac » est proposé.
const PORTEE := 1.3

var village: Village
var _maillage: MeshInstance3D
## Ce qui est montré : [{ cle, position (Vector2), angle, transformation }].
var objets: Array[Dictionary] = []


static func creer(v: Village) -> ObjetsDehors:
	var o := ObjetsDehors.new()
	o.name = "ObjetsDehors"
	o.village = v
	return o


func _ready() -> void:
	Sauvegarde.bagages_changes.connect(reconstruire)
	Sauvegarde.rechargee.connect(reconstruire)
	reconstruire()


## La hauteur du sol du village en (x, z).
func sol(p: Vector2) -> float:
	return village.hauteur_sol(p) if is_instance_valid(village) else 0.0


## La transformation (repère du village) de `cle` posé par terre en `p` (x, z), tourné de `angle`.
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


func reconstruire() -> void:
	objets.clear()
	if is_instance_valid(_maillage):
		remove_child(_maillage)
		_maillage.queue_free()
	_maillage = null
	var a := Assembleur.new()
	a.couleurs = Interieur.PALETTE_MEUBLES
	var palette := ObjetsATrouver.palette()
	if palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	for o: Dictionary in Bagages.dehors(Bagages.LIEU_VILLAGE):
		var cle := str(o["cle"])
		if not Assembleur.modele_existe(MaMaison.chemin_modele(cle)):
			continue
		var xz := Vector2(float(o["position"][0]), float(o["position"][1]))
		var t := transformation(cle, Vector3(xz.x, sol(xz), xz.y), float(o["angle"]))
		objets.append({"cle": cle, "position": xz, "angle": float(o["angle"]), "transformation": t})
		a.ajouter_modele(MaMaison.chemin_modele(cle), t, Color.WHITE, palette if MaMaison.est_food(cle) else null)
	if not objets.is_empty():
		_maillage = a.instance("Objets")
		if _maillage:
			add_child(_maillage)
	change.emit()


## Ce dont on se sert parmi les objets sortis (ActionsMaison, même format que ses `elements`, repère du
## village) : les bonbonnières (« Prendre un bonbon »).
func elements_actions() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for o in objets:
		var gi := MaMaison.decouper(o["cle"])
		if gi[0] != "deco" or ActionsMaison.ACTIONS_DECO.get(gi[1], "") != "bonbon":
			continue
		var t: Transform3D = o["transformation"]
		var devant := Vector3(t.basis.z.x, 0.0, t.basis.z.z).normalized()
		var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele(o["cle"]))
		var xz: Vector2 = o["position"]
		liste.append({"id": "dehors:%s@%.2f,%.2f" % [o["cle"], xz.x, xz.y], "action": "bonbon", "modele": gi[1],
				"objet": -1, "sur_meuble": false, "boite": boite, "devant": devant, "tete": -devant, "dessus": boite.end.y})
	return liste


## L'objet posé dehors le plus proche de `p` (monde), à moins de PORTEE à plat :
## { indice, cle, position (Vector2, repère du village), distance, transformation (monde, centre du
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
