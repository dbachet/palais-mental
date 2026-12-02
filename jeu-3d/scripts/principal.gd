extends Node3D
## Scène principale : le village, la joueuse, la caméra et l'interface.
## Les nœuds de base sont déclarés dans scenes/principal.tscn ; ici on les relie entre eux,
## et on gère l'entrée et la sortie des maisons (étape 2) :
## - près d'une porte (moins de 1,8 m), un gros bouton « Entrer » apparaît ; toucher la porte
##   (rayon depuis la caméra) marche aussi ;
## - entrer : fondu au noir (0,4 s), le village est retiré de l'arbre de scène (gardé en mémoire),
##   l'intérieur est construit depuis donnees/maisons/maison_N.cfg ;
## - sortir : bouton « Sortir » ou porte intérieure ; l'intérieur est libéré, le village revient,
##   la joueuse est devant la porte de la maison, la caméra derrière elle.
##
## Pourquoi garder le village en mémoire plutôt que le reconstruire : son assemblage (fusion des
## maillages, collisions) prend du temps à chaque fois, alors qu'il ne pèse que quelques Mo.
## Retiré de l'arbre, il ne coûte plus rien à l'image (ni dessin, ni physique, ni soleil).
## Un intérieur, lui, est petit : on le reconstruit à chaque entrée et on le libère en sortant.
##
## Étape 4 (« Découvrir ») : devant une maison qui a une liste, « Entrer » ouvre d'abord le choix
## (ChoixPorte) ; en mode Découvrir, les objets de la maison (Decouvrir) se regardent en les
## touchant ou par « Regarder » à moins de 1,5 m. Chaque carte (CarteDecouverte) fige le monde :
## get_tree().paused = true, joystick masqué ; seules les cartes tournent (PROCESS_MODE_ALWAYS).
## Les textes des boutons sont sans emoji : l'iPad ne les affiche pas avec la police du jeu.
##
## Étape 5 : « Se rappeler » (SeRappeler : repères doux sur les cachettes, CarteRappel, fin de
## session), « Me rappeler ceux-là » (seulement les éléments à revoir) et « Le coffre » (Coffre
## dans la pièce, JeuCoffre : QCM et paires). Même pause du monde (figer()).
## Toucher une cible (objet, repère, tableau, coffre) se fait en espace écran : la cible active
## projetée la plus proche du doigt, à moins de RAYON_TOUCHER, même si un meuble ou la joueuse la
## cache (retour de Damien sur l'iPad) ; le gros bouton apparaît à 2 m d'une cible, sans la voir.
##
## Étape 6 : l'atelier (Atelier), dans « Ma maison » : toucher le miroir, ou « Atelier » à 2 m ou
## moins. Le monde est figé, la joueuse est posée devant le miroir et l'atelier prend la caméra.

signal lieu_change(numero: int)

const DUREE_FONDU := 0.4
## Distance (m) à la porte en dessous de laquelle le bouton apparaît.
const DISTANCE_PORTE := 1.8
## Distance (m) au-delà de laquelle toucher une porte ne fait rien.
const PORTEE_TOUCHER := 8.0
## Caméra dehors et dedans (dedans : plus proche, et sans collision grâce aux murs « maison de poupée »).
## Le zoom (pincement à deux doigts) a ses bornes et sa valeur mémorisée (Sauvegarde) dehors et dedans.
const CAMERA_DEHORS := {"distance": 3.8, "masque": 1, "min": 2.5, "max": 7.0, "reglage": "camera_dehors"}
const CAMERA_DEDANS := {"distance": 3.4, "masque": 0, "min": 2.0, "max": 4.5, "reglage": "camera_dedans"}
## Rayon (unités d'interface, base 1180 × 820) autour du doigt où une cible est prise.
const RAYON_TOUCHER := 90.0
## Distance (m) au miroir en dessous de laquelle « Atelier » apparaît (étape 6).
const DISTANCE_MIROIR := 2.0

@onready var joueuse: Joueuse = $Joueuse
@onready var camera: CameraSuivi = $CameraSuivi
@onready var joystick: Joystick = $Interface/Joystick
@onready var village: Village = $Village

