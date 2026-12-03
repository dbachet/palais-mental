extends SceneTree
## Capture d'écran de la scène principale (lancé par outils/capture.sh, sous xvfb).
## Arguments après « -- », tous facultatifs :
##   sortie=build/captures/village.png   fichier PNG écrit (relatif à jeu-3d/)
##   images=90                           images attendues avant la capture
##   marche=1                            simule le joystick poussé vers l'avant-droite
##   lacet=30                            angle de la caméra en degrés
##   perfs=1                             affiche le compteur de performances
##   distance=2.2  tangage=-10  hauteur=0.6   réglages de la caméra (gros plan)
##   coiffure=longs                      coiffure de la joueuse Quaternius
##   interface=0                         cache le joystick et le compteur
##   joueuse=0                           cache la joueuse (pour mesurer ce qu'elle coûte)
##   pos=-20,-20                         place la joueuse en (x, z) dans le village
##   rot=45                              rotation de la joueuse en degrés (0 : elle regarde vers +z)
##   entrer=3                            entre dans la maison 3 (sans fondu) avant la capture
##   cachettes=1                         montre les repères des cachettes (mode debug)
##   parents=calcul|panneau|editeur      ouvre l'espace parents (calcul, panneau, ou éditeur de la liste de la maison 1)
##   parents=reglages                    …panneau défilé jusqu'à la section « Réglages » (volume, pas, voix)
##   parents=temps                       …panneau défilé jusqu'à la section « Temps de jeu » (demande du parent)
##   voix_simulees=1                     des voix inventées (2 françaises, 1 anglaise, 1 allemande) à la place de
##                                       celles du système, pour voir les choix de voix sans synthèse vocale
##   decouvrir=1 (ou apprendre=1)        entre dans la maison 1 en mode « Apprendre » (objets à voir)
##   demo_tableaux=1                     toutes les places de tableaux reçoivent une image (budget)
##   vus=3                               regarde (puis ferme) les cartes des 3 premières cachettes
##   regarder=0                          ouvre la carte de la cachette 0 (après « vus »)
##   anim=2.5                            carte d'un mot : lance l'animation des lettres et avance de 2,5 s
##   zoom=1                              carte d'une leçon : ouvre l'image en grand
##   tableau=0                           ouvre le tableau 0
##   bravo=1                             regarde toutes les cachettes : l'écran de fin s'ouvre
##   choix=2                             ouvre le choix devant la porte de la maison 2
##   a_revoir=1:3                        met les 3 premiers éléments de la maison 1 en boîte 1 (« à revoir »)
##   ninja=1                             la liste de la maison 1 devient Ninja (maison dorée)
##   rappel=1 (ou interrogation=1)       entre dans la maison 1 en mode « Interrogation » (mêmes objets)
##   repondus=4                          Interrogation : répond aux 4 premiers objets (le 2e « À revoir », les autres « Je savais »)
##   carte=question|lecon|<k>            ouvre la carte de rappel (première question, leçon, ou cachette k)
##   revele=1                            révèle la carte de rappel ouverte
##   resultats=1                         répond à toutes les cartes (« Je savais », une « À revoir ») : écran de fin
##   coffre=1                            entre dans la maison 1 en mode « Le coffre » et ouvre le coffre
##   jeu=qcm|paires                      commence ce jeu dans le coffre (graine fixe)
##   coups=1                             QCM : une mauvaise bulle touchée ; Paires : une paire trouvée et une tuile choisie
##   coups=fin                           QCM : toutes les bonnes bulles, jusqu'à l'écran de fin (« +5 min de jeu »)
##   etoiles=40                          donne 40 étoiles (étape 6 : l'atelier)
##   tenue=exploratrice                  la joueuse porte (et garde) cette tenue complète du catalogue
##   accessoires=noeud,sac               …avec ces accessoires (gardés aussi)
##   atelier=vetements|coiffure|accessoires|maquillage|couleurs   entre dans « Ma maison » et ouvre l'atelier sur cet onglet
##   essai=accessoire:couronne           à l'atelier : essaie cet élément (plusieurs, séparés par des virgules ;
##                                       « partie:bas » choisit la partie de l'onglet Couleurs, « motif:pois »)
##   tourne=60                           à l'atelier : la fille tournée de 60° (comme au doigt ; « De face » visible)
##   niveau=2:10                         règle le niveau de la liste de la maison 2 (ici Ninja) avant d'entrer
##   saisie=ou                           dictée (mots, langue) : tape ces lettres dans la carte ouverte (« juste » : la bonne réponse)
##   valider=1                           dictée : valide la saisie (juste ou faux)
##   cadeaux=1                           étape 7 : donne tous les meubles gagnables et 10 gourmandises
##   meublee=14                          entre dans « Ma maison » et y pose 14 objets (cases réparties, grande pièce)
##   meublee2=12                         …et 12 objets dans la chambre (deuxième pièce de Ma maison)
##   piece=2                             Ma maison : la joueuse est dans la chambre (avant « Décorer » : décorer la chambre)
##   passage=1                           Ma maison : la joueuse passe le seuil de la grande pièce vers la chambre
##                                       (passage=2 : de la chambre vers la grande pièce), la caméra derrière elle
##   decorer=1                           ouvre « Décorer » (vue de haut, grille, vignettes)
##   choisir=offert:tableCoffee          …et choisit cette vignette
##   glisser=1                           …et montre un objet posé en train d'être glissé (doigt pas levé)
##   empiler=1                           Ma maison : une table basse, une table d'appoint et une étagère avec une
##                                       gourmandise ou un petit objet dessus, et une gourmandise sur le lit
##   defiler=300                         fait défiler de 300 la liste ouverte (Décorer ou atelier), comme le doigt
##   temps=30                            temps de jeu restant aujourd'hui, en secondes (0 : fini)
##   maison6=1                           entre dans « Ma maison » (avec le temps, le message de fin si 0)
##   porte6=1                            demande à entrer dans « Ma maison » (le panneau si le temps est fini)
##   saut=0.4                            fait sauter la joueuse, puis capture 0,4 s après le décollage
##   utiliser=manger|s_asseoir|s_allonger|allumer|toucher   Ma maison (avec meublee= ou empiler=) : la
##                                       joueuse se sert du premier objet de ce genre (ActionsMaison)
##                                       Aussi « bonbon » (maison avec une bonbonnière, avec entrer=2)
##                                       et, dans le village, « s_asseoir » (bancs) et « s_allonger » (transats)
##   siege=banc:3                        …l'élément de cet identifiant (bancs « banc:N », transats « transat:N »,
##                                       « fixe:fauteuil », ou la clé d'un objet posé, ex. « meuble:loungeChair »)
##   poser=meuble:loungeChair,offert:tableCoffee+meuble:televisionVintage   Ma maison : pose ces objets (donnés
##                                       s'il le faut) sur des cases libres près du milieu de la grande pièce ;
##                                       « a+b » : b posé sur a
##   apres=1.0                           …et la capture est prise 1 s après (temps du jeu) ; -1 : elle
##                                       s'approche seulement (le gros bouton propose l'action)
##   face=20                             …caméra devant elle (20° de côté), sans recentrage
##   compagnons=fee:lilas,lapin,dragon   lot 4 : ces compagnons sont débloqués (sans dépenser d'étoiles)
##                                       et la suivent (« espèce:couleur », la couleur est facultative)
##   debloques=mouton                    …et ceux-là débloqués seulement (à la maison)
##   compagnon=lapin                     atelier=compagnons : la fiche et la vitrine de ce compagnon
##   confirmer=1                         …et « Débloquer » touché : la question « Oui / Non »
##   joie=1                              les compagnons se réjouissent (bonne réponse) juste avant la capture
##   entree=0.3,1                       lot 5 : la joueuse avance comme avec le joystick (x, y) pendant
##                                       « images » images (avec lacet=0 : vers (x, 0, y) dans le monde)
##   animal=chien                       lot 6 : la joueuse se place devant le premier chien du village (chien:1 :
##                                       le deuxième), tournée vers lui, la caméra derrière elle ; au bord de la mare
##                                       pour un canard. « recul=1.1 » : sa distance à l'animal (m) ; « cote=40 » : la
##                                       caméra 40° sur le côté (0 : juste derrière elle)
##   animaux=0                           cache les animaux (pour mesurer ce qu'ils coûtent)
##   caresser=0.4                        …puis elle le caresse (ou nourrit les canards) et la capture est prise
##                                       0,4 s après (cœurs, bond de joie)
##   nuit=1                             lot 7 : la nuit tout de suite (0.5 : le crépuscule, figé), sauvegardée
##   basculer=2.0                       …ou : touche « Nuit » (« Jour » la nuit) et capture 2 s après (transition)
##   monstre=pompon[:rang]              lot 7 (avec nuit=1) : la joueuse devant ce monstre (comme animal=), caméra
##                                       « cote » ; « recul=1.3 » sa distance
##   monstres=0                         cache les monstres (pour mesurer ce qu'ils coûtent)
##   bonjour=0.6                        …puis « Dire bonjour » (ou le bouton proposé) et capture 0,6 s après
##   cachecache=4                       …« Dire bonjour », puis « Jouer à cache-cache » : capture 4 s après
##   magasin=7                          lot 8 : entre dans le magasin 7 (Boutique d'habits) ou 8 (Magasin de meubles)
##   article=fete                       …la joueuse devant cet article (id de tenue, clé de Décorer « meuble:radio »,
##                                       ou son rang), tournée vers lui, la caméra derrière elle (« cote » degrés)
##   essayer=fete                       …essaie cette tenue (« Essayer »), capture « apres » s plus tard
##   miroir=1                           …la joueuse devant le miroir, tournée vers lui, la caméra derrière elle
##   vendeuse=1                         …la joueuse à 2,3 m devant la vendeuse, tournée vers elle, la caméra derrière elle
##   garder=1                           …puis « Garder »
##   prendre=1                          …« Prendre » l'article devant elle (le gros bouton), capture « apres » s plus tard
##   aire=balancoire:0                  lot 9 : la joueuse devant ce jeu de l'aire (balancoire:0, balancoire:1, toboggan,
##                                       tape_cul), la caméra derrière elle (« cote » degrés), puis elle s'en sert ; capture
##                                       « apres » s plus tard (toboggan : environ 1,5 s pour monter, puis la glissade)
##   enfant=Léa                         lot 9 : la joueuse devant cet enfant (nom, ou rang), tournée vers lui, à « recul » m
##   jouer=chat|cache|cherche           …puis elle joue avec lui (« Jouer à chat », « à cache-cache », « Je me cache ! ») ;
##                                       capture « apres » s plus tard ; « touche=1 » : puis « Touché ! » (chat), le chat
##                                       compte et la poursuit ; « cachette=x,z » : elle va se cacher là (il la cherche)
##   enfants=0                          cache les enfants (pour mesurer ce qu'ils coûtent ; ceux de la piscine aussi)
##   piscine=vue|plonger|ballon|bord    lot 10 : entre dans la piscine ; « plonger » : la joueuse au pied du plongeoir,
##                                       qui plonge (capture « apres » s plus tard : environ 2,6 s pour monter et
##                                       s'élancer, puis le vol) ; « ballon » : dans le petit bain, « Jouer au ballon »
##                                       (capture « apres » s plus tard) ; « bord » : assise au bord ; « vue » : rien de
##                                       plus (avec pos=, rot=, lacet=…). « maillot=1 » : « Mettre mon maillot » d'abord
##   montagne=camp                      lot 11 : entre dans la montagne ; la joueuse en bas du sentier (« bas »), au camp
##                                       (« camp »), devant le feu (« feu » : elle l'allume), sur la bûche avec une
##                                       guimauve (« guimauve »), dans le sac de couchage (« dormir » : elle s'y allonge),
##                                       assise sur le banc du belvédère (« sommet ») ; « vue » : rien de plus. Capture
##                                       « apres » s plus tard ; « pos=x,z » : ailleurs, posée sur le sol de la montagne ;
##                                       « nuit=1 » : la nuit de la montagne. Montagne agrandie : « rocher » (debout sur
##                                       un grand rocher plat), « pierres » (sur le chemin de pierres qui monte au
##                                       rocher aux fleurs), « foret » (la clairière de la forêt), « cime » (au cairn),
##                                       « longue_vue » (elle regarde dedans : capture « apres » s plus tard),
##                                       « tente_assise », « tente_allongee » (sous la tente)
##   maison=3:30:2.4:7                   caméra libre sur la maison 3 : 30° à droite de la façade, à 2,4 m
##                                       de haut, à 7 m du centre, visant la jonction des murs et du toit
## La sauvegarde des captures est à part (user://capture_sauvegarde.json, vidée à chaque capture).
## La capture affiche aussi dans le journal les appels de dessin et les primitives de l'image.

