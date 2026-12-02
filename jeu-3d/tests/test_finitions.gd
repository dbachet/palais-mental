extends "res://tests/cas_de_test.gd"
## Finitions (étape 8) : l'économie d'images (30 images/s quand le monde est figé et qu'on ne
## touche plus l'écran, PLAN §7) et le filtre d'export iOS (les fichiers qui ne servent qu'à la
## préparation des pièces de tenue ne partent pas dans l'app, ceux que le jeu charge y restent).


func test_images_par_seconde_selon_le_monde() -> void:
	verifier(EconomieImages.images_voulues(false, 99.0) == 60, "monde libre : 60 images/s, même sans toucher")
	verifier(EconomieImages.images_voulues(true, 0.0) == 60, "monde figé, doigt posé : 60 images/s (glisser, pincer)")
	verifier(EconomieImages.images_voulues(true, EconomieImages.REPOS - 0.1) == 60, "juste après le lâcher : 60 (élan d'une liste)")
	verifier(EconomieImages.images_voulues(true, EconomieImages.REPOS) == 30, "monde figé et plus de doigt : 30 images/s")
	var principal: Node = await charger_principal()
	await get_tree().process_frame
	verifier(principal.get_node_or_null("EconomieImages") is EconomieImages, "la scène principale a son économie d'images")
	verifier(Engine.max_fps == 60, "sans écran (tests), rien ne change : %d" % Engine.max_fps)
	principal.queue_free()
	await get_tree().process_frame


func test_export_garde_ce_que_le_jeu_charge() -> void:
	var presets := ConfigFile.new()
	verifier(presets.load("res://export_presets.cfg") == OK, "export_presets.cfg se lit")
	var motifs: Array = []
	for m in str(presets.get_value("preset.0", "exclude_filter", "")).split(","):
		if m.strip_edges() != "":
			motifs.append("res://" + m.strip_edges())
	var exclu := func(chemin: String) -> bool: return motifs.any(func(m: String) -> bool: return chemin.match(m))
	# Exclus : les glTF des tenues et leurs textures d'origine (seulement pour outils/preparer_personnage.gd).
	for source: String in PersonnageQuaternius.SOURCES:
		verifier(exclu.call(PersonnageQuaternius.SOURCES[source]["gltf"]), "%s n'est pas exporté" % PersonnageQuaternius.SOURCES[source]["gltf"])
		verifier(exclu.call(PersonnageQuaternius.SOURCES[source]["texture"]), "%s n'est pas exporté" % PersonnageQuaternius.SOURCES[source]["texture"])
	# Gardés : tout ce que l'assemblage du personnage charge.
	var charges: Array = [PersonnageQuaternius.CORPS, PersonnageQuaternius.TETE_RES, PersonnageQuaternius.TETE_COEUR_RES,
			PersonnageQuaternius.SKIN_RES, PersonnageQuaternius.ANIMATIONS_RES, VisageKawaii.SHADER, VisageKawaii.TEXTURE_PEAU]
	charges.append_array(PersonnageQuaternius.COIFFURES.values())
	charges.append_array(PersonnageQuaternius.TEXTURES_CHEVEUX.values())
	for source: String in PersonnageQuaternius.SOURCES:
		charges.append(PersonnageQuaternius.SOURCES[source]["claire"])
		charges.append(PersonnageQuaternius.SOURCES[source]["normale"])
		for emplacement in ["haut", "bras", "bas", "chaussures"]:
			charges.append(PersonnageQuaternius.chemin_piece(emplacement, source))
	for chemin: String in charges:
		verifier(not exclu.call(chemin), "%s est exporté" % chemin)
		# Et ses dépendances (textures d'un glTF gardé).
		for dep: String in ResourceLoader.get_dependencies(chemin):
			var p := dep.get_slice("::", dep.get_slice_count("::") - 1)
			verifier(not exclu.call(p), "%s (dépendance de %s) est exporté" % [p, chemin])
