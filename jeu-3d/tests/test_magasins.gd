extends "res://tests/cas_de_test.gd"
## Lot 8 de la feuille de route 2 : les magasins (Boutique d'habits, maison 7 ; Magasin de meubles,
## maison 8). Entrer et sortir, essayer et garder une tenue devant le miroir, prendre un meuble pour
## Ma maison, la vendeuse (visible derrière son comptoir, sa bulle toujours à l'écran), rien à payer,
## la sauvegarde (schéma 9).
## La Sauvegarde est redirigée vers user://tests_magasins/… ; l'horloge de TempsJeu est fixée.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-03"
## Des mots qui parleraient d'argent : jamais dans un magasin.
const MOTS_INTERDITS := ["étoile", "prix", "€", "acheter", "achète", "payer", "paie", "argent", "coûte", "gratuit"]

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_magasins/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	(principal.camera as CameraSuivi).recentrage_auto = false
	return principal


func _attendre(images: int) -> void:
	for i in images:
		await get_tree().process_frame


## L'indice de l'article `cle` du magasin (-1 s'il n'y est pas).
func _article(m: Boutique, cle: String) -> int:
	for k in m.articles.size():
		if str(m.articles[k]["cle"]) == cle:
			return k
	return -1


## La joueuse devant l'article `k`, tournée vers lui.
func _devant(principal: Node, k: int) -> void:
	var m: Boutique = principal.magasin
	var a: Dictionary = m.articles[k]
	var c: Vector3 = m.to_global(a["position"])
	var vers_porte: Vector3 = principal.interieur.to_global(principal.interieur.point_entree) - c
	vers_porte.y = 0.0
	var devant: Vector3 = a.get("devant", vers_porte.normalized())
	var j: Joueuse = principal.joueuse
	j.global_position = c + devant * (float(a["rayon"]) + 0.5) + Vector3(0, 0.05, 0)
	j.rotation.y = atan2(-devant.x, -devant.z)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	await _attendre(2)


func _sans_argent(texte: String, ou: String) -> void:
	var bas := texte.to_lower()
	for mot: String in MOTS_INTERDITS:
		verifier(not bas.contains(mot), "%s : pas de « %s » (« %s »)" % [ou, mot, texte])


# ---------------------------------------------------------------------------------------

func test_les_magasins_dans_le_village() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var village: Village = principal.village
	var attendus := {7: ["habits", "Boutique d'habits"], 8: ["meubles", "Magasin de meubles"]}
	for n: int in attendus:
		var m := village.maison(n)
		verifier(m.magasin == attendus[n][0], "maison %d : magasin « %s » (%s)" % [n, attendus[n][0], m.magasin])
		verifier(m.nom == attendus[n][1] and m.etiquette_nom.text == m.nom, "maison %d : enseigne « %s »" % [n, m.nom])
		verifier(not m.est_bientot(), "maison %d : jamais « bientôt » (toujours ouvert)" % n)
		verifier(Boutique.est_magasin(n), "maison %d : son intérieur a une section [magasin]" % n)
		verifier(m.find_child("Enseigne", true, false) is Sprite3D, "maison %d : une icône sur la plaque" % n)
		var ouvert := m.find_child("Ouvert", true, false) as Label3D
		verifier(ouvert != null and ouvert.text == "Ouvert", "maison %d : le panneau « Ouvert »" % n)
		verifier(m.position.length() < 25.0, "maison %d dans le village" % n)
	for n in range(1, 7):
		verifier(village.maison(n).magasin == "" and not Boutique.est_magasin(n), "maison %d : pas un magasin" % n)
	principal.free()
	_remettre()


