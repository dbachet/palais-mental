extends "res://tests/cas_de_test.gd"
## Les parseurs des listes (étape 3) : format révision, mots, langue, noms de fichiers.
## Les résultats attendus sont écrits à la main d'après le JS d'origine (js/revision.js et
## js/app.js de la branche `monde-virtuel`) ; test_listes_node.gd compare en plus avec le JS
## exécuté par node.

const Corpus := preload("res://tests/corpus_listes.gd")


func _texte_lisible(t: String) -> String:
	return t.replace("\n", "⏎").replace("\r", "␍").left(60)


func test_format_revision() -> void:
	var cas := Corpus.revision()
	verifier(cas.size() >= 30, "au moins 30 textes de révision (%d)" % cas.size())
	for c: Array in cas:
		var lu := FormatRevision.analyser(c[0])
		verifier(lu["items"] == c[1], "« %s » : éléments %s, attendus %s" % [_texte_lisible(c[0]), lu["items"], c[1]])
		verifier(lu["errors"] == c[2], "« %s » : erreurs %s, attendues %s" % [_texte_lisible(c[0]), lu["errors"], c[2]])


func test_format_mots() -> void:
	for c: Array in Corpus.mots():
		var mots := FormatMots.decouper(c[0])
		verifier(Array(mots) == c[1], "« %s » : %s, attendu %s" % [_texte_lisible(c[0]), mots, c[1]])
		var lu := FormatMots.analyser(c[0])
		verifier(lu["errors"] == ([] if c[1].size() > 0 else [FormatMots.AUCUN_MOT]), "« %s » : erreurs %s" % [_texte_lisible(c[0]), lu["errors"]])
		verifier(lu["items"].size() == c[1].size(), "« %s » : un élément { mot } par mot" % _texte_lisible(c[0]))


func test_format_langue() -> void:
	for c: Array in Corpus.langue():
		var lu := FormatLangue.analyser(c[0], c[1], c[2])
		var paires: Array = lu["items"].map(func(it: Dictionary) -> Array: return [it["de"], it["vers"]])
		verifier(paires == c[3], "« %s » : paires %s, attendues %s" % [_texte_lisible(c[0]), paires, c[3]])
		verifier(lu["errors"] == c[4], "« %s » : erreurs %s, attendues %s" % [_texte_lisible(c[0]), lu["errors"], c[4]])
	var traductions := FormatLangue.traductions_de(FormatLangue.analyser_cartes("cat = le chat\ndog = le chien")["pairs"])
	verifier(traductions == {"le chat": "cat", "le chien": "dog"}, "translationsOf : { traduction: mot de départ }")


func test_espaces_et_apostrophes_comme_le_js() -> void:
	verifier(TexteJS.trim("   a b ﻿　\r\n") == "a b", "trim retire les espaces Unicode")
	verifier(TexteJS.trim("​ a") == "​ a", "trim garde l'espace de largeur nulle (pas un espace en JS)")
	verifier(TexteJS.espaces_en_un("a \t  b  c") == "a b c", "\\s+ devient une espace")
	verifier(TexteJS.espaces_en_un(" a ") == " a ", "espaces au bord gardées (une seule)")
	verifier(TexteJS.normaliser_apostrophes("l’a ‘b` ´c′ ʼd") == "l'a 'b' 'c' 'd", "les 6 apostrophes de l'app web")
	verifier(FormatRevision.numero_image("[📷 3]") == 3 and FormatRevision.numero_image("[📷3]") == 3, "image avec ou sans espace")
	verifier(FormatRevision.numero_image("[📷 a]") == null and FormatRevision.numero_image("[📷 ]") == null
			and FormatRevision.numero_image("[📸 1]") == null and FormatRevision.numero_image("x [📷 1]") == null,
			"pas d'image sans numéro, avec un autre emoji ou au milieu d'une ligne")