## Maison où se trouve la joueuse (0 : dehors).
var maison_actuelle := 0
var interieur: Interieur
var en_transition := false
## Durée de chaque moitié du fondu (les tests la mettent à 0).
var duree_fondu := DUREE_FONDU
var sons_pas: SonsPas
var bouton_action: Button
var bouton_sortir: Button
## « Regarder le tableau », à côté du gros bouton, quand un tableau est à moins de 1,5 m.
var bouton_tableau: Button
## Espace parents (bouton discret en bas à droite, appui long 2 s).
var espace_parents: EspaceParents
## Étape 4 : le choix devant la porte, la visite « Découvrir » en cours (ou null), la carte, le compteur.
var choix_porte: ChoixPorte
var decouvrir: Decouvrir
var carte: CarteDecouverte
var compteur_vus: Label
## Étape 5 : la session « Se rappeler » en cours (ou null), sa carte ; le coffre et ses jeux.
var rappel: SeRappeler
var carte_rappel: CarteRappel
var coffre: Coffre
var jeu_coffre: JeuCoffre
## Étape 6 : l'atelier (devant le miroir de « Ma maison »).
var atelier: Atelier
## Le mode de la visite : "", « decouvrir », « rappel », « coffre ».
var mode_maison := ""
## L'élément de la carte de rappel ouverte (indice dans la liste), ou -1.
var _element_rappel := -1
## Les éléments de « Me rappeler ceux-là » (identifiants), vide pour une session complète.
var _ids_rappel: Array = []
## Captures et mesure du budget : toutes les places de tableaux reçoivent une image.
var tableaux_demo := false

## Ce que le gros bouton propose : {} (rien), { type: "porte", valeur: numéro de maison ou -1 pour
## sortir }, { type: "cachette", valeur: indice dans `decouvrir.cachettes` }.
var _cible := {}
## Le tableau proche (indice dans `decouvrir.tableaux`), ou -1.
var _tableau := -1
var _fondu: ColorRect
var _reglage_camera := CAMERA_DEHORS
var _touchers := {}


func _init() -> void:
	Entrees.installer()


func _ready() -> void:
	joueuse.joystick = joystick
	joueuse.camera = camera
	_placer(village.depart, deg_to_rad(village.regard_depart))
	camera.definir_cible(joueuse)
	_regler_camera(CAMERA_DEHORS)
	camera.distance_reglee.connect(func(d: float) -> void: Sauvegarde.regler(_reglage_camera["reglage"], snappedf(d, 0.01)))
	sons_pas = SonsPas.new()
	sons_pas.name = "SonsPas"
	joueuse.add_child(sons_pas)
	_creer_interface()


func _notification(quoi: int) -> void:
	# Le village mis de côté (hors de l'arbre) n'est pas libéré avec la scène : on s'en charge.
	if quoi == NOTIFICATION_PREDELETE and is_instance_valid(village) and not village.is_inside_tree():
		village.free()


# --- Entrer et sortir ------------------------------------------------------------

## « Entrer » devant la maison `numero` : si elle a une liste, le choix de la façon de jouer ;
## sinon on entre simplement.
func demander_entree(numero: int) -> void:
	if en_transition or maison_actuelle != 0:
		return
	var l = Listes.liste_de_maison(numero) if numero >= Reglages.MAISON_MIN and numero <= Reglages.MAISON_MAX else null
	if l == null:
		entrer(numero)
		return
	var maison := village.maison(numero)
	figer(true)
	choix_porte.ouvrir(numero, maison.nom if maison else "Maison %d" % numero, l)


func _choix_fait(mode: String) -> void:
	figer(false)
	if mode == "rappel_revoir":
		entrer(choix_porte.maison, "rappel", Listes.a_revoir(choix_porte.maison))
	elif mode != "":
		entrer(choix_porte.maison, mode)


