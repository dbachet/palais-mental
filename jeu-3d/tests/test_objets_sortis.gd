extends "res://tests/cas_de_test.gd"
## Demandes du parent (3 déc. 2026) :
## - « pouvoir sortir les objets dans la montagne, à la piscine aussi, et une fois sortis, on doit pouvoir
##   soit utiliser (manger, jouer, petite animation) soit les remettre dans le sac » : sortir et reprendre
##   à la montagne et à la piscine (jamais dans l'eau, relus après relance), le maximum par lieu, l'action
##   de chaque genre d'objet sorti (Manger, Jouer de la musique, Allumer, Toucher) avec « Remettre dans le
##   sac » à côté ;
## - magasin « de meubles » => « Meubles », « d'habits » => « Vêtements » ;
## - « possibilité de modifier le temps de jeu depuis la partie parents » : les réglages (offertes, par
##   séance, maximum, illimité), écrits, relus, et la migration du schéma 12.
## La Sauvegarde est redirigée vers user://tests_objets_sortis/… ; le temps de jeu ne tourne pas.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-03"

var _dossier := ""
var _chemin := ""


func _init() -> void:
	_dossier = "user://tests_objets_sortis/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	_chemin = _dossier + "sauvegarde_%d.json" % randi()
	Sauvegarde.utiliser(_chemin)
	Sauvegarde.garder_placements([])


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal(numero := 0) -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	if numero != 0:
		await principal.entrer(numero)
	return principal


func _attendre(secondes: float) -> void:
	for i in int(round(secondes * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


## Pose la joueuse en (x, z) du lieu où elle est, sur son sol, tournée de `regard` (radians : 0 vers +z).
func _poser(principal: Node, xz: Vector2, regard: float) -> void:
	var joueuse: Joueuse = principal.joueuse
	var ici: ObjetsDehors = principal.objets_ici()
	joueuse.global_position = ici.to_global(Vector3(xz.x, ici.sol(xz) + 0.03, xz.y))
	joueuse.rotation.y = regard
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame
	principal._mettre_a_jour_boutons(true)


## Sort le premier objet du sac avec le panneau ; vrai si c'est fait.
func _sortir(principal: Node) -> bool:
	principal.ouvrir_sac()
	if principal.panneau_sac.lieu != "dehors" or not principal.panneau_sac.bouton_sortir.visible:
		principal.panneau_sac.fermer()
		return false
	principal.panneau_sac.choisir(Bagages.SAC, 0)
	principal.panneau_sac.bouton_sortir.pressed.emit()
	var fait: bool = not principal.panneau_sac.visible
	if not fait:
		principal.panneau_sac.fermer()
	return fait


## La joueuse au sud de l'objet sorti de rang `k` (à `recul` m), tournée vers lui.
func _devant_objet(principal: Node, k: int, recul := 0.75) -> void:
	var o: Dictionary = principal.objets_ici().objets[k]
	var xz: Vector2 = o["position"]
	await _poser(principal, xz + Vector2(0, recul), PI)


# ---------------------------------------------------------------------------------------
# Sortir et reprendre à la montagne et à la piscine
# ---------------------------------------------------------------------------------------

func _sortir_et_reprendre(numero: int, places: Array, nom: String) -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	Bagages.mettre(Bagages.SAC, "deco:pizza")
	Bagages.mettre(Bagages.SAC, "meuble:radio")
	var principal: Node = await _principal(numero)
	verifier(principal.objets_ici() != null and principal.objets_ici().lieu == numero, "%s : ses objets sortis" % nom)
	principal.ouvrir_sac()
	verifier(principal.panneau_sac.lieu == "dehors" and principal.panneau_sac.bouton_sortir.visible, "%s : on peut sortir" % nom)
	principal.panneau_sac.fermer()
	var sortie := false
	for p: Array in places:
		await _poser(principal, p[0], p[1])
		if await _sortir(principal):
			sortie = true
			break
	if not verifier(sortie, "%s : la pizza est sortie" % nom):
		principal.free()
		_remettre()
		return
	var dehors := Bagages.dehors(numero)
	verifier(dehors.size() == 1 and dehors[0]["cle"] == "deco:pizza" and Bagages.contenu(Bagages.SAC) == ["meuble:radio"],
			"%s : posée là (lieu %d), sauvegardée" % [nom, numero])
	verifier(Bagages.dehors(Bagages.LIEU_VILLAGE).is_empty(), "%s : rien dans le village" % nom)
	var p := Vector2(float(dehors[0]["position"][0]), float(dehors[0]["position"][1]))
	var pied: Vector3 = principal.objets_ici().to_local(principal.joueuse.global_position)
	verifier(p.distance_to(Vector2(pied.x, pied.z)) < 1.0, "%s : devant elle" % nom)
	await _attendre(0.8)
	var ici: ObjetsDehors = principal.objets_ici()
	verifier(ici.objets.size() == 1 and ici.get_node_or_null("Objets") != null, "%s : on la voit par terre" % nom)
	var y: float = ici.objets[0]["transformation"].origin.y
	verifier(absf(y - ici.sol(p)) < 0.1 or numero == Bagages.LIEU_MONTAGNE, "%s : sur le sol" % nom)
	# Elle ressort, revient : toujours là ; relance du jeu aussi.
	await principal.sortir()
	verifier(principal.objets_dehors.objets.is_empty(), "%s : pas dans le village" % nom)
	await principal.entrer(numero)
	verifier(principal.objets_ici().objets.size() == 1, "%s : toujours là au retour" % nom)
	principal.free()
	Sauvegarde.utiliser(_chemin)
	verifier(Bagages.dehors(numero).size() == 1 and Bagages.hors_maison("deco:pizza") == 1, "%s : relue" % nom)
	principal = await _principal(numero)
	ici = principal.objets_ici()
	verifier(ici.objets.size() == 1 and (ici.objets[0]["position"] as Vector2).distance_to(p) < 0.002, "%s : relue à sa place" % nom)
	# Près d'elle : « Manger » (gros bouton) et « Remettre dans le sac » au-dessus.
	await _devant_objet(principal, 0)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Manger",
			"%s : « Manger » (%s)" % [nom, principal.bouton_action.text])
	verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Remettre dans le sac",
			"%s : « Remettre dans le sac » (%s)" % [nom, principal.bouton_mettre.text])
	verifier(not principal.bouton_maillot.visible and not principal.bouton_feu.visible, "%s : deux gros boutons, pas plus" % nom)
	verifier(principal.mettre_dans_le_sac(), "%s : remise dans le sac" % nom)
	verifier(Bagages.dehors(numero).is_empty() and Bagages.contenu(Bagages.SAC).count("deco:pizza") == 1 and ici.objets.is_empty(),
			"%s : plus dehors, dans le sac (une seule)" % nom)
	principal.free()
	_remettre()