func test_entrer_et_sortir_des_magasins() -> void:
	_rediriger()
	Sauvegarde.garder_compagnons({"debloques": ["lapin", "mouton"], "choisis": ["lapin", "mouton"], "couleurs": {}, "noms": {}})
	var principal: Node = await _principal()
	var village: Village = principal.village
	var joueuse: Joueuse = principal.joueuse
	# Un premier aller-retour prépare les modèles et les mannequins (cache).
	for n in [7, 8]:
		await principal.entrer(n)
		await _attendre(3)
		await principal.sortir()
	await _attendre(20)
	var noeuds_avant := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var objets_avant := Performance.get_monitor(Performance.OBJECT_COUNT)
	for tour in 2:
		for n in [7, 8]:
			var debut := Time.get_ticks_msec()
			await principal.entrer(n)
			var duree := Time.get_ticks_msec() - debut
			verifier(duree < 1500, "magasin %d : entrée en moins de 1,5 s (%d ms)" % [n, duree])
			verifier(principal.maison_actuelle == n and principal.magasin != null, "dans le magasin %d" % n)
			var m: Boutique = principal.magasin
			verifier(m.est_pret(), "magasin %d : prêt dès l'entrée" % n)
			verifier(not village.is_inside_tree(), "magasin %d : le village (et ses animaux) reste dehors" % n)
			verifier(principal.interieur.dans_la_piece(joueuse.global_position, 0.2), "magasin %d : elle est dans la pièce" % n)
			verifier(principal.compagnons.compagnons.size() == 2 and principal.compagnons.compagnons.all(
					func(c: Compagnon) -> bool: return c.is_inside_tree() and c.visible), "magasin %d : les compagnons entrent avec elle" % n)
			verifier(m.vendeuse != null and m.vendeuse.personnage != null, "magasin %d : une vendeuse" % n)
			verifier(principal.bouton_sortir.visible, "magasin %d : le bouton Sortir est là" % n)
			for a: Dictionary in m.articles:
				verifier(principal.interieur.dans_la_piece(m.to_global(a["position"]), 0.1), "magasin %d : « %s » dans la pièce" % [n, a["cle"]])
			await _attendre(2)
			await principal.sortir()
			verifier(principal.maison_actuelle == 0 and principal.magasin == null, "sortie du magasin %d" % n)
			verifier(village.is_inside_tree(), "le village est revenu")
			var p := joueuse.global_position
			var porte := village.maison(n).point_devant()
			verifier(Vector2(p.x, p.z).distance_to(Vector2(porte.x, porte.z)) < 0.2, "magasin %d : elle ressort devant sa porte" % n)
			await _attendre(2)
	await _attendre(20)
	var noeuds_apres := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var objets_apres := Performance.get_monitor(Performance.OBJECT_COUNT)
	verifier(noeuds_apres == noeuds_avant, "même nombre de nœuds après 4 allers-retours (%d puis %d)" % [noeuds_avant, noeuds_apres])
	verifier(objets_apres <= objets_avant + 5, "pas de fuite d'objets (%d puis %d)" % [objets_avant, objets_apres])
	principal.free()
	_remettre()


func test_ouverts_la_nuit() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var village: Village = principal.village
	village.cycle.regler(true, true)
	await _attendre(2)
	for n in [7, 8]:
		var m := village.maison(n)
		verifier(not m.get_node("Fermeture").visible, "maison %d : volets ouverts la nuit" % n)
		principal.joueuse.global_position = m.point_devant(1.0) + Vector3(0, 0.05, 0)
		principal.joueuse.rotation.y = atan2(-m.direction_facade().x, -m.direction_facade().z)
		await _attendre(3)
		verifier(principal.bouton_action.visible and principal.bouton_action.text == "Entrer",
				"maison %d : on peut entrer la nuit (%s)" % [n, principal.bouton_action.text])
		await principal.entrer(n)
		verifier(principal.maison_actuelle == n and principal.magasin != null, "maison %d : ouvert la nuit" % n)
		await principal.sortir()
	principal.free()
	_remettre()