var _options := {"sortie": "build/captures/village.png", "images": "90", "marche": "0", "lacet": "", "perfs": "0",
		"distance": "", "tangage": "", "hauteur": "", "coiffure": "", "interface": "1", "joueuse": "1",
		"pos": "", "rot": "", "entrer": "", "cachettes": "0", "parents": "",
		"decouvrir": "", "demo_tableaux": "0", "vus": "0", "regarder": "", "anim": "", "zoom": "0", "tableau": "",
		"bravo": "0", "choix": "", "a_revoir": "", "ninja": "", "rappel": "", "carte": "", "revele": "0",
		"resultats": "0", "coffre": "", "jeu": "", "coups": "0",
		"niveau": "", "saisie": "", "valider": "0",
		"etoiles": "", "tenue": "", "accessoires": "", "atelier": "", "essai": "",
		"cadeaux": "0", "meublee": "", "decorer": "0", "choisir": "", "glisser": "0", "temps": "", "maison6": "0",
		"porte6": "0", "repondus": "0", "saut": "", "utiliser": "", "apres": "1.0", "face": "", "empiler": "0", "defiler": "",
		"meublee2": "", "piece": "", "passage": "",
		"voix_simulees": "0", "maison": "", "tourne": "", "siege": "", "poser": "",
		"compagnons": "", "debloques": "", "compagnon": "", "confirmer": "0", "joie": "0",
		"entree": "", "animal": "", "recul": "1.1", "caresser": "", "cote": "35", "animaux": "1",
		"nuit": "", "basculer": "", "monstre": "", "monstres": "1", "bonjour": "", "cachecache": "",
		"magasin": "", "article": "", "essayer": "", "miroir": "0", "vendeuse": "0", "garder": "0", "prendre": "0",
		"aire": "", "enfant": "", "jouer": "", "touche": "0", "cachette": "", "enfants": "1", "piscine": "", "maillot": "0",
		"montagne": ""}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var morceaux := argument.split("=", true, 1)
		if morceaux.size() == 2:
			# Les noms de l'interface (retour de Damien) : apprendre = decouvrir, interrogation = rappel.
			var cle: String = {"apprendre": "decouvrir", "interrogation": "rappel"}.get(morceaux[0], morceaux[0])
			_options[cle] = morceaux[1]
	_capturer.call_deferred()