func test_sortir_et_reprendre_a_la_montagne() -> void:
	await _sortir_et_reprendre(Bagages.LIEU_MONTAGNE, [[Vector2(3.2, 6.2), PI], [Vector2(4.0, 8.0), 0.0], [Vector2(0.0, 12.0), PI * 0.5]],
			"montagne")


func test_sortir_et_reprendre_a_la_piscine() -> void:
	await _sortir_et_reprendre(Bagages.LIEU_PISCINE, [[Vector2(-2.0, 7.0), PI * 0.5], [Vector2(2.0, 8.5), -PI * 0.5],
			[Vector2(10.0, 7.0), PI]], "piscine")


func test_jamais_dans_l_eau() -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	Bagages.mettre(Bagages.SAC, "deco:pizza")
	var principal: Node = await _principal(Piscine.NUMERO)
	# Au bord du grand bassin, tournée vers l'eau : pas de place.
	await _poser(principal, Vector2(0.0, 1.6), PI)
	verifier(principal.place_dehors(principal.joueuse.global_position + principal.joueuse.global_basis.z * 0.6) == Vector3.INF,
			"piscine : pas dans le bassin")
	verifier(not await _sortir(principal) and Bagages.contenu(Bagages.SAC) == ["deco:pizza"], "piscine : rien ne sort vers l'eau")
	# La pataugeoire non plus.
	var c: Vector2 = Piscine.PATAUGEOIRE["centre"]
	await _poser(principal, c + Vector2(0, Piscine.PATAUGEOIRE["rayon"] + 0.4), PI)
	verifier(principal.place_dehors(principal.joueuse.global_position + principal.joueuse.global_basis.z * 0.6) == Vector3.INF,
			"piscine : pas dans la pataugeoire")
	await principal.sortir()
	# L'étang de la montagne non plus.
	await principal.entrer(Montagne.NUMERO)
	var e := Montagne.ETANG + Vector2(0, Montagne.RAYON_ETANG + 0.5)
	await _poser(principal, e, PI)
	verifier(principal.place_dehors(principal.joueuse.global_position + principal.joueuse.global_basis.z * 0.6) == Vector3.INF,
			"montagne : pas dans l'étang")
	# Hors de là où l'on marche non plus (bord est du camp).
	var bord := Vector2(Montagne.MARCHE.end.x - 0.4, 6.0)
	await _poser(principal, bord, PI * 0.5)
	verifier(principal.place_dehors(principal.objets_ici().to_global(Vector3(bord.x + 0.6, principal.objets_ici().sol(bord), bord.y)))
			== Vector3.INF or Montagne.zone_de_marche(bord + Vector2(1.1, 0)), "montagne : pas hors de la zone de marche")
	principal.free()
	_remettre()


