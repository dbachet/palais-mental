# Palais mental 3D : plan du jeu iPad

Ce fichier suffit pour reprendre le travail. Si la session est coupée, il suffit de dire « continue » : le coordinateur relit ce fichier, regarde la section **État**, puis reprend à la première étape qui n'est pas faite.

- Branche : `claude/project-thread-qmwrfc`, partie de `main`. Rien n'est fusionné : c'est Damien qui décide de fusionner.
- Tout le jeu vit dans `jeu-3d/`. Aucun fichier du jeu web (racine, `js/`, `css/`, `data/`…) n'est modifié.
- Moteur : **Godot 4.7.2 stable**, la dernière stable au 2 décembre 2026 (la 4.8 n'est qu'en rc1, sortie le 27 novembre). Pas de changement de version en cours de route.

---

## État

| Étape | Contenu | État |
|---|---|---|
| 0 | Plan validé par Damien | ✅ validé le 2 décembre 2026 |
| 1 | Personnage qui marche dans un village vide, sur l'iPad | ✅ fait, installé et testé sur l'iPad le 2 déc. 2026 (marche et course OK) |
| 2 | Le village : 6 maisons, nature, entrer et sortir | ✅ fait dans le cloud (tests, budget, export) ; reste la mesure des images/s sur l'iPad |
| 3 | Les listes : lecture du format, saisie dans le jeu, stockage | ✅ fait dans le cloud (tests, export) ; écart (Damien, 2 déc.) : listes saisies à la main dans le jeu comme dans l'app web, pas d'URL ; reste l'essai sur l'iPad |
| 4 | Découvrir (devenu « Apprendre », 7b) : objets à trouver, cartes, voix, pause, tableaux | ✅ fait dans le cloud (tests, budget, export, captures) ; reste l'essai sur l'iPad (voix iOS, sons, toucher) |
| 3b | Corrections après le test de l'étape 3 sur l'iPad : emoji invisibles, éditeur à deux colonnes sans défilement de fenêtre, sélecteur de photos iOS natif (plugin compilé sur le Mac) | ✅ fait dans le cloud ; plugin compilé sur le Mac du premier coup (SDK iPhoneOS 27.2, 2 déc.) et inclus dans la version envoyée (ios-etape4) ; reste l'essai sur l'iPad |
| 5, 5b | Se rappeler (devenu « Interrogation », 7b) : niveaux, boîtes, Ninja, QCM, paires, sauvegarde | ✅ fait dans le cloud (90 tests, budget, export, captures), avec les retours de Damien (toucher en espace écran, visionneuse d'image, pincement de la caméra) ; reste l'essai sur l'iPad ; 5b (retours de Damien) : toucher court à gauche = sélection (le joystick démarre en glissant ou après 0,25 s), dictée des mots et des langues portée de l'app web (clavier à l'écran, sans chronomètre) : fait dans le cloud, reste l'essai sur l'iPad |
| 6 | Atelier : habiller, accessoires, maquillage, étoiles ; visage kawaii | ✅ fait dans le cloud (112 tests, budget, export, captures) : visage kawaii dessiné par shader, 4 teintes de peau, 2 tenues et leurs mélanges, 4 coiffures, 8 accessoires, maquillage, achats et tenue gardée (schéma 3), atelier devant le miroir de Ma maison ; reste l'essai sur l'iPad (rendu Mobile du visage, toucher des vignettes) |
| 7 | Jeu libre : meubler sa maison, temps de jeu du jour | ✅ fait dans le cloud (121 tests, budget, export, captures) : décorer Ma maison sur une grille (poser, glisser, appui long pour ranger, quart de tour), 6 meubles offerts + meubles gagnés + gourmandises, placement sauvegardé (schéma 4) ; temps de jeu du jour de l'app web (5 min, +5 min pour 5 étoiles, 20 min au plus) compté seulement dans Ma maison, retour doux sur la place ; reste l'essai sur l'iPad |
| 7b | Retour iPad : « Apprendre » et « Interrogation » comme l'app web, objets toujours visibles | ✅ fait dans le cloud (124 tests, budget, export, captures en Compatibility et en rendu Mobile) ; reste l'essai sur l'iPad |
| 7c | Retour iPad : listes qui défilent au doigt, objets posés sur les meubles | ✅ fait dans le cloud (136 tests, budget, export, captures) ; reste l'essai sur l'iPad |
| 8 | Finitions, performances mesurées, réinstallation hebdomadaire | ✅ fait dans le cloud (149 tests, budget, export, captures) : réglages de la voix dans l'espace parents (voix par langue, vitesse, « Essayer la voix »), `installer_ipad.sh` en une commande pour chaque semaine, 30 images/s monde figé sans doigt, paquet du jeu 20,7 → 15,1 Mo, README et ASSETS à jour. **Reste à Damien** : (1) une séance de test complète avec sa fille (tous les modes, l'atelier, Ma maison, les réglages de la voix) ; (2) relever les images/s, appels de dessin et mémoire (toucher à 3 doigts) sur la place, dans une maison en Apprendre et en Interrogation, à l'atelier et dans Ma maison meublée ; (3) réinstaller par-dessus avec `TEAM_ID=… ./outils/installer_ipad.sh` et vérifier que les étoiles, les listes et Ma maison sont toujours là |

Écarts au plan (chaque étape note ici ses écarts) :
- 2 déc. 2026, assets : les 13 packs ont été téléchargés sur le Mac (tous CC0), avec l'inventaire dans `jeu-3d/_telechargements/INVENTAIRE.md` sur le Mac et une copie dans les fichiers du projet (`jeu-3d/sources/`). Les packs Quaternius sont la version gratuite [Standard] d'itch.io (leur site ne passe plus par Google Drive). Cette version n'a qu'**un corps féminin** (`Superhero_Female_FullBody`) et **2 tenues féminines** complètes (Peasant, Ranger), plus 20 pièces séparées et 5 coiffures. Le tout partage un squelette de 65 os (nommage UE5), avec l'os de la tête `Head`. Pour compenser : variantes de couleur (textures BaseColor du pack et teinte du matériau), mélange des pièces, et accessoires construits par code. La tête vient du corps de base, découpée une fois par les poids d'os (`Head` et `neck_01`), avec `outils/preparer_personnage.gd`. Animations : `UAL1_Standard.glb` (Idle, Walk, Jog_Fwd, Interact, PickUp_Table, Dance), copiées dans `assets/quaternius/genere/animations.res`.
- 2 déc. 2026, étape 1 : pour que les pieds ne glissent pas à la taille enfant (1,10 m), la marche est à 0,95 m/s et la course à 3 m/s (au lieu de 3 et 5). Le visage Quaternius est réaliste, avec une expression neutre : l'effet kawaii est **reporté à l'étape 6**, avec une tête plus grosse (×1,5), de grands yeux et des joues roses par Decal. La peau ne peut que foncer, car le pack n'a que la texture Dark ; une peau plus claire demandera une texture éclaircie à l'étape 6.

---

## 1. Réponses de Damien (2 décembre 2026)

1. **Adresse des listes** : Damien ne savait pas quoi faire, donc c'est moi qui décide (voir §5) : un dépôt GitHub public dédié, avec des étapes pas à pas pour lui.
2. **Types de listes** : les trois, c'est-à-dire révision, mots à réécrire et mots de langue.
3. **Écriture** : aucune saisie au clavier. Elle s'auto-évalue partout (« Je savais / À revoir »), et choisir une réponse en la touchant reste permis (QCM, paires).
4. **Images des leçons** : oui, en fichiers posés à côté de la liste.
5. **Personnage** : une fille chibi.
6. **Temps de jeu** : même règle que l'app web (5 min offertes par jour, jusqu'à 20 min). La révision ne consomme jamais ce temps.
7. **Matériel** : iPad avec puce A16 (iPad 11e génération, 2025), version « 27.0.1 » (iPadOS 27.0.1). La version de macOS et celle de Xcode seront vérifiées à l'étape 1.
8. **Réseau** : un environnement cloud « palais-mental », qui autorise kenney.nl, quaternius.com et Google Drive, a été créé le 2 décembre. La session actuelle ne peut pas basculer dessus, donc les packs sont téléchargés sur le Mac de Damien (voir §6).

Autre décision : la progression du jeu 3D est **séparée** de celle de l'app web. Il n'y a pas de synchronisation, mais une sauvegarde locale qui survit aux réinstallations.

---

## 2. Les exercices de référence (branche `monde-virtuel`)

Le jeu 3D reprend la **logique pédagogique** de ces exercices, pas leur interface.

| Exercice | Ce qu'il fait réviser | Où il est implémenté (branche `monde-virtuel`) | Dans le jeu 3D |
|---|---|---|---|
| **Format « révision »** | Des blocs séparés par une ligne vide. `# Titre` donne une leçon. Un bloc dont toutes les lignes ont `=` ou `\|` donne une question par ligne. Tout autre bloc est une leçon sans titre. `[📷 n]` place l'image n. | `js/revision.js` : `blocs()`, `parse()`, `memeCle()`, `memeSecondeCle()` | Porté **à l'identique** en GDScript (`scripts/listes/format_revision.gd`), avec les mêmes messages d'erreur, et vérifié par des tests sur les mêmes textes. |
| **Révision : Apprendre** | Voir la question et sa réponse, ou la leçon entière, autant de fois qu'elle veut. Rangement sur les objets dans l'ordre du texte. | `js/revision.js` : `demarrer()`, `piece()`, `choisir()`, `htmlApprendre()`, `lire()` | **Apprendre** (étape 4, d'abord appelé « Découvrir ») : les objets sont posés, bien visibles, sur leurs cachettes ; elle touche un objet ; le monde se fige et la carte s'affiche, avec la voix. |
| **Révision : Se rappeler** | Une question, puis « Voir la réponse », puis « Je savais » ou « À revoir ». Une leçon : un indice selon le niveau (titre et 5 mots, puis titre seul, puis rien), puis « Voir le cours », puis 0, ½ ou 1 point. 80 % des points font monter d'un niveau, sans jamais redescendre. Niveaux 1, 2 puis Ninja. Boîtes 0 à 3. | `js/revision.js` : `htmlRappel()`, `indice()`, `verdict()`, `finRappel()` ; réglages `REVISION`, `CARTES`, `ECONOMIE.seuilPassageNiveau` dans `data/lieux.js` | **Interrogation** (étape 5, d'abord appelé « Se rappeler »), avec les mêmes règles et les mêmes nombres, sur les mêmes objets qu'Apprendre (comme `renderPieceSession()`). |
| **Mots à réécrire : Apprendre** | Le mot est lu à voix haute, puis s'anime lettre par lettre (agrandissement, rose vif), avec un curseur de vitesse et « Rejouer ». | `js/app.js` : `startApprentissage()`, `prepareWordAnimation()`, `startWordAnimation()` (l. 880-1254) | Apprendre (étape 4) : même animation en 3D sur la carte, même voix, même curseur de vitesse. |
| **Mots à réécrire : S'entraîner** | Dictée en cases de lettres, avec plus de lettres à trouver à chaque niveau, puis Ninja (mot entier et cases pièges). Chronomètre. Interrogation complète. 80 % pour monter. | `js/app.js` : `startInterrogationBase()`, `showInterrogationQuestion()`, `validateAnswer()`, `finishInterrogationLevel()` (l. 1295-2070) ; `TEMPS` dans `data/lieux.js` | **Sans clavier**, comme l'a demandé Damien. Le mot est dit à voix haute, elle l'épelle dans sa tête ou sur papier, touche « Voir le mot », qui s'anime lettre par lettre, puis répond « Je savais / À revoir ». Le niveau règle l'indice : au niveau 1, des lettres déjà montrées (cases visibles, comme l'app web) ; au niveau 2, seulement le nombre de lettres ; en Ninja, rien. **Pas de chronomètre** (trouble de la double tâche). |
| **Mots de langue** | `mot = traduction` ; la langue montrée et la langue à écrire ; voix dans chaque langue. | `js/app.js` : `addLangList()`, `translationsOf()`, `speakCurrent()` (l. 343-364, 840-860, 1563-1580) ; `LANGUES` dans `data/lieux.js` | Même déroulé que les mots, avec le mot de départ dit dans sa langue et la traduction révélée puis dite dans la sienne. |
| **QCM** | La question et 4 réponses, les mauvaises tirées des autres questions. Le QCM ne monte pas une carte au-delà de « ça vient ». | `js/jeux-cartes.js` (`showQcm()`, `playable()`) ; `CARTES` dans `data/lieux.js` | Mini-jeu au **coffre** de chaque maison (étape 5) : 4 grosses bulles à toucher. |
| **Paires** | Relier chaque question à sa réponse, en manches de 5, sans changer de boîte. | `js/jeux-cartes.js` | Mini-jeu au coffre (étape 5) : toucher une question puis sa réponse. |
| **Écrire la réponse** | Saisie au clavier. | `js/jeux-cartes.js` | **Écarté** : pas de saisie (réponse 3 de Damien). |
| **Mots à travailler** | Les éléments ratés, qu'on peut retravailler seuls. | `js/app.js` : `startInterrogationOnWords()` (l. 4062) ; `Revision.demarrer(…, ids)` | Les objets « à revoir » brillent en orange dans la maison ; « M'interroger sur ceux-là » ne lance que ceux-là. |
| **Mélanger plusieurs listes** | Mots de plusieurs listes tirés ensemble. | `js/app.js` : `startMix()` (l. 2396-2469) | **Écarté** : une maison égale une liste, c'est le principe des lieux. |

