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
## Étape 4 (« Apprendre », d'abord appelé « Découvrir ») : devant une maison qui a une liste,
## « Entrer » ouvre d'abord le choix (ChoixPorte) ; en mode Apprendre, les objets de la maison
## (Decouvrir) se regardent en les touchant ou par « Regarder » à 2 m ou moins. Chaque carte (CarteDecouverte) fige le monde :
## get_tree().paused = true, joystick masqué ; seules les cartes tournent (PROCESS_MODE_ALWAYS).
## Les textes des boutons sont sans emoji : l'iPad ne les affiche pas avec la police du jeu.
##
## Étape 5 : « Interrogation » (d'abord appelé « Se rappeler » ; SeRappeler : les mêmes objets aux
## mêmes cachettes, avec un repère d'état, CarteRappel, fin de session), « M'interroger sur
## ceux-là » (seulement les éléments à revoir). Même pause du monde (figer()). Types de listes (Damien,
## déc. 2026) : une liste « QCM », « Relier les réponses » ou « QCM + relier » pose ses questions avec
## EcranExercice (le coffre de l'étape 5 est retiré).
## Toucher une cible (objet, repère, tableau) se fait en espace écran : la cible active
## projetée la plus proche du doigt, à moins de RAYON_TOUCHER, même si un meuble ou la joueuse la
## cache (retour de Damien sur l'iPad) ; le gros bouton apparaît à 2 m d'une cible, sans la voir.
##
## Étape 6 : l'atelier (Atelier), dans « Ma maison » : toucher le miroir, ou « Atelier » à 2 m ou
## moins. Le monde est figé, la joueuse est posée devant le miroir et l'atelier prend la caméra.
##
## Étape 7 : le jeu libre dans « Ma maison ». MaMaison pose ses meubles et ses objets sur une
## grille ; « Décorer » (en haut à droite) ouvre Meubler (vue de haut, monde figé). Le temps de
## jeu du jour (autoload TempsJeu) ne tourne que dans Ma maison, monde libre ou en décorant
## (_jeu_libre()) ; le temps restant est discret, en haut à gauche. Quand il est fini, un message
## doux (PanneauTemps) ramène sur la place ; devant Ma maison, sans temps, le même panneau propose
## d'aller réviser (une séance terminée donne 5 minutes de plus) ou d'aller seulement à l'atelier.
## Temps par séance (Damien, 2 déc. 2026) : la fin d'une pièce en Apprendre ou en Interrogation
## (ici) appelle TempsJeu.gagner_seance() ; l'écran de fin
## affiche « +5 min » avec un son doux.
##
## Retour iPad : dans Ma maison, près d'un objet posé (ou du lit, de la lampe), le gros bouton
## propose de s'en servir (ActionsMaison : « Manger », « S'asseoir », « S'allonger », « Allumer »,
## « Toucher », puis « Se lever ») ; toucher l'objet fait pareil.
## Demandes de l'enfant (2 déc. 2026) : la même chose dehors, sur les bancs et les transats du
## village (actions_village), et « Prendre un bonbon » devant une bonbonnière (Ma maison et
## quelques maisons de révision : actions_maison, seulement la bonbonnière).
## Deuxième pièce de Ma maison (demande de l'enfant) : on passe de la grande pièce à la chambre en
## marchant, par un passage sans porte ; à chaque image, seule la face du mur commun de la pièce où
## elle est reste montrée (Interieur.montrer_murs()) ; « Décorer » s'ouvre sur cette pièce.
##
## Compagnons (lot 4 de la feuille de route 2) : jusqu'à 3 compagnons fantaisie la suivent partout
## (SuiteCompagnons, dehors, dans les maisons et dans Ma maison) ; ils reviennent près d'elle à
## chaque changement de lieu, se cachent pendant l'atelier et la décoration (vue de haut), et se
## réjouissent d'une bonne réponse.

##
## La nuit (lot 7 de la feuille de route 2, demande de l'enfant : « nuit avec monstres ») : dehors, le
## bouton « Nuit » (« Jour » la nuit), en haut à droite, fait venir la nuit ou le matin (Village.cycle,
## CycleJour). Les maisons ne changent pas. La nuit, près d'un petit monstre gentil, le gros bouton
## propose « Dire bonjour », puis « Jouer à cache-cache », puis « Trouvé ! » (MonstresNuit) ; les
## compagnons brillent doucement dehors.
##
## Les magasins (lot 8 de la feuille de route 2, demande de l'enfant : « magasins ») : les maisons 7
## (Boutique d'habits) et 8 (Magasin de meubles) ; on y entre comme dans une maison, et Boutique (scripts/jeu/boutique.gd) y ajoute
## ce qu'on choisit. Le gros bouton propose « Essayer », « Garder » ou « Prendre » près d'un article ;
## « Remettre ma tenue » (au-dessus) pendant un essai. Tout est gratuit : aucune étoile n'est dépensée.
##
## L'aire de jeux (lot 9 de la feuille de route 2, demande de l'enfant : « enfants (balançoire, toboggan) ») :
## près d'un jeu, le gros bouton propose « Se balancer », « Glisser » ou « Faire du tape-cul » (AireDeJeux),
## puis « Descendre » (ou le joystick) ; près d'un enfant (EnfantsVillage), « Jouer à chat » ou « Jouer à
## cache-cache », puis « Touché ! » ou « Trouvé ! ».
##
## La piscine (lot 10 de la feuille de route 2, demande de l'enfant : « piscine ») : par le portail du nord
## du village (le jour seulement), un lieu à part (Piscine, numéro 9) chargé comme une maison, en plein air
## (caméra du dehors). Le gros bouton propose « Plonger » au pied du plongeoir, « S'asseoir au bord »,
## « Sortir de l'eau », « S'allonger » sur un transat, et près des enfants « Jouer au ballon » puis
## « Renvoyer le ballon » (EnfantsPiscine). « Mettre mon maillot » (au-dessus du gros bouton) l'habille
## pour la baignade sans rien garder : sa tenue revient en sortant (ou avec « Remettre ma tenue »).
##
## La montagne (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu de camp ») : par le
## portail de l'ouest du village (toujours ouvert), un lieu à part (Montagne, numéro 10) chargé comme la
## piscine, sur un terrain en pente (la joueuse et ses compagnons suivent le sol). Près du feu, le gros
## bouton propose « Allumer le feu » puis « Faire griller une guimauve » ; assise sur la bûche, le bouton
## au-dessus du gros bouton en propose une autre ; « S'asseoir » sur la bûche ou le banc du belvédère,
## « Dormir près du feu » dans le sac de couchage (la nuit vient, puis le matin) ; les animaux de la
## montagne se caressent comme ceux du village. Le bouton « Nuit » y règle la nuit de la montagne.
##
## Le sac à dos et la valise (lot « Sac à dos, valise, cuisine et salle de bain », demande de l'enfant) :
## elle les prend dans Ma maison (le coin des bagages, gros bouton « Prendre le sac à dos ») ou au Magasin
## de meubles ; le sac est sur son dos, la valise roule derrière elle (SuiteBagages). Près d'un petit
## objet de Ma maison, ou d'un objet sorti dans le village, le bouton au-dessus du gros bouton propose
## « Mettre dans le sac » (ou « … la valise » quand le sac est plein). « Mon sac » (en haut à gauche, quand
## elle porte un bagage) ouvre PanneauSac : toucher un objet, puis « Sortir » (dans Ma maison, posé devant
## elle ; dans le village, par terre devant elle, et il y reste ; ailleurs, on ne sort rien) ; « Laisser à
## la maison » range un bagage dans son coin (seulement dans Ma maison). Règles : Bagages.
##
## L'école et l'enquête (lot 12 de la feuille de route 2, demande de l'enfant : « école avec une prof et une
## enquête ») : l'école (maison 11, au sud-ouest) est une classe (Ecole) avec sa maîtresse et trois élèves.
## « Parler à la maîtresse » : elle explique, une phrase à la fois, puis on choisit une liste (CarteEnquete) ;
## l'enquête (Enquete) allume un indice à la fois (le panier, trois lieux du village, Noisette) ; un guide
## en haut de l'écran (PanneauEnquete) montre les indices trouvés et une flèche vers le prochain. « Regarder
## l'indice » ouvre la carte d'Interrogation (CarteRappel, avec « Indice 2 sur 4 » en haut) ; la réponse passe
## par _verdict_rappel() vers l'enquête, puis l'indice se montre. « Réveiller Noisette » : une petite scène
## (le monde figé, Noisette saute de joie), puis l'école, les remerciements et la fin (étoiles, +5 min,
## badge de détective la première fois).

signal lieu_change(numero: int)

