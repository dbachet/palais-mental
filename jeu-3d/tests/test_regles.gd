extends "res://tests/cas_de_test.gd"
## Les règles de « Interrogation », du QCM et du relier (étape 5), sur des scénarios écrits à la main d'après
## le code de l'app web (branche `monde-virtuel`) : js/revision.js (niveau(), indice(), verdict(),
## finRappel()), js/app.js (createWordPattern(), getListMaxLevel(), starsPerWord(),
## showResultsScreen()), js/jeux-cartes.js (playable(), settle(), splitRounds(), finish()) et
## drawCards(). Chaque attendu est calculé à la main dans le commentaire.

const VOLCANS := "res://donnees/listes_exemple/1-Les volcans.revision.txt"


## Une liste comme Listes.liste_de_maison() (identifiants 1, 2, 3… et les boîtes données).
func _liste(type: String, items: Array, boites: Array = []) -> Dictionary:
	var elements: Array = []
	for i in items.size():
		elements.append({"id": i + 1, "cachette": i, "boite": boites[i] if i < boites.size() else 0})
	return {"type": type, "items": items, "elements": elements, "nom": "Test", "langue_de": "en", "langue_vers": "fr"}


func _volcans() -> Dictionary:
	var texte := FileAccess.get_file_as_string(VOLCANS)
	return _liste("revision", FormatRevision.analyser(texte)["items"])


## Le magasin d'une partie (étoiles, boîtes), qui note tout.
class FauxMagasin:
	extends RefCounted
	var etoiles := 0
	var boites := {}
	var appels_boite := 0
	var ninja_a := -1

	func ajouter_etoiles(n: int) -> void:
		etoiles += n

	func regler_boite(id: int, boite: int) -> bool:
		appels_boite += 1
		boites[id] = boite
		return id == ninja_a


# --- Révision ------------------------------------------------------------------------

func test_niveaux_et_noms_revision() -> void:
	# niveau() = ninja ? 2 : min(level, 1)
	verifier(ReglesRappel.niveau_revision(0, false) == 0 and ReglesRappel.niveau_revision(1, false) == 1, "niveaux 0 et 1")
	verifier(ReglesRappel.niveau_revision(5, false) == 1, "niveau enregistré 5 sans Ninja : 1 (min(level, 1))")
	verifier(ReglesRappel.niveau_revision(0, true) == 2, "Ninja : 2, quel que soit le niveau enregistré")
	verifier(ReglesRappel.nom_niveau_revision(0) == "Niveau 1" and ReglesRappel.nom_niveau_revision(1) == "Niveau 2"
			and ReglesRappel.nom_niveau_revision(2) == "Ninja", "NOMS_NIVEAUX")


func test_indices_des_lecons_comme_indice() -> void:
	var lecon := {"kind": "lecon", "titre": "Le magma", "texte": "Sous le volcan, la roche fondue s'appelle le magma.\nIl attend."}
	# Niveau 1 (0) : le titre et resume(texte, 5) = « Sous le volcan, la roche… ».
	var i0 := ReglesRappel.indice_lecon(lecon, 0)
	verifier(i0["titre"] == "Le magma" and i0["debut"] == "Sous le volcan, la roche…", "niveau 1 : titre et 5 mots (%s)" % [i0])
	# Niveau 2 (1) : le titre seul.
	var i1 := ReglesRappel.indice_lecon(lecon, 1)
	verifier(i1["titre"] == "Le magma" and i1["debut"] == "", "niveau 2 : titre seul (%s)" % [i1])
	# Ninja : rien.
	var i2 := ReglesRappel.indice_lecon(lecon, 2)
	verifier(i2["titre"] == "" and i2["debut"] == "", "Ninja : rien")
	# Sans titre : 5 mots, puis 2 mots (motsIndiceSansTitre), puis rien.
	var sans := {"kind": "lecon", "titre": null, "texte": "La lave est de la roche fondue très chaude."}
	verifier(ReglesRappel.indice_lecon(sans, 0) == {"titre": "", "debut": "La lave est de la…"}, "sans titre, niveau 1 : 5 mots")
	verifier(ReglesRappel.indice_lecon(sans, 1) == {"titre": "", "debut": "La lave…"}, "sans titre, niveau 2 : 2 mots")
	verifier(ReglesRappel.indice_lecon(sans, 2)["debut"] == "", "sans titre, Ninja : rien")
	# Texte court : pas de « … » (mots.length > n est faux).
	verifier(ReglesRappel.resume("Trois petits mots", 5) == "Trois petits mots", "resume() sans « … » quand tout tient")
	verifier(ReglesRappel.resume("  a \n b\tc  ", 2) == "a b…", "resume() coupe sur tous les espaces")
	# Image seule : aucun indice (la carte dit alors « Qu'est-ce qui est rangé ici ? »).
	verifier(ReglesRappel.indice_lecon({"kind": "lecon", "titre": null, "texte": "", "image": 1}, 0) == {"titre": "", "debut": ""}, "image seule : rien")