## Entre dans la maison `numero` (avec un fondu). Sans effet pendant une transition.
## `mode` : "" (une simple visite), « decouvrir » (les objets à trouver de la liste), « rappel »
## (se rappeler ; `ids` : seulement ces éléments) ou « coffre » (le coffre et ses jeux).
func entrer(numero: int, mode := "", ids: Array = []) -> void:
	if en_transition or maison_actuelle != 0:
		return
	var nouvel_interieur := Interieur.creer(numero)
	if nouvel_interieur == null:
		return
	en_transition = true
	Sons.jouer("entrer")
	await _fondre(1.0)
	remove_child(village)
	interieur = nouvel_interieur
	add_child(interieur)
	move_child(interieur, 0)
	maison_actuelle = numero
	var l = Listes.liste_de_maison(numero)
	mode_maison = mode if l != null else ""
	if mode_maison == "decouvrir":
		decouvrir = Decouvrir.creer(interieur, numero, l, tableaux_demo)
		interieur.add_child(decouvrir)
		decouvrir.compteur_change.connect(_afficher_compteur)
		_afficher_compteur(0, decouvrir.total())
	elif mode_maison == "rappel":
		_ids_rappel = ids
		_commencer_rappel()
	elif mode_maison == "coffre":
		var place := interieur.place_coffre()
		coffre = Coffre.creer(Transform3D(Basis(Vector3.UP, place["angle"]), place["position"]))
		interieur.add_child(coffre)
	_placer(interieur.point_entree, interieur.regard_entree)
	_regler_camera(CAMERA_DEDANS)
	sons_pas.surface = "bois"
	_mettre_a_jour_boutons(true)
	lieu_change.emit(numero)
	await _fondre(0.0)
	en_transition = false


## Ressort de la maison : retour devant sa porte, caméra derrière la joueuse.
func sortir() -> void:
	if en_transition or maison_actuelle == 0:
		return
	en_transition = true
	Sons.jouer("sortir")
	await _fondre(1.0)
	var numero := maison_actuelle
	remove_child(interieur)
	interieur.queue_free()
	interieur = null
	decouvrir = null
	rappel = null
	coffre = null
	mode_maison = ""
	compteur_vus.visible = false
	add_child(village)
	move_child(village, 0)
	maison_actuelle = 0
	var maison := village.maison(numero)
	if maison:
		var dehors := maison.direction_facade()
		_placer(maison.point_devant() + Vector3(0, 0.05, 0), atan2(dehors.x, dehors.z))
	_regler_camera(CAMERA_DEHORS)
	sons_pas.surface = "herbe"
	_mettre_a_jour_boutons(true)
	lieu_change.emit(0)
	await _fondre(0.0)
	en_transition = false


func _placer(point: Vector3, angle: float) -> void:
	joueuse.global_position = point
	joueuse.rotation = Vector3(0.0, angle, 0.0)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	if camera.is_node_ready():
		camera.placer_immediatement()


func _regler_camera(reglage: Dictionary) -> void:
	_reglage_camera = reglage
	camera.distance_min = reglage["min"]
	camera.distance_max = reglage["max"]
	camera.distance = clampf(float(Sauvegarde.reglage(reglage["reglage"], reglage["distance"])), reglage["min"], reglage["max"])
	camera.bras.collision_mask = reglage["masque"]
	camera.placer_immediatement()


func _fondre(opacite: float) -> void:
	_fondu.mouse_filter = Control.MOUSE_FILTER_STOP
	if duree_fondu <= 0.0:
		_fondu.color.a = opacite
	else:
		var tween := create_tween()
		tween.tween_property(_fondu, "color:a", opacite, duree_fondu)
		await tween.finished
	if opacite <= 0.0:
		_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- Portes proches et toucher -----------------------------------------------------

func _process(_delta: float) -> void:
	if en_transition:
		return
	_mettre_a_jour_boutons(false)


## Numéro de la porte la plus proche à moins de DISTANCE_PORTE : maison dehors, -1 pour la sortie, 0 si aucune.
func porte_proche() -> int:
	var p := joueuse.global_position
	if maison_actuelle != 0:
		return -1 if _distance_sol(p, interieur.point_porte) < DISTANCE_PORTE else 0
	for maison in village.maisons:
		if _distance_sol(p, maison.point_porte()) < DISTANCE_PORTE:
			return maison.numero
	return 0


