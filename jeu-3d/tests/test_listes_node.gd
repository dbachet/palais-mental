extends "res://tests/cas_de_test.gd"
## Identité avec le JS d'origine : les mêmes textes (tests/corpus_listes.gd, plus des textes
## tirés au hasard) passent par le JS de l'app web, exécuté par node (tests/reference_js/), et
## par les parseurs GDScript ; les résultats JSON doivent être identiques.
## Sans node sur la machine, le test est ignoré (avec un message). tests/reference_js/revision.js
## est une copie exacte de js/revision.js (branche `monde-virtuel`) : si git et cette branche
## sont là, on vérifie qu'elle n'a pas changé.

const Corpus := preload("res://tests/corpus_listes.gd")
const DOSSIER_JS := "res://tests/reference_js/"


func _node_disponible() -> bool:
	var sortie: Array = []
	return OS.execute("sh", ["-c", "command -v node >/dev/null 2>&1 && node -v"], sortie) == 0


## Textes tirés au hasard dans un petit alphabet piégeux (séparateurs, espaces Unicode, images…).
## Aucun ne commence une ligne par « [ » hors image : les propositions entre crochets (ajout du jeu 3D,
## pas dans l'app web) ont leurs tests à part (tests/test_types_exercices.gd).
func _textes_au_hasard(nombre: int) -> Array:
	var morceaux := ["a", "b", "Lé", " ", "  ", " ", "　", "=", "|", "#", "\n", "\n", "\n\n", "\r\n", ",",
			"[📷 1]", "[📷2]", "’", "`", "\t", "x = y", "# T", "q | r"]
	var alea := RandomNumberGenerator.new()
	alea.seed = 2026
	var textes: Array = []
	for i in nombre:
		var t := ""
		for j in alea.randi_range(0, 14):
			t += morceaux[alea.randi_range(0, morceaux.size() - 1)]
		textes.append(t)
	return textes


func _json(valeur: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(valeur))