const DUREE_FONDU := 0.4
## Distance (m) à la porte en dessous de laquelle le bouton apparaît.
const DISTANCE_PORTE := 1.8
## Distance (m) au-delà de laquelle toucher une porte ne fait rien.
const PORTEE_TOUCHER := 8.0
## Dehors (bancs, transats) : distance (m) au-delà de laquelle les toucher ne fait rien.
const PORTEE_TOUCHER_DEHORS := 3.0
## Caméra dehors et dedans (dedans : plus proche, et sans collision grâce aux murs « maison de poupée »).
## Le zoom (pincement à deux doigts) a ses bornes et sa valeur mémorisée (Sauvegarde) dehors et dedans.
## Lot 11 : Joueuse.limite_terrain au village (la montagne l'élargit).
const LIMITE_VILLAGE := 29.5
const CAMERA_DEHORS := {"distance": 3.8, "masque": 1, "min": 2.5, "max": 7.0, "reglage": "camera_dehors"}
const CAMERA_DEDANS := {"distance": 3.4, "masque": 0, "min": 2.0, "max": 4.5, "reglage": "camera_dedans"}
## Rayon (unités d'interface, base 1180 × 820) autour du doigt où une cible est prise.
const RAYON_TOUCHER := 90.0
## Distance (m) au miroir en dessous de laquelle « Atelier » apparaît (étape 6).
const DISTANCE_MIROIR := 2.0
## « Ma maison » : la maison du jeu libre (étape 7).
const MAISON_LIBRE := 6
## Près d'un objet sorti dehors : « Remettre dans le sac » (ou « … dans la valise » quand le sac est plein).
const REMETTRE := {"sac_a_dos": "Remettre dans le sac", "valise": "Remettre dans la valise"}
## La consigne sous le compteur, dans une maison de révision (textes de piece(), js/revision.js).
const CONSIGNE_APPRENDRE := "Choisis un objet et tape dessus pour voir ce qui y est rangé."
const CONSIGNE_TOUT_VU := "Tu as tout vu. Tu peux encore retourner voir les objets."
const CONSIGNE_INTERROGATION := "Choisis un objet : te souviens-tu de ce qui y est rangé ?"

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
## Étape 4 : le choix devant la porte, la visite « Apprendre » en cours (ou null), la carte, le
## compteur (« Vus 3/12 », « Fait 3/12 ») et la consigne d'une phrase dessous.
var choix_porte: ChoixPorte
var decouvrir: Decouvrir
var carte: CarteDecouverte
var compteur_vus: Label
var consigne: Label
## Étape 5 : la session « Interrogation » en cours (ou null), sa carte ; l'écran des QCM et du relier.
var rappel: SeRappeler
var carte_rappel: CarteRappel
var ecran_exercice: EcranExercice
## Étape 6 : l'atelier (devant le miroir de « Ma maison »).
var atelier: Atelier
## Étape 7 : Ma maison meublée (dans la maison 6, sinon null), la décoration, le temps de jeu.
var ma_maison: MaMaison
## Retour iPad : manger, s'asseoir, s'allonger, allumer une lampe… dans Ma maison (ActionsMaison) ;
## dans une maison de révision, seulement la bonbonnière (null s'il n'y en a pas).
var actions_maison: ActionsMaison
## Dehors : s'asseoir sur un banc, s'allonger sur un transat (enfant du village).
var actions_village: ActionsMaison
var meubler: Meubler
var panneau_temps: PanneauTemps
## Lot 4 : les compagnons qui la suivent.
var compagnons: SuiteCompagnons
var bouton_decorer: Button
var bouton_temps: Button
## Lot 7 : « Nuit » / « Jour », dehors.
var bouton_nuit: Button
## Lot 8 : le magasin où elle est (null ailleurs), et « Remettre ma tenue » pendant un essai.
var magasin: Boutique
var bouton_remettre: Button
## Lot 10 : la piscine où elle est (null ailleurs), « Mettre mon maillot » / « Remettre ma tenue », et vrai
## pendant qu'elle porte le maillot prêté (sa tenue gardée revient en sortant).
var piscine: Piscine
## Lot 11 : la montagne où elle est (null ailleurs), et « Faire griller une guimauve » au-dessus du gros
## bouton (assise sur une bûche du camp).
var montagne: Montagne
var bouton_feu: Button
var bouton_maillot: Button
var en_maillot := false
## Lot « Sac à dos… » : les bagages portés (SuiteBagages), les objets sortis dans le village
## (ObjetsDehors), « Mettre dans le sac » (au-dessus du gros bouton), « Mon sac » et son panneau.
var bagages: SuiteBagages
var objets_dehors: ObjetsDehors
## Demande du parent (3 déc. 2026) : les objets sortis à la piscine ou à la montagne (le lieu où elle est ;
## null ailleurs).
var objets_lieu: ObjetsDehors
var bouton_mettre: Button
var bouton_sac: Button
var panneau_sac: PanneauSac
## Ce que « Mettre dans le sac » mettrait : { lieu « maison » ou « dehors », indice ou position… } ou {}.
var _a_mettre := {}
## Lot 12 : l'école (dans la classe), l'enquête (toujours là, une seule à la fois), son panneau et son guide.
var ecole: Ecole
var enquete: Enquete
var carte_enquete: CarteEnquete
var panneau_enquete: PanneauEnquete
## Vrai quand on est entré dans Ma maison seulement pour l'atelier (temps de jeu fini) : en
## fermant l'atelier, on ressort.
var _atelier_seul := false
## Le mode de la visite : "", « decouvrir », « rappel ».
var mode_maison := ""
## L'élément de la carte de rappel ouverte (indice dans la liste), ou -1.
var _element_rappel := -1
## Type d'exercice choisi par liste : les identifiants notés à la fin du QCM ou du relier ouvert.
var _exercice_comptees: Array = []
## Les éléments de « M'interroger sur ceux-là » (identifiants), vide pour une session complète.
var _ids_rappel: Array = []
## Captures et mesure du budget : toutes les places de tableaux reçoivent une image.
var tableaux_demo := false

## Ce que le gros bouton propose : {} (rien), { type: "porte", valeur: numéro de maison ou -1 pour
## sortir }, { type: "cachette", valeur: indice dans `decouvrir.cachettes` }.
var _cible := {}
## Le tableau proche (indice dans `decouvrir.tableaux`), ou -1.
var _tableau := -1
var _fondu: ColorRect
## Retours iPad (cache-cache) : le voile « les yeux fermés » pendant qu'elle compte, et son nombre.
var voile_compte: ColorRect
var _nombre_compte: Label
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
	compagnons = SuiteCompagnons.new()
	compagnons.name = "Compagnons"
	add_child(compagnons)
	compagnons.suivre(joueuse, camera.camera)
	bagages = SuiteBagages.new()
	bagages.name = "Bagages"
	add_child(bagages)
	bagages.suivre(joueuse)
	objets_dehors = ObjetsDehors.creer(Bagages.LIEU_VILLAGE, village.hauteur_sol)
	village.add_child(objets_dehors)
	enquete = Enquete.new()
	add_child(enquete)
	enquete.etape_changee.connect(_enquete_changee)
	_creer_interface()
	actions_village = ActionsMaison.creer_village(village, joueuse)
	village.add_child(actions_village)
	# Les objets sortis dans le village : « Manger », « Jouer de la musique », « Prendre un bonbon »…
	# (demandes du parent, 3 déc. 2026).
	objets_dehors.change.connect(func() -> void: actions_village.definir_dehors(objets_dehors.elements_actions()))
	actions_village.definir_dehors(objets_dehors.elements_actions())
	if village.animaux:
		village.animaux.joueuse = joueuse
		village.animaux.camera = camera.camera
	if village.monstres:
		village.monstres.joueuse = joueuse
		village.monstres.camera = camera.camera
	if village.aire:
		village.aire.joueuse = joueuse
	if village.enfants:
		village.enfants.joueuse = joueuse
		village.enfants.camera = camera.camera
		village.enfants.compte_joueuse.connect(montrer_compte)
	if village.decor_nuit:
		village.decor_nuit.camera = camera.camera
	if village.cycle:
		village.cycle.nuit_changee.connect(func(_n: bool) -> void: _afficher_bouton_nuit())
		_afficher_bouton_nuit()
	# 30 images/s quand le monde est figé et qu'on ne touche plus l'écran (PLAN §7).
	var economie := EconomieImages.new()
	economie.name = "EconomieImages"
	add_child(economie)
	TempsJeu.condition = _jeu_libre
	TempsJeu.temps_fini.connect(_fin_du_temps)
	TempsJeu.temps_change.connect(func(_r: float) -> void: _afficher_temps())


func _exit_tree() -> void:
	if TempsJeu.condition == Callable(self, "_jeu_libre"):
		TempsJeu.sauver()
		TempsJeu.condition = Callable()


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
	if numero == Piscine.NUMERO:
		# Lot 10 : la piscine n'ouvre que le jour (la nuit, le portail est fermé).
		if village.piscine_ouverte():
			entrer(numero)
		return
	if numero == Montagne.NUMERO:
		# Lot 11 : la montagne est toujours ouverte.
		entrer(numero)
		return
	var l = Listes.liste_de_maison(numero) if numero >= Reglages.MAISON_MIN and numero <= Reglages.MAISON_MAX else null
	if numero == MAISON_LIBRE and not TempsJeu.peut_jouer():
		figer(true)
		panneau_temps.ouvrir("ferme")
		return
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
## (se rappeler ; `ids` : seulement ces éléments).
## Ma maison : « atelier » ouvre tout de suite l'atelier (temps de jeu fini), et on ressort en le fermant.
func entrer(numero: int, mode := "", ids: Array = []) -> void:
	if en_transition or maison_actuelle != 0:
		return
	var nouvel_interieur: Interieur
	if numero == Piscine.NUMERO:
		nouvel_interieur = Piscine.creer_piscine()
	elif numero == Montagne.NUMERO:
		nouvel_interieur = Montagne.creer_montagne()
	else:
		nouvel_interieur = Interieur.creer(numero)
	if nouvel_interieur == null:
		return
	en_transition = true
	# Lot 9 : elle descend de la balançoire (ou du tape-cul), le jeu avec un enfant s'arrête.
	if village.aire:
		village.aire.arreter()
	if village.enfants:
		village.enfants.arreter_jeu()
	Sons.jouer("entrer")
	await _fondre(1.0)
	remove_child(village)
	Compagnon.regler_lueur(0.0)  # dans les maisons, ni jour ni nuit : les compagnons ne brillent pas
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
	if interieur is Piscine:
		# Lot 10 : la piscine, ses gestes, ses enfants ; on s'allonge sur ses transats.
		piscine = interieur as Piscine
		piscine.joueuse = joueuse
		piscine.enfants.camera = camera.camera
		actions_maison = ActionsMaison.creer_lieu(piscine.sieges, Piscine.TERRAIN.grow(-1.0), joueuse)
		interieur.add_child(actions_maison)
		_creer_objets_lieu(Bagages.LIEU_PISCINE, piscine.hauteur_sol)
	elif interieur is Montagne:
		# Lot 11 : la montagne, son feu, sa nuit (réglée comme au village), ses bûches, son banc et son sac
		# de couchage ; la joueuse et les compagnons suivent la pente.
		montagne = interieur as Montagne
		montagne.joueuse = joueuse
		montagne.regler_camera(camera.camera)
		actions_maison = ActionsMaison.creer_lieu(montagne.sieges, Montagne.MARCHE.grow(-0.6), joueuse, montagne.hauteur_sol)
		interieur.add_child(actions_maison)
		montagne.actions = actions_maison
		_creer_objets_lieu(Bagages.LIEU_MONTAGNE, montagne.hauteur_sol)
		montagne.cycle.regler(village.cycle.est_nuit() if village.cycle else false, true)
		montagne.cycle.nuit_changee.connect(func(_n: bool) -> void: _afficher_bouton_nuit())
		joueuse.limite_terrain = Montagne.LIMITE
		joueuse.point_secours = montagne.to_global(montagne.point_entree)
		compagnons.sol = montagne.sol_monde
	elif numero == MAISON_LIBRE:
		ma_maison = MaMaison.creer(interieur)
		interieur.add_child(ma_maison)
		compagnons.ma_maison = ma_maison
		actions_maison = ActionsMaison.creer(ma_maison, joueuse)
		interieur.add_child(actions_maison)
		bagages.entrer_maison(ma_maison)
	else:
		actions_maison = ActionsMaison.creer_maison(interieur, joueuse)
		if actions_maison:
			interieur.add_child(actions_maison)
	magasin = Boutique.creer(interieur) if piscine == null and montagne == null else null
	if magasin:
		magasin.joueuse = joueuse
		magasin.modele = joueuse.get_node_or_null("Modele") as ModelePersonnage
		interieur.add_child(magasin)
		if magasin.miroir:
			magasin.miroir.joueuse = joueuse
		if magasin.vendeuse:
			magasin.vendeuse.joueuse = joueuse
		magasin.essai_change.connect(func(_id: String) -> void: _mettre_a_jour_boutons(true))
		# Les mannequins s'habillent pendant que l'écran est noir (la première fois : deux images).
		await magasin.preparer()
	# Lot 12 : la classe de l'école (la maîtresse, les élèves, le panier de Noisette).
	ecole = Ecole.creer(interieur) if piscine == null and montagne == null else null
	if ecole:
		interieur.add_child(ecole)
		ecole.maitresse.joueuse = joueuse
		_preparer_ecole()
	_atelier_seul = mode == "atelier" and numero == MAISON_LIBRE
	_placer(interieur.to_global(interieur.point_entree), interieur.regard_entree)
	_regler_camera(CAMERA_DEHORS if piscine or montagne else CAMERA_DEDANS)
	sons_pas.surface = "herbe" if montagne else "bois"
	_poser_repere_enquete()
	_mettre_a_jour_boutons(true)
	lieu_change.emit(numero)
	await _fondre(0.0)
	en_transition = false
	if _atelier_seul:
		ouvrir_atelier()
	if ecole and enquete.etat == "retrouvee":
		_fin_enquete()