func test_maximum_par_lieu_et_relecture() -> void:
	_rediriger()
	for lieu: int in Bagages.LIEUX:
		verifier(Bagages.dehors_max(lieu) > 0, "un maximum pour le lieu %d" % lieu)
	verifier(Bagages.dehors_max(Bagages.LIEU_PISCINE) < Bagages.dehors_max(Bagages.LIEU_VILLAGE)
			and Bagages.dehors_max(Bagages.LIEU_MONTAGNE) <= Bagages.dehors_max(Bagages.LIEU_VILLAGE), "moins à la piscine et à la montagne")
	verifier(Bagages.dehors_max(3) == 0 and not Bagages.deposer("objet:apple", 3, Vector2.ZERO, 0.0), "pas dans une maison de révision")
	for i in Bagages.dehors_max(Bagages.LIEU_PISCINE):
		Bagages.deposer("objet:apple", Bagages.LIEU_PISCINE, Vector2(i * 0.3, 5.0), 0.0)
	verifier(Bagages.dehors_plein(Bagages.LIEU_PISCINE) and not Bagages.deposer("objet:apple", Bagages.LIEU_PISCINE, Vector2(-5, 5), 0.0),
			"piscine pleine à %d" % Bagages.dehors_max(Bagages.LIEU_PISCINE))
	verifier(not Bagages.dehors_plein(Bagages.LIEU_VILLAGE) and Bagages.deposer("objet:pear", Bagages.LIEU_VILLAGE, Vector2(1, 1), 0.5),
			"le village a encore de la place")
	verifier(Bagages.deposer("deco:pie", Bagages.LIEU_MONTAGNE, Vector2(2.5, 3.25), 1.0, 0.625), "posée sur un rocher")
	Sauvegarde.utiliser(_chemin)
	var m := Bagages.dehors(Bagages.LIEU_MONTAGNE)
	verifier(m.size() == 1 and is_equal_approx(float(m[0]["hauteur"]), 0.625), "la hauteur est relue")
	verifier(Bagages.dehors(Bagages.LIEU_PISCINE).size() == Bagages.dehors_max(Bagages.LIEU_PISCINE)
			and Bagages.dehors(Bagages.LIEU_VILLAGE).size() == 1, "chaque lieu relu")
	# Relecture propre : un lieu inconnu est oublié (l'objet revient à Ma maison), trop d'objets aussi.
	var trop: Array = []
	for i in 30:
		trop.append({"cle": "objet:apple", "lieu": 9, "position": [i, 0], "angle": 0})
	trop.append({"cle": "objet:apple", "lieu": 4, "position": [0, 0], "angle": 0})
	trop.append({"cle": "objet:apple", "lieu": "piscine", "position": [0, 0], "angle": 0})
	trop.append({"cle": "objet:apple", "lieu": 10, "position": [0, 0], "angle": 0, "hauteur": "haut"})
	var propre: Dictionary = SauvegardeScript.bagages_propres({"dehors": trop})
	var a_la_piscine: Array = propre["dehors"].filter(func(o: Dictionary) -> bool: return o["lieu"] == 9)
	verifier(a_la_piscine.size() == Bagages.dehors_max(Bagages.LIEU_PISCINE), "pas plus que le maximum de la piscine")
	verifier(propre["dehors"].size() == a_la_piscine.size() + 1 and not propre["dehors"][-1].has("hauteur"),
			"lieu inconnu oublié, hauteur mal formée oubliée")
	_remettre()


# ---------------------------------------------------------------------------------------
# Utiliser les objets sortis
# ---------------------------------------------------------------------------------------