func test_boites_apres_chaque_verdict() -> void:
	# verdict() : 1 point -> 0 donne 2, sinon +1 jusqu'à 3 ; ½ ou 0 -> 1.
	var attendus := [[0, 1.0, 2], [1, 1.0, 2], [2, 1.0, 3], [3, 1.0, 3], [0, 0.5, 1], [2, 0.5, 1], [3, 0.5, 1],
			[3, 0.0, 1], [0, 0.0, 1], [1, 0.0, 1]]
	for a in attendus:
		verifier(ReglesRappel.boite_apres_verdict(a[0], a[1]) == a[2], "boîte %d, %s point -> %d" % a)
	verifier(ReglesRappel.tous_maitrises([3, 3, 3]) and not ReglesRappel.tous_maitrises([3, 2, 3]), "tout maîtrisé = tout en boîte 3")


func test_scenario_revision_niveaux_0_1_2() -> void:
	# Une liste de 12 éléments, toutes les boîtes à 0, niveau 0.
	var boites := []
	boites.resize(12)
	boites.fill(0)
	# Session 1 : 10 « Je savais », 2 « À revoir » -> 10 / 12 = 83 % >= 80 % : niveau 1.
	var points := 0.0
	for k in 12:
		var p := 1.0 if k < 10 else 0.0
		boites[k] = ReglesRappel.boite_apres_verdict(boites[k], p)
		points += p
	verifier(boites == [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1], "session 1 : boîtes (%s)" % [boites])
	var f1 := ReglesRappel.fin_rappel(0, points, 12, false, ReglesRappel.tous_maitrises(boites))
	verifier(f1["apres"] == 1 and f1["monte"] and f1["niveau_a_enregistrer"] == 1 and not f1["ninja"] and not f1["coffre_rare"],
			"session 1 : niveau 1 -> niveau 2 (%s)" % [f1])
	verifier(f1["etoiles"] == 5, "5 étoiles par session (CARTES.etoilesSession)")
	verifier(ReglesRappel.texte_niveau_revision(f1, 0, false) == "Niveau 2 atteint !", "texte : « Niveau 2 atteint ! »")
	# Session 2 (niveau 1) : 8 « Je savais », 3 leçons « Une partie » (½), 1 « Presque rien »
	# -> 8 + 1,5 = 9,5 / 12 = 79 % < 80 % : on reste.
	points = 0.0
	var verdicts := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5, 0.5, 0.5, 0.0]
	for k in 12:
		boites[k] = ReglesRappel.boite_apres_verdict(boites[k], verdicts[k])
		points += verdicts[k]
	verifier(boites == [3, 3, 3, 3, 3, 3, 3, 3, 1, 1, 1, 1], "session 2 : boîtes (%s)" % [boites])
	var f2 := ReglesRappel.fin_rappel(1, points, 12, false, false)
	verifier(f2["apres"] == 1 and not f2["monte"] and f2["niveau_a_enregistrer"] == -1, "session 2 : 79 %%, on reste (%s)" % [f2])
	verifier(ReglesRappel.texte_niveau_revision(f2, 1, false) == "Niveau 2 · 80 % des points pour passer au suivant", "texte calme")
	verifier(ReglesRappel.points_texte(points) == "9,5", "points écrits « 9,5 »")
	# Session 3 (niveau 1) : 12 / 12 -> niveau 2 = Ninja, coffre rare.
	for k in 12:
		boites[k] = ReglesRappel.boite_apres_verdict(boites[k], 1.0)
	verifier(boites == [3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2], "session 3 : boîtes")
	var f3 := ReglesRappel.fin_rappel(1, 12.0, 12, false, false)
	verifier(f3["apres"] == 2 and f3["monte"] and f3["ninja"] and f3["coffre_rare"] and f3["niveau_a_enregistrer"] == 2,
			"session 3 : Ninja par les niveaux (%s)" % [f3])
	verifier(ReglesRappel.texte_niveau_revision(f3, 1, false) == "Liste Ninja !", "texte : « Liste Ninja ! »")
	# Déjà Ninja : rien ne bouge, « Niveau maximum : Ninja ».
	var f4 := ReglesRappel.fin_rappel(2, 12.0, 12, false, false)
	verifier(f4["apres"] == 2 and not f4["monte"] and not f4["coffre_rare"], "Ninja : niveau maximum")
	verifier(ReglesRappel.texte_niveau_revision(f4, 2, false) == "Niveau maximum : Ninja", "texte du maximum")
	# Exactement 80 % (8 / 10) suffit ; 0 élément : 0 %.
	verifier(ReglesRappel.fin_rappel(0, 8.0, 10, false, false)["apres"] == 1, "80 % tout juste : on monte")
	verifier(ReglesRappel.fin_rappel(0, 0.0, 0, false, false)["apres"] == 0, "session vide : rien")