func _distance_sol(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


## Ce qu'il y a de plus proche à faire : la porte, ou (en mode Découvrir) un objet.
func cible_proche() -> Dictionary:
	var proche := porte_proche()
	var cible := {}
	var distance := INF
	if proche != 0:
		var p: Vector3 = interieur.point_porte if proche == -1 else village.maison(proche).point_porte()
		cible = {"type": "porte", "valeur": proche}
		distance = _distance_sol(joueuse.global_position, p)
	var c := {}
	if decouvrir:
		c = decouvrir.cible_proche(joueuse.global_position, Decouvrir.PORTEE, joueuse.global_basis.z)
	elif rappel:
		c = rappel.cible_proche(joueuse.global_position, SeRappeler.PORTEE, joueuse.global_basis.z)
	elif coffre:
		var d := _distance_sol(joueuse.global_position, coffre.centre())
		if d < Coffre.PORTEE:
			c = {"type": "coffre", "indice": 0, "distance": d}
	if not c.is_empty() and c["distance"] < distance:
		cible = {"type": c["type"], "valeur": c["indice"]}
		distance = c["distance"]
	if interieur and interieur.miroir != Vector3.INF:
		var d := _distance_sol(joueuse.global_position, interieur.global_transform * interieur.miroir)
		if d < DISTANCE_MIROIR and d < distance:
			cible = {"type": "atelier", "valeur": 0}
	return cible


func _mettre_a_jour_boutons(force: bool) -> void:
	var cible := cible_proche()
	var tableau := decouvrir.tableau_proche(joueuse.global_position) if decouvrir else -1
	if cible == _cible and tableau == _tableau and not force:
		return
	_cible = cible
	_tableau = tableau
	bouton_tableau.visible = tableau >= 0 and not get_tree().paused
	bouton_action.visible = not cible.is_empty() and not get_tree().paused
	match cible.get("type", ""):
		"porte":
			bouton_action.text = "Sortir" if cible["valeur"] == -1 else "Entrer"
			bouton_action.icon = null
		"cachette":
			bouton_action.text = "Regarder"
			bouton_action.icon = StyleJeu.icone_png("search")
		"rappel":
			bouton_action.text = "Me rappeler"
			bouton_action.icon = StyleJeu.icone_png("search")
		"coffre":
			bouton_action.text = "Ouvrir le coffre"
			bouton_action.icon = StyleJeu.icone_png("star")
		"atelier":
			bouton_action.text = "Atelier"
			bouton_action.icon = StyleJeu.icone_png("star")
	bouton_sortir.visible = maison_actuelle != 0 and not get_tree().paused


func _action() -> void:
	match _cible.get("type", ""):
		"porte":
			if _cible["valeur"] == -1:
				sortir()
			else:
				demander_entree(_cible["valeur"])
		"cachette", "rappel":
			regarder_cachette(_cible["valeur"])
		"coffre":
			ouvrir_coffre()
		"atelier":
			ouvrir_atelier()


# --- Découvrir : figer le monde, cartes --------------------------------------------------

## Fige (ou relance) le monde : arbre en pause, joystick relâché et masqué, boutons cachés.
## L'interface des cartes, du choix et de l'espace parents tourne toujours.
func figer(oui: bool) -> void:
	get_tree().paused = oui
	joystick.relacher()
	joystick.visible = not oui
	if oui:
		bouton_action.visible = false
		bouton_sortir.visible = false
		bouton_tableau.visible = false
	else:
		_mettre_a_jour_boutons(true)


## Regarde l'objet de la cachette `k` (indice dans decouvrir.cachettes) : fige le monde, ouvre la carte.
## En mode « Se rappeler », ouvre la carte de rappel de la cachette `k` (rappel.cachettes).
func regarder_cachette(k: int) -> void:
	if rappel:
		rappeler_cachette(k)
		return
	if decouvrir == null or carte.est_ouverte() or en_transition:
		return
	var i := decouvrir.element_a_montrer(k)
	var vu := decouvrir.marquer_vu(i)
	figer(true)
	carte.ouvrir_element(decouvrir.liste, i, decouvrir.cachettes[k]["nom"], vu["premiere_fois"])


## Regarde le tableau `k` : l'image en grand, avec le titre de sa leçon.
func regarder_tableau(k: int) -> void:
	if decouvrir == null or carte.est_ouverte() or en_transition:
		return
	figer(true)
	carte.ouvrir_tableau(decouvrir.tableaux[k]["texture"], decouvrir.tableaux[k]["titre"])


func _carte_fermee() -> void:
	if decouvrir and not carte.est_ouverte():
		var etoiles := decouvrir.terminer_si_tout_vu()
		if etoiles > 0:
			carte.ouvrir_bravo(decouvrir.total(), etoiles, Sauvegarde.etoiles())
			return
	figer(false)


func _afficher_compteur(vus: int, total: int) -> void:
	compteur_vus.visible = decouvrir != null or rappel != null
	compteur_vus.text = ("Fait %d/%d" if rappel else "Vus %d/%d") % [vus, total]


# --- Se rappeler (étape 5) -----------------------------------------------------------------

func _commencer_rappel() -> void:
	if rappel:
		rappel.queue_free()
	var l = Listes.liste_de_maison(maison_actuelle)
	rappel = SeRappeler.creer(interieur, maison_actuelle, l, _ids_rappel)
	interieur.add_child(rappel)
	rappel.compteur_change.connect(_afficher_compteur)
	_afficher_compteur(rappel.faits_paquet(), rappel.total_paquet())


## Ouvre la carte de rappel de la cachette `k` : fige le monde.
func rappeler_cachette(k: int) -> void:
	if rappel == null or carte_rappel.est_ouverte() or en_transition:
		return
	var i := rappel.element_a_montrer(k)
	if i < 0:
		return
	_element_rappel = i
	figer(true)
	var motif := rappel.motif(i) if rappel.type_liste() != "revision" else {}
	carte_rappel.ouvrir_rappel(rappel.liste, i, rappel.cachettes[k]["nom"], rappel.niveau_depart, motif)


## Elle s'est évaluée : la boîte change (sauvegardée tout de suite) ; à la fin du paquet, le
## suivant, ou l'écran de fin.
func _verdict_rappel(points: float) -> void:
	if rappel == null or _element_rappel < 0:
		figer(false)
		return
	# Mots et langue : la dictée (saisie, lettres attendues) part avec le verdict (étape 5b).
	rappel.verdict(_element_rappel, points, carte_rappel.derniere_reponse)
	_element_rappel = -1
	if rappel.paquet_fait() and not rappel.paquet_suivant():
		var r := rappel.terminer()
		carte_rappel.ouvrir_resultats(r, str(rappel.liste.get("nom", "")))
		return
	figer(false)


func _carte_rappel_fermee() -> void:
	_element_rappel = -1
	figer(false)


func _rejouer_rappel() -> void:
	if rappel and maison_actuelle != 0:
		_ids_rappel = []
		_commencer_rappel()
	figer(false)


# --- Le coffre (étape 5) ------------------------------------------------------------------

func ouvrir_coffre() -> void:
	if coffre == null or jeu_coffre.est_ouvert() or en_transition:
		return
	figer(true)
	jeu_coffre.ouvrir(maison_actuelle, Listes.liste_de_maison(maison_actuelle))


# --- L'atelier (étape 6) -------------------------------------------------------------------

## Ouvre l'atelier : la joueuse est posée devant le miroir, de dos à lui (la caméra de l'atelier
## la regarde depuis la pièce), et le monde est figé.
func ouvrir_atelier() -> void:
	if interieur == null or interieur.miroir == Vector3.INF or atelier.est_ouvert() or en_transition:
		return
	var base := interieur.global_basis * Basis(Vector3.UP, interieur.angle_miroir)
	var point := interieur.global_transform * interieur.miroir + base.z * 0.8
	var devant := base.z
	_placer(point, atan2(devant.x, devant.z))
	figer(true)
	atelier.ouvrir(joueuse.get_node("Modele") as ModelePersonnage, self)


func _unhandled_input(evenement: InputEvent) -> void:
	if not evenement is InputEventScreenTouch:
		return
	if evenement.pressed:
		_touchers[evenement.index] = [evenement.position, Time.get_ticks_msec()]
		return
	if not _touchers.has(evenement.index):
		return
	var debut: Array = _touchers[evenement.index]
	_touchers.erase(evenement.index)
	# Un toucher bref et immobile : on regarde ce qu'il vise.
	if evenement.position.distance_to(debut[0]) < 24.0 and Time.get_ticks_msec() - int(debut[1]) < 500:
		toucher_ecran(evenement.position)


## Les cibles qu'on peut toucher dans la pièce : [{ type, indice, position (monde) }].
func cibles_actives() -> Array:
	var cibles: Array = []
	if interieur == null:
		return cibles
	if decouvrir:
		cibles = decouvrir.cibles()
	elif rappel:
		cibles = rappel.cibles()
	elif coffre:
		cibles = [{"type": "coffre", "indice": 0, "position": coffre.centre()}]
	if interieur.miroir != Vector3.INF:
		cibles = cibles + [{"type": "atelier", "indice": 0, "position": interieur.miroir + Vector3(0, 0.95, 0)}]
	for c: Dictionary in cibles:
		c["position"] = interieur.global_transform * (c["position"] as Vector3)
	return cibles


## La cible projetée à l'écran la plus proche de `position_ecran`, à moins de RAYON_TOUCHER
## (ramené à l'échelle de l'écran), même cachée par un meuble ; à égalité (8 px), la plus proche
## de la joueuse. {} s'il n'y en a pas.
func cible_au_toucher(position_ecran: Vector2) -> Dictionary:
	var cam := camera.camera
	var ecran := get_viewport().get_visible_rect()
	var rayon := RAYON_TOUCHER * ecran.size.y / 820.0
	var meilleure := {}
	var meilleur_ecart := INF
	var meilleure_distance := INF
	for c: Dictionary in cibles_actives():
		var p: Vector3 = c["position"]
		if cam.is_position_behind(p):
			continue
		var projete := cam.unproject_position(p)
		if not ecran.has_point(projete):
			continue
		var ecart := projete.distance_to(position_ecran)
		if ecart > rayon:
			continue
		var distance := joueuse.global_position.distance_to(p)
		if ecart < meilleur_ecart - 8.0 or (absf(ecart - meilleur_ecart) <= 8.0 and distance < meilleure_distance):
			meilleure = c
			meilleur_ecart = ecart
			meilleure_distance = distance
	return meilleure


## Toucher l'écran : d'abord une cible de la pièce (en espace écran, cible_au_toucher()), sinon un
## rayon depuis la caméra : toucher une porte fait entrer ou sortir.
func toucher_ecran(position_ecran: Vector2) -> bool:
	if en_transition:
		return false
	var choisie := cible_au_toucher(position_ecran)
	if not choisie.is_empty():
		if _distance_sol(joueuse.global_position, choisie["position"]) > PORTEE_TOUCHER:
			return false
		match choisie["type"]:
			"tableau":
				regarder_tableau(choisie["indice"])
			"coffre":
				ouvrir_coffre()
			"atelier":
				ouvrir_atelier()
			_:
				regarder_cachette(choisie["indice"])
		return true
	var cam := camera.camera
	var origine := cam.project_ray_origin(position_ecran)
	var fin := origine + cam.project_ray_normal(position_ecran) * 60.0
	var requete := PhysicsRayQueryParameters3D.create(origine, fin, MaisonExterieure.COUCHE_INTERACTIFS)
	requete.collide_with_areas = true
	requete.collide_with_bodies = false
	# Dedans, la caméra peut être derrière le mur de la porte (maison de poupée) : la porte serait
	# touchée la première. On regarde donc tout ce que le rayon traverse, et un objet ou un tableau
	# passe avant la porte.
	var zone: Node3D = null
	for essai in 6:
		var resultat := get_world_3d().direct_space_state.intersect_ray(requete)
		if resultat.is_empty():
			break
		var touche := resultat["collider"] as Node3D
		if zone == null:
			zone = touche
		if touche.has_meta("cachette") or touche.has_meta("tableau"):
			zone = touche
			break
		requete.exclude = requete.exclude + [resultat["rid"]]
	if zone == null:
		return false
	if _distance_sol(joueuse.global_position, zone.global_position) > PORTEE_TOUCHER:
		return false
	if zone.has_meta("cachette"):
		regarder_cachette(int(zone.get_meta("cachette")))
		return true
	if zone.has_meta("tableau"):
		regarder_tableau(int(zone.get_meta("tableau")))
		return true
	if maison_actuelle != 0:
		sortir()
		return true
	if zone.has_meta("maison"):
		demander_entree(int(zone.get_meta("maison")))
		return true
	return false


# --- Interface ----------------------------------------------------------------

func _creer_interface() -> void:
	var interface := $Interface
	bouton_action = _gros_bouton("Entrer", 44)
	bouton_action.name = "BoutonAction"
	bouton_action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_action.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_action.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_action.offset_bottom = -40
	bouton_action.offset_left = -220
	bouton_action.offset_right = 220
	bouton_action.add_theme_constant_override("icon_max_width", 52)
	bouton_action.add_theme_constant_override("h_separation", 14)
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		bouton_action.add_theme_color_override(etat, Color(0.36, 0.22, 0.36))
	bouton_action.offset_top = -40 - 120
	bouton_action.pressed.connect(_action)
	bouton_action.visible = false
	interface.add_child(bouton_action)
	# Au-dessus du gros bouton (un tableau est souvent au-dessus d'un meuble qui porte un objet).
	bouton_tableau = _gros_bouton("Regarder le tableau", 32)
	bouton_tableau.name = "BoutonTableau"
	bouton_tableau.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_tableau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_tableau.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_tableau.offset_left = -220
	bouton_tableau.offset_right = 220
	bouton_tableau.offset_bottom = -40 - 120 - 18
	bouton_tableau.offset_top = -40 - 120 - 18 - 92
	bouton_tableau.pressed.connect(func() -> void:
		if _tableau >= 0:
			regarder_tableau(_tableau))
	bouton_tableau.visible = false
	interface.add_child(bouton_tableau)
	bouton_sortir = _gros_bouton("Sortir", 34)
	bouton_sortir.name = "BoutonSortir"
	bouton_sortir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bouton_sortir.offset_left = -220
	bouton_sortir.offset_right = -24
	bouton_sortir.offset_top = 24
	bouton_sortir.offset_bottom = 24 + 90
	bouton_sortir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bouton_sortir.pressed.connect(sortir)
	bouton_sortir.visible = false
	interface.add_child(bouton_sortir)
	compteur_vus = StyleJeu.pastille("")
	compteur_vus.name = "CompteurVus"
	compteur_vus.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compteur_vus.grow_horizontal = Control.GROW_DIRECTION_BOTH
	compteur_vus.offset_top = 20
	compteur_vus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compteur_vus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compteur_vus.visible = false
	interface.add_child(compteur_vus)
	choix_porte = ChoixPorte.new()
	choix_porte.name = "ChoixPorte"
	add_child(choix_porte)
	choix_porte.choisi.connect(_choix_fait)
	carte = CarteDecouverte.new()
	carte.name = "CarteDecouverte"
	add_child(carte)
	carte.fermee.connect(_carte_fermee)
	carte_rappel = CarteRappel.new()
	carte_rappel.name = "CarteRappel"
	add_child(carte_rappel)
	carte_rappel.verdict_donne.connect(_verdict_rappel)
	carte_rappel.fermee.connect(_carte_rappel_fermee)
	carte_rappel.rejouer_demande.connect(_rejouer_rappel)
	jeu_coffre = JeuCoffre.new()
	jeu_coffre.name = "JeuCoffre"
	add_child(jeu_coffre)
	jeu_coffre.fermee.connect(func() -> void: figer(false))
	atelier = Atelier.new()
	atelier.name = "Atelier"
	add_child(atelier)
	atelier.ferme.connect(func() -> void: figer(false))
	espace_parents = EspaceParents.new()
	espace_parents.name = "EspaceParents"
	add_child(espace_parents)
	# Le fondu, au-dessus de tout.
	var couche := CanvasLayer.new()
	couche.name = "Fondu"
	couche.layer = 10
	add_child(couche)
	_fondu = ColorRect.new()
	_fondu.name = "Noir"
	_fondu.color = Color(0, 0, 0, 0)
	_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	couche.add_child(_fondu)


func _gros_bouton(texte: String, taille_police: int) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.add_theme_font_size_override("font_size", taille_police)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.97, 0.92, 0.95) if etat != "pressed" else Color(1.0, 0.86, 0.9, 0.98)
		style.set_corner_radius_all(32)
		style.set_border_width_all(5)
		style.border_color = Color(0.95, 0.6, 0.72)
		style.set_content_margin_all(18)
		style.shadow_color = Color(0.4, 0.2, 0.3, 0.25)
		style.shadow_size = 6
		bouton.add_theme_stylebox_override(etat, style)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		bouton.add_theme_color_override(etat, Color(0.36, 0.22, 0.36))
	return bouton