func _capturer() -> void:
	Interieur.reperes_visibles = _options["cachettes"] == "1"
	# Sans type : l'autoload n'existe pas encore quand ce script est compilé.
	var sauvegarde = root.get_node("Sauvegarde")
	for suffixe in ["", ".1", ".2", ".3", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_sauvegarde.json" + suffixe))
	sauvegarde.utiliser("user://capture_sauvegarde.json")
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	root.add_child(principal)
	await process_frame
	principal.duree_fondu = 0.0
	principal.tableaux_demo = _options["demo_tableaux"] == "1"
	var listes = root.get_node("Listes")
	if _options["a_revoir"] != "":
		var nc: PackedStringArray = str(_options["a_revoir"]).split(":")
		var elements: Array = listes.liste_de_maison(int(nc[0]))["elements"]
		for e in elements.slice(0, int(nc[1])):
			listes.regler_boite(int(nc[0]), int(e["id"]), 1)
	if _options["niveau"] != "":
		var nl: PackedStringArray = str(_options["niveau"]).split(":")
		listes.regler_niveau(int(nl[0]), int(nl[1]))
	if _options["ninja"] != "":
		listes.regler_niveau(int(_options["ninja"]), 2, true)
	if _options["etoiles"] != "":
		sauvegarde.ajouter_etoiles(int(_options["etoiles"]))
	if _options["compagnons"] != "" or _options["debloques"] != "":
		var c := {"debloques": [], "choisis": [], "couleurs": {}, "noms": {}}
		for cle in ["compagnons", "debloques"]:
			for morceau in str(_options[cle]).split(",", false):
				var ec: PackedStringArray = morceau.split(":")
				c["debloques"].append(ec[0])
				if cle == "compagnons":
					c["choisis"].append(ec[0])
				if ec.size() > 1:
					c["couleurs"][ec[0]] = ec[1]
		sauvegarde.garder_compagnons(c)
	if _options["tenue"] != "" or _options["accessoires"] != "":
		var t := GardeRobe.tenue_portee()
		if _options["tenue"] != "":
			t = GardeRobe.avec_tenue_complete(t, _options["tenue"])
		if _options["accessoires"] != "":
			t["accessoires"] = Array(str(_options["accessoires"]).split(","))
		sauvegarde.garder_tenue(t)
	await _jeu_libre(principal, sauvegarde)
	if _options["atelier"] != "":
		await _atelier(principal)
	if _options["rappel"] != "":
		await principal.entrer(int(_options["rappel"]), "rappel")
		await _rappel(principal)
	if _options["coffre"] != "":
		await principal.entrer(int(_options["coffre"]), "coffre")
		await _coffre(principal)
	if _options["entrer"] != "":
		await principal.entrer(int(_options["entrer"]))
	if _options["piscine"] != "":
		await principal.entrer(9)  # Piscine.NUMERO (sans type : compilé avant les autoloads)
		if _options["maillot"] == "1":
			principal.mettre_maillot()
	if _options["magasin"] != "":
		await principal.entrer(int(_options["magasin"]))
	if _options["montagne"] != "":
		await principal.entrer(10)  # Montagne.NUMERO (sans type : compilé avant les autoloads)
	if _options["decouvrir"] != "":
		await principal.entrer(int(_options["decouvrir"]), "decouvrir")
		await _decouvrir(principal)
	if _options["choix"] != "":
		principal.demander_entree(int(_options["choix"]))
	if _options["pos"] != "" or _options["rot"] != "":
		var joueuse: Joueuse = principal.get_node("Joueuse")
		if _options["pos"] != "":
			var xz: PackedStringArray = str(_options["pos"]).split(",")
			joueuse.global_position = Vector3(float(xz[0]), 0.05, float(xz[1]))
		if _options["rot"] != "":
			joueuse.rotation.y = deg_to_rad(float(_options["rot"]))
		joueuse.reset_physics_interpolation()
		principal.get_node("CameraSuivi").placer_immediatement()
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	var joystick: Joystick = principal.get_node("Interface/Joystick")
	if _options["lacet"] != "":
		camera.lacet = deg_to_rad(float(_options["lacet"]))
		camera.recentrage_auto = false
	if _options["distance"] != "":
		camera.distance = float(_options["distance"])
	if _options["tangage"] != "":
		camera.tangage = deg_to_rad(float(_options["tangage"]))
		camera.recentrage_auto = false
	if _options["hauteur"] != "":
		camera.hauteur_visee = float(_options["hauteur"])
	if _options["coiffure"] != "":
		var modele: ModelePersonnage = principal.get_node("Joueuse/Modele")
		if modele.personnage:
			modele.personnage.definir_coiffure(_options["coiffure"])
	if _options["joueuse"] == "0":
		principal.get_node("Joueuse/Modele").visible = false
	if _options["interface"] == "0":
		principal.get_node("Interface").visible = false
	if _options["perfs"] == "1":
		principal.get_node("Interface/CompteurPerfs").basculer()
	if _options["marche"] == "1":
		var centre := Vector2(200, root.get_visible_rect().size.y - 200)
		joystick.toucher_debut(0, centre)
		joystick.toucher_deplace(0, centre + Vector2(45, -70))
	if _options["entree"] != "":
		var e: PackedStringArray = str(_options["entree"]).split(",")
		var j: Joueuse = principal.get_node("Joueuse")
		j.simulation = true
		j.entree_simulee = Vector2(float(e[0]), float(e[1]))
	if _options["parents"] != "":
		# Sans type : ce script est compilé avant que l'autoload « Listes » (utilisé par l'espace) existe.
		var espace = principal.get_node("EspaceParents")
		if _options["voix_simulees"] == "1":
			root.get_node("Voix").simuler([
				{"id": "voix.fr.thomas", "name": "Thomas", "language": "fr-FR"},
				{"id": "voix.fr.amelie", "name": "Amélie", "language": "fr-CA"},
				{"id": "voix.en.daniel", "name": "Daniel", "language": "en-GB"},
				{"id": "voix.de.anna", "name": "Anna", "language": "de-DE"}])
		espace.ouvrir()
		if _options["parents"] == "panneau":
			espace.afficher_panneau()
		elif _options["parents"] == "reglages":
			espace.afficher_panneau()
			await process_frame
			await process_frame
			var reglages: Control = espace.find_child("Reglages", true, false)
			var defile: ScrollContainer = reglages.get_parent().get_parent()
			# Tout en bas : les rangées des voix (le titre « Réglages » peut sortir par le haut).
			defile.scroll_vertical = int(reglages.position.y + reglages.size.y)
		elif _options["parents"] == "temps":
			# Demande du parent (3 déc. 2026) : la section « Temps de jeu » en haut de l'écran.
			espace.afficher_panneau()
			await process_frame
			await process_frame
			var temps: Control = espace.find_child("TempsDeJeu", true, false)
			var defile_temps: ScrollContainer = temps.get_parent().get_parent()
			defile_temps.scroll_vertical = int(minf(temps.position.y, temps.position.y + temps.size.y - defile_temps.size.y + 8.0))
		elif _options["parents"] == "editeur":
			espace.afficher_panneau()
			espace.modifier_maison(1)
		else:
			espace.question = Vector2i(7, 8)
			espace.taper("5")
			espace.get_node("Calcul").get_child(0).get_child(1).text = "Combien font 7 × 8 ?"
	if _options["maison"] != "":
		_camera_maison(principal)
	if _options["animaux"] == "0" and principal.village.animaux:
		principal.village.animaux.visible = false
		principal.village.animaux.process_mode = Node.PROCESS_MODE_DISABLED
	if _options["nuit"] != "":
		var v := float(_options["nuit"])
		var cycle = principal.cycle_actuel() if principal.cycle_actuel() else principal.village.cycle
		if v >= 1.0:
			cycle.regler(true, true)
		else:
			cycle.poser(v)
	if _options["monstres"] == "0" and principal.village.monstres:
		principal.village.monstres.visible = false
		principal.village.monstres.process_mode = Node.PROCESS_MODE_DISABLED
	if _options["magasin"] != "":
		await _magasin(principal)
	if _options["enfants"] == "0" and principal.village.enfants:
		principal.village.enfants.visible = false
		principal.village.enfants.process_mode = Node.PROCESS_MODE_DISABLED
	if _options["enfants"] == "0" and principal.piscine:
		principal.piscine.enfants.visible = false
		principal.piscine.enfants.process_mode = Node.PROCESS_MODE_DISABLED
	if _options["aire"] != "":
		await _aire(principal)
	if _options["enfant"] != "":
		await _pres_enfant(principal)
	if _options["piscine"] != "" and _options["piscine"] != "vue":
		await _a_la_piscine(principal)
	if _options["montagne"] != "":
		await _a_la_montagne(principal)
	if _options["animal"] != "":
		await _pres_animal(principal)
	if _options["monstre"] != "":
		await _pres_monstre(principal)
	for i in int(_options["images"]):
		await process_frame
	if _options["caresser"] != "":
		var proche: Dictionary = principal.village.animaux.cible_proche(principal.joueuse.global_position)
		if proche.is_empty() or not principal.caresser(proche["indice"]):
			print("ÉCHEC : aucun animal à caresser")
		for i in int(round(float(_options["caresser"]) * 60.0)):
			await process_frame
	if _options["basculer"] != "":
		principal.basculer_nuit()
		for i in int(round(float(_options["basculer"]) * 60.0)):
			await process_frame
	if _options["bonjour"] != "" or _options["cachecache"] != "":
		var mn = principal.village.monstres
		var proche: Dictionary = mn.cible_proche(principal.joueuse.global_position)
		if proche.is_empty() or not principal.parler_monstre(proche["indice"]):
			print("ÉCHEC : aucun monstre à qui dire bonjour")
		elif _options["cachecache"] != "":
			for i in 140:
				await process_frame
			if not principal.parler_monstre(proche["indice"]):
				print("ÉCHEC : le monstre ne joue pas")
		var attente := float(_options["cachecache"] if _options["cachecache"] != "" else _options["bonjour"])
		for i in int(round(attente * 60.0)):
			await process_frame
	if _options["saut"] != "":
		var joueuse = principal.get_node("Joueuse")
		joueuse.sauter()
		for i in int(round(float(_options["saut"]) * Engine.physics_ticks_per_second)):
			await physics_frame
	if _options["utiliser"] != "":
		await _utiliser(principal)
	if _options["joie"] == "1":
		principal.compagnons.rejouir()
		for i in 12:
			await process_frame
	if _options["anim"] != "" and principal.carte.animation:
		principal.carte.animation.demarrer()
		principal.carte.animation.avancer(float(_options["anim"]))
		await process_frame
	await RenderingServer.frame_post_draw
	print("Mesure : %d appels de dessin, %d primitives, %d objets dessinés" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)


## Lot 8 : dans un magasin, devant un article ou le miroir ; essayer, garder, prendre.
func _magasin(principal: Node) -> void:
	var m = principal.magasin  # sans type : compilé avant les autoloads (Sauvegarde)
	if m == null:
		print("ÉCHEC : magasin= demande un magasin (7 ou 8)")
		return
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	if _options["essayer"] != "":
		m.essayer(_options["essayer"])
		await _attendre_jeu(1.0)
	var cible := Vector3.INF
	if _options["article"] != "":
		var k := -1
		for i in m.articles.size():
			var cle := str(m.articles[i]["cle"])
			if cle == _options["article"] or cle == "tenue:" + _options["article"] or str(i) == _options["article"]:
				k = i
				break
		if k < 0:
			print("ÉCHEC : article inconnu « %s »" % _options["article"])
			return
		var a: Dictionary = m.articles[k]
		var c: Vector3 = m.to_global(a["position"])
		var vers_porte: Vector3 = (principal.interieur.to_global(principal.interieur.point_entree) - c)
		vers_porte.y = 0.0
		var devant: Vector3 = a.get("devant", vers_porte.normalized())
		cible = c
		joueuse.global_position = c + devant * (float(a["rayon"]) + 0.55) + Vector3(0, 0.05, 0)
	elif _options["vendeuse"] == "1" and m.vendeuse:
		cible = m.vendeuse.global_position
		cible.y = 0.0
		joueuse.global_position = cible + m.vendeuse.global_basis.z * 2.3 + Vector3(0, 0.05, 0)
	elif _options["miroir"] == "1" and m.miroir:
		cible = m.miroir.global_position
		joueuse.global_position = cible + m.miroir.global_basis.z * 1.0 + Vector3(0, 0.05, 0)
	if cible != Vector3.INF:
		var v := cible - joueuse.global_position
		joueuse.rotation.y = atan2(v.x, v.z)
		joueuse.velocity = Vector3.ZERO
		joueuse.reset_physics_interpolation()
		camera.lacet = joueuse.rotation.y + PI + deg_to_rad(float(_options["cote"]) if _options["article"] != "" else 0.0)
		camera.recentrage_auto = false
		camera.placer_immediatement()
		principal.compagnons.replacer()
		await _attendre_jeu(0.3)
	if _options["garder"] == "1":
		m.garder()
	if _options["prendre"] == "1":
		var proche: Dictionary = m.cible_proche(joueuse.global_position, joueuse.global_basis.z)
		if proche.is_empty() or not principal.agir_magasin(proche["indice"]):
			print("ÉCHEC : rien à prendre")
		await _attendre_jeu(float(_options["apres"]))


func _attendre_jeu(secondes: float) -> void:
	for i in int(round(secondes * 60.0)):
		await process_frame


## Lot 6 : la joueuse devant un animal (`animal=espèce[:rang]`), tournée vers lui, la caméra derrière elle.
func _pres_animal(principal: Node) -> void:
	var v: PackedStringArray = str(_options["animal"]).split(":")
	var rang := int(v[1]) if v.size() > 1 else 0
	var trouve: Node3D = null
	for a in principal.village.animaux.animaux:
		if a.espece == v[0]:
			if rang == 0:
				trouve = a
				break
			rang -= 1
	if trouve == null:
		print("ÉCHEC : pas d'animal « %s »" % _options["animal"])
		return
	var joueuse: Node3D = principal.get_node("Joueuse")
	var pa: Vector2 = trouve.promeneur.position
	var place: Vector2
	if trouve.promeneur.milieu == "eau":
		# Au bord de la mare, du côté du canard.
		var mare = principal.village.mare
		var c := Vector2(mare.global_position.x, mare.global_position.z)
		var dir := (pa - c).normalized() if pa.distance_to(c) > 0.1 else Vector2(-1, 0)
		place = c + dir * (mare.rayon + 0.55)
	else:
		var avant := Vector2(sin(trouve.promeneur.cap), cos(trouve.promeneur.cap))
		place = pa + avant * float(_options["recul"])
		var carte = principal.village.animaux.carte
		if not carte.libre(place):
			for k in 16:
				var essai := pa + avant.rotated(k * TAU / 16.0) * float(_options["recul"])
				if carte.libre(essai):
					place = essai
					break
	joueuse.global_position = Vector3(place.x, 0.05, place.y)
	joueuse.rotation.y = atan2(pa.x - place.x, pa.y - place.y)
	joueuse.reset_physics_interpolation()
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	camera.placer_immediatement()
	camera.recentrage_auto = false
	camera.lacet = wrapf(joueuse.rotation.y + PI + deg_to_rad(float(_options["cote"])), -PI, PI)
	await physics_frame


## Lot 7 : la joueuse devant un monstre (`monstre=espèce[:rang]`), tournée vers lui, la caméra derrière elle.
func _pres_monstre(principal: Node) -> void:
	var v: PackedStringArray = str(_options["monstre"]).split(":")
	var rang := int(v[1]) if v.size() > 1 else 0
	var trouve: Node3D = null
	for m in principal.village.monstres.monstres:
		if m.espece == v[0]:
			if rang == 0:
				trouve = m
				break
			rang -= 1
	if trouve == null:
		print("ÉCHEC : pas de monstre « %s »" % _options["monstre"])
		return
	var joueuse: Node3D = principal.get_node("Joueuse")
	var pa: Vector2 = trouve.promeneur.position
	var avant := Vector2(sin(trouve.promeneur.cap), cos(trouve.promeneur.cap))
	var recul := float(_options["recul"]) if _options["recul"] != "1.1" else 1.3
	var carte = principal.village.monstres.carte
	var place := pa + avant * recul
	if not carte.libre(place):
		for k in 16:
			var essai := pa + avant.rotated(k * TAU / 16.0) * recul
			if carte.libre(essai):
				place = essai
				break
	joueuse.global_position = Vector3(place.x, 0.05, place.y)
	joueuse.rotation.y = atan2(pa.x - place.x, pa.y - place.y)
	joueuse.reset_physics_interpolation()
	# Il la regarde déjà (le promeneur se tourne vers elle).
	trouve.promeneur.cap = atan2(place.x - pa.x, place.y - pa.y)
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	camera.placer_immediatement()
	camera.recentrage_auto = false
	camera.lacet = wrapf(joueuse.rotation.y + PI + deg_to_rad(float(_options["cote"])), -PI, PI)
	await physics_frame


## Lot 9 : la joueuse devant un jeu de l'aire (`aire=id`), qui s'en sert ; capture « apres » s plus tard.
func _aire(principal: Node) -> void:
	var aire = principal.village.aire
	var k: int = aire.indice(_options["aire"])
	if k < 0:
		print("ÉCHEC : pas de jeu « %s » sur l'aire" % _options["aire"])
		return
	var joueuse: Joueuse = principal.joueuse
	var a: Vector3 = aire.acces(k)
	var poste: Dictionary = aire.postes[k]
	var vers: Vector3 = poste.get("sol", poste.get("tour", poste.get("axe", a))) - a
	joueuse.global_position = a + Vector3(0, 0.05, 0)
	joueuse.rotation.y = atan2(vers.x, vers.z)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	camera.placer_immediatement()
	principal.compagnons.replacer()
	await _attendre_jeu(0.3)
	if not principal.utiliser_aire(k):
		print("ÉCHEC : la joueuse ne peut pas prendre « %s »" % _options["aire"])
	# La caméra derrière elle une fois assise (« cote » degrés sur le côté).
	await _attendre_jeu(minf(0.6, float(_options["apres"])))
	var regard := -PI * 0.5 if poste["type"] == "toboggan" else joueuse.rotation.y  # la glissade va vers l'ouest
	camera.lacet = wrapf(regard + PI + deg_to_rad(float(_options["cote"])), -PI, PI) if _options["lacet"] == "" \
			else deg_to_rad(float(_options["lacet"]))
	await _attendre_jeu(maxf(float(_options["apres"]) - 0.6, 0.0))
	print("Aire : %s, état « %s » (%.2f s)" % [_options["aire"], poste.get("etat", ""), float(poste.get("temps", 0.0))])


## Lot 10 : à la piscine, `piscine=plonger|ballon|bord` ; capture « apres » s plus tard.
func _a_la_piscine(principal: Node) -> void:
	# Sans type : Piscine dépend d'autoloads qui n'existent pas encore quand ce script est compilé.
	var piscine = principal.piscine
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	var place := Vector3.ZERO
	var regard := 0.0
	match _options["piscine"]:
		"plonger":
			place = piscine.pied_plongeoir() + Vector3(0.5, 0.05, 0)
			regard = -PI * 0.5
		"ballon":
			var c: Vector2 = piscine.enfants.centre_jeu()
			place = Vector3(c.x - 0.3, piscine.hauteur_sol(c + Vector2(-0.3, 1.9)) + 0.05, c.y + 1.9)
			regard = PI
		"bord":
			place = Vector3(-2.6, 0.05, 1.0 + 0.45)  # le bord sud du bassin (Piscine.BASSIN)
			regard = PI
	joueuse.global_position = piscine.to_global(place)
	joueuse.rotation.y = regard
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	camera.placer_immediatement()
	# La caméra derrière elle (« cote » degrés sur le côté), ou au « lacet » demandé.
	camera.lacet = wrapf(regard + PI + deg_to_rad(float(_options["cote"])), -PI, PI) if _options["lacet"] == "" \
			else deg_to_rad(float(_options["lacet"]))
	principal.compagnons.replacer()
	await _attendre_jeu(0.4)
	match _options["piscine"]:
		"plonger":
			if not principal.agir_piscine(0):  # Piscine.PLONGER
				print("ÉCHEC : elle ne plonge pas")
		"ballon":
			if not principal.jouer_ballon(0):  # EnfantsPiscine.JOUER
				print("ÉCHEC : pas de jeu de ballon")
		"bord":
			if not principal.agir_piscine(1):  # Piscine.BORD
				print("ÉCHEC : elle ne s'assied pas au bord")
	await _attendre_jeu(float(_options["apres"]))


## Lot 11 : dans la montagne, `montagne=bas|camp|feu|guimauve|dormir|sommet|vue` (et `pos=x,z` : posée sur
## le sol de la montagne) ; capture « apres » s plus tard.
func _a_la_montagne(principal: Node) -> void:
	# Sans type : Montagne dépend d'autoloads qui n'existent pas encore quand ce script est compilé.
	var m = principal.montagne
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	var place := Vector2.INF
	var regard := PI
	match _options["montagne"]:
		"bas":
			place = Vector2(0.0, 34.0)
		"camp":
			place = Vector2(3.2, 6.2)
		"feu":
			place = Vector2(2.0, 1.2)
		"guimauve":
			place = Vector2(2.0, -4.4)
			regard = 0.0
		"dormir":
			place = Vector2(5.0, 1.0)
			regard = -PI * 0.5
		"sommet":
			place = Vector2(-1.0, -36.4)
		"foret":
			place = m.CLAIRIERE_FORET + Vector2(-2.6, 2.4)
			regard = deg_to_rad(140.0)
		"cime":
			place = m.CIME + Vector2(-1.6, -1.4)
			regard = deg_to_rad(50.0)
		"longue_vue":
			place = m.LONGUE_VUE + Vector2(0.8, 1.2)
		"tente_assise", "tente_allongee":
			place = Vector2(m.tente.milieu().x, m.tente.milieu().z)
			regard = m.tente.base.get_euler().y + PI
	var haut := NAN
	match _options["montagne"]:
		"rocher":
			var r: Dictionary = m.rochers.filter(func(q: Dictionary) -> bool:
				return (q["centre"] as Vector2).distance_to(m.ROCHERS_PLATS[1][0]) < 1.5)[0]
			place = r["centre"]
			haut = float(r["dessus"]) + 0.05
			regard = deg_to_rad(200.0)
		"pierres":
			var p: Dictionary = m.pierres_plates[m.chemins_pierres["fleurs"]["pierres"][2]]
			place = p["centre"]
			haut = float(p["dessus"]) + 0.05
			regard = PI
	if _options["pos"] != "":
		var xz: PackedStringArray = str(_options["pos"]).split(",")
		place = Vector2(float(xz[0]), float(xz[1]))
		regard = deg_to_rad(float(_options["rot"])) if _options["rot"] != "" else PI
	if place != Vector2.INF:
		joueuse.global_position = m.to_global(Vector3(place.x, m.hauteur_sol(place) + 0.05 if is_nan(haut) else haut, place.y))
		joueuse.rotation.y = regard
		joueuse.velocity = Vector3.ZERO
		joueuse.reset_physics_interpolation()
		camera.placer_immediatement()
		principal.compagnons.replacer()
	if _options["lacet"] == "" and _options["montagne"] != "vue":
		camera.lacet = wrapf(regard + PI + deg_to_rad(float(_options["cote"])), -PI, PI)
		camera.recentrage_auto = false
	await _attendre_jeu(0.4)
	match _options["montagne"]:
		"feu":
			if not principal.agir_montagne(0):  # Montagne.ALLUMER
				print("ÉCHEC : le feu ne s'allume pas")
		"guimauve":
			if not m.feu.allume:
				m.feu.allumer(true)
			if not principal.agir_montagne(1):  # Montagne.GUIMAUVE
				print("ÉCHEC : pas de guimauve")
		"dormir":
			var a = principal.actions_maison
			if a == null or not a.utiliser(a.indice("sac")):
				print("ÉCHEC : elle ne s'allonge pas")
		"sommet":
			var a = principal.actions_maison
			if a == null or not a.utiliser(a.indice("banc:0")):
				print("ÉCHEC : elle ne s'assoit pas sur le banc")
		"longue_vue":
			if not principal.agir_montagne(2):  # Montagne.REGARDER
				print("ÉCHEC : elle ne regarde pas dans la longue-vue")
		"tente_assise", "tente_allongee":
			var a = principal.actions_maison
			var id := "tente:coussin" if _options["montagne"] == "tente_assise" else "tente:sac"
			if a == null or not a.utiliser(a.indice(id)):
				print("ÉCHEC : elle ne s'installe pas sous la tente")
	await _attendre_jeu(float(_options["apres"]))


## Lot 9 : la joueuse devant un enfant (`enfant=nom` ou rang), tournée vers lui ; `jouer=chat|cache`.
func _pres_enfant(principal: Node) -> void:
	var ev = principal.village.enfants
	var trouve: Node3D = null
	var k := -1
	for i in ev.enfants.size():
		if ev.enfants[i].nom == _options["enfant"] or str(i) == _options["enfant"]:
			trouve = ev.enfants[i]
			k = i
	if trouve == null:
		print("ÉCHEC : pas d'enfant « %s »" % _options["enfant"])
		return
	var joueuse: Joueuse = principal.joueuse
	var pa: Vector2 = trouve.promeneur.position
	var recul := float(_options["recul"])
	var place: Vector2 = pa + Vector2(0, recul)
	for j in 16:
		var essai: Vector2 = pa + Vector2(0, recul).rotated(j * TAU / 16.0)
		if ev.carte.libre(essai):
			place = essai
			break
	joueuse.global_position = Vector3(place.x, 0.05, place.y)
	joueuse.rotation.y = atan2(pa.x - place.x, pa.y - place.y)
	joueuse.reset_physics_interpolation()
	trouve.promeneur.cap = atan2(place.x - pa.x, place.y - pa.y)
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	camera.placer_immediatement()
	camera.lacet = wrapf(joueuse.rotation.y + PI + deg_to_rad(float(_options["cote"])), -PI, PI)
	await physics_frame
	if _options["jouer"] != "":
		trouve.prochain_jeu = _options["jouer"]
		if not principal.jouer_enfant(k):
			print("ÉCHEC : l'enfant ne joue pas")
		if _options["touche"] == "1":
			await _attendre_jeu(0.6)
			ev.interagir(k)
		if _options["cachette"] != "":
			# Retours iPad : elle part se cacher loin (cache-cache où il la cherche) ; la caméra la suit.
			var v: PackedStringArray = str(_options["cachette"]).split(",")
			var q := Vector3(float(v[0]), 0.05, float(v[1]))
			joueuse.global_position = q
			joueuse.rotation.y = atan2(pa.x - q.x, pa.y - q.z)
			joueuse.reset_physics_interpolation()
			camera.placer_immediatement()
			camera.lacet = wrapf(joueuse.rotation.y + PI + deg_to_rad(float(_options["cote"])), -PI, PI)
			principal.compagnons.replacer()
		await _attendre_jeu(float(_options["apres"]))
		print("Enfants : jeu « %s », phase « %s », %s : « %s »" % [ev.jeu, ev.phase, trouve.nom, trouve.derniere_phrase])


## Retour iPad (toits) : une caméra libre autour d'une maison, pour voir la jonction murs / toit.
func _camera_maison(principal: Node) -> void:
	var v: PackedStringArray = str(_options["maison"]).split(":")
	var maison: Node3D = principal.village.maison(int(v[0]))
	var angle := deg_to_rad(float(v[1]) if v.size() > 1 else 0.0)
	var haut := float(v[2]) if v.size() > 2 else 2.4
	var dist := float(v[3]) if v.size() > 3 else 7.0
	var dir: Vector3 = maison.global_transform.basis * Vector3(sin(angle), 0.0, cos(angle))
	var cible: Vector3 = maison.global_position + Vector3(0.0, 2.3, 0.0)
	var camera := Camera3D.new()
	camera.fov = 50.0
	principal.add_child(camera)
	camera.global_position = maison.global_position + dir * dist + Vector3(0.0, haut, 0.0)
	camera.look_at(cible)
	camera.make_current()
	principal.get_node("Joueuse/Modele").visible = false
	principal.get_node("Interface").visible = false


## Retour iPad (manger, s'asseoir…) : la joueuse va près du premier objet de ce genre et s'en sert.
func _utiliser(principal: Node) -> void:
	var actions = principal.actions_en_cours()
	if actions == null:
		print("ÉCHEC : utiliser= demande Ma maison, une maison avec une bonbonnière, ou le village")
		return
	var joueuse = principal.get_node("Joueuse")
	for k in actions.elements.size():
		var e: Dictionary = actions.elements[k]
		if e["action"] != _options["utiliser"]:
			continue
		if _options["siege"] != "" and e["id"] != _options["siege"] and not str(e["id"]).begins_with(_options["siege"] + "@"):
			continue
		var b: AABB = e.get("support", e["boite"])
		var devant: Vector3 = e["devant"]
		joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.0, b.get_center().z) + devant * (maxf(b.size.x, b.size.z) * 0.5 + 0.6))
		joueuse.rotation.y = atan2(-devant.x, -devant.z)
		joueuse.reset_physics_interpolation()
		await physics_frame
		if float(_options["apres"]) >= 0.0:
			actions.utiliser(k)
		break
	for i in int(round(maxf(float(_options["apres"]), 0.1) * Engine.physics_ticks_per_second)):
		await physics_frame
	if _options["face"] != "":
		var camera: CameraSuivi = principal.get_node("CameraSuivi")
		camera.recentrage_auto = false
		camera.placer_immediatement()
		camera.lacet = wrapf(joueuse.rotation.y + deg_to_rad(float(_options["face"])), -PI, PI)
		await process_frame