func test_scenario_ninja_par_tout_maitrise_et_partiel() -> void:
	# Toutes les boîtes à 2, niveau 0 : une session parfaite met tout en boîte 3 -> Ninja pendant
	# la session (setCardBox), même si le niveau n'était que 0 : apres = 2.
	var boites := [2, 2, 2, 2]
	var devenue := false
	for k in 4:
		boites[k] = ReglesRappel.boite_apres_verdict(boites[k], 1.0)
		if not devenue and ReglesRappel.tous_maitrises(boites):
			devenue = true
	verifier(devenue and boites == [3, 3, 3, 3], "tout maîtrisé au dernier verdict")
	var f := ReglesRappel.fin_rappel(0, 4.0, 4, false, devenue)
	verifier(f["apres"] == 2 and f["ninja"] and f["monte"] and f["coffre_rare"] and f["niveau_a_enregistrer"] == 1,
			"Ninja par tout maîtrisé : le niveau 1 est enregistré, la liste est Ninja (%s)" % [f])
	# Session partielle (« M'interroger sur ceux-là ») : 100 % mais pas de niveau ; les étoiles, oui.
	var p := ReglesRappel.fin_rappel(0, 3.0, 3, true, false)
	verifier(p["apres"] == 0 and not p["monte"] and p["niveau_a_enregistrer"] == -1 and p["etoiles"] == 5, "partiel : pas de niveau (%s)" % [p])
	verifier(ReglesRappel.texte_niveau_revision(p, 0, true) == "", "partiel : pas de ligne de niveau")
	# Mais une partielle qui finit tout en boîte 3 rend quand même la liste Ninja (comme le web).
	var pn := ReglesRappel.fin_rappel(0, 2.0, 2, true, true)
	verifier(pn["apres"] == 2 and pn["coffre_rare"], "partiel + tout maîtrisé : Ninja")


func test_progression_regler_boite_et_ninja() -> void:
	var dossier := "user://tests_regles/%d/" % Time.get_ticks_usec()
	var p := ProgressionListes.new(dossier + "progression.json")
	p.mettre_a_jour(1, "revision", [{"q": "a", "a": "1"}, {"q": "b", "a": "2"}])
	verifier(not p.regler_boite(1, 1, 3), "une seule en boîte 3 : pas Ninja")
	verifier(p.regler_boite(1, 2, 3) and p.ninja(1), "les deux en boîte 3 : Ninja")
	verifier(not p.regler_boite(1, 2, 1) and p.ninja(1), "Ninja ne redescend jamais")
	verifier(p.a_revoir(1) == [2], "à revoir : la boîte 1")
	p.regler_niveau(1, 1)
	p.regler_niveau(1, 0)
	verifier(p.niveau(1) == 1, "le niveau ne redescend jamais")
	# Mots : pas de Ninja par les boîtes (seulement par les niveaux, comme isListNinja()).
	p.mettre_a_jour(2, "mots", [{"mot": "le"}])
	verifier(not p.regler_boite(2, 1, 3) and not p.ninja(2), "mots : pas de Ninja par les boîtes")
	# Une liste d'un autre type repart du niveau 0.
	p.regler_niveau(1, 2, true)
	p.mettre_a_jour(1, "mots", [{"mot": "jamais"}])
	verifier(p.niveau(1) == 0 and not p.ninja(1), "autre type : niveau 0")


# --- Mots et langue ---------------------------------------------------------------------

