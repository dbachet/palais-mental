extends Node
## Autoload « TempsJeu » : le temps de jeu libre du jour (étape 7). Règle de Damien du 2 déc. 2026
## (avant : celle de l'app web, TempsJeu de js/recompenses.js, avec des minutes achetées en étoiles) :
## - Reglages.TEMPS_JEU_OFFERT_MINUTES (15) offertes au début de chaque jour ;
## - +5 minutes par séance terminée (gagner_seance() : une pièce en Apprendre ou en Interrogation,
##   une partie du coffre), jusqu'à Reglages.TEMPS_JEU_MAX_MINUTES (45) par jour, offertes comprises ;
## - plus aucun achat de minutes contre des étoiles ;
## - le temps ne compte que pendant le jeu libre, app à l'écran, et pas après 60 s sans toucher
##   l'écran ; il est écrit toutes les 5 secondes (et en quittant le jeu libre) ;
## - un nouveau jour remet tout à zéro (jour local de l'appareil, « AAAA-MM-JJ »).
##
## Ce qui est du jeu libre, c'est la scène principale qui le dit (`condition`, un Callable qui
## renvoie vrai quand le temps doit tourner) : dans Ma maison, monde libre ou en train de décorer.
## Jamais pendant la révision (Apprendre, Interrogation, le coffre), l'atelier, une pause, l'espace
## parents, ni quand l'app est en arrière-plan.
## Rangé dans la Sauvegarde (clé « temps_jeu » : { date, utilise (secondes), gagne (minutes) }).
##
## Demande du parent (3 déc. 2026, « possibilité de modifier le temps de jeu depuis la partie parents ») :
## les minutes offertes, gagnées par séance et le maximum par jour viennent des réglages de l'espace
## parents (Sauvegarde.temps_parents(), schéma 13 ; au départ ceux de Reglages : 15 / +5 / 45), et
## « Illimité » arrête de compter. Le temps qui reste aujourd'hui est toujours recalculé avec les
## réglages du moment (jamais négatif) : baisser le maximum sous ce qu'elle a déjà joué le met à zéro,
## le remonter rend du temps tout de suite.

## Le temps du jour vient de finir pendant le jeu libre (émis une seule fois par épuisement).
signal temps_fini
## Le temps restant a changé (une fois par seconde au plus, et après une séance ou un nouveau jour).
signal temps_change(restant: float)

## Vrai quand le temps doit tourner (donné par la scène principale) ; vide : jamais.
var condition := Callable()
## Le jour d'aujourd'hui (« AAAA-MM-JJ ») ; les tests le remplacent.
var horloge := Callable(self, "_jour_systeme")
## Faux quand l'app est en arrière-plan (ou a perdu le focus).
var au_premier_plan := true

## « Illimité » : ce qui reste (une journée, jamais atteinte : le temps ne compte pas).
const SECONDES_ILLIMITE := 86400.0

## Secondes jouées pas encore écrites dans la sauvegarde (enAttente de l'app web).
var en_attente := 0.0
## Secondes depuis le dernier toucher (ou la dernière touche).
var inactif := 0.0
var _seconde_affichee := -1
var _fini_signale := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sauvegarde.rechargee.connect(_sauvegarde_rechargee)


func _jour_systeme() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


func aujourdhui() -> String:
	return str(horloge.call())


## L'état du jour : { date, utilise, gagne } (un autre jour enregistré compte pour un jour neuf).
func etat() -> Dictionary:
	var t := Sauvegarde.temps_jeu()
	if str(t.get("date", "")) != aujourdhui():
		return {"date": aujourdhui(), "utilise": 0.0, "gagne": 0}
	return t


## Les réglages de l'espace parents : { offert, seance, max (minutes), illimite }.
func reglages() -> Dictionary:
	return Sauvegarde.temps_parents()


## Vrai quand l'espace parents a choisi « Illimité » : le temps de jeu ne compte plus.
func illimite() -> bool:
	return bool(reglages()["illimite"])


## L'espace parents change les réglages (`t` : { offert, seance, max, illimite }, relus dans leurs
## bornes) : ils sont écrits, et le temps restant d'aujourd'hui est recalculé tout de suite.
func changer_reglages(t: Dictionary) -> void:
	sauver()
	Sauvegarde.garder_temps_parents(t)
	_fini_signale = false
	_seconde_affichee = -1
	temps_change.emit(restant())


## Minutes de jeu du jour : offertes + gagnées par les séances (jamais plus que le plafond).
func minutes_du_jour() -> int:
	var r := reglages()
	return mini(int(r["offert"]) + int(etat()["gagne"]), int(r["max"]))


