extends "res://outils/capture.gd"
## Captures du type d'exercice choisi par liste : comme capture.gd (mêmes options), avec en plus
##   exercice=qcm|paires|mixte|questions   la liste « Les homophones » (une leçon, 8 questions) dans la
##                                         maison 4, avec cet exercice en Interrogation
##   vue=editeur      l'éditeur de la maison 4 dans l'espace parents (« courte=1 » : un texte de 3 questions
##                    et 2 réponses, pour voir le QCM grisé avec sa raison)
##   vue=question     Interrogation dans la maison 4 : touche la première question (QCM ou relier)
##   vue=fin          …toute la session (une question ratée) : l'écran de fin
##   vue=enquete      l'enquête de l'école avec la maison 4 : la question du premier indice
##   repondus=3       (vue=question) répond d'abord à 3 objets, puis touche le suivant
##   coups=1          QCM : une mauvaise bulle touchée ; relier : une paire trouvée et une erreur
##   texte=crochets   au lieu des homophones : une liste avec des propositions entre crochets (deux QCM
##                    sur une ligne, un bloc à relier de 7 questions et 6 propositions, une leçon)
##   texte=crochets_a un seul bloc à relier où « a » revient une question sur deux (une proposition qui ressert)
##   texte=cinq       un bloc de 5 longues questions et 7 propositions (la plus grande manche)
##   defiler=1        (vue=editeur) la colonne de droite défilée jusqu'en bas (l'aide sur les propositions)
##   cible=qcm|paires (vue=question) touche le premier objet qui s'interroge ainsi
## Les listes sont à part (user://capture_listes/, vidé à chaque capture).
## Utilisation : CAPTURE=capture_exercices.gd IMAGES_FIXES=1 ./outils/capture.sh exercice=qcm vue=question

const HOMOPHONES := "# Les homophones\n« a » est le verbe avoir : on peut dire « avait ». « à » est une préposition.\n\n" \
		+ "Il ___ un vélo rouge. (a / à) = a\nNous allons ___ la plage. (a / à) = à\n" \
		+ "Le chat ___ le chien dorment. (et / est) = et\nMa sœur ___ en sixième. (et / est) = est\n" \
		+ "Il range ___ cartable. (son / sont) = son\nLes enfants ___ partis. (son / sont) = sont\n" \
		+ "Tu veux du thé ___ du café ? (ou / où) = ou\n___ habites-tu ? (ou / où) = où"
const CROCHETS := "# Les homophones\n« a » est le verbe avoir : on peut dire « avait ».\n\n" \
		+ "[a, à, as] Il __ un chat. : a\n[ou, où, houx] __ est ton sac ? : où\n\n" \
		+ "[a, à, ou, où, sont, son]\nIl va __ l'école. = à\nElle __ faim. = a\nIls __ partis. = sont\nIl range __ cartable. = son\n" \
		+ "Tu viens __ pas ? = ou\nC'est __ ? = où\nIl __ froid. = a"
## Pour la capture d'une proposition qui ressert : « a » revient une question sur deux.
const CROCHETS_A := "[a, à, ou, où, sont, son]\nIl __ un chien. = a\nIl va __ l'école. = à\nElle __ faim. = a\nC'est __ ? = où\n" \
		+ "Il __ froid. = a\nIl range __ cartable. = son\nTu __ raison. = a"
## Une manche de 5 questions (le plus grand relier) et 7 propositions, des phrases longues.
const CROCHETS_CINQ := "[a, à, ou, où, sont, son, on]\nLe matin, avant de partir à l'école, il __ toujours faim. = a\nNous irons __ la piscine samedi après-midi. = à\n" \
		+ "__ as-tu rangé le livre que je t'ai prêté ? = où\nLes enfants de la classe __ partis en promenade. = sont\nElle range __ cartable tous les soirs. = son"
const COURTE := "Il ___ un vélo. (a / à) = a\nIl ___ faim. (a / à) = a\nJe vais ___ Paris. (a / à) = à"


func _initialize() -> void:
	_options["exercice"] = ""
	_options["vue"] = ""
	_options["courte"] = "0"
	_options["texte"] = ""
	_options["cible"] = ""
	_options["defiler"] = "0"
	super()