func test_niveaux_des_mots_comme_createWordPattern() -> void:
	var mots := ["beaucoup", "toujours", "aujourd'hui", "enfin"]
	# getListMaxLevel() = max(0, 11 - 2) + 1 = 10 (« aujourd'hui » : 11 caractères).
	verifier(ReglesRappel.niveau_max_mots(mots) == 10, "niveau Ninja = 10")
	verifier(ReglesRappel.niveau_max_mots(["a"]) == 1 and ReglesRappel.niveau_max_mots(["le"]) == 1, "mots courts : Ninja au niveau 1")
	verifier(ReglesRappel.nom_niveau_mots(0, 10) == "Facile" and ReglesRappel.nom_niveau_mots(1, 10) == "Moyen"
			and ReglesRappel.nom_niveau_mots(7, 10) == "Maître" and ReglesRappel.nom_niveau_mots(10, 10) == "Ninja", "levelName()")
	# 2 lettres au niveau 0, +1 par niveau, au plus le mot, au moins 1.
	verifier(ReglesRappel.lettres_a_trouver("beaucoup", 0) == 2 and ReglesRappel.lettres_a_trouver("beaucoup", 3) == 5
			and ReglesRappel.lettres_a_trouver("beaucoup", 9) == 8, "beaucoup : 2, 5, puis 8 (tout le mot)")
	verifier(ReglesRappel.lettres_a_trouver("a", 0) == 1, "un mot d'une lettre : 1")
	var alea := RandomNumberGenerator.new()
	# Chaque niveau : 2 + niveau lettres à trouver, d'un seul bloc, aucune case piège.
	for niveau in 9:
		for graine in 20:
			alea.seed = graine
			var m := ReglesRappel.motif_mot("beaucoup", niveau, 10, alea)
			var attendu := mini(2 + niveau, 8)
			var caches: int = m["visibles"].filter(func(v: bool) -> bool: return not v).size()
			var bloc := true
			for i in 8:
				bloc = bloc and (not m["visibles"][i]) == (i >= m["debut"] and i < m["debut"] + attendu)
			verifier(not m["ninja"] and m["nombre"] == attendu and caches == attendu and m["pieges"] == 0 and bloc
					and m["debut"] >= 0 and m["debut"] <= 8 - attendu,
					"niveau %d : %d lettres à trouver d'un bloc (%s)" % [niveau + 1, attendu, m])
			verifier(ReglesRappel.saisie_max(m) == attendu, "niveau %d : on tape %d lettres au plus" % [niveau + 1, attendu])
	alea.seed = 3
	var tout := ReglesRappel.motif_mot("enfin", 9, 10, alea)
	verifier(not tout["ninja"] and not tout["visibles"].has(true) and tout["pieges"] == 0, "avant Ninja : tout le mot, sans piège")
	# Ninja (et interrogation complète) : tout le mot et 1 ou 2 cases pièges, au hasard.
	var pieges := {}
	for graine in 40:
		alea.seed = graine
		var n := ReglesRappel.motif_mot("enfin", 10, 10, alea)
		verifier(n["ninja"] and n["debut"] == 0 and n["nombre"] == 5 and not n["visibles"].has(true) and n["pieges"] in [1, 2], "Ninja : mot entier + 1 ou 2 pièges (%s)" % [n])
		verifier(ReglesRappel.saisie_max(n) == 5 + n["pieges"], "Ninja : on peut taper dans les pièges")
		pieges[n["pieges"]] = true
	verifier(pieges.size() == 2, "Ninja : tantôt 1, tantôt 2 pièges")
	verifier(ReglesRappel.motif_mot("enfin", 0, 10, alea, true)["ninja"], "interrogation complète : toujours Ninja")
	# starsPerWord(mode, niveau) = 1 (2 en complète) + niveau.
	verifier(ReglesRappel.etoiles_par_mot(0) == 1 and ReglesRappel.etoiles_par_mot(3) == 4, "1 + niveau étoiles par mot")
	verifier(ReglesRappel.etoiles_par_mot(0, true) == 2 and ReglesRappel.etoiles_par_mot(3, true) == 5, "complète : 2 + niveau")
	verifier(ReglesRappel.texte_difficulte({"niveau": 0, "niveau_max": 10, "nombre": 2, "ninja": false, "etoiles": 1})
			== "Niveau 1 (Facile) · 2 lettres à trouver · 1 étoile par mot", "ligne du niveau 1")
	verifier(ReglesRappel.texte_difficulte({"niveau": 10, "niveau_max": 10, "nombre": 5, "ninja": true, "etoiles": 11})
			== "Niveau 11 (Ninja) · tout le mot, avec des cases en trop · 11 étoiles par mot", "ligne Ninja")


