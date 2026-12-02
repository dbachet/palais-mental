extends Node
## Autoload « TempsJeu » : le temps de jeu libre du jour (étape 7), avec la règle de l'app web
## (TempsJeu de js/recompenses.js et TEMPS_JEU de data/lieux.js, branche `monde-virtuel`) :
## - Reglages.TEMPS_JEU_OFFERT_MINUTES (5) offertes chaque jour ;
## - +5 minutes pour 5 étoiles (acheter()), jusqu'à 20 minutes par jour en tout ;
## - le temps ne compte que pendant le jeu libre, app à l'écran, et pas après 60 s sans toucher
##   l'écran ; il est écrit toutes les 5 secondes (et en quittant le jeu libre) ;
## - un nouveau jour remet tout à zéro (jour local de l'appareil, « AAAA-MM-JJ »).
##
## Ce qui est du jeu libre, c'est la scène principale qui le dit (`condition`, un Callable qui
## renvoie vrai quand le temps doit tourner) : dans Ma maison, monde libre ou en train de décorer.
## Jamais pendant la révision (Apprendre, Interrogation, le coffre), l'atelier, une pause, l'espace
## parents, ni quand l'app est en arrière-plan.
## Rangé dans la Sauvegarde (clé « temps_jeu » : { date, utilise (secondes), achete (minutes) }).

## Le temps du jour vient de finir pendant le jeu libre (émis une seule fois par épuisement).
signal temps_fini
## Le temps restant a changé (une fois par seconde au plus, et après un achat ou un nouveau jour).
signal temps_change(restant: float)

## Vrai quand le temps doit tourner (donné par la scène principale) ; vide : jamais.
var condition := Callable()
## Le jour d'aujourd'hui (« AAAA-MM-JJ ») ; les tests le remplacent.
var horloge := Callable(self, "_jour_systeme")
## Faux quand l'app est en arrière-plan (ou a perdu le focus).
var au_premier_plan := true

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


## L'état du jour : { date, utilise, achete } (un autre jour enregistré compte pour un jour neuf).
func etat() -> Dictionary:
	var t := Sauvegarde.temps_jeu()
	if str(t.get("date", "")) != aujourdhui():
		return {"date": aujourdhui(), "utilise": 0.0, "achete": 0}
	return t


## Minutes de jeu du jour : offertes + achetées.
func minutes_du_jour() -> int:
	return Reglages.TEMPS_JEU_OFFERT_MINUTES + int(etat()["achete"])


## Secondes qui restent aujourd'hui.
func restant() -> float:
	var t := etat()
	return maxf(0.0, minutes_du_jour() * 60.0 - float(t["utilise"]) - en_attente)


func peut_jouer() -> bool:
	return restant() > 0.0


## { ok: true } ou { ok: false, raison: « max » | « etoiles » } (achatPossible() de l'app web).
func achat_possible() -> Dictionary:
	if minutes_du_jour() + Reglages.TEMPS_JEU_ACHAT_MINUTES > Reglages.TEMPS_JEU_MAX_MINUTES:
		return {"ok": false, "raison": "max"}
	if Sauvegarde.etoiles() < Reglages.TEMPS_JEU_ACHAT_PRIX:
		return {"ok": false, "raison": "etoiles"}
	return {"ok": true}


## +5 minutes pour 5 étoiles (jamais au-delà de 20 minutes dans la journée). Vrai si c'est fait.
func acheter() -> bool:
	if not achat_possible()["ok"] or not Sauvegarde.depenser_etoiles(Reglages.TEMPS_JEU_ACHAT_PRIX):
		return false
	var t := etat()
	t["utilise"] = float(t["utilise"]) + en_attente
	en_attente = 0.0
	t["achete"] = int(t["achete"]) + Reglages.TEMPS_JEU_ACHAT_MINUTES
	Sauvegarde.garder_temps_jeu(t)
	_fini_signale = false
	Sons.jouer("etoiles")
	temps_change.emit(restant())
	return true


## Écrit le temps joué en attente (sauver() de l'app web).
func sauver() -> void:
	if en_attente <= 0.0:
		return
	var t := etat()
	t["utilise"] = minf(float(t["utilise"]) + en_attente, Reglages.TEMPS_JEU_MAX_MINUTES * 60.0)
	en_attente = 0.0
	Sauvegarde.garder_temps_jeu(t)


## Elle a touché l'écran : le temps peut de nouveau compter (activite() de l'app web).
func activite() -> void:
	inactif = 0.0


## Vrai si le temps tourne en ce moment.
func compte() -> bool:
	return au_premier_plan and condition.is_valid() and bool(condition.call()) \
			and inactif < Reglages.TEMPS_JEU_PAUSE_APRES_SECONDES


## Texte discret du temps restant (jamais de secondes qui défilent : pas de chronomètre stressant).
func texte() -> String:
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
	# Du temps est revenu (achat, nouveau jour) : le prochain épuisement sera signalé.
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


## Après la fin signalée, la scène principale ramène la joueuse ; le prochain épuisement (après un
## achat, ou un autre jour) sera signalé de nouveau.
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
