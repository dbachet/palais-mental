class_name Icones
extends RefCounted
## Les icônes de l'interface, sans emoji : sur l'iPad, Godot n'affiche pas les emoji de façon sûre
## (le bouton ⚙ était un rond blanc vide). Toutes sont blanches et prennent la couleur du bouton
## (icon_*_color) ou de leur TextureRect (modulate).
## - Kenney Mobile Controls (CC0, assets/kenney/mobile-controls/) : rouage, coche, croix,
##   flèche qui tourne, haut-parleur ;
## - dessinées ici, en formes simples (champs de distance, bords lissés) : appareil photo, image,
##   crayon, globe, livre, échanger, effacer, question ; lune et soleil (lot 7 : « Nuit » / « Jour ») ;
##   robe et fauteuil (lot 8 : les enseignes des magasins) ; cloche, loupe, patte, graine, noisette,
##   hamster, badge et flèche (lot 12 : l'école et l'enquête).
##
##   bouton.icon = Icones.texture("appareil_photo")

const KENNEY := {
	"rouage": "res://assets/kenney/mobile-controls/icon_cog.png",
	"coche": "res://assets/kenney/mobile-controls/icon_checkmark.png",
	"croix": "res://assets/kenney/mobile-controls/icon_cross.png",
	"actualiser": "res://assets/kenney/mobile-controls/icon_arrow_rotate.png",
	"son": "res://assets/kenney/mobile-controls/icon_sound.png",
}
const DESSINEES := ["appareil_photo", "image", "crayon", "globe", "livre", "echanger", "effacer", "question", "lune", "soleil",
		"robe", "fauteuil", "cloche", "loupe", "patte", "graine", "noisette", "hamster", "badge", "fleche"]
## Pictogramme de chaque type de liste (au lieu de 📖 ✏️ 🌍).
const PAR_TYPE := {"revision": "livre", "mots": "crayon", "langue": "globe"}
## Côté des icônes dessinées, en pixels (comme les icônes Kenney « Large »).
const COTE := 96

static var _cache := {}


static func existe(nom: String) -> bool:
	return KENNEY.has(nom) or nom in DESSINEES


static func texture(nom: String) -> Texture2D:
	if _cache.has(nom):
		return _cache[nom]
	var t: Texture2D = null
	if KENNEY.has(nom):
		t = load(KENNEY[nom])
	elif nom in DESSINEES:
		t = ImageTexture.create_from_image(dessiner(nom))
	else:
		push_warning("Icône inconnue : %s" % nom)
	_cache[nom] = t
	return t


## Pose une icône sur un bouton, à `cote` unités d'interface, dans la couleur `couleur`.
static func poser(bouton: Button, nom: String, cote := 34, couleur := StyleParents.COULEUR_TEXTE) -> void:
	bouton.icon = texture(nom)
	bouton.add_theme_constant_override("icon_max_width", cote)
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		bouton.add_theme_color_override(etat, couleur)
	bouton.add_theme_color_override("icon_disabled_color", Color(couleur, 0.35))