func test_validation_comme_validateAnswer() -> void:
	var alea := RandomNumberGenerator.new()
	alea.seed = 1
	var m := ReglesRappel.motif_mot("beaucoup", 0, 10, alea)
	var attendu := ReglesRappel.lettres_attendues("beaucoup", m)
	verifier(attendu == "beaucoup".substr(m["debut"], 2), "lettres attendues : le bloc caché")
	verifier(ReglesRappel.reponse_juste(attendu, attendu), "juste")
	verifier(ReglesRappel.reponse_juste(attendu.to_upper(), attendu), "majuscules : juste (toLowerCase)")
	verifier(not ReglesRappel.reponse_juste(attendu.substr(0, 1), attendu), "incomplet : faux")
	# Les accents comptent.
	verifier(ReglesRappel.reponse_juste("été", "été") and not ReglesRappel.reponse_juste("ete", "été") and not ReglesRappel.reponse_juste("èté", "été"), "accents exacts")
	# Apostrophes typographiques (iOS) : normalizeApostrophes().
	for apostrophe in ["\u2019", "\u2018", "`", "\u00B4", "\u2032", "\u02BC"]:
		verifier(ReglesRappel.reponse_juste("aujourd%shui" % apostrophe, "aujourd'hui"), "apostrophe %s" % apostrophe)
	verifier(ReglesRappel.normaliser_apostrophes("l\u2019oiseau") == "l'oiseau", "normaliser_apostrophes()")
	# Ninja : les lettres tapées dans les pièges rendent la réponse fausse.
	var n := {"ninja": true, "debut": 0, "nombre": 5, "pieges": 2, "visibles": [false, false, false, false, false]}
	verifier(ReglesRappel.reponse_juste("enfin", ReglesRappel.lettres_attendues("enfin", n)), "Ninja : le mot seul est juste")
	verifier(not ReglesRappel.reponse_juste("enfinn", ReglesRappel.lettres_attendues("enfin", n)), "Ninja : une lettre en trop est fausse")
	# animateWordError() : lettre par lettre.
	verifier(ReglesRappel.lettres_fausses("ab", "ac") == [false, true], "la 2e lettre est fausse")
	verifier(ReglesRappel.lettres_fausses("a", "ac") == [false, true], "lettre manquante : fausse")
	verifier(ReglesRappel.lettres_fausses("E", "é") == [true], "e n'est pas é")
	# « À revoir » (startInterrogationOnWords()) : déjà demandé, lastScore < 0,8.
	verifier(not ReglesRappel.mot_a_revoir(0, 0), "jamais demandé : pas à revoir")
	verifier(ReglesRappel.mot_a_revoir(1, 0) and ReglesRappel.mot_a_revoir(5, 3), "0 % et 60 % : à revoir")
	verifier(not ReglesRappel.mot_a_revoir(5, 4) and not ReglesRappel.mot_a_revoir(1, 1), "80 % et 100 % : su")


func test_scenario_mots_niveaux_et_sans_faute() -> void:
	# 10 / 12 = 83 % : niveau 0 -> 1.
	var f := ReglesRappel.fin_mots(0, 10, 10, 12)
	verifier(f["apres"] == 1 and f["monte"] and not f["devenu_ninja"], "83 %% : niveau 2 (%s)" % [f])
	verifier(ReglesRappel.texte_niveau_mots(f, 0, 10) == "Niveau 2 atteint : Moyen !", "texte du niveau des mots")
	verifier(ReglesRappel.sous_titre_niveau_mots(1, 10) == "3 lettres à trouver · 2 étoiles par mot", "sous-titre du niveau 2")
	# 9 / 12 = 75 % : on reste ; pile 80 % : on monte.
	verifier(not ReglesRappel.fin_mots(0, 10, 9, 12)["monte"], "75 % : on reste")
	verifier(ReglesRappel.fin_mots(0, 10, 4, 5)["monte"], "80 % : on monte")
	verifier(ReglesRappel.texte_niveau_mots(ReglesRappel.fin_mots(0, 10, 9, 12), 0, 10) == "Niveau 1 (Facile) · 80 % de réussite pour passer au suivant", "texte : on reste")
	# Sans faute par paquet (finishInterrogationLevel()) : 5 mots au moins, bonusSansFaute + niveau.
	verifier(ReglesRappel.bonus_sans_faute(12, 12, 2) == 7, "sans faute au niveau 3 : 7 étoiles")
	verifier(ReglesRappel.bonus_sans_faute(4, 4, 0) == 0, "4 mots : pas de sans-faute")
	verifier(ReglesRappel.bonus_sans_faute(11, 12, 0) == 0, "une faute : pas de bonus")
	# Avant-dernier niveau -> Ninja.
	var n := ReglesRappel.fin_mots(9, 10, 10, 12)
	verifier(n["apres"] == 10 and n["ninja"] and n["devenu_ninja"], "niveau 10 : Ninja (%s)" % [n])
	verifier(ReglesRappel.texte_niveau_mots(n, 9, 10) == "Niveau 11 atteint : Ninja !", "texte Ninja")
	verifier(ReglesRappel.sous_titre_niveau_mots(10, 10) == "Mot entier avec des cases en trop", "sous-titre Ninja")
	# Déjà Ninja : on n'y monte plus.
	verifier(not ReglesRappel.fin_mots(10, 10, 12, 12)["monte"], "Ninja : maximum")
	verifier(ReglesRappel.texte_niveau_mots(ReglesRappel.fin_mots(10, 10, 0, 12), 10, 10) == "Niveau maximum : Ninja", "Ninja ne redescend pas")
	# Interrogation complète réussie : Ninja d'un coup.
	var c := ReglesRappel.fin_mots(1, 10, 10, 12, true)
	verifier(c["apres"] == 10 and c["devenu_ninja"], "complète à 83 % : Ninja")