## Le jeu libre (étape 7) : inventaire, Ma maison meublée, décoration, temps de jeu.
func _jeu_libre(principal: Node, sauvegarde: Node) -> void:
	var temps_jeu = root.get_node("TempsJeu")
	if _options["cadeaux"] == "1":
		for id: String in Recompenses.MEUBLES:
			sauvegarde.donnees["meubles"][id] = 1
		for id in ["cupcake", "cake-birthday", "watermelon", "donut-sprinkles", "sundae", "apple", "pineapple",
				"ice-cream", "strawberry", "pumpkin"]:
			sauvegarde.donnees["sac"][id] = 1
		sauvegarde.enregistrer()
	if _options["temps"] != "":
		var restant := float(_options["temps"])
		sauvegarde.garder_temps_jeu({"date": temps_jeu.aujourdhui(),
				"utilise": Reglages.TEMPS_JEU_OFFERT_MINUTES * 60.0 - restant, "gagne": 0})
	if _options["porte6"] == "1":
		principal.demander_entree(6)
		return
	if _options["meublee"] == "" and _options["decorer"] != "1" and _options["maison6"] != "1" and _options["empiler"] != "1" \
			and _options["meublee2"] == "" and _options["piece"] == "" and _options["passage"] == "" and _options["poser"] == "":
		return
	await principal.entrer(6)
	var m = principal.ma_maison
	if _options["meublee"] != "":
		var cases: Array = m.cases_utilisables(0)
		var inventaire: Array = m.inventaire()
		var n := mini(int(_options["meublee"]), inventaire.size())
		for i in n:
			# Des cases réparties dans la pièce, pas toutes collées.
			var k := int(float(i) * cases.size() / n + 0.5 * (i % 2)) % cases.size()
			while not m.case_libre(cases[k]):
				k = (k + 1) % cases.size()
			m.poser(inventaire[i]["cle"], cases[k], i % 4)
	if _options["meublee2"] != "":
		_meubler_chambre(m, int(_options["meublee2"]))
	if _options["empiler"] == "1":
		_empiler(m, sauvegarde)
	if _options["poser"] != "":
		_poser(m, sauvegarde)
	if _options["piece"] != "" or _options["passage"] != "":
		await _placer_dans_ma_maison(principal)
	if _options["decorer"] == "1":
		principal.ouvrir_decoration()
		var d = principal.meubler
		if _options["choisir"] != "":
			d.choisir(_options["choisir"])
		if _options["glisser"] == "1" and not m.objets.is_empty():
			var depart: Vector2i = m.objets[0]["case"]
			var arrivee := depart
			for c in m.cases_utilisables(m.piece_de_case(depart)):
				if m.case_libre(c) and c.distance_to(depart) > 2.0:
					arrivee = c
					break
			await process_frame
			d.appui(d.ecran_de_case(depart))
			d.glisser(d.ecran_de_case(arrivee))
		if _options["defiler"] != "":
			await _defiler(d.defilement_tactile)
	await process_frame


