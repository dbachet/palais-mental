# Palais mental 3D

Le jeu iPad du palais mental (Godot 4.7.2, rendu Mobile). Le plan complet et l'état d'avancement sont dans [PLAN.md](PLAN.md).

Tout se fait en ligne de commande, depuis le dossier `jeu-3d/`. On n'ouvre jamais l'éditeur Godot.

## Vérifier le jeu (Linux ou Mac)

```bash
./outils/godot.sh     # télécharge Godot 4.7.2 et le modèle d'export iOS dans .outils/ (une seule fois)
./outils/tests.sh     # import, tests, puis 600 images sans écran : doit finir sur « TOUT EST VERT »
./outils/capture.sh   # capture d'écran dans build/captures/village.png (Linux, avec xvfb)
```

`capture.sh` accepte des options, par exemple `./outils/capture.sh sortie=build/captures/marche.png marche=1 perfs=1 lacet=40` (la liste est en tête de `outils/capture.gd`).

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

## Organisation

| Dossier | Contenu |
|---|---|
| `scenes/` | `principal.tscn`, petite scène écrite à la main |
| `scripts/monde/` | village vide, joueuse, caméra, joystick, compteur, actions du clavier |
| `scripts/perso/` | la fille chibi Quaternius assemblée par code (`personnage_quaternius.gd`), effet chibi (`modificateur_chibi.gd`), découpe du corps (`masque_corps.gd`) ; `modele_personnage.gd` garde la joueuse en formes simples comme repli |
| `tests/` | `lancer_tests.gd` et les fichiers `test_*.gd` |
| `outils/` | scripts shell, capture, icône (`icone.py`) |
| `assets/icone/` | icône 1024 px générée par `outils/icone.py` |
| `assets/quaternius/` | corps, tenue Peasant, coiffures et animations Quaternius (CC0) ; `genere/` : ressources dérivées. Détail dans [ASSETS.md](ASSETS.md) |
