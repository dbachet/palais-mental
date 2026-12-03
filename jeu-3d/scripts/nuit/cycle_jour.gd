class_name CycleJour
extends Node
## Le jour et la nuit du village (lot 7 de la feuille de route 2, demande de l'enfant : « nuit avec
## monstres », sans jamais faire peur).
##
## C'est elle qui choisit : le bouton « Nuit » (« Jour » la nuit), en haut à droite dehors, fait venir
## la nuit ou le matin en DUREE s, par un crépuscule rose et doux. Rien ne change dans les maisons :
## Apprendre, Interrogation, le coffre et Ma maison marchent pareil le jour et la nuit. Le choix est
## gardé dans les réglages de la sauvegarde (« nuit », sans changer de schéma) : elle retrouve la nuit
## si elle a quitté le jeu la nuit.
##
## La nuit est pastel et jamais trop sombre : ciel bleu-violet profond, horizon lilas, lumière ambiante
## bleutée encore forte, lune claire (la lumière du soleil, adoucie et bleutée, garde la même direction :
## la carte d'ombre ne change pas), étoiles, lanternes, fenêtres et lucioles (DecorNuit). `eclairage()`
## mesure ce qu'une surface blanche reçoit : la nuit en garde plus de 45 % (tests).
##
## Les autres s'y accrochent par les signaux : `avance(v)` à chaque pas de la transition (v : 0 jour,
## 1 nuit), `nuit_changee(nuit)` quand le choix change (les animaux vont dormir, les monstres arrivent).

signal avance(v: float)
signal nuit_changee(nuit: bool)

## Durée de la transition (s).
const DUREE := 4.0
## Les teintes du jour (0), du crépuscule (0,5) et de la nuit (1).
const TEINTES := {
	"haut": [Color(0.5, 0.72, 0.95), Color(0.5, 0.48, 0.8), Color(0.2, 0.18, 0.44)],
	"horizon": [Color(0.88, 0.91, 0.98), Color(1.0, 0.76, 0.74), Color(0.5, 0.42, 0.7)],
	"sol_horizon": [Color(0.88, 0.91, 0.98), Color(0.92, 0.74, 0.78), Color(0.42, 0.37, 0.62)],
	"sol_bas": [Color(0.62, 0.78, 0.6), Color(0.6, 0.6, 0.62), Color(0.26, 0.28, 0.4)],
	"ambiante": [Color(0.82, 0.83, 0.95), Color(0.92, 0.8, 0.9), Color(0.6, 0.62, 1.0)],
	"soleil": [Color(1.0, 0.96, 0.9), Color(1.0, 0.76, 0.62), Color(0.8, 0.86, 1.0)],
}
## Énergies (jour, crépuscule, nuit).
const ENERGIE_AMBIANTE := [0.55, 0.5, 0.5]
const ENERGIE_SOLEIL := [0.5, 0.36, 0.22]
const OMBRE := [0.7, 0.55, 0.4]

## Valeur actuelle (0 : jour, 1 : nuit) et valeur visée.
var nuit := 0.0
var cible := 0.0
var environnement: Environment
var ciel: ProceduralSkyMaterial
var soleil: DirectionalLight3D
var decor: DecorNuit


## Vrai quand la nuit est choisie (même pendant qu'elle arrive).
func est_nuit() -> bool:
	return cible >= 0.5


## Vrai pendant le passage du jour à la nuit (ou l'inverse).
func en_transition() -> bool:
	return nuit != cible


## Le bouton : la nuit si c'est le jour, le jour si c'est la nuit.
func basculer() -> void:
	regler(not est_nuit())


## Choisit la nuit (ou le jour) ; `immediat` : sans transition ni son (au lancement).
func regler(oui: bool, immediat := false) -> void:
	var avant := est_nuit()
	cible = 1.0 if oui else 0.0
	var sauvegarde := get_node_or_null("/root/Sauvegarde")
	if sauvegarde and bool(sauvegarde.reglage("nuit", false)) != oui:
		sauvegarde.regler("nuit", oui)
	if immediat:
		nuit = cible
		appliquer()
	elif avant != oui:
		var sons := get_node_or_null("/root/Sons")
		if sons:
			sons.jouer("nuit" if oui else "matin")
	if avant != oui or immediat:
		nuit_changee.emit(oui)


## Pose directement une valeur (captures : le crépuscule à 0,5), sans transition.
func poser(v: float) -> void:
	var avant := est_nuit()
	nuit = clampf(v, 0.0, 1.0)
	cible = nuit
	appliquer()
	if avant != est_nuit():
		nuit_changee.emit(est_nuit())


func _process(delta: float) -> void:
	avancer(delta)


## Avance la transition de `delta` s.
func avancer(delta: float) -> void:
	if not en_transition():
		return
	nuit = move_toward(nuit, cible, delta / DUREE)
	appliquer()


## Règle le ciel, les lumières et le décor pour la valeur actuelle.
func appliquer() -> void:
	var v := smoothstep(0.0, 1.0, nuit)
	if ciel:
		ciel.sky_top_color = teinte("haut", v)
		ciel.sky_horizon_color = teinte("horizon", v)
		ciel.ground_horizon_color = teinte("sol_horizon", v)
		ciel.ground_bottom_color = teinte("sol_bas", v)
	if environnement:
		environnement.ambient_light_color = teinte("ambiante", v)
		environnement.ambient_light_energy = valeur(ENERGIE_AMBIANTE, v)
	if soleil:
		soleil.light_color = teinte("soleil", v)
		soleil.light_energy = valeur(ENERGIE_SOLEIL, v)
		soleil.shadow_opacity = valeur(OMBRE, v)
	if decor:
		decor.appliquer(nuit)
	Compagnon.regler_lueur(lueur_compagnons())
	avance.emit(nuit)


## La lueur douce des compagnons dehors (0 de jour).
func lueur_compagnons() -> float:
	return 0.32 * smoothstep(0.3, 1.0, nuit)


## La teinte `nom` de TEINTES pour `v` (0 jour, 0,5 crépuscule, 1 nuit).
static func teinte(nom: String, v: float) -> Color:
	var t: Array = TEINTES[nom]
	return (t[0] as Color).lerp(t[1], v * 2.0) if v < 0.5 else (t[1] as Color).lerp(t[2], v * 2.0 - 1.0)


static func valeur(t: Array, v: float) -> float:
	return lerpf(t[0], t[1], v * 2.0) if v < 0.5 else lerpf(t[1], t[2], v * 2.0 - 1.0)


## Ce que reçoit une surface blanche tournée vers le ciel (luminance linéaire, ambiante et soleil) pour
## `v` : la nuit doit rester lisible (tests).
static func eclairage(v: float) -> float:
	var a := teinte("ambiante", v).srgb_to_linear()
	var s := teinte("soleil", v).srgb_to_linear()
	var l := a * valeur(ENERGIE_AMBIANTE, v) + s * valeur(ENERGIE_SOLEIL, v) * 0.77
	return l.get_luminance()