## La chambre (deuxième pièce) meublée de `n` objets, en partant de la fin de l'inventaire (d'autres
## objets que dans la grande pièce), avec une gourmandise sur la table basse et une lampe allumable.
func _meubler_chambre(m: Node, n: int) -> void:
	var cases: Array = m.cases_utilisables(1)
	var inventaire: Array = m.inventaire()
	var cles: Array = ["offert:tableCoffee", "objet:cupcake", "meuble:lampRoundTable", "offert:chairCushion", "offert:books"]
	for i in range(inventaire.size() - 1, -1, -1):
		if cles.size() >= n:
			break
		if not cles.has(inventaire[i]["cle"]):
			cles.append(inventaire[i]["cle"])
	var k := 0
	for i in mini(n, cles.size()):
		var cle: String = cles[i]
		if cle == "objet:cupcake" and i > 0:
			# Sur la table basse posée juste avant.
			if m.poser(cle, cases[maxi(0, k - 1)], 0):
				continue
		k = int(float(i) * cases.size() / n + 0.5 * (i % 2)) % cases.size()
		var essais := 0
		while not m.case_libre(cases[k]) and essais < cases.size():
			k = (k + 1) % cases.size()
			essais += 1
		m.poser(cle, cases[k], i % 4)
		k += 1


