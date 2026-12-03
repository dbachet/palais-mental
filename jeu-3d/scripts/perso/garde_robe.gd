class_name GardeRobe
extends RefCounted
## La garde-robe de l'atelier (étape 6) : catalogue (donnees/garde_robe.cfg) et tenue portée.
## Tout est gratuit (décision de Damien, 2 déc. 2026) : plus de prix ni d'achat. La tenue est dans
## la Sauvegarde (clé « garde_robe »).
##
## Une tenue est un dictionnaire (identifiants du catalogue) :
##   { "haut": "tunique", "bas": "pantalon", "chaussures": "bottines", "coiffure": "chignons",
##     "accessoires": ["noeud", …],                                (8 au plus)
##     "couleurs": { "haut": "rose", "bas": …, "chaussures": …,    (palette)
##                   "cheveux": "chatain",                          (couleurs des cheveux)
##                   "noeud": "rose", … },                          (palette, par accessoire)
##     "motifs": { "haut": "" ou id, "bas": "" ou id },            (pièces cousues, lot 3 ; couleur du
##                                                                  motif : couleurs « motif_haut », « motif_bas »)
##     "peau": "claire",
##     "tete": "ronde",                                             (forme de la tête, retour iPad)
##     "maquillage": { "fard": "" ou id, "blush": id, "levres": "" ou id, "paillettes": bool } }
## Catégories : couleur, cheveux, peau, haut, bas, chaussures,
## tenue, coiffure, accessoire, fard, blush, levres, paillettes, tete (forme de la tête), motif.
## Lot 3 : les nouvelles pièces (robe, jupe, salopette…) n'ont que de nouveaux identifiants, et
## « motifs » est une clé de plus : une ancienne sauvegarde se relit telle quelle (schéma 7).

const FICHIER := "res://donnees/garde_robe.cfg"
## Catégorie -> [section, clé] du fichier.
const SECTIONS := {
	"couleur": ["palette", "couleurs"], "cheveux": ["cheveux", "couleurs"], "peau": ["peau", "teintes"],
	"haut": ["vetements", "hauts"], "bas": ["vetements", "bas"], "chaussures": ["vetements", "chaussures"],
	"tenue": ["vetements", "tenues"], "coiffure": ["coiffures", "liste"], "accessoire": ["accessoires", "liste"],
	"fard": ["maquillage", "fards"], "blush": ["maquillage", "blush"], "levres": ["maquillage", "levres"],
	"paillettes": ["maquillage", "paillettes"], "tete": ["visage", "formes"], "motif": ["motifs", "liste"],
}
## Les parties qui peuvent avoir un motif (pièces cousues seulement).
const PARTIES_MOTIF: PackedStringArray = ["haut", "bas"]
## Couleur de motif par défaut (palette).
const COULEUR_MOTIF := "nuage"

static var _catalogue := {}
static var _depart := {}


## L'autoload Sauvegarde, cherché dans l'arbre (et non par son nom global : les scripts lancés
## avec -s, comme outils/portrait.gd, sont compilés avant que les autoloads existent).
static func sauvegarde() -> Node:
	var arbre := Engine.get_main_loop() as SceneTree
	return arbre.root.get_node_or_null("Sauvegarde") if arbre else null


static func catalogue() -> Dictionary:
	if _catalogue.is_empty():
		var cfg := ConfigFile.new()
		if cfg.load(FICHIER) != OK:
			push_warning("Garde-robe illisible : %s" % FICHIER)
			return {}
		for categorie: String in SECTIONS:
			var s: Array = SECTIONS[categorie]
			_catalogue[categorie] = cfg.get_value(s[0], s[1], [])
		_depart = cfg.get_value("depart", "tenue", {})
	return _catalogue


static func liste(categorie: String) -> Array:
	return catalogue().get(categorie, [])


static func element(categorie: String, id: String) -> Dictionary:
	for e: Dictionary in liste(categorie):
		if str(e.get("id", "")) == id:
			return e
	return {}


static func existe(categorie: String, id: String) -> bool:
	return not element(categorie, id).is_empty()


