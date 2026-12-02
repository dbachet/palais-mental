extends "res://tests/cas_de_test.gd"
## Joystick virtuel : zone morte, normalisation, moitié gauche seulement, multitouch.


func _joystick() -> Joystick:
	var joystick := Joystick.new()
	add_child(joystick)
	joystick.set_anchors_preset(Control.PRESET_TOP_LEFT)
	joystick.size = Vector2(1180, 820)
	joystick.part_ecran = 0.5
	return joystick


func test_calcul_pur() -> void:
	verifier(Joystick.calculer_sortie(Vector2(10, 0), 100.0, 0.15) == Vector2.ZERO, "dans la zone morte : sortie nulle")
	var plein := Joystick.calculer_sortie(Vector2(0, -100), 100.0, 0.15)
	verifier_proche(plein.length(), 1.0, 0.0001, "au bord : force 1")
	verifier_proche(plein.y, -1.0, 0.0001, "vers le haut : y = -1")
	var loin := Joystick.calculer_sortie(Vector2(300, 400), 100.0, 0.15)
	verifier_proche(loin.length(), 1.0, 0.0001, "au-delà du bord : force limitée à 1")
	verifier_proche(loin.normalized().dot(Vector2(0.6, 0.8)), 1.0, 0.0001, "direction conservée")
	var milieu := Joystick.calculer_sortie(Vector2(57.5, 0), 100.0, 0.15)
	verifier_proche(milieu.x, 0.5, 0.0001, "à mi-chemin entre zone morte et bord : 0,5")


func test_toucher_simule() -> void:
	var joystick := _joystick()
	var r := joystick.rayon
	verifier(not joystick.toucher_debut(0, Vector2(900, 400)), "moitié droite : le joystick ne prend pas le doigt")
	verifier(not joystick.est_actif(), "toujours inactif")
	verifier(joystick.toucher_debut(1, Vector2(200, 600)), "moitié gauche : le joystick apparaît sous le pouce")
	verifier(joystick.sortie == Vector2.ZERO, "sortie nulle au posé")
	joystick.toucher_deplace(1, Vector2(200 + r * 0.1, 600))
	verifier(joystick.sortie == Vector2.ZERO, "petit glissement : zone morte")
	joystick.toucher_deplace(1, Vector2(200 + r * 3.0, 600))
	verifier_proche(joystick.sortie.x, 1.0, 0.0001, "glissé loin à droite : x = 1")
	verifier_proche(joystick.sortie.y, 0.0, 0.0001, "glissé loin à droite : y = 0")
	joystick.toucher_deplace(1, Vector2(200, 600 - r))
	verifier_proche(joystick.sortie.y, -1.0, 0.0001, "glissé vers le haut : y = -1")
	verifier(joystick.sortie.length() <= 1.0001, "longueur jamais au-dessus de 1")


func test_multitouch() -> void:
	var joystick := _joystick()
	joystick.toucher_debut(3, Vector2(150, 500))
	joystick.toucher_deplace(3, Vector2(150, 500 - joystick.rayon))
	verifier(not joystick.toucher_debut(4, Vector2(300, 600)), "un 2e doigt à gauche n'est pas pris")
	verifier(not joystick.toucher_deplace(4, Vector2(500, 600)), "le glissement d'un autre doigt est ignoré")
	verifier_proche(joystick.sortie.y, -1.0, 0.0001, "la sortie suit toujours le 1er doigt")
	verifier(not joystick.toucher_fin(4), "lever un autre doigt ne relâche pas")
	verifier(joystick.est_actif(), "toujours actif")
	verifier(joystick.toucher_fin(3), "lever le bon doigt relâche")
	verifier(joystick.sortie == Vector2.ZERO and not joystick.est_actif(), "sortie remise à zéro")


# --- Toucher court ou joystick (étape 5b, retour de Damien) -------------------------------------

