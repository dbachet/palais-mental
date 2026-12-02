# Palais mental 3D

Le jeu iPad du palais mental (Godot 4.7.2, rendu Mobile). Le plan complet et l'état d'avancement sont dans [PLAN.md](PLAN.md).

Tout se fait en ligne de commande, depuis le dossier `jeu-3d/`. On n'ouvre jamais l'éditeur Godot.

## Vérifier le jeu (Linux ou Mac)

```bash
./outils/godot.sh     # télécharge Godot 4.7.2 et le modèle d'export iOS dans .outils/ (une seule fois)
./outils/tests.sh     # import, tests, puis 600 images sans écran : doit finir sur « TOUT EST VERT »
./outils/capture.sh   # capture d'écran dans build/captures/village.png (Linux, avec xvfb)
```

`capture.sh` accepte des options (dont `parents=calcul|panneau|editeur` pour l'espace parents), par exemple `./outils/capture.sh sortie=build/captures/marche.png marche=1 perfs=1 lacet=40`, `pos=-26,-26 rot=45` (placer la joueuse dans le village), `entrer=3` (capture dans la maison 3) ou `cachettes=1` (repères jaunes des cachettes). La liste complète est en tête de `outils/capture.gd`.

```bash
./outils/budget.sh    # 16 captures (10 dehors, 6 dedans) et le tableau build/journaux/budget.txt
```

`budget.sh` vérifie le budget de rendu (PLAN §7) : dehors, 250 appels de dessin et 300 000 primitives au plus ; dedans, 150 appels de dessin au plus. Il finit sur « BUDGET RESPECTÉ » ou échoue.

Si les assets Quaternius changent, refaire les ressources dérivées (tête découpée, bras en deux surfaces, animations, texture claire de la tenue), puis relancer les tests :

```bash
source ./outils/godot.sh && "$GODOT" --headless --path . -s res://outils/preparer_personnage.gd
```

## Installer sur l'iPad (sur le Mac)

Une seule fois (puis à chaque changement de version de Godot ou du plugin), compiler le plugin de la photothèque :

```bash
./outils/compiler_plugin_ios.sh   # sources de Godot 4.7.2 dans .outils/, puis ios/plugins/selecteur_photos/
```

Il faut Xcode complet. Sans ce plugin, tout marche aussi, mais les photos passent par l'app Fichiers. Ensuite :

```bash
TEAM_ID=ABCDE12345 ./outils/exporter_ios.sh    # projet Xcode dans build/ios/
TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh  # compile, signe, installe et lance sur l'iPad branché
```

- `TEAM_ID` est l'identifiant d'équipe Apple à 10 caractères (Xcode > Settings > Accounts). Il n'est jamais écrit dans le dépôt.
- Sans `TEAM_ID`, `exporter_ios.sh` met un identifiant fictif : cela suffit pour vérifier l'export dans le cloud.
- Réinstaller par-dessus garde la sauvegarde. L'identifiant `fr.palaismental.jeu3d` ne doit jamais changer.

## Jouer

- **Se déplacer** : poser le pouce n'importe où sur la moitié gauche de l'écran, puis glisser. Pousser à fond fait courir.
- **Tourner la caméra** : glisser un doigt sur la moitié droite. Elle revient derrière la joueuse après 2 s.
- **Compteur de performances** : toucher l'écran avec 3 doigts (F3 sur ordinateur).
- **Sur ordinateur** : Z Q S D ou les flèches (Maj pour courir) ; la souris imite un doigt.

- **Entrer dans une maison** : s'approcher de sa porte, puis toucher le gros bouton « Entrer » (ou toucher la porte elle-même). Pour ressortir : « Sortir » en haut à droite, ou la porte de la pièce.

## Jouer : Découvrir

1. Devant une maison qui a une liste, « Entrer » ouvre un petit panneau : **Découvrir** (ouvert), **Se rappeler** et **Le coffre** (grisés, « bientôt » : étape 5), **Pas maintenant**. Une maison sans liste s'ouvre directement, sans objets.
2. Dans la pièce, chaque élément de la liste (question, leçon, mot) est caché sur sa cachette, sous la forme d'une gourmandise du Food Kit qui **scintille doucement**. Le compteur « Vus 3/12 » est en haut.
3. Pour regarder : **toucher l'objet**, ou s'en approcher (moins de 1,5 m) et toucher **Regarder**. Le monde se fige (la joueuse ne bouge plus, le joystick disparaît) et la carte s'ouvre en plein écran :
   - question : la question, puis « Réponse » et la réponse ;
   - leçon : le titre, l'image (la toucher l'ouvre en grand ; un autre appui l'agrandit encore, on la fait glisser), puis le texte ;
   - mot : la voix dit le mot, puis il s'anime lettre par lettre (en rose, agrandi) ; **Rejouer** et le curseur **Rapide / Lent** (0,5 à 2 s par lettre, retenu d'une fois sur l'autre) ;
   - langue : le mot montré, dit dans sa langue, puis sa traduction animée et dite dans la langue à écrire.
   **Écouter** relit la carte phrase par phrase. **J'ai vu** ferme la carte et le monde repart.
4. Un objet vu porte une petite coche verte et ne scintille plus. La première fois qu'un objet est trouvé, il va dans le **sac** (il servira à meubler sa maison).
5. Les images des leçons sont aussi des **tableaux** accrochés au mur, près de la cachette de leur leçon : près d'un tableau, **Regarder le tableau** (ou le toucher) le montre en grand.
6. Quand tout est vu : « Bravo ! Tu as vu 12 objets » et **3 étoiles** (une fois par visite, comme l'app web). On peut continuer à se promener et revoir les objets.

Pas de chronomètre, pas de son fort : un petit son doux à l'ouverture d'une carte et quand un objet est trouvé. Les boutons n'ont pas d'emoji (l'iPad ne les affiche pas avec la police du jeu) : leurs icônes viennent du Kenney Mobile Controls.

- **Voix** : la synthèse vocale de l'iPad (`DisplayServer.tts_speak`), une voix française, anglaise, espagnole ou allemande selon `Reglages.LANGUES` ; sans voix installée, rien n'est dit et tout marche quand même. Sur Linux, elle n'est essayée qu'avec `PALAIS_VOIX=1`.
- **Sauvegarde** : `user://sauvegarde.json` (autoload `Sauvegarde`, schéma 1, écriture atomique) garde les étoiles, le sac, les éléments déjà vus, l'objet de chaque élément et la vitesse des lettres. `user://progression_listes.json` (étape 3) garde, lui, les identifiants et cachettes des éléments.
- **Places des tableaux** : clé `tableaux` de chaque `donnees/maisons/maison_N.cfg` (6 par pièce).
- **Captures** : `./outils/capture.sh decouvrir=1 vus=3` (objets, 3 déjà vus), `regarder=0` (carte de la cachette 0), `anim=2.5` (lettres animées), `zoom=1`, `tableau=0`, `bravo=1`, `choix=1`, `demo_tableaux=1` (6 tableaux, pour le budget). `./outils/budget.sh` mesure aussi les pièces en mode Découvrir.

## Ajouter une liste (dans le jeu, sur l'iPad)

Les listes se saisissent dans le jeu, comme dans l'app web, avec la même syntaxe : on peut copier-coller le texte d'une liste de l'app web. Le jeu ne va jamais sur internet. Au premier lancement, trois listes d'exemple sont installées (maison 1 « Les volcans », maison 2 « Mots invariables », maison 3 « Anglais animaux ») ; on peut les modifier ou les supprimer, elles ne reviennent pas.

1. Garder le doigt **2 secondes** sur le petit rouage en bas à droite de l'écran.
2. Résoudre le calcul avec le pavé numérique (c'est le parent qui tape), puis **OK**.
3. Toucher **Créer la liste** (ou **Modifier la liste**) à côté de la maison voulue (1 à 5).
4. L'éditeur prend tout l'écran : à gauche le type, le nom et la grande zone de texte ; à droite l'aperçu et les erreurs. On fait défiler le texte en y glissant le doigt (ou avec la grosse barre à droite) ; un simple toucher place le curseur et ouvre le clavier ; garder le doigt posé une demi-seconde puis glisser sélectionne. Quand le clavier est ouvert, le type et le nom se cachent pour laisser la place au texte. Choisir le type, donner un nom, écrire ou coller le texte :
   - **Mots** : un mot par ligne, ou des mots séparés par des virgules (`beaucoup, toujours, parfois`).
   - **Langue** : choisir la langue montrée et la langue à écrire (le bouton aux deux flèches les échange, et inverse les lignes), puis une ligne par mot : `cat = le chat`.
   - **Révision** : des blocs séparés par une ligne vide. `# Titre` puis quelques phrases donne une leçon ; un bloc où chaque ligne est `question = réponse` (ou `question | réponse` si la question contient un « = ») donne une question par ligne ; tout autre bloc est une leçon sans titre. L'aperçu à droite montre chaque bloc. « Copier la consigne pour IA » copie la même consigne que l'app web.
5. Les erreurs s'affichent en haut de la colonne de droite (mêmes messages que l'app web) ; **Enregistrer**, en haut à droite, reste grisé tant qu'il y en a. Après l'enregistrement, la maison affiche le nom de la liste.

Corriger une liste ne fait rien perdre : une question reconnue (même question, ou même réponse ; leçon de même titre, même texte ou même image) garde sa cachette et sa progression.

**Images des leçons.** Toucher **Image** sous la leçon dans l'aperçu (ou **Ajouter un bloc image**) :

- **avec le plugin iOS « SelecteurPhotos »** (voir « Installer sur l'iPad ») : la photothèque de l'iPad s'ouvre (sans demande d'autorisation : l'app ne voit que la photo choisie). La photo, même en HEIC, est convertie en JPEG par iOS ;
- **sans le plugin** (ordinateur, ou plugin pas encore compilé) : déposer la photo dans l'app **Fichiers** de l'iPad, **Sur l'iPad › Palais mental › images_a_importer** (JPEG ou PNG), puis dans l'éditeur toucher **Actualiser** et la vignette.

L'image est réduite (1600 px au plus, JPEG 0,85, comme l'app web) et rangée avec la liste ; le marqueur `[📷 1]` apparaît dans le texte.

Les listes sont dans `user://listes/` (sur l'iPad : Fichiers › Sur l'iPad › Palais mental › listes) et restent après une réinstallation par-dessus. Les listes d'exemple sont dans `donnees/listes_exemple/` ; l'image d'exemple est dessinée par `python3 outils/image_exemple.py`.

## Modifier le village

Le village est décrit dans `donnees/village.cfg` : place, chemins, les 6 maisons (nom, position, couleurs pastel, toit « pignon » ou « pointu »), arbres, buissons, rochers, fleurs, lanternes, bancs et clôtures. Le fichier est commenté ; on le modifie à la main, puis on relance `./outils/tests.sh` (les portes doivent rester atteignables depuis la place) et une capture.

Une maison sans liste montre son nom, ses volets fermés et un panneau « Bientôt » ; une maison avec une liste montre le nom de la liste et son pictogramme (📖 révision, ✏️ mots, 🌍 langue) — `MaisonExterieure.afficher_liste()`, appelé par le village à chaque signal `Listes.listes_pretes`. La maison 6, « Ma maison », n'est jamais « bientôt ».

### Ajouter une maison ou une cachette

L'intérieur de la maison N est dans `donnees/maisons/maison_N.cfg` (le format est commenté en entier dans `maison_1.cfg`) :

- `[maison]` : numéro, nom, et `pieces`, la liste des pièces (pour l'instant `["rez"]` ; une 2e pièce aura sa propre section au même format).
- `[rez]` : taille, couleurs des murs, du sol et des tissus, fenêtres, `meubles` et `cachettes`.
- Un **meuble** : `{"id": "lit", "modele": "bedSingle", "position": Vector2(x, z), "rotation": 0.0}`. Le modèle est un fichier de `assets/kenney/furniture-kit/` (sans `.glb`). `position` est le centre de la base, depuis le centre de la pièce (x vers l'est, z vers la porte au sud). Un `Vector3` pose l'objet en hauteur, sur un autre meuble. Mettre `"collision": false` pour les tapis et les petits objets.
- Une **cachette** : `{"nom": "sur la table de nuit", "meuble": "table_de_nuit", "decalage": Vector3(x, y, z)}`. Le nom est lu par l'enfant (en minuscules) ; `decalage` est en mètres depuis le centre de la base du meuble, dans le repère du meuble. Il en faut 12 par pièce pour les maisons 1 à 5.

`tests/test_maisons.gd` vérifie que chaque cachette est dans la pièce, à hauteur d'enfant, près de son meuble et atteignable à pied. Pour les voir : `./outils/capture.sh entrer=N cachettes=1`.

## Organisation

| Dossier | Contenu |
|---|---|
| `scenes/` | `principal.tscn`, petite scène écrite à la main (entrée et sortie des maisons dans `scripts/principal.gd`) |
| `donnees/` | `village.cfg` (le village), `maisons/maison_N.cfg` (les intérieurs et leurs cachettes), `reglages.gd` (les nombres de l'app web, avec leur source), `listes_exemple/` (les 3 listes du premier lancement) |
| `scripts/listes/` | parseurs portés du JS (`format_revision.gd`, `format_mots.gd`, `format_langue.gd`, `texte_js.gd`), noms des listes d'exemple, stockage (`stockage_listes.gd`), identifiants et cachettes stables (`progression_listes.gd`) |
| `scripts/autoload/listes.gd` | autoload `Listes` : les listes des maisons, `liste_de_maison(n)`, signal `listes_pretes` |
| `scripts/ui/` | espace parents (`espace_parents.gd`), éditeur de liste (`editeur_liste.gd`, zone de texte au doigt `zone_texte.gd`), icônes sans emoji (`icones.gd`), repli des emoji dans la police (`polices.gd`) ; étape 4 : carte plein écran (`carte_decouverte.gd`), lettres animées (`animation_mot.gd`), choix devant la porte (`choix_porte.gd`), style des écrans de l'enfant (`style_jeu.gd`) |
| `scripts/jeu/` | mode Découvrir (`decouvrir.gd` : objets, scintillement, coches, tableaux), objets du Food Kit (`objets_a_trouver.gd`), shader du scintillement |
| `scripts/autoload/sauvegarde.gd`, `voix.gd` | autoloads `Sauvegarde` (étoiles, sac, éléments vus) et `Voix` (synthèse vocale) |
| `scripts/monde/` | village (`village.gd`, `maison_exterieure.gd`, shader pastel), intérieurs (`interieur.gd`), fusion des maillages (`assembleur.gd`), grille de navigation des tests, bruits de pas, joueuse, caméra, joystick, compteur, actions du clavier |
| `scripts/perso/` | la fille chibi Quaternius assemblée par code (`personnage_quaternius.gd`), effet chibi (`modificateur_chibi.gd`), découpe du corps (`masque_corps.gd`) ; `modele_personnage.gd` garde la joueuse en formes simples comme repli |
| `tests/` | `lancer_tests.gd` et les fichiers `test_*.gd` ; `reference_js/` : copie du JS de l'app web, exécutée par node pour vérifier que les parseurs donnent exactement le même résultat |
| `outils/` | scripts shell, capture, icône (`icone.py`), compilation du plugin iOS (`compiler_plugin_ios.sh`) |
| `plugins_ios/selecteur_photos/` | code du plugin iOS « SelecteurPhotos » (photothèque, PHPickerViewController) : partie Godot en C++, partie iOS en Objective-C++, modèle `.gdip`. Compilé sur le Mac dans `ios/plugins/selecteur_photos/` (pas dans le dépôt) |
| `assets/icone/` | icône 1024 px générée par `outils/icone.py` |
| `assets/kenney/` | maisons, nature, meubles et bruits de pas Kenney (CC0), seulement les fichiers utilisés |
| `assets/quaternius/` | corps, tenue Peasant, coiffures et animations Quaternius (CC0) ; `genere/` : ressources dérivées. Détail dans [ASSETS.md](ASSETS.md) |