## Secondes qui restent aujourd'hui (jamais négatif ; « Illimité » : une journée entière).
func restant() -> float:
	if illimite():
		return SECONDES_ILLIMITE
	var t := etat()
	return maxf(0.0, minutes_du_jour() * 60.0 - float(t["utilise"]) - en_attente)


func peut_jouer() -> bool:
	return restant() > 0.0


## Minutes qu'une séance terminée donnerait maintenant (5, moins près du plafond, 0 au plafond).
## « Illimité » : 0 (rien à gagner).
func minutes_a_gagner() -> int:
	if illimite():
		return 0
	var r := reglages()
	return clampi(int(r["max"]) - minutes_du_jour(), 0, int(r["seance"]))


## Une séance de révision vient de se terminer (une pièce en Apprendre ou en Interrogation, une
## partie du coffre) : +5 minutes de jeu aujourd'hui (réglages de l'espace parents), jamais au-delà
## du maximum du jour (45 minutes au départ). Renvoie
## les minutes ajoutées (0 au plafond). L'écran de fin les affiche (« +5 min ») avec un son doux.
func gagner_seance() -> int:
	var gain := minutes_a_gagner()
	if gain <= 0:
		return 0
	var t := etat()
	t["utilise"] = float(t["utilise"]) + en_attente
	en_attente = 0.0
	t["gagne"] = int(t["gagne"]) + gain
	Sauvegarde.garder_temps_jeu(t)
	_fini_signale = false
	temps_change.emit(restant())
	return gain


## Écrit le temps joué en attente (sauver() de l'app web).
func sauver() -> void:
	if en_attente <= 0.0:
		return
	var t := etat()
	t["utilise"] = minf(float(t["utilise"]) + en_attente, Reglages.TEMPS_JEU_MAX_BORNES.y * 60.0)
	en_attente = 0.0
	Sauvegarde.garder_temps_jeu(t)


## Elle a touché l'écran : le temps peut de nouveau compter (activite() de l'app web).
func activite() -> void:
	inactif = 0.0


## Vrai si le temps tourne en ce moment.
func compte() -> bool:
	return not illimite() and au_premier_plan and condition.is_valid() and bool(condition.call()) \
			and inactif < Reglages.TEMPS_JEU_PAUSE_APRES_SECONDES


## Texte discret du temps restant (jamais de secondes qui défilent : pas de chronomètre stressant).
func texte() -> String:
	if illimite():
		return "Temps libre"
	var r := restant()
	if r <= 0.0:
		return "Plus de temps de jeu"
	if r < 60.0:
		return "Encore un petit peu"
	return "Encore %d min" % int(ceil(r / 60.0))


func _process(delta: float) -> void:
	avancer(delta)


## Fait passer `delta` secondes (appelé à chaque image ; les tests l'appellent directement).
func avancer(delta: float) -> void:
	# L'inactivité est regardée avant ce pas : un pas plus long que la minute compte encore en entier.
	var actif := compte()
	inactif += delta
	if not actif:
		if en_attente > 0.0:
			sauver()
		return
	if restant() <= 0.0:
		_signaler_fin()
		return
	# Du temps est revenu (séance, nouveau jour) : le prochain épuisement sera signalé.
	_fini_signale = false
	en_attente += minf(delta, restant())
	if en_attente >= Reglages.TEMPS_JEU_ECRITURE_SECONDES:
		sauver()
	var s := int(restant())
	if s != _seconde_affichee:
		_seconde_affichee = s
		temps_change.emit(restant())
	if restant() <= 0.0:
		sauver()
		_signaler_fin()


func _signaler_fin() -> void:
	if _fini_signale:
		return
	_fini_signale = true
	temps_fini.emit()


## Après la fin signalée, la scène principale ramène la joueuse ; le prochain épuisement (après une
## séance, ou un autre jour) sera signalé de nouveau.
func rearmer() -> void:
	_fini_signale = false


func _input(evenement: InputEvent) -> void:
	if evenement is InputEventScreenTouch or evenement is InputEventScreenDrag or evenement is InputEventKey \
			or evenement is InputEventMouseButton or evenement is InputEventMouseMotion:
		activite()


func _notification(quoi: int) -> void:
	match quoi:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			au_premier_plan = false
			sauver()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			au_premier_plan = true
		NOTIFICATION_WM_CLOSE_REQUEST:
			sauver()


func _sauvegarde_rechargee() -> void:
	en_attente = 0.0
	inactif = 0.0
	_fini_signale = false
	_seconde_affichee = -1