func test_texte_de_et_cles() -> void:
	var texte := "# Titre\nTexte\n[📷 2]\n\na = b\n2 = 2 | vrai"
	var lu := FormatRevision.analyser(texte)
	verifier(FormatRevision.texte_de(lu["items"]) == texte, "texteDe(parse(t)) redonne le texte (%s)" % _texte_lisible(FormatRevision.texte_de(lu["items"])))
	var a := Corpus.q("a", "b", 0)
	verifier(FormatRevision.meme_cle(a, Corpus.q("a", "c", 1)), "memeCle : même question")
	verifier(not FormatRevision.meme_cle(a, Corpus.q("x", "b", 0)) and FormatRevision.meme_seconde_cle(a, Corpus.q("x", "b", 0)),
			"memeSecondeCle : même réponse")
	verifier(not FormatRevision.meme_cle(a, Corpus.lecon("a", "b", null, 0)), "une question n'est pas une leçon")
	verifier(FormatRevision.meme_cle(Corpus.lecon("", "", 2, 0), {"kind": "lecon", "titre": "", "texte": "", "image": 2.0}),
			"memeCle : même image (même relue en JSON, 2.0)")
	verifier(not FormatRevision.meme_cle(Corpus.lecon("", "", null, 0), Corpus.lecon("", "", null, 0)), "deux leçons vides ne se reconnaissent pas")


func test_noms_de_fichiers() -> void:
	var r := NomsFichiers.analyser_nom("1-Les volcans.revision.txt")
	verifier(r.get("maison") == 1 and r.get("nom") == "Les volcans" and r.get("type") == "revision" and r.get("base") == "1-Les volcans",
			"révision : %s" % r)
	r = NomsFichiers.analyser_nom("2-Mots invariables.mots.txt")
	verifier(r.get("maison") == 2 and r.get("nom") == "Mots invariables" and r.get("type") == "mots", "mots : %s" % r)
	r = NomsFichiers.analyser_nom("3-Anglais animaux.langue-en-fr.txt")
	verifier(r.get("maison") == 3 and r.get("type") == "langue" and r.get("langue_de") == "en" and r.get("langue_vers") == "fr",
			"langue : %s" % r)
	r = NomsFichiers.analyser_nom("5-Les 3.5 fractions.mots.txt")
	verifier(r.get("nom") == "Les 3.5 fractions", "un point dans le nom : %s" % r)
	r = NomsFichiers.analyser_nom("4-Été.REVISION.TXT")
	verifier(r.get("type") == "revision" and r.get("nom") == "Été", "suffixe en majuscules accepté : %s" % r)
	for mauvais in ["6-Trop loin.mots.txt", "0-Zéro.mots.txt", "Volcans.revision.txt", "1-.mots.txt",
			"1-Volcans.txt", "1-Volcans.revision.md", "1-Anglais.langue-en.txt", "1-Anglais.langue-en-it.txt", "12-Douze.mots.txt"]:
		var lu := NomsFichiers.analyser_nom(mauvais)
		verifier(lu.has("erreur") and (lu["erreur"] as String).contains(mauvais), "« %s » refusé avec un message (%s)" % [mauvais, lu])


func test_repartition_des_fichiers() -> void:
	var r := NomsFichiers.repartir(["README.md", ".gitignore", "2-B.mots.txt", "1-Volcans.revision.txt", "1-Autre.mots.txt",
			"1-Volcans/1.jpg", "1-Volcans/2.PNG", "1-Volcans/photo.jpg", "1-Volcans/1.png", "9-X.mots.txt", "notes.txt",
			"3-Sans liste/1.jpg", "1-Volcans/a/3.jpg", "2-b/1.png", "4-Ete.mots.txt", "4-E\u0301te\u0301/1.png"])
	verifier(r["listes"].keys().size() == 3, "trois maisons ont une liste (%s)" % [r["listes"].keys()])
	verifier(r["listes"][1]["chemin"] == "1-Autre.mots.txt", "deux listes pour la maison 1 : la première par ordre alphabétique gagne")
	verifier(r["images"].get(1, {}) == {}, "« 1-Volcans/ » n'est pas le dossier de « 1-Autre » : ses images ne lui vont pas (%s)" % r["images"])
	var messages := "\n".join(PackedStringArray(r["messages"]))
	for attendu in ["« 1-Volcans.revision.txt » est ignoré", "« 9-X.mots.txt » est ignoré", "« notes.txt » est ignoré",
			"« 3-Sans liste »", "« 1-Volcans/a/3.jpg » est ignoré", "« 2-b »"]:
		verifier(messages.contains(attendu), "message pour les parents : %s" % attendu)
	verifier(not messages.contains("README") and not messages.contains("gitignore"), "README et fichiers cachés : sans message")
	verifier(r["images"].get(2, {}) == {1: "2-b/1.png"}, "dossier au nom presque identique (« 2-b » pour « 2-B ») : utilisé, avec un message")
	verifier(r["images"].get(4, {}).size() == 1, "dossier écrit avec des accents combinés (« É » = « E » + accent) : retrouvé")
	r = NomsFichiers.repartir(["1-Volcans.revision.txt", "1-Volcans/1.jpg", "1-Volcans/2.PNG", "1-Volcans/photo.jpg", "1-Volcans/1.png"])
	verifier(r["images"].get(1, {}) == {1: "1-Volcans/1.jpg", 2: "1-Volcans/2.PNG"}, "images numérotées de la liste (%s)" % r["images"])
	messages = "\n".join(PackedStringArray(r["messages"]))
	verifier(messages.contains("« 1-Volcans/photo.jpg » est ignoré") and messages.contains("« 1-Volcans/1.png » est ignoré : l'image 1 est déjà"),
			"image mal nommée ou en double : message (%s)" % messages)