func test_le_magasin_de_meubles_a_tout() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(8)
	var m: Boutique = principal.magasin
	verifier(m.genre == "meubles" and m.miroir == null, "magasin de meubles, sans miroir")
	var vues := {}
	var bagages_vus := 0
	for a: Dictionary in m.articles:
		var cle := str(a["cle"])
		verifier(str(a["nom"]) != "" and str(a["nom"]) != cle, "« %s » a un nom (« %s »)" % [cle, a["nom"]])
		# Lot « Sac à dos… » : le sac à dos et la valise y sont aussi (« Prendre le sac à dos »).
		if cle.begins_with("bagage:"):
			bagages_vus += 1
			verifier(m.texte(m.articles.find(a)).begins_with("Prendre "), "« %s » : bouton « Prendre … »" % cle)
			continue
		verifier(not vues.has(cle), "« %s » une seule fois" % cle)
		vues[cle] = true
		verifier(m.texte(m.articles.find(a)) == "Prendre", "« %s » : bouton « Prendre »" % cle)
	verifier(bagages_vus == 2, "le sac à dos et la valise sont au magasin")
	var cles := MaMaison.toutes_les_cles()
	verifier(vues.size() == cles.size(), "autant d'articles que d'objets de Décorer (%d / %d)" % [vues.size(), cles.size()])
	for cle in cles:
		verifier(vues.has(cle), "« %s » est dans le magasin" % cle)
	# Chaque article se touche (bouton et toucher).
	verifier(m.cibles().size() == m.articles.size(), "chaque article peut être touché")
	await principal.sortir()
	principal.free()
	_remettre()


func test_le_bouton_devant_un_article() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(8)
	var m: Boutique = principal.magasin
	var k := _article(m, "meuble:radio")
	verifier(k >= 0, "une radio au magasin")
	await _devant(principal, k)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Prendre",
			"devant la radio : « Prendre » (%s)" % principal.bouton_action.text)
	var etiquette := m.get_node("NomArticle") as Label3D
	verifier(etiquette.visible and etiquette.text == "Une radio", "son nom est écrit au-dessus (« %s »)" % etiquette.text)
	await principal.sortir()
	await principal.entrer(7)
	m = principal.magasin
	k = _article(m, "tenue:fete")
	verifier(k >= 0, "une robe de fête à la boutique")
	await _devant(principal, k)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Essayer",
			"devant un mannequin : « Essayer » (%s)" % principal.bouton_action.text)
	verifier(not principal.bouton_remettre.visible, "pas encore de « Remettre ma tenue »")
	await principal.sortir()
	principal.free()
	_remettre()