static func cle(categorie: String, id: String) -> String:
	return "%s:%s" % [categorie, id]


## Tout est gratuit (décision de Damien, 2 déc. 2026) : chaque élément du catalogue est à elle.
## Les achats d'avant (« garde_robe.achats » de la sauvegarde) sont gardés tels quels, sans effet.
static func possede(categorie: String, id: String) -> bool:
	return existe(categorie, id)


# ---------------------------------------------------------------------------------------
# Tenues
# ---------------------------------------------------------------------------------------

static func tenue_defaut() -> Dictionary:
	catalogue()
	return tenue_propre(_depart.duplicate(true))


## La tenue gardée (Sauvegarde), portée partout.
static func tenue_portee() -> Dictionary:
	return tenue_propre(sauvegarde().tenue() if sauvegarde() else {})


## Une tenue complète et valide : chaque valeur inconnue (ancien fichier, catalogue modifié)
## reprend celle de départ.
static func tenue_propre(t: Variant) -> Dictionary:
	catalogue()
	var lue: Dictionary = t if t is Dictionary else {}
	var depart: Dictionary = _depart
	var r := {}
	for categorie in ["haut", "bas", "chaussures", "coiffure", "peau", "tete"]:
		var v := str(lue.get(categorie, ""))
		r[categorie] = v if existe(categorie, v) else str(depart.get(categorie, ""))
	# Une tenue d'avant les formes de tête (sans « tete ») : la tête ronde d'origine.
	if not existe("tete", r["tete"]):
		r["tete"] = "ronde"
	var acc: Array = []
	for a in lue.get("accessoires", []):
		if existe("accessoire", str(a)) and not acc.has(str(a)) and acc.size() < Accessoires.MAXIMUM:
			acc.append(str(a))
	r["accessoires"] = acc
	var couleurs := {}
	var lues: Dictionary = lue.get("couleurs", {}) if lue.get("couleurs") is Dictionary else {}
	for partie in ["haut", "bas", "chaussures"]:
		var v := str(lues.get(partie, ""))
		couleurs[partie] = v if existe("couleur", v) else str(depart["couleurs"].get(partie, "rose"))
	var motifs := {}
	var motifs_lus: Dictionary = lue.get("motifs", {}) if lue.get("motifs") is Dictionary else {}
	for partie in PARTIES_MOTIF:
		var m := str(motifs_lus.get(partie, ""))
		motifs[partie] = m if existe("motif", m) else ""
		var cm := str(lues.get("motif_" + partie, ""))
		couleurs["motif_" + partie] = cm if existe("couleur", cm) else COULEUR_MOTIF
	r["motifs"] = motifs
	var ch := str(lues.get("cheveux", ""))
	couleurs["cheveux"] = ch if existe("cheveux", ch) else str(depart["couleurs"].get("cheveux", "chatain"))
	for a: String in acc:
		var v := str(lues.get(a, ""))
		couleurs[a] = v if existe("couleur", v) else str(element("accessoire", a).get("couleur", "rose"))
	r["couleurs"] = couleurs
	var mq: Dictionary = lue.get("maquillage", {}) if lue.get("maquillage") is Dictionary else {}
	var md: Dictionary = depart.get("maquillage", {})
	var fard := str(mq.get("fard", ""))
	var levres := str(mq.get("levres", ""))
	var blush := str(mq.get("blush", ""))
	r["maquillage"] = {
		"fard": fard if existe("fard", fard) else "",
		"blush": blush if existe("blush", blush) else str(md.get("blush", "leger")),
		"levres": levres if existe("levres", levres) else "",
		"paillettes": bool(mq.get("paillettes", false)),
	}
	return r