func test_meme_resultat_que_le_js_avec_node() -> void:
	if not _node_disponible():
		print("          (node absent : comparaison avec le JS ignorée)")
		return
	var hasard := _textes_au_hasard(300)
	var entree := {
		"revision": Corpus.revision().map(func(c: Array) -> String: return c[0]) + hasard,
		"mots": Corpus.mots().map(func(c: Array) -> String: return c[0]) + hasard,
		"langue": Corpus.langue().map(func(c: Array) -> Array: return [c[0], c[1], c[2]]) \
				+ hasard.map(func(t: String) -> Array: return [t, "en", "fr"]),
		"associations": Corpus.associations() + [[hasard[0], hasard[1]], [hasard[2], hasard[3]]],
		"cles": Corpus.cles(),
	}
	var dossier := OS.get_user_data_dir().path_join("tests_node")
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin_entree := dossier.path_join("entree.json")
	var chemin_sortie := dossier.path_join("sortie.json")
	var f := FileAccess.open(chemin_entree, FileAccess.WRITE)
	f.store_string(JSON.stringify(entree))
	f.close()
	var sortie: Array = []
	var code := OS.execute("node", [ProjectSettings.globalize_path(DOSSIER_JS + "comparer.js"), chemin_entree, chemin_sortie], sortie, true)
	if not verifier(code == 0, "node a tourné (code %d) : %s" % [code, "".join(sortie).left(400)]):
		return
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chemin_sortie))
	var ecarts := 0
	for i in entree["revision"].size():
		var t: String = entree["revision"][i]
		var lu := FormatRevision.analyser(t)
		if _json(lu) != js["revision"][i]:
			ecarts += 1
			verifier(false, "parse(%s) : GDScript %s, JS %s" % [JSON.stringify(t), JSON.stringify(lu), JSON.stringify(js["revision"][i])])
		var texte := FormatRevision.texte_de(lu["items"])
		if texte != js["texteDe"][i]:
			ecarts += 1
			verifier(false, "texteDe(%s) : GDScript %s, JS %s" % [JSON.stringify(t), JSON.stringify(texte), JSON.stringify(js["texteDe"][i])])
	for i in entree["mots"].size():
		var mots := Array(FormatMots.decouper(entree["mots"][i]))
		if mots != js["mots"][i]:
			ecarts += 1
			verifier(false, "mots(%s) : GDScript %s, JS %s" % [JSON.stringify(entree["mots"][i]), mots, js["mots"][i]])
	for i in entree["langue"].size():
		var l: Array = entree["langue"][i]
		var cartes := FormatLangue.analyser_cartes(l[0])
		if _json(cartes) != js["cartes"][i]:
			ecarts += 1
			verifier(false, "parseCards(%s) : GDScript %s, JS %s" % [JSON.stringify(l[0]), JSON.stringify(cartes), JSON.stringify(js["cartes"][i])])
		var lu := FormatLangue.analyser(l[0], l[1], l[2])
		var paires: Array = lu["items"].map(func(it: Dictionary) -> Dictionary: return {"q": it["de"], "a": it["vers"]})
		if _json({"pairs": paires, "errors": lu["errors"]}) != js["langue"][i]:
			ecarts += 1
			verifier(false, "readLangInput(%s) : GDScript %s, JS %s" % [JSON.stringify(l), JSON.stringify(lu), JSON.stringify(js["langue"][i])])
		if _json(FormatLangue.traductions_de(cartes["pairs"])) != js["traductions"][i]:
			ecarts += 1
			verifier(false, "translationsOf(%s) différent" % JSON.stringify(l[0]))
	for i in entree["associations"].size():
		var paire: Array = entree["associations"][i]
		var anciens: Array = []
		for it: Dictionary in FormatRevision.analyser(paire[0])["items"]:
			anciens.append({"id": anciens.size() + 1, "cle": it})
		var trouves: Array = ProgressionListes.associer(anciens, FormatRevision.analyser(paire[1])["items"], "revision")
		var ids: Array = trouves.map(func(c: Variant) -> Variant: return null if c == null else c["id"])
		if _json(ids) != js["associations"][i]:
			ecarts += 1
			verifier(false, "updateCardList(%s → %s) : GDScript %s, JS %s" % [JSON.stringify(paire[0]), JSON.stringify(paire[1]), ids, js["associations"][i]])
	for i in entree["cles"].size():
		var c: Array = entree["cles"][i]
		var gd := [FormatRevision.meme_cle(c[0], c[1]), FormatRevision.meme_seconde_cle(c[0], c[1])]
		if gd != js["cles"][i]:
			ecarts += 1
			verifier(false, "memeCle/memeSecondeCle(%s) : GDScript %s, JS %s" % [JSON.stringify(c), gd, js["cles"][i]])
	print("          %d textes comparés au JS, %d écart(s)" % [entree["revision"].size() + entree["mots"].size() + entree["langue"].size(), ecarts])


func test_copie_du_js_toujours_exacte() -> void:
	var racine := ProjectSettings.globalize_path("res://").path_join("..")
	var sortie: Array = []
	if OS.execute("git", ["-C", racine, "cat-file", "-e", "origin/monde-virtuel:js/revision.js"], sortie, true) != 0:
		print("          (git ou la branche monde-virtuel absents : vérification de la copie ignorée)")
		return
	sortie = []
	OS.execute("git", ["-C", racine, "show", "origin/monde-virtuel:js/revision.js"], sortie)
	var origine: String = "".join(sortie)
	var copie := FileAccess.get_file_as_string(DOSSIER_JS + "revision.js")
	verifier(origine.strip_edges() == copie.strip_edges(), "tests/reference_js/revision.js est une copie exacte de js/revision.js")
	sortie = []
	OS.execute("git", ["-C", racine, "show", "origin/monde-virtuel:js/app.js"], sortie)
	var app: String = "".join(sortie)
	var extraits := FileAccess.get_file_as_string(DOSSIER_JS + "app_extraits.js")
	var blocs := extraits.split("// COPIE EXACTE DÉBUT\n")
	verifier(blocs.size() == 4, "trois blocs copiés de js/app.js")
	for i in range(1, blocs.size()):
		var bloc := blocs[i].get_slice("// COPIE EXACTE FIN", 0)
		verifier(app.contains(bloc.strip_edges()), "bloc %d de app_extraits.js identique à js/app.js" % i)