func test_liste_avec_images_manquantes() -> void:
	var liste := {"type": "revision", "langue_de": "", "langue_vers": ""}
	var lu := StockageListes.analyser_liste(liste, "# A\n[📷 1]\n\n# B\n[📷 2]", {1: "user://x.jpg"})
	verifier(lu["errors"] == ["Image 2 introuvable : ajoute-la avec « 📷 »"], "image 2 introuvable (lireSaisie) : %s" % [lu["errors"]])
	lu = StockageListes.analyser_liste(liste, "\n\n", {})
	verifier(lu["errors"] == ["Rien de détecté"], "texte vide : « Rien de détecté » (checkCards)")


func test_aides_de_l_editeur() -> void:
	# imageChoisie() : le marqueur remplace l'image du bloc, ou crée un bloc à la fin.
	var texte := "# Volcan\nLa lave.\n[📷 1]\n\nq = r"
	verifier(FormatRevision.inserer_image(texte, 0, 2) == "# Volcan\nLa lave.\n[📷 2]\n\nq = r", "image remplacée dans le bloc 0")
	verifier(FormatRevision.inserer_image(texte, -1, 3) == "# Volcan\nLa lave.\n[📷 1]\n\nq = r\n\n[📷 3]", "bloc image ajouté à la fin")
	verifier(FormatRevision.inserer_image("", -1, 1) == "[📷 1]", "texte vide : un bloc image")
	verifier(FormatRevision.inserer_image("  a ’b’ \n\n\n\nc", 1, 4) == "a 'b'\n\nc\n[📷 4]", "texte réécrit depuis ses blocs, comme le web")
	verifier(FormatRevision.prochain_numero_image({}) == 1 and FormatRevision.prochain_numero_image({1: "a", 4: "b"}) == 5, "numéro suivant")
	# apercu()
	var a := FormatRevision.apercu(FormatRevision.analyser("# Titre\nun deux trois quatre cinq six sept huit neuf dix onze\n\na = b\nc = d\n\n[📷 2]")["items"])
	verifier(a["entete"] == "2 questions · 2 leçons", "en-tête de l'aperçu : %s" % a["entete"])
	verifier(a["lignes"].size() == 3, "une ligne par bloc")
	verifier(a["lignes"][0]["texte"] == "un deux trois quatre cinq six sept huit neuf dix…" and a["lignes"][0]["icone"] == "📖", "leçon : 10 mots puis …")
	verifier(a["lignes"][1]["texte"] == "2 questions · a" and a["lignes"][1]["icone"] == "❓", "bloc de questions")
	verifier(a["lignes"][2]["texte"] == "Image seule" and a["lignes"][2]["icone"] == "🖼️", "image seule")
	verifier(FormatRevision.apercu([])["entete"] == "0 question · 0 leçon", "aperçu vide")
	# swapLangs() et renderLangLabel()
	verifier(FormatLangue.inverser("cat = le chat\nx | y = z\nseul\na = b = c") == "le chat = cat\ny = z | x\nseul\na = b = c", "lignes inversées")
	verifier(FormatLangue.consigne("en", "fr") == "Une ligne par mot : 🇬🇧 mot en anglais = 🇫🇷 mot en français", "consigne de langue")


func test_consigne_pour_ia_mot_pour_mot() -> void:
	var js := FileAccess.get_file_as_string("res://tests/reference_js/revision.js")
	var debut := js.find("const prompt = `") + "const prompt = `".length()
	var fin := js.find("`;", debut)
	verifier(debut > 20 and FormatRevision.CONSIGNE == js.substr(debut, fin - debut), "copierConsigne() : même texte que l'app web")