func test_actions_des_objets_sortis() -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	var cles := ["deco:pizza", "meuble:radio", "meuble:lampSquareTable", "offert:books"]
	for k in cles.size():
		Bagages.deposer(cles[k], Bagages.LIEU_VILLAGE, Vector2(-6.0 + 4.0 * k, 9.0), 0.0)
	var principal: Node = await _principal(0)
	var ici: ObjetsDehors = principal.objets_ici()
	var actions: ActionsMaison = principal.actions_village
	verifier(ici.objets.size() == 4 and actions.dehors.size() == 4, "quatre objets sortis, quatre actions")
	var attendus := {"deco:pizza": "Manger", "meuble:radio": "Jouer de la musique", "meuble:lampSquareTable": "Allumer",
			"offert:books": "Toucher"}
	for k in ici.objets.size():
		var cle: String = ici.objets[k]["cle"]
		await _devant_objet(principal, k)
		verifier(principal.bouton_action.visible and principal.bouton_action.text == attendus[cle],
				"%s : « %s » (%s)" % [cle, attendus[cle], principal.bouton_action.text])
		verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Remettre dans le sac",
				"%s : « Remettre dans le sac » à côté" % cle)
		var avant := JSON.stringify(Sauvegarde.donnees)
		principal.bouton_action.pressed.emit()
		verifier(principal.joueuse.occupee, "%s : elle s'en sert" % cle)
		await get_tree().process_frame
		principal._mettre_a_jour_boutons(true)
		verifier(not principal.bouton_mettre.visible, "%s : pas de « Remettre » pendant l'action" % cle)
		match cle:
			"deco:pizza":
				await _attendre(0.9)
				var p := (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage
				verifier(p.animation_jouee() == AnimationManger.NOM and p.squelette.get_node_or_null("EnMain") != null,
						"pizza : l'animation Manger, la pizza dans sa main")
				verifier(ici.caches.size() == 1, "pizza : cachée par terre pendant qu'elle la mange")
				await _attendre(AnimationManger.DUREE + ActionsMaison.RETOUR_GOURMANDISE + 0.3)
				verifier(ici.caches.is_empty() and Bagages.dehors().size() == 4, "pizza : revenue à sa place (pas perdue)")
			"meuble:radio":
				await _attendre(1.2)
				verifier(actions.get_node_or_null("Notes") != null, "radio : des notes de musique")
				await _attendre(ActionsMaison.DUREES["musique"])
				verifier(actions.get_node_or_null("Notes") == null, "radio : plus de notes après")
			"meuble:lampSquareTable":
				await _attendre(ActionsMaison.FIN_INTERAGIR + 0.3)
				verifier(actions.lampes.size() == 1, "lampe : allumée")
				principal._mettre_a_jour_boutons(true)
				verifier(principal.bouton_action.text == "Éteindre", "lampe : « Éteindre » ensuite")
			"offert:books":
				await _attendre(ActionsMaison.DUREE_PLACEMENT + ActionsMaison.INSTANT_TOUCHER + 0.15)
				verifier(actions.get_node_or_null("Paillettes") != null, "livres : de petites paillettes")
				await _attendre(ActionsMaison.FIN_INTERAGIR)
		verifier(not principal.joueuse.occupee and not actions.en_cours(), "%s : elle est libre ensuite" % cle)
		verifier(JSON.stringify(Sauvegarde.donnees) == avant, "%s : rien n'est écrit" % cle)
	# À la montagne : la même chose (une radio sortie là-bas).
	await principal.entrer(Montagne.NUMERO)
	Bagages.deposer("meuble:radio", Bagages.LIEU_MONTAGNE, Vector2(3.2, 7.0), 0.0)
	ici = principal.objets_ici()
	verifier(ici.objets.size() == 1 and principal.actions_maison.dehors.size() == 1, "montagne : la radio et son action")
	await _devant_objet(principal, 0)
	verifier(principal.bouton_action.text == "Jouer de la musique" and principal.bouton_mettre.visible,
			"montagne : « Jouer de la musique » et « Remettre dans le sac » (%s)" % principal.bouton_action.text)
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Noms des magasins
# ---------------------------------------------------------------------------------------

func test_noms_des_magasins() -> void:
	_rediriger()
	var principal: Node = await _principal(0)
	var village: Village = principal.village
	verifier(village.maison(7).nom == "Vêtements" and village.maison(8).nom == "Meubles", "enseignes « Vêtements » et « Meubles »")
	verifier(village.maison(7).etiquette_nom.text == "Vêtements" and village.maison(8).etiquette_nom.text == "Meubles", "écrites sur les plaques")
	for n in [7, 8]:
		var i := Interieur.creer(n)
		verifier(i.nom == ("Vêtements" if n == 7 else "Meubles"), "intérieur %d : « %s »" % [n, i.nom])
		i.free()
	var cfg := ConfigFile.new()
	cfg.load("res://donnees/enquete.cfg")
	var textes := JSON.stringify(cfg.get_value("lieux", "liste", [])) if cfg.has_section_key("lieux", "liste") else FileAccess.get_file_as_string("res://donnees/enquete.cfg")
	verifier(textes.contains("Vêtements") and textes.contains("Meubles"), "l'enquête dit « Vêtements » et « Meubles »")
	# Nulle part l'enfant ne lit les anciens noms.
	for fichier in ["res://donnees/village.cfg", "res://donnees/enquete.cfg", "res://donnees/maisons/maison_7.cfg",
			"res://donnees/maisons/maison_8.cfg"]:
		var lignes := FileAccess.get_file_as_string(fichier).split("\n")
		var vus := Array(lignes).filter(func(l: String) -> bool:
			return not l.begins_with(";") and (l.contains("Magasin de meubles") or l.contains("outique d'habits")
					or l.contains("magasin de meubles") or l.contains("boutique d'habits")))
		verifier(vus.is_empty(), "%s : plus d'ancien nom" % fichier)
	verifier(PanneauSac.MESSAGE_AILLEURS.contains("piscine") and PanneauSac.MESSAGE_AILLEURS.contains("montagne"),
			"le panneau du sac dit où l'on sort les objets")
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Temps de jeu réglé par les parents
# ---------------------------------------------------------------------------------------

func test_reglages_du_temps_de_jeu() -> void:
	_rediriger()
	verifier(TempsJeu.reglages() == {"offert": 15, "seance": 5, "max": 45, "illimite": false}, "au départ : 15 / +5 / 45, compté")
	verifier(TempsJeu.minutes_du_jour() == 15 and is_equal_approx(TempsJeu.restant(), 900.0), "15 minutes aujourd'hui")
	TempsJeu.changer_reglages({"offert": 30, "seance": 10, "max": 60, "illimite": false})
	verifier(TempsJeu.minutes_du_jour() == 30 and is_equal_approx(TempsJeu.restant(), 1800.0), "30 minutes offertes : recalculé tout de suite")
	verifier(TempsJeu.gagner_seance() == 10 and TempsJeu.minutes_du_jour() == 40, "+10 par séance")
	verifier(TempsJeu.gagner_seance() == 10 and TempsJeu.gagner_seance() == 10 and TempsJeu.minutes_du_jour() == 60
			and TempsJeu.gagner_seance() == 0, "jusqu'au maximum de 60")
	# Elle a joué 50 minutes ; le maximum baisse à 45 : il ne reste rien (jamais négatif).
	var t := TempsJeu.etat()
	t["utilise"] = 50.0 * 60.0
	Sauvegarde.garder_temps_jeu(t)
	TempsJeu.changer_reglages({"offert": 30, "seance": 10, "max": 45, "illimite": false})
	verifier(TempsJeu.restant() == 0.0 and not TempsJeu.peut_jouer(), "maximum sous le temps joué : plus rien, jamais négatif")
	TempsJeu.changer_reglages({"offert": 30, "seance": 10, "max": 60, "illimite": false})
	verifier(is_equal_approx(TempsJeu.restant(), 600.0), "maximum remonté : 10 minutes rendues")
	# Illimité : le temps ne compte plus.
	TempsJeu.condition = func() -> bool: return true
	TempsJeu.changer_reglages({"offert": 30, "seance": 10, "max": 60, "illimite": true})
	TempsJeu.activite()
	verifier(TempsJeu.peut_jouer() and not TempsJeu.compte() and TempsJeu.texte() == "Temps libre", "illimité : « Temps libre », ne compte pas")
	var avant := float(TempsJeu.etat()["utilise"])
	TempsJeu.avancer(30.0)
	TempsJeu.sauver()
	verifier(float(TempsJeu.etat()["utilise"]) == avant and TempsJeu.minutes_a_gagner() == 0, "illimité : rien n'est compté, rien à gagner")
	TempsJeu.condition = Callable()
	# Relu tel quel ; des valeurs hors bornes sont ramenées dedans.
	Sauvegarde.utiliser(_chemin)
	verifier(TempsJeu.reglages() == {"offert": 30, "seance": 10, "max": 60, "illimite": true}, "relu après relance")
	Sauvegarde.garder_temps_parents({"offert": 500, "seance": -3, "max": 2, "illimite": "oui"})
	verifier(Sauvegarde.temps_parents() == {"offert": 120, "seance": 0, "max": 120, "illimite": false}, "bornes : 0–120, 0–30, max ≥ offertes")
	_remettre()


func test_espace_parents_temps_de_jeu() -> void:
	_rediriger()
	var principal: Node = await _principal(0)
	var espace: EspaceParents = principal.get_node("EspaceParents")
	espace.ouvrir()
	verifier(espace.calcul.visible and not espace.panneau.visible, "toujours derrière le calcul")
	espace.saisie = str(espace.question.x * espace.question.y)
	espace.valider()
	verifier(espace.panneau.visible and espace.find_child("TempsDeJeu", true, false) != null, "la section « Temps de jeu »")
	var r: Dictionary = espace.rangees_temps
	verifier(r["offert"]["valeur"].text == "15 min" and r["seance"]["valeur"].text == "+5 min" and r["max"]["valeur"].text == "45 min",
			"15 min, +5 min, 45 min")
	verifier(espace.bouton_illimite_non.button_pressed and not espace.bouton_illimite_oui.button_pressed, "illimité : non")
	(r["offert"]["plus"] as Button).pressed.emit()
	verifier(TempsJeu.reglages()["offert"] == 20 and r["offert"]["valeur"].text == "20 min", "+ : 20 minutes offertes")
	verifier(TempsJeu.minutes_du_jour() == 20 and espace._etiquette_reste.text.contains("20 min"), "le temps du jour suit")
	for i in 3:
		(r["seance"]["moins"] as Button).pressed.emit()
	verifier(TempsJeu.reglages()["seance"] == 0 and (r["seance"]["moins"] as Button).disabled, "par séance : 0 au moins, − grisé")
	for i in 10:
		(r["max"]["moins"] as Button).pressed.emit()
	verifier(TempsJeu.reglages()["max"] == 20 and (r["max"]["moins"] as Button).disabled, "le maximum ne descend pas sous les offertes")
	(r["offert"]["plus"] as Button).pressed.emit()
	verifier(TempsJeu.reglages()["offert"] == 25 and TempsJeu.reglages()["max"] == 25, "plus d'offertes : le maximum suit")
	for i in 40:
		(r["max"]["plus"] as Button).pressed.emit()
	verifier(TempsJeu.reglages()["max"] == 180 and (r["max"]["plus"] as Button).disabled and r["max"]["valeur"].text == "3 h",
			"180 minutes au plus (3 h)")
	espace.bouton_illimite_oui.pressed.emit()
	espace.bouton_illimite_oui.toggled.emit(true)
	verifier(TempsJeu.illimite() and (r["offert"]["plus"] as Button).disabled, "illimité : oui, les + et - grisés")
	espace.fermer()
	verifier(not get_tree().paused, "fermé, le jeu reprend")
	principal.free()
	Sauvegarde.utiliser(_chemin)
	verifier(Sauvegarde.temps_parents() == {"offert": 25, "seance": 0, "max": 180, "illimite": true}, "écrit dans la sauvegarde")
	_remettre()


func test_migration_du_schema_12() -> void:
	_rediriger()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	var fichier := _dossier + "schema12_%d.json" % randi()
	var ancien := SauvegardeScript.vide()
	ancien["schema"] = 12
	ancien.erase("temps_parents")
	ancien["temps_jeu"] = {"date": JOUR, "utilise": 120.0, "gagne": 5}
	ancien["bagages"]["dehors"] = [{"cle": "deco:mug", "lieu": 0, "position": [3.2, -1.5], "angle": 1.57}]
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	f.store_string(JSON.stringify(ancien))
	f.close()
	s.utiliser(fichier)
	verifier(SauvegardeScript.SCHEMA == 13 and s.schema_lu == 12 and s.donnees["schema"] == 13, "schéma 12 lu, migré au 13")
	verifier(s.donnees["temps_parents"] == {"offert": 15, "seance": 5, "max": 45, "illimite": false}, "réglages du temps : ceux de départ")
	verifier(s.donnees["temps_jeu"]["gagne"] == 5 and s.donnees["bagages"]["dehors"].size() == 1
			and s.donnees["bagages"]["dehors"][0]["lieu"] == 0, "le reste ne change pas")
	s.garder_temps_parents({"offert": 10, "seance": 5, "max": 30, "illimite": false})
	var lu: Dictionary = SauvegardeScript.lire_fichier(fichier)
	verifier(int(lu["schema"]) == 13 and lu["temps_parents"]["offert"] == 10, "écrit au schéma 13")
	s.queue_free()
	_remettre()
