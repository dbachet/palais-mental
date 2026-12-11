extends RefCounted
## Les textes de test des parseurs de listes, partagés par tests/test_listes_parseurs.gd
## (résultats attendus écrits à la main d'après le JS) et tests/test_listes_node.gd (mêmes
## textes passés au JS d'origine par node). Pas de class_name : tests/ n'est pas exporté.


static func q(question: String, reponse: String, bloc: int) -> Dictionary:
	return {"q": question, "a": reponse, "bloc": bloc}


static func lecon(titre: String, texte: String, image: Variant, bloc: int) -> Dictionary:
	return {"kind": "lecon", "titre": titre, "texte": texte, "image": image, "bloc": bloc}


const PLUSIEURS_EGAL := "plusieurs « = ». Sépare la question et la réponse par un seul « | »"
const PLUSIEURS_BARRE := "plusieurs « | ». Sépare la question et la réponse par un seul « | »"
const IMAGE_DANS_LECON := "une image va dans une leçon. Ajoute un titre « # … » au bloc, ou sépare l'image par une ligne vide"


## [texte, éléments attendus, erreurs attendues] pour FormatRevision.analyser() (parse() du JS).
static func revision() -> Array:
	return [
		["# Titre\nLigne un\nLigne deux", [lecon("Titre", "Ligne un\nLigne deux", null, 0)], []],
		["a = b\nc = d", [q("a", "b", 0), q("c", "d", 0)], []],
		["2 + 2 = ? | 4", [q("2 + 2 = ?", "4", 0)], []],
		["a = b = c", [], ["Ligne 1 : " + PLUSIEURS_EGAL]],
		["a | b | c", [], ["Ligne 1 : " + PLUSIEURS_BARRE]],
		["a =\n= b", [], ["Ligne 1 : question ou réponse vide", "Ligne 2 : question ou réponse vide"]],
		["Juste du texte", [lecon("", "Juste du texte", null, 0)], []],
		# « [ » ailleurs qu'en début de ligne : comme l'app web (les propositions entre crochets, ajout du
		# jeu 3D, ne commencent que par une ligne « [ … » : tests/test_types_exercices.gd).
		["x = [b, c]", [q("x", "[b, c]", 0)], []],
		["Note [a, b] texte\nsuite", [lecon("", "Note [a, b] texte\nsuite", null, 0)], []],
		["# Volcans\n[📷 3]\nTexte", [lecon("Volcans", "Texte", 3, 0)], []],
		["[📷 2]", [lecon("", "", 2, 0)], []],
		["# T\n[📷 1]\n[📷 2]", [lecon("T", "", 1, 0)], ["Ligne 3 : une seule image par leçon"]],
		["[📷 1]\nq = r", [q("q", "r", 0)], ["Ligne 1 : " + IMAGE_DANS_LECON]],
		["a = b\n\n\n\nc = d", [q("a", "b", 0), q("c", "d", 1)], []],
		["a = b\r\nc = d\r\n", [q("a", "b", 0), q("c", "d", 0)], []],
		["# L’été\nC’est chaud", [lecon("L'été", "C'est chaud", null, 0)], []],
		["  a   =   b   c  ", [q("a", "b c", 0)], []],
		["##   Titre", [lecon("Titre", "", null, 0)], []],
		["#", [lecon("", "", null, 0)], []],
		["a = b\nTexte libre", [lecon("", "a = b\nTexte libre", null, 0)], []],
		["[📷12]", [lecon("", "", 12, 0)], []],
		["[📷 1 ]", [lecon("", "[📷 1 ]", null, 0)], []],
		["x　　y = z ", [q("x y", "z", 0)], []],
		["", [], []],
		["\n\n  \n\t", [], []],
		["# Titre\na = b", [lecon("Titre", "a = b", null, 0)], []],
		["q `ok` ´x´ = r", [q("q 'ok' 'x'", "r", 0)], []],
		["[📷 0]", [lecon("", "", 0, 0)], []],
		["a = b\n[📷 1]\n\n# T\n[📷 1]", [q("a", "b", 0), lecon("T", "", 1, 1)], ["Ligne 2 : " + IMAGE_DANS_LECON]],
		["Ligne 1\n# pas un titre", [lecon("", "Ligne 1\n# pas un titre", null, 0)], []],
		["a|b", [q("a", "b", 0)], []],
		["a = b | c", [q("a = b", "c", 0)], []],
		["﻿# Titre BOM", [lecon("Titre BOM", "", null, 0)], []],
		["# Un\ntexte\n\n# Deux\n\nq1 = r1\nq2 | r2\n\nfin", [lecon("Un", "texte", null, 0), lecon("Deux", "", null, 1),
				q("q1", "r1", 2), q("q2", "r2", 2), lecon("", "fin", null, 3)], []],
		["a = b\nc\n\nd = e = f\ng | h", [lecon("", "a = b\nc", null, 0), q("g", "h", 1)], ["Ligne 4 : " + PLUSIEURS_EGAL]],
		["   \r\n# Titre\r\n[📷 007]\r\nTexte\r\n", [lecon("Titre", "Texte", 7, 0)], []],
		["Le mot ‘chat’ ′ ʼ", [lecon("", "Le mot 'chat' ' '", null, 0)], []],
	]