## Une petite image d'icône (dans une rangée de texte).
static func image(nom: String, cote := 30, couleur := StyleParents.COULEUR_TEXTE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture(nom)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(cote, cote)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = couleur
	return r


# --- Dessin --------------------------------------------------------------------------------
# Chaque icône est une fonction de distance signée sur une grille de 96 × 96 (négative dedans) ;
# la couverture d'un pixel est clamp(0,5 - d), ce qui lisse les bords.

static func dessiner(nom: String) -> Image:
	var forme: Callable = Callable(Icones, "_" + nom)
	var image := Image.create(COTE, COTE, false, Image.FORMAT_RGBA8)
	for y in COTE:
		for x in COTE:
			var d: float = forme.call(Vector2(x + 0.5, y + 0.5))
			image.set_pixel(x, y, Color(1, 1, 1, clampf(0.5 - d, 0.0, 1.0)))
	return image


static func _cercle(p: Vector2, c: Vector2, r: float) -> float:
	return p.distance_to(c) - r


static func _anneau(p: Vector2, c: Vector2, r: float, epaisseur: float) -> float:
	return absf(p.distance_to(c) - r) - epaisseur * 0.5


## Rectangle arrondi : du coin (x0, y0) au coin (x1, y1), rayon des coins r.
static func _boite(p: Vector2, x0: float, y0: float, x1: float, y1: float, r: float) -> float:
	var c := Vector2(x0 + x1, y0 + y1) * 0.5
	var demi := Vector2(x1 - x0, y1 - y0) * 0.5 - Vector2(r, r)
	var q := (p - c).abs() - demi
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Trait d'épaisseur `e` (bouts arrondis).
static func _trait(p: Vector2, a: Vector2, b: Vector2, e: float) -> float:
	return _segment(p, a, b) - e * 0.5


static func _polygone(p: Vector2, points: PackedVector2Array) -> float:
	var d := INF
	var dedans := false
	var j := points.size() - 1
	for i in points.size():
		var a := points[i]
		var b := points[j]
		d = minf(d, _segment(p, a, b))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			dedans = not dedans
		j = i
	return -d if dedans else d


## Ellipse de centre c et de demi-axes (a, b) : distance approchée, suffisante pour un trait.
static func _ellipse(p: Vector2, c: Vector2, a: float, b: float) -> float:
	var q := (p - c) / Vector2(a, b)
	return (q.length() - 1.0) * minf(a, b)


# Appareil photo : boîtier arrondi, bosse du viseur, objectif (anneau et centre).
static func _appareil_photo(p: Vector2) -> float:
	var corps := minf(_boite(p, 8, 28, 88, 80, 12), _boite(p, 32, 16, 62, 34, 6))
	var objectif := _cercle(p, Vector2(48, 54), 19)
	var d := maxf(corps, -objectif)
	d = minf(d, _cercle(p, Vector2(48, 54), 11))
	return maxf(d, -_cercle(p, Vector2(74, 40), 4))


# Image : cadre, montagnes et soleil.
static func _image(p: Vector2) -> float:
	var cadre := absf(_boite(p, 10, 16, 86, 80, 10)) - 3.5
	var montagnes := _polygone(p, PackedVector2Array([Vector2(16, 74), Vector2(40, 42), Vector2(54, 60), Vector2(64, 50), Vector2(80, 74)]))
	return minf(minf(cadre, montagnes), _cercle(p, Vector2(66, 32), 7))


# Crayon penché : corps, bague, pointe.
static func _crayon(p: Vector2) -> float:
	var axe := Vector2(1, -1).normalized()
	var normale := Vector2(axe.y * -1.0, axe.x) # perpendiculaire
	var bas := Vector2(16, 80)
	var point := func(le_long: float, en_travers: float) -> Vector2: return bas + axe * le_long + normale * en_travers
	var pointe := _polygone(p, PackedVector2Array([point.call(0, 0), point.call(20, -10), point.call(20, 10)]))
	var corps := _polygone(p, PackedVector2Array([point.call(24, -10), point.call(70, -10), point.call(70, 10), point.call(24, 10)]))
	var bague := _polygone(p, PackedVector2Array([point.call(75, -10), point.call(86, -10), point.call(86, 10), point.call(75, 10)]))
	return minf(minf(pointe, corps), bague)


# Globe : cercle, méridien en ellipse, équateur et deux parallèles.
static func _globe(p: Vector2) -> float:
	var c := Vector2(48, 48)
	var d := _anneau(p, c, 36, 6)
	d = minf(d, absf(_ellipse(p, c, 15, 36)) - 2.5)
	d = minf(d, _trait(p, Vector2(13, 48), Vector2(83, 48), 5))
	d = minf(d, maxf(_trait(p, Vector2(10, 30), Vector2(86, 30), 4.5), _cercle(p, c, 36)))
	d = minf(d, maxf(_trait(p, Vector2(10, 66), Vector2(86, 66), 4.5), _cercle(p, c, 36)))
	return d


# Livre ouvert : deux pages inclinées, séparées par la reliure.
static func _livre(p: Vector2) -> float:
	var gauche := _polygone(p, PackedVector2Array([Vector2(8, 22), Vector2(44, 28), Vector2(44, 80), Vector2(8, 72)]))
	var droite := _polygone(p, PackedVector2Array([Vector2(52, 28), Vector2(88, 22), Vector2(88, 72), Vector2(52, 80)]))
	var lignes := INF
	for i in 3:
		var y := 40.0 + i * 11.0
		lignes = minf(lignes, _trait(p, Vector2(16, y - 2), Vector2(37, y + 2), 3.5))
		lignes = minf(lignes, _trait(p, Vector2(59, y + 2), Vector2(80, y - 2), 3.5))
	return maxf(minf(gauche, droite), -lignes)


# Échanger (⇄) : une flèche vers la droite en haut, une vers la gauche en bas.
static func _echanger(p: Vector2) -> float:
	var haut := minf(_trait(p, Vector2(14, 34), Vector2(70, 34), 7),
			_polygone(p, PackedVector2Array([Vector2(66, 20), Vector2(86, 34), Vector2(66, 48)])))
	var bas := minf(_trait(p, Vector2(26, 62), Vector2(82, 62), 7),
			_polygone(p, PackedVector2Array([Vector2(30, 48), Vector2(10, 62), Vector2(30, 76)])))
	return minf(haut, bas)


# Effacer (⌫) : étiquette pointée vers la gauche, avec une croix.
static func _effacer(p: Vector2) -> float:
	var contour := absf(_polygone(p, PackedVector2Array([Vector2(32, 20), Vector2(86, 20), Vector2(86, 76), Vector2(32, 76), Vector2(8, 48)]))) - 3.5
	var croix := minf(_trait(p, Vector2(46, 36), Vector2(70, 60), 7), _trait(p, Vector2(70, 36), Vector2(46, 60), 7))
	return minf(contour, croix)


# Question : un point d'interrogation dans un rond plein (évidé).
static func _question(p: Vector2) -> float:
	var c := Vector2(48, 48)
	var crochet := maxf(_anneau(p, Vector2(48, 38), 13, 8), -_polygone(p, PackedVector2Array([Vector2(48, 38), Vector2(20, 50), Vector2(20, 70), Vector2(48, 70)])))
	var signe := minf(crochet, minf(_trait(p, Vector2(48, 51), Vector2(48, 58), 8), _cercle(p, Vector2(48, 70), 5)))
	return maxf(_cercle(p, c, 40), -signe)


# Lune (lot 7, « Nuit ») : un croissant bien rond (un disque moins un disque décalé) et deux petites étoiles.
static func _lune(p: Vector2) -> float:
	var croissant := maxf(_cercle(p, Vector2(44, 50), 34), -_cercle(p, Vector2(62, 38), 28))
	var etoiles := minf(_cercle(p, Vector2(78, 70), 5), _cercle(p, Vector2(70, 84), 3.5))
	return minf(croissant, etoiles)


# Soleil (lot 7, « Jour ») : un disque et huit rayons arrondis.
static func _soleil(p: Vector2) -> float:
	var c := Vector2(48, 48)
	var d := _cercle(p, c, 20)
	for k in 8:
		var a := TAU * k / 8.0
		var u := Vector2(cos(a), sin(a))
		d = minf(d, _trait(p, c + u * 29, c + u * 40, 8))
	return d


# Robe (lot 8, enseigne de la Boutique d'habits) : un corsage, une taille fine, une jupe évasée et deux
# petites manches bouffantes.
static func _robe(p: Vector2) -> float:
	var corsage := _polygone(p, PackedVector2Array([Vector2(36, 16), Vector2(60, 16), Vector2(56, 44), Vector2(40, 44)]))
	var jupe := _polygone(p, PackedVector2Array([Vector2(40, 42), Vector2(56, 42), Vector2(78, 82), Vector2(18, 82)]))
	var ourlet := _ellipse(p, Vector2(48, 82), 30, 6)
	var manches := minf(_cercle(p, Vector2(31, 22), 8), _cercle(p, Vector2(65, 22), 8))
	var robe := minf(minf(corsage, jupe), minf(ourlet, manches))
	# L'encolure, creusée en rond.
	return maxf(robe, -_cercle(p, Vector2(48, 13), 7))


# Fauteuil (lot 8, enseigne du Magasin de meubles) : un dossier arrondi, deux accoudoirs, l'assise et
# deux petits pieds.
static func _fauteuil(p: Vector2) -> float:
	var dossier := _boite(p, 26, 14, 70, 56, 12)
	var accoudoirs := minf(_boite(p, 12, 40, 30, 74, 8), _boite(p, 66, 40, 84, 74, 8))
	var assise := _boite(p, 22, 54, 74, 74, 6)
	var pieds := minf(_boite(p, 18, 72, 28, 86, 3), _boite(p, 68, 72, 78, 86, 3))
	# Un liseré entre le dossier et l'assise, pour qu'on lise bien la forme.
	var corps := minf(minf(dossier, accoudoirs), assise)
	corps = maxf(corps, -_boite(p, 32, 51, 64, 55, 1))
	return minf(corps, pieds)


# Cloche (lot 12, plaque de l'école) : une cloche évasée, son anneau et son battant.
static func _cloche(p: Vector2) -> float:
	var corps := _polygone(p, PackedVector2Array([Vector2(34, 30), Vector2(62, 30), Vector2(70, 62), Vector2(80, 72),
			Vector2(16, 72), Vector2(26, 62)]))
	corps = minf(corps, _cercle(p, Vector2(48, 32), 14))
	var anneau := _anneau(p, Vector2(48, 16), 6, 5)
	var battant := _cercle(p, Vector2(48, 80), 7)
	return minf(minf(corps, anneau), battant)


# Loupe (lot 12, l'enquête) : un verre rond (anneau) et un manche penché.
static func _loupe(p: Vector2) -> float:
	var verre := _anneau(p, Vector2(40, 40), 24, 9)
	var manche := _trait(p, Vector2(58, 58), Vector2(82, 82), 14)
	return minf(verre, manche)


# Patte (lot 12, un indice) : un coussinet et quatre doigts ronds.
static func _patte(p: Vector2) -> float:
	var d := _ellipse(p, Vector2(48, 62), 20, 16)
	d = minf(d, _cercle(p, Vector2(22, 40), 8))
	d = minf(d, _cercle(p, Vector2(37, 26), 8.5))
	d = minf(d, _cercle(p, Vector2(59, 26), 8.5))
	d = minf(d, _cercle(p, Vector2(74, 40), 8))
	return d


# Graines (lot 12, un indice) : trois graines de tournesol (ellipses penchées), une raie au milieu.
static func _graine(p: Vector2) -> float:
	var d := INF
	for g in [[Vector2(30, 56), 0.5], [Vector2(62, 40), -0.4], [Vector2(56, 74), 1.2]]:
		var c: Vector2 = g[0]
		var q := (p - c).rotated(-float(g[1]))
		var e := _ellipse(q, Vector2.ZERO, 10, 18)
		e = maxf(e, -_trait(q, Vector2(0, -10), Vector2(0, 10), 2.5))
		d = minf(d, e)
	return d


# Noisette (lot 12, un indice) : une noisette ronde, son chapeau et sa petite queue.
static func _noisette(p: Vector2) -> float:
	var fruit := _cercle(p, Vector2(48, 58), 26)
	var chapeau := maxf(_ellipse(p, Vector2(48, 38), 30, 16), -_ellipse(p, Vector2(48, 50), 30, 8))
	chapeau = minf(maxf(chapeau, p.y - 44.0), _trait(p, Vector2(48, 24), Vector2(54, 12), 6))
	return minf(maxf(fruit, -_ellipse(p, Vector2(48, 40), 32, 9)), chapeau)


# Hamster (lot 12, la mascotte) : un corps rond, deux oreilles, deux yeux et un nez évidés.
static func _hamster(p: Vector2) -> float:
	var corps := _ellipse(p, Vector2(48, 58), 38, 26)
	var oreilles := minf(_cercle(p, Vector2(28, 34), 7.5), _cercle(p, Vector2(68, 34), 7.5))
	var d := minf(corps, oreilles)
	d = maxf(d, -_cercle(p, Vector2(36, 50), 4.5))
	d = maxf(d, -_cercle(p, Vector2(60, 50), 4.5))
	d = maxf(d, -_ellipse(p, Vector2(48, 60), 5, 3.5))
	return d


# Badge (lot 12, le badge de détective) : une étoile à cinq branches dans un rond évidé.
static func _badge(p: Vector2) -> float:
	var points := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + TAU * k / 10.0
		var r := 26.0 if k % 2 == 0 else 11.0
		points.append(Vector2(48, 50) + Vector2(cos(a), sin(a)) * r)
	var rond := maxf(_cercle(p, Vector2(48, 48), 42), -_cercle(p, Vector2(48, 48), 34))
	return minf(rond, _polygone(p, points))


# Flèche (lot 12, le guide de l'enquête) : une flèche épaisse vers le haut.
static func _fleche(p: Vector2) -> float:
	var pointe := _polygone(p, PackedVector2Array([Vector2(48, 8), Vector2(84, 46), Vector2(60, 46), Vector2(60, 88),
			Vector2(36, 88), Vector2(36, 46), Vector2(12, 46)]))
	return pointe