func test_progression_des_mots_a_revoir() -> void:
	var dossier := "user://tests_regles/%d/" % Time.get_ticks_usec()
	var p := ProgressionListes.new(dossier + "progression.json")
	p.mettre_a_jour(2, "mots", [{"mot": "jamais"}, {"mot": "souvent"}, {"mot": "enfin"}])
	verifier(p.a_revoir(2).is_empty(), "rien de demandé : rien à revoir")
	p.noter_mot(2, 1, false)
	p.noter_mot(2, 2, true)
	verifier(p.a_revoir(2) == [1] and p.est_a_revoir(2, 1) and not p.est_a_revoir(2, 2), "raté : à revoir ; su : non")
	for k in 4:
		p.noter_mot(2, 1, true)
	verifier(p.essais_mot(2, 1) == {"essais": 5, "reussites": 4} and not p.est_a_revoir(2, 1), "4 / 5 = 80 % : plus à revoir")
	# La boîte 1 ne compte pas pour un mot (seulement lastScore).
	p.regler_boite(2, 3, Reglages.BOITE_A_REVOIR)
	verifier(not p.est_a_revoir(2, 3), "mot en boîte 1 jamais demandé : pas à revoir")
	# Relu depuis le fichier, et gardé quand la liste change.
	var relu := ProgressionListes.new(dossier + "progression.json")
	relu.charger()
	verifier(relu.essais_mot(2, 1) == {"essais": 5, "reussites": 4}, "essais relus")
	relu.mettre_a_jour(2, "mots", [{"mot": "toujours"}, {"mot": "jamais"}])
	verifier(relu.essais_mot(2, 1) == {"essais": 5, "reussites": 4}, "« jamais » garde ses essais")
	# La Sauvegarde garde les essais (listes_propres()).
	var propres: Dictionary = load("res://scripts/autoload/sauvegarde.gd").listes_propres({"2": relu.donnees["maisons"]["2"]})
	verifier(propres["2"]["elements"].filter(func(e: Dictionary) -> bool: return e["id"] == 1)[0].get("essais") == 5, "listes_propres() garde les essais")


# --- QCM et relier : playable(), QCM, paires -----------------------------------------------------------

func test_jouable_comme_playable() -> void:
	var volcans := _volcans()
	verifier(PartieCartes.cartes_de(volcans).size() == 8, "Les volcans : 8 questions (pas les leçons)")
	verifier(PartieCartes.jouable(volcans, "qcm") and PartieCartes.jouable(volcans, "paires"), "Les volcans : QCM et paires")
	var trois_reponses := _liste("revision", [{"q": "a", "a": "Paris"}, {"q": "b", "a": "paris."}, {"q": "c", "a": "Lyon"}, {"q": "d", "a": "Nice"}])
	verifier(not PartieCartes.jouable(trois_reponses, "qcm") and PartieCartes.jouable(trois_reponses, "paires"),
			"3 réponses différentes (« Paris » = « paris. ») : pas de QCM, paires oui")
	verifier(PartieCartes.raison_pas_jouable(trois_reponses, "qcm") == "Il faut au moins 4 réponses différentes", "raison du QCM")
	var deux := _liste("revision", [{"q": "a", "a": "1"}, {"q": "b", "a": "2"}, {"kind": "lecon", "titre": "T", "texte": "x"}])
	verifier(not PartieCartes.jouable(deux, "paires"), "2 questions : pas de paires")
	var mots := _liste("mots", [{"mot": "beaucoup"}, {"mot": "toujours"}, {"mot": "jamais"}, {"mot": "enfin"}])
	verifier(not PartieCartes.jouable(mots, "qcm") and not PartieCartes.jouable(mots, "paires"), "mots : aucun jeu")
	verifier(PartieCartes.raison_pas_jouable(mots, "paires") == "Les mots se révisent en se rappelant", "mots : la raison")
	var langue := _liste("langue", [{"de": "cat", "vers": "le chat"}, {"de": "dog", "vers": "le chien"}, {"de": "cow", "vers": "la vache"}, {"de": "pig", "vers": "le cochon"}])
	verifier(PartieCartes.jouable(langue, "qcm") and PartieCartes.jouable(langue, "paires"), "langue : QCM et paires (échauffement)")