## La tenue `t` avec les pièces et les couleurs de la tenue complète `id`.
static func avec_tenue_complete(t: Dictionary, id: String) -> Dictionary:
	var r := tenue_propre(t)
	var e := element("tenue", id)
	if e.is_empty():
		return r
	for emplacement in PersonnageQuaternius.EMPLACEMENTS:
		r[emplacement] = str(e[emplacement])
	for partie: String in e.get("couleurs", {}):
		r["couleurs"][partie] = str(e["couleurs"][partie])
	# Les motifs de la tenue (uni si elle n'en a pas).
	var motifs: Dictionary = e.get("motifs", {})
	for partie in PARTIES_MOTIF:
		r["motifs"][partie] = str(motifs.get(partie, ""))
		if not e.get("couleurs", {}).has("motif_" + partie):
			r["couleurs"]["motif_" + partie] = COULEUR_MOTIF
	return tenue_propre(r)


## Vrai si le haut `id` est une robe (le bas ne se voit pas).
static func est_robe(id: String) -> bool:
	var source := str(element("haut", id).get("source", ""))
	return Couture.existe(source) and bool(Couture.PIECES[source].get("robe", false))


## Vrai si la pièce `id` de l'emplacement est cousue par code (elle peut avoir un motif).
static func est_cousue(emplacement: String, id: String) -> bool:
	return Couture.existe(str(element(emplacement, id).get("source", "")))


## Tout ce que la tenue utilise : [[catégorie, id], …].
static func elements_de(t: Dictionary) -> Array:
	var r: Array = []
	for categorie in ["haut", "bas", "chaussures", "coiffure", "peau", "tete"]:
		r.append([categorie, str(t[categorie])])
	for a in t["accessoires"]:
		r.append(["accessoire", str(a)])
	for partie: String in t.get("motifs", {}):
		if str(t["motifs"][partie]) != "":
			r.append(["motif", str(t["motifs"][partie])])
	for partie: String in t["couleurs"]:
		r.append(["cheveux" if partie == "cheveux" else "couleur", str(t["couleurs"][partie])])
	var mq: Dictionary = t["maquillage"]
	if mq["fard"] != "":
		r.append(["fard", str(mq["fard"])])
	if mq["levres"] != "":
		r.append(["levres", str(mq["levres"])])
	r.append(["blush", str(mq["blush"])])
	if mq["paillettes"]:
		r.append(["paillettes", "paillettes"])
	return r


static func couleur(categorie: String, id: String, defaut := Color.WHITE) -> Color:
	var c = element(categorie, id).get("couleur")
	return c if c is Color else defaut


## Habille le personnage avec la tenue `t` (essai à l'atelier, ou tenue gardée).
static func appliquer(p: PersonnageQuaternius, t: Dictionary) -> void:
	if p == null or p.squelette == null:
		return
	var tenue := tenue_propre(t)
	for emplacement in PersonnageQuaternius.EMPLACEMENTS:
		var source := str(element(emplacement, tenue[emplacement]).get("source", "paysanne"))
		if p.pieces.get(emplacement) != source:
			p.definir_piece(emplacement, source)
	if p.coiffure != tenue["coiffure"]:
		p.definir_coiffure(tenue["coiffure"])
	if p.forme_tete != tenue["tete"]:
		p.definir_forme_tete(tenue["tete"])
	for partie in ["haut", "bas", "chaussures"]:
		p.definir_couleur(partie, couleur("couleur", tenue["couleurs"][partie]))
	for partie in PARTIES_MOTIF:
		p.definir_motif(partie, tenue["motifs"][partie], couleur("couleur", tenue["couleurs"]["motif_" + partie]))
	p.definir_couleur("cheveux", couleur("cheveux", tenue["couleurs"]["cheveux"]))
	p.definir_couleur("peau", couleur("peau", tenue["peau"]))
	var acc: Array = []
	for a: String in tenue["accessoires"]:
		acc.append([a, couleur("couleur", tenue["couleurs"][a])])
	if acc != p.accessoires:
		p.definir_accessoires(acc)
	var mq: Dictionary = tenue["maquillage"]
	p.definir_maquillage({
		"fard": couleur("fard", mq["fard"]) if mq["fard"] != "" else null,
		"blush": float(element("blush", mq["blush"]).get("force", 0.35)),
		"levres": couleur("levres", mq["levres"]) if mq["levres"] != "" else null,
		"paillettes": mq["paillettes"],
	})