## [texte, mots attendus] pour FormatMots.decouper() (split(/[\n,]+/) du JS).
static func mots() -> Array:
	return [
		["beaucoup, toujours\nparfois", ["beaucoup", "toujours", "parfois"]],
		["a,,b\n\n,c", ["a", "b", "c"]],
		["aujourd’hui", ["aujourd'hui"]],
		["  mot  \r\n autre ", ["mot", "autre"]],
		["", []],
		["a, a", ["a", "a"]],
		[" un ,　deux", ["un", "deux"]],
		["peut-être , c'est-à-dire", ["peut-être", "c'est-à-dire"]],
	]


## [texte, langue montrée, langue à écrire, paires attendues [de, vers], erreurs attendues]
## pour FormatLangue.analyser() (parseCards() puis readLangInput() et checkCards()).
static func langue() -> Array:
	return [
		["cat = le chat\ndog = le chien", "en", "fr", [["cat", "le chat"], ["dog", "le chien"]], []],
		["cat", "en", "fr", [], ["Ligne 1 : il manque le « = » entre la question et la réponse"]],
		["a = b = c", "en", "fr", [], ["Ligne 1 : " + PLUSIEURS_EGAL]],
		[" = b", "en", "fr", [], ["Ligne 1 : question ou réponse vide"]],
		["cat = chat\nkitten = chat", "en", "fr", [["cat", "chat"], ["kitten", "chat"]], ["« chat » est écrit deux fois comme traduction"]],
		["cat = chat", "en", "en", [["cat", "chat"]], ["Choisis deux langues différentes"]],
		["", "en", "fr", [], ["Rien de détecté"]],
		["x | y = z", "es", "fr", [["x", "y = z"]], []],
		["dog = le chien\r\n\r\ncat\r\n", "en", "fr", [["dog", "le chien"]], ["Ligne 3 : il manque le « = » entre la question et la réponse"]],
		["bird = l’oiseau\n  the   cow  =  la   vache ", "en", "fr", [["bird", "l'oiseau"], ["the cow", "la vache"]], []],
		["a | b | c\nd =", "de", "fr", [], ["Ligne 1 : " + PLUSIEURS_BARRE, "Ligne 2 : question ou réponse vide"]],
		["a = b\na = b", "fr", "fr", [["a", "b"], ["a", "b"]], ["Choisis deux langues différentes", "« b » est écrit deux fois comme traduction"]],
	]


## [texte avant, texte après] : les anciens éléments retrouvés dans le nouveau texte (updateCardList()).
static func associations() -> Array:
	return [
		["a = 1\nb = 2", "b = 2\na = 1"],
		["Capitale de la Frnace ? = Paris", "Capitale de la France ? = Paris"],
		["# Titre\nancien texte", "# Titre\nnouveau texte"],
		["# Ancien titre\nmême texte", "# Nouveau titre\nmême texte"],
		["a = 1\n\n# T\nx", "z = 9\n\n# U\ny"],
		["a = 1", "a = 1\nb = 2"],
		["a = 1\nb = 2\nc = 3", "c = 3\nd = 4"],
		["[📷 1]\n\n# T\ntexte", "# Autre\n[📷 1]\n\n# T\nautre"],
		["q = r\nq = s", "q = s\nq = r"],
		["# L\ntexte\n\nq = r", "q = r\n\n# L\ntexte"],
	]


## Paires d'éléments pour memeCle() et memeSecondeCle().
static func cles() -> Array:
	return [
		[q("a", "b", 0), q("a", "c", 0)],
		[q("a", "b", 0), q("x", "b", 0)],
		[q("a", "b", 0), lecon("a", "b", null, 0)],
		[lecon("T", "x", null, 0), lecon("T", "y", null, 0)],
		[lecon("", "x", null, 0), lecon("", "x", null, 0)],
		[lecon("", "", 2, 0), lecon("", "", 2, 0)],
		[lecon("", "", null, 0), lecon("", "", null, 0)],
		[lecon("", "", 0, 0), lecon("", "", 0, 0)],
		[lecon("A", "x", 1, 0), lecon("B", "y", 2, 0)],
	]