## Ma maison : la joueuse dans la chambre (piece=2), ou en train de passer le seuil (passage=1 ou 2).
func _placer_dans_ma_maison(principal: Node) -> void:
	var interieur: Interieur = principal.interieur
	var joueuse: Joueuse = principal.get_node("Joueuse")
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	var point := Vector3.ZERO
	var regard := Vector3.FORWARD
	if _options["passage"] != "" and not interieur.ouvertures.is_empty():
		var o: Dictionary = interieur.ouvertures[0]
		var vers: Vector2 = o["normale"] * (1.0 if _options["passage"] == "1" else -1.0)
		var c: Vector2 = o["centre"] + vers * 0.15
		point = Vector3(c.x, 0.05, c.y)
		regard = Vector3(vers.x, 0, vers.y)
	elif interieur.salles.size() > 1:
		var k := clampi(int(_options["piece"]) - 1, 0, interieur.salles.size() - 1)
		point = (interieur.salles[k]["centre"] as Vector3) + Vector3(-0.6, 0.05, 1.3)
		regard = Vector3(0.35, 0, -1).normalized()
	joueuse.global_position = interieur.to_global(point)
	joueuse.rotation.y = atan2(regard.x, regard.z)
	joueuse.reset_physics_interpolation()
	camera.lacet = wrapf(joueuse.rotation.y + PI, -PI, PI)
	camera.placer_immediatement()
	await physics_frame
	await process_frame


