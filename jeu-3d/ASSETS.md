# Assets du jeu 3D

Tous les assets viennent de packs **CC0** (domaine public) : on peut les copier, les modifier et les distribuer sans condition. Les packs ont été téléchargés le **2 décembre 2026** sur le Mac de Damien (voir PLAN.md §6). Les zips d'origine ne sont pas versionnés : seuls les fichiers listés ici sont dans le dépôt, sous `assets/`.

## Quaternius

Les trois packs sont la version gratuite **[Standard]** d'itch.io (le bouton « Download » de quaternius.com mène à itch.io, à prix libre). Ils partagent un squelette de 65 os au nommage UE5 (os de la tête : `Head`). Licence : `CC0 1.0 Universal (CC0 1.0) Public Domain Dedication`, fichier de licence du pack copié à côté des fichiers gardés.

Les textures de plus de 1024 px ont été réduites à **1024 × 1024** (Pillow, filtre Lanczos) avant la copie ; à l'import, elles sont compressées pour la carte graphique (ASTC/ETC2 sur l'iPad), avec mipmaps et une limite de 1024 px (`.import`).

### Universal Base Characters [Standard]

- Page : https://quaternius.com/packs/universalbasecharacters.html → https://quaternius.itch.io/universal-base-characters
- Version : upload itch.io n° 15861669 du 16 décembre 2025.
- Licence : CC0 1.0 (`assets/quaternius/base/License_Standard.txt`).
- Gardé, dans `assets/quaternius/base/` :
  - `Superhero_Female_FullBody.gltf` + `.bin` (dossier `Base Characters/Godot - UE/`) : squelette, tête, yeux, sourcils. Le reste du corps est retiré par code (voir plus bas).
  - `T_Superhero_Female_Dark_BaseColor.png`, `T_Superhero_Female_Normal.png`, `T_Superhero_Female_Roughness.png` (2048 → 1024 px).
  - `T_Eye_Brown.png`, `T_Eye_Normal_png.png` (256 px). Le glTF du pack cite `T_Eye_Normal_png.png`, absent du dossier `Godot - UE` du zip ; ce fichier est identique (octet pour octet) à celui que le pack range dans `Base Characters/Textures/`.
  - `Hair_Buns.gltf` + `.bin` et `Hair_Long.gltf` + `.bin` (dossier `Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/`) : coiffures skinnées sur l'os `Head`.
  - `T_Hair_2_BaseColor.png`, `T_Hair_2_Normal.png` (2048 → 1024 px), partagées par le corps (sourcils) et les deux coiffures.
- Pas gardé : `Eyebrows_Female.gltf`. Ses sommets sont identiques à ceux du maillage `Eyebrows` déjà présent dans le corps féminin : il ferait doublon.

### Modular Character Outfits – Fantasy [Standard]

- Page : https://quaternius.com/packs/modularcharacteroutfitsfantasy.html → https://quaternius.itch.io/modular-character-outfits-fantasy
- Version : upload itch.io n° 16289385 du 29 janvier 2026.
- Licence : CC0 1.0 (`assets/quaternius/tenues/License_Standard.txt`).
- Gardé, dans `assets/quaternius/tenues/` (dossier `Exports/glTF (Godot-Unreal)/Outfits/`) :
  - `Female_Peasant.gltf` + `.bin` : tenue complète (bras, haut, bas, bottes ; mains gantées).
  - `T_Peasant_BaseColor.png`, `T_Peasant_Normal.png`, `T_Peasant_ORM.png` (4096 → 1024 px).

### Universal Animation Library [Standard]

- Page : https://quaternius.com/packs/universalanimationlibrary.html → https://quaternius.itch.io/universal-animation-library
- Version : upload itch.io n° 17958403 du 16 juin 2026 (devlog « v2.0 » du 23 janvier 2026).
- Licence : CC0 1.0 (`assets/quaternius/animations/License.txt`).
- Gardé, dans `assets/quaternius/animations/` : `UAL1_Standard.glb` (dossier `Unreal-Godot/`, sans root motion ; 43 animations). Il ne sert qu'à préparer `genere/animations.res` et n'est **pas exporté** sur l'iPad (`exclude_filter` de `export_presets.cfg`).
- Foulées mesurées une fois sur `UAL1_Standard_RM.glb` (non gardé) pour accorder le rythme des pas à la vitesse : `Walk_Loop` 1,3 m en 1,333 s, `Jog_Fwd_Loop` 5,0 m en 0,933 s (rig adulte).

