# Assets du jeu 3D

Tous les assets viennent de packs **CC0** (domaine public) : on peut les copier, les modifier et les distribuer sans condition, sans même citer l'auteur (on le fait quand même ici). Ce qui n'en vient pas (sons, accessoires, icônes dessinées, visage, vignettes, icône de l'app) est fait par nous, par code, et n'a pas de licence tierce. Aucun asset payant, aucun asset sous licence CC-BY ou autre : le jeu pourrait être publié sur l'App Store sans rien changer. Les packs ont été téléchargés le **2 décembre 2026** sur le Mac de Damien (voir PLAN.md §6). Les zips d'origine ne sont pas versionnés : seuls les fichiers listés ici sont dans le dépôt, sous `assets/`.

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
  - Étape 6 : `Hair_SimpleParted.gltf` + `.bin` (« Carré ») et `Hair_BuzzedFemale.gltf` + `.bin` (« Cheveux courts »), même dossier.
  - `T_Hair_2_BaseColor.png`, `T_Hair_2_Normal.png` (2048 → 1024 px), partagées par le corps (sourcils) et les coiffures Buns et Long ; étape 6 : `T_Hair_1_BaseColor.png`, `T_Hair_1_Normal.png` (2048 → 1024 px), celles de SimpleParted et BuzzedFemale.
  - Depuis l'étape 6, les maillages `Eyes` et `Eyebrows` du corps ne sont plus affichés (le visage kawaii est dessiné par un shader) ; les yeux servent seulement à fermer les orbites de `genere/tete.res`. Les textures des yeux restent car le glTF les cite.
- Pas gardé : `Eyebrows_Female.gltf`. Ses sommets sont identiques à ceux du maillage `Eyebrows` déjà présent dans le corps féminin : il ferait doublon.

### Modular Character Outfits – Fantasy [Standard]

- Page : https://quaternius.com/packs/modularcharacteroutfitsfantasy.html → https://quaternius.itch.io/modular-character-outfits-fantasy
- Version : upload itch.io n° 16289385 du 29 janvier 2026.
- Licence : CC0 1.0 (`assets/quaternius/tenues/License_Standard.txt`).
- Gardé, dans `assets/quaternius/tenues/` (dossier `Exports/glTF (Godot-Unreal)/Outfits/`) :
  - `Female_Peasant.gltf` + `.bin` : tenue complète (bras, haut, bas, bottes ; mains gantées).
  - `T_Peasant_BaseColor.png`, `T_Peasant_Normal.png`, `T_Peasant_ORM.png` (4096 → 1024 px).
  - Étape 6 : `Female_Ranger.gltf` + `.bin` (même dossier) : la seconde tenue complète (« Exploratrice » : tunique à ceintures, brassards, pantalon, bottes hautes) ; `T_Ranger_BaseColor.png`, `T_Ranger_Normal.png`, `T_Ranger_ORM.png` (4096 → 1024 px) ; `T_Regular_Female_Dark_BaseColor.png`, `T_Regular_Female_Normal.png`, `T_Regular_Female_Roughness.png` (2048 → 1024 px), cités par le glTF de Ranger pour ses mains nues (le jeu les remplace par la teinte de la peau).
  - Les glTF des tenues ne servent qu'à préparer `genere/pieces/` ; le jeu n'utilise que les pièces préparées, la texture éclaircie et la carte de normales. Depuis l'étape 8, les glTF, les textures `*_BaseColor.png`, `*_ORM.png` et `T_Regular_Female_*` de ce dossier ne sont **pas exportés** sur l'iPad (`exclude_filter` de `export_presets.cfg`, vérifié par `tests/test_finitions.gd` et le lancement depuis le `.pck` de `tests.sh`) : le paquet du jeu passe de 20,7 à 15,1 Mo.

### Universal Animation Library [Standard]

- Page : https://quaternius.com/packs/universalanimationlibrary.html → https://quaternius.itch.io/universal-animation-library
- Version : upload itch.io n° 17958403 du 16 juin 2026 (devlog « v2.0 » du 23 janvier 2026).
- Licence : CC0 1.0 (`assets/quaternius/animations/License.txt`).
- Gardé, dans `assets/quaternius/animations/` : `UAL1_Standard.glb` (dossier `Unreal-Godot/`, sans root motion ; 43 animations). Il ne sert qu'à préparer `genere/animations.res` et n'est **pas exporté** sur l'iPad (`exclude_filter` de `export_presets.cfg`).
- Foulées mesurées une fois sur `UAL1_Standard_RM.glb` (non gardé) pour accorder le rythme des pas à la vitesse : `Walk_Loop` 1,3 m en 1,333 s, `Jog_Fwd_Loop` 5,0 m en 0,933 s (rig adulte).

### Ressources dérivées (`assets/quaternius/genere/`)

Produites par `outils/preparer_personnage.gd` (et `outils/visages.py` pour la peau et le visage) à partir des fichiers ci-dessus (CC0 elles aussi) ; le test `test_personnage.gd` vérifie que la tête et les pièces correspondent encore à un nouveau calcul.

| Fichier | Contenu |
|---|---|
| `tete.res` | la tête kawaii (étape 6) : tête et cou du corps de base (triangles dont au moins 2 sommets sur 3 ont un poids ≥ 0,5 sur `Head` + `neck_01`, cou coupé net au col), yeux d'origine fusionnés pour fermer les orbites, visage aplati en dôme lisse, menton remonté et joues élargies ; coordonnées UV2 du visage pour le shader ; 3 942 triangles |
| `pieces/<emplacement>_<tenue>.res` | les pièces des deux tenues (`haut`, `bras`, `bas`, `chaussures` × `paysanne`, `exploratrice`), chacune une surface (le haut de Ranger fusionne ses ceintures) ; `bras` en deux surfaces, manches puis mains (poids sur `hand_*` et les doigts) ; poitrine du haut aplatie (silhouette d'enfant) |
| `pieces/skin.res` | le `Skin` commun aux pièces (les deux tenues ont les mêmes liaisons d'os) |
| `tete_coeur.res` | la tête « en cœur » (bas du visage resserré vers le menton, pommettes un peu élargies), même nombre de triangles |
| `animations.res` | `AnimationLibrary` : Idle, Walk, Jog_Fwd, Interact, PickUp_Table, Dance, Jump_Start, Jump, Jump_Land, Sitting_Idle, Swim_Fwd, Swim_Idle (copiées de `UAL1_Standard.glb`) et `Manger` (composée à partir d'Idle par `scripts/perso/animation_manger.gd`) |
| `T_Peasant_BaseColor_Clair.png`, `T_Ranger_BaseColor_Clair.png`, `T_Hair_1_BaseColor_Clair.png`, `T_Hair_2_BaseColor_Clair.png` | couleurs des tenues et des cheveux en niveaux de gris clairs (168 à 255), que la teinte du matériau colore en pastel |
| `T_Peau_Claire.png`, `T_Peau_Bras_Claire.png` | la peau du corps de base, neutre et claire (relief gardé), teintée par code en 4 teintes ; faites par `outils/visages.py` |
| `visage_couleur.png`, `visage_masques.png`, `visage_sourcils.png` | le visage kawaii (yeux, nez, bouche ; masques des joues, du fard, des lèvres et des paillettes ; sourcils), dessinés par `outils/visages.py` (Pillow) |

### Accessoires (`assets/genere/accessoires/`)

Aucun pack : les 8 accessoires (`noeud`, `serre_tete`, `lunettes`, `couronne`, `sac`, `barrettes`, `fleur`, `oreilles_chat`) sont construits par code (`scripts/perso/accessoires.gd`, `SurfaceTool` : sphères, tubes, arcs, étoiles), skinnés sur `Head` ou le buste, et enregistrés en `.tres` texte (80 à 1 320 triangles, 160 Ko en tout) par `outils/preparer_personnage.gd`. Faits par nous, sans licence tierce. Le test `test_garde_robe.gd` vérifie qu'ils correspondent à un nouveau calcul.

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

Interface Sounds, Impact Sounds et Music Jingles ont été téléchargés mais **ne sont plus utilisés** (2 décembre 2026, retour de Damien : sons désagréables) : aucun de leurs fichiers n'est dans le dépôt. Les sons du jeu sont synthétisés (voir « Sons » plus bas).

### Fichiers gardés (étape 2, 1,8 Mo en tout)

Les modèles sont les GLB du dossier `Models/GLB format/` de chaque pack, copiés sans modification. Les couleurs sont changées par code : teinte pastel des maisons par un shader (`scripts/monde/maison_pastel.gdshader`), palette des matériaux de la nature et des meubles remplacée à l'assemblage (`Assembleur.couleurs`).

- **Fantasy Town Kit** → `assets/kenney/fantasy-town-kit/` : `License.txt`, `Textures/colormap.png` (texture partagée, chemin relatif gardé), `wall.glb`, `wall-door.glb`, `wall-window-shutters.glb`, `roof-high-gable-detail.glb`, `roof-high-point.glb`, `chimney.glb`, `fountain-round-detail.glb`, `lantern.glb`, `stall-bench.glb`, `fence.glb`.
- **Nature Kit** → `assets/kenney/nature-kit/` : `License.txt`, arbres (`tree_default`, `tree_default_fall`, `tree_detailed`, `tree_fat`, `tree_oak`, `tree_oak_fall`, `tree_cone`, `tree_pineRoundC`), buissons et plantes (`plant_bush`, `plant_bushDetailed`, `plant_bushLarge`, `mushroom_red`, `mushroom_redGroup`), rochers (`rock_largeA`, `rock_largeC`, `rock_smallA`, `rock_smallG`, `rock_tallB`), `log`, `stump_round`, `lily_large`, `lily_small`, fleurs (`flower_redA`, `flower_yellowB`, `flower_purpleA`) et `grass` (tous en `.glb`).
- **Furniture Kit** → `assets/kenney/furniture-kit/` : `License.txt` et 59 meubles en `.glb` cités par `donnees/maisons/maison_N.cfg` et par Décorer (`scripts/jeu/catalogue_deco.gd`, lot « Sac à dos, valise, cuisine et salle de bain » : cuisine, salle de bain, chambre) : `bathroomCabinetDrawer`, `bathroomMirror`, `bathroomSinkSquare`, `bathtub`, `bedBunk`, `bedSingle`, `benchCushion`, `bookcaseClosedWide`, `bookcaseOpen`, `bookcaseOpenLow`, `books`, `cabinetBedDrawer`, `cabinetTelevision`, `cardboardBoxOpen`, `chair`, `chairCushion`, `chairDesk`, `coatRackStanding`, `computerScreen`, `desk`, `kitchenBar`, `kitchenBlender`, `kitchenCabinet`, `kitchenCabinetDrawer`, `kitchenCoffeeMachine`, `kitchenFridge`, `kitchenMicrowave`, `kitchenSink`, `kitchenStove`, `lampRoundFloor`, `lampRoundTable`, `lampSquareFloor`, `lampSquareTable`, `laptop`, `loungeChair`, `loungeChairRelax`, `loungeSofa`, `loungeSofaOttoman`, `pillow`, `plantSmall1`, `plantSmall2`, `pottedPlant`, `radio`, `rugRectangle`, `rugRound`, `rugRounded`, `rugSquare`, `shower`, `sideTable`, `sideTableDrawers`, `speakerSmall`, `stoolBar`, `table`, `tableCoffee`, `televisionVintage`, `toaster`, `toilet`, `trashcan`, `washer`.

Ajouter un meuble à une maison : copier son `.glb` depuis le pack, puis le citer dans le `.cfg` (et compléter la liste ci-dessus).

### Icônes de l'interface (étape 3b)

Les emoji ne s'affichent pas de façon sûre sur l'iPad (le bouton ⚙ des parents était un rond blanc vide) : les boutons utilisent des icônes blanches, teintées par le code (`scripts/ui/icones.gd`).

- **Mobile Controls** → `assets/kenney/mobile-controls/` : `License.txt` et, depuis `Sprites/Icons/Large (2×)/` (96 × 96, copiés sans modification) : `icon_cog.png` (bouton des parents), `icon_checkmark.png` (Enregistrer), `icon_cross.png` (Annuler, Fermer), `icon_arrow_rotate.png` (Actualiser), `icon_sound.png`. Le même dossier contient aussi les icônes de l'étape 4.
- **Dessinées par code** (aucun fichier) : appareil photo, image, crayon, globe, livre, échanger, effacer, question — `Icones.dessiner()`, formes simples sur 96 × 96, sans équivalent dans les packs.

### Fichiers gardés (étape 4, 0,8 Mo en tout)

Copiés sans modification depuis les packs (CC0), avec le `License.txt` de chaque pack :

- **Food Kit** → `assets/kenney/food-kit/` : `License.txt`, `Textures/colormap.png` (texture partagée, chemin relatif gardé), et 24 objets à trouver en `.glb` (dossier `Models/GLB format/`) : `apple`, `banana`, `cake-birthday`, `carrot`, `cherries`, `cookie-chocolate`, `croissant`, `cup-tea`, `cupcake`, `donut-sprinkles`, `grapes`, `ice-cream`, `lemon`, `lollypop`, `muffin`, `orange`, `pancakes`, `pear`, `pineapple`, `popsicle`, `pumpkin`, `strawberry`, `sundae`, `watermelon`. Leurs noms affichés sont dans `scripts/jeu/objets_a_trouver.gd`. Lot « Sac à dos, valise, cuisine et salle de bain » : 17 objets de plus pour Décorer (vaisselle et gourmandises de la cuisine, `scripts/jeu/catalogue_deco.gd` ; `pot-stew` : la marmite de « Cuisiner ») : `bowl`, `bowl-cereal`, `burger`, `cup-coffee`, `cutting-board`, `frying-pan`, `glass`, `pie`, `pizza`, `plate-deep`, `pot`, `pot-stew`, `rollingPin`, `salad`, `sandwich`, `waffle`, `whisk`.
- **Particle Pack** → `assets/kenney/particle-pack/` : `License.txt`, `star_06.png` (dossier `PNG (Transparent)/`) : les étoiles du scintillement.
- **UI Pack** → `assets/kenney/ui-pack/` : `License.txt`, `icon_checkmark.png` (dossier `PNG/Green/Double/`) : la coche verte au-dessus d'un objet vu.
- **Mobile Controls** → `assets/kenney/mobile-controls/` : `License.txt` et les icônes blanches 96 px du dossier `Sprites/Icons/Large (2×)/` (teintées par code) : `icon_search.png` (Regarder, Découvrir), `icon_sound.png` (Écouter), `icon_arrow_rotate.png` (Rejouer), `icon_checkmark.png` (J'ai vu), `icon_star.png` (étoiles de l'écran de fin), `icon_cross.png` (Fermer), `icon_lock.png` (bientôt). Elles remplacent les emoji, que l'iPad n'affiche pas avec la police du jeu.

## Sons (`assets/sons/`)

Aucun pack : les 30 fichiers WAV (44,1 kHz, mono, 16 bits, 1,6 Mo en tout) sont **synthétisés** par `python3 outils/sons.py` (module standard de Python ; numpy, s'il est là, ne sert qu'aux mesures). Ils sont faits par nous, donc sans licence tierce. Même esprit que l'app web (`playTone()`, `playGlide()`, `playStarSound()`, `playChestSound()` de `js/app.js`, branche `monde-virtuel`) : clochette et marimba sur la gamme pentatonique majeure, attaque lente, petite réverbération, rien au-dessus de 3 kHz, crête à −18 dBFS au plus. Joués par l'autoload `Sons` (`scripts/autoload/sons.gd`).

| Fichier | Quand |
|---|---|
| `carte.wav` | une carte s'ouvre (Apprendre, Interrogation, tableau) |
| `trouve.wav` | un objet trouvé pour la première fois (le « bloup » des kawaii) |
| `bouton.wav` | un bouton de l'enfant (très court, très doux) |
| `juste.wav` | bonne réponse (« Je savais », « L'essentiel », QCM, paire trouvée) |
| `a_revoir.wav` | « À revoir », erreur au coffre : neutre, jamais un son d'échec |
| `reveler.wav` | « Voir la réponse » |
| `etoiles.wav` | étoiles gagnées (fin d'Apprendre, d'Interrogation, du coffre) |
| `niveau.wav` | niveau gagné (petite fanfare douce, 2,5 s) |
| `ninja.wav` | liste Ninja |
| `coffre.wav` | le coffre s'ouvre |
| `entrer.wav`, `sortir.wav` | entrer dans une maison, en sortir |
| `saut.wav` | le « hop » du saut |
| `croquer.wav` | une bouchée (Manger, dans Ma maison) |
| `lampe.wav` | allumer ou éteindre une lampe |
| `minutes.wav` | « +5 min de jeu » sur l'écran de fin d'une séance (deux notes très douces) |
| `bonbon.wav` | le petit « tinc » du couvercle de la bonbonnière (« Prendre un bonbon ») |
| `plouf.wav` | entrer dans la mare, le petit bond en nageant (une bulle ronde et un souffle d'eau feutré) |
| `ronron.wav`, `ouaf.wav`, `coin.wav`, `piou.wav`, `caresse.wav` | caresser un animal du village (lot 6) : ronron feutré du chat, petit « wouf » rond du chien, « couin » doux des canards, « piou » de la poule et du poussin, froissement et deux notes douces pour le lapin, le hérisson et l'écureuil |
| `pas_herbe_1` à `4.wav`, `pas_bois_1` à `4.wav` | bruits de pas très feutrés (désactivés par défaut, réglage dans l'espace parents) |

## Faits par nous, par code (sans licence tierce)

- `assets/genere/accessoires/` : les 8 accessoires (voir plus haut).
- `assets/genere/vignettes_maison/` : les 85 vignettes de Décorer (128 px ; « bedSingle » ne sert qu'à l'onglet Chambre), dessinées une fois par `outils/vignettes_maison.gd` à partir des modèles Kenney ci-dessus.
- Sans fichier : la bonbonnière (`scripts/jeu/bonbonniere.gd` : cylindre de verre transparent, col, couvercle et bonbons pastel en couleurs de sommets) et les transats du village (`Village._transat()` : boîtes pour les pieds, le cadre, le matelas à rayures et le coussin, fusionnées au décor).
- Sans fichier : les animaux du village (lot 6 ; `scripts/animaux/modeles_animaux.gd` : chat, chien, lapin, canard et caneton, poule et poussin, hérisson, écureuil, faits de sphères, capsules, cônes et tubes en couleurs de sommets, dans le style des compagnons). Aucun pack d'animaux : le cloud ne joint pas les sites d'assets.
- `assets/icone/icone.png` : l'icône de l'app (1024 px), dessinée par `python3 outils/icone.py`.
- `donnees/listes_exemple/` : les 3 listes d'exemple et leur image (`python3 outils/image_exemple.py`).
- Icônes dessinées (`scripts/ui/icones.gd`), visage kawaii et peau claire (`outils/visages.py`), vignettes de l'atelier (`scripts/ui/vignettes.gd`).
- La voix des cartes n'est pas un fichier : c'est la synthèse vocale de l'iPad (choix de la voix et du débit dans l'espace parents).