## Ressort de la maison : retour devant sa porte, caméra derrière la joueuse ; `vers_place` : sur
## la place du village (fin du temps de jeu).
func sortir(vers_place := false) -> void:
	if en_transition or maison_actuelle == 0:
		return
	en_transition = true
	if meubler.est_ouvert():
		meubler.fermer()
	if magasin:
		magasin.quitter()
	if piscine:
		piscine.arreter()
		piscine.enfants.arreter_jeu()
	if montagne:
		if actions_maison:
			actions_maison.arreter()
		montagne.arreter()
	Sons.jouer("sortir")
	await _fondre(1.0)
	var numero := maison_actuelle
	# Lot 11 : le village prend la nuit (ou le jour) de la montagne ; la joueuse et les compagnons
	# retrouvent le sol plat du village.
	var nuit_montagne := montagne.cycle.est_nuit() if montagne else false
	if montagne:
		joueuse.limite_terrain = LIMITE_VILLAGE
		joueuse.point_secours = Vector3(0.0, 0.5, 0.0)
		compagnons.sol = Callable()
	# Lot 10 : le maillot prêté est rendu, sa tenue revient.
	if en_maillot:
		remettre_maillot()
	piscine = null
	montagne = null
	objets_lieu = null
	remove_child(interieur)
	interieur.queue_free()
	interieur = null
	decouvrir = null
	rappel = null
	ma_maison = null
	compagnons.ma_maison = null
	bagages.entrer_maison(null)
	actions_maison = null
	magasin = null
	ecole = null
	_atelier_seul = false
	mode_maison = ""
	compteur_vus.visible = false
	consigne.visible = false
	add_child(village)
	move_child(village, 0)
	maison_actuelle = 0
	if numero == Montagne.NUMERO and village.cycle:
		village.cycle.regler(nuit_montagne, true)
	if village.cycle:
		Compagnon.regler_lueur(village.cycle.lueur_compagnons())
	var maison := village.maison(numero)
	if maison:
		var dehors := maison.direction_facade()
		_placer(maison.point_devant() + Vector3(0, 0.05, 0), atan2(dehors.x, dehors.z))
	elif numero == Piscine.NUMERO:
		_placer(village.point_devant_portail(), 0.0)
	elif numero == Montagne.NUMERO:
		_placer(village.point_devant_portail_montagne(), PI * 0.5)
	if vers_place:
		_placer(village.depart, deg_to_rad(village.regard_depart))
	_regler_camera(CAMERA_DEHORS)
	sons_pas.surface = "herbe"
	_poser_repere_enquete()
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
	if compagnons:
		compagnons.replacer()
	if bagages:
		bagages.replacer()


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
	# Elle bouge pendant qu'elle compte (cache-cache) : elle ouvre les yeux.
	if voile_compte and voile_compte.visible and Vector2(joueuse.velocity.x, joueuse.velocity.z).length() > 0.4:
		montrer_compte(0)
	if en_transition:
		return
	if interieur:
		interieur.montrer_murs(interieur.to_local(joueuse.global_position))
	_mettre_a_jour_boutons(false)
	# « Mon sac » et « Mettre dans le sac » suivent aussi ce qui bouge sans changer la cible (un objet
	# sorti dehors, un bagage pris).
	_afficher_boutons_sac()
	_guider_enquete()


## La pièce de la maison où elle est (0 : la première ; 0 aussi dehors ou sur un seuil).
func piece_actuelle() -> int:
	if interieur == null:
		return 0
	return maxi(0, interieur.piece_de(interieur.to_local(joueuse.global_position)))


## Numéro de la porte la plus proche à moins de DISTANCE_PORTE : maison dehors, -1 pour la sortie, 0 si aucune.
func porte_proche() -> int:
	var p := joueuse.global_position
	if maison_actuelle != 0:
		return -1 if _distance_sol(p, interieur.point_porte) < DISTANCE_PORTE else 0
	for maison in village.maisons:
		if _distance_sol(p, maison.point_porte()) < DISTANCE_PORTE:
			return maison.numero
	# Lot 10 : le portail de la piscine (le jour seulement).
	if village.piscine_ouverte() and _distance_sol(p, village.point_portail()) < DISTANCE_PORTE:
		return Piscine.NUMERO
	# Lot 11 : le portail de la montagne (toujours ouvert).
	if village.montagne_ouverte() and _distance_sol(p, village.point_portail_montagne()) < DISTANCE_PORTE:
		return Montagne.NUMERO
	return 0


## Le point de la porte `numero` (-1 : la sortie du lieu où elle est ; Piscine.NUMERO : le portail).
func _point_porte(numero: int) -> Vector3:
	if numero == -1:
		return interieur.point_porte
	if numero == Piscine.NUMERO:
		return village.point_portail()
	if numero == Montagne.NUMERO:
		return village.point_portail_montagne()
	return village.maison(numero).point_porte()


