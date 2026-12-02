# Palais mental 3D

Le jeu iPad du palais mental (Godot 4.7.2, rendu Mobile). Le plan complet et l'état d'avancement sont dans [PLAN.md](PLAN.md).

Tout se fait en ligne de commande, depuis le dossier `jeu-3d/`. On n'ouvre jamais l'éditeur Godot.

## Vérifier le jeu (Linux ou Mac)

```bash
./outils/godot.sh     # télécharge Godot 4.7.2 et le modèle d'export iOS dans .outils/ (une seule fois)
./outils/tests.sh     # import, tests, puis 600 images sans écran : doit finir sur « TOUT EST VERT »
./outils/capture.sh   # capture d'écran dans build/captures/village.png (Linux, avec xvfb)
```

`capture.sh` accepte des options, par exemple `./outils/capture.sh sortie=build/captures/marche.png marche=1 perfs=1 lacet=40`, `pos=-26,-26 rot=45` (placer la joueuse dans le village), `entrer=3` (capture dans la maison 3) ou `cachettes=1` (repères jaunes des cachettes). La liste complète est en tête de `outils/capture.gd`.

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

## Modifier le village

Le village est décrit dans `donnees/village.cfg` : place, chemins, les 6 maisons (nom, position, couleurs pastel, toit « pignon » ou « pointu »), arbres, buissons, rochers, fleurs, lanternes, bancs et clôtures. Le fichier est commenté ; on le modifie à la main, puis on relance `./outils/tests.sh` (les portes doivent rester atteignables depuis la place) et une capture.

Une maison sans liste montre ses volets fermés et un panneau « Bientôt » (`MaisonExterieure.definir_liste()`) ; la maison 6, « Ma maison », ne l'est jamais.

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
| `donnees/` | `village.cfg` (le village) et `maisons/maison_N.cfg` (les intérieurs et leurs cachettes) |
| `scripts/monde/` | village (`village.gd`, `maison_exterieure.gd`, shader pastel), intérieurs (`interieur.gd`), fusion des maillages (`assembleur.gd`), grille de navigation des tests, bruits de pas, joueuse, caméra, joystick, compteur, actions du clavier |
| `scripts/perso/` | la fille chibi Quaternius assemblée par code (`personnage_quaternius.gd`), effet chibi (`modificateur_chibi.gd`), découpe du corps (`masque_corps.gd`) ; `modele_personnage.gd` garde la joueuse en formes simples comme repli |
| `tests/` | `lancer_tests.gd` et les fichiers `test_*.gd` |
| `outils/` | scripts shell, capture, icône (`icone.py`) |
| `assets/icone/` | icône 1024 px générée par `outils/icone.py` |
| `assets/kenney/` | maisons, nature, meubles et bruits de pas Kenney (CC0), seulement les fichiers utilisés |
| `assets/quaternius/` | corps, tenue Peasant, coiffures et animations Quaternius (CC0) ; `genere/` : ressources dérivées. Détail dans [ASSETS.md](ASSETS.md) |
