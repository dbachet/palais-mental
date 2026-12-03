extends SceneTree
## Prépare, une fois pour toutes, les ressources dérivées des packs Quaternius
## (dans assets/quaternius/genere/, versionnées avec le dépôt) :
##   - tete.res        : la grosse tête chibi construite par code (scripts/perso/tete_chibi.gd),
##                       coordonnées du visage dessiné en UV2 (scripts/perso/visage_kawaii.gd) ;
##   - tete_coeur.res  : la même tête en forme de cœur (menton pointu), pour l'atelier ;
##   - cheveux/<coiffure>.res : les coiffures du pack regonflées autour de la grosse tête
##                       (« couettes » : les chignons et deux couettes) ;
##   - pieces/<emplacement>_<tenue>.res : les pièces des tenues Peasant (« paysanne ») et Ranger
##                       (« exploratrice ») : haut, bras (manches puis mains), bas, chaussures ;
##   - pieces/skin.res : le Skin commun (poses de liaison du corps, les mêmes pour les tenues) ;
##   - animations.res  : une AnimationLibrary avec les seules animations utilisées, copiées de
##                       UAL1_Standard.glb (ce GLB de 7 Mo n'est donc pas exporté sur l'iPad),
##                       et « Manger », composée à partir de Idle (AnimationManger) ;
##   - T_Peasant_BaseColor_Clair.png, T_Ranger_BaseColor_Clair.png, T_Hair_1/2_BaseColor_Clair.png :
##                       la couleur des tenues et des cheveux en niveaux de gris clairs, pour que la
##                       teinte du matériau donne des couleurs pastel (ou des cheveux blonds) ;
##   - assets/genere/accessoires/<nom>.tres : les accessoires construits par code (Accessoires),
##                       en ressource texte ;
##   - couture/<pièce>.res : les vêtements cousus par code (Couture : robe, jupe, T-shirt, sweat,
##                       pyjama, short, salopette, baskets, ballerines), et couture/peau.res : la peau
##                       des bras et des jambes, en zones (lot 3).
## Les textures de la peau et du visage viennent de outils/visages.py (Pillow), à lancer avant.
##
## Utilisation (depuis jeu-3d/, après un import) :
##   "$GODOT" --headless --path . -s res://outils/preparer_personnage.gd
## À relancer seulement si les assets sources changent. Le test test_personnage vérifie que
## les ressources enregistrées correspondent encore à un nouveau calcul.

const DOSSIER := "res://assets/quaternius/genere/"


func _initialize() -> void:
	_preparer.call_deferred()


func _preparer() -> void:
	var erreurs := 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PersonnageQuaternius.PIECES))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Accessoires.DOSSIER))
	erreurs += _enregistrer(PersonnageQuaternius.calculer_tete(), DOSSIER + "tete.res")
	erreurs += _enregistrer(PersonnageQuaternius.calculer_tete(true), PersonnageQuaternius.TETE_COEUR_RES)
	erreurs += _enregistrer(PersonnageQuaternius.calculer_skin(), PersonnageQuaternius.SKIN_RES)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PersonnageQuaternius.CHEVEUX))
	for nom in PersonnageQuaternius.COIFFURES:
		erreurs += _enregistrer(PersonnageQuaternius.calculer_cheveux(nom), PersonnageQuaternius.chemin_cheveux(nom))
	for source in PersonnageQuaternius.SOURCES:
		for emplacement in ["haut", "bras", "bas", "chaussures"]:
			erreurs += _enregistrer(PersonnageQuaternius.calculer_piece(emplacement, source),
					PersonnageQuaternius.chemin_piece(emplacement, source))
		erreurs += _texture_claire(PersonnageQuaternius.SOURCES[source]["texture"],
				PersonnageQuaternius.SOURCES[source]["claire"])
	for nom in PersonnageQuaternius.TEXTURES_CHEVEUX:
		erreurs += _texture_claire("res://assets/quaternius/base/%s_BaseColor.png" % nom,
				PersonnageQuaternius.TEXTURES_CHEVEUX[nom])
	erreurs += _enregistrer(PersonnageQuaternius.calculer_animations(), DOSSIER + "animations.res")
	for nom in Accessoires.NOMS:
		erreurs += _enregistrer(Accessoires.construire(nom), Accessoires.chemin(nom))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Couture.DOSSIER))
	Couture.pose_debout = await Couture.calculer_pose_debout(root)
	erreurs += _enregistrer(Couture.calculer_peau(), Couture.PEAU_RES)
	for id in Couture.PIECES:
		erreurs += _enregistrer(Couture.construire(id), Couture.chemin(id))
	print("Préparation terminée : %d erreur(s)." % erreurs)
	quit(0 if erreurs == 0 else 1)


func _enregistrer(ressource: Resource, chemin: String) -> int:
	if ressource == null:
		print("ÉCHEC : rien à enregistrer pour ", chemin)
		return 1
	# Les .tres (accessoires) restent du texte lisible ; les .res sont compressés.
	var drapeaux := ResourceSaver.FLAG_COMPRESS if chemin.ends_with(".res") else 0
	var code := ResourceSaver.save(ressource, chemin, drapeaux)
	var detail := ""
	if ressource is Mesh:
		detail = "%d triangles" % MasqueCorps.nombre_triangles(ressource)
	elif ressource is AnimationLibrary:
		detail = ", ".join(ressource.get_animation_list())
	print("%s : %s (%s)" % [chemin, error_string(code), detail])
	return 0 if code == OK else 1


## Niveaux de gris éclaircis : 0,66 pour les zones les plus sombres (étape 6 : 0,5 avant, les
## pastels devenaient ternes sur les pièces sombres de la tenue Ranger), 1,0 pour les plus claires.
## Les percentiles 2 % et 98 % évitent que quelques pixels extrêmes écrasent le contraste.
func _texture_claire(source: String, destination: String) -> int:
	var image := Image.load_from_file(ProjectSettings.globalize_path(source))
	if image == null or image.is_empty():
		print("ÉCHEC : texture illisible ", source)
		return 1
	image.convert(Image.FORMAT_RGB8)
	var largeur := image.get_width()
	var hauteur := image.get_height()
	var histogramme := PackedInt32Array()
	histogramme.resize(256)
	var donnees := image.get_data()
	for i in range(0, donnees.size(), 3):
		var l := int(0.299 * donnees[i] + 0.587 * donnees[i + 1] + 0.114 * donnees[i + 2])
		histogramme[l] += 1
	var bas := _percentile(histogramme, largeur * hauteur, 0.02)
	var haut := _percentile(histogramme, largeur * hauteur, 0.98)
	var etendue := maxf(1.0, haut - bas)
	for i in range(0, donnees.size(), 3):
		var l := 0.299 * donnees[i] + 0.587 * donnees[i + 1] + 0.114 * donnees[i + 2]
		var g := int(round(255.0 * (0.66 + 0.34 * clampf((l - bas) / etendue, 0.0, 1.0))))
		donnees[i] = g
		donnees[i + 1] = g
		donnees[i + 2] = g
	var sortie := Image.create_from_data(largeur, hauteur, false, Image.FORMAT_RGB8, donnees)
	var code := sortie.save_png(ProjectSettings.globalize_path(destination))
	print("%s : %s (gris de %d à %d remis entre 168 et 255)" % [destination, error_string(code), bas, haut])
	return 0 if code == OK else 1


func _percentile(histogramme: PackedInt32Array, total: int, part: float) -> float:
	var cumul := 0
	for i in 256:
		cumul += histogramme[i]
		if cumul >= total * part:
			return float(i)
	return 255.0