func test_essayer_puis_garder() -> void:
	_rediriger()
	var etoiles := Sauvegarde.etoiles()
	var avant := Sauvegarde.tenue()
	var principal: Node = await _principal()
	await principal.entrer(7)
	var m: Boutique = principal.magasin
	verifier(m.genre == "habits" and m.miroir != null, "boutique d'habits, avec un miroir")
	verifier(m.tenues().size() >= 4, "au moins 4 tenues sur les mannequins (%d)" % m.tenues().size())
	for id: String in m.tenues():
		verifier(not GardeRobe.element("tenue", id).is_empty(), "tenue « %s » du catalogue" % id)
		var support := m.find_child("Mannequin_" + id, true, false)
		verifier(support != null and support.get_child_count() > 0, "« %s » : un mannequin habillé" % id)
	var k := _article(m, "tenue:fete")
	await _devant(principal, k)
	verifier(principal.agir_magasin(k), "« Essayer » marche")
	await _attendre(2)
	verifier(m.essai == "fete", "elle essaie la robe de fête")
	var robe := GardeRobe.element("tenue", "fete")
	var essayee := m.tenue_essayee()
	verifier(essayee["haut"] == str(robe["haut"]), "la tenue essayée a le haut de la robe (%s)" % essayee["haut"])
	verifier(Sauvegarde.tenue() == avant, "essayer ne garde rien")
	verifier(principal.bouton_remettre.visible, "« Remettre ma tenue » apparaît")
	verifier(principal.bouton_action.text == "Garder", "devant le mannequin essayé : « Garder » (%s)" % principal.bouton_action.text)
	# Devant le miroir : elle se voit, et peut garder.
	var miroir := m.miroir
	principal.joueuse.global_position = miroir.global_position + miroir.global_basis.z * 1.0 + Vector3(0, 0.05, 0)
	principal.joueuse.reset_physics_interpolation()
	await _attendre(3)
	verifier(miroir.actif(), "devant le miroir : l'image suit")
	var proche: Dictionary = m.cible_proche(principal.joueuse.global_position, -miroir.global_basis.z)
	verifier(proche.get("indice", 0) == -1 and proche.get("texte", "") == "Garder", "devant le miroir : « Garder »")
	verifier(principal.agir_magasin(-1), "« Garder » marche")
	verifier(m.essai == "", "plus d'essai en cours")
	var gardee := Sauvegarde.tenue()
	verifier(gardee["haut"] == str(robe["haut"]), "la robe est gardée (%s)" % gardee["haut"])
	verifier(GardeRobe.tenue_portee() == essayee, "elle porte exactement la tenue essayée")
	verifier(m.message_visible() and m.dernier_message == "Tu la gardes ! Elle est à toi.", "un petit message (« %s »)" % m.dernier_message)
	verifier(m.vendeuse.derniere_phrase == str(m.phrases["garder"]), "la vendeuse dit un mot gentil")
	verifier(Sauvegarde.etoiles() == etoiles, "aucune étoile dépensée")
	await principal.sortir()
	verifier(Sauvegarde.tenue()["haut"] == str(robe["haut"]), "dehors, elle la porte toujours")
	principal.free()
	_remettre()


func test_sortir_sans_garder_et_remettre() -> void:
	_rediriger()
	var avant := GardeRobe.tenue_portee()
	var principal: Node = await _principal()
	await principal.entrer(7)
	var m: Boutique = principal.magasin
	verifier(m.essayer("pyjama"), "elle essaie le pyjama")
	verifier(m.tenue_essayee() != avant, "la tenue essayée change")
	principal.remettre_tenue()
	verifier(m.essai == "" and not principal.bouton_remettre.visible, "« Remettre ma tenue » : plus d'essai")
	verifier(GardeRobe.tenue_portee() == avant, "sa tenue gardée n'a pas changé")
	verifier(m.essayer("sport"), "elle essaie la tenue de sport")
	await principal.sortir()
	verifier(GardeRobe.tenue_portee() == avant, "sortir sans garder : sa tenue revient")
	var modele := principal.joueuse.get_node_or_null("Modele") as ModelePersonnage
	if modele and modele.personnage:
		var ref := PersonnageQuaternius.new()
		ref.coiffure = str(avant["coiffure"])
		verifier(modele.personnage.coiffure == ref.coiffure, "le personnage remet sa coiffure")
		ref.free()
	principal.free()
	_remettre()