### Ressources dérivées (`assets/quaternius/genere/`)

Produites par `outils/preparer_personnage.gd` à partir des fichiers ci-dessus (CC0 elles aussi) ; le test `test_personnage.gd` vérifie qu'elles correspondent encore à un nouveau calcul.

| Fichier | Contenu |
|---|---|
| `tete.res` | la tête et le cou du corps de base : triangles dont au moins 2 sommets sur 3 ont un poids ≥ 0,5 sur `Head` + `neck_01` (3 054 des 12 812 triangles), avec niveaux de détail |
| `bras_peasant.res` | les bras de la tenue en deux surfaces : manches, puis mains (poids sur `hand_*` et les doigts), pour les teindre séparément |
| `animations.res` | `AnimationLibrary` : Idle, Walk, Jog_Fwd, Interact, PickUp_Table, Dance (copiées de `UAL1_Standard.glb`) |
| `T_Peasant_BaseColor_Clair.png` | la couleur de la tenue en niveaux de gris clairs (128 à 255), que la teinte du matériau colore en pastel |

## Kenney

Téléchargés le 2 décembre 2026 depuis kenney.nl, licence **Creative Commons Zero (CC0)** pour les dix. Seuls les fichiers réellement utilisés sont copiés, dans `assets/kenney/<pack>/`, avec le `License.txt` du pack (liste ci-dessous, après le tableau). Les autres packs le seront aux étapes qui s'en servent.

| Pack | Page | Version / date |
|---|---|---|
| Fantasy Town Kit | https://kenney.nl/assets/fantasy-town-kit | 2.0, 3 août 2025 |
| Nature Kit | https://kenney.nl/assets/nature-kit | 29 avril 2020 |
| Furniture Kit | https://kenney.nl/assets/furniture-kit | 20 octobre 2018 |
| Food Kit | https://kenney.nl/assets/food-kit | 2.0, 26 juin 2024 |
| Mobile Controls | https://kenney.nl/assets/mobile-controls | 1, 9 août 2025 |
| UI Pack | https://kenney.nl/assets/ui-pack | 2.0, 12 juin 2024 |
| Particle Pack | https://kenney.nl/assets/particle-pack | 30 juin 2018 |
| Interface Sounds | https://kenney.nl/assets/interface-sounds | 11 février 2020 |
| Impact Sounds | https://kenney.nl/assets/impact-sounds | 19 décembre 2019 |
| Music Jingles | https://kenney.nl/assets/music-jingles | 17 mars 2014 |

### Fichiers gardés (étape 2, 1,8 Mo en tout)

Les modèles sont les GLB du dossier `Models/GLB format/` de chaque pack, copiés sans modification. Les couleurs sont changées par code : teinte pastel des maisons par un shader (`scripts/monde/maison_pastel.gdshader`), palette des matériaux de la nature et des meubles remplacée à l'assemblage (`Assembleur.couleurs`).

- **Fantasy Town Kit** → `assets/kenney/fantasy-town-kit/` : `License.txt`, `Textures/colormap.png` (texture partagée, chemin relatif gardé), `wall.glb`, `wall-door.glb`, `wall-window-shutters.glb`, `roof-high-gable-detail.glb`, `roof-high-point.glb`, `chimney.glb`, `fountain-round-detail.glb`, `lantern.glb`, `stall-bench.glb`, `fence.glb`.
- **Nature Kit** → `assets/kenney/nature-kit/` : `License.txt`, arbres (`tree_default`, `tree_default_fall`, `tree_detailed`, `tree_fat`, `tree_oak`, `tree_oak_fall`, `tree_cone`, `tree_pineRoundC`), buissons et plantes (`plant_bush`, `plant_bushDetailed`, `plant_bushLarge`, `mushroom_red`, `mushroom_redGroup`), rochers (`rock_largeA`, `rock_largeC`, `rock_smallA`, `rock_smallG`, `rock_tallB`), `log`, `stump_round`, `lily_large`, `lily_small`, fleurs (`flower_redA`, `flower_yellowB`, `flower_purpleA`) et `grass` (tous en `.glb`).
- **Furniture Kit** → `assets/kenney/furniture-kit/` : `License.txt` et 47 meubles en `.glb` cités par `donnees/maisons/maison_N.cfg` : `bedBunk`, `bedSingle`, `benchCushion`, `bookcaseClosedWide`, `bookcaseOpen`, `bookcaseOpenLow`, `books`, `cabinetBedDrawer`, `cabinetTelevision`, `cardboardBoxOpen`, `chair`, `chairCushion`, `chairDesk`, `coatRackStanding`, `computerScreen`, `desk`, `kitchenCabinet`, `kitchenCabinetDrawer`, `kitchenFridge`, `kitchenMicrowave`, `kitchenSink`, `kitchenStove`, `lampRoundFloor`, `lampRoundTable`, `lampSquareFloor`, `lampSquareTable`, `laptop`, `loungeChair`, `loungeChairRelax`, `loungeSofa`, `loungeSofaOttoman`, `pillow`, `plantSmall1`, `plantSmall2`, `pottedPlant`, `radio`, `rugRectangle`, `rugRound`, `rugRounded`, `rugSquare`, `sideTable`, `sideTableDrawers`, `speakerSmall`, `table`, `tableCoffee`, `televisionVintage`, `toaster`.
- **Impact Sounds** → `assets/kenney/impact-sounds/` : `License.txt`, `footstep_grass_000` à `004.ogg` (pas dehors), `footstep_wood_000` à `004.ogg` (pas dans les maisons).