func _distance_sol(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


## Ce qu'il y a de plus proche à faire : la porte, ou (en Apprendre et en Interrogation) un objet.
func cible_proche() -> Dictionary:
	var proche := porte_proche()
	var cible := {}
	var distance := INF
	if proche != 0:
		var p := _point_porte(proche)
		cible = {"type": "porte", "valeur": proche}
		distance = _distance_sol(joueuse.global_position, p)
	var c := {}
	if decouvrir:
		c = decouvrir.cible_proche(joueuse.global_position, Decouvrir.PORTEE, joueuse.global_basis.z)
	elif rappel:
		c = rappel.cible_proche(joueuse.global_position, SeRappeler.PORTEE, joueuse.global_basis.z)
	if not c.is_empty() and c["distance"] < distance:
		cible = {"type": c["type"], "valeur": c["indice"]}
		distance = c["distance"]
	# Lot 8 : dans un magasin, l'article le plus proche (« Essayer », « Garder », « Prendre »).
	if magasin:
		var g := magasin.cible_proche(joueuse.global_position, joueuse.global_basis.z)
		if not g.is_empty() and g["distance"] < distance:
			cible = {"type": "magasin", "valeur": g["indice"], "texte": g["texte"]}
			distance = g["distance"]
	# Lot 10 : pendant un plongeon ou une sortie de l'eau, rien ; assise au bord, seulement « Se lever ».
	if piscine and piscine.en_cours():
		var geste := piscine.cible_proche(joueuse.global_position)
		return {} if geste.is_empty() else {"type": "piscine", "valeur": geste["indice"], "texte": geste["texte"]}
	# Lot 11 : pendant qu'elle allume le feu, rien (la guimauve et le sommeil : « Se lever », plus bas).
	if montagne and montagne.geste == "allumer":
		return {}
	# Lot 9 : sur une balançoire ou le tape-cul, seulement « Descendre » (rien pendant la glissade).
	if maison_actuelle == 0 and village.aire and village.aire.en_cours():
		var en_jeu := village.aire.cible_proche(joueuse.global_position)
		return {} if en_jeu.is_empty() else {"type": "aire", "valeur": -1, "texte": en_jeu["texte"]}
	var actions := actions_en_cours()
	if actions:
		var u := actions.cible_proche(joueuse.global_position)
		if not u.is_empty() and (u["indice"] < 0 or u["distance"] < distance):
			cible = {"type": "utiliser", "valeur": u["indice"], "texte": u["texte"]}
			distance = u["distance"]
			if u["indice"] < 0:
				return cible  # assise ou allongée : seulement « Se lever »
	# Lot 10 : à la piscine, « Plonger », « S'asseoir au bord », « Sortir de l'eau » ; près des enfants
	# « Jouer au ballon » ; « Renvoyer le ballon » passe avant tout le reste.
	if piscine:
		var g := piscine.cible_proche(joueuse.global_position)
		if not g.is_empty() and g["distance"] < distance:
			cible = {"type": "piscine", "valeur": g["indice"], "texte": g["texte"]}
			distance = g["distance"]
		var b := piscine.enfants.cible_proche(joueuse.global_position)
		if not b.is_empty() and (b["distance"] < distance or b["indice"] == EnfantsPiscine.RENVOYER):
			cible = {"type": "ballon", "valeur": b["indice"], "texte": b["texte"]}
			distance = -1.0 if b["indice"] == EnfantsPiscine.RENVOYER else b["distance"]
	# Lot 11 : près du feu, « Allumer le feu », puis « Faire griller une guimauve ».
	if montagne:
		var g := montagne.cible_proche(joueuse.global_position)
		if not g.is_empty() and g["distance"] < distance:
			cible = {"type": "montagne", "valeur": g["indice"], "texte": g["texte"]}
			distance = g["distance"]
	# Lot 6 : dehors (et dans la montagne, lot 11), un animal tout près (« Caresser le chat », « Nourrir
	# les canards »).
	if _animaux() and not (actions and actions.en_cours()):
		var a := _animaux().cible_proche(joueuse.global_position)
		if not a.is_empty() and a["distance"] < distance:
			cible = {"type": "animal", "valeur": a["indice"], "texte": a["texte"]}
			distance = a["distance"]
	# Lot 9 : l'aire de jeux (« Se balancer », « Glisser », « Faire du tape-cul ») et les enfants (« Jouer à
	# chat », « Jouer à cache-cache », « Touché ! », « Trouvé ! »).
	if maison_actuelle == 0 and village.aire and not (actions and actions.en_cours()):
		var g := village.aire.cible_proche(joueuse.global_position)
		if not g.is_empty() and g["distance"] < distance:
			cible = {"type": "aire", "valeur": g["indice"], "texte": g["texte"]}
			distance = g["distance"]
	if maison_actuelle == 0 and village.enfants and not (actions and actions.en_cours()):
		var e := village.enfants.cible_proche(joueuse.global_position)
		# Un jeu en cours (« Touché ! », « Trouvé ! ») passe avant tout le reste.
		if not e.is_empty() and (e["distance"] < distance or village.enfants.jeu != ""):
			cible = {"type": "enfant", "valeur": e["indice"], "texte": e["texte"]}
			distance = e["distance"] if village.enfants.jeu == "" else -1.0
	# Lot 7 : la nuit, un petit monstre tout près (« Dire bonjour », « Jouer à cache-cache », « Trouvé ! »).
	if maison_actuelle == 0 and village.monstres and not (actions and actions.en_cours()):
		var m := village.monstres.cible_proche(joueuse.global_position)
		if not m.is_empty() and m["distance"] < distance:
			cible = {"type": "monstre", "valeur": m["indice"], "texte": m["texte"]}
			distance = m["distance"]
	# Lot « Sac à dos… » : le coin des bagages de Ma maison (« Prendre le sac à dos », « Prendre la valise »).
	if ma_maison and bagages and not (actions and actions.en_cours()):
		# Il passe avant la plante et le miroir d'à côté (le coin est entre eux).
		var g := bagages.cible_proche(joueuse.global_position)
		if not g.is_empty() and float(g["distance"]) - SuiteBagages.PRIORITE_COIN < distance:
			cible = {"type": "bagage", "valeur": g["id"], "texte": g["texte"]}
			distance = float(g["distance"]) - SuiteBagages.PRIORITE_COIN
	if interieur and interieur.miroir != Vector3.INF:
		var d := _distance_sol(joueuse.global_position, interieur.global_transform * interieur.miroir)
		if d < DISTANCE_MIROIR and d < distance:
			cible = {"type": "atelier", "valeur": 0}
	# Lot 12 : la maîtresse (« Parler à la maîtresse ») et l'indice de l'enquête (« Regarder l'indice »,
	# « Réveiller Noisette »), qui passe un peu avant le reste.
	if ecole and not (actions and actions.en_cours()):
		var m := ecole.cible_proche(joueuse.global_position)
		if not m.is_empty() and m["distance"] < distance:
			cible = {"type": "ecole", "valeur": 0, "texte": m["texte"]}
			distance = m["distance"]
	var indice := enquete.point_repere() if enquete else Vector3.INF
	if indice != Vector3.INF and not (actions and actions.en_cours()):
		var d := _distance_sol(joueuse.global_position, indice)
		if d < enquete.portee() and d - 0.5 < distance:
			cible = {"type": "enquete", "valeur": enquete.etape, "texte": enquete.texte_bouton()}
			distance = d - 0.5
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
			bouton_action.text = "M'interroger"
			bouton_action.icon = StyleJeu.icone_png("search")
		"atelier":
			bouton_action.text = "Atelier"
			bouton_action.icon = StyleJeu.icone_png("star")
		"utiliser", "animal", "monstre", "magasin", "aire", "enfant", "piscine", "ballon", "montagne", "bagage", "ecole":
			bouton_action.text = cible["texte"]
			bouton_action.icon = null
		"enquete":
			bouton_action.text = cible["texte"]
			bouton_action.icon = StyleJeu.icone_png("search")
	bouton_sortir.visible = maison_actuelle != 0 and not get_tree().paused
	bouton_decorer.visible = ma_maison != null and not get_tree().paused
	bouton_temps.visible = ma_maison != null and not get_tree().paused
	bouton_remettre.visible = magasin != null and magasin.essai != "" and not get_tree().paused
	bouton_maillot.visible = piscine != null and not piscine.en_cours() and not get_tree().paused \
			and (en_maillot or GardeRobe.tenue_portee()["haut"] != "maillot")
	bouton_maillot.text = "Remettre ma tenue" if en_maillot else "Mettre mon maillot"
	var texte_feu := montagne.bouton_secondaire() if montagne else ""
	bouton_feu.visible = texte_feu != "" and not get_tree().paused
	if texte_feu != "":
		bouton_feu.text = texte_feu
	_afficher_boutons_sac()
	_afficher_temps()
	_afficher_bouton_nuit()


func _action() -> void:
	match _cible.get("type", ""):
		"porte":
			if _cible["valeur"] == -1:
				sortir()
			else:
				demander_entree(_cible["valeur"])
		"cachette", "rappel":
			regarder_cachette(_cible["valeur"])
		"atelier":
			ouvrir_atelier()
		"utiliser":
			if actions_en_cours():
				actions_en_cours().utiliser(_cible["valeur"])
		"animal":
			caresser(_cible["valeur"])
		"monstre":
			parler_monstre(_cible["valeur"])
		"magasin":
			agir_magasin(_cible["valeur"])
		"aire":
			utiliser_aire(_cible["valeur"])
		"enfant":
			jouer_enfant(_cible["valeur"])
		"piscine":
			agir_piscine(_cible["valeur"])
		"ballon":
			jouer_ballon(_cible["valeur"])
		"montagne":
			agir_montagne(_cible["valeur"])
		"bagage":
			prendre_bagage(_cible["valeur"])
		"ecole":
			parler_maitresse()
		"enquete":
			regarder_indice()


## Lot 10 : « Plonger », « S'asseoir au bord », « Se lever » ou « Sortir de l'eau » à la piscine.
func agir_piscine(k: int) -> bool:
	if piscine == null or en_transition:
		return false
	var fait := piscine.agir(k)
	_mettre_a_jour_boutons(true)
	return fait


## Lot 11 : « Allumer le feu » ou « Faire griller une guimauve » dans la montagne.
func agir_montagne(k: int) -> bool:
	if montagne == null or en_transition:
		return false
	var fait := montagne.agir(k)
	_mettre_a_jour_boutons(true)
	return fait


## Lot 11 : « Faire griller une guimauve » (le bouton au-dessus du gros bouton, assise sur une bûche) ;
## sous la tente, « Sortir de la tente ».
func griller_guimauve() -> void:
	if montagne:
		agir_montagne(montagne.indice_secondaire() if montagne.indice_secondaire() >= 0 else Montagne.GUIMAUVE)


## Lot 10 : « Jouer au ballon » ou « Renvoyer le ballon » avec les enfants de la piscine ; elle se tourne
## vers eux.
func jouer_ballon(k: int) -> bool:
	if piscine == null or en_transition or not piscine.enfants.agir(k):
		return false
	var centre := piscine.to_global(Vector3(piscine.enfants.centre_jeu().x, 0.0, piscine.enfants.centre_jeu().y))
	var vers := centre - joueuse.global_position
	if k == EnfantsPiscine.JOUER and Vector2(vers.x, vers.z).length() > 0.05 and not joueuse.occupee:
		var angle := atan2(vers.x, vers.z)
		var t := create_tween()
		t.tween_method(func(u: float) -> void: joueuse.rotation.y = lerp_angle(joueuse.rotation.y, angle, u), 0.0, 1.0, 0.25)
	_mettre_a_jour_boutons(true)
	return true


## Lot 10 : « Mettre mon maillot » (sa tenue avec le maillot de bain, sans rien garder) ou « Remettre ma
## tenue ».
func mettre_maillot() -> void:
	if piscine == null or en_transition:
		return
	if en_maillot:
		remettre_maillot()
	else:
		var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
		if modele:
			modele.essayer_tenue(GardeRobe.avec_tenue_complete(GardeRobe.tenue_portee(), "maillot"))
		en_maillot = true
		Sons.jouer("bouton")
	_mettre_a_jour_boutons(true)


## Lot 10 : sa tenue gardée revient (le maillot prêté est rendu).
func remettre_maillot() -> void:
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
	if modele:
		modele.remettre_tenue_gardee()
	en_maillot = false


## Lot 9 : se sert du poste `k` de l'aire de jeux (-1 : descendre).
func utiliser_aire(k: int) -> bool:
	if village.aire == null or maison_actuelle != 0 or en_transition:
		return false
	var fait := village.aire.utiliser(k)
	_mettre_a_jour_boutons(true)
	return fait


## Lot 9 : joue avec l'enfant `k` (son jeu, « Touché ! » ou « Trouvé ! ») ; elle se tourne vers lui.
func jouer_enfant(k: int) -> bool:
	if village.enfants == null or maison_actuelle != 0 or not village.enfants.interagir(k):
		return false
	var e: Enfant = village.enfants.enfants[k]
	var vers := e.global_position - joueuse.global_position
	if Vector2(vers.x, vers.z).length() > 0.05 and joueuse.etat_eau != "nage" and not joueuse.occupee:
		var angle := atan2(vers.x, vers.z)
		var t := create_tween()
		t.tween_method(func(u: float) -> void: joueuse.rotation.y = lerp_angle(joueuse.rotation.y, angle, u), 0.0, 1.0, 0.25)
	_mettre_a_jour_boutons(true)
	return true


## Lot 8 : « Essayer », « Garder » ou « Prendre » l'article `k` du magasin (-1 : « Garder » devant le
## miroir). Après « Essayer », la caméra passe doucement devant elle pour qu'elle voie sa tenue.
func agir_magasin(k: int) -> bool:
	if magasin == null or en_transition:
		return false
	var essai_avant := magasin.essai
	var fait := magasin.agir(k)
	if fait and magasin.essai != "" and magasin.essai != essai_avant:
		var depart := camera.lacet
		var face := joueuse.rotation.y
		var t := create_tween()
		t.tween_method(func(u: float) -> void: camera.lacet = lerp_angle(depart, face, u), 0.0, 1.0, 0.9) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_mettre_a_jour_boutons(true)
	return fait


## Lot 8 : « Remettre ma tenue » : la tenue essayée est enlevée, la tenue gardée revient.
func remettre_tenue() -> void:
	if magasin:
		magasin.remettre()
	_mettre_a_jour_boutons(true)


## Lot 6 : caresse (ou nourrit) l'animal `k` du village ; elle se tourne vers lui et tend la main.
func caresser(k: int) -> bool:
	var tous := _animaux()
	if tous == null or not tous.caresser(k):
		return false
	var a: Animal = tous.animaux[k]
	var vers := a.global_position - joueuse.global_position
	if Vector2(vers.x, vers.z).length() > 0.05 and joueuse.etat_eau != "nage":
		var angle := atan2(vers.x, vers.z)
		var t := create_tween()
		t.tween_method(func(u: float) -> void: joueuse.rotation.y = lerp_angle(joueuse.rotation.y, angle, u), 0.0, 1.0, 0.25)
		var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
		if modele and modele.personnage and joueuse.is_on_floor():
			modele.personnage.jouer_action("interagir")
	return true


## Lot 7 : « Dire bonjour », « Jouer à cache-cache » ou « Trouvé ! » au monstre `k` ; elle se tourne
## vers lui et fait un petit signe de la main.
func parler_monstre(k: int) -> bool:
	if village.monstres == null or not village.monstres.interagir(k):
		return false
	var m: Monstre = village.monstres.monstres[k]
	var vers := m.global_position - joueuse.global_position
	if Vector2(vers.x, vers.z).length() > 0.05 and joueuse.etat_eau != "nage":
		var angle := atan2(vers.x, vers.z)
		var t := create_tween()
		t.tween_method(func(u: float) -> void: joueuse.rotation.y = lerp_angle(joueuse.rotation.y, angle, u), 0.0, 1.0, 0.25)
		var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
		if modele and modele.personnage and joueuse.is_on_floor():
			modele.personnage.jouer_action("interagir")
	_mettre_a_jour_boutons(true)
	return true


## Lot 6 et 11 : les animaux là où elle est (le village, la montagne), ou null.
func _animaux() -> AnimauxVillage:
	if montagne:
		return montagne.animaux
	return village.animaux if maison_actuelle == 0 else null


## Lot 7 et 11 : le cycle du jour là où elle est (le village, la montagne), ou null dans une maison.
func cycle_actuel() -> CycleJour:
	if montagne:
		return montagne.cycle
	return village.cycle if maison_actuelle == 0 and village else null


## Lot 7 : « Nuit » ou « Jour » : la nuit vient (ou le matin), doucement (lot 11 : aussi dans la montagne).
func basculer_nuit() -> void:
	var cycle := cycle_actuel()
	if cycle == null or en_transition or (montagne and montagne.geste == "dormir"):
		return
	cycle.basculer()
	_afficher_bouton_nuit()


func _afficher_bouton_nuit() -> void:
	if bouton_nuit == null or village == null or village.cycle == null:
		return
	var cycle := cycle_actuel()
	var nuit := cycle.est_nuit() if cycle else village.cycle.est_nuit()
	bouton_nuit.text = "Jour" if nuit else "Nuit"
	bouton_nuit.icon = Icones.texture("soleil" if nuit else "lune")
	bouton_nuit.visible = cycle != null and not get_tree().paused and not (montagne and montagne.geste == "dormir")
	# Lot 11 : dans la montagne, « Sortir » est en haut à droite : « Nuit » se met à sa gauche.
	bouton_nuit.offset_right = -24 - (220 + 16 if montagne else 0)
	bouton_nuit.offset_left = bouton_nuit.offset_right - 176


# --- Apprendre : figer le monde, cartes --------------------------------------------------

## Fige (ou relance) le monde : arbre en pause, joystick relâché et masqué, boutons cachés.
## L'interface des cartes, du choix et de l'espace parents tourne toujours.
func figer(oui: bool) -> void:
	if oui and actions_en_cours():
		actions_en_cours().arreter()
	if oui and village and village.aire and maison_actuelle == 0:
		village.aire.arreter()
	if oui and piscine:
		piscine.arreter()
		piscine.enfants.arreter_jeu()
	if oui and montagne:
		montagne.arreter()
	get_tree().paused = oui
	joystick.relacher()
	joystick.visible = not oui
	if oui:
		bouton_action.visible = false
		bouton_sortir.visible = false
		bouton_tableau.visible = false
		bouton_remettre.visible = false
		bouton_maillot.visible = false
		bouton_feu.visible = false
		bouton_decorer.visible = false
		bouton_temps.visible = false
		bouton_mettre.visible = false
		bouton_sac.visible = false
	else:
		_mettre_a_jour_boutons(true)


## Regarde l'objet de la cachette `k` (indice dans decouvrir.cachettes) : fige le monde, ouvre la carte.
## En mode « Interrogation », ouvre la carte d'interrogation de la cachette `k` (rappel.cachettes).
func regarder_cachette(k: int) -> void:
	if rappel:
		rappeler_cachette(k)
		return
	if decouvrir == null or carte.est_ouverte() or en_transition:
		return
	var i := decouvrir.element_a_montrer(k)
	var vu := decouvrir.marquer_vu(i)
	figer(true)
	carte.ouvrir_element(decouvrir.liste, i, decouvrir.cachettes[k]["nom"], vu["premiere_fois"], decouvrir.cachettes[k]["objet"])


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
			carte.ouvrir_bravo(decouvrir.total(), etoiles, Sauvegarde.etoiles(), TempsJeu.gagner_seance())
			return
	figer(false)


func _afficher_compteur(vus: int, total: int) -> void:
	compteur_vus.visible = decouvrir != null or rappel != null
	compteur_vus.text = ("Fait %d/%d" if rappel else "Vus %d/%d") % [vus, total]
	# La consigne de la pièce, comme piece() de l'app web.
	consigne.visible = compteur_vus.visible
	if rappel:
		consigne.text = CONSIGNE_INTERROGATION
	elif decouvrir and total > 0 and vus >= total:
		consigne.text = CONSIGNE_TOUT_VU
	else:
		consigne.text = CONSIGNE_APPRENDRE


# --- Interrogation (étape 5) ---------------------------------------------------------------

func _commencer_rappel() -> void:
	if rappel:
		rappel.queue_free()
	var l = Listes.liste_de_maison(maison_actuelle)
	rappel = SeRappeler.creer(interieur, maison_actuelle, l, _ids_rappel)
	interieur.add_child(rappel)
	rappel.compteur_change.connect(_afficher_compteur)
	_afficher_compteur(rappel.faits_paquet(), rappel.total_paquet())


## Ouvre la carte d'interrogation de la cachette `k` (toucher son objet) : fige le monde.
func rappeler_cachette(k: int) -> void:
	if rappel == null or carte_rappel.est_ouverte() or ecran_exercice.est_ouvert() or en_transition:
		return
	var i := rappel.element_a_montrer(k)
	if i < 0:
		return
	# Listes « QCM », « Relier les réponses », « QCM + relier » : un QCM, ou une manche de relier.
	var jeu := rappel.exercice_pour(i)
	if jeu != "carte":
		var lieu := ObjetsATrouver.texte_lieu(rappel.cachettes[k]["nom"], rappel.cachettes[k]["objet"])
		var ids: Array = [rappel.id_de(i)]
		_exercice_comptees = ids
		if jeu == PartieCartes.PAIRES:
			var m := rappel.manche_relier(i)
			ids = m["ids"]
			_exercice_comptees = m["comptees"]
			if ids.size() > 1:
				lieu = "%s · et %d autre%s" % [lieu, ids.size() - 1, "s" if ids.size() > 2 else ""]
		lieu += " · Fait %d/%d" % [rappel.faits_paquet(), rappel.total_paquet()]
		figer(true)
		if ecran_exercice.ouvrir(rappel.liste, jeu, ids, lieu):
			return
		figer(false)
	_element_rappel = i
	figer(true)
	var motif := rappel.motif(i) if rappel.type_liste() != "revision" else {}
	carte_rappel.ouvrir_rappel(rappel.liste, i, rappel.cachettes[k]["nom"], rappel.niveau_depart, motif, rappel.cachettes[k]["objet"])


## Elle s'est évaluée : la boîte change (sauvegardée tout de suite) ; à la fin du paquet, le
## suivant, ou l'écran de fin.
func _verdict_rappel(points: float) -> void:
	# Lot 12 : une question de l'enquête (même carte, mêmes règles) : l'indice se montre ensuite.
	if enquete and enquete.question_ouverte >= 0:
		_verdict_enquete(points)
		return
	if rappel == null or _element_rappel < 0:
		figer(false)
		return
	# Mots et langue : la dictée (saisie, lettres attendues) part avec le verdict (étape 5b).
	rappel.verdict(_element_rappel, points, carte_rappel.derniere_reponse)
	if points >= 1.0:
		compagnons.rejouir()
	_element_rappel = -1
	_suite_rappel()


## Après un verdict : à la fin du paquet, le suivant, ou l'écran de fin ; sinon le monde repart.
func _suite_rappel() -> void:
	if rappel.paquet_fait() and not rappel.paquet_suivant():
		var r := rappel.terminer()
		r["minutes"] = TempsJeu.gagner_seance()
		carte_rappel.ouvrir_resultats(r, str(rappel.liste.get("nom", "")))
		return
	figer(false)


func _carte_rappel_fermee() -> void:
	_element_rappel = -1
	if enquete:
		enquete.fermer_question()  # « Plus tard » : l'indice attend
	figer(false)


func _rejouer_rappel() -> void:
	if rappel and maison_actuelle != 0:
		_ids_rappel = []
		_commencer_rappel()
	figer(false)


## Fin d'un QCM ou d'une manche de relier (EcranExercice.ouvrir()) : dans l'Interrogation, chaque
## question comptée est notée (1 ou 0 point) ; dans l'enquête, l'indice se montre.
func _exercice_fini(resultats: Dictionary, jeu: String) -> void:
	var comptees := _exercice_comptees
	_exercice_comptees = []
	if enquete and enquete.question_ouverte >= 0:
		_verdict_enquete_exercice(resultats, comptees)
		return
	if rappel == null:
		figer(false)
		return
	rappel.verdict_exercice(jeu, resultats, comptees)
	if comptees.any(func(id: int) -> bool: return resultats.get(id, false)):
		compagnons.rejouir()
	_suite_rappel()


## « Plus tard » pendant un QCM ou un relier : rien n'est noté ; dans l'enquête, l'indice attend.
func _ecran_exercice_ferme() -> void:
	_exercice_comptees = []
	if enquete:
		enquete.fermer_question()
	figer(false)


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
	compagnons.cacher(true)
	atelier.ouvrir(joueuse.get_node("Modele") as ModelePersonnage, self)


func _atelier_ferme() -> void:
	figer(false)
	compagnons.cacher(false)
	if _atelier_seul:
		_atelier_seul = false
		sortir()


# --- Jeu libre : Ma maison meublée, temps de jeu du jour (étape 7) ---------------------------

## Vrai quand le temps de jeu doit tourner : dans Ma maison, monde libre ou en train de décorer.
## Jamais pendant une transition, l'atelier, le panneau du temps ou l'espace parents (ni dans
## une maison de révision : Apprendre, Interrogation).
func _jeu_libre() -> bool:
	if ma_maison == null or maison_actuelle != MAISON_LIBRE or en_transition:
		return false
	if atelier.est_ouvert() or panneau_temps.visible or espace_parents.est_ouvert():
		return false
	return meubler.est_ouvert() or not get_tree().paused


## « Décorer » : la pièce vue de haut, avec sa grille ; le monde est figé.
func ouvrir_decoration() -> void:
	if ma_maison == null or meubler.est_ouvert() or en_transition or get_tree().paused:
		return
	var piece := piece_actuelle()
	figer(true)
	compagnons.cacher(true)
	meubler.ouvrir(ma_maison, self, joueuse, piece)


func _afficher_temps() -> void:
	if bouton_temps:
		bouton_temps.text = TempsJeu.texte()


## Le temps du jour vient de finir : la décoration se ferme, le monde se fige, un message doux.
func _fin_du_temps() -> void:
	if ma_maison == null:
		return
	if meubler.est_ouvert():
		meubler.fermer()
	figer(true)
	panneau_temps.ouvrir("fin")


func _choix_temps(action: String) -> void:
	figer(false)
	match action:
		"place", "reviser":
			# « Aller réviser » (Ma maison se repose) : sur la place, près des maisons de révision.
			retour_place()
		"atelier":
			entrer(MAISON_LIBRE, "atelier")


## Retour doux sur la place du village (fin du temps de jeu).
func retour_place() -> void:
	if maison_actuelle != 0:
		await sortir(true)
	else:
		_placer(village.depart, deg_to_rad(village.regard_depart))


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


## Les actions du lieu où elle est : celles de la pièce (Ma maison, bonbonnière), ou celles du
## village (bancs, transats) dehors ; null s'il n'y en a pas.
func actions_en_cours() -> ActionsMaison:
	if maison_actuelle != 0:
		return actions_maison
	return actions_village if is_instance_valid(actions_village) and actions_village.is_inside_tree() else null


## Les cibles qu'on peut toucher dans la pièce (ou dehors : les bancs et les transats) :
## [{ type, indice, position (monde) }].
func cibles_actives() -> Array:
	var cibles: Array = []
	if interieur == null:
		if actions_en_cours():
			for c: Dictionary in actions_en_cours().cibles():
				c["position"] = village.global_transform * (c["position"] as Vector3)
				cibles.append(c)
		if village.animaux:
			cibles.append_array(village.animaux.cibles())
		if village.monstres:
			cibles.append_array(village.monstres.cibles())
		if village.aire:
			cibles.append_array(village.aire.cibles())
		if village.enfants:
			cibles.append_array(village.enfants.cibles())
		cibles.append_array(_cibles_enquete())
		return cibles
	if decouvrir:
		cibles = decouvrir.cibles()
	elif rappel:
		cibles = rappel.cibles()
	if interieur.miroir != Vector3.INF:
		cibles = cibles + [{"type": "atelier", "indice": 0, "position": interieur.miroir + Vector3(0, 0.95, 0)}]
	if actions_maison:
		cibles = cibles + actions_maison.cibles()
	if magasin:
		cibles = cibles + magasin.cibles()
	if piscine:
		cibles = cibles + piscine.cibles()
	if montagne:
		cibles = cibles + montagne.cibles()
	for c: Dictionary in cibles:
		c["position"] = interieur.global_transform * (c["position"] as Vector3)
	# Lot 11 : les animaux de la montagne (leurs positions sont déjà dans le monde).
	if montagne and montagne.animaux:
		cibles.append_array(montagne.animaux.cibles())
	cibles.append_array(_cibles_enquete())
	return cibles


## Lot 12 : la maîtresse et l'indice de l'enquête, à toucher (positions dans le monde).
func _cibles_enquete() -> Array:
	var cibles: Array = []
	if ecole and ecole.maitresse:
		cibles.append({"type": "ecole", "indice": 0, "position": ecole.point_maitresse() + Vector3(0, 1.1, 0)})
	var indice := enquete.point_repere() if enquete else Vector3.INF
	if indice != Vector3.INF:
		cibles.append({"type": "enquete", "indice": enquete.etape, "position": indice + Vector3(0, 0.3, 0)})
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
	# Dehors, un banc ou un transat ne se touche que de près (le petit glissé pour s'y mettre ne
	# traverse pas la place) ; plus loin, le toucher va aux portes, comme avant.
	if maison_actuelle == 0 and not choisie.is_empty() \
			and _distance_sol(joueuse.global_position, choisie["position"]) > PORTEE_TOUCHER_DEHORS:
		choisie = {}
	if not choisie.is_empty():
		if _distance_sol(joueuse.global_position, choisie["position"]) > PORTEE_TOUCHER:
			return false
		match choisie["type"]:
			"tableau":
				regarder_tableau(choisie["indice"])
			"atelier":
				ouvrir_atelier()
			"utiliser":
				actions_en_cours().utiliser(choisie["indice"])
			"animal":
				caresser(choisie["indice"])
			"monstre":
				parler_monstre(choisie["indice"])
			"magasin":
				agir_magasin(choisie["indice"])
			"aire":
				utiliser_aire(choisie["indice"])
			"enfant":
				jouer_enfant(choisie["indice"])
			"piscine":
				agir_piscine(choisie["indice"])
			"montagne":
				agir_montagne(choisie["indice"])
			"ecole":
				parler_maitresse()
			"enquete":
				regarder_indice()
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
	# Lot 8 : « Remettre ma tenue », à la même place (jamais en même temps qu'un tableau : pas de
	# tableau dans les magasins).
	bouton_remettre = _gros_bouton("Remettre ma tenue", 30)
	bouton_remettre.name = "BoutonRemettre"
	bouton_remettre.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_remettre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_remettre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_remettre.offset_left = -220
	bouton_remettre.offset_right = 220
	bouton_remettre.offset_bottom = -40 - 120 - 18
	bouton_remettre.offset_top = -40 - 120 - 18 - 92
	bouton_remettre.pressed.connect(remettre_tenue)
	bouton_remettre.visible = false
	interface.add_child(bouton_remettre)
	# Lot 10 : « Mettre mon maillot » (« Remettre ma tenue »), à la même place, à la piscine.
	bouton_maillot = _gros_bouton("Mettre mon maillot", 30)
	bouton_maillot.name = "BoutonMaillot"
	bouton_maillot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_maillot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_maillot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_maillot.offset_left = -220
	bouton_maillot.offset_right = 220
	bouton_maillot.offset_bottom = -40 - 120 - 18
	bouton_maillot.offset_top = -40 - 120 - 18 - 92
	bouton_maillot.pressed.connect(mettre_maillot)
	bouton_maillot.visible = false
	interface.add_child(bouton_maillot)
	# Lot 11 : « Faire griller une guimauve », à la même place, assise sur une bûche du camp.
	bouton_feu = _gros_bouton("Faire griller une guimauve", 30)
	bouton_feu.name = "BoutonFeu"
	bouton_feu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_feu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_feu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_feu.offset_left = -240
	bouton_feu.offset_right = 240
	bouton_feu.offset_bottom = -40 - 120 - 18
	bouton_feu.offset_top = -40 - 120 - 18 - 92
	bouton_feu.pressed.connect(griller_guimauve)
	bouton_feu.visible = false
	interface.add_child(bouton_feu)
	# Lot « Sac à dos… » : « Mettre dans le sac », à la même place (seulement quand aucun autre n'y est).
	bouton_mettre = _gros_bouton("Mettre dans le sac", 30)
	bouton_mettre.name = "BoutonMettre"
	bouton_mettre.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_mettre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_mettre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_mettre.offset_left = -240
	bouton_mettre.offset_right = 240
	bouton_mettre.offset_bottom = -40 - 120 - 18
	bouton_mettre.offset_top = -40 - 120 - 18 - 92
	bouton_mettre.pressed.connect(mettre_dans_le_sac)
	bouton_mettre.visible = false
	interface.add_child(bouton_mettre)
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
	# « Sauter », en bas à droite : il se montre seul quand la joueuse peut bouger (BoutonSauter).
	var bouton_sauter := BoutonSauter.new()
	bouton_sauter.name = "BoutonSauter"
	bouton_sauter.joueuse = joueuse
	bouton_sauter.joystick = joystick
	interface.add_child(bouton_sauter)
	compteur_vus = StyleJeu.pastille("")
	compteur_vus.name = "CompteurVus"
	compteur_vus.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compteur_vus.grow_horizontal = Control.GROW_DIRECTION_BOTH
	compteur_vus.offset_top = 20
	compteur_vus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compteur_vus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compteur_vus.visible = false
	interface.add_child(compteur_vus)
	consigne = StyleJeu.pastille("")
	consigne.name = "Consigne"
	consigne.add_theme_font_size_override("font_size", 26)
	consigne.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	consigne.grow_horizontal = Control.GROW_DIRECTION_BOTH
	consigne.offset_top = 20 + 62
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	consigne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	consigne.visible = false
	interface.add_child(consigne)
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
	ecran_exercice = EcranExercice.new()
	ecran_exercice.name = "EcranExercice"
	add_child(ecran_exercice)
	ecran_exercice.fermee.connect(_ecran_exercice_ferme)
	ecran_exercice.fini.connect(_exercice_fini)
	atelier = Atelier.new()
	atelier.name = "Atelier"
	add_child(atelier)
	atelier.ferme.connect(_atelier_ferme)
	meubler = Meubler.new()
	meubler.name = "Meubler"
	add_child(meubler)
	meubler.ferme.connect(func() -> void:
		figer(false)
		compagnons.cacher(false))
	panneau_temps = PanneauTemps.new()
	panneau_temps.name = "PanneauTemps"
	add_child(panneau_temps)
	panneau_temps.choisi.connect(_choix_temps)
	bouton_decorer = _gros_bouton("Décorer", 34)
	bouton_decorer.name = "BoutonDecorer"
	bouton_decorer.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bouton_decorer.offset_left = -220
	bouton_decorer.offset_right = -24
	bouton_decorer.offset_top = 24 + 90 + 16
	bouton_decorer.offset_bottom = 24 + 90 + 16 + 90
	bouton_decorer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bouton_decorer.pressed.connect(ouvrir_decoration)
	bouton_decorer.visible = false
	interface.add_child(bouton_decorer)
	# Lot 7 : « Nuit » / « Jour », à la place de « Sortir » (qui n'est que dans les maisons).
	bouton_nuit = _gros_bouton("Nuit", 32)
	bouton_nuit.name = "BoutonNuit"
	bouton_nuit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bouton_nuit.offset_left = -200
	bouton_nuit.offset_right = -24
	bouton_nuit.offset_top = 24
	bouton_nuit.offset_bottom = 24 + 84
	bouton_nuit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bouton_nuit.add_theme_constant_override("icon_max_width", 40)
	bouton_nuit.add_theme_constant_override("h_separation", 10)
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		bouton_nuit.add_theme_color_override(etat, Color(0.42, 0.34, 0.7))
	bouton_nuit.pressed.connect(basculer_nuit)
	bouton_nuit.visible = false
	interface.add_child(bouton_nuit)
	# Le temps de jeu restant, discret, en haut à gauche (le toucher : ajouter du temps).
	bouton_temps = _gros_bouton("", 26)
	bouton_temps.name = "BoutonTemps"
	bouton_temps.position = Vector2(24, 24)
	bouton_temps.custom_minimum_size = Vector2(0, 72)
	for etat in ["normal", "hover", "focus"]:
		var discret := (bouton_temps.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		discret.bg_color = Color(1.0, 0.98, 0.95, 0.8)
		discret.set_border_width_all(3)
		discret.shadow_size = 0
		discret.set_content_margin_all(12)
		discret.content_margin_left = 24
		discret.content_margin_right = 24
		bouton_temps.add_theme_stylebox_override(etat, discret)
	bouton_temps.pressed.connect(func() -> void:
		if not get_tree().paused:
			figer(true)
			panneau_temps.ouvrir("info"))
	bouton_temps.visible = false
	interface.add_child(bouton_temps)
	# Lot « Sac à dos… » : « Mon sac », en haut à gauche (sous le temps de jeu dans Ma maison).
	bouton_sac = _gros_bouton("Mon sac", 28)
	bouton_sac.name = "BoutonSac"
	bouton_sac.custom_minimum_size = Vector2(0, 76)
	bouton_sac.pressed.connect(ouvrir_sac)
	bouton_sac.visible = false
	interface.add_child(bouton_sac)
	panneau_sac = PanneauSac.new()
	panneau_sac.name = "PanneauSac"
	add_child(panneau_sac)
	panneau_sac.sortir_demande.connect(sortir_du_sac)
	panneau_sac.laisser_demande.connect(laisser_bagage)
	panneau_sac.ferme.connect(func() -> void: figer(false))
	# Lot 12 : l'enquête de l'école (son panneau en bas, son guide en haut au milieu).
	carte_enquete = CarteEnquete.new()
	carte_enquete.name = "CarteEnquete"
	add_child(carte_enquete)
	carte_enquete.dit.connect(func(texte: String) -> void:
		if ecole and ecole.maitresse:
			ecole.maitresse.parler(texte)
		else:
			Voix.dire(texte))
	carte_enquete.liste_choisie.connect(_liste_enquete_choisie)
	carte_enquete.continuer.connect(func() -> void: figer(false))
	carte_enquete.arreter.connect(arreter_enquete)
	carte_enquete.fermee.connect(func() -> void: figer(false))
	panneau_enquete = PanneauEnquete.new()
	interface.add_child(panneau_enquete)
	espace_parents = EspaceParents.new()
	espace_parents.name = "EspaceParents"
	add_child(espace_parents)
	# Le chronomètre de la dictée ne compte pas pendant que l'espace parents est ouvert.
	carte_rappel.en_pause = espace_parents.est_ouvert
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


## Retours iPad (« à cache-cache, elle ne se cache pas vraiment ») : quand l'enfant part se cacher, elle
## compte les yeux fermés : un voile lilas presque opaque sur le village et le nombre en gros (1 à 10), pour
## qu'elle ne le voie pas courir à sa cachette ; 0 l'enlève. Les boutons et le joystick restent dessus ;
## si elle bouge, elle ouvre les yeux (le voile s'en va).
func montrer_compte(nombre: int) -> void:
	if voile_compte == null:
		voile_compte = ColorRect.new()
		voile_compte.name = "VoileCompte"
		voile_compte.color = Color(0.86, 0.8, 0.96, 0.93)
		voile_compte.set_anchors_preset(Control.PRESET_FULL_RECT)
		voile_compte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var boite := VBoxContainer.new()
		boite.set_anchors_preset(Control.PRESET_FULL_RECT)
		boite.alignment = BoxContainer.ALIGNMENT_CENTER
		boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		voile_compte.add_child(boite)
		var consigne_compte := StyleJeu.texte("Les yeux fermés, je compte…", 40, StyleJeu.TEXTE_DOUX)
		consigne_compte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boite.add_child(consigne_compte)
		_nombre_compte = StyleJeu.texte("1", 150, StyleJeu.ROSE_VIF)
		_nombre_compte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boite.add_child(_nombre_compte)
		$Interface.add_child(voile_compte)
		$Interface.move_child(voile_compte, 0)
	voile_compte.visible = nombre > 0
	if nombre > 0:
		_nombre_compte.text = str(nombre) if nombre < 10 else "10 ! J'arrive !"
		_nombre_compte.add_theme_font_size_override("font_size", 150 if nombre < 10 else 90)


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


# --- Le sac à dos et la valise (lot « Sac à dos, valise, cuisine et salle de bain ») ---------------

## Où l'on peut sortir un objet ici : « maison » (Ma maison), « dehors » (le village, la piscine, la
## montagne) ou "" (ailleurs).
func lieu_pour_sortir() -> String:
	if ma_maison:
		return "maison"
	if objets_ici():
		return "dehors"
	return ""


## Demande du parent (3 déc. 2026) : les objets sortis du lieu du dehors où elle est (village, piscine,
## montagne), ou null.
func objets_ici() -> ObjetsDehors:
	if maison_actuelle == 0:
		return objets_dehors
	return objets_lieu if is_instance_valid(objets_lieu) else null


## Les objets sortis à la piscine ou à la montagne (`numero` : leur lieu), et leurs actions.
func _creer_objets_lieu(numero: int, sol: Callable) -> void:
	objets_lieu = ObjetsDehors.creer(numero, sol)
	interieur.add_child(objets_lieu)
	var actions := actions_maison
	objets_lieu.change.connect(func() -> void:
		if is_instance_valid(actions) and is_instance_valid(objets_lieu):
			actions.definir_dehors(objets_lieu.elements_actions()))
	actions.definir_dehors(objets_lieu.elements_actions())


## Ce que « Mettre dans le sac » prendrait : le petit objet de Ma maison le plus proche (posé, ni
## caché ni en train d'être utilisé), ou l'objet sorti dans le village le plus proche ; {} si rien, si
## elle ne porte aucun bagage, ou si tout est plein.
func objet_a_mettre() -> Dictionary:
	if Bagages.pour_mettre() == "" or en_transition or joueuse.occupee:
		return {}
	var actions := actions_en_cours()
	if actions and actions.en_cours():
		return {}
	if ma_maison:
		var p := ma_maison.to_local(joueuse.global_position)
		var meilleur := {}
		for i in ma_maison.objets.size():
			var o: Dictionary = ma_maison.objets[i]
			if not MaMaison.est_petit(o["cle"]) or ma_maison.porte_par(i) >= 0 or ma_maison.caches.has(MaMaison.cle_cache(o)):
				continue
			var c := ma_maison.centre_case(o["case"])
			var d := Vector2(c.x - p.x, c.z - p.z).length()
			if d < ObjetsDehors.PORTEE and (meilleur.is_empty() or d < float(meilleur["distance"])):
				meilleur = {"lieu": "maison", "indice": i, "cle": o["cle"], "distance": d}
		return meilleur
	var ici := objets_ici()
	if ici:
		var g := ici.proche(joueuse.global_position)
		if not g.is_empty():
			g["lieu"] = "dehors"
			g["numero_lieu"] = ici.lieu
		return g
	return {}


func _afficher_boutons_sac() -> void:
	var fige := get_tree().paused
	bouton_sac.visible = Bagages.porte_un_bagage() and not fige and not en_transition
	# Sous le temps de jeu dans Ma maison (il est en haut à gauche), sinon à sa place.
	bouton_sac.position = Vector2(24, 24 + 72 + 16) if bouton_temps.visible else Vector2(24, 24)
	# À la piscine, « Mettre mon maillot » laisse sa place à « Remettre dans le sac » près d'un objet sorti
	# (deux gros boutons au plus : l'action de l'objet et celui-ci).
	var autre := bouton_tableau.visible or bouton_remettre.visible or bouton_feu.visible
	_a_mettre = {} if fige or autre else objet_a_mettre()
	bouton_mettre.visible = not _a_mettre.is_empty()
	if not _a_mettre.is_empty():
		bouton_maillot.visible = false
		var id := Bagages.pour_mettre(str(_a_mettre["cle"]))
		bouton_mettre.text = (REMETTRE if _a_mettre["lieu"] == "dehors" else Bagages.DANS)[id]


## « Prendre le sac à dos » / « Prendre la valise » (le coin des bagages de Ma maison).
func prendre_bagage(id: String) -> bool:
	var fait := bagages.prendre(id)
	_mettre_a_jour_boutons(true)
	return fait


## « Mettre dans le sac » : l'objet proche (objet_a_mettre()) vole dans le sac à dos (ou la valise s'il
## est plein). L'objet est mis dans le bagage et retiré de sa place en une seule écriture.
func mettre_dans_le_sac() -> bool:
	var a := objet_a_mettre()
	var id := Bagages.pour_mettre(str(a.get("cle", "")))
	if a.is_empty() or id == "":
		return false
	var cle := str(a["cle"])
	var depart: Transform3D
	var fait := false
	if a["lieu"] == "maison":
		var i: int = a["indice"]
		var t := ma_maison.transformation_de(i)
		var centre := Assembleur.boite_modele(MaMaison.chemin_modele(cle)).get_center()
		depart = ma_maison.global_transform * Transform3D(t.basis, t * centre)
		fait = Sauvegarde.par_lot(func() -> bool:
			if not Bagages.mettre(id, cle):
				return false
			ma_maison.retirer(i)
			return true)
	else:
		depart = a["transformation"]
		var lieu: int = a["numero_lieu"]
		fait = Sauvegarde.par_lot(func() -> bool:
			if not Bagages.mettre(id, cle):
				return false
			Bagages.reprendre(lieu, a["position"])
			return true)
	if fait:
		var personnage := (joueuse.get_node_or_null("Modele") as ModelePersonnage)
		if personnage and personnage.personnage and joueuse.is_on_floor():
			personnage.personnage.jouer_action("interagir")
		bagages.voler_vers_bagage(cle, depart, id)
	_mettre_a_jour_boutons(true)
	return fait


## « Mon sac » : le panneau des bagages (le monde est figé).
func ouvrir_sac() -> void:
	if get_tree().paused or en_transition or not Bagages.porte_un_bagage():
		return
	figer(true)
	panneau_sac.ouvrir(lieu_pour_sortir())


## « Sortir » l'objet de rang `k` du bagage `id` (PanneauSac). Dans Ma maison, il est posé devant elle
## (au sol, ou sur le meuble devant elle) ; dans le village, par terre devant elle. Le panneau se
## ferme pour qu'elle le voie sortir ; s'il n'y a pas de place, un petit message, rien ne change.
func sortir_du_sac(id: String, k: int) -> bool:
	var contenu := Bagages.contenu(id)
	if k < 0 or k >= contenu.size():
		return false
	var cle := str(contenu[k])
	var devant := joueuse.global_basis.z
	devant.y = 0.0
	devant = devant.normalized() if devant.length() > 0.01 else Vector3.BACK
	var lacet := atan2(-devant.x, -devant.z)
	var arrivee: Transform3D
	var cache := ""
	match lieu_pour_sortir():
		"maison":
			var local_devant := ma_maison.global_basis.inverse() * devant
			var c := ma_maison.case_pour_sortir(cle, ma_maison.to_local(joueuse.global_position), local_devant)
			if c == Vector2i(-1, -1):
				panneau_sac.dire("Pas de place ici : avance un peu, puis réessaie.")
				return false
			var angle := posmod(int(round(atan2(-local_devant.x, -local_devant.z) / (PI * 0.5))), 4)
			var pose: bool = Sauvegarde.par_lot(func() -> bool:
				var sortie := Bagages.retirer(id, k)
				if sortie == "":
					return false
				if not ma_maison.poser(sortie, c, angle):
					Bagages.remettre(id, k, sortie)
					return false
				return true)
			if not pose:
				panneau_sac.dire("Pas de place ici : avance un peu, puis réessaie.")
				return false
			var i := ma_maison.objets.size() - 1
			cache = MaMaison.cle_cache(ma_maison.objets[i])
			ma_maison.cacher(cache, true)
			var t := ma_maison.transformation_de(i)
			var centre := Assembleur.boite_modele(MaMaison.chemin_modele(cle)).get_center()
			arrivee = ma_maison.global_transform * Transform3D(t.basis, t * centre)
		"dehors":
			var ici := objets_ici()
			var place := place_dehors(joueuse.global_position + devant * 0.6)
			if place == Vector3.INF:
				panneau_sac.dire("Pas de place ici : avance un peu, puis réessaie.")
				return false
			if Bagages.dehors_plein(ici.lieu):
				panneau_sac.dire("Il y a déjà beaucoup d'objets ici : remets-en dans ton sac.")
				return false
			var local := ici.to_local(place)
			# À la montagne, la hauteur est gardée (posé sur un rocher, il reste dessus).
			var hauteur := local.y if ici.lieu == Bagages.LIEU_MONTAGNE else NAN
			var pose: bool = Sauvegarde.par_lot(func() -> bool:
				var sortie := Bagages.retirer(id, k)
				if sortie == "":
					return false
				if not Bagages.deposer(sortie, ici.lieu, Vector2(local.x, local.z), lacet, hauteur):
					Bagages.remettre(id, k, sortie)
					return false
				return true)
			if not pose:
				return false
			var y := local.y if not is_nan(hauteur) else ici.sol(Vector2(local.x, local.z))
			var t := ObjetsDehors.transformation(cle, Vector3(local.x, y, local.z), lacet)
			var centre := Assembleur.boite_modele(MaMaison.chemin_modele(cle)).get_center()
			arrivee = ici.global_transform * Transform3D(t.basis, t * centre)
		_:
			panneau_sac.dire(PanneauSac.MESSAGE_AILLEURS)
			return false
	panneau_sac.fermer()
	var maison := ma_maison
	bagages.voler_hors_du_bagage(cle, id, arrivee, func() -> void:
		if cache != "" and is_instance_valid(maison):
			maison.cacher(cache, false))
	return true


## Une place libre par terre près de `p` (monde), dans le lieu du dehors où elle est ; Vector3.INF sinon.
## Essaie aussi un peu à côté. Rien de solide (mur, banc, arbre, parasol, bûche…) à moins de 20 cm :
## - le village : dans le village, loin de son bord, pas dans la mare ;
## - la piscine (demande du parent, 3 déc. 2026) : sur la plage, dans les haies, ni dans le bassin ni dans
##   la pataugeoire (ni tout au bord de l'eau) ;
## - la montagne : là où l'on marche (Montagne.zone_de_marche, sans le bord), pas dans l'étang, sur le
##   sol ou sur le dessus d'un rocher (une pente douce : pas sur son flanc).
func place_dehors(p: Vector3) -> Vector3:
	var ici := objets_ici()
	if ici == null:
		return Vector3.INF
	var forme := SphereShape3D.new()
	forme.radius = 0.2
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme
	requete.collision_mask = joueuse.collision_mask
	requete.exclude = [joueuse.get_rid()]
	var espace := get_world_3d().direct_space_state
	var cote := joueuse.global_basis.x
	for decalage: float in [0.0, 0.35, -0.35]:
		var local := ici.to_local(p + cote * decalage)
		var xz := Vector2(local.x, local.z)
		var sol := NAN
		var dessus := 0.26
		match ici.lieu:
			Bagages.LIEU_VILLAGE:
				if absf(local.x) > LIMITE_VILLAGE - 1.0 or absf(local.z) > LIMITE_VILLAGE - 1.0:
					continue
				sol = ici.sol(xz)
				if sol < -0.05:
					continue  # pas dans la mare
			Bagages.LIEU_PISCINE:
				if not Piscine.TERRAIN.grow(-0.8).has_point(xz):
					continue
				var mouille := false
				for v: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
					mouille = mouille or ici.sol(xz + v) < -0.02
				if mouille:
					continue  # ni dans l'eau, ni tout au bord
				sol = ici.sol(xz)
			Bagages.LIEU_MONTAGNE:
				var hors := xz.distance_to(Montagne.ETANG) < Montagne.RAYON_ETANG + 0.3
				for v: Vector2 in [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
					hors = hors or not Montagne.zone_de_marche(xz + v)
				if hors:
					continue
				# Le sol ou le dessus d'un rocher : un rayon tiré d'en haut (les rochers ont leur collision).
				var terrain := ici.sol(xz)
				var rayon := PhysicsRayQueryParameters3D.create(ici.to_global(Vector3(local.x, terrain + 1.5, local.z)),
						ici.to_global(Vector3(local.x, terrain - 0.2, local.z)), joueuse.collision_mask, [joueuse.get_rid()])
				var touche := espace.intersect_ray(rayon)
				if touche.is_empty():
					sol = terrain
				else:
					var n: Vector3 = ici.global_basis.inverse() * (touche["normal"] as Vector3)
					var y := ici.to_local(touche["position"]).y
					if n.normalized().y < 0.8 or y > terrain + 1.2:
						continue  # le flanc d'un rocher, ou un mur invisible
					sol = maxf(y, terrain)
				# La pente : la boule de vérification un peu plus haut.
				dessus = 0.36
		requete.transform = Transform3D(Basis.IDENTITY, ici.to_global(Vector3(local.x, sol + dessus, local.z)))
		if espace.intersect_shape(requete, 1).is_empty():
			return ici.to_global(Vector3(local.x, sol, local.z))
	return Vector3.INF


## « Laisser à la maison » le bagage `id` (dans Ma maison) : il retourne dans son coin, avec ce qu'il
## contient. Le panneau reste ouvert s'il porte encore un bagage.
func laisser_bagage(id: String) -> bool:
	if ma_maison == null or not Bagages.laisser(id):
		return false
	Sons.jouer("coffre")
	if Bagages.porte_un_bagage():
		panneau_sac.remplir()
	else:
		panneau_sac.fermer()
	return true



# --- L'école et l'enquête (lot 12) -----------------------------------------------------------------

## En entrant dans la classe : le tableau, Noisette dans son panier (seulement à la fin d'une enquête) et
## ce que la maîtresse dit quand on approche.
func _preparer_ecole() -> void:
	ecole.ecrire_tableau(enquete.etat == "en_cours")
	ecole.montrer_noisette(enquete.etat == "retrouvee")
	if enquete.etat == "en_cours":
		ecole.maitresse.bonjour = _phrase_rappel_enquete()
	elif enquete.etat == "retrouvee":
		ecole.maitresse.bonjour = ""


func _phrase_rappel_enquete() -> String:
	var l := enquete.lieu_actuel()
	var ou := str(l.get("vers", "")) if int(l.get("lieu", 0)) == 0 else "dans la classe, au panier de Noisette"
	return enquete.phrase("rappel") % ou


## Pose le repère de l'indice en cours là où elle est (le village, ou la classe).
func _poser_repere_enquete() -> void:
	if enquete == null:
		return
	if maison_actuelle == 0:
		enquete.poser_repere(0, village, func(p: Vector2) -> float: return village.hauteur_sol(p))
	elif interieur:
		enquete.poser_repere(maison_actuelle, interieur)
	else:
		enquete.poser_repere(-1, null)


## L'enquête a changé (commencée, un indice trouvé, finie, arrêtée) : le repère, le tableau, le guide.
func _enquete_changee() -> void:
	if not is_inside_tree() or en_transition:
		return
	_poser_repere_enquete()
	if ecole:
		ecole.ecrire_tableau(enquete.etat == "en_cours")
	_guider_enquete()
	_mettre_a_jour_boutons(true)


## « Parler à la maîtresse » : sans enquête, elle explique (une phrase à la fois) puis on choisit une
## liste ; pendant une enquête, elle dit où aller (« Continuer l'enquête », « Arrêter l'enquête »).
func parler_maitresse() -> bool:
	if ecole == null or en_transition or carte_enquete.est_ouverte() or get_tree().paused:
		return false
	figer(true)
	if enquete.etat == "en_cours":
		carte_enquete.ouvrir_rappel(_phrase_rappel_enquete())
	else:
		var histoire := enquete.choisir_histoire()
		carte_enquete.ouvrir_intro(histoire.get("intro", ["Noisette a disparu ! Peux-tu m'aider à la retrouver ?"]))
	return true


## La liste choisie (0 : « Pas maintenant ») : l'enquête commence, le premier indice brille au panier.
func _liste_enquete_choisie(n: int) -> void:
	if n <= 0 or ecole == null:
		figer(false)
		return
	if enquete.commencer(n, ecole.panier):
		Sons.jouer("niveau")
		ecole.maitresse.parler(enquete.phrase("premier"))
		ecole.faire_dire_eleves(["Bonne chance !"])
	figer(false)


## « Regarder l'indice » : la question de la liste dans la carte d'Interrogation (monde figé) ; près de
## Noisette : « Réveiller Noisette ».
func regarder_indice() -> bool:
	if enquete == null or en_transition or get_tree().paused or enquete.point_repere() == Vector3.INF:
		return false
	if enquete.a_noisette():
		reveiller_noisette()
		return true
	if carte_rappel.est_ouverte() or ecran_exercice.est_ouvert() or not enquete.ouvrir_question():
		return false
	figer(true)
	# Listes « QCM », « Relier », « QCM + relier » : un QCM, ou une petite manche de relier (4 paires).
	var jeu := enquete.exercice_question()
	if jeu != "carte":
		var ids := enquete.ids_exercice(jeu)
		_exercice_comptees = ids
		if ecran_exercice.ouvrir(enquete.liste, jeu, ids, enquete.entete()):
			return true
		_exercice_comptees = []
	carte_rappel.ouvrir_rappel(enquete.liste, enquete.question(), "", enquete.niveau, enquete.motif_question(), "", enquete.entete())
	return true


## La réponse à la question de l'indice : les règles de l'Interrogation, puis le dessin et la phrase de
## l'indice (CarteEnquete), qui mène au suivant.
func _verdict_enquete(points: float) -> void:
	var indice := enquete.repondre(points, carte_rappel.derniere_reponse)
	if points >= 1.0:
		compagnons.rejouir()
	if indice.is_empty():
		figer(false)
		return
	if ecole:
		ecole.maitresse.bulle.visible = false
	carte_enquete.ouvrir_indice(str(indice["icone"]), str(indice["phrase"]))


## La réponse à l'indice donnée par un QCM ou un relier : la question de l'indice compte (juste du
## premier coup = 1 point), les autres paires reliées sont notées aussi ; toute réponse fait avancer.
func _verdict_enquete_exercice(resultats: Dictionary, comptees: Array) -> void:
	var id_indice := int(enquete.liste["elements"][enquete.question()]["id"])
	for id in comptees:
		if int(id) != id_indice and resultats.has(int(id)):
			enquete.noter_autre(int(id), resultats[int(id)])
	var indice := enquete.repondre(1.0 if resultats.get(id_indice, false) else 0.0, {}, Reglages.BOITE_MAX_QCM)
	if resultats.get(id_indice, false):
		compagnons.rejouir()
	if indice.is_empty():
		figer(false)
		return
	if ecole:
		ecole.maitresse.bulle.visible = false
	carte_enquete.ouvrir_indice(str(indice["icone"]), str(indice["phrase"]))


## « Réveiller Noisette » : une petite scène (le monde figé, Noisette saute de joie, « Noisette ! Te voilà ! »),
## puis on la ramène à l'école, où la maîtresse remercie.
func reveiller_noisette() -> void:
	if not enquete.a_noisette() or en_transition:
		return
	figer(true)
	Sons.jouer("coucou")
	enquete.retrouver()
	Voix.dire(enquete.phrase("retrouvee"))
	compagnons.rejouir()
	if duree_fondu > 0.0:
		await get_tree().create_timer(2.2, true, false, true).timeout
	figer(false)
	if maison_actuelle != 0:
		await sortir()
	entrer(Enquete.NUMERO_ECOLE)


## La fin, dans la classe : Noisette dans son panier, la maîtresse remercie, les élèves applaudissent, puis
## le panneau de fin (étoiles, minutes, badge).
func _fin_enquete() -> void:
	if ecole == null or enquete.etat != "retrouvee":
		return
	# Elle se retrouve près du panier, tournée vers Noisette et la maîtresse.
	var panier := interieur.to_global(Vector3(ecole.panier.x, 0.0, ecole.panier.y))
	var place := panier + (interieur.to_global(Vector3(0.0, 0.0, 0.6)) - panier).normalized() * 1.7
	var vers := panier - place
	_placer(Vector3(place.x, panier.y + 0.05, place.z), atan2(vers.x, vers.z))
	# La caméra un peu sur le côté : Noisette se voit à côté d'elle, pas cachée derrière.
	camera.lacet = joueuse.rotation.y + PI + 0.6
	camera.placer_immediatement()
	ecole.montrer_noisette(true)
	ecole.maitresse.parler(enquete.phrase("merci"))
	ecole.faire_dire_eleves(enquete.reglages.get("bravo_eleves", ["Bravo !"]))
	var r := enquete.terminer()
	figer(true)
	# Le temps de voir Noisette dans son panier et d'entendre la maîtresse, puis la fin.
	if duree_fondu > 0.0:
		await get_tree().create_timer(2.5, true, false, true).timeout
	carte_enquete.ouvrir_fin(r)


## « Arrêter l'enquête » (auprès de la maîtresse) : tout ce qui a été gagné reste.
func arreter_enquete() -> void:
	enquete.abandonner()
	if ecole:
		ecole.maitresse.parler("D'accord. Tu pourras reprendre une autre fois !")
	figer(false)


## Le point (monde) et le nom que montre le guide : l'indice s'il est ici, sinon la porte de l'école (du
## village) ou celle du lieu où elle est. {} sans enquête en cours.
func guide_enquete() -> Dictionary:
	var l := enquete.lieu_actuel() if enquete else {}
	if l.is_empty():
		return {}
	if int(l["lieu"]) == maison_actuelle:
		var p := enquete.point_repere()
		if p == Vector3.INF:
			return {}
		return {"point": p, "nom": str(l["nom"])}
	if maison_actuelle == 0:
		var m := village.maison(int(l["lieu"]))
		return {"point": m.point_porte(), "nom": m.nom} if m else {}
	if interieur:
		return {"point": interieur.to_global(interieur.point_porte), "nom": "Dehors"}
	return {}


func _guider_enquete() -> void:
	if panneau_enquete == null:
		return
	var g := guide_enquete()
	if enquete == null or enquete.etat != "en_cours" or g.is_empty():
		panneau_enquete.visible = false
		return
	panneau_enquete.afficher(enquete.types, enquete.etape, str(g["nom"]))
	var cam := camera.camera
	var vers: Vector3 = g["point"] - joueuse.global_position
	vers.y = 0.0
	var avant := -cam.global_basis.z
	avant.y = 0.0
	var droite := cam.global_basis.x
	droite.y = 0.0
	var pres := vers.length() < enquete.portee() + 0.6
	panneau_enquete.orienter(atan2(vers.dot(droite.normalized()), vers.dot(avant.normalized())), pres)