func test_normaliser_reponse() -> void:
	verifier(PartieCartes.normaliser_reponse("  La Lave !  ") == "la lave", "majuscules, ponctuation finale, espaces")
	verifier(PartieCartes.normaliser_reponse("Éruption effusive") == "eruption effusive", "accents")
	verifier(PartieCartes.normaliser_reponse("cœur") == "coeur", "œ")
	verifier(PartieCartes.normaliser_reponse("1 789") == "1789", "nombre avec espace")
	verifier(PartieCartes.normaliser_reponse("l’oiseau") == "l'oiseau", "apostrophe")


func test_tirage_pondere() -> void:
	# 12 cartes : 6 maîtrisées (poids 6), 6 à revoir (poids 1). 10 sont tirées : les 2 laissées
	# de côté sont presque toujours des maîtrisées.
	var cs: Array = []
	for i in 12:
		cs.append({"id": i + 1, "q": "q%d" % i, "a": "a%d" % i, "boite": 3 if i < 6 else 1})
	var alea := RandomNumberGenerator.new()
	var laissees_maitrisees := 0
	var laissees := 0
	for graine in 200:
		alea.seed = graine
		var tirees := PartieCartes.tirer(cs, alea)
		verifier(tirees.size() == 10, "10 cartes par partie")
		for c in cs:
			if not tirees.has(c):
				laissees += 1
				if c["boite"] == 3:
					laissees_maitrisees += 1
	verifier(laissees == 400 and laissees_maitrisees > 340, "les maîtrisées sortent moins souvent (%d / %d)" % [laissees_maitrisees, laissees])


func test_qcm_plafond_et_retour() -> void:
	# 5 questions, boîtes 0, 2, 3, 1, 0.
	var items := [{"q": "q1", "a": "un"}, {"q": "q2", "a": "deux"}, {"q": "q3", "a": "trois"}, {"q": "q4", "a": "quatre"}, {"q": "q5", "a": "cinq"}]
	var liste := _liste("revision", items, [0, 2, 3, 1, 0])
	var magasin := FauxMagasin.new()
	var p := PartieCartes.new()
	verifier(p.commencer(liste, "qcm", magasin, 7), "la partie commence")
	verifier(p.total == 5 and p.file.size() == 5, "5 cartes")
	var boites_finales := {}
	var premiere := true
	var faux_id := -1
	while not p.file.is_empty():
		var c := p.carte_actuelle()
		verifier(p.choix.size() == 4 and p.choix.has(c["a"]), "4 réponses dont la bonne (%s)" % [p.choix])
		var differentes := {}
		for x in p.choix:
			differentes[PartieCartes.normaliser_reponse(x)] = true
		verifier(differentes.size() == 4, "4 réponses différentes")
		if premiere:
			# La première carte : une erreur, elle revient plus loin (une seule fois).
			premiere = false
			faux_id = c["id"]
			var mauvaise := (p.indice_bonne() + 1) % 4
			var r := p.repondre(mauvaise)
			verifier(not r["ok"] and r["etoiles"] == 0 and r["bonne"] != mauvaise, "erreur : pas d'étoile, la bonne réponse est montrée")
			verifier(magasin.boites[faux_id] == 1, "erreur : boîte 1")
			verifier(p.file.has(faux_id) and p.file.find(faux_id) == mini(3, p.file.size() - 1), "elle revient en 4e position (%s)" % [p.file])
		else:
			var etoiles_avant := magasin.etoiles
			var r := p.repondre(p.indice_bonne())
			verifier(r["ok"], "bonne réponse")
			if c["id"] == faux_id:
				verifier(magasin.etoiles == etoiles_avant, "revue après une erreur : pas d'étoile")
			else:
				verifier(magasin.etoiles == etoiles_avant + 1, "du premier coup : une étoile")
			boites_finales[c["id"]] = magasin.boites[c["id"]]
		p.suivante()
	# Boîtes : 0 -> 2 ; 2 -> 2 (plafond « ça vient ») ; 3 -> 3 (jamais descendre) ; 1 -> 2 ;
	# la carte ratée reste à 1 même réussie ensuite.
	var attendues := {1: 2, 2: 2, 3: 3, 4: 2, 5: 2}
	attendues[faux_id] = 1
	verifier(boites_finales == attendues, "boîtes après le QCM (%s, attendu %s)" % [boites_finales, attendues])
	verifier(p.finie and p.justes == 4 and p.a_revoir == [faux_id], "4 justes du premier coup, 1 à revoir")
	verifier(p.bonus == 0 and magasin.etoiles == 4, "pas de bonus (une erreur)")
	# Sans faute sur 5 cartes : 5 + 5 étoiles de bonus.
	var m2 := FauxMagasin.new()
	var p2 := PartieCartes.new()
	p2.commencer(liste, "qcm", m2, 8)
	while not p2.file.is_empty():
		p2.repondre(p2.indice_bonne())
		p2.suivante()
	verifier(p2.bonus == 5 and m2.etoiles == 10, "sans faute : bonus de 5 (%d)" % m2.etoiles)
	for id in m2.boites:
		verifier(m2.boites[id] <= 3 and (m2.boites[id] <= 2 or id == 3), "QCM : jamais au-delà de 2 (sauf déjà 3)")


