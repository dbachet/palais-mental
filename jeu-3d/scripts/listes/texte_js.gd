class_name TexteJS
extends RefCounted
## Les petites opérations de texte du JavaScript, refaites à l'identique pour les parseurs.
## GDScript ne fait pas pareil tout seul :
## - `String.trim()` en JS retire tous les espaces Unicode (espace insécable, espace fine,
##   U+3000, BOM U+FEFF…) et les fins de ligne ; `strip_edges()` de Godot ne retire que les
##   caractères de code ≤ 32 ;
## - `\s` d'une expression régulière JS désigne ce même ensemble ; la RegEx de Godot (PCRE2)
##   ne connaît que les espaces ASCII. On n'utilise donc aucune RegEx : tout est écrit à la main.
## - les chaînes de Godot sont en UTF-32 : « 📷 » (hors BMP) est un seul caractère, alors
##   qu'il en fait deux en JS. Les comparaisons de sous-chaînes donnent le même résultat.

## WhiteSpace et LineTerminator d'ECMAScript (ES2016 et suivants : U+180E n'en fait plus partie).
const ESPACES := {
	0x09: true, 0x0A: true, 0x0B: true, 0x0C: true, 0x0D: true, 0x20: true, 0xA0: true,
	0x1680: true, 0x2000: true, 0x2001: true, 0x2002: true, 0x2003: true, 0x2004: true,
	0x2005: true, 0x2006: true, 0x2007: true, 0x2008: true, 0x2009: true, 0x200A: true,
	0x2028: true, 0x2029: true, 0x202F: true, 0x205F: true, 0x3000: true, 0xFEFF: true,
}


## Vrai pour un caractère que `\s` (et `trim()`) reconnaît en JS.
static func est_espace(code: int) -> bool:
	return ESPACES.has(code)


## `s.trim()` du JS.
static func trim(s: String) -> String:
	var debut := 0
	var fin := s.length()
	while debut < fin and est_espace(s.unicode_at(debut)):
		debut += 1
	while fin > debut and est_espace(s.unicode_at(fin - 1)):
		fin -= 1
	return s.substr(debut, fin - debut)


## `s.replace(/\s+/g, ' ')` du JS : chaque suite d'espaces devient une seule espace.
static func espaces_en_un(s: String) -> String:
	var morceaux := PackedStringArray()
	var dans_espace := false
	var debut := 0
	for i in s.length():
		var espace := est_espace(s.unicode_at(i))
		if espace and not dans_espace:
			morceaux.append(s.substr(debut, i - debut))
			dans_espace = true
		elif not espace and dans_espace:
			debut = i
			dans_espace = false
	if not dans_espace:
		morceaux.append(s.substr(debut))
	elif morceaux.size() > 0:
		morceaux.append("")
	return " ".join(morceaux)


## `s.replace(/^#+\s*/, '')` du JS : retire les « # » du début, puis les espaces qui suivent.
static func sans_dieses(s: String) -> String:
	var i := 0
	while i < s.length() and s[i] == "#":
		i += 1
	if i == 0:
		return s
	while i < s.length() and est_espace(s.unicode_at(i)):
		i += 1
	return s.substr(i)


## `normalizeApostrophes()` de js/app.js : toutes les apostrophes deviennent « ' » (U+0027).
static func normaliser_apostrophes(s: String) -> String:
	if s.is_empty():
		return s
	return s.replace("’", "'").replace("‘", "'").replace("`", "'") \
			.replace("´", "'").replace("′", "'").replace("ʼ", "'")


## Vrai si `s` n'est fait que de chiffres ASCII (`\d` du JS, sans le drapeau u), et pas vide.
static func que_des_chiffres(s: String) -> bool:
	if s.is_empty():
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x30 or c > 0x39:
			return false
	return true


## `Number("0042")` du JS pour une suite de chiffres : un entier (un nombre décimal au-delà de 15 chiffres).
static func nombre(chiffres: String) -> Variant:
	var sans_zeros := chiffres.lstrip("0")
	if sans_zeros.length() > 15:
		return float(chiffres)
	return chiffres.to_int()


## Vérité d'une valeur au sens du JS (null, 0, "" et false sont faux).
static func vrai(v: Variant) -> bool:
	if v == null:
		return false
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return v != 0
		TYPE_STRING:
			return not (v as String).is_empty()
	return true