## Des petits objets posés sur des meubles (objets empilés) : près du centre de la pièce, bien visibles.
func _empiler(m: Node, sauvegarde: Node) -> void:
	for id in ["sideTable", "bookcaseOpenLow"]:
		sauvegarde.donnees["meubles"][id] = 1
	for id in ["cupcake", "cake-birthday", "watermelon"]:
		sauvegarde.donnees["sac"][id] = maxi(1, int(sauvegarde.donnees["sac"].get(id, 0)))
	sauvegarde.enregistrer()
	var cases: Array = m.cases_utilisables(0)
	var paires := [["offert:tableCoffee", "objet:cake-birthday"], ["meuble:sideTable", "offert:plantSmall2"],
			["meuble:bookcaseOpenLow", "objet:cupcake"]]
	var k := cases.size() / 3
	for paire in paires:
		while k < cases.size() and not m.case_libre(cases[k]):
			k += 1
		if k >= cases.size():
			break
		m.poser(paire[0], cases[k], 0)
		m.poser(paire[1], cases[k], 1)
		k += 3
	if not m.dessus_fixes.is_empty():
		m.poser("objet:watermelon", m.dessus_fixes.keys()[0], 0)


## Pose les objets de l'option « poser » (donnés s'il le faut) sur des cases libres près du milieu de
## la grande pièce ; « a+b » : b sur a.
func _poser(m: Node, sauvegarde: Node) -> void:
	for groupe: String in str(_options["poser"]).split(","):
		var cles := groupe.split("+")
		for cle in cles:
			var gi: PackedStringArray = cle.split(":")
			if gi[0] == "meuble":
				sauvegarde.donnees["meubles"][gi[1]] = maxi(1, int(sauvegarde.donnees["meubles"].get(gi[1], 0)))
		sauvegarde.enregistrer()
		var meilleure := Vector2i(-1, -1)
		for c: Vector2i in m.cases_utilisables(0):
			if m.case_libre(c) and (meilleure.x < 0 or m.centre_case(c).length() < m.centre_case(meilleure).length()):
				meilleure = c
		for cle in cles:
			m.poser(cle, meilleure, 0)