Les réglages chiffrés (80 %, boîtes, 5 mots d'indice, 4 réponses minimum pour un QCM…) sont recopiés dans `jeu-3d/donnees/reglages.gd` avec leur source en commentaire.

---

## 3. Le jeu

**Le village.** Un petit village low-poly kawaii, environ 60 m × 60 m, avec une place centrale, des chemins, des arbres et des fleurs. Il y a **6 maisons** :

- les **maisons 1 à 5** reçoivent chacune une liste ;
- la **maison 6** est la sienne : on y joue librement, on la meuble et on y trouve l'atelier pour s'habiller.

Une maison sans liste a ses volets fermés et un petit panneau « bientôt ».

**Se déplacer.** Vue à la 3e personne. Le joystick virtuel est sous le pouce gauche ; on fait tourner la caméra en glissant à droite, et elle se replace d'elle-même derrière le personnage. Pas de saut, pas de chute, pas de danger.

**Interagir.** On touche directement l'objet (rayon depuis la caméra), ou on appuie sur le gros bouton contextuel qui apparaît près d'un objet (« 🔍 Regarder », « 🚪 Entrer »).

**Dans une maison (liste).** Les maisons ont 1 ou 2 pièces, avec **12 cachettes par pièce** (sur un meuble, dans une étagère, sous un coussin…). Chaque élément de la liste (mot, question ou leçon) est rangé dans une cachette, dans l'ordre du texte, et **n'en change plus** : c'est la méthode des lieux.

- Jusqu'à 12 éléments : une pièce.
- Jusqu'à 24 : un étage s'ouvre.
- Au-delà de 24 : plusieurs éléments partagent une cachette, comme dans l'app web.

La progression d'un élément suit **sa clé**, comme dans `memeCle()` : corriger le texte ne fait rien perdre.

**Les trois façons de jouer dans une maison**, choisies devant la porte :

1. **Apprendre** (d'abord appelé « Découvrir ») : chaque élément est rangé dans un objet bien visible, posé sur sa cachette, qui scintille doucement (« Choisis un objet et tape dessus pour voir ce qui y est rangé. »). Elle touche un objet. Le monde se fige (pause complète, joystick masqué) et la carte s'ouvre en plein écran : l'objet et sa cachette, texte gros, voix, image. Elle la ferme, puis le monde repart. La première fois, chaque objet vu lui est **donné** : elle pourra s'en servir en jeu libre.
2. **Interrogation** (d'abord appelé « Se rappeler ») : **les mêmes objets aux mêmes cachettes**, comme dans la pièce de l'app web (retour de Damien, 2 déc. : « sur mental palace, on voyait les objets »). Chaque objet a un repère d'état : à faire (halo doux), à revoir (orange), réussi (coche verte). Elle touche un objet (« Choisis un objet : te souviens-tu de ce qui y est rangé ? ») ; le monde se fige, l'indice s'affiche, elle répond pour elle-même (ou écrit le mot, pour les mots et les langues), puis révèle la réponse et s'auto-évalue. Une session dure **une pièce**, soit 12 éléments au plus : c'est court, pour le TDAH.
3. **Le coffre** : QCM ou paires, quand la liste s'y prête (mêmes conditions que `playable()`).

**Jamais de réponse en se déplaçant.** Toute question met l'arbre de scène en pause (`get_tree().paused = true`) ; seule l'interface tourne. Il n'y a pas de chronomètre, une seule consigne à la fois, et un bouton 🔊 sur chaque texte.

**Récompenses.**

- **Étoiles** : 5 par session « Interrogation » terminée et 3 par « Apprendre » terminée, comme l'app web. Au QCM et aux paires, 1 par bonne réponse du premier coup.
- **Objets trouvés** : ils vont dans le sac et servent à meubler sa maison.
- **Niveau gagné** : un meuble offert.
- **Liste Ninja** : la maison devient dorée, avec des étincelles.
- Les étoiles s'échangent à l'atelier contre des vêtements, des accessoires et du maquillage, et contre du temps de jeu (5 min pour 5 ⭐, jusqu'à 20 min par jour).

**Jeu libre** (maison 6 et promenade dans le village) : elle place des meubles sur une grille (taper pour poser, glisser pour déplacer, appui long pour ranger) et choisit sa tenue. Ce mode consomme le temps de jeu du jour ; quand il est fini, un message doux la ramène sur la place, et la révision reste toujours ouverte.

**Personnage.** Une fille chibi. Le corps de base et les vêtements viennent des packs modulaires Quaternius ; l'effet chibi vient d'une tête agrandie (os de la tête × 1,35) et de jambes raccourcies, réglés par code sur le `Skeleton3D`. On peut changer :

- les **vêtements** : haut, bas, chaussures, robes ;
- les **accessoires** : chapeaux, lunettes, nœuds, sacs ;
- les **cheveux** : coupes du pack et couleur ;
- le **maquillage** : yeux, joues, lèvres, paillettes. Ce sont des textures de visage PNG en couches, générées par script, appliquées sur un `Decal` devant le visage pour ne pas dépendre des UV du modèle ;
- les **couleurs** : chaque pièce a une couleur choisie dans une palette pastel.

Les accessoires absents des packs (lunettes rondes, nœud, couronne) sont des maillages simples construits par code (`SurfaceTool`) et enregistrés en `.tres` texte.

---

## 4. Architecture

```
jeu-3d/
├── PLAN.md                  ce fichier
├── README.md                installer, jouer, ajouter une liste
├── ASSETS.md                chaque pack : nom exact, version, adresse, licence CC0, fichiers gardés
├── project.godot            texte, rendu Mobile, orientation paysage
├── export_presets.cfg       préréglage iOS (texte, sans secret)
├── outils/
│   ├── godot.sh             télécharge Godot 4.7.2 Linux et le modèle d'export iOS dans .outils/ (ignoré par git)
│   ├── tests.sh             import, puis tests, puis essai de lancement sans écran
│   ├── capture.sh           capture d'écran sous xvfb (rendu Compatibility), pour relire visuellement
│   ├── exporter_ios.sh      projet Xcode dans build/ios/ (ignoré par git)
│   ├── installer_ipad.sh    sur le Mac, chaque semaine : Godot macOS, plugin, export si besoin, compiler, signer, installer (xcodebuild + devicectl)
│   ├── assets.sh            sur le Mac : télécharger les packs, ne garder que les fichiers listés dans ASSETS.md
│   └── visages.py           génère les textures de maquillage (Pillow)
├── assets/                  GLB et PNG retenus, rangés par pack (fichiers versionnés)
├── donnees/
│   ├── reglages.gd          les nombres de l'app web, avec leur source
│   ├── village.cfg          place des maisons, chemins, décor (texte)
│   ├── maisons/*.cfg        pièces, meubles et 12 cachettes par pièce (texte)
│   ├── garde_robe.cfg       pièces de tenue, prix, couleurs
│   └── listes_exemple/      3 listes intégrées, utilisées sans réseau ni cache
├── scenes/                  peu de .tscn, écrits à la main ; tout le reste est assemblé par code
│   ├── principal.tscn
│   ├── village.tscn
│   ├── interieur.tscn
│   └── ui/*.tscn
├── scripts/
│   ├── autoload/            Sauvegarde, Listes, Progression, Voix, TempsJeu, Evenements
│   ├── monde/               joueuse, caméra, joystick, village, intérieur, cachettes, porte
│   ├── listes/              format_revision.gd, format_mots.gd, format_langue.gd, telechargement.gd, cache.gd
│   ├── jeu/                 decouvrir.gd, rappel.gd, qcm.gd, paires.gd, niveaux.gd
│   ├── perso/               assemblage du personnage, chibi, maquillage, garde-robe
│   └── ui/                  cartes, animation des lettres, atelier, sac, réglages parents
└── tests/
    ├── lancer_tests.gd      lanceur maison (extends SceneTree), code de sortie ≠ 0 en cas d'échec
    └── test_*.gd            un fichier par sujet
```

**Choix techniques, et pourquoi :**

- **Rendu « Mobile » (Metal sur iOS)** plutôt que Compatibility : de meilleures ombres et une meilleure lumière pour le même coût sur A16, et c'est le moteur prévu pour iOS dans Godot 4.7. Les captures du cloud passent par Compatibility, parce qu'il n'y a pas de GPU dans le conteneur ; seul l'iPad fait foi pour le rendu final.
- **Scènes assemblées par code depuis des fichiers `.cfg` texte** : la consigne exclut toute manipulation dans l'éditeur, et un `.tscn` écrit à la main avec beaucoup de nœuds est fragile. Les `.tscn` restent petits (une racine et des scripts). Les GLB sont importés en ligne de commande (`godot --headless --import`).
- **Pas d'extension tierce** (ni GUT, ni joystick du commerce) : un petit lanceur de tests et un joystick écrits ici. Moins de dépendances à télécharger, et rien qui casse avec la version du moteur.
- **Voix** : `DisplayServer.tts_speak()`, la synthèse vocale d'iOS, avec une voix française, ou anglaise, espagnole ou allemande pour les langues. Aucun fichier son de voix.
- **Police** : celle intégrée à Godot (aucun fichier en plus), en 30 px au minimum, interligne 1,4, texte foncé sur fond crème, jamais en italique ni en majuscules.
- **Pause** : `get_tree().paused`. Les nœuds d'interface ont `process_mode = ALWAYS` et le monde `PAUSABLE`.
- **Sauvegarde** : `user://sauvegarde.json`, écrite de façon atomique (fichier temporaire puis renommage), avec 3 copies tournantes (`.1`, `.2`, `.3`), un numéro de schéma et des migrations.
- **Réinstallation hebdomadaire** : sur iOS, `user://` est dans le conteneur de l'app. Réinstaller **par-dessus** (même identifiant de bundle, même équipe) garde ce conteneur ; seul « Supprimer l'app » l'efface. L'identifiant **`fr.palaismental.jeu3d`** est figé pour toujours. On active aussi « accessible depuis l'app Fichiers » dans l'export iOS : Damien peut ainsi copier la sauvegarde à la main, par sécurité.
- **Tests en ligne de commande** :
  - `outils/tests.sh` télécharge Godot si besoin, importe, lance `tests/lancer_tests.gd`, puis démarre la scène principale sans écran pendant 600 images. L'étape échoue si le journal contient `ERROR` ou `SCRIPT ERROR`.
  - Le parseur révision est testé sur les exemples de `js/revision.js` et sur des cas d'erreur.
  - Une partie automatique (`tests/test_partie.gd`) joue une session entière par code (trouver, révéler, noter) et vérifie les niveaux et la sauvegarde.

---

## 5. Les listes : saisies à la main dans le jeu

**Changement décidé par Damien le 2 décembre 2026** : il n'y a pas d'URL ni de dépôt en ligne. Les listes s'ajoutent à la main dans le jeu, comme dans l'app web (écran de création et d'édition de liste, `js/revision.js` `initEditeur()`, `apercu()`, `choisirImage()`, et `js/images.js`). Le reste de cette section remplace l'ancien plan.

- **Espace parents** (protégé par un calcul) : pour chaque maison de 1 à 5, « Créer / Modifier la liste ».
  - On choisit le type : révision, mots, ou langue (avec la langue montrée, la langue à écrire et ⇄).
  - On donne un nom, puis on tape ou colle le texte dans une grande zone de saisie, avec le clavier iOS. Le format est exactement celui de l'app web.
  - L'aperçu des blocs et les messages d'erreur sont les mêmes que dans l'app web. On ne peut pas enregistrer tant qu'il reste une erreur.
  - « 📋 Copier la consigne pour IA » copie la consigne de `copierConsigne()`.
- **Images** : « 📷 Image » sur un bloc leçon, ou « 🖼️ Ajouter un bloc image », insère le marqueur `[📷 n]` dans le texte.
  - On choisit l'image avec le sélecteur natif d'iOS si Godot 4.7.2 le permet. Sinon, on passe par le dossier « Palais mental › images_a_importer » de l'app Fichiers, montré en vignettes.
  - L'image est réduite à 1600 px au plus (JPEG à 0,85).
- **Stockage** : `user://listes/` (textes, images, métadonnées), écrit de façon atomique. Une réinstallation par-dessus le garde.
- **Au premier lancement**, les 3 listes d'exemple remplissent les maisons 1 à 3.
- **Corriger une liste** garde l'objet et la progression de chaque élément reconnu (`memeCle()` puis `memeSecondeCle()`).
- **Aucune requête réseau** dans le jeu.

---

## 6. Assets : packs CC0 uniquement

Le conteneur cloud n'atteint ni kenney.nl, ni quaternius.com, ni itch.io. Les packs sont donc téléchargés **sur le Mac de Damien**, par une session Claude lancée sur son Mac (Remote Control) avec `outils/assets.sh`, dans `~/Projects/palais-mental/jeu-3d/assets/`. Ils sont ensuite recopiés dans le cloud. Seuls les fichiers retenus sont versionnés ; les zips d'origine ne le sont pas.

| Pack | Auteur | Sert à |
|---|---|---|
| **Universal Base Characters** | Quaternius | corps de la fille (rig humanoïde standard), cheveux |
| **Modular Character Outfits – Fantasy** | Quaternius | vêtements et chapeaux, compatibles avec le rig ci-dessus |
| **Universal Animation Library** | Quaternius | repos, marche, course, coucou, joie, s'asseoir, ramasser |
| **Fantasy Town Kit** | Kenney | maisons, murs, toits, portes, fenêtres, chemins, clôtures, lanternes |
| **Nature Kit** | Kenney | arbres, buissons, fleurs, rochers, herbe |
| **Furniture Kit** | Kenney | meubles intérieurs, qui portent aussi les cachettes |
| **Food Kit** | Kenney | objets à trouver (gâteaux, fruits, tasses…) |
| **Mobile Controls** | Kenney | dessins du joystick et des boutons |
| **UI Pack** | Kenney | panneaux, boutons, cases |
| **Particle Pack** | Kenney | étincelles des objets à trouver et de la maison Ninja |
| **Interface Sounds** | Kenney | sons de boutons, d'ouverture et de réussite |
| **Impact Sounds** | Kenney | bruits de pas |
| **Music Jingles** | Kenney | petites musiques de récompense (pas de musique de fond, pour rester calme) |

**Pas de KayKit**, bien que le pack soit CC0 : il n'est distribué que par itch.io, dont le téléchargement passe par une page de paiement « 0 € » qu'on ne peut pas automatiser proprement. Kenney couvre les mêmes besoins.

**Règle de repli unique** : si un pack Quaternius ci-dessus a disparu ou n'a pas le rig annoncé, on prend **Ultimate Modular Women** (Quaternius, CC0) pour le corps et les tenues. L'écart est noté ici.

`ASSETS.md` donne pour chaque pack la version téléchargée, la date, la licence et la liste des fichiers gardés.

---

## 7. Budget de performances (iPad A16)

L'écran fait 2360 × 1640, et la cible est **60 images/s stables**, sans chauffe sur une séance de 30 min.

| Poste | Budget |
|---|---|
| Résolution 3D | échelle 0,8 (environ 1890 × 1310), interface en pleine résolution |
| Anticrénelage | FXAA, MSAA désactivé |
| Appels de dessin | 250 au plus dehors, 150 au plus dans une maison |
| Triangles visibles | 300 000 au plus |
| Lumière | 1 soleil, ombres sur 1 cascade en 2048 px jusqu'à 30 m ; ciel procédural et lumière ambiante. Pas de SSAO, SSR, SSIL, SDFGI, VoxelGI, brouillard volumétrique ni éclairage précalculé. |
| Lumières ponctuelles | 4 au plus à l'intérieur, sans ombres |
| Végétation | herbe et fleurs en `MultiMesh` ; arbres avec plages de visibilité (disparition au-delà de 45 m) |
| Textures | 1024 px au plus, compression ASTC (`import_etc2_astc`) |
| Intérieurs | une scène chargée à part (le village est mis de côté), entrée en moins de 1,5 s |
| Mémoire | moins de 1,2 Go |
| Taille de l'app | moins de 300 Mo |
| Démarrage | moins de 6 s jusqu'au village |
| Économie | 30 images/s quand le monde est en pause et quand un menu est ouvert |

**Mesure.**

- Un toucher à 3 doigts affiche un compteur : images par seconde, appels de dessin, triangles, mémoire. Damien relève les valeurs sur l'iPad aux étapes 1, 2 et 8.
- Dans le cloud, `tests.sh` vérifie les appels de dessin et les triangles du village grâce aux moniteurs `Performance`. Ces chiffres ne dépendent pas du GPU.

---

## 8. Étapes

Chaque étape est livrée et testable seule, sur une branche à jour et commitée. Pour chaque étape, le coordinateur :

1. lance un sous-agent Opus avec une consigne autonome (fichiers, comportement attendu, critères) ;
2. relit le code ;
3. lance `jeu-3d/outils/tests.sh` ;
4. fait corriger si besoin, puis commite ;
5. met à jour **État**, « Fait / Reste / Écarts » et passe à la suite.

Il ne s'arrête que pour une action manuelle de Damien.

### Étape 1 : un personnage qui marche dans un village vide, sur l'iPad
- **Livrable** : projet Godot 4.7.2 ; scripts `outils/` (godot, tests, capture, export iOS, installation, assets) ; joueuse Quaternius animée (repos, marche, course) avec la tête chibi ; joystick virtuel ; caméra 3e personne ; un sol herbeux de 60 × 60 m avec des bords doux (pas de chute) ; un compteur de performances.
- **Tests (cloud)** : import sans erreur ; lancement sans écran pendant 600 images ; test du joystick (une entrée simulée fait avancer le personnage dans la bonne direction relative à la caméra) ; capture d'écran relue ; export du projet Xcode réussi.
- **Actions de Damien** : approuver la session sur son Mac (téléchargement des packs et installation), installer ou mettre à jour Xcode, ajouter son identifiant Apple dans Xcode, activer le mode développeur sur l'iPad, lancer l'installation, puis faire confiance au développeur sur l'iPad. Le pas-à-pas exact sera donné à ce moment-là.
- **Critère de fin** : elle se promène sur l'iPad à 60 images/s.

### Étape 2 : le village
- **Livrable** : `village.cfg` et l'assemblage par code ; 6 maisons Fantasy Town (couleurs pastel différentes, porte, nom et numéro) ; chemins, place, arbres, fleurs, lanternes ; collisions simples (boîtes) ; entrée et sortie d'une maison avec un fondu ; intérieurs vides avec meubles, 12 cachettes par pièce, dans `maisons/*.cfg`.
- **Tests** : chaque maison est atteignable à pied depuis la place (test de navigation sur une grille) ; budget d'appels de dessin et de triangles respecté ; aller-retour dans les 6 maisons sans erreur ; captures.
- **Action de Damien** : réinstaller et relever les images/s sur la place et dans une maison.

### Étape 3 : les listes
- **Livrable** : port exact de `parse()`, `memeCle()` et `memeSecondeCle()` de `js/revision.js`, du découpage des mots de `js/app.js` (`split(/[\n,]+/)` et apostrophes normalisées) et de `parseCards()` pour les langues ; téléchargement depuis le dépôt de listes et cache ; listes d'exemple ; panneau de la maison avec le nom de la liste ; espace parents (adresse, erreurs de listes, « Recharger »).
- **Tests** : au moins 30 cas de parseur, dont tous les messages d'erreur ; cache hors ligne simulé ; empreinte inchangée donc pas de téléchargement ; liste corrigée qui garde la progression de ses éléments.
- **Action de Damien** : créer `palais-mental-listes` en suivant le pas-à-pas, y déposer une vraie liste et vérifier qu'elle apparaît sur l'iPad.

### Étape 4 : Découvrir
- **Livrable** : objets à trouver (Food Kit et Furniture, scintillants) rangés dans les cachettes selon l'ordre du texte ; pause du monde ; cartes en plein écran (question et réponse ; leçon avec image zoomable ; mot avec animation des lettres et curseur de vitesse ; langue avec deux voix) ; voix ; objets donnés au sac ; fin de « Découvrir » avec les étoiles.
- **Tests** : la partie automatique trouve les 12 objets ; le monde est bien figé pendant chaque carte (la position de la joueuse ne change pas malgré l'entrée simulée du joystick) ; rangement stable à l'édition de la liste.

### Étape 5 : Se rappeler, coffre, niveaux, sauvegarde
- **Livrable** : Se rappeler (indices selon le niveau, révéler, auto-évaluation 2 ou 3 boutons) ; boîtes, 80 %, Ninja ; maison dorée ; « Me rappeler ceux-là » ; coffre avec QCM et paires ; sauvegarde atomique, copies tournantes, migrations.
- **Tests** : mêmes résultats que l'app web sur des scénarios écrits à la main (points, niveau, boîtes) ; sauvegarde coupée en pleine écriture, puis relue sans perte ; montée de version de schéma.

### Étape 6 : l'atelier du personnage
- **Livrable** : atelier dans la maison 6 (miroir) ; vêtements, chapeaux, cheveux, couleurs, accessoires construits par code ; maquillage par textures de visage (`outils/visages.py`) ; achats avec les étoiles ; tenue visible partout.
- **Tests** : chaque combinaison de pièces s'assemble sans erreur sur le squelette ; achat, puis tenue gardée après relance ; captures de 6 tenues.

### Étape 7 : jeu libre
- **Livrable** : meubler la maison 6 sur une grille (poser, glisser, appui long pour ranger) avec les objets gagnés et les meubles offerts ; temps de jeu du jour (5 min offertes, +5 min pour 5 ⭐, 20 min au plus, décompte seulement quand l'app est à l'écran et qu'on la touche) ; retour doux sur la place.
- **Tests** : placement sauvegardé et relu ; le temps ne baisse pas pendant la révision ni en pause ; plafond respecté.

### Étape 8 : finitions
- **Livrable** : sons ; réglages parents (voix, vitesse, volume) ; `README.md` du jeu ; `installer_ipad.sh` prêt pour la réinstallation de chaque semaine (une commande) ; corrections de performances d'après les relevés de Damien.
- **Action de Damien** : séance de test complète avec sa fille, relevés de performances, puis réinstallation par-dessus pour vérifier que la sauvegarde est conservée.

---

## 8 ter. Retours de Damien sur l'iPad (version ios-etape4, 2 déc. 2026)

- Découvrir : certains objets sont difficiles à toucher, cachés par une table ou par le personnage, ou en hauteur. Correction confiée à l'étape 5 : sélection au toucher en espace écran, bouton à 2 m en distance horizontale, et repère visible à travers les meubles.
- Image agrandie : on veut pouvoir s'y déplacer. Correction confiée à l'étape 5 : glisser, pincer de ×1 à ×4, double toucher.
- Zoom de la caméra en pinçant sur la moitié droite de l'écran, borné et mémorisé. Ajouté à l'étape 5.
- Pas d'autre remarque : il n'a rien signalé sur le sélecteur de photos ni sur les voix.

## 8 bis. Idées de Damien pour plus tard

- **2 déc. 2026, les images en tableaux** : les images des leçons deviennent des tableaux accrochés aux murs des maisons. On les consulte en allant se placer devant (le monde se fige et l'image s'affiche en grand, zoomable). C'est prévu à l'**étape 4** (Découvrir) : un tableau par image, rangé sur un mur de la pièce dans l'ordre du texte, à côté de la cachette de sa leçon.

- **2 déc. 2026, sauter** : pouvoir sauter (bouton à droite, animations Jump_Start, Jump_Loop et Jump_Land de la bibliothèque Quaternius). À faire **après l'étape 8**. **Avancé** au premier retour de l'enfant (« on peut pas sauter ») : fait, voir le Journal, « Saut (retour de l'enfant) ».

## 9. Reprendre le travail

```bash
cd jeu-3d
./outils/godot.sh     # télécharge Godot 4.7.2 et le modèle iOS dans .outils/ (une seule fois)
./outils/tests.sh     # import, tests, puis lancement sans écran ; doit finir sur « TOUT EST VERT »
```

Ensuite, lire **État** et la sous-section de l'étape en cours (Fait / Reste / Écarts), puis reprendre. Les faits durables sur le projet sont aussi dans la mémoire du projet (`jeu-3d`).

---

## Journal des étapes

### Étape 1
- **Fait (cloud)** :
  - Godot 4.7.2 ; `outils/` (godot, tests, capture, export iOS, installation sur l'iPad, préparation du personnage) ;
  - le village vide (60 × 60 m, clôture, arbres, fontaine en primitives) ;
  - le joystick multitouch, la caméra 3e personne et le compteur à 3 doigts (et F3) ;
  - la fille Quaternius chibi animée : repos, marche, course ;
  - 19 tests verts et le projet Xcode exporté.
  - Coût du personnage : 16 appels de dessin et environ 27 000 primitives.
- **Testé sur l'iPad le 2 déc.** : la fille marche et court. 60 images/s stables en marchant et en courant (relevé de Damien). Pièges de la première installation : sur un iPad sous contrôle parental, le mode développeur peut s'activer, mais « Installation d'apps » doit être autorisée pendant l'installation ; l'erreur « No profiles for 'fr.palaismental.jeu3d' » est corrigée en choisissant la Personal Team (onglet All) avec l'iPad comme destination.
- **Reste** : rien. Le projet Xcode a été copié sur son Mac dans `~/Projects/palais-mental/jeu-3d/_telechargements/ios-etape1/ios/PalaisMental.xcodeproj` ; la première installation se fait dans Xcode (Personal Team, puis ⌘R).
- **Transfert vers le Mac** : `device_commit_files` refuse plus de 25 Mo par fichier. Le zip est donc coupé en morceaux de 20 Mo (`split -b 20m`), recollés et décompressés sur le Mac avec `device_bash`.
- **Assets dans le cloud** : les zips sont dans les fichiers du projet, `/mnt/project-files/jeu-3d/sources/` (assets-utiles.zip, images-ui.zip, INVENTAIRE.md), à décompresser dans `/home/user/sources-assets/`.
- **Écarts** : voir l'État ci-dessus.

### Étape 2
- **Fait (cloud)** :
  - `donnees/village.cfg` et `scripts/monde/village.gd` (remplace `village_vide.gd`). Place ronde avec fontaine, bancs et lanternes ; chemins vers les 6 maisons ; mare ; arbres, buissons, rochers, fleurs et herbe ; clôture.
  - 6 maisons Fantasy Town (`maison_exterieure.gd`), teintées en pastel par un shader sur les cases de `colormap.png` (murs, toit, bois, porte). Chacune a son numéro sur une plaque, son nom en grand au-dessus et un toit « pignon » ou « pointu ». Sans liste : volets fermés et panneau « Bientôt » (`definir_liste(bool)`). La maison 6 est « Ma maison ».
  - Rendu : maillages statiques fusionnés par matériau (`assembleur.gd`). La nature est découpée en tranches de 15 m qui disparaissent au-delà de 45 m (`visibility_range_end`). Fleurs et herbe en MultiMesh par tranche (herbe jusqu'à 30 m). Collisions simples : une boîte par maison, des cylindres pour les arbres et des boîtes pour les rochers, bancs et clôtures.
  - Entrer et sortir (`principal.gd`) :
    - un bouton « 🚪 Entrer » à moins de 1,8 m de la porte, ou toucher la porte (rayon sur la couche 8) ;
    - un fondu de 0,4 s ;
    - pour sortir : « Sortir » en haut à droite, ou la porte de la pièce ; la joueuse ressort devant sa porte, caméra derrière elle.
  - Intérieurs (`interieur.gd`, `donnees/maisons/maison_1..6.cfg`) :
    - pièces de 6 × 6 m meublées avec le Furniture Kit (chambre, cuisine, salon, bureau, salle de jeux) ;
    - 12 cachettes par pièce pour les maisons 1 à 5, avec des repères de debug cachés par défaut ;
    - Ma maison : un miroir, 4 meubles, pas de cachettes ;
    - le format accepte une 2e pièce (`pieces`, une section par pièce ; seule la 1re est construite pour l'instant) ;
    - éclairage : un OmniLight sans ombre, pas de soleil.
  - Bruits de pas (Kenney Impact Sounds), calés sur les pieds de l'animation : herbe dehors, bois dedans.
  - `outils/budget.sh` (16 points de vue) ; `capture.sh` a de nouvelles options (`pos`, `rot`, `entrer`, `cachettes`).
  - 29 tests verts, dont 10 nouveaux : `test_village.gd` et `test_maisons.gd`. Le projet Xcode est exporté.
  - Assets Kenney copiés : seulement les fichiers utilisés, 1,8 Mo (détail dans ASSETS.md).
- **Budget mesuré** (captures Compatibility, 1180 × 820, personnage compris) :
  - dehors : 79 à 125 appels de dessin (≤ 250) et 142 000 à 182 000 primitives (≤ 300 000), depuis la place dans les 4 directions, de haut, depuis les 4 coins et devant une maison ;
  - dedans : 20 ou 21 appels de dessin (≤ 150) et 17 000 à 21 000 primitives.
- **Reste** : réinstaller sur l'iPad et relever les images/s sur la place et dans une maison (compteur à 3 doigts). Premier essai sur l'iPad (2 déc.) : monde blanc et joueuse qui tombe en boucle, parce que les `donnees/*.cfg` n'étaient pas dans l'export (ce ne sont pas des ressources Godot). Corrigé avec `include_filter="donnees/*"`, et `tests.sh` lance maintenant le jeu depuis le `.pck` iOS exporté (étape 4/4) pour attraper ce genre d'oubli. Version corrigée envoyée dans `~/Projects/palais-mental/jeu-3d/_telechargements/ios-etape2b/ios/`.
- **Plugin SelecteurPhotos compilé** : la sortie de `outils/compiler_plugin_ios.sh` sur le Mac est dans `/mnt/project-files/jeu-3d/sources/plugin-ios.zip` (`.gdip` et `.a` debug et release). Pour exporter avec le plugin, il faut décompresser ce zip dans `jeu-3d/ios/plugins/selecteur_photos/`, un dossier ignoré par git. On exporte depuis une copie de travail propre (`git worktree add /home/user/export-wt HEAD`), pour ne pas emballer les fichiers d'un agent encore au travail.
- **Export pour l'iPad** : `TEAM_ID=<équipe> ./outils/exporter_ios.sh`. Le Team ID de Damien est dans la mémoire du projet, jamais dans le dépôt ; on peut aussi le lire dans le `project.pbxproj` d'un projet qu'il a déjà signé sur son Mac. Avec lui, Damien n'a plus qu'à ouvrir le projet et faire ⌘R.
- **Écarts et choix** :
  - **Village gardé en mémoire** pendant qu'on est dans une maison. Il est retiré de l'arbre (`remove_child`), donc ne coûte rien à l'image, au lieu d'être reconstruit : son assemblage (fusion, collisions) prend du temps et il ne pèse que quelques Mo. L'intérieur, petit, est reconstruit à chaque entrée et libéré à la sortie. Le test fait 12 allers-retours sans fuite de nœuds.
  - **Caméra « maison de poupée »** dans les intérieurs. Les murs n'ont qu'une face, tournée vers l'intérieur : vus de dehors ils sont invisibles, et la caméra (sans collision, à 3,4 m) voit toujours la joueuse à travers le mur derrière elle. Le sol déborde de 2,5 m pour ne pas montrer le vide.
  - Les maisons sont à 15,5 m du centre (village de 60 × 60 m) pour laisser de la place aux chemins, aux massifs et à la nature.
  - Les couleurs de l'herbe et de la place ont été réglées sur les captures Compatibility, qui sont plus claires que le rendu Mobile. Les teintes pourront être revues sur l'iPad.

### Étape 3
- **Écart (Damien, 2 déc.)** : listes saisies à la main dans le jeu comme dans l'app web, pas d'URL. Plus de dépôt GitHub ni de téléchargement : le jeu ne fait aucune requête réseau.
- **Fait (cloud)** :
  - Parseurs portés à l'identique de la branche `monde-virtuel` : `format_revision.gd` (blocs(), parse(), texteDe(), memeCle(), memeSecondeCle()), `format_mots.gd` (split(/[\n,]+/) + trim + apostrophes), `format_langue.gd` (parseCards(), règles de readLangInput() et checkCards(), translationsOf(), swapLangs()), avec `texte_js.gd` pour ce que GDScript ne fait pas comme le JS : trim et `\s` sur tous les espaces Unicode (strip_edges() ne retire que les codes ≤ 32), aucune RegEx (PCRE2 ne connaît que les espaces ASCII), 📷 hors BMP (un seul caractère en GDScript, deux en JS : sans effet sur les comparaisons), `\r` retirés comme dans le JS (blocs) ou laissés au trim (parseCards).
  - **Identité vérifiée par node** : `tests/test_listes_node.gd` passe 955 textes (le corpus de 55 cas écrits à la main et 300 textes tirés au hasard, pour chaque format) au JS d'origine (`tests/reference_js/`, copie exacte vérifiée par git quand la branche est là) et aux parseurs GDScript : 0 écart, y compris texteDe(), memeCle()/memeSecondeCle() et l'association de updateCardList(). Sans node, le test est ignoré.
  - Éditeur dans l'espace parents (`scripts/ui/editeur_liste.gd`), comme l'écran « Nouvelle liste / Modifier » de l'app web : type (✏️ Mots, 🌍 Langue avec ⇄, 📖 Révision), nom, grande zone de texte, aperçu des blocs (apercu()), erreurs avec les messages du web, « Enregistrer » grisé tant qu'il y a une erreur, « Supprimer la liste » (deuxième appui pour confirmer), « 📋 Copier la consigne pour IA » (texte exact de copierConsigne(), vérifié par un test), « 📷 Image » par leçon et « 🖼️ Ajouter un bloc image » (marqueur inséré comme imageChoisie()).
  - Images : **Godot 4.7.2 n'a pas de sélecteur de fichiers natif sur iOS** (`DisplayServerAppleEmbedded::has_feature()` ne déclare pas FEATURE_NATIVE_DIALOG_FILE, vérifié dans le code de la 4.7.2). Repli : le dossier `user://images_a_importer/`, visible dans l'app Fichiers (UIFileSharingEnabled et LSSupportsOpeningDocumentsInPlace, déjà actifs dans l'export), montré en vignettes. L'image retenue est réduite comme js/images.js (1600 px au plus, fond blanc sous la transparence, JPEG 0,85) et copiée dans `user://listes/<maison>/images/`. Les photos HEIC ne sont pas lisibles par Godot : il faut du JPEG ou du PNG.
  - Stockage (`stockage_listes.gd`) : `user://listes/<maison>/liste.json` (nom, type, langues, texte tel que saisi, images, date, origine), écritures atomiques. Au premier lancement, les 3 listes d'exemple de `donnees/listes_exemple/` (Les volcans : 4 leçons, 8 questions et une image ; 12 mots invariables ; 10 animaux de l'anglais vers le français) y sont installées ; supprimées, elles ne reviennent pas.
  - Progression stable (`progression_listes.gd`) : identifiants entiers par maison, retrouvés comme updateCardList() (memeCle, puis memeSecondeCle, puis même place si la longueur n'a pas changé) ; mots : même mot ; langue : même traduction, sinon même mot montré. Rangement de rangerListe() en mode ordonné : 12 cachettes, puis 24 (2e pièce), puis partage. Écrit dans `user://progression_listes.json` (atomique), à reprendre dans la sauvegarde de l'étape 5.
  - Village : une maison avec une liste montre le nom de la liste et son pictogramme (📖, ✏️, 🌍, rendus par la police de secours, vérifiés sur capture), volets ouverts ; un nom long rapetisse.
  - Espace parents : ⚙ discret en bas à droite (appui long 2 s), calcul au pavé numérique, panneau des 5 maisons ; le jeu est en pause pendant ce temps.
  - Correctif d'export : l'image d'exemple a un `.import` « keep » (exportée telle quelle, lue par ses octets) ; `donnees/*` est déjà dans le filtre d'export (correctif du coordinateur). L'étape 4/4 de tests.sh lance le jeu depuis le .pck : les exemples s'installent, image comprise.
  - 49 tests verts (20 nouveaux : parseurs, node, stockage, éditeur, images, cachettes) ; export Xcode réussi ; captures `build/captures/etape3_*.png`.
- **Choix** : mots et langues rangés **dans l'ordre de la liste**, pas au hasard comme l'app web : la méthode des lieux suit l'ordre où on apprend, le parent peut prévoir où sera chaque mot, et un rangement déterministe se teste. Une liste en erreur n'est jamais enregistrée (comme le web) : la version d'avant reste.
- **Reste** : sur l'iPad, essayer l'espace parents (clavier, coller un texte), déposer une photo dans Fichiers › Palais mental › images_a_importer et l'ajouter à une leçon.

### Étape 3b (retours de Damien sur l'iPad, 2 déc.)
- **Retours** : 60 images/s ; le ⚙ des parents est un rond blanc vide (pas d'emoji sur iOS) ; dans l'éditeur, le texte défile mal et sa barre touche presque celle de la fenêtre ; passer par l'app Fichiers pour les photos est rédhibitoire (Damien veut pouvoir publier sur l'App Store).
- **Fait (cloud)** :
  - **Emoji** : plus aucun dans les boutons de l'espace parents. Icônes blanches teintées (`scripts/ui/icones.gd`) : Kenney Mobile Controls (rouage, coche, croix, flèche qui tourne, haut-parleur) et, dessinées par code faute d'équivalent CC0, appareil photo, image, crayon, globe, livre, échanger, effacer, question. Drapeaux retirés des menus de langue. En filet, `Polices.installer_repli_emoji()` ajoute à la police par défaut (`ThemeDB.fallback_font`) un repli `SystemFont` « Apple Color Emoji » puis « Noto Color Emoji » (seulement les familles trouvées), pour le marqueur `[📷 1]` et les emoji collés dans une liste. SystemFont est géré sur iOS dans Godot 4.7.2 (`OS_AppleEmbedded::get_system_font_path()` par CoreText) ; reste à voir sur l'iPad si ce repli explicite affiche bien les emoji là où le repli système automatique échouait.
  - **Éditeur de liste** refait (`editeur_liste.gd`) : plein écran, la fenêtre ne défile plus. En haut, gros « Annuler » et « Enregistrer ». À gauche (60 %) : type, nom, puis la zone de texte sur toute la hauteur restante ; à droite (40 %, 32 px plus loin) : aperçu (aussi pour les mots et les langues) et erreurs dans leur propre zone qui défile. Barres de défilement de 30 px, poignée rose foncé bordée de blanc (`StyleParents.barre_defilement()`), aussi pour le panneau des maisons et le sélecteur du dossier.
  - **Défilement au doigt** (`zone_texte.gd`, un TextEdit) : glisser fait défiler (avec élan), un toucher place le curseur puis ouvre le clavier au lâcher, un appui de 0,5 s puis glisser sélectionne. Seuls les événements de souris imités depuis l'écran tactile sont détournés.
  - **Clavier iOS** : l'éditeur réserve en bas `DisplayServer.virtual_keyboard_get_height()` (converti en unités d'interface) ; quand le clavier est ouvert sur la zone de texte, le type et le nom se cachent et la ligne du curseur est ramenée en vue (`adjust_viewport_to_caret()`).
  - **Plugin iOS « SelecteurPhotos »** (`plugins_ios/selecteur_photos/`, format plugin iOS classique `.gdip` + bibliothèque statique) : `PHPickerViewController` (images, une seule, sans autorisation ni clé Info.plist), lecture ImageIO (HEIC compris), orientation EXIF appliquée, 1600 px au plus, fond blanc sRVB, JPEG 0,85 dans le dossier temporaire de l'app ; résultat sur le thread principal puis `call_deferred` vers les signaux `photo_choisie(chemin)`, `annule`, `echec(message)`. La partie Godot (C++) et la partie iOS (Objective-C++) ne partagent que des chaînes UTF-8 : aucun en-tête d'Apple avec ceux de Godot. Côté jeu : si `Engine.has_singleton("SelecteurPhotos")`, « Image » ouvre la photothèque, sinon le dossier `images_a_importer` comme avant.
  - `outils/compiler_plugin_ios.sh` (Mac seulement) : sources de Godot 4.7.2 (archive godot-builds, sinon le tag du dépôt) dans `.outils/`, génération des 6 en-têtes `.gen.h` par SCons (installé dans `.outils/venv-scons` au besoin), compilation arm64 iOS 15 en deux variantes (`DEBUG_ENABLED` change la disposition des objets de Godot), puis `ios/plugins/selecteur_photos/` (ignoré par git). `plugins/SelecteurPhotos=true` est dans `export_presets.cfg` : sans le plugin compilé, Godot ignore la ligne (export vérifié) ; avec un faux plugin, l'export ajoute bien la bibliothèque, PhotosUI et l'appel `selecteur_photos_init()`.
  - 7 tests nouveaux (`tests/test_interface_parents.gd` : icônes, aucun symbole hors police dans les boutons, mise en page, clavier simulé, défilement et toucher au doigt, photothèque avec un faux plugin puis repli, repli de police) ; 63 tests verts ; captures `build/captures/etape3b_*.png`.
- **Choix** : plugin iOS classique plutôt que GDExtension : pas de godot-cpp à compiler, et sur Linux une GDExtension sans bibliothèque Linux écrirait une erreur à chaque lancement (les tests échoueraient). Le prix : compiler contre les en-têtes de la même version de Godot, en deux variantes.
- **Non vérifié (pas de SDK Apple dans le cloud)** : la compilation du `.mm` et le plugin sur l'iPad. La partie C++ a été vérifiée contre les en-têtes de Godot 4.7.2 (`clang++ -fsyntax-only`, variantes debug et release) et les étapes 1 et 2 du script (téléchargement, SCons) ont tourné sur Linux.
- **Reste (Mac, iPad)** : `./outils/compiler_plugin_ios.sh`, puis `TEAM_ID=… REEXPORTER=1 ./outils/installer_ipad.sh` ; essayer la photothèque (photo HEIC, photo iCloud, annuler, glisser la feuille vers le bas), le défilement au doigt, le clavier (ligne du curseur visible), le rouage, et si `[📷 1]` s'affiche dans la zone de texte.

### Étape 4
- **Fait (cloud)** :
  - Devant une maison qui a une liste, « Entrer » ouvre le choix (`scripts/ui/choix_porte.gd`) : « Découvrir » ouvert, « Se rappeler » et « Le coffre » grisés avec « bientôt », « Pas maintenant ». Sans liste, on entre directement. Le monde est figé pendant le choix.
  - Mode Découvrir (`scripts/jeu/decouvrir.gd`) : un objet du Food Kit par cachette utilisée (24 objets possibles, `objets_a_trouver.gd`), tous fusionnés en un maillage ; scintillement doux (étoile `star_06.png` du Particle Pack) en un seul MultiMesh avec un shader (`scintillement.gdshader`) ; objet vu = coche verte (UI Pack), scintillement éteint ; compteur « Vus 3/12 » en haut.
  - Regarder : toucher l'objet (rayon caméra ; un objet passe avant la porte quand la caméra est derrière le mur) ou « Regarder » à moins de 1,5 m (à distance presque égale, l'objet devant la joueuse d'abord). `figer()` dans `principal.gd` : `get_tree().paused = true`, joystick relâché et masqué ; carte, choix et espace parents en `PROCESS_MODE_ALWAYS`.
  - Cartes plein écran (`carte_decouverte.gd`, style `style_jeu.gd`) : fond crème, texte foncé 30 à 64 px, interligne ≈ 1,4. Question + « Réponse » ; leçon (titre, image zoomable comme zoom() : un appui en grand, un autre ×2 qu'on fait glisser, paragraphes) ; mot (la voix lit le mot, puis `animation_mot.gd` : lettres grises qui passent une à une au rose vif #E8479A, ×1,6 avec le rebond de smoothPulse, « ␣ » dessiné pour une espace ; « Rejouer » ; curseur 0,5 à 2 s par lettre mémorisé) ; langue (mot montré dit dans sa langue, « en français : », traduction dite puis animée) ; « Écouter » lit phrase par phrase comme lire() ; « J'ai vu » relance le monde.
  - Voix (autoload `Voix`) : `DisplayServer.tts_speak` avec la voix de la langue de `Reglages.LANGUES` (exacte, sinon même langue), débit 0,8, suites de textes avec rappel de fin (filet de sécurité si le système ne la signale pas). Sans voix : rien n'est dit, la suite continue après 0,5 s (repli de speakWord()). `audio/general/text_to_speech=true` dans `project.godot`.
  - Tableaux (idée de Damien) : 6 places par pièce dans `maison_N.cfg` (clé `tableaux`, hors fenêtres, porte et meubles hauts, vérifié par le test) ; chaque image de leçon (chargée depuis `user://listes/…`, réduite à 1024 px, mipmaps) est encadrée sur la place libre la plus proche de la cachette de sa leçon ; « Regarder le tableau » (bouton à part, au-dessus du gros bouton) ou le toucher : image plein écran zoomable avec le titre.
  - Fin : quand tout est vu, après la dernière carte, « Bravo ! Tu as vu 12 objets et ce qui y est rangé. », +3 étoiles (une fois par visite), total ; on continue à se promener et à revoir.
  - Autoload `Sauvegarde` (`user://sauvegarde.json`, schéma 1, écriture atomique) : étoiles, sac (identifiant Food Kit → quantité), éléments déjà vus par maison, objet de chaque élément, visites terminées, vitesse des lettres. Un fichier abîmé est gardé en `.illisible` et on repart de zéro.
  - Sons doux (Interface Sounds, −12 dB) : ouverture d'une carte, objet trouvé la première fois, « Bravo ! ».
  - Tests : 56 verts dont 7 nouveaux (`tests/test_decouvrir.gd` : partie automatique dans la maison 1 avec rayon, bouton et appel direct, pause vérifiée par une sonde de physique et le joystick simulé, reprise, compteur, +3 étoiles une seule fois, sac, objets stables d'une visite à l'autre ; maison sans liste et « Pas maintenant » ; rangement et objets stables après modification de la liste ; cartes des trois types, zoom, vitesse mémorisée, voix dans l'ordre ; places et tableaux ; Sauvegarde relue après redémarrage ; voix absente sans erreur). Le jeu exporté (.pck) ouvre aussi Découvrir et ses cartes. Export Xcode réussi.
  - Budget (`outils/budget.sh`, 4 vues de plus) : en mode Découvrir avec 12 objets, scintillement, 11 coches et 6 tableaux, 39 à 47 appels de dessin (≤ 150) et 20 000 à 25 000 primitives.
  - Captures `build/captures/etape4_*.png` : intérieur, choix devant la porte, cartes question, leçon, image en grand, mot et langue en cours d'animation, tableau au mur et en grand, fin.
- **Choix** :
  - `user://progression_listes.json` (étape 3) reste tel quel : il décrit les listes (identifiants, cachettes, boîtes) et il est recalculé par `Listes`. `sauvegarde.json` ne garde que les gains de la joueuse, rangés par (maison, identifiant d'élément) ; l'étape 5 pourra réunir les deux par une migration.
  - L'objet d'un élément est tiré de son identifiant puis **écrit dans la sauvegarde** : il ne change plus, même si la liste change (un nouvel élément prend un objet libre de la maison).
  - « Vus N/12 » compte la visite en cours (comme AppState.faits de l'app web) ; les 3 étoiles sont données à chaque visite terminée, comme finApprendre(). Le sac ne reçoit un objet que la toute première fois.
  - **Aucun emoji** dans les boutons et les cartes (consigne du coordinateur : l'iPad ne les affiche pas avec la police du jeu) : icônes du Kenney Mobile Controls teintées par code, drapeaux remplacés par « en français : ». Les boutons « Entrer » et « Sortir » ont perdu leur 🚪.
  - Notes musicales des lettres : l'app web ne les joue plus dans startWordAnimation() ; pas reprises.
- **Écarts** :
  - Une seule pièce est construite : les éléments rangés dans la 2e pièce (13e à 24e) partagent pour l'instant la cachette de même rang de la 1re (un objet montre d'abord l'élément pas encore vu, comme renderPieceSession()).
  - Plus de 6 images dans une liste : les suivantes n'ont pas de tableau (elles restent dans leur carte).
- **Reste (iPad)** : vérifier les voix iOS (voix française, anglaise… présentes ? débit 0,8 agréable ? fin d'énoncé bien signalée), le volume des sons, le toucher des objets et du tableau, le glissement de l'image agrandie et du curseur, et les images/s dans une maison en mode Découvrir.
- **À noter pour le coordinateur** : dans l'arbre de travail commun, `tests.sh` s'arrête à l'étape 2 sur « ERROR: Clipboard is not supported by this display server » venant de `test_editeur_de_l_espace_parents` (fichiers `editeur_liste.gd` / `test_listes_stockage.gd` en cours de modification par l'autre agent). Les 56 tests passent ; les étapes 3 et 4 (lancement, .pck) lancées à la main sont sans erreur.


### Étape 5
- **Fait (cloud)** :
  - Règles de l'app web portées dans `scripts/jeu/regles_rappel.gd` (niveau(), indice(), verdict(), setCardBox(), finRappel(), createWordPattern(), getListMaxLevel(), étoiles par mot et bonus sans faute) et `scripts/jeu/partie_cartes.gd` (playable(), normalizeAnswer(), tirage pondéré de drawCards, settle() du QCM, splitRounds() des paires). Nombres dans `donnees/reglages.gd`.
  - Se rappeler (`scripts/jeu/rappel.gd`, carte `scripts/ui/carte_rappel.gd`, cases `cases_lettres.gd`) : repères doux par cachette (un MultiMesh de points sans test de profondeur, de taille constante à l'écran, et un de cercles au sol), orange pour « à revoir », éteints avec une coche une fois faits ; « Me rappeler » à 2 m ; monde figé. Cartes question (Voir la réponse, Je savais / À revoir), leçon (indice selon le niveau, Voir le cours, 0 / ½ / 1), mot et langue (pas de clavier : cases de lettres, bloc caché de 2 + niveau lettres, Voir le mot avec l'animation des lettres). « Plus tard » ferme sans rien noter. Boîtes écrites tout de suite. Session = la pièce (12 au plus, paquets successifs au-delà). Écran de fin calme : score, +5 étoiles, niveau (80 % sur toute la liste, jamais à la baisse), Ninja, « À retravailler ».
  - Récompenses (`recompenses.gd`) : niveau gagné → un meuble du Furniture Kit (14 possibles, un qu'elle n'a pas encore) dans le sac ; Ninja → maison dorée sur la place (paramètre `doree` du shader pastel et étincelles) et coffre rare (+10 étoiles et une gourmandise rare du Food Kit). « Me rappeler ceux-là » : session partielle sans changement de niveau.
  - Le coffre (`scripts/jeu/coffre.gd`, `scripts/ui/jeu_coffre.gd`) : coffre en primitives (bois, bandes et serrure dorées) posé par `Interieur.place_coffre()` près d'un mur, loin de la porte, de l'entrée, des meubles et des cachettes ; QCM (4 bulles, étoile au premier essai, boîte plafonnée à 2, une carte ratée revient une fois) et Paires (manches de 5, boîtes inchangées), proposés seulement si jouables, 10 cartes par partie, sans chronomètre.
  - Sauvegarde schéma 2 (`scripts/autoload/sauvegarde.gd`) : un seul fichier, écriture dans `.tmp`, rotation `.1 .2 .3`, renommage ; lecture principal → `.1` → `.2` → `.3`, fichier abîmé gardé en `.illisible` ; migration du schéma 1 ; `progression_listes.json` repris dans la sauvegarde puis renommé `.migre`. Autoloads dans l'ordre Sauvegarde, Listes, Voix.
  - Plus d'emoji : pictogramme des maisons en `Sprite3D` (`Icones.texture`, livre / crayon / globe), `PICTOGRAMMES` de `listes.gd` et drapeaux de `reglages.gd` retirés.
  - Retours de Damien sur l'iPad : sélection au toucher en espace écran (`principal.cible_au_toucher()` : la cible active projetée la plus proche du doigt à 90 px pour 1180 × 820, même cachée ; à égalité la plus proche de la joueuse ; repli sur le rayon), bouton à 2 m à plat, halos dorés des objets en Découvrir visibles à travers les meubles ; visionneuse d'image commune (`scripts/ui/visionneuse_image.gd` : glisser borné, pincer ×1 à ×4 centré entre les doigts, double-toucher ×1 / ×2,5, molette ; Fermer toujours visible) ; pincement de la caméra sur la moitié droite, monde libre seulement, dehors 2,5 à 7 m et dedans 2 à 4,5 m gardés dans la sauvegarde, sans rotation à deux doigts, molette.
  - Tests : 90 verts dont 27 nouveaux (`test_regles.gd` : scénarios écrits à la main, niveaux 0 → 1 → 2, Ninja, mots, sans faute, QCM, paires, tirage ; `test_sauvegarde.gd` : copies tournantes, coupure en pleine écriture, principal tronqué → `.1`, puis `.2`, puis neuf, migration 1 → 2 ; `test_rappel.gd` : partie automatique dans la maison 1 avec pause vérifiée, niveau 1 → 2, meuble, session partielle, Ninja et maison dorée ; mots et langue sans clavier ; coffre QCM et Paires ; place du coffre dans chaque maison ; cible cachée, en hauteur, deux cibles proches ; visionneuse ; pincement de la caméra). `./outils/tests.sh` : TOUT EST VERT (y compris le .pck). Budget respecté, export Xcode réussi.
  - Captures `build/captures/etape5_*.png` : choix (3 modes et « Me rappeler ceux-là »), repères (doux, et orange), question avant et après « Voir la réponse », leçon avec l'indice du niveau 1, mot avec les cases, fin avec niveau gagné, QCM, Paires, maison dorée, halos de Découvrir.
- **Choix** :
  - Le niveau Ninja d'une liste de mots vient du niveau seulement (dernier niveau), pas des boîtes. « À revoir » = boîte 1 pour tous les types.
  - Une session partielle ne change jamais le niveau, même pour les mots.
  - Révision : 5 étoiles par session ; mots : 1 + niveau étoiles par mot su, bonus sans faute et coffre rare comme l'app web.
  - Le coffre n'existe qu'en mode « Le coffre » ; il est fait de primitives (aucun modèle de coffre dans les packs).
  - Bouton « Plus tard » sur la carte avant de révéler (l'app web n'a pas de sortie à ce moment).
  - Les repères sont procéduraux (shader, aucune texture) : point crème rosé à liseré prune, lisible sur les murs roses et le parquet.
- **Écarts** :
  - Mots : l'app web marque « à revoir » par lastScore < 0,8 et ajoute des cases leurres au niveau Ninja ; ici boîte 1 et aucune case au niveau Ninja.
  - Les listes de plus de 12 éléments se font en paquets successifs sur les mêmes cachettes (une seule pièce construite).
  - Les meubles gagnés sont seulement dans le sac : on les pose à l'étape 7.
- **Reste (iPad)** : le toucher des repères et du coffre, la visionneuse (glisser, pincer, double-toucher), le pincement de la caméra (sans conflit avec le compteur à 3 doigts), la lisibilité des repères et de la maison dorée en rendu Mobile, et une coupure réelle de l'app pendant une écriture.


### Étape 5b (retours de Damien sur l'étape 5)
- **Demandes (2 déc. 2026)** : 1. « les objets ne sont pas sélectionnables quand l'objet est sous le joystick ou quand on touche la partie gauche de l'écran » ; 2. « quand j'ai dit que je ne voulais pas écrire, c'était pour des réponses compliquées ; les mots et les listes de langue, il faut les écrire ». Cela remplace la réponse 3 du §1 pour les mots et les langues ; la révision (questions, leçons) garde l'auto-évaluation.
- **Fait (cloud)** :
  - Joystick (`scripts/monde/joystick.gd`) : un doigt posé dans la moitié gauche n'est qu'un candidat ; il devient le joystick s'il glisse de plus de 14 px (unités d'interface, base 1180 × 820) ou reste posé 0,25 s (vérifié dans `_process` et au relâcher), et le joystick part alors du point de contact d'origine (aucune course perdue). Sinon l'appui et le relâcher ne sont pas consommés : ils vont à l'interface puis à la sélection en espace écran existante (`principal._unhandled_input` → `toucher_ecran()` : objets, repères, tableaux, coffre, portes). Le joystick n'écoute plus quand il est masqué (monde figé).
  - Dictée portée de `js/app.js` (branche `monde-virtuel`) dans `regles_rappel.gd` : `createWordPattern()` (`motif_mot()` : bloc de min(2 + niveau, longueur) lettres, au moins 1, début au hasard ; Ninja et interrogation complète : tout le mot + 1 ou 2 cases pièges), `handleKeyPress()` (pas plus de caractères que de cases, pièges compris : `saisie_max()`), `validateAnswer()` (`reponse_juste()` : minuscules et `normalizeApostrophes()`, accents exacts ; une lettre tapée dans un piège rend faux), `animateWordError()` (`lettres_fausses()`), `starsPerWord()` (1 + niveau, 2 + niveau en complète), `finishInterrogationLevel()` (`bonus_sans_faute()` : par paquet de 5 mots au moins, 5 + niveau étoiles et un coffre rare), `showResultsScreen()` (`fin_mots()` : 80 % de la session → niveau suivant, Ninja d'un coup en complète, jamais de descente ; textes « Niveau 2 atteint : Moyen ! », « 3 lettres à trouver · 2 étoiles par mot », « Mot entier avec des cases en trop »), la ligne de `choisirInterrogation()` (`texte_difficulte()` : « Niveau 1 (Facile) · 2 lettres à trouver · 1 étoile par mot »), et les « mots à travailler » (`mot_a_revoir()` : déjà demandé et lastScore < 0,8). Nombres dans `reglages.gd` (`ETOILES_PAR_BONNE_REPONSE_COMPLET`, `SEUIL_MOT_A_TRAVAILLER`, touches du clavier).
  - Progression : chaque mot garde `essais` et `reussites` (list.progress du web) dans la sauvegarde (`listes_propres()`), gardés quand la liste change ; `Listes.noter_mot()`, `Listes.est_a_revoir()` ; `a_revoir()` suit la règle du web pour les mots et la langue (boîte 1 pour la révision). Les repères orange et « Me rappeler ceux-là » suivent donc lastScore.
  - Carte (`carte_rappel.gd`) : mot = « Complète le mot » ; langue = « Traduis en français : » et le mot de départ (dit dans sa langue, speakQuestion()) ; la ligne du niveau ; les cases (`cases_lettres.gd` réécrit : lettres montrées, cases à remplir, lettres tapées en rose, curseur, pièges ; juste : tout en vert ; faux : bonnes lettres en vert ou rouge, lettres en trop en rouge) ; le clavier à l'écran (`scripts/ui/clavier_dictee.gd`, Godot, pas celui de l'iPad : AZERTY, ' - ( ), accents de l'app web toujours visibles + « œ » (+ á í ó ú ñ en espagnol, ä ö ß en allemand), espace large, Effacer, Valider à droite sur toute la hauteur ; touches de 64 px au moins), en bas de l'écran, la carte se rangeant au-dessus (les cases ne sont jamais cachées). Après « Valider » : juste, « Bravo ! » et « +N étoiles » ; faux, « Regarde bien comment il s'écrit : » et le mot juste dit puis animé lettre par lettre (`animation_mot.gd`, Rejouer, vitesse) ; puis « Continuer ». Le vrai clavier d'un ordinateur tape aussi. Fin de session : « À retravailler » avec « mot de départ → traduction », « Il fallait : … », « Tu as écrit : … ».
  - `SeRappeler.verdict(i, points, reponse)` note l'essai, les étoiles tout de suite, le bonus du paquet sans faute ; `principal._verdict_rappel()` passe `carte_rappel.derniere_reponse`.
  - Tests (5 de plus) : `test_joystick.gd` (seuils du candidat ; partie dans la maison 1 avec des événements envoyés au viewport : toucher court à gauche sur un objet → sa carte, glisser → joystick depuis l'origine sans sélection, appui long immobile → joystick, deux doigts gauche/droite) ; `test_regles.gd` (cases de chaque niveau, pièges en Ninja, validation, accents, 6 apostrophes, lettres fausses, à revoir, niveaux, sans-faute, complète ; essais relus et gardés) ; `test_rappel.gd` (parties automatiques « Se rappeler » maison 2 : clavier AZERTY, touches ≥ 64 px, clavier sous les cases, saisie, effacement, juste, faux, 11/12 → niveau 2, « Me rappeler ceux-là » à 100 % → niveau 3, sans faute → 12 × 3 + 7 + 10 étoiles et coffre rare, Ninja avec pièges, apostrophe typographique, maison dorée ; maison 3 : mot montré dit en anglais, traduction attendue, dite en français si faux, 9/10 → niveau 2 ; clavier espagnol).
  - Captures `build/captures/etape5b_*.png` : `dictee_niveau1`, `dictee_ninja` (pièges), `dictee_saisie`, `dictee_faux` (lettres rouges et mot animé), `dictee_juste`, `clavier_langue`. Options de capture : `niveau=2:10`, `saisie=…|juste`, `valider=1`.
- **Choix** :
  - Aucun chronomètre (trouble de la double tâche) : l'app web valide d'elle-même au bout de 30 s + 5 s par lettre ; ici on valide quand on veut.
  - « Valider » reste grisé tant que rien n'est tapé (pas de validation par mégarde) ; l'app web valide aussi une saisie vide.
  - Après la validation, « Continuer » au lieu de la suite automatique après 3,5 s ; le son « juste » / « à revoir » part à la validation.
  - Lettres en AZERTY (l'app web les range dans l'ordre alphabétique) ; « œ » et les lettres de l'espagnol et de l'allemand ajoutées (absentes de l'app web).
  - Les boîtes des mots changent encore (sans effet : le coffre est fermé aux mots) ; « à revoir » ne dépend que de lastScore.
  - Liste devenue Ninja : un coffre rare s'il n'y en a pas déjà eu un pendant la session (l'app web débloque un compagnon).
- **Écarts** :
  - L'interrogation complète (toujours Ninja, 2 + niveau étoiles, 80 % → Ninja) est portée dans les règles (`complet`) mais pas proposée devant la porte (le panneau a déjà 5 boutons).
  - Paquets de 12 mots (une pièce) au lieu de 10 (splitIntoLevels()) ; les mots sont dans l'ordre des cachettes, pas mélangés.
  - Écarts de l'étape 5 corrigés pour les mots : cases pièges au niveau Ninja, « à revoir » par lastScore, « Me rappeler ceux-là » peut monter le niveau.
- Note réglée : les 4 échecs dus aux fichiers de l'étape 6 en cours ont disparu une fois l'étape 6 finie (tests accordés au schéma 3) ; `tests.sh` est tout vert au commit commun 5b + sons + 6.
- **Reste (iPad)** : le toucher court à gauche (objets, repères, portes) et le démarrage du joystick (14 px / 0,25 s agréables ?), la taille du clavier sous les doigts, la voix des mots et des langues.

### Sons (retour de Damien)
- **Demande (2 déc. 2026)** : les sons Kenney (Interface Sounds pour les cartes, Impact Sounds pour les pas) sont désagréables ; « il faut trouver une autre source pour faire des sons ».
- **Fait (cloud)** :
  - Plus aucun pack : `outils/sons.py` (Python 3, module standard ; numpy seulement pour les mesures) synthétise 20 WAV dans `assets/sons/` (44,1 kHz mono, 1,1 Mo), dans l'esprit de `playTone()`, `playGlide()`, `playStarSound()`, `playChestSound()` et du « bloup » des kawaii de l'app web : clochette ou marimba (sinus et quelques harmoniques qui s'éteignent plus vite), gamme pentatonique majeure (notes de do 4 à mi 6), attaque de 16 à 40 ms, petite réverbération (7 échos atténués), passe-bas d'ordre 8 à 3 kHz, crête à −18 dBFS au plus.
  - Sons : `carte`, `trouve`, `bouton`, `juste`, `a_revoir` (quinte ouverte de marimba, neutre), `reveler`, `etoiles`, `coffre`, `niveau` (petite fanfare, 2,5 s), `ninja`, `entrer`, `sortir`, et 4 pas `pas_herbe_*` / `pas_bois_*` (bruit filtré à 900 Hz ou 420 Hz, 0,16 s, −33 dBFS).
  - Mesures (`python3 outils/sons.py --mesurer`) : durées 0,16 à 1,0 s (fanfare 2,5 s) ; crêtes −18 (fanfare) à −22 dBFS, bouton −30, pas −33/−34 ; moitié de la crête atteinte en 8,5 à 16 ms (pas de clic) ; premier et dernier échantillon à 0, saut maximal entre deux échantillons dans les 5 premières ms ≤ 0,0022 ; queue (50 dernières ms) de −43 à −70 dB sous la crête ; centroïde spectral 400 à 1050 Hz (pas 170 à 640 Hz) ; énergie au-dessus de 3 kHz ≤ 0,1 %.
  - Autoload `Sons` (`scripts/autoload/sons.gd`, après Voix) : `jouer(nom)`, `jouer_bouton()` (branché par `StyleJeu.bouton()` ; se tait si le même appui lance déjà un son), `jouer_pas(surface)`, volume général et bruits de pas dans la Sauvegarde (`reglages.volume_sons`, 0,8 par défaut ; `reglages.bruits_pas`, **désactivés par défaut** en attendant la réponse de Damien). Clés ajoutées à `Sauvegarde.vide()` : un ancien fichier les reçoit avec leur valeur par défaut, sans changer de schéma.
  - Branchements : carte ouverte / objet trouvé / fin de Découvrir (`carte_decouverte.gd`), carte de rappel, « Voir la réponse », verdict (« juste » si 1 point, sinon « a_revoir »), fin de session (`ninja`, sinon `niveau` si niveau gagné, sinon `etoiles`) (`carte_rappel.gd`), coffre ouvert, QCM et paires, fin de partie (`jeu_coffre.gd`), entrer et sortir (`principal.gd`), pas (`sons_pas.gd` : la détection des pas ne change pas, le son passe par `Sons`).
  - Espace parents : section **Réglages** sous la liste des maisons (curseur « Volume des sons » avec un son d'essai au lâcher, enregistré au lâcher ou à la fermeture ; « Bruits de pas » Oui / Non), styles `StyleParents.curseur()` et `bouton_choix()`.
  - Retirés : `assets/kenney/interface-sounds/` et `assets/kenney/impact-sounds/` (fichiers, `.import`, licences) ; leurs lignes de fichiers gardés dans `ASSETS.md` (l'inventaire des packs téléchargés reste, avec une note).
  - Tests : `tests/test_sons.gd` (7) : chaque son existe, se charge, 44,1 kHz mono, ne boucle pas, durée ; aucune référence à un `.ogg` ou aux dossiers Kenney, aucun `AudioStreamPlayer` hors de `Sons` ; volume appliqué ; « tok » du bouton ; pas désactivés silencieux puis activés ; réglages enregistrés et relus, ancienne sauvegarde sans les clés ; réglages de l'espace parents. `lancer_tests.gd` arrête les sons avant de quitter (sinon Godot signale une fuite d'un son encore en cours).
- **Reste (iPad)** : Damien écoute les sons sur l'iPad (volume par défaut 80 % trop fort ou trop faible ?) et dit s'il veut les bruits de pas (Espace parents › Réglages).

### Étape 6
- **Fait (cloud)** :
  - Visage kawaii (`scripts/perso/visage_kawaii.gd`, `peau_visage.gdshader`, textures de `outils/visages.py`) : la tête du corps de base, précalculée dans `genere/tete.res`, est grossie × 1,5 (cou × 0,8 pour compenser, `modificateur_chibi.gd`), son visage aplati en dôme lisse (moindres carrés), le menton remonté et les joues élargies ; les yeux d'origine sont fusionnés pour fermer les orbites, les maillages `Eyes` et `Eyebrows` ne sont plus affichés. Le visage est dessiné par le shader à travers des UV2 projetés de face : grands yeux bruns à deux reflets (émissifs), petit nez, bouche ouverte souriante, sourcils fins couleur des cheveux, joues roses ; peau unie dans l'ovale du visage (les rides et ombres de la texture d'origine disparaissent).
  - Peau : `T_Peau_Claire.png` (et bras) neutre, presque blanche, relief gardé, faite par `visages.py` ; 4 teintes (claire, dorée, caramel, foncée) par la teinte du shader ; les mains suivent.
  - Tenues : Peasant (« paysanne ») et Ranger (« exploratrice ») découpées en `haut` (+ bras : manches et mains), `bas`, `chaussures` dans `genere/pieces/`, un seul `Skin` commun ; poitrine du haut aplatie et carte de normales retirée sur le haut (silhouette d'enfant) ; textures éclaircies en gris 168 à 255 pour des pastels lumineux. 6 tenues complètes et 2 hauts, 2 bas, 2 chaussures à mélanger ; 4 coiffures (Buns, Long, SimpleParted, BuzzedFemale) et 8 couleurs de cheveux ; 12 couleurs pastel par partie.
  - Accessoires (`scripts/perso/accessoires.gd`) : nœud, serre-tête, lunettes rondes, couronne, petit sac en bandoulière, barrettes étoiles, fleur, oreilles de chat, construits par `SurfaceTool`, enregistrés en `.tres` texte (`assets/genere/accessoires/`), fusionnés en un seul maillage skinné (couleurs de sommet, parties teintables), sans ombre ; 8 au plus.
  - Maquillage (couches du shader) : fard (4 couleurs), joues (sans, léger, rose, très rose), rouge à lèvres (4 couleurs), paillettes (petites étoiles dorées qui brillent).
  - Garde-robe (`scripts/perso/garde_robe.gd`, `donnees/garde_robe.cfg`) : catalogue, prix (kit de départ gratuit), achats « catégorie:id » (une tenue complète donne ses pièces et ses couleurs, un accessoire sa couleur), tenue validée (`tenue_propre`), portée partout (`ModelePersonnage` la remet quand la Sauvegarde change). Sauvegarde schéma 3 : clé `garde_robe` (`achats`, `tenue`), migration du schéma 2.
  - Atelier (`scripts/ui/atelier.gd`, vignettes dessinées par code `scripts/ui/vignettes.gd`, sans emoji) : miroir dans Ma maison (`miroir` de `maison_6.cfg`, `Interieur.miroir`) ; le toucher ou « Atelier » à 2 m → monde figé, la fille posée devant le miroir, caméra de face (champ 34°, décalée pour le panneau), lumière douce, rotation d'un tour en 24 s ; onglets Vêtements, Coiffure, Accessoires, Maquillage, Couleurs ; essai immédiat ; prix et étoiles ; « Acheter » avec confirmation ; « Garder cette tenue » seulement si tout est à elle ; Fermer remet la tenue gardée.
  - Outils : `outils/portrait.gd` (portrait seul : cadrage, angle, tenue, pièces, couleurs, accessoires, maquillage, visage d'origine) ; options de capture `atelier=`, `essai=`, `acheter=1`, `etoiles=`, `tenue=`, `accessoires=` ; `budget.sh` mesure l'atelier et le personnage seul.
  - Mesures (personnage complet, `PersonnageQuaternius.mesures()`) : tenue du village 7 surfaces et 20 794 triangles ; Exploratrice + chignons + 8 accessoires 8 surfaces (7 avec ombre) et 30 242 triangles au plus, soit 15 appels de dessin ombre comprise. `budget.sh` (différence avec et sans la joueuse, tenue la plus lourde et 8 accessoires) : 15 appels, 57 508 primitives pour les deux passes (image et ombre, 28 754 par passe) ; atelier 67 appels ; tout le reste inchangé.
  - Tests : `test_garde_robe.gd` (10) : catalogue valide, tenue propre, chaque pièce / coiffure / accessoire / peau s'assemble, combinaison typique (tenue + coiffure + 2 accessoires + maquillage) et pire cas dans le budget, accessoires préparés à jour, visage, achat (débit, possession, refus sans étoiles, pas deux fois), tenue gardée après relance, migration 2 → 3, atelier (bouton à 2 m, monde figé, caméra, rotation, onglets, essai, achat confirmé, garder, fermer, toucher du miroir) ; `test_personnage.gd` mis à jour (nouveaux nœuds, pièces à jour, tête × 1,5). `./outils/tests.sh` : TOUT EST VERT (112 tests, .pck compris) ; `budget.sh` : BUDGET RESPECTÉ ; `exporter_ios.sh` réussit.
  - Captures `build/captures/etape6_*.png` : `visage_avant` (village, visage d'origine), `visage_origine` et `visage_apres` (gros plans), `tenue_1` à `tenue_6`, `atelier_vetements`, `_coiffure`, `_accessoires`, `_maquillage`, `_couleurs`, `_essai`, `_achat` (confirmation), `village` et `village_face`.
- **Choix** :
  - Visage dessiné par un shader sur UV2 plutôt que par Decal : les Decals ne marchent pas en rendu Compatibility (captures) et coûtent plus ; un seul appel de dessin pour la tête, le maquillage n'est que des paramètres.
  - Peau : une texture neutre claire teintée, plutôt qu'une texture par teinte.
  - Accessoires fusionnés en un seul maillage, sans ombre : 1 appel de dessin quel que soit leur nombre.
  - Prix : kit de départ gratuit (1 tenue, 6 couleurs, 5 couleurs de cheveux, 4 peaux, 2 coiffures, nœud, serre-tête, joues roses) ; le reste de 3 (couleur) à 30 étoiles (tenue Bonbon).
- **Écarts** :
  - Pas de chapeaux (aucun dans le pack Standard) : couronne, serre-tête et oreilles de chat les remplacent.
  - Le pack Standard n'a que 2 tenues féminines : les 6 tenues complètes sont des mélanges de leurs pièces et de couleurs.
  - Le budget de 45 000 triangles s'entend par passe : le personnage est dessiné deux fois (image et ombre du soleil, une cascade).
- **Reste (iPad)** : le visage en rendu Mobile (reflets des yeux, joues, peau un peu plus sombre que le cou sous certaines lumières), la lisibilité des vignettes et des prix, le toucher du miroir ; le serre-tête traverse un peu les chignons et le petit sac est discret.

### Correctif visage (retour iPad)
- **2 déc. 2026, « le visage reste visible quand on tourne la caméra »** : le lissage en dôme (`VisageKawaii.preparer`) choisissait ses sommets par l'ellipse du visage en x et y seulement ; l'arrière du crâne et les côtés de la tête, aux mêmes x et y, étaient donc eux aussi ramenés sur le dôme, à l'avant (avec ses normales et ses UV2) : la tête n'avait plus d'arrière, de dos on voyait la bouche et les joues, de profil l'oreille flottait. Correction : `poids_devant()` (constante `PROFONDEUR`) borne le lissage au devant du visage (au plus 4,5 à 7 cm derrière le dôme au centre, pour les creux de la bouche et des yeux, presque rien sur les flancs, rien derrière z = -5 cm) ; `peau_visage.gdshader` tend aussi vers la peau unie hors du visage (`peau_unie_hors_visage` 0,8 : les ombres peintes de la mâchoire d'origine dessinaient une arête de profil) ; `tete.res` régénérée. De face, rien ne change (84 pixels sur 967 600 diffèrent de plus de 10/255, sous le menton). Test `test_garde_robe.test_tete_pleine_de_dos` (arrière du crâne à sa place, aucun sommet arrière avec UV2 dans [0, 1] ; échoue sur l'ancienne tête) et `test_ressources_preparees_a_jour` compare aussi les positions de `tete.res`. Captures `build/captures/correctif_visage/` (visage et buste, 0 à 270° par 45°, coiffures courts, longs, raie, chignons). Reste : la coiffure « raie » (Hair_SimpleParted du pack) laisse l'arrière du crâne nu, comme avant.

### Étape 7
- **Fait (cloud)** :
  - Ma maison meublée (`scripts/jeu/ma_maison.gd`, section `[meubler]` de `maison_6.cfg`) : grille de 8 × 8 cases de 0,75 m sur le sol ; cases prises d'office calculées (meubles fixes, miroir et place de l'atelier devant lui, porte, couloir, entrée), 47 cases utilisables sur 64, toutes atteignables à pied (vérifié). Inventaire : 6 meubles offerts (`offerts`), meubles gagnés (`Sauvegarde.meubles`) et gourmandises du sac ; on ne pose pas plus d'exemplaires qu'on en a. Chaque objet est réduit pour tenir dans sa case (meubles ×2,4 au plus, gourmandises à 42 cm), tourné par quarts de tour. Rendu : un seul maillage fusionné (2 surfaces) reconstruit à chaque changement ; grille et case surlignée seulement en décorant.
  - Décorer (`scripts/ui/meubler.gd`) : « Décorer » sous « Sortir » ; monde figé, joueuse cachée, caméra de haut décalée à gauche ; panneau à droite (« Décorer », temps restant, consigne d'une phrase, vignettes 176 × 160 à 2 colonnes avec le nombre restant, celles déjà toutes posées grisées en bas, « J'ai fini »). Toucher une vignette puis une case : posé ; glisser un objet : il suit le doigt de case libre en case libre (aperçu sans écriture), écrit au lâcher, revient sur une case prise ; appui de 0,6 s : la case se remplit d'orange, l'objet est rangé ; toucher : quart de tour. Seule la souris imitée depuis le doigt est écoutée (un doigt suffit). Sons doux : `trouve` (posé), `bouton` (déplacé, tourné), `reveler` (rangé).
  - Vignettes : `outils/vignettes_maison.gd` (sous xvfb, rendu Compatibility) dessine une fois les 44 vignettes 128 px (`assets/genere/vignettes_maison/`, 376 Ko), mêmes couleurs que dans la maison.
  - Temps de jeu du jour : autoload `TempsJeu` (`scripts/autoload/temps_jeu.gd`), règle de `TempsJeu` (js/recompenses.js) et `TEMPS_JEU` (data/lieux.js) portée telle quelle, nombres dans `reglages.gd` : 5 min offertes, +5 min pour 5 étoiles (`achat_possible()` : « max » ou « etoiles », phrases de raisonTexte()), 20 min au plus, pause après 60 s sans toucher, écriture toutes les 5 s et en quittant le jeu libre, nouveau jour (jour local « AAAA-MM-JJ ») = tout à zéro. Le décompte ne tourne que si `principal._jeu_libre()` : dans Ma maison, ni en transition, ni à l'atelier, ni panneau du temps, ni espace parents, et monde libre ou en décorant ; jamais app en arrière-plan (`NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`).
  - Affichage discret en haut à gauche dans Ma maison, en minutes (« Encore 4 min », puis « Encore un petit peu », jamais de secondes) ; le toucher ouvre le panneau du temps (`scripts/ui/panneau_temps.gd`, mode « info » : temps restant, +5 min).
  - Fin du temps : la décoration se ferme, monde figé, son `reveler`, « C'est l'heure de te reposer » (« Tu as bien joué dans ta maison aujourd'hui. Les autres maisons restent ouvertes pour réviser. »), +5 min si possible, « Retour sur la place » (fondu, la joueuse sur `village.depart`). Devant Ma maison sans temps : « Ma maison se repose », +5 min (puis on entre), « Aller à l'atelier » (on entre, l'atelier s'ouvre, on ressort en le fermant), « D'accord ».
  - Sauvegarde schéma 4 : `maison.objets` ([{cle « offert: / meuble: / objet:id », case [colonne, rangée], angle 0 à 3}]) et `temps_jeu` ({date, utilise en secondes, achete en minutes}, comme economy.tempsJeu) ; migration du schéma 3 ; `depenser_etoiles()`, `placements()` / `garder_placements()`, `temps_jeu()` / `garder_temps_jeu()`. Une entrée devenue impossible (objet qu'elle n'a plus, case prise) est oubliée à la relecture.
  - Tests : `tests/test_jeu_libre.gd` (8) : grille (cases prises, atteignables) et inventaire (vignettes et modèles de tous les objets) ; poser par un vrai toucher à l'écran, case prise refusée, glisser (rien d'écrit avant le lâcher), case occupée, quart de tour, appui long (0,3 s non, 0,7 s rangé), vignette grisée puis rendue, monde figé puis relancé ; placement relu après relance (nouvelle Sauvegarde sur le même fichier, puis Ma maison reconstruite à l'identique), entrées impossibles oubliées ; migration 3 → 4 ; le temps ne baisse pas sur la place, en Découvrir, Se rappeler (carte ouverte ou non), au coffre, à l'atelier, panneau ouvert, espace parents, monde figé, app en arrière-plan, après 60 s sans toucher, mais baisse dans Ma maison et en décorant, et il est écrit avec le jour ; plafond (3 achats, puis « max », rien de débité, jamais plus de 20 min comptées ; sans étoiles « etoiles ») ; nouveau jour ; fin du temps (signalée une fois, décoration fermée, message et son doux, retour sur la place, maison de révision toujours ouverte, porte de Ma maison, atelier seul, achat puis entrée, nouvel épuisement signalé). `test_garde_robe.gd` accordé au schéma actuel. `./outils/tests.sh` : TOUT EST VERT (121 tests, .pck compris) ; `budget.sh` : BUDGET RESPECTÉ ; `exporter_ios.sh` réussit.
  - Budget (`budget.sh`, 3 vues de plus, Ma maison meublée de 30 objets) : 27 appels de dessin et 25 000 primitives vue d'entrée, 27 et 22 000 de haut, 44 et 12 000 en décorant (≤ 150).
  - Captures `build/captures/etape7_*.png` : `maison_meublee` (26 objets), `decorer` (vignette choisie), `glisser` (objet en train d'être glissé, case visée en vert), `fin_temps` (message de fin avec +5 min), `porte_fermee` (Ma maison se repose). Options de capture : `cadeaux=1`, `meublee=N`, `decorer=1`, `choisir=…`, `glisser=1`, `temps=…`, `maison6=1`, `porte6=1`.
- **Choix** :
  - Le temps ne compte que dans Ma maison, pas dans le village : on traverse le village pour aller réviser, et la révision ne doit jamais consommer ce temps (réponse 6 de Damien). L'atelier ne le consomme pas non plus (comme l'app web) et reste accessible quand le temps est fini.
  - +5 minutes s'achètent avec 5 étoiles (achat de l'app web), proposées seulement quand le temps est fini, devant la porte, ou en touchant le temps restant : rien n'est dépensé sans un geste.
  - Une case porte un seul objet et les objets sont réduits pour y tenir (pas d'objets sur plusieurs cases) : plus simple à toucher et à comprendre ; les grands meubles deviennent des modèles réduits.
  - Pas de collision pour les objets posés (on ne peut pas se coincer dans sa maison).
  - Toucher un objet posé le tourne d'un quart de tour (le plan ne disait rien de la rotation).
  - Vignettes en PNG dessinées une fois (pas de rendu au lancement) ; sans vignette, une étoile.
- **Écarts** :
  - PLAN §3 disait que la promenade dans le village consomme aussi le temps : seulement Ma maison (voir les choix).
  - Les gourmandises se posent au sol, comme les meubles (pas sur une table).
  - Le décor fixe de Ma maison (lit, tapis rond, plante, lampadaire, miroir) ne se déplace pas.
- **Reste (iPad)** : le toucher de la grille vue de haut (cases d'environ 65 points), le glisser et l'appui long (0,6 s), la lisibilité des vignettes et du temps restant, le message de fin (ton, son), et que le temps s'arrête bien quand l'app passe en arrière-plan ou que l'écran se verrouille.

### Apprendre et Interrogation (retour iPad)
- **Retour de Damien (2 déc. 2026, après essai sur l'iPad)** : « Les objets sont invisibles en mode découverte, je vois pas l'intérêt. Sur mental palace, on voyait les objets et on apprenait, on pouvait aussi faire le mode interrogation. Là je comprends pas découvrir et se rappeler. C'est pas assez concret. » Son choix : **comme l'app web, objets toujours là**.
- **Fait (cloud)** :
  - Noms de l'app web partout dans l'interface de l'enfant : « Découvrir » devient **Apprendre**, « Se rappeler » devient **Interrogation**, « Me rappeler » (gros bouton) devient **M'interroger**, « Me rappeler ceux-là » devient **M'interroger sur ceux-là** ; « Regarder » reste pour Apprendre. Les noms internes (`decouvrir.gd`/`Decouvrir`, `rappel.gd`/`SeRappeler`, modes « decouvrir » et « rappel », clés de la sauvegarde) ne changent pas : rien à migrer.
  - Consigne d'une phrase sous le compteur, textes de `piece()` (js/revision.js) : « Choisis un objet et tape dessus pour voir ce qui y est rangé. » (Apprendre ; « Tu as tout vu. Tu peux encore retourner voir les objets. » à la fin) et « Choisis un objet : te souviens-tu de ce qui y est rangé ? » (Interrogation). Les cartes nomment l'objet avec sa cachette : « Une pomme, sur l'oreiller du lit » (`ObjetsATrouver.texte_lieu()`).
  - Interrogation : **les mêmes objets aux mêmes cachettes** qu'Apprendre (objet de chaque élément lu par `Sauvegarde.objets_de()`, même position, même angle `ObjetsATrouver.angle_cachette()`), un seul maillage par paquet (`ObjetsATrouver.instance()`, commun aux deux modes). Repères d'état comme `renderPieceSession()` : à faire, halo doux qui respire (point au-dessus de l'objet, cercle dessous) ; « à revoir » (boîte 1, ou lastScore pour les mots), orange ; réussi, coche verte ; raté pendant la session, orange plus pâle, et l'objet ne se touche plus (`etat_cachette()` : a_faire, a_revoir, reussi, rate). Toucher l'objet (espace écran, zone agrandie à la taille de l'objet) ou « M'interroger » à 2 m ouvre la carte d'interrogation, mêmes règles qu'avant, dictée comprise.
  - **Visibilité des objets** : (1) rendu Mobile essayé dans le cloud avec Vulkan logiciel (lavapipe, `mesa-vulkan-drivers`), depuis le projet **et depuis le .pck exporté avec le préréglage iOS** (`--main-pack … --rendering-method mobile`) : les objets s'affichent, comme en Compatibility ; ni l'export (les .glb du Food Kit et leur colormap sont bien dans le .pck) ni le rendu Mobile ne les perdent sur ce matériel. (2) Rendu devenu indépendant du chemin de texture, le seul qui différait des meubles (qui s'affichent sur l'iPad) : les objets n'utilisent plus le matériau importé du pack (texture colormap sans mipmaps, échantillonneur « nearest mipmap » du glTF, double face) ; la couleur de la colormap est lue une fois à chaque sommet (`Assembleur.ajouter_modele(…, palette)`) et le maillage fusionné utilise le même matériau opaque à couleurs de sommets que les meubles ; boîte englobante explicite (`custom_aabb`, agrandie de 25 cm), pas de plage de visibilité, pas d'ombre. Même chose pour les gourmandises posées dans Ma maison. (3) Objets plus grands : 36 cm de haut et 46 cm de large au plus (avant : 32 cm dans la plus grande dimension, d'où des crêpes, un cookie ou un beignet de quelques centimètres de haut), sans toucher les meubles ni dépasser l'étagère du dessus.
  - Repères en rendu Mobile : la couleur d'instance des points et des cercles est convertie de sRVB en linéaire hors Compatibility (`#if CURRENT_RENDERER != RENDERER_COMPATIBILITY`) : l'orange « à revoir » restait pêche pâle en rendu Mobile.
  - `capture.sh` : `RENDU=mobile` (rendu de l'iPad par lavapipe), options `apprendre=` et `interrogation=` (alias de `decouvrir=` et `rappel=`), `repondus=N` (répond aux N premiers objets, le 2e raté). `budget.sh` mesure aussi une pièce en Interrogation (33 appels de dessin, 23 500 primitives).
  - Tests : 124 verts dont 3 nouveaux (`tests/test_objets.gd` : en Interrogation, chaque cachette utilisée montre le même objet qu'en Apprendre, au même endroit, celui de son élément dans la sauvegarde ; maillage visible dans l'arbre, une surface, boîte englobante non vide qui contient tous les sommets et chaque objet, couleurs dans les sommets (opaques, variées), matériau sans texture, sans plage de visibilité ; chaque objet dans le champ de la caméra en s'en approchant et d'au moins 40 points à l'écran ; toucher l'objet à l'écran ouvre la carte d'interrogation de son élément, qui nomme l'objet et la cachette ; réussi : coche, l'objet reste là et ne se touche plus ; raté : orange sans coche ; nouvelle session : orange « à revoir » et toujours les mêmes objets ; liste de mots : toucher l'objet ouvre la dictée ; taille de chaque objet du catalogue). Tests accordés : noms des boutons, consigne, objets présents en Interrogation, état « rate », une surface dans Ma maison.
  - Captures `build/captures/apprendre_interrogation/` : `choix_porte`, `apprendre`, `carte_apprendre`, `interrogation` (réussis, raté, à revoir, à faire), `carte_interrogation`, et `apprendre_rendu_mobile`, `interrogation_rendu_mobile` (rendu Mobile, lavapipe).
- **Cause probable de « invisibles »** : pas reproduite. Le rendu Mobile (Vulkan logiciel) depuis le .pck iOS montre les objets. Les hypothèses restantes, toutes traitées : (a) objets trop petits et sombres à l'échelle de l'iPad (32 cm dans la plus grande dimension : les objets plats ne faisaient que 5 à 10 cm de haut, sur des meubles, vus à 3,4 m ; le rendu Mobile est plus sombre que les captures) ; (b) le seul chemin propre aux objets, la texture colormap échantillonnée avec mipmaps alors qu'elle n'en a pas, sous Metal ; (c) mal-entendu possible du mode : en « Découvrir », les objets étaient « à trouver » (cachés) et disparaissaient en « Se rappeler ». Seul l'iPad (Metal) peut trancher.
- **Choix** : « Regarder » reste (verbe concret, déjà connu) ; « M'interroger » : un verbe à la première personne, comme l'ancien « Me rappeler » ; un objet raté reste orange et ne se touche plus pendant la session, comme l'app web (« un objet déjà fait ne se touche plus ») ; pour une liste de plus de 12 éléments, le 2e paquet montre l'objet du premier élément du paquet sur chaque cachette (la 2e pièce n'est pas encore construite).
- **Reste (iPad)** : voir les objets et leurs repères en rendu Mobile (Metal), la lisibilité de la consigne, le toucher des objets en Interrogation.

### Saut (retour de l'enfant)
- **Retour (2 déc. 2026)** : premier essai de l'enfant (11 ans) : « on peut pas sauter ». L'idée du §8 bis est avancée.
- **Fait (cloud)** :
  - `Joueuse.sauter()` : seulement posée au sol (ou calée immobile 0,25 s sur un coin de meuble), jamais en l'air (pas de double saut), jamais monde figé (`can_process()`). Vitesse de départ √(2 g h) pour `hauteur_saut` = 0,9 m (0,43 s de montée, 0,86 s en l'air) ; en l'air, accélération et rotation réduites à 30 % (`controle_air`) ; la tête qui touche le plafond fait redescendre tout de suite ; signaux `a_saute` et `a_atterri`. Barre d'espace sur ordinateur (action « sauter » d'`Entrees`).
  - Bouton `BoutonSauter` (`scripts/ui/bouton_sauter.gd`) : rond de 128 px dessiné par code (flèche, trait de sol, « Sauter »), en bas à droite, au-dessus de la roue de l'espace parents, loin du gros bouton d'action et de « Sortir ». Il lit lui-même les touchers (`_input`) et consomme ceux de son cercle : la caméra ne tourne pas, la sélection d'objet ne les voit pas. Visible seulement si le monde n'est pas figé et le joystick visible (carte, choix de la porte, coffre, atelier, décoration, temps fini, espace parents : caché) ; pâle en l'air. Dans `principal.gd` : 5 lignes (création dans `_creer_interface()`).
  - Animations UAL1 ajoutées à `animations.res` (`outils/preparer_personnage.gd` relancé ; seul ce fichier change) : `Jump_Start` joué depuis 0,8 s (la flexion d'avant l'élan est sautée) à 1,6×, puis `Jump` (boucle) jusqu'au sol ; à l'atterrissage, en avançant, retour direct à `Walk`/`Jog_Fwd` ; sur place, `Jump_Land` à 1,8× (55 % de l'animation), puis `Idle`.
  - Son `saut` (`outils/sons.py`, régénéré ; les autres WAV sont identiques) : « hop » de marimba ré 5 puis sol 5, 0,4 s, −26 dBFS. Pas de bruit de pas en l'air (`sons_pas.gd`).
  - Caméra : suivi vertical plus doux (`raideur_verticale` = 3) : le saut ne secoue pas l'image.
  - Collisions « pour sauter seulement » sur la couche 2 (`Joueuse.COUCHE_SAUT`), que la caméra (bras à ressort) et les rayons des touchers et de la décoration ignorent : clôtures du jardin et de la mare rehaussées à 2,5 m, fontaine à 1,9 m (même debout sur un banc de 0,6 m, on n'y monte pas), plafond des pièces (boîte au-dessus de `taille.y`). Les murs invisibles du bord (6 m) et les maisons (4 m) suffisaient. On peut monter sur un banc, un petit rocher, une table ou un lit.
  - Tests : `tests/test_saut.gd` (7) : bouton rond ≥ 96 px en bas à droite, sans chevaucher le gros bouton, « Sortir » ni la roue ; toucher le bouton fait sauter (0,8 à 1 m), joue le « hop », ne tourne pas la caméra, ne va pas à la sélection, retour au sol au même niveau sans glisser ; pas de deuxième saut ni de saut en l'air ; monde figé (et choix de la porte) : bouton caché, ni saut ni appui ; animations (Jump_Start, Jump, Jump_Land, Idle ; Jog_Fwd en courant) ; clôture du jardin, bord du village et fontaine depuis un banc infranchissables ; dans la maison 2, saut sous le plafond, et sur chaque meuble à collision : reste dans la pièce, tête sous le plafond, posée (jamais coincée en l'air), repart. `test_sons` : 13 sons. `capture.sh saut=0.4`.
  - Captures relues : `build/captures/saut_village.png` (bouton), `saut_en_l_air.png`, `saut_maison.png` (en l'air dans la maison 2, bouton pâle), `saut_choix.png` (choix de la porte : bouton caché).
- **Reste (iPad)** : la taille et la place du bouton sous le pouce droit, le ressenti de la hauteur et du contrôle en l'air, le « hop » à l'oreille.

### Défilement et objets empilés (retour iPad)
- **Retours** (2 déc. 2026) : « dans ma maison, décorer, le scroll est très dur au doigt (sur l'atelier aussi) » ; « pouvoir mettre des objets sur un autre objet ».
- **Cause du défilement difficile** : le ScrollContainer de Godot ne suit le doigt que s'il part d'un endroit vide. Parti d'une vignette (un bouton, presque toute la liste), le glissé est pris par le bouton : la liste ne bouge pas, et comme le doigt reste sur la vignette, elle se déclenche au lâcher. Il restait la barre, fine de 8 px. Vérifié par un essai sans écran (glisser de 300 px depuis un bouton : défilement 0).
- **Fait (cloud)** :
  - `scripts/ui/defilement_tactile.gd` (`DefilementTactile.installer(conteneur, actif)`), un nœud enfant du ScrollContainer qui écoute le doigt avant l'interface (`_input`, événements tactiles ScreenTouch / ScreenDrag ; sur ordinateur la souris est imitée en toucher) : au-delà de 12 unités, c'est un glissé : le bouton enfoncé est annulé (désactivé un instant, Godot oublie l'appui : rien au lâcher), la liste suit le doigt exactement, les mouvements ne vont plus aux boutons ; au lâcher, élan qui ralentit (frottement exponentiel, pas d'élan si le doigt s'était arrêté 80 ms) ; un toucher pendant l'élan l'arrête sans rien choisir ; un toucher court reste un choix. Le glissé intégré du ScrollContainer est coupé (`scroll_deadzone`). Barre de 28 px, poignée rose bordée de blanc (`StyleJeu.barre_defilement()`), la molette et la barre gardent leur comportement. Ignoré quand la liste est cachée, quand l'espace parents est ouvert par-dessus (groupe `par_dessus_les_listes`), pendant la confirmation d'achat de l'atelier et l'image en grand d'une leçon.
  - Appliqué à Décorer (vignettes 160 de large au lieu de 176, pour la barre), à l'atelier (cartes 140, 5 px entre elles), à la carte « Apprendre » (une image de leçon ne s'ouvre pas au lâcher d'un glissé) et à la liste des jeux du coffre.
  - Objets empilés (`MaMaison`) : `PETITS` (gourmandises, livres, petites plantes, lampes de table, radio, coussin, petite enceinte) se posent sur `SUPPORTS` (table basse, table d'appoint, petite étagère, pouf, et le lit, meuble fixe ; la liste prévoit d'autres tables et bureaux du Furniture Kit). Une place par case. La hauteur du dessus est calculée sur le modèle : le triangle le plus haut à la verticale du centre de la case (`dessus_local()`), 0,25 m pour la table basse ; pour le lit, seulement les cases dont le dessus est plat (normale verticale ≥ 0,8) et à moins de 1,2 m (3 cases). Sur un meuble, une gourmandise fait 30 cm (42 au sol) et un petit meuble 58 % de la case.
  - Décorer : une vignette de petit objet choisie, toucher une table la pose dessus (au lieu de tourner la table) ; le doigt sur un meuble chargé prend ce qui est dessus (quart de tour, glisser, ranger) ; glisser un objet du dessus vers le sol ou d'une case à un meuble ; déplacer un meuble emporte ce qu'il porte ; le dessus d'un meuble est visé à sa hauteur (rayon contre les plateaux, pas seulement contre le sol) ; la grille montre aussi les cases du lit, à sa hauteur. Ranger un meuble remet aussi ce qu'il porte dans la réserve (« Rangé à droite : …, avec ce qu'il y avait dessus. ») : rien ne tombe au sol, rien ne se perd.
  - Sauvegarde schéma 5 : chaque objet posé a `dessus` (booléen) ; migration du schéma 4 (tout au sol). À la relecture, ce qui est au sol passe d'abord, puis ce qui est sur un meuble (il faut le meuble et une place libre), l'ordre est gardé ; un objet « dessus » sans meuble est oublié.
  - Tests (`tests/test_jeu_libre.gd`, 5 de plus, 136 en tout) : migration 3 → 5 et 4 → 5 ; poser sur une table par un vrai toucher, la table ne tourne pas, une seule place, pas de grand meuble dessus, poser sur le lit, du dessus au sol et retour, la table emporte le cupcake, relu à l'identique après relance (dessus compris), un objet « dessus » sur rien oublié ; appui long sur une table chargée (le dessus d'abord), ranger la table (le cupcake revient) ; défilement de Décorer et de l'atelier par des événements tactiles envoyés à l'écran (souris imitée puis ScreenTouch / ScreenDrag, comme iOS) : glisser de 300 px depuis une vignette fait défiler de 300 px sans rien choisir, élan, toucher pendant l'élan, toucher court qui choisit sans faire bouger la liste, arrêt en haut.
  - Captures relues : `build/captures/empiles_decorer.png` (vue de Décorer : gâteau sur la table basse, plante sur la table d'appoint, cupcake sur l'étagère, pastèque sur le lit), `empiles_maison.png` (la même pièce à hauteur d'enfant), `defile_decorer.png` et `defile_atelier.png` (listes défilées, barre large). Options de capture `empiler=1` et `defiler=N`.
- **Choix** : défilement maison plutôt que de régler le ScrollContainer (les boutons prennent le doigt dans tous les cas) ; l'appui va au bouton tout de suite (il s'enfonce comme avant), il n'est annulé qu'au début d'un glissé. Objets empilés : une place par case (pas de pile), les supports sont une liste fermée (un meuble penché ou une chaise ne porte rien) ; ranger le meuble du dessous remet ce qu'il porte dans la réserve, le moins frustrant.
- **Écarts** : l'écart de l'étape 7 « les gourmandises se posent au sol » est levé. Le lit est le seul meuble fixe de Ma maison avec un dessus ; le tapis rond reste du sol.
- **Reste (iPad)** : le ressenti du glissé et de l'élan (seuil 12, frottement 3,5), viser le plateau d'une table vue de haut, la taille des objets sur les meubles.

### Manger, utiliser, formes de tête (retour iPad)
- **Retour (2 déc. 2026, après essai sur l'iPad)** : « Ajouter animations pour manger, ou utiliser un objet. » et « Changer forme de la tête ».
- **Animations du pack** (`UAL1_Standard.glb`, seul fichier d'animations) : A_TPose, Crouch_Fwd, Crouch_Idle, Dance, Death01, Driving, Fixing_Kneeling, Hit_Chest, Hit_Head, Idle, Idle_Talking, Idle_Torch, Interact, Jog_Fwd, Jump, Jump_Land, Jump_Start, PickUp_Table, Pistol_* (6), Punch_Cross, Punch_Jab, Push, Roll, Sitting_Enter, Sitting_Exit, Sitting_Idle, Sitting_Talking, Spell_Simple_* (4), Sprint, Swim_Fwd, Swim_Idle, Sword_Attack, Sword_Idle, Walk, Walk_Formal. Ni Eat, ni Drink, ni allongé. Choisies : **Sitting_Idle** (s'asseoir), **Interact** (lampe, toucher), **Idle** ralenti (allongée), et **Manger** composée.
- **Fait (cloud)** :
  - `scripts/jeu/actions_maison.gd` (`ActionsMaison`, enfant de l'intérieur de Ma maison, créé par `principal.entrer()`) : ce dont on peut se servir (objets posés et meubles fixes : lit, lampadaire, plante ; pas les tapis), le gros bouton à 2 m (cible « utiliser » de `principal.cible_proche()`, texte de l'action ; une gourmandise ou un objet posé sur un meuble passe avant le meuble, `PRIORITE`), le toucher à l'écran (`cibles_actives()`), et les actions : **Manger** (la gourmandise quitte sa place, `MaMaison.cacher()`, une copie dans la main droite par un `BoneAttachment3D` sur `hand_r`, trois bouchées avec le son `croquer`, elle rapetisse, puis revient à sa place 1,2 s après avec le « bloup » `trouve` ; rien n'est écrit, sac et maison inchangés) ; **S'asseoir** (posée sur le siège : hanches de Sitting_Idle à 0,17 m, recul 0,23 m, mesurés sur la fille chibi ; hauteur du siège calculée sur le modèle) ; **S'allonger** (modèle basculé de 90°, la tête sur l'oreiller, côté opposé au devant du lit ; elle se relève du côté d'où elle est venue) ; **Allumer / Éteindre** (Interact, `OmniLight3D` chaude sans ombre au-dessus de la lampe, son `lampe`, 3 au plus : avec le plafonnier, 4 lumières, PLAN §7) ; **Toucher** (Interact, son `bouton`, `reveler` pour la radio, l'enceinte, la télévision). Un petit déplacement de 0,3 s la met en place (sans collision, comme les objets posés).
  - `Joueuse.occupee` et le signal `veut_bouger` : occupée, elle ne bouge pas, ne tombe pas, ne saute pas ; le joystick ou « Sauter » émet `veut_bouger` (assise ou allongée : elle se lève ; sinon l'action s'arrête). Assise ou allongée, le gros bouton dit **Se lever**. `principal.figer(true)` (Décorer, atelier, panneau du temps…) et la sortie arrêtent l'action (`arreter()`).
  - `PersonnageQuaternius.jouer_action()` / `finir_action()` / `en_action()` (`ACTIONS`) ; `definir_vitesse()` laisse finir une action d'un coup, puis revient au repos.
  - `scripts/perso/animation_manger.gd` (`AnimationManger`) : Idle dupliquée, pistes du bras droit remplacées ; la pose « main à la bouche » est une cinématique inverse à deux os (épaule, coude ; coude vers le bas et l'extérieur) sur les poses de Idle avec les échelles de l'effet chibi (la bouche de la grosse tête, `BOUCHE` dans le repère du modèle adulte, suivie par l'os Head), la main tournée doigts vers la bouche ; 3 bouchées (0,65, 1,05, 1,45 s), 2,5 s en tout. Ajoutée à `animations.res` par `outils/preparer_personnage.gd` (avec Sitting_Idle).
  - **Formes de tête** (onglet « Maquillage » renommé **Visage**, section « Forme de la tête » en premier) : `ronde` (d'origine, gratuite), `ovale` (os Head × 0,9 en largeur, × 1,1 en hauteur ; gratuite), `coeur` (menton fin : `genere/tete_coeur.res`, `VisageKawaii.en_coeur()`, le bas du devant du visage se resserre de 36 % vers le menton, les pommettes s'élargissent de 5 %, normales suivies par la jacobienne ; 8 étoiles), `petite` (os Head × 0,88 ; 6 étoiles). `PersonnageQuaternius.FORMES_TETE` et `definir_forme_tete()`, `ModificateurChibi.forme_tete` (axes du modèle passés dans les axes de l'os Head). Catalogue : section `[visage]` de `garde_robe.cfg`, catégorie `tete` de `GardeRobe` (clé `tete` dans la tenue ; une tenue sans `tete` garde la tête ronde, sans changer le schéma 5). Vignettes dessinées par code (`Vignettes`, catégorie « tete », couleur de la peau). Portrait : `tete=`.
  - Sons (`outils/sons.py`, régénéré ; les autres WAV sont identiques) : `croquer` (deux souffles feutrés et un « tok » de marimba sol 4, 0,32 s, −27 dBFS) et `lampe` (petit clic feutré puis do 5 et sol 5 doux, 0,6 s, −24 dBFS).
  - Tests : `tests/test_actions_maison.gd` (7) : pour la gourmandise, la chaise, le lit, la lampe et les livres, pas de bouton à 2,4 m, le bon texte à 1,5 m, le bouton lance l'animation attendue (Manger, Sitting_Idle, Idle couchée, Interact), la gourmandise quitte sa place puis revient (3 « croc », sac et maison inchangés), assise sur le siège et couchée sur le lit puis « Sauter » la relève à côté du meuble, lampe allumée puis éteinte ; se lever au joystick puis marcher, Décorer pendant qu'elle est assise (action arrêtée, décoration normale), toucher la chaise à l'écran, sortir assise ; la main près de la bouche à chaque bouchée ; formes au catalogue, `tete_coeur.res` à jour ; forme achetée, gardée, relue (même schéma) et portée par un nouveau personnage ; pour chaque forme, aucun sommet de l'arrière avec le visage, l'arrière du crâne à sa place, tête posée (skinning, échelle de l'os comprise) toujours profonde ; l'atelier (onglet Visage, vignettes, essai, achat, garder). `test_sons` : 15 sons. `./outils/tests.sh` : TOUT EST VERT (143 tests, .pck compris) ; `./outils/budget.sh` : BUDGET RESPECTÉ (rien de changé : tête en cœur de 3 942 triangles comme la ronde, pas d'ombre pour les lampes).
  - Captures relues : `build/captures/manger_utiliser/` (`bouton_manger` : « Manger » près du gâteau sur la table basse, `manger` : la part de gâteau à la bouche, `assise` : sur la chaise, « Se lever », `allongee` : sur le lit, la tête sur l'oreiller, `lampe` : la lampe allumée éclaire le sol, `toucher`), `build/captures/formes_tete/` (chaque forme de face, de trois quarts arrière et de dos, `planche_formes.png` ; de profil avec les cheveux courts, `planche_profils.png` ; `atelier_visage.png`). Options de capture `utiliser=`, `apres=`, `face=`.
- **Choix** : la gourmandise n'est jamais mangée « pour de vrai » (jeu libre : elle revient) ; Manger composée par cinématique inverse plutôt qu'à la main (la main suit la bouche de la grosse tête) ; s'asseoir sans Sitting_Enter / Sitting_Exit (un petit glissé de 0,3 s, plus simple à poser sur des meubles réduits) ; les lampes allumées ne sont pas sauvegardées ; ovale et petite par l'échelle de l'os (cheveux et accessoires suivent), cœur par un second maillage (le menton ne se fait pas par une échelle).
- **Écarts** : pas d'animation pour s'allonger ni dormir dans le pack : elle est couchée sur le dos, les yeux ouverts (le visage est dessiné), d'où « S'allonger » plutôt que « Dormir ». Toucher un objet de loin (jusqu'à 8 m) l'y amène par le même petit glissé de 0,3 s.
- **Reste (iPad)** : la lisibilité de la bouchée (gourmandise de 9,5 cm dans la main), la hauteur des sièges réduits, la lumière des lampes en rendu Mobile, la différence entre les formes de tête à l'œil d'une enfant.

### Étape 8
- **Fait (cloud)** :
  - **Réglages de la voix** (espace parents, section Réglages, sous le volume et les bruits de pas ; `scripts/ui/espace_parents.gd`) : « Vitesse de la voix » (curseur 0,5 à 1,5, 0,8 par défaut comme speakWord(), avec un mot pour le parent : « 0,8 · un peu lente » ; au lâcher la voix dit une phrase), **Essayer la voix**, puis une rangée par langue (française, anglaise, espagnole, allemande) : flèches < et > qui font le tour de « Automatique » puis des voix de l'appareil pour cette langue (`DisplayServer.tts_get_voices()`, région exacte d'abord, puis par nom), le nom de la voix (« Automatique (Thomas) », « Amélie (fr-CA) »), **Écouter**. Flèches grises s'il n'y a qu'une voix, « aucune sur l'appareil » s'il n'y en a pas. Boutons de 56 px de haut au moins.
  - Autoload `Voix` : `voix_de_langue()`, `voix_choisie()` / `choisir_voix()`, `debit()` / `regler_debit()`, `essayer(code)` (phrase courte dans la langue), `voix_pour()` prend d'abord la voix choisie si elle est toujours sur l'appareil (sinon l'automatique d'avant) ; le débit choisi part avec chaque énoncé. `simuler(voix)` remplace les voix du système par des voix inventées (tests, captures : rien n'est dit, les énoncés vont dans `envoyes`).
  - Sauvegarde : `reglages.debit_voix` (0,8) et `reglages.voix` ({code de langue : id de voix}, vide = automatique) ajoutées à `vide()` : une ancienne sauvegarde les reçoit avec leur valeur par défaut, **schéma 5 inchangé** (comme `volume_sons` et `bruits_pas`). Une valeur abîmée revient à l'automatique, le débit est borné.
  - **`outils/installer_ipad.sh`** réécrit pour la réinstallation de chaque semaine (compte Apple gratuit : 7 jours) : `TEAM_ID=… ./outils/installer_ipad.sh` depuis `jeu-3d/` sur le Mac. 7 étapes avec messages en français : vérifications (macOS, Xcode ≥ 15, devicectl, TEAM_ID de 10 caractères) ; Godot 4.7.2 macOS et modèle iOS dans `.outils/` (`godot.sh`, qui gérait déjà macOS) ; plugin SelecteurPhotos compilé par `compiler_plugin_ios.sh` s'il manque ; export Godot seulement si le jeu a changé (empreinte : commit, `git status`, `git diff`, plugin ; `EXPORTER=1/0` pour forcer) ; iPad trouvé par `devicectl list devices --json-output` (joignable, puis câble, puis appairé ; mode développeur vérifié ; `IPAD_ID` pour choisir) ; `xcodebuild -allowProvisioningUpdates` (journal `build/journaux/xcodebuild.log`, causes courantes expliquées) ; `devicectl device install app` par-dessus, lancement, et la date limite de la prochaine réinstallation. Rappel dans le script et le README : même bundle id et même équipe = sauvegarde gardée ; ne jamais « Supprimer l'app ». `exporter_ios.sh` importe d'abord les assets sur une copie neuve (`.godot/imported` absent). Vérifié par `bash -n` et `shellcheck -x` (aucune remarque), et la partie python (lecture du JSON de devicectl) sur un JSON d'exemple ; **pas exécuté** (ni macOS ni iPad dans le cloud).
  - **Performances** : budgets relus (`budget.sh`) : dehors 90 à 134 appels de dessin (≤ 250) et 140 000 à 183 000 primitives (≤ 300 000), soit 54 % et 61 % au plus ; dedans 35 à 67 appels (≤ 150) ; personnage 15 appels et 57 500 primitives pour ses deux passes. Rien ne s'approche des limites. Gaspillages cherchés : ombres (une seule lumière avec ombre, le soleil, une cascade à 30 m ; lampes, plafonnier et atelier sans ombre ; herbe, objets, repères, coches, accessoires sans ombre portée), lumières (4 au plus dedans), `_process` (tous bon marché ou arrêtés quand inutiles : compteur caché, élan fini, éditeur caché), matériaux (maillages fusionnés par matériau, un matériau à couleurs de sommets pour objets et meubles) : rien d'évident. Ajouté : **économie d'images** de PLAN §7, jamais faite jusque-là (`scripts/monde/economie_images.gd`, nœud de `principal`) : 30 images/s quand le monde est figé et qu'aucun doigt n'a touché l'écran depuis 1,5 s, 60 dès qu'un doigt se pose (glisser, pincer, élan des listes restent fluides) ; sans écran (tests, budget), rien ne change.
  - **Export iOS allégé** : `exclude_filter` exclut aussi `assets/quaternius/tenues/*.gltf`, `*_BaseColor.png`, `*_ORM.png` et `T_Regular_Female_*` (ne servent qu'à `outils/preparer_personnage.gd` ; les pièces préparées n'ont aucune dépendance, le jeu ne charge que les textures éclaircies de `genere/` et les cartes de normales `T_*_Normal.png`, gardées). `.pck` iOS : **20 694 212 → 15 108 832 octets** (20,7 → 15,1 Mo, 622 → 604 fichiers). Vérifié : `tests.sh` étape 4/4 (le jeu lancé depuis le `.pck`, personnage compris) sans erreur, et un portrait (exploratrice, cheveux longs, nœud) rendu depuis le `.pck` seul (`build/captures/etape8/portrait_depuis_pck.png`). `tests/test_finitions.gd` vérifie que les glTF et textures d'origine des tenues sont exclus et que tout ce que l'assemblage du personnage charge (et ses dépendances) est exporté.
  - Tests : `tests/test_voix.gd` (4 : valeurs par défaut, ancienne sauvegarde sans les clés, même schéma, valeurs abîmées ; voix par langue triées, voix choisie prioritaire, relue après relance, voix disparue → automatique, débit borné et envoyé ; espace parents : 4 rangées, flèches et « Écouter » selon le nombre de voix, tour complet des voix françaises, « Essayer la voix » avec la voix et le débit choisis, fermeture qui enregistre ; sans voix) et `tests/test_finitions.gd` (2 : économie d'images, filtre d'export). `lancer_tests.gd` accepte `TESTS=mot1,mot2`. `./outils/tests.sh` : TOUT EST VERT (149 tests, .pck compris) ; `./outils/budget.sh` : BUDGET RESPECTÉ ; `./outils/exporter_ios.sh` réussit.
  - Captures relues : `build/captures/etape8/reglages.png` (section Réglages : volume, pas, vitesse, Essayer la voix, voix française et anglaise), `reglages_voix.png` (les 4 langues, voix inventées : flèches actives pour le français, grises pour l'anglais et l'allemand, « aucune sur l'appareil » pour l'espagnol), `portrait_depuis_pck.png`. Option de capture `parents=reglages` et `voix_simulees=1`.
  - README réorganisé pour Damien (tableau « l'essentiel », première installation, « Réinstaller chaque semaine » pas à pas avec les blocages courants, « Espace parents » et « Réglages ») ; ASSETS.md à jour (23 sons, animations ajoutées, tête en cœur, fichiers faits par nous, export allégé, tout en CC0 ou fait par nous).
- **Choix** : flèches < > plutôt qu'une liste déroulante (gros boutons au doigt, chaque choix est dit tout de suite) ; « Automatique » en premier choix (le comportement d'avant, qui suit les voix de l'appareil) ; une voix choisie puis supprimée de l'iPad revient à l'automatique sans rien écrire ; l'empreinte du jeu plutôt qu'un export à chaque fois (l'installation hebdomadaire sans changement de code prend 1 à 2 minutes de moins) ; 30 images/s seulement sans doigt sur l'écran (un 30 images/s permanent en pause aurait rendu Décorer et les glissés saccadés).
- **Écarts** : pas de relevé de performances sur l'iPad dans le cloud (seul l'iPad fait foi) ; les textures éclaircies de `genere/` et deux cartes de normales sont importées sans compression VRAM (repérées dans le `.pck`), laissées telles quelles faute de relevé de mémoire sur l'iPad (sous le budget de 1,2 Go de loin).
- **Reste (Damien)** : voir l'État : séance de test complète, relevés de performances (images/s à 60 en jeu, 30 sur une carte lue), réinstallation par-dessus pour vérifier que la sauvegarde est conservée ; écouter les voix proposées et choisir la plus agréable ; dire si la vitesse 0,8 convient.