Ajouter un meuble à une maison : copier son `.glb` depuis le pack, puis le citer dans le `.cfg` (et compléter la liste ci-dessus).

### Icônes de l'interface (étape 3b)

Les emoji ne s'affichent pas de façon sûre sur l'iPad (le bouton ⚙ des parents était un rond blanc vide) : les boutons utilisent des icônes blanches, teintées par le code (`scripts/ui/icones.gd`).

- **Mobile Controls** → `assets/kenney/mobile-controls/` : `License.txt` et, depuis `Sprites/Icons/Large (2×)/` (96 × 96, copiés sans modification) : `icon_cog.png` (bouton des parents), `icon_checkmark.png` (Enregistrer), `icon_cross.png` (Annuler, Fermer), `icon_arrow_rotate.png` (Actualiser), `icon_sound.png`. Le même dossier contient aussi les icônes de l'étape 4.
- **Dessinées par code** (aucun fichier) : appareil photo, image, crayon, globe, livre, échanger, effacer, question — `Icones.dessiner()`, formes simples sur 96 × 96, sans équivalent dans les packs.

### Fichiers gardés (étape 4, 0,8 Mo en tout)

Copiés sans modification depuis les packs (CC0), avec le `License.txt` de chaque pack :

- **Food Kit** → `assets/kenney/food-kit/` : `License.txt`, `Textures/colormap.png` (texture partagée, chemin relatif gardé), et 24 objets à trouver en `.glb` (dossier `Models/GLB format/`) : `apple`, `banana`, `cake-birthday`, `carrot`, `cherries`, `cookie-chocolate`, `croissant`, `cup-tea`, `cupcake`, `donut-sprinkles`, `grapes`, `ice-cream`, `lemon`, `lollypop`, `muffin`, `orange`, `pancakes`, `pear`, `pineapple`, `popsicle`, `pumpkin`, `strawberry`, `sundae`, `watermelon`. Leurs noms affichés sont dans `scripts/jeu/objets_a_trouver.gd`.
- **Particle Pack** → `assets/kenney/particle-pack/` : `License.txt`, `star_06.png` (dossier `PNG (Transparent)/`) : les étoiles du scintillement.
- **Interface Sounds** → `assets/kenney/interface-sounds/` : `License.txt`, `open_002.ogg` (une carte s'ouvre), `confirmation_002.ogg` (un objet trouvé pour la première fois), `confirmation_004.ogg` (« Bravo ! »), joués doucement (−12 dB).
- **UI Pack** → `assets/kenney/ui-pack/` : `License.txt`, `icon_checkmark.png` (dossier `PNG/Green/Double/`) : la coche verte au-dessus d'un objet vu.
- **Mobile Controls** → `assets/kenney/mobile-controls/` : `License.txt` et les icônes blanches 96 px du dossier `Sprites/Icons/Large (2×)/` (teintées par code) : `icon_search.png` (Regarder, Découvrir), `icon_sound.png` (Écouter), `icon_arrow_rotate.png` (Rejouer), `icon_checkmark.png` (J'ai vu), `icon_star.png` (étoiles de l'écran de fin), `icon_cross.png` (Fermer), `icon_lock.png` (bientôt). Elles remplacent les emoji, que l'iPad n'affiche pas avec la police du jeu.

