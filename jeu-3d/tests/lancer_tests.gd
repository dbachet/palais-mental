extends SceneTree
## Lanceur de tests maison (pas d'extension tierce).
## Utilisation : godot --headless --path jeu-3d -s res://tests/lancer_tests.gd
## Découvre tests/test_*.gd, lance chaque méthode test_*, affiche le bilan,
## et quitte avec le code 1 si un test échoue (0 sinon).

const DOSSIER := "res://tests/"


func _initialize() -> void:
	_tout_lancer.call_deferred()


func _tout_lancer() -> void:
	Entrees.installer()
	var reussis := 0
	var rates: PackedStringArray = []
	var fichiers := Array(DirAccess.get_files_at(DOSSIER)).filter(
			func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd"))
	fichiers.sort()
	# TESTS=voix,sons : seulement les fichiers dont le nom contient un de ces mots (pour aller vite).
	var filtre := OS.get_environment("TESTS")
	if filtre != "":
		fichiers = fichiers.filter(func(f: String) -> bool:
			return Array(filtre.split(",")).any(func(m: String) -> bool: return f.contains(m)))
	for fichier: String in fichiers:
		var script: GDScript = load(DOSSIER + fichier)
		if script == null or not script.can_instantiate():
			rates.append("%s : impossible de charger le script" % fichier)
			continue
		var methodes: Array = script.get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
		methodes = methodes.filter(func(n: String) -> bool: return n.begins_with("test_"))
		print("== %s (%d tests)" % [fichier, methodes.size()])
		for methode: String in methodes:
			# Un objet neuf par test : aucun état partagé entre deux tests.
			var cas: Node = script.new()  # hérite de tests/cas_de_test.gd
			root.add_child(cas)
			await cas.call(methode)
			if cas.echecs.is_empty():
				reussis += 1
				print("   ok     %s" % methode)
			else:
				for echec in cas.echecs:
					rates.append("%s.%s : %s" % [fichier, methode, echec])
				print("   ÉCHEC  %s" % methode)
				for echec in cas.echecs:
					print("          - %s" % echec)
			root.remove_child(cas)
			cas.free()
			await process_frame
	# Un son encore en cours (entrer, sortir…) n'est libéré par le serveur audio qu'à son passage
	# suivant : on l'arrête et on attend un peu, sinon Godot signale une fuite en quittant.
	root.get_node("Sons").arreter()
	await create_timer(0.2).timeout
	print("")
	print("Bilan : %d réussi(s), %d échec(s)." % [reussis, rates.size()])
	for r in rates:
		print("  - " + r)
	quit(0 if rates.is_empty() else 1)