func test_prendre_un_meuble() -> void:
	_rediriger()
	var etoiles := Sauvegarde.etoiles()
	var principal: Node = await _principal()
	await principal.entrer(8)
	var m: Boutique = principal.magasin
	var cle := "meuble:radio"
	var k := _article(m, cle)
	await _devant(principal, k)
	var depart := Boutique.nombre_a_la_maison(cle)
	verifier(principal.agir_magasin(k), "« Prendre » marche")
	verifier(Boutique.nombre_a_la_maison(cle) == depart + 1, "un de plus pour Ma maison (%d)" % Boutique.nombre_a_la_maison(cle))
	verifier(Sauvegarde.pris_au_magasin(cle) == 1, "écrit dans la sauvegarde")
	verifier(m.message_visible() and m.dernier_message.begins_with("C'est dans ta maison !"), "« C'est dans ta maison ! » (%s)" % m.dernier_message)
	verifier(m.vendeuse.derniere_phrase == str(m.phrases["prendre"]), "la vendeuse dit un mot gentil")
	for i in Reglages.MAGASIN_MAX_PAR_OBJET + 2:
		m.prendre(cle)
	verifier(Sauvegarde.pris_au_magasin(cle) == Reglages.MAGASIN_MAX_PAR_OBJET, "pas plus de %d pris au magasin" % Reglages.MAGASIN_MAX_PAR_OBJET)
	verifier(m.prendre(cle) == 0 and not principal.agir_magasin(k), "au-delà : refusé")
	verifier(m.dernier_message == str(m.phrases["plein"]), "« %s »" % m.dernier_message)
	# Une gourmandise de l'étal aussi.
	var bonbon := ""
	for a: Dictionary in m.articles:
		if str(a["cle"]).begins_with("objet:"):
			bonbon = str(a["cle"])
			break
	verifier(bonbon != "" and m.prendre(bonbon) == Boutique.nombre_a_la_maison(bonbon), "une gourmandise se prend aussi (%s)" % bonbon)
	verifier(Sauvegarde.etoiles() == etoiles, "aucune étoile dépensée")
	await principal.sortir()
	# Dans Ma maison : Décorer en a autant.
	await principal.entrer(6)
	var mm: MaMaison = principal.ma_maison
	verifier(mm.total(cle) == Boutique.nombre_a_la_maison(cle), "Ma maison en a %d (%d)" % [Boutique.nombre_a_la_maison(cle), mm.total(cle)])
	var trouve := false
	for e: Dictionary in mm.inventaire():
		if e["cle"] == cle:
			trouve = int(e["total"]) == depart + Reglages.MAGASIN_MAX_PAR_OBJET
	verifier(trouve, "l'inventaire de Décorer compte ce qui a été pris")
	await principal.sortir()
	principal.free()
	_remettre()


func test_la_vendeuse() -> void:
	_rediriger()
	var principal: Node = await _principal()
	for n in [7, 8]:
		await principal.entrer(n)
		var m: Boutique = principal.magasin
		var v := m.vendeuse
		verifier(v.bonjour != "" and not v.a_dit_bonjour, "magasin %d : elle attend pour dire bonjour" % n)
		verifier(v.personnage.coiffure != GardeRobe.tenue_portee()["coiffure"], "magasin %d : une autre coiffure qu'elle" % n)
		var j: Joueuse = principal.joueuse
		j.global_position = v.global_position + v.global_basis.z * 1.5 + Vector3(0, 0.05, 0)
		j.reset_physics_interpolation()
		await _attendre(3)
		verifier(v.a_dit_bonjour and v.derniere_phrase == v.bonjour and v.bulle.visible, "magasin %d : « %s »" % [n, v.derniere_phrase])
		# Une seule fois par visite.
		v.derniere_phrase = ""
		await _attendre(3)
		verifier(v.derniere_phrase == "", "magasin %d : elle ne le répète pas" % n)
		# On ne la traverse pas.
		verifier(v.find_child("Collision", false, false) is StaticBody3D, "magasin %d : elle a une collision" % n)
		for phrase in m.phrases.values():
			_sans_argent(str(phrase), "magasin %d" % n)
		_sans_argent(v.bonjour, "magasin %d" % n)
		for k in m.articles.size():
			_sans_argent(m.texte(k), "bouton")
			_sans_argent(str(m.articles[k]["nom"]), "article")
		await principal.sortir()
	_sans_argent("C'est dans ta maison ! (tu en as 3)", "message")
	_sans_argent("Tu la gardes ! Elle est à toi.", "message")
	principal.free()
	_remettre()


