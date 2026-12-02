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

- **Entrer dans une maison** : s'approcher de sa porte, puis toucher le gros bouton « 🚪 Entrer » (ou toucher la porte elle-même). Pour ressortir : « Sortir » en haut à droite, ou la porte de la pièce.

## Ajouter une liste (dans le jeu, sur l'iPad)

Les listes se saisissent dans le jeu, comme dans l'app web, avec la même syntaxe : on peut copier-coller le texte d'une liste de l'app web. Le jeu ne va jamais sur internet. Au premier lancement, trois listes d'exemple sont installées (maison 1 « Les volcans », maison 2 « Mots invariables », maison 3 « Anglais animaux ») ; on peut les modifier ou les supprimer, elles ne reviennent pas.

1. Garder le doigt **2 secondes** sur le petit ⚙ en bas à droite de l'écran.
2. Résoudre le calcul avec le pavé numérique (c'est le parent qui tape), puis **OK**.
3. Toucher **Créer la liste** (ou **Modifier la liste**) à côté de la maison voulue (1 à 5).
4. Choisir le type, donner un nom, écrire ou coller le texte :
   - **✏️ Mots** : un mot par ligne, ou des mots séparés par des virgules (`beaucoup, toujours, parfois`).
   - **🌍 Langue** : choisir la langue montrée et la langue à écrire (⇄ les échange, et inverse les lignes), puis une ligne par mot : `cat = le chat`.
   - **📖 Révision** : des blocs séparés par une ligne vide. `# Titre` puis quelques phrases donne une leçon ; un bloc où chaque ligne est `question = réponse` (ou `question | réponse` si la question contient un « = ») donne une question par ligne ; tout autre bloc est une leçon sans titre. L'aperçu sous le texte montre chaque bloc. « 📋 Copier la consigne pour IA » copie la même consigne que l'app web.
5. Les erreurs s'affichent sous le texte (mêmes messages que l'app web) ; **✅ Enregistrer** reste grisé tant qu'il y en a. Après l'enregistrement, la maison affiche le nom de la liste.

Corriger une liste ne fait rien perdre : une question reconnue (même question, ou même réponse ; leçon de même titre, même texte ou même image) garde sa cachette et sa progression.

**Images des leçons.** Godot 4.7 n'a pas de sélecteur de fichiers natif sur iPad. Pour ajouter une photo :

1. dans l'app **Fichiers** de l'iPad : **Sur l'iPad › Palais mental › images_a_importer**, y déposer la photo (JPEG ou PNG ; depuis Photos : Partager › Enregistrer dans Fichiers) ;
2. dans l'éditeur, toucher **📷 Image** à côté de la leçon (ou **🖼️ Ajouter un bloc image**), puis **Actualiser** et toucher la vignette.

L'image est réduite (1600 px au plus, comme l'app web) et rangée avec la liste ; le marqueur `[📷 1]` apparaît dans le texte. La photo d'origine peut ensuite être effacée du dossier.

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
| `scripts/ui/` | espace parents (`espace_parents.gd`), éditeur de liste (`editeur_liste.gd`) |
| `scripts/monde/` | village (`village.gd`, `maison_exterieure.gd`, shader pastel), intérieurs (`interieur.gd`), fusion des maillages (`assembleur.gd`), grille de navigation des tests, bruits de pas, joueuse, caméra, joystick, compteur, actions du clavier |
| `scripts/perso/` | la fille chibi Quaternius assemblée par code (`personnage_quaternius.gd`), effet chibi (`modificateur_chibi.gd`), découpe du corps (`masque_corps.gd`) ; `modele_personnage.gd` garde la joueuse en formes simples comme repli |
| `tests/` | `lancer_tests.gd` et les fichiers `test_*.gd` ; `reference_js/` : copie du JS de l'app web, exécutée par node pour vérifier que les parseurs donnent exactement le même résultat |
| `outils/` | scripts shell, capture, icône (`icone.py`) |
| `assets/icone/` | icône 1024 px générée par `outils/icone.py` |
| `assets/kenney/` | maisons, nature, meubles et bruits de pas Kenney (CC0), seulement les fichiers utilisés |
| `assets/quaternius/` | corps, tenue Peasant, coiffures et animations Quaternius (CC0) ; `genere/` : ressources dérivées. Détail dans [ASSETS.md](ASSETS.md) |
