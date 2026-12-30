class_name ChronoDictee
extends Control
## La barre de temps de la dictée (demande de Damien, déc. 2026 : « dans l'ancienne version, il y
## avait une barre de progression pour le timing ») : celle de l'app web (index.html,
## #interrogation-timer-fill ; startInterrogationTimer() de js/app.js ; .timer-bar, .timer-fill et
## .low de css/style.css). Une barre horizontale arrondie qui se vide en `duree` secondes
## (duree_pour() : 30 s + 5 s par lettre à trouver, TEMPS de data/lieux.js) ; sous 30 % elle passe
## doucement du vert menthe au corail doux (un fondu, jamais de clignotement ni de son) ; à zéro,
## `fini` est émis une fois (la carte valide alors ce qui est tapé, comme validateAnswer()).
## La barre n'avance que par avancer() : c'est la carte qui décide quand le temps compte (jamais
## carte fermée, app en arrière-plan, espace parents ouvert, ni après la validation).
## Réglage de l'espace parents « Chronomètre de la dictée » (Sauvegarde, clé de réglage
## « chrono_dictee », vrai au départ) : désactivé, pas de barre et pas de validation d'elle-même.

## Le temps est écoulé (émis une seule fois par démarrage).
signal fini

const HAUTEUR := 18.0
## .timer-bar : rgba(255, 255, 255, 0.7) avec une ombre intérieure légère ; ici un fond crème plus
## soutenu que celui de la carte (StyleJeu.FOND), pour que la barre vide se voie encore.
const COULEUR_FOND := Color(0.91, 0.86, 0.85)
## .timer-fill : var(--menthe) ; .low : un corail doux (pas l'orange vif du web).
const COULEUR_MENTHE := Color(0.49, 0.82, 0.69)
const COULEUR_BAS := Color(0.96, 0.62, 0.55)
## Durée du fondu menthe -> corail (secondes ; transition: background 0.3s du web, un peu plus doux).
const FONDU_SECONDES := 0.8
const CLE_REGLAGE := "chrono_dictee"

## Secondes accordées pour ce mot, et secondes qui restent.
var duree := 0.0
var restant := 0.0
## Vrai entre demarrer() et la fin (ou arreter()).
var en_marche := false
## 0 : menthe, 1 : corail (suit est_bas() en fondu).
var teinte := 0.0
var _style_fond := StyleBoxFlat.new()
var _style_plein := StyleBoxFlat.new()


func _init() -> void:
	_style_fond.bg_color = COULEUR_FOND
	custom_minimum_size = Vector2(0, HAUTEUR)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Temps accordé pour un mot (secondes) : base + secondes par lettre à trouver (missingLettersCount ;
## au niveau Ninja, tout le mot ; les cases pièges ne comptent pas, comme dans l'app web).
static func duree_pour(lettres_a_trouver: int) -> float:
	return Reglages.CHRONO_DICTEE_BASE_SECONDES + Reglages.CHRONO_DICTEE_SECONDES_PAR_LETTRE * maxi(0, lettres_a_trouver)


## Vrai si l'espace parents laisse le chronomètre (vrai au départ et pour un ancien fichier).
static func actif() -> bool:
	var v: Variant = Sauvegarde.reglage(CLE_REGLAGE, Sauvegarde.CHRONO_DICTEE_DEFAUT)
	return v if v is bool else Sauvegarde.CHRONO_DICTEE_DEFAUT


static func regler(oui: bool) -> void:
	Sauvegarde.regler(CLE_REGLAGE, oui)


## La barre pleine, menthe, pour `secondes`.
func demarrer(secondes: float) -> void:
	duree = maxf(0.1, secondes)
	restant = duree
	teinte = 0.0
	en_marche = true
	queue_redraw()


func arreter() -> void:
	en_marche = false


## Ce qui reste, de 1 (pleine) à 0 (vide).
func fraction() -> float:
	return clampf(restant / duree, 0.0, 1.0) if duree > 0.0 else 0.0


## remaining / duration < 0.3 : la barre est « basse » (corail).
func est_bas() -> bool:
	return fraction() < Reglages.CHRONO_DICTEE_SEUIL_BAS


## Fait passer `delta` secondes (la carte l'appelle seulement quand le temps compte ; tests aussi).
func avancer(delta: float) -> void:
	if not en_marche:
		return
	restant = maxf(0.0, restant - delta)
	teinte = move_toward(teinte, 1.0 if est_bas() else 0.0, delta / FONDU_SECONDES)
	queue_redraw()
	if restant <= 0.0:
		en_marche = false
		fini.emit()


func couleur() -> Color:
	return COULEUR_MENTHE.lerp(COULEUR_BAS, teinte)


func _draw() -> void:
	var r := size.y * 0.5
	_style_fond.set_corner_radius_all(int(r))
	draw_style_box(_style_fond, Rect2(Vector2.ZERO, size))
	var largeur := size.x * fraction()
	if largeur <= 0.5:
		return
	_style_plein.bg_color = couleur()
	# Une barre plus étroite que sa hauteur garde des bords ronds.
	_style_plein.set_corner_radius_all(int(minf(r, largeur * 0.5)))
	draw_style_box(_style_plein, Rect2(Vector2.ZERO, Vector2(largeur, size.y)))