## La vendeuse se voit de la boutique : sur sa marche, visage et épaules au-dessus du comptoir, tournée
## vers la pièce ; rien du décor contre les mannequins, qui ont une tête de mannequin (un œuf lisse).
func test_la_vendeuse_se_voit_et_rien_ne_gene() -> void:
	_rediriger()
	var principal: Node = await _principal()
	for n in [7, 8]:
		await principal.entrer(n)
		var m: Boutique = principal.magasin
		var interieur: Interieur = principal.interieur
		var v := m.vendeuse
		var dessus := 0.0
		for meuble: Dictionary in interieur.meubles:
			if str(meuble["id"]).begins_with("comptoir"):
				var boite: AABB = interieur.global_transform * (meuble["boite"] as AABB)
				dessus = maxf(dessus, boite.end.y)
				# Elle est derrière le comptoir, pas dedans.
				var pv := Vector2(v.global_position.x, v.global_position.z)
				var dedans := pv.x > boite.position.x + 0.02 and pv.x < boite.end.x - 0.02 and pv.y > boite.position.z + 0.02 and pv.y < boite.end.z - 0.02
				verifier(not dedans, "magasin %d : la vendeuse n'est pas dans « %s »" % [n, meuble["id"]])
		verifier(dessus > 0.3, "magasin %d : un comptoir" % n)
		# Le personnage fait environ 0,95 m : ses épaules sont vers 0,6 m au-dessus de ses pieds.
		var epaules := v.global_position.y + 0.6
		verifier(epaules > dessus + 0.15, "magasin %d : ses épaules dépassent du comptoir (%.2f m, comptoir %.2f m)" % [n, epaules, dessus])
		var vers_piece := interieur.global_position - v.global_position
		vers_piece.y = 0.0
		verifier(v.global_basis.z.normalized().dot(vers_piece.normalized()) > 0.6, "magasin %d : elle regarde la pièce" % n)
		if n == 8:
			var support: AABB = interieur.bonbonniere["support"]
			verifier_proche(float(interieur.bonbonniere["position"].y), support.end.y, 0.04, "la bonbonnière est posée sur le comptoir")
		for a: Dictionary in m.articles:
			if not a.has("noeud"):
				continue
			var c: Vector3 = m.to_global(a["position"])
			for meuble: Dictionary in interieur.meubles:
				var boite: AABB = interieur.global_transform * (meuble["boite"] as AABB)
				if boite.size.y < 0.1:
					continue  # un tapis
				var px := clampf(c.x, boite.position.x, boite.end.x)
				var pz := clampf(c.z, boite.position.z, boite.end.z)
				var d := Vector2(c.x, c.z).distance_to(Vector2(px, pz))
				verifier(d > float(a["rayon"]) + 0.5, "« %s » loin du mannequin « %s » (%.2f m)" % [meuble["id"], a["cle"], d])
			var support: Node3D = a["noeud"]
			verifier(support.get_children().any(func(e: Node) -> bool: return e is MeshInstance3D and (e as MeshInstance3D).mesh is SphereMesh),
					"« %s » : une tête de mannequin" % a["cle"])
		await principal.sortir()
	principal.free()
	_remettre()


## La bulle de la vendeuse passe à la ligne et reste entière à l'écran, même pour une longue phrase,
## même quand elle est au bord de l'image ou derrière la caméra.
func test_la_bulle_reste_a_l_ecran() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(7)
	var m: Boutique = principal.magasin
	var v := m.vendeuse
	var camera: CameraSuivi = principal.camera
	var j: Joueuse = principal.joueuse
	j.global_position = v.global_position + v.global_basis.z * 2.3
	j.global_position.y = 0.05
	j.reset_physics_interpolation()
	var longue := "Bonjour ! Essaie tout ce que tu veux, prends ton temps, regarde-toi dans le miroir magique et garde ce qui te plaît le plus."
	var ecran := principal.get_viewport().get_visible_rect()
	var dedans := ecran.grow(-BulleEcran.MARGE + 0.5)
	# Derrière elle, puis vers la vendeuse au bord droit, au bord gauche, et dos à elle.
	for ecart in [0.0, 35.0, -35.0, 180.0]:
		var vers := v.global_position - j.global_position
		camera.lacet = atan2(vers.x, vers.z) + PI + deg_to_rad(ecart)
		camera.placer_immediatement()
		v.parler(longue)
		await _attendre(2)
		var r := v.bulle.rect()
		verifier(v.bulle.visible and r.size.x > 100.0, "bulle visible (écart %d°)" % ecart)
		verifier(dedans.encloses(r), "bulle entière à l'écran (écart %d°) : %s dans %s" % [ecart, r, ecran])
		verifier(r.size.x <= BulleEcran.LARGEUR_MAX + 0.5 and r.size.y > 2.0 * BulleEcran.TAILLE_TEXTE, "le texte passe à la ligne (%s)" % r)
	# Une phrase courte tient sur une ligne, dans une bulle à sa taille.
	v.parler("Bon choix !")
	await _attendre(2)
	verifier(v.bulle.rect().size.x < BulleEcran.LARGEUR_MAX * 0.7 and dedans.encloses(v.bulle.rect()), "une petite bulle pour une phrase courte")
	await principal.sortir()
	principal.free()
	_remettre()