## Fait défiler la liste de `dt` (DefilementTactile) de la valeur de l'option « defiler ».
func _defiler(dt: Node) -> void:
	await process_frame
	await process_frame
	dt.defiler(float(_options["defiler"]))


## L'atelier : entre dans « Ma maison », s'approche du miroir et l'ouvre sur l'onglet demandé.
func _atelier(principal: Node) -> void:
	await principal.entrer(6)
	principal.ouvrir_atelier()
	var a = principal.atelier  # sans type : StyleJeu (via Atelier) utilise l'autoload Sons
	a.montrer_onglet(_options["atelier"])
	if _options["compagnon"] != "":
		a.voir_compagnon(_options["compagnon"])
	if _options["confirmer"] == "1":
		a.demander_deblocage()
	if _options["tourne"] != "":
		a.tourner_de(deg_to_rad(float(_options["tourne"])))
	if _options["essai"] != "":
		for e in str(_options["essai"]).split(","):
			var ci: PackedStringArray = e.split(":")
			if ci[0] == "partie":
				# Onglet Couleurs : la partie à colorier (haut, bas…), lot 3.
				a.partie_couleur = ci[1]
				a.montrer_onglet(a.onglet)
			else:
				a.choisir(ci[0], ci[1])
	if _options["defiler"] != "":
		await _defiler(a.find_child("DefilementTactile", true, false))


## Les options du mode « Apprendre » : cartes vues, carte ouverte, tableau, écran de fin.
func _decouvrir(principal: Node) -> void:
	var d = principal.decouvrir
	if d == null:
		return
	for k in mini(int(_options["vus"]), d.cachettes.size()):
		principal.regarder_cachette(k)
		principal.carte.fermer()
	if _options["bravo"] == "1":
		for k in d.cachettes.size():
			principal.regarder_cachette(k)
			principal.carte.fermer()
	if _options["regarder"] != "":
		principal.regarder_cachette(int(_options["regarder"]))
		if _options["zoom"] == "1":
			principal.carte.zoomer_image_lecon()
	if _options["tableau"] != "":
		principal.regarder_tableau(int(_options["tableau"]))
	await process_frame


## Les options du mode « Interrogation » : une carte (révélée ou non), ou l'écran de fin.
func _rappel(principal: Node) -> void:
	var r = principal.rappel
	if r == null:
		return
	for k in mini(int(_options["repondus"]), r.cachettes.size()):
		if r.element_a_montrer(k) < 0 or r.finie:
			continue
		principal.rappeler_cachette(k)
		if principal.carte_rappel.en_dictee:
			var cr = principal.carte_rappel
			cr.taper(ReglesRappel.lettres_attendues(cr.cases.mot, cr.cases.motif) if k != 1 else "x")
			cr.valider()
			cr.bouton_continuer.pressed.emit()
		else:
			principal.carte_rappel.reveler()
			principal.carte_rappel.donner_verdict(0.0 if k == 1 else 1.0)
	if _options["resultats"] == "1":
		var une_a_revoir := false
		for k in r.cachettes.size():
			while r.element_a_montrer(k) >= 0 and not r.finie:
				principal.rappeler_cachette(k)
				principal.carte_rappel.reveler()
				var it: Dictionary = r.liste["items"][principal._element_rappel]
				var pts := 1.0
				if not une_a_revoir and it.get("kind") != "lecon":
					pts = 0.0
					une_a_revoir = true
				principal.carte_rappel.donner_verdict(pts)
				if r.finie:
					break
	var carte := str(_options["carte"])
	if carte != "":
		var k := -1
		if carte.is_valid_int():
			k = int(carte)
		else:
			for c in r.cachettes.size():
				var it: Dictionary = r.liste["items"][r.cachettes[c]["elements"][0]]
				var est_lecon: bool = it.get("kind") == "lecon"
				if (carte == "lecon" and est_lecon and it.get("titre", "") != "") or (carte == "question" and not est_lecon):
					k = c
					break
		if k >= 0:
			principal.rappeler_cachette(k)
			if _options["revele"] == "1":
				principal.carte_rappel.reveler()
			if _options["saisie"] == "juste":
				var cr = principal.carte_rappel
				cr.taper(ReglesRappel.lettres_attendues(cr.cases.mot, cr.cases.motif))
			elif _options["saisie"] != "":
				principal.carte_rappel.taper(str(_options["saisie"]))
			if _options["valider"] == "1":
				principal.carte_rappel.valider()
	await process_frame


## Les options du coffre : le choix du jeu, un QCM ou des paires.
func _coffre(principal: Node) -> void:
	principal.ouvrir_coffre()
	var jeu = principal.jeu_coffre
	jeu.delai = 0.0
	if _options["jeu"] == "":
		return
	jeu.commencer(str(_options["jeu"]), 7)
	if _options["coups"] == "fin" and _options["jeu"] == "qcm":
		var garde := 0
		while jeu.ecran == "qcm" and garde < 40:
			garde += 1
			jeu.choisir(jeu.partie.indice_bonne())
			jeu.suivant()
	if _options["coups"] == "1":
		if _options["jeu"] == "qcm":
			jeu.choisir((jeu.partie.indice_bonne() + 1) % 4)
		else:
			var ids: Array = jeu.partie.ids_manche()
			jeu.toucher("q", int(ids[0]))
			jeu.toucher("r", int(ids[0]))
			jeu.toucher("q", int(ids[1]))
	await process_frame