func test_candidat_seuils_glisser_et_appui_long() -> void:
	var joystick := _joystick()
	verifier(joystick.toucher_debut(0, Vector2(200, 600)) and not joystick.est_actif(), "posé à gauche : candidat, pas encore le joystick")
	verifier(not joystick.toucher_deplace(0, Vector2(210, 606)), "glisser de 12 px : toujours candidat")
	verifier(not joystick.est_actif(), "pas actif sous le seuil")
	verifier(not joystick.toucher_fin(0, Vector2(210, 606)), "levé tôt et sans glisser : le relâcher n'est pas consommé (toucher de sélection)")
	verifier(not joystick.est_actif() and joystick.index_candidat == -1, "plus rien")
	# Glisser au-delà de 14 px : le joystick part du point de contact d'origine.
	joystick.toucher_debut(1, Vector2(200, 600))
	verifier(joystick.toucher_deplace(1, Vector2(200, 600 - joystick.rayon)), "glisser loin : c'est le joystick")
	verifier(joystick.est_actif() and joystick._centre == Vector2(200, 600), "centré sur le point d'origine")
	verifier_proche(joystick.sortie.y, -1.0, 0.0001, "toute la course comptée depuis l'origine")
	verifier(joystick.toucher_fin(1, Vector2(200, 600 - joystick.rayon)), "relâcher le joystick : consommé")
	# Appui long immobile : le joystick au bout de 0,25 s.
	joystick.toucher_debut(2, Vector2(300, 500))
	var debut: int = joystick._debut_candidat
	verifier(not joystick.activer_si_besoin(debut + 200), "0,2 s : toujours candidat")
	verifier(joystick.activer_si_besoin(debut + 260) and joystick.est_actif(), "0,26 s : le joystick")
	verifier(joystick.sortie == Vector2.ZERO, "immobile : sortie nulle")
	verifier(joystick.toucher_fin(2, Vector2(300, 500)), "relâcher : consommé (pas de sélection)")
	# Un toucher qui se lève après 0,25 s sans être passé par _process : joystick quand même.
	joystick.toucher_debut(3, Vector2(300, 500))
	joystick._debut_candidat -= 300
	verifier(joystick.toucher_fin(3, Vector2(300, 500)) and not joystick.est_actif(), "levé après 0,3 s : pas une sélection")


class _Rediriger:
	static func vers(dossier: String) -> void:
		var listes: Node = (Engine.get_main_loop() as SceneTree).root.get_node("Listes")
		listes.racine_listes = dossier + "listes/"
		listes.fichier_progression = dossier + "progression.json"
		listes.dossier_import = dossier + "import/"
		(Engine.get_main_loop() as SceneTree).root.get_node("Sauvegarde").utiliser(dossier + "sauvegarde.json")
		listes.demarrer()