func test_le_miroir_ne_dessine_que_de_pres() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(7)
	var miroir: MiroirMagique = principal.magasin.miroir
	var j: Joueuse = principal.joueuse
	j.global_position = miroir.global_position + miroir.global_basis.z * 1.2 + Vector3(0, 0.05, 0)
	j.reset_physics_interpolation()
	await _attendre(2)
	verifier(miroir.actif(), "devant lui : actif")
	j.global_position = miroir.global_position + miroir.global_basis.z * (MiroirMagique.PORTEE + 1.0) + Vector3(0, 0.05, 0)
	j.reset_physics_interpolation()
	await _attendre(2)
	verifier(not miroir.actif(), "loin : il ne dessine plus")
	verifier(miroir.voit(miroir.global_position + miroir.global_basis.z), "il voit devant lui")
	verifier(not miroir.voit(miroir.global_position - miroir.global_basis.z), "pas derrière lui")
	verifier(miroir.camera.cull_mask & (1 << (MiroirMagique.COUCHE_MIROIR - 1)) == 0, "sa caméra ne voit pas le miroir lui-même")
	await principal.sortir()
	principal.free()
	_remettre()


func test_sauvegarde_schema_9() -> void:
	verifier(SauvegardeScript.SCHEMA >= 9, "schéma actuel : 9 ou plus (10 depuis les bagages)")
	var chemin := _dossier + "schema8.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 8, "etoiles": 17, "sac": {"cupcake": 2},
			"compagnons": {"debloques": ["fee"], "choisis": ["fee"], "couleurs": {}, "noms": {}},
			"temps_jeu": {"date": JOUR, "utilise": 10.0, "gagne": 5}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(s.schema_lu == 8 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 8 lu, migré au schéma actuel")
	verifier(s.donnees["magasin"] == {"pris": {}}, "rien de pris au magasin au départ")
	verifier(s.etoiles() == 17 and s.quantite("cupcake") == 2 and s.compagnons()["choisis"] == ["fee"], "le reste est gardé")
	verifier(s.prendre_au_magasin("meuble:radio") and s.prendre_au_magasin("meuble:radio"), "prendre deux radios")
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and int(lu["magasin"]["pris"]["meuble:radio"]) == 2, "écrit au schéma actuel")
	s.utiliser(chemin)
	verifier(s.pris_au_magasin("meuble:radio") == 2 and s.etoiles() == 17, "relu à l'identique, étoiles intactes")
	# Des données abîmées : nettoyées.
	var propre: Dictionary = SauvegardeScript.magasin_propre({"pris": {"meuble:radio": 99, "objet:cupcake": -3,
			"sanscle": 2, "offert:lit": "trois", "meuble:lampe": 2.0}})
	verifier(propre == {"pris": {"meuble:radio": Reglages.MAGASIN_MAX_PAR_OBJET, "meuble:lampe": 2}},
			"relu proprement : borné, sans mauvaise clé ni mauvais type (%s)" % [propre])
	verifier(SauvegardeScript.magasin_propre("n'importe quoi") == {"pris": {}}, "pas un dictionnaire : vide")
	s.free()
