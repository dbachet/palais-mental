extends SceneTree
## Prépare, une fois pour toutes, les ressources dérivées des packs Quaternius
## (dans assets/quaternius/genere/, versionnées avec le dépôt) :
##   - tete.res        : la tête et le cou du corps de base (le reste du corps est retiré,
##                       voir scripts/perso/masque_corps.gd) ;
##   - bras_peasant.res : les bras de la tenue Peasant en deux surfaces, manches puis mains,
##                       pour pouvoir les teinter séparément ;
##   - animations.res  : une AnimationLibrary avec les seules animations utilisées, copiées de
##                       UAL1_Standard.glb (ce GLB de 7 Mo n'est donc pas exporté sur l'iPad) ;
##   - T_Peasant_BaseColor_Clair.png : la couleur de la tenue en niveaux de gris clairs, pour
##                       que la teinte du matériau donne des couleurs pastel.
##
## Utilisation (depuis jeu-3d/, après un import) :
##   "$GODOT" --headless --path . -s res://outils/preparer_personnage.gd
## À relancer seulement si les assets sources changent. Le test test_personnage vérifie que
## les ressources enregistrées correspondent encore à un nouveau calcul.

const DOSSIER := "res://assets/quaternius/genere/"


func _initialize() -> void:
	var erreurs := 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
	erreurs += _enregistrer(PersonnageQuaternius.calculer_tete(), DOSSIER + "tete.res")
	erreurs += _enregistrer(PersonnageQuaternius.calculer_bras_tenue(), DOSSIER + "bras_peasant.res")
	erreurs += _enregistrer(PersonnageQuaternius.calculer_animations(), DOSSIER + "animations.res")
	erreurs += _texture_claire(PersonnageQuaternius.TEXTURE_TENUE,
			DOSSIER + "T_Peasant_BaseColor_Clair.png")
	print("Préparation terminée : %d erreur(s)." % erreurs)
	quit(0 if erreurs == 0 else 1)


func _enregistrer(ressource: Resource, chemin: String) -> int:
	if ressource == null:
		print("ÉCHEC : rien à enregistrer pour ", chemin)
		return 1
	var code := ResourceSaver.save(ressource, chemin, ResourceSaver.FLAG_COMPRESS)
	var detail := ""
	if ressource is Mesh:
		detail = "%d triangles" % MasqueCorps.nombre_triangles(ressource)
	elif ressource is AnimationLibrary:
		detail = ", ".join(ressource.get_animation_list())
	print("%s : %s (%s)" % [chemin, error_string(code), detail])
	return 0 if code == OK else 1


## Niveaux de gris éclaircis : 0,5 pour les zones les plus sombres, 1,0 pour les plus claires.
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
		var g := int(round(255.0 * (0.5 + 0.5 * clampf((l - bas) / etendue, 0.0, 1.0))))
		donnees[i] = g
		donnees[i + 1] = g
		donnees[i + 2] = g
	var sortie := Image.create_from_data(largeur, hauteur, false, Image.FORMAT_RGB8, donnees)
	var code := sortie.save_png(ProjectSettings.globalize_path(destination))
	print("%s : %s (gris de %d à %d remis entre 128 et 255)" % [destination, error_string(code), bas, haut])
	return 0 if code == OK else 1


func _percentile(histogramme: PackedInt32Array, total: int, part: float) -> float:
	var cumul := 0
	for i in 256:
		cumul += histogramme[i]
		if cumul >= total * part:
			return float(i)
	return 255.0