func _toucher_ev(index: int, p: Vector2, appui: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = p
	e.pressed = appui
	return e


func _glisser_ev(index: int, de: Vector2, vers: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = vers
	e.relative = vers - de
	return e


func test_toucher_court_a_gauche_selectionne() -> void:
	_Rediriger.vers("user://tests_joystick/%d_%d/" % [Time.get_ticks_usec(), randi()])
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	(principal.camera as CameraSuivi).recentrage_auto = false
	await principal.entrer(1, "decouvrir")
	var d: Decouvrir = principal.decouvrir
	var cam: Camera3D = principal.camera.camera
	var joueuse: Joueuse = principal.joueuse
	var joystick: Joystick = principal.joystick
	var vue: Viewport = principal.get_viewport()
	var largeur := vue.get_visible_rect().size.x
	# Une place d'où un objet est à l'écran, dans la moitié gauche (là où le joystick écoute).
	var cible := Vector2.INF
	var k_cible := -1
	for depart in [principal.interieur.point_entree, Vector3(0, 0.05, 0.5), Vector3(1.2, 0.05, 1.2), Vector3(-1.2, 0.05, 1.2)]:
		for angle in range(0, 360, 30):
			joueuse.global_position = depart
			joueuse.rotation.y = deg_to_rad(angle)
			principal.camera.placer_immediatement()
			await get_tree().process_frame
			for k in d.cachettes.size():
				var p: Vector3 = principal.interieur.global_transform * (d.cachettes[k]["centre"] as Vector3)
				if not cam.is_position_in_frustum(p):
					continue
				var proj := cam.unproject_position(p)
				if proj.x > 80 and proj.x < largeur * 0.45 and proj.y > 120 and proj.y < 700 and principal.cible_au_toucher(proj).get("indice") == k:
					cible = proj
					k_cible = k
					break
			if k_cible >= 0:
				break
		if k_cible >= 0:
			break
	if not verifier(k_cible >= 0, "un objet dans la moitié gauche de l'écran"):
		await _remettre_joystick(principal)
		return
	# 1. Toucher court sur l'objet, à gauche : la carte s'ouvre ; le joystick ne démarre pas.
	vue.push_input(_toucher_ev(0, cible, true), true)
	verifier(not joystick.est_actif(), "posé : pas encore le joystick")
	await get_tree().process_frame
	vue.push_input(_toucher_ev(0, cible + Vector2(3, 2), false), true)
	verifier(principal.carte.est_ouverte() and get_tree().paused, "toucher court à gauche sur l'objet : sa carte s'ouvre")
	verifier(not joystick.est_actif(), "le joystick n'a pas démarré")
	principal.carte.fermer()
	await get_tree().process_frame
	verifier(not get_tree().paused and joystick.visible, "carte fermée : le monde repart")
	# 2. Glisser depuis l'objet : c'est le joystick, pas de sélection.
	vue.push_input(_toucher_ev(0, cible, true), true)
	vue.push_input(_glisser_ev(0, cible, cible + Vector2(10, -6)), true)
	verifier(not joystick.est_actif(), "11 px : pas encore")
	vue.push_input(_glisser_ev(0, cible + Vector2(10, -6), cible + Vector2(30, -40)), true)
	verifier(joystick.est_actif() and joystick._centre == cible and joystick.sortie.length() > 0.0, "glisser : le joystick, depuis le point d'origine")
	await get_tree().process_frame
	vue.push_input(_toucher_ev(0, cible + Vector2(30, -40), false), true)
	verifier(not principal.carte.est_ouverte() and not joystick.est_actif(), "relâché : pas de sélection")
	# 3. Appui long immobile sur l'objet : le joystick, pas de sélection.
	vue.push_input(_toucher_ev(1, cible, true), true)
	await get_tree().create_timer(0.35).timeout
	verifier(joystick.est_actif(), "appui long : le joystick")
	vue.push_input(_toucher_ev(1, cible, false), true)
	verifier(not principal.carte.est_ouverte() and not joystick.est_actif(), "appui long relâché : pas de sélection")
	# 4. Deux doigts : le joystick à gauche, la caméra tourne à droite.
	var lacet: float = principal.camera.lacet
	var g := Vector2(200, 600)
	var dr := Vector2(largeur * 0.75, 400)
	vue.push_input(_toucher_ev(2, g, true), true)
	vue.push_input(_glisser_ev(2, g, g + Vector2(0, -90)), true)
	vue.push_input(_toucher_ev(3, dr, true), true)
	vue.push_input(_glisser_ev(3, dr, dr + Vector2(60, 0)), true)
	verifier(joystick.est_actif() and joystick.index_toucher == 2 and joystick.sortie.y < -0.5, "doigt gauche : le joystick avance")
	verifier(principal.camera.lacet != lacet, "doigt droit : la caméra tourne")
	vue.push_input(_toucher_ev(3, dr + Vector2(60, 0), false), true)
	vue.push_input(_toucher_ev(2, g + Vector2(0, -90), false), true)
	verifier(not joystick.est_actif() and not principal.carte.est_ouverte(), "tout relâché, aucune carte")
	await _remettre_joystick(principal)


func _remettre_joystick(principal: Node) -> void:
	get_tree().paused = false
	if principal.maison_actuelle != 0:
		await principal.sortir()
	var listes: Node = get_node("/root/Listes")
	listes.racine_listes = "user://listes/"
	listes.fichier_progression = ProgressionListes.CHEMIN_DEFAUT
	listes.dossier_import = listes.DOSSIER_IMPORT
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
	listes.demarrer()