func _capturer() -> void:
	if _options["exercice"] == "":
		await super()
		return
	var sauvegarde = root.get_node("Sauvegarde")
	for suffixe in ["", ".1", ".2", ".3", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_sauvegarde.json" + suffixe))
	sauvegarde.utiliser("user://capture_sauvegarde.json")
	var listes = root.get_node("Listes")
	_vider_dossier("user://capture_listes/")
	listes.racine_listes = "user://capture_listes/"
	listes.fichier_progression = "user://capture_listes/progression.json"
	listes.demarrer()
	var erreurs: Array = listes.enregistrer_liste(4, {"nom": "Les homophones", "type": "revision", "langue_de": "", "langue_vers": "",
			"texte": CROCHETS if _options["texte"] == "crochets" else CROCHETS_A if _options["texte"] == "crochets_a" else CROCHETS_CINQ if _options["texte"] == "cinq" else (COURTE if _options["courte"] == "1" else HOMOPHONES), "images": {}, "exercice": _options["exercice"]})
	if not erreurs.is_empty():
		print("ÉCHEC : liste refusée %s" % [erreurs])
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	root.add_child(principal)
	await process_frame
	principal.duree_fondu = 0.0
	var jc = principal.ecran_exercice
	jc.delai = 0.0
	match _options["vue"]:
		"editeur":
			var espace = principal.get_node("EspaceParents")
			espace.ouvrir()
			espace.afficher_panneau()
			espace.modifier_maison(4)
			if _options["defiler"] == "1":
				await _attendre_jeu(0.2)
				espace.editeur.defile_droite.scroll_vertical = 100000
		"question", "fin":
			await principal.entrer(4, "rappel")
			var r = principal.rappel
			var faits := 0
			var vue_fin: bool = _options["vue"] == "fin"
			var rate := false
			if _options["cible"] != "":
				for k in r.cachettes.size():
					var i: int = r.element_a_montrer(k)
					if i >= 0 and r.exercice_pour(i) == _options["cible"]:
						principal.rappeler_cachette(k)
						break
			for k in (r.cachettes.size() if _options["cible"] == "" else 0):
				var i: int = r.element_a_montrer(k)
				if i < 0 or r.finie:
					continue
				var question: bool = r.est_question(i)
				if not vue_fin and faits >= int(_options["repondus"]) and question:
					principal.rappeler_cachette(k)
					break
				principal.rappeler_cachette(k)
				if jc.est_ouvert():
					_tout_repondre(jc, rate)
					rate = true
				elif principal.carte_rappel.est_ouverte():
					principal.carte_rappel.reveler()
					principal.carte_rappel.donner_verdict(1.0)
				faits += 1
			if jc.est_ouvert() and _options["coups"] == "1":
				_un_coup(jc)
		"enquete":
			await principal.entrer(11)
			principal._liste_enquete_choisie(4)
			await _attendre_jeu(0.3)
			var e = principal.enquete
			while e.liste["items"][e.question()].get("kind") == "lecon":
				e.questions[0] = (e.question() + 1) % e.liste["items"].size()
			principal.regarder_indice()
			if jc.est_ouvert() and _options["coups"] == "1":
				_un_coup(jc)
	for i in int(_options["images"]):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)


func _attendre_jeu(secondes: float) -> void:
	for i in int(round(secondes * 60.0)):
		await process_frame


static func _vider_dossier(dossier: String) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for sous in DirAccess.get_directories_at(dossier):
		_vider_dossier(dossier + sous + "/")
		DirAccess.remove_absolute(dossier + sous)
	for nom in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute(dossier + nom)


## Répond à l'exercice ouvert : tout juste, sauf (une fois, si `deja_rate` est faux) la première carte.
func _tout_repondre(jc, deja_rate: bool) -> void:
	var p = jc.partie
	if jc.ecran == "qcm":
		jc.choisir(p.indice_bonne() if deja_rate else (p.indice_bonne() + 1) % p.choix.size())
		if jc.est_ouvert():
			jc.suivant()
		return
	var ids: Array = p.ids_manche()
	if not deja_rate:
		jc.toucher("q", ids[0])
		jc.toucher("r", _tuile_fausse(p, ids[0]))
	for id in ids:
		if jc.ecran == "paires":
			jc.toucher("q", id)
			jc.toucher("r", _tuile_juste(p, id))


## La tuile de droite juste pour la carte `id` (sa réponse ; avec des propositions : celle qui a son texte).
static func _tuile_juste(p, id: int) -> int:
	if not p.reutilisables:
		return id
	for k: int in p.reponses_manche:
		if PartieCartes.cle_choix(p.reponses_manche[k]) == PartieCartes.cle_choix(p.cartes[id]["a"]):
			return k
	return -1


static func _tuile_fausse(p, id: int) -> int:
	for k: int in p.reponses_manche:
		if PartieCartes.cle_choix(p.reponses_manche[k]) != PartieCartes.cle_choix(p.cartes[id]["a"]):
			return k
	return -1


## Un coup : QCM, une mauvaise bulle ; relier, une paire trouvée, puis une erreur (qui reste rose).
func _un_coup(jc) -> void:
	var p = jc.partie
	if jc.ecran == "qcm":
		jc.choisir((p.indice_bonne() + 1) % p.choix.size())
		return
	var ids: Array = p.ids_manche()
	if p.reutilisables:
		# Propositions qui resservent : deux questions de même réponse reliées à la même tuile, puis
		# une autre question choisie.
		var par_reponse := {}
		for id in ids:
			var cle := _tuile_juste(p, id)
			par_reponse[cle] = par_reponse.get(cle, []) + [id]
		var faites: Array = []
		for cle in par_reponse:
			if par_reponse[cle].size() >= 2:
				for id in par_reponse[cle]:
					jc.toucher("q", id)
					jc.toucher("r", cle)
					faites.append(id)
				break
		for id in ids:
			if not faites.has(id):
				jc.toucher("q", id)
				break
		return
	jc.toucher("q", ids[0])
	jc.toucher("r", ids[0])
	jc.toucher("q", ids[1])