func test_qcm_erreur_deux_fois() -> void:
	var items := [{"q": "q1", "a": "un"}, {"q": "q2", "a": "deux"}, {"q": "q3", "a": "trois"}, {"q": "q4", "a": "quatre"}]
	var p := PartieCartes.new()
	var m := FauxMagasin.new()
	p.commencer(_liste("revision", items), "qcm", m, 1)
	var id: int = p.carte_actuelle()["id"]
	p.repondre((p.indice_bonne() + 1) % 4)
	p.suivante()
	while p.carte_actuelle()["id"] != id:
		p.repondre(p.indice_bonne())
		p.suivante()
	p.repondre((p.indice_bonne() + 1) % 4)
	verifier(not p.file.has(id) and p.faites == 4, "ratée deux fois : elle ne revient plus (retoursMaxJeu = 1)")


func test_paires_manches_et_boites() -> void:
	verifier(PartieCartes.decouper_manches(range(10)).map(func(m: Array) -> int: return m.size()) == [5, 5], "10 = 5 + 5")
	verifier(PartieCartes.decouper_manches(range(8)).map(func(m: Array) -> int: return m.size()) == [4, 4], "8 = 4 + 4")
	verifier(PartieCartes.decouper_manches(range(7)).map(func(m: Array) -> int: return m.size()) == [4, 3], "7 = 4 + 3")
	verifier(PartieCartes.decouper_manches(range(3)).map(func(m: Array) -> int: return m.size()) == [3], "3 = 3")
	var liste := _volcans()
	var m := FauxMagasin.new()
	var p := PartieCartes.new()
	p.commencer(liste, "paires", m, 3)
	verifier(p.total == 8 and p.manches.size() == 2, "8 questions : 2 manches")
	var erreur_faite := false
	while not p.finie:
		var ids: Array = p.ids_manche()
		for id in ids:
			if not erreur_faite:
				# Une erreur : la question puis une autre réponse.
				var autre: int = ids[(ids.find(id) + 1) % ids.size()]
				verifier(p.toucher("q", id)["etat"] == "choisie", "toucher une question la choisit")
				verifier(p.toucher("r", autre)["etat"] == "fausse", "mauvaise réponse")
				erreur_faite = true
			p.toucher("q", id)
			var r := p.toucher("r", id)
			verifier(r["etat"] == "trouvee", "paire trouvée")
		verifier(p.manche_finie(), "manche finie")
		p.manche_suivante()
	verifier(m.appels_boite == 0, "paires : aucune boîte ne change")
	verifier(p.justes == 7 and m.etoiles == 7 and p.bonus == 0, "une étoile par paire sans erreur (7)")
	verifier(p.a_revoir.size() == 1, "la paire ratée est à revoir")
	# Toucher deux fois la même tuile la lâche ; une réponse d'abord marche aussi.
	var p2 := PartieCartes.new()
	p2.commencer(liste, "paires", FauxMagasin.new(), 4)
	var id0: int = p2.ids_manche()[0]
	verifier(p2.toucher("r", id0)["etat"] == "choisie" and p2.toucher("r", id0)["etat"] == "lachee", "retoucher la même tuile la lâche")
	p2.toucher("r", id0)
	verifier(p2.toucher("q", id0)["etat"] == "trouvee", "réponse puis question : trouvée")


func test_langue_sans_boites() -> void:
	var langue := _liste("langue", [{"de": "cat", "vers": "le chat"}, {"de": "dog", "vers": "le chien"},
			{"de": "cow", "vers": "la vache"}, {"de": "pig", "vers": "le cochon"}, {"de": "bird", "vers": "l'oiseau"}])
	var m := FauxMagasin.new()
	var p := PartieCartes.new()
	p.commencer(langue, "qcm", m, 2)
	p.repondre((p.indice_bonne() + 1) % 4)
	while p.suivante():
		p.repondre(p.indice_bonne())
	verifier(m.appels_boite == 0 and m.etoiles == 4, "langue : des étoiles, aucune boîte (%d)" % m.etoiles)
