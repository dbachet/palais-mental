# Palais mental 3D

Le jeu iPad du palais mental (Godot 4.7.2, rendu Mobile). Le plan complet et l'état d'avancement sont dans [PLAN.md](PLAN.md).

Tout se fait en ligne de commande, depuis le dossier `jeu-3d/`. On n'ouvre jamais l'éditeur Godot.

## Pour Damien : l'essentiel

| Je veux… | Où |
|---|---|
| installer le jeu la première fois | [Installer sur l'iPad (la première fois)](#installer-sur-lipad-la-première-fois) |
| le remettre en route chaque semaine (compte Apple gratuit : 7 jours) | [Réinstaller chaque semaine](#réinstaller-chaque-semaine) : **une commande** |
| ajouter ou corriger une liste | [Espace parents](#espace-parents) puis [Ajouter une liste](#ajouter-une-liste-dans-le-jeu-sur-lipad) |
| régler le volume, les bruits de pas, la voix et sa vitesse | [Espace parents › Réglages](#réglages) |
| comprendre les modes | [Apprendre](#jouer--apprendre), [Interrogation](#jouer--interrogation), [QCM et relier](#qcm-et-relier), [L'atelier](#latelier), [Ma maison et le temps de jeu](#jeu-libre--ma-maison-et-le-temps-de-jeu), [Sons](#sons) |

La sauvegarde de l'enfant (étoiles, listes, progression, tenue, Ma maison) reste sur l'iPad quand on réinstalle **par-dessus**. Il ne faut jamais toucher « Supprimer l'app » sur l'iPad : c'est la seule chose qui l'efface.

## Vérifier le jeu (Linux ou Mac)

```bash
./outils/godot.sh     # télécharge Godot 4.7.2 et le modèle d'export iOS dans .outils/ (une seule fois)
./outils/tests.sh     # import, tests, puis 600 images sans écran, puis le jeu exporté (.pck) : « TOUT EST VERT »
./outils/capture.sh   # capture d'écran dans build/captures/village.png (Linux, avec xvfb)
```

`RENDU=mobile ./outils/capture.sh …` capture avec le rendu Mobile de l'iPad (Vulkan logiciel « lavapipe » : `apt-get install mesa-vulkan-drivers`) au lieu de Compatibility. `capture.sh` accepte des options (dont `parents=calcul|panneau|editeur` pour l'espace parents), par exemple `./outils/capture.sh sortie=build/captures/marche.png marche=1 perfs=1 lacet=40`, `pos=-26,-26 rot=45` (placer la joueuse dans le village), `entrer=3` (capture dans la maison 3), `saut=0.4` (la joueuse en l'air, 0,4 s après le décollage), `maison=3:30:2.4:7` (caméra libre sur la maison 3 : 30° de côté, 2,4 m de haut, à 7 m, pour voir le toit), `atelier=vetements tourne=60` (l'atelier, la fille tournée de 60°), `empiler=1` (Ma maison : des objets sur des meubles et sur le lit), `defiler=300` (fait défiler la liste ouverte de Décorer ou de l'atelier) ou `cachettes=1` (repères jaunes des cachettes). La liste complète est en tête de `outils/capture.gd`.

```bash
./outils/budget.sh    # 29 mesures (10 dehors, 18 dedans, le personnage seul) et le tableau build/journaux/budget.txt
```

Pour ne lancer que quelques fichiers de tests : `TESTS=voix,sons ./outils/tests.sh` (les fichiers `tests/test_*.gd` dont le nom contient un de ces mots ; les étapes 3 et 4 tournent quand même).

`budget.sh` vérifie le budget de rendu (PLAN §7) : dehors, 250 appels de dessin et 300 000 primitives au plus ; dedans, 150 appels de dessin au plus. Il finit sur « BUDGET RESPECTÉ » ou échoue.

Si les assets Quaternius changent, refaire les ressources dérivées (tête découpée, bras en deux surfaces, animations, texture claire de la tenue), puis relancer les tests :

```bash
source ./outils/godot.sh && "$GODOT" --headless --path . -s res://outils/preparer_personnage.gd
```

## Installer sur l'iPad (la première fois)

Sur le Mac, une seule fois :

1. **Xcode** (15 ou plus, App Store) : l'ouvrir une fois, accepter la licence, laisser installer les composants (« iOS »).
2. **Compte Apple** : Xcode > Settings > Accounts > « + » > Apple ID. Un compte gratuit suffit ; il crée l'équipe « Personal Team ». Noter son **Team ID** (10 caractères, par exemple `ABCDE12345`) : il est affiché dans Accounts, ou dans un projet déjà signé (`grep DEVELOPMENT_TEAM build/ios/PalaisMental.xcodeproj/project.pbxproj`). Il n'est jamais écrit dans le dépôt.
3. **Le dépôt** : `git clone` (ou `git pull`) puis `cd palais-mental/jeu-3d` et la branche du jeu.
4. **L'iPad** : le brancher au Mac (câble USB-C), le déverrouiller, toucher « Se fier » ; Réglages > Confidentialité et sécurité > **Mode développeur** > activé (l'iPad redémarre, confirmer « Activer »). Avec Temps d'écran (contrôle parental), autoriser « Installation d'apps » pendant l'installation.
5. Lancer la même commande que chaque semaine (ci-dessous). Elle télécharge Godot 4.7.2 pour macOS dans `.outils/` et compile le plugin de la photothèque la première fois (quelques minutes).
6. La toute première fois seulement, l'iPad refuse d'ouvrir l'app : Réglages > Général > **VPN et gestion de l'appareil** > le compte développeur > **Faire confiance**. Puis toucher l'icône « Palais mental ».

## Réinstaller chaque semaine

Avec un compte Apple gratuit, l'app installée **expire au bout de 7 jours** (elle ne s'ouvre plus). La réinstaller par-dessus la remet en route pour 7 jours, **sans rien perdre**. Sur le Mac, l'iPad branché et déverrouillé :

```bash
cd ~/Projects/palais-mental/jeu-3d     # le dossier jeu-3d du dépôt cloné
git pull                               # facultatif : prendre la dernière version du jeu
TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh
```

(remplacer `ABCDE12345` par le Team ID ; on peut aussi écrire `export TEAM_ID=ABCDE12345` une fois dans `~/.zshrc`, puis seulement `./outils/installer_ipad.sh`).

Le script affiche ses 7 étapes en français :

1. vérifie le Mac (macOS, Xcode 15 ou plus) et `TEAM_ID` ;
2. télécharge Godot 4.7.2 pour macOS et le modèle d'export iOS dans `.outils/` s'ils manquent (`outils/godot.sh`) ;
3. compile le plugin de la photothèque s'il manque dans `ios/plugins/selecteur_photos/` (`outils/compiler_plugin_ios.sh`) ;
4. refait le projet Xcode (`outils/exporter_ios.sh`) seulement si le jeu a changé depuis le dernier export (autre commit, fichier modifié, plugin recompilé), sinon réutilise `build/ios/` ;
5. trouve l'iPad branché (`xcrun devicectl list devices`) et vérifie le mode développeur ;
6. compile et signe (`xcodebuild -allowProvisioningUpdates` : Xcode renouvelle tout seul le profil de 7 jours) ; journal dans `build/journaux/xcodebuild.log` ;
7. installe **par-dessus** (`xcrun devicectl device install app`), lance le jeu, et dit jusqu'à quand il marchera.

**La sauvegarde est gardée** : iOS conserve les données d'une app réinstallée avec le même identifiant (`fr.palaismental.jeu3d`, figé pour toujours) et la même équipe. Seul « Supprimer l'app » sur l'iPad l'efface. Par sécurité, on peut copier la sauvegarde à la main : app Fichiers > Sur l'iPad > Palais mental (`sauvegarde.json` et le dossier `listes`).

Options : `IPAD_ID=<UDID>` (plusieurs appareils branchés), `EXPORTER=1` (refaire l'export quoi qu'il arrive) ou `EXPORTER=0` (réutiliser `build/ios/` tel quel), `LANCER=0` (ne pas lancer le jeu).

Si ça bloque :

- « aucun iPad trouvé » : rebrancher, déverrouiller, « Se fier », puis `xcrun devicectl list devices` ;
- « mode développeur désactivé » : voir l'étape 4 de la première fois ;
- « No Accounts » ou « No profiles » : Xcode > Settings > Accounts, vérifier le compte et que `TEAM_ID` est celui de la Personal Team ;
- « maximum number of apps » (3 apps de développement au plus avec un compte gratuit) : supprimer une **autre** app de développement, jamais Palais mental ;
- l'app ne s'ouvre plus en semaine : elle a expiré, relancer la commande.

Exporter seul (Linux ou Mac, par exemple pour vérifier dans le cloud) : `TEAM_ID=ABCDE12345 ./outils/exporter_ios.sh` (projet Xcode dans `build/ios/` ; sans `TEAM_ID`, un identifiant fictif suffit pour vérifier l'export). Le plugin seul : `./outils/compiler_plugin_ios.sh` (Mac, Xcode complet ; sans lui, tout marche, mais les photos passent par l'app Fichiers).

Ne partent pas dans l'app : `tests/`, `outils/`, `build/`, et ce qui ne sert qu'à préparer le personnage (animations d'origine, glTF des tenues et leurs textures d'origine : `exclude_filter` de `export_presets.cfg`). Le paquet du jeu pèse 15,1 Mo.

## Espace parents

1. Garder le doigt **2 secondes** sur le petit rouage en bas à droite de l'écran.
2. Résoudre le calcul avec le pavé numérique (c'est le parent qui tape), puis **OK**.
3. Le panneau s'ouvre ; le jeu est en pause tant qu'il est ouvert. En haut, les **5 maisons** et leur liste (nom, type, nombre d'éléments, date) avec **Créer la liste** ou **Modifier la liste** (voir « Ajouter une liste »). En dessous, les **Réglages** (faire défiler le panneau). **Fermer** enregistre tout et relance le jeu.

### Réglages

- **Volume des sons** : curseur (80 % par défaut) ; un petit son d'essai au lâcher.
- **Bruits de pas** : Oui / Non (**Non** par défaut).
- **Vitesse de la voix** : curseur de 0,5 à 1,5 (1 = débit normal de l'iPad ; **0,8** par défaut, comme l'app web), avec un mot (« un peu lente »…). Au lâcher, la voix dit une phrase à la nouvelle vitesse ; **Essayer la voix** la redit.
- **Voix française, anglaise, espagnole, allemande** : les flèches **<** et **>** font le tour des voix installées sur l'iPad pour cette langue (`DisplayServer.tts_get_voices()`), en commençant par **Automatique** (la voix de la langue exacte, fr-FR, en-GB, es-ES, de-DE, sinon une voix proche ; à langue égale, la meilleure installée : « Premium », puis « améliorée », puis celle livrée d'office, et les voix robotiques Eloquence en dernier). Chaque choix est dit tout de suite ; **Écouter** le redit. Les flèches sont grises s'il n'y a qu'une voix ; « aucune sur l'appareil » s'il n'y en a pas (rien n'est alors dit, le jeu marche quand même). Les voix les plus naturelles (« Premium » et « améliorées », par exemple **Audrey (Premium)** en français) se téléchargent dans Réglages > Accessibilité > Lire et énoncer (Contenu énoncé avant iPadOS 26) > Voix ; en « Automatique », le jeu les prend dès le retour dans l'app. Si une voix choisie est supprimée de l'iPad, le jeu revient à l'automatique.

Tout est gardé dans la sauvegarde (`reglages` : `volume_sons`, `bruits_pas`, `debit_voix`, `voix`), sans changer de schéma : une sauvegarde d'avant reçoit les valeurs par défaut. Capture : `./outils/capture.sh parents=reglages voix_simulees=1` (voix inventées, faute de synthèse vocale dans le cloud).

## Jouer

- **Se déplacer** : poser le pouce n'importe où sur la moitié gauche de l'écran, puis glisser. Pousser à fond fait courir. Le joystick ne démarre que si le doigt glisse (plus de 14 px) ou reste posé plus d'un quart de seconde, depuis le point de contact ; un toucher court à gauche choisit l'objet, la porte ou le repère touché, comme à droite.
- **Sauter** (retour de l'enfant : « on peut pas sauter ») : le gros bouton rond « Sauter » en bas à droite (128 px, flèche dessinée par code, au-dessus de la petite roue de l'espace parents). Un saut doux d'environ 0,9 m avec un petit « hop » de marimba, en marchant, en courant ou sur place, dehors comme dans les maisons ; pas de double saut (le bouton pâlit en l'air), et en l'air on change peu de direction. Le bouton n'apparaît que quand on peut bouger : caché quand le monde est figé (carte, choix de la porte, QCM, atelier, décoration, espace parents). Le doigt posé dessus ne tourne pas la caméra et ne choisit pas d'objet. On peut monter sur un banc ou un petit rocher, jamais par-dessus une clôture, la fontaine ou les bords du village ; dans les maisons, un plafond invisible arrête la tête (collisions « pour sauter seulement », couche `Joueuse.COUCHE_SAUT`, que la caméra ignore).
- **Tourner la caméra** : glisser un doigt sur la moitié droite. Elle revient derrière la joueuse après 2 s.
- **Rapprocher ou éloigner la caméra** : pincer à deux doigts sur la moitié droite (molette sur ordinateur), seulement quand le monde n'est pas figé. Dehors de 2,5 à 7 m, dedans de 2 à 4,5 m ; les deux distances sont gardées dans la sauvegarde. Pendant un pincement, la caméra ne tourne pas.
- **Toucher une cible** (porte, objet, repère, tableau, miroir de l'atelier) : le doigt choisit la cible la plus proche à l'écran (90 px à 1180 × 820), même cachée derrière un meuble ; à égalité, la plus proche de la joueuse. Le gros bouton (« Regarder », « M'interroger », « Atelier ») apparaît à 2 m ou moins (à plat), même pour une cible posée en hauteur.
- **Compteur de performances** : toucher l'écran avec 3 doigts (F3 sur ordinateur) : images par seconde, appels de dessin, triangles, mémoire. Pour économiser la batterie, le jeu passe à 30 images/s quand le monde est figé (carte, panneau, atelier, décoration, espace parents) et qu'aucun doigt ne touche l'écran depuis 1,5 s ; il revient à 60 dès qu'un doigt se pose (`scripts/monde/economie_images.gd`). Le compteur affiche donc 30 sur une carte qu'on lit : c'est voulu.
- **Sur ordinateur** : Z Q S D ou les flèches (Maj pour courir), Espace pour sauter ; la souris imite un doigt.

- **Entrer dans une maison** : s'approcher de sa porte, puis toucher le gros bouton « Entrer » (ou toucher la porte elle-même). Pour ressortir : « Sortir » en haut à droite, ou la porte de la pièce.
- **Nager dans la mare** (demande de l'enfant : « pouvoir aller dans la mare ») : la mare, au nord-est du village, est creusée sous le pré. On y entre en marchant : sur le bord, elle **patauge** (l'eau aux genoux puis à la taille, elle avance plus lentement) ; plus loin, là où elle n'a plus pied, elle **nage** (animations Swim_Fwd et Swim_Idle du pack, corps redressé pour que le visage reste toujours au-dessus de l'eau, petit balancement, un peu moins vite ; le joystick marche pareil). Le bouton « Sauter » devient **« Plouf »** : un petit bond dans l'eau. Elle sort en nageant puis en marchant vers n'importe quel bord. Ni noyade, ni danger, ni chronomètre. Eau douce et transparente (petites vagues, écume au bord, reflets), des ronds dans l'eau autour d'elle, des gouttes et un petit « plouf » en entrant et en sautant. Les compagnons volent au-dessus de l'eau (le lapin et le mouton y flottent comme des bouées). Le code est fait pour resservir à la piscine : une `ZoneEau` (`scripts/monde/zone_eau.gd`, ronde ou rectangulaire, la surface et sa hauteur ; le fond est le décor) à laquelle la joueuse réagit seule. Capture : `./outils/capture.sh pos=21,-20.6 rot=200 lacet=20` (elle nage au milieu), `entree=0.6,0.8` (elle avance), `saut=0.12` (le « plouf »).
- **Les animaux du village** (demande de l'enfant) : 13 animaux faits par code, dans le style doux des compagnons : deux chats, deux chiens, deux lapins, une cane et ses deux canetons sur la mare, une poule et son poussin, un hérisson et un écureuil. Chacun se promène dans son coin, s'arrête pour un petit geste (s'asseoir, se coucher, renifler, faire sa toilette, picorer, grignoter, plonger la tête dans l'eau), la regarde quand elle approche et s'écarte doucement si elle marche sur lui (il ne la bloque jamais). Tout près, le gros bouton propose **« Caresser le chat »** (le chien, le lapin…) ou, au bord de la mare, **« Nourrir les canards »** (toucher l'animal marche aussi) : petit bond de joie, cœurs, un son très doux, puis il la suit quelques secondes ; les canards viennent picorer les miettes. Le code de la promenade (`scripts/monde/promeneur.gd`, `scripts/monde/carte_passage.gd`) est fait pour resservir aux petits monstres de la nuit et aux enfants. Capture : `./outils/capture.sh animal=chien caresser=0.5` ; planche de tous les animaux : `outils/planche_animaux.gd` (voir son en-tête).
- **Les magasins** (demande de l'enfant) : à l'ouest de la place, la **Boutique d'habits** (maison 7) ; à l'est, le **Magasin de meubles** (maison 8). Auvents rayés, icône sur la plaque, panneau « Ouvert », vitrines éclairées la nuit ; ils sont toujours ouverts et tout y est gratuit (aucun prix, aucune étoile). Dedans, une vendeuse (le personnage du jeu, autre tenue et autre coiffure) dit bonjour (bulle et voix). Boutique : six mannequins habillés ; devant l'un d'eux, **« Essayer »** l'habille tout de suite (elle tourne sur elle-même), et le **miroir magique** la montre de face ; **« Garder »** (devant le mannequin ou le miroir) la lui laisse pour de bon, **« Remettre ma tenue »** ou sortir sans garder la rend. Magasin de meubles : tout ce que Décorer connaît (meubles sur des estrades, petits objets sur l'étal, gourmandises sur des gradins) ; **« Prendre »** ajoute un exemplaire à Ma maison (« C'est dans ta maison ! »), jusqu'à 6 de plus par objet. Les compagnons entrent, les animaux restent dehors. Captures : `./outils/capture.sh magasin=7 essayer=fete miroir=1`, `magasin=8 article=meuble:radio prendre=1` (voir l'en-tête de `outils/capture.gd`).

## Jouer : Apprendre

Les deux façons de réviser portent les noms de l'app web : **Apprendre** et **Interrogation** (d'abord appelées « Découvrir » et « Se rappeler » ; retour de Damien sur l'iPad). Dans les deux, la pièce montre **les mêmes objets aux mêmes places** : chaque élément de la liste est rangé dans une gourmandise du Food Kit, toujours la même (écrite dans la sauvegarde), qui sert de point d'appui à la mémoire. Dans le code, les noms internes restent `decouvrir` / `Decouvrir` et `rappel` / `SeRappeler`.

1. Devant une maison qui a une liste, « Entrer » ouvre un petit panneau : **Apprendre**, **Interrogation**, **M'interroger sur ceux-là** (seulement s'il y a des éléments « à revoir ») et **Pas maintenant**. La ligne du haut donne la liste, son type et son niveau. Une maison sans liste s'ouvre directement, sans objets.
2. Dans la pièce, chaque élément de la liste (question, leçon, mot) est rangé sur sa cachette, dans une gourmandise du Food Kit bien visible (36 cm de haut ou 46 cm de large au plus, sans dépasser de son étagère) qui **scintille doucement**. Le compteur « Vus 3/12 » est en haut, avec la consigne « Choisis un objet et tape dessus pour voir ce qui y est rangé. »
3. Pour regarder : **toucher l'objet** (un petit halo doré, visible à travers les meubles, montre les objets pas encore vus), ou s'en approcher (2 m ou moins) et toucher **Regarder**. Le monde se fige (la joueuse ne bouge plus, le joystick disparaît) et la carte s'ouvre en plein écran :
   - question : la question, puis « Réponse » et la réponse ;
   - leçon : le titre, l'image (la toucher l'ouvre en grand : glisser un doigt la déplace sans qu'elle sorte de l'écran, pincer zoome de ×1 à ×4 entre les doigts, toucher deux fois bascule entre ×1 et ×2,5 ; **Fermer** reste toujours visible), puis le texte ;
   - mot : la voix dit le mot, puis il s'anime lettre par lettre (en rose, agrandi) ; **Rejouer** et le curseur **Rapide / Lent** (0,5 à 2 s par lettre, retenu d'une fois sur l'autre) ;
   - langue : le mot montré, dit dans sa langue, puis sa traduction animée et dite dans la langue à écrire (si la case « Dire aussi le mot en … » de la liste est décochée, seule la traduction est dite ; le mot montré reste écrit).
   En haut de la carte, l'objet et sa cachette (« Une pomme, sur l'oreiller du lit »). **Écouter** relit la carte phrase par phrase. **J'ai vu** ferme la carte et le monde repart.
4. Un objet vu porte une petite coche verte et ne scintille plus. La première fois qu'un objet est trouvé, il va dans le **sac** (il servira à meubler sa maison).
5. Les images des leçons sont aussi des **tableaux** accrochés au mur, près de la cachette de leur leçon : près d'un tableau, **Regarder le tableau** (ou le toucher) le montre en grand.
6. Quand tout est vu : « Bravo ! Tu as vu 12 objets » et **3 étoiles** (une fois par visite, comme l'app web). On peut continuer à se promener et revoir les objets.

Pas de chronomètre, pas de son fort : un petit son doux à l'ouverture d'une carte et quand un objet est trouvé (voir « Sons »). Les boutons n'ont pas d'emoji (l'iPad ne les affiche pas avec la police du jeu) : leurs icônes viennent du Kenney Mobile Controls.

## Jouer : Interrogation

Les règles sont celles de l'app web (`verdict()`, `finRappel()`, `createWordPattern()`), portées dans `scripts/jeu/regles_rappel.gd`.

1. « Interrogation » : les **mêmes objets** qu'en Apprendre sont à leur place. Chacun a un **repère d'état** : à faire, un halo doux qui respire (un point rond au-dessus, visible à travers les meubles, et un cercle dessous) ; « à revoir », un repère **orange** ; réussi, une **coche verte** ; raté pendant la session, orange plus pâle (il ne se touche plus). Le compteur « Fait 0/12 » est en haut, avec la consigne « Choisis un objet : te souviens-tu de ce qui y est rangé ? ».
2. **Toucher l'objet**, ou s'en approcher (2 m ou moins) et toucher **M'interroger** : le monde se fige et la carte s'ouvre, avec l'objet et sa cachette en haut. Elle demande de se rappeler :
   - question d'une liste **Questions** : la question, **Voir la réponse**, puis **Je savais** ou **À revoir** ; d'une liste **QCM**, **Relier les réponses** ou **QCM + relier** : voir [QCM et relier](#qcm-et-relier) ;
   - leçon : un indice selon le niveau (niveau 1 : le titre et les 5 premiers mots ; niveau 2 : le titre seul ; Ninja : rien), **Voir le cours**, puis **Presque rien** (0), **Une partie** (½) ou **L'essentiel** (1). Une leçon avec une **image** (comme celle des volcans) la montre dès le début, à tous les niveaux, sous « Sais-tu expliquer cette image ? » et au-dessus de l'indice (la toucher l'ouvre en grand, comme en Apprendre) ; après **Voir le cours** : « Savais-tu expliquer l'image ? » avec **Je ne savais pas** (0), **Un peu** (½) ou **Je savais** (1) ;
   - mot : la **dictée** de l'app web (étape 5b), sans chronomètre. La voix dit le mot (**Réécouter**) ; « Complète le mot » et la ligne du niveau (« Niveau 1 (Facile) · 2 lettres à trouver · 1 étoile par mot ») ; des **cases** montrent le mot avec un bloc de lettres à trouver (2 au niveau 1, une de plus par niveau ; au niveau Ninja tout le mot, avec 1 ou 2 cases pièges). On tape avec le **clavier à l'écran** (AZERTY, signes ' - ( ), accents toujours visibles, espace, **Effacer**, **Valider** à droite) : les lettres tapées sont roses. Juste : le mot en vert, « Bravo ! » et les étoiles. Faux : les bonnes lettres en vert ou en rouge, puis le mot juste dit et animé lettre par lettre. Puis **Continuer** ;
   - langue : la même dictée : le mot de départ montré et dit dans sa langue (sauf si la case « Dire aussi le mot en … » de la liste est décochée : il est seulement écrit, et **Réécouter** n'apparaît qu'après **Valider**), on écrit la traduction ; le mot juste est toujours dit dans la langue apprise.
   **Plus tard** ferme la carte sans rien noter. Un objet réussi porte une coche verte ; un objet raté garde un repère orange. L'objet reste toujours visible.
3. Les boîtes (0 jamais vue, 1 à revoir, 2 ça vient, 3 maîtrisée) changent tout de suite et sont écrites dans la sauvegarde : « Je savais » fait passer de 0 à 2, sinon +1 jusqu'à 3 ; moins d'un point remet en boîte 1.
4. Une session, c'est la pièce : 12 cachettes au plus (une liste plus longue se fait en plusieurs paquets sur les mêmes cachettes). À la fin, un écran calme : le score (« 10,5 / 12 points »), **+5 étoiles**, le niveau, puis « À retravailler » avec ses éléments.
   - Questions, QCM, relier : 80 % des points sur toute la liste fait monter d'un niveau (jamais descendre) ; deux niveaux gagnés : **Ninja**. Toutes les boîtes à 3 : Ninja aussi.
   - Mots et langue : la réponse doit être exacte (accents compris ; majuscules et apostrophes typographiques acceptées). 80 % de mots justes fait monter d'un niveau ; le dernier niveau est Ninja. Chaque mot juste rapporte 1 + niveau étoiles, et une pièce sans faute (5 mots au moins) un bonus (5 + niveau) et un coffre rare. Un mot est « à revoir » s'il a déjà été demandé et réussi moins de 80 % du temps.
   - Niveau gagné : un **meuble** du Furniture Kit va dans le sac. Liste Ninja : la **maison devient dorée** sur la place, et un **coffre rare** donne 10 étoiles et une gourmandise rare du Food Kit.
5. **M'interroger sur ceux-là** (devant la porte) refait une session avec les seuls éléments « à revoir » ; elle ne change pas le niveau d'une révision, mais peut monter celui d'une liste de mots (comme l'app web).

## QCM et relier

Les types de listes **QCM**, **Relier les réponses** et **QCM + relier** (choisis par les parents dans l'éditeur, comme Mots ou Langue) se jouent en Interrogation, dans la maison, avec les mêmes objets, le même compteur, le même écran de fin. Toucher l'objet d'une question ouvre un écran plein écran (les règles de `js/jeux-cartes.js`, `scripts/jeu/partie_cartes.gd`, `scripts/ui/ecran_exercice.gd`) :

- **QCM** : la question et 4 bulles (les mauvaises réponses viennent des autres questions, les homophones d'abord : « à » pour « a », « est » pour « et »). Juste : la bulle devient verte et on continue. Faux : la bonne devient verte, la touchée rose, puis **Continuer**. Il faut au moins 4 réponses différentes (les accents comptent : « a » et « à » en sont deux).
- **Relier les réponses** : l'objet touché et 2 à 4 autres questions pas encore faites (manches de tailles voisines, 5 au plus) ; toucher une question puis sa réponse. Une paire trouvée sans erreur compte juste. Il faut au moins 3 questions.
- **QCM + relier** : en alternance, un QCM puis une manche de relier (tant qu'il reste 3 questions), etc.
- **Plus tard** ferme sans rien noter. Juste = 1 point, faux = 0 ; la boîte monte au plus à « ça vient » (2) : reconnaître n'est pas savoir. Les leçons gardent leur carte (indice, **Voir le cours**, 0 / ½ / 1). Le niveau monte avec 80 % des points, comme pour Questions : deux bonnes sessions mènent à Ninja et à la maison dorée. 5 étoiles par session finie, +5 min de jeu.

- **Voix** : la synthèse vocale de l'iPad (`DisplayServer.tts_speak`), une voix française, anglaise, espagnole ou allemande selon `Reglages.LANGUES`, la voix et le débit choisis dans l'espace parents (Réglages) ; sans voix installée, rien n'est dit et tout marche quand même. Sur Linux, elle n'est essayée qu'avec `PALAIS_VOIX=1` ; les tests remplacent les voix du système par des voix inventées (`Voix.simuler()`).
- **Sauvegarde** : un seul fichier, `user://sauvegarde.json` (autoload `Sauvegarde`, schéma 7). Il garde les étoiles, le sac, les meubles, les anciens achats de l'atelier (sans effet : tout est gratuit) et la tenue gardée, Ma maison meublée et le temps de jeu du jour, les éléments déjà vus, l'objet de chaque élément, les réglages (vitesse des lettres, distances de la caméra), et la progression des listes (identifiants, cachettes, boîtes, niveau, Ninja). Chaque changement est écrit tout de suite : d'abord dans `sauvegarde.json.tmp`, puis les copies tournent (`.1`, `.2`, `.3` : les trois états précédents) et le temporaire est renommé. Un fichier principal illisible (coupure, disque plein) est gardé à côté en `.illisible` et la copie `.1` est reprise (puis `.2`, `.3`). Une sauvegarde du schéma 1 à 6 est migrée (le schéma 3 ajoute `garde_robe` : `achats` et `tenue` ; le schéma 4, `maison` et `temps_jeu` ; le schéma 5, `dessus` à chaque objet posé, faux pour les anciens ; le schéma 6 renomme `temps_jeu.achete` en `gagne` : les minutes achetées le jour même restent gagnées ; le schéma 7 ajoute `piece` à chaque objet posé, 0 pour les anciens : ils restent dans la grande pièce, aux mêmes cases), et l'ancien `user://progression_listes.json` (étape 3) y est repris puis renommé en `.migre`.
- **Places des tableaux** : clé `tableaux` de chaque `donnees/maisons/maison_N.cfg` (6 par pièce).
- **Captures** : `./outils/capture.sh apprendre=1 vus=3` (ou `decouvrir=1` ; objets, 3 déjà vus), `regarder=0` (carte de la cachette 0), `anim=2.5` (lettres animées), `zoom=1`, `tableau=0`, `bravo=1`, `choix=1`, `demo_tableaux=1` (6 tableaux, pour le budget). Étape 5 : `interrogation=1` (ou `rappel=1` ; objets et repères), `repondus=4` (répond aux 4 premiers objets, le 2e raté), `carte=question|lecon|0` et `revele=1`, `resultats=1`, `a_revoir=1:3`, `CAPTURE=capture_exercices.gd … exercice=qcm|paires|mixte vue=editeur|question|fin|enquete` (types de listes), `ninja=1` (maison dorée). Étape 5b : `niveau=2:10` (niveau de la liste), `saisie=ou` ou `saisie=juste`, `valider=1` (dictée). Étape 6 : `atelier=vetements|coiffure|accessoires|maquillage|couleurs` (`maquillage` : l'onglet « Visage »), `essai=tete:coeur`, `essai=tenue:bonbon,accessoire:couronne`, `etoiles=40`, `tenue=exploratrice`, `accessoires=noeud,sac`. `./outils/budget.sh` mesure aussi les pièces en Apprendre et en Interrogation, l'atelier et le personnage seul.

## L'atelier

Dans **Ma maison** (maison 6), un grand miroir rose. Le toucher, ou s'en approcher (2 m ou moins) et toucher **Atelier** : le monde se fige, la fille est posée devant le miroir et une caméra la montre de face, sous une lumière douce. Elle reste **immobile, de face** (seule l'animation de repos bouge). Pour la voir de côté ou de dos, **glisser le doigt sur elle** (toute la partie gauche de l'écran, hors du panneau) : elle tourne avec le doigt (un glissé de la moitié de l'écran fait environ un demi-tour), garde un peu d'élan au lâcher puis s'arrête doucement ; un doigt posé l'arrête. Le petit bouton **De face**, en bas à gauche, n'apparaît que quand elle est tournée : il la ramène doucement de face. Glisser sur le panneau fait seulement défiler la liste. À droite, cinq onglets à gros boutons :

- **Vêtements** : 6 tenues complètes (Village, Exploratrice, Promenade, Aventure, Printemps, Bonbon), puis les hauts, les bas et les chaussures à mélanger ;
- **Coiffure** : 4 coiffures (deux chignons, cheveux longs, carré, cheveux courts) et 8 couleurs de cheveux ;
- **Accessoires** : nœud, serre-tête, barrettes étoiles, fleur, lunettes rondes, petit sac, oreilles de chat, couronne ; 8 à la fois au plus (les toucher les met ou les enlève) ;
- **Visage** : la **forme de la tête** (ronde, d'origine ; ovale, plus haute et plus étroite ; en cœur, menton fin ; petite), puis le maquillage : fard à paupières (4 couleurs), joues roses (sans, léger, rose, très rose), rouge à lèvres (4 couleurs), paillettes. La forme est gardée avec la tenue (clé `tete` de la tenue ; une sauvegarde d'avant garde la tête ronde) ;
- **Couleurs** : choisir la partie (haut, bas, chaussures, cheveux, peau, chaque accessoire porté), puis une des 12 couleurs pastel (ou des 4 teintes de peau).

La liste des vignettes défile en y glissant le doigt n'importe où, même en partant d'une vignette (avec un élan, comme sur l'iPad), ou avec la grosse barre rose à droite ; un toucher court essaie la vignette. Toucher une vignette **essaie** la pièce tout de suite. **Tout est gratuit** (décision du 2 déc. 2026) : les vignettes ne montrent que le nom, il n'y a ni prix ni « Acheter », et **Garder cette tenue** marche toujours : elle la porte alors partout, et la garde après une relance. **Fermer** sans garder remet la tenue gardée. Le nombre d'étoiles reste en haut : elles se gagnent toujours et serviront plus tard à débloquer des compagnons (rien ne les dépense pour l'instant).

- **Catalogue** : `donnees/garde_robe.cfg` (identifiants, noms, couleurs, tenue de départ ; plus de prix). `GardeRobe.possede()` est toujours vrai pour un élément du catalogue ; les anciens achats (`garde_robe.achats` de la sauvegarde) sont gardés tels quels, sans effet.
- **Formes de tête** : `PersonnageQuaternius.FORMES_TETE` (maillage de la tête et échelle de l'os `Head` par axe, que `ModificateurChibi.forme_tete` passe dans les axes de l'os ; cheveux et accessoires suivent). La tête en cœur est un second maillage préparé, `genere/tete_coeur.res` (`VisageKawaii.en_coeur()` : le bas du visage se resserre vers le menton, les pommettes s'élargissent un peu ; seul le devant bouge, l'arrière du crâne reste plein ; le visage dessiné suit la peau). Portrait : `tete=coeur`.
- **Visage kawaii** : la tête du corps de base, grossie (× 1,5) et arrondie (devant du visage lissé puis **bombé** : joues pleines, bas du visage arrondi, front qui recule doucement, `VisageKawaii.BOMBES`), porte un visage dessiné par un shader (`scripts/perso/peau_visage.gdshader`) à partir de textures faites par `python3 outils/visages.py` : grands yeux brillants, petite bouche souriante, sourcils fins, joues roses, et les couches du maquillage. `python3 outils/visages.py --apercu` écrit un aperçu dans `build/apercu_visage.png`.
- **Pièces et accessoires** : préparés une fois par `outils/preparer_personnage.gd` (voir [ASSETS.md](ASSETS.md)). Les accessoires sont construits par code (`scripts/perso/accessoires.gd`, `SurfaceTool`) et fusionnés en un seul maillage sur le squelette.
- **Portrait** (relire le visage ou une tenue de près, sans le village) :

```bash
xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
    --resolution 1180x820 -s res://outils/portrait.gd -- sortie=build/captures/portrait.png \
    cadrage=visage tenue=bonbon coiffure=longs accessoires=noeud,lunettes fard=rose paillettes=1
```

- **Budget** : le personnage complet fait 8 appels de dessin au plus (7 avec ombre) et 20 000 à 31 000 triangles selon la tenue, 8 accessoires compris (`PersonnageQuaternius.mesures()`, vérifié par `test_garde_robe.gd` et `./outils/budget.sh`).

## Jeu libre : Ma maison et le temps de jeu

Dans **Ma maison** (maison 6), on joue librement : se promener, essayer des tenues à l'atelier, et **décorer**.

- **Deux pièces** (demande de l'enfant) : la **grande pièce** (la porte de sortie, le lit rose, le miroir de l'atelier, la bonbonnière) et, à l'est, **la chambre** (murs lavande, parquet plus clair ; un lit bleu, un fauteuil, un lampadaire, une grande étagère, un tapis ovale, une plante ; trois fenêtres). Elles sont reliées par un **passage sans porte** de 1,5 m dans le mur commun : on passe en marchant, sans fondu ni chargement. La caméra suit la joueuse d'une pièce à l'autre sans qu'un mur la cache : le mur commun a une face dans chaque pièce et seule celle de la pièce où elle est se voit (aucune pendant qu'elle passe le seuil). Tout marche pareil dans la chambre : collisions, plafond (saut), actions, temps de jeu. L'atelier reste devant le miroir de la grande pièce. La chambre est la section `[chambre]` de `donnees/maisons/maison_6.cfg` (`centre`, `taille`, `ouverture` : le passage ; même format que `[rez]` pour le reste). L'extérieur de la maison dans le village ne change pas (l'intérieur est plus grand que l'extérieur, ce qui ne se voit pas de dedans).

- **Décorer** (gros bouton en haut à droite, sous « Sortir ») : le monde se fige, la pièce où elle est est vue de haut avec sa **grille** (cases de 0,75 m ; jamais sur la porte, l'entrée, le passage entre les pièces, les lits et les meubles fixes, ni devant le miroir, où se tient l'atelier). En haut à gauche, deux gros boutons **Pièce 1** et **Pièce 2** passent d'une pièce à l'autre sans marcher (la caméra glisse au-dessus du mur). Chaque objet posé garde sa pièce ; ce qu'on peut poser est commun aux deux pièces. À droite, les vignettes de tout ce qu'on peut poser, avec le nombre qui reste (ce qui est déjà tout posé est grisé, en bas) :
  - **toucher une vignette, puis une case** : l'objet y est posé (« taper pour poser ») ;
  - **objets empilés** : un petit objet (gourmandise, livres, petite plante, lampe de table, radio, coussin, petite enceinte) touché sur une table basse, une table d'appoint, une petite étagère, un pouf ou le lit se pose **sur le dessus** (une place par case ; la hauteur du dessus est calculée sur le modèle). Déplacer le meuble emporte ce qu'il porte ; le doigt sur un meuble chargé prend d'abord ce qui est dessus (quart de tour, glisser, ranger) ; ranger le meuble remet aussi ce qu'il porte dans les vignettes ;
  - **glisser** un objet posé : il suit le doigt de case libre en case libre, et reste où on le lâche (« glisser pour déplacer ») ; sur une case prise, il revient ;
  - **garder le doigt** 0,6 s sur un objet posé : sa case se remplit d'orange, puis il retourne dans les vignettes (« appui long pour ranger ») ;
  - **toucher** un objet posé : un quart de tour.
  La liste des vignettes défile en y glissant le doigt n'importe où, même en partant d'une vignette (avec un élan ; un toucher court choisit), ou avec la grosse barre rose. **J'ai fini** relance le monde. Les objets posés n'ont pas de collision (on ne peut jamais se coincer).
- **Ce qu'on pose** (tout est gratuit depuis le 2 déc. 2026) : les 6 meubles offerts (chaise, table basse, petite plante, tapis carré, livres, chaise longue : `offerts` de la section `[meubler]` de `donnees/maisons/maison_6.cfg`), les 14 **meubles gagnables** et les 24 **gourmandises**, chacun en **3 exemplaires** (`Reglages.EXEMPLAIRES_GRATUITS`) sans rien gagner ; un meuble gagné en montant de niveau (Interrogation) ou une gourmandise trouvée (Apprendre, coffre rare) en ajoute un, comme une récompense visible. Chaque objet est réduit pour tenir dans sa case. Les vignettes sont dessinées une fois par `outils/vignettes_maison.gd` (`assets/genere/vignettes_maison/`, voir l'en-tête du script pour les refaire).
- **Se servir des objets** (retour iPad : « ajouter animations pour manger, ou utiliser un objet ») : à 2 m ou moins d'un objet posé (ou du lit, du lampadaire, de la plante), le gros bouton propose de s'en servir ; toucher l'objet à l'écran fait pareil (`scripts/jeu/actions_maison.gd`, `ActionsMaison`) :
  - une **gourmandise** : **Manger**. Elle la prend (la gourmandise quitte sa place), la porte à la bouche et en croque trois bouchées, avec un petit « croc » doux ; la gourmandise rapetisse dans sa main, puis revient à sa place un peu après : rien n'est perdu. Le pack UAL1 n'a pas d'animation pour manger : « Manger » est composée à partir de Idle par `AnimationManger` (le bras droit amené devant la bouche de la grosse tête par une cinématique inverse à deux os, effet chibi compris), dans `animations.res` ;
  - une **chaise**, un **fauteuil**, la **chaise longue**, le **pouf** : **S'asseoir** (Sitting_Idle, posée sur le siège, les pieds qui pendent) ;
  - le **lit** : **S'allonger** (couchée sur le dos, la tête sur l'oreiller) ;
  - une **lampe** (de table, lampadaire posé ou celui de la pièce) : **Allumer** / **Éteindre** (geste Interact, une lumière chaude s'allume avec un petit son ; 3 lampes allumées au plus, 2 dans Ma maison qui a deux plafonniers : 4 lumières au plus, PLAN §7 ; rien n'est sauvegardé) ;
  - les autres objets (sauf les tapis) : **Toucher** (geste Interact, petit son ; une petite mélodie pour la radio, l'enceinte et la télévision).
  Une gourmandise ou un objet posé sur un meuble passe avant le meuble pour le bouton. Assise ou allongée, le bouton devient **Se lever** ; pousser le joystick ou toucher « Sauter » la fait aussi se lever. Elle se relève sur une place libre de la pièce (devant le siège, sinon sur un côté, derrière, là où elle était avant, ou plus loin autour), vérifiée contre les murs et les meubles : une chaise posée face au mur ne la fait plus traverser le mur (retour iPad). Décorer, l'atelier, le panneau du temps ou sortir arrêtent l'action (elle se retrouve debout). Captures : `utiliser=manger|s_asseoir|s_allonger|allumer|toucher|bonbon` (avec `meublee=` ou `empiler=` ; `bonbon` aussi avec `entrer=2` ; `s_asseoir` et `s_allonger` aussi dans le village, et `siege=banc:0` ou `siege=transat:3` pour en choisir un), `apres=1.0` (secondes après le début ; `-1` : seulement s'approcher, le bouton est visible), `face=20` (caméra devant elle).
- **Bancs et transats du village** (demande de l'enfant) : près d'un des 3 bancs de la place (1,3 m ou moins), le gros bouton propose **S'asseoir** ; près d'un des 3 **transats** (deux au bord de la mare, un dans le jardin de Ma maison, faits de quelques boîtes : pieds, cadre, matelas à rayures, coussin ; `[transats]` de `donnees/village.cfg`), **S'allonger**. Toucher le banc ou le transat à l'écran (3 m ou moins) fait pareil. Même logique que dans Ma maison (`ActionsMaison.creer_village()`, `Village.sieges`) : **Se lever**, le joystick ou « Sauter » la relèvent sur une place libre à côté. Dehors, cela ne consomme aucun temps.
- **Bonbonnières** (demande de l'enfant) : un bocal de verre rempli de bonbons de couleur, fait par code (`scripts/jeu/bonbonniere.gd`), sur la table de la maison 2, le meuble de la télé de la maison 3, le bureau de la maison 4 (clé `bonbonniere` de `maison_N.cfg`) et le comptoir du Magasin de meubles. Dans Ma maison, c'est un petit objet de Décorer (`deco:bonbonniere`, posé au départ sur la petite table du mur est) : on la déplace, on la met dans la valise (ou le sac à dos) et on la sort ailleurs, même dans le village, où l'on prend encore un bonbon. **Prendre un bonbon** : elle en prend un (petit « tinc » du couvercle), le mange avec l'animation Manger, et c'est tout : rien n'est écrit, rien ne change dans la révision.
- **Sauvegarde** : chaque pose, déplacement, quart de tour ou rangement est écrit tout de suite (clé `maison`, avec `dessus` pour un objet posé sur un meuble) et relu à chaque entrée ; une entrée devenue impossible (objet qu'elle n'a plus, case prise) est oubliée.

**Le temps de jeu du jour** (règle du 2 déc. 2026 ; les nombres sont dans `donnees/reglages.gd`, section `TEMPS_JEU`) :

- **15 minutes offertes** chaque jour ; **+5 minutes par séance terminée** : une pièce finie en Apprendre ou en Interrogation (« M'interroger sur ceux-là » compris, quel que soit le type de la liste) ; **45 minutes par jour au plus**, minutes offertes comprises. Plus rien ne s'achète avec les étoiles. L'écran de fin de la séance l'écrit discrètement (« +5 min de jeu », en vert doux) avec un petit son (« minutes ») ; au plafond, rien n'est écrit. Un nouveau jour (jour local de l'iPad) remet tout à zéro.
- Le temps ne compte que **dans Ma maison**, monde libre ou en décorant. Il ne compte **jamais** : sur la place et dans les rues (on y passe pour aller réviser), dans les maisons de révision (Apprendre, Interrogation), à l'atelier, pendant une pause (carte, panneau, espace parents), app en arrière-plan, ni après **60 s sans toucher l'écran**. Il est écrit dans la sauvegarde toutes les 5 s et en quittant le jeu libre (clé `temps_jeu` : jour, secondes jouées, minutes gagnées `gagne`).
- Le temps restant est écrit discrètement en haut à gauche, en minutes (« Encore 4 min », puis « Encore un petit peu ») : jamais de secondes qui défilent. Le toucher ouvre un petit panneau (temps restant, et comment en gagner : « Chaque séance terminée dans une autre maison te donne 5 minutes de plus »).
- **Quand il est fini** : la décoration se ferme, le monde se fige, un son doux et un message gentil (« C'est l'heure de te reposer », les autres maisons restent ouvertes pour réviser), et la façon d'en gagner (« Termine une séance dans une autre maison : elle te donne 5 minutes de plus. », ou « Tu as assez joué pour aujourd'hui. À demain ! » au plafond), puis **Aller réviser** (retour sur la place) ou **Retour sur la place**. Devant Ma maison, sans temps : « Ma maison se repose », avec **Aller réviser**, **Aller à l'atelier** (l'atelier ne consomme pas de temps ; en le fermant, on ressort) et **D'accord**. La révision reste toujours ouverte.
- Autoload `TempsJeu` (`scripts/autoload/temps_jeu.gd`) : `restant()`, `minutes_du_jour()`, `minutes_a_gagner()`, `gagner_seance()` (appelé par les écrans de fin ; rend les minutes données), signal `temps_fini` ; la scène principale lui dit quand le temps doit tourner (`condition`, `principal._jeu_libre()`).
- **Captures** : `cadeaux=1` (tous les meubles gagnables et 10 gourmandises), `meublee=26` (entre dans Ma maison et y pose 26 objets), `decorer=1`, `choisir=offert:tableCoffee`, `glisser=1` (un objet en train d'être glissé), `temps=30` (secondes restantes aujourd'hui), `maison6=1` (entrer dans Ma maison : avec `temps=0`, le message de fin), `porte6=1` (devant la porte). Deuxième pièce : `meublee2=12` (12 objets dans la chambre), `piece=2` (la joueuse dans la chambre ; avec `decorer=1`, Décorer s'ouvre sur la chambre), `passage=1` (elle passe le seuil vers la chambre ; `passage=2` : vers la grande pièce). `./outils/budget.sh` mesure Ma maison meublée de tout (vue d'entrée, de haut, en décorant) et la chambre meublée (vue de la chambre, du seuil, en la décorant).

## Sons

Tous les sons sont **synthétisés** (aucun pack téléchargé) : clochette et marimba sur la gamme pentatonique majeure, comme les sons de l'app web, attaque lente, rien au-dessus de 3 kHz, crête à −18 dBFS au plus. Pour les refaire, puis voir leurs mesures (durée, crête, attaque, clics, centroïde spectral) :

```bash
python3 outils/sons.py            # écrit assets/sons/*.wav et affiche les mesures
python3 outils/sons.py --mesurer  # mesure seulement
```

Ils sont importés **sans compression** (PCM 16 bits, `compress/mode=0` des `.wav.import`), **tous chargés au démarrage** et les lecteurs « réchauffés » par un son inaudible (−80 dB) ; la voix ne démarre jamais dans la même image qu'un son (elle attend 0,18 s après le départ d'un son), et son moteur est réchauffé au lancement par un énoncé muet (retour iPad : le premier « kling » d'une carte bégayait, voir PLAN.md, Journal, « Retours iPad après l'étape 8 »).

L'autoload `Sons` les joue : `Sons.jouer("juste")`, `Sons.jouer_bouton()` (le « tok » d'un bouton de l'enfant, que `StyleJeu.bouton()` branche tout seul ; il se tait si le bouton lance déjà un son), `Sons.jouer_pas("herbe")`. Dans l'espace parents, la section **Réglages** règle le volume des sons (curseur, 80 % par défaut ; un petit son d'essai au lâcher) et les **bruits de pas** (oui / non, **non** par défaut), ainsi que la voix (voir [Réglages](#réglages)). Ils sont gardés dans la sauvegarde (`reglages.volume_sons`, `reglages.bruits_pas`).

## Ajouter une liste (dans le jeu, sur l'iPad)

Les listes se saisissent dans le jeu, comme dans l'app web, avec la même syntaxe : on peut copier-coller le texte d'une liste de l'app web. Le jeu ne va jamais sur internet. Au premier lancement, trois listes d'exemple sont installées (maison 1 « Les volcans », maison 2 « Mots invariables », maison 3 « Anglais animaux ») ; on peut les modifier ou les supprimer, elles ne reviennent pas.

1. Ouvrir l'[espace parents](#espace-parents) (rouage en bas à droite, 2 secondes, puis le calcul).
2. Choisir la maison (1 à 5 ; la 6, « Ma maison », n'a pas de liste).
3. Toucher **Créer la liste** (ou **Modifier la liste**) à côté de la maison voulue (1 à 5).
4. L'éditeur prend tout l'écran : à gauche le type, le nom et la grande zone de texte ; à droite l'aperçu et les erreurs. On fait défiler le texte en y glissant le doigt (ou avec la grosse barre à droite) ; un simple toucher place le curseur et ouvre le clavier ; garder le doigt posé une demi-seconde puis glisser sélectionne. Quand le clavier est ouvert, le type et le nom se cachent pour laisser la place au texte. Choisir le type, donner un nom, écrire ou coller le texte :
   - **Mots** : un mot par ligne, ou des mots séparés par des virgules (`beaucoup, toujours, parfois`).
   - **Langue** : choisir la langue montrée et la langue à écrire (le bouton aux deux flèches les échange, et inverse les lignes), puis une ligne par mot : `cat = le chat`. La case **Dire aussi le mot en <langue montrée>** (cochée par défaut) : décochée, la voix ne dit plus le mot montré (par exemple, en français > anglais, elle ne dit que l'anglais), en Apprendre et en Interrogation ; le texte reste affiché. Le réglage est gardé avec la liste (`dire_langue_de` dans `liste.json` ; une liste d'avant le garde coché).
   - **Questions (je savais / à revoir)**, **QCM**, **Relier les réponses**, **QCM + relier** : le même texte (celui des listes « révision » de l'app web), seule la façon d'interroger change (voir [QCM et relier](#qcm-et-relier)) ; un type qui ne va pas avec le texte est grisé, avec la raison en haut à droite (« QCM : il faut au moins 4 réponses différentes »). Une liste « révision » d'avant devient **Questions**. Le texte : des blocs séparés par une ligne vide. `# Titre` puis quelques phrases donne une leçon ; un bloc où chaque ligne est `question = réponse` (ou `question | réponse` si la question contient un « = ») donne une question par ligne ; tout autre bloc est une leçon sans titre. L'aperçu à droite montre chaque bloc. « Copier la consigne pour IA » copie la même consigne que l'app web.
5. Les erreurs s'affichent en haut de la colonne de droite (mêmes messages que l'app web) ; **Enregistrer**, en haut à droite, reste grisé tant qu'il y en a. Après l'enregistrement, la maison affiche le nom de la liste.

Corriger une liste ne fait rien perdre : une question reconnue (même question, ou même réponse ; leçon de même titre, même texte ou même image) garde sa cachette et sa progression.

**Images des leçons.** Toucher **Image** sous la leçon dans l'aperçu (ou **Ajouter un bloc image**) :

- **avec le plugin iOS « SelecteurPhotos »** (voir « Installer sur l'iPad ») : la photothèque de l'iPad s'ouvre (sans demande d'autorisation : l'app ne voit que la photo choisie). La photo, même en HEIC, est convertie en JPEG par iOS ;
- **sans le plugin** (ordinateur, ou plugin pas encore compilé) : déposer la photo dans l'app **Fichiers** de l'iPad, **Sur l'iPad › Palais mental › images_a_importer** (JPEG ou PNG), puis dans l'éditeur toucher **Actualiser** et la vignette.

L'image est réduite (1600 px au plus, JPEG 0,85, comme l'app web) et rangée avec la liste ; le marqueur `[📷 1]` apparaît dans le texte.

Les listes sont dans `user://listes/` (sur l'iPad : Fichiers › Sur l'iPad › Palais mental › listes) et restent après une réinstallation par-dessus. Les listes d'exemple sont dans `donnees/listes_exemple/` ; l'image d'exemple est dessinée par `python3 outils/image_exemple.py`.

## Modifier le village

Le village est décrit dans `donnees/village.cfg` : place, chemins, les 6 maisons (nom, position, couleurs pastel, toit « pignon » ou « pointu »), arbres, buissons, rochers, fleurs, lanternes, bancs et clôtures. Le fichier est commenté ; on le modifie à la main, puis on relance `./outils/tests.sh` (les portes doivent rester atteignables depuis la place) et une capture.

Une maison sans liste montre son nom, ses volets fermés et un panneau « Bientôt » ; une maison avec une liste montre le nom de la liste et son pictogramme (livre pour une liste de questions, crayon pour des mots, globe pour une langue : `Icones.texture()` sur un `Sprite3D`, sans emoji) — `MaisonExterieure.afficher_liste()`, appelé par le village à chaque signal `Listes.listes_pretes`. La maison 6, « Ma maison », n'est jamais « bientôt ».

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
| `scripts/ui/` | espace parents (`espace_parents.gd`), éditeur de liste (`editeur_liste.gd`, zone de texte au doigt `zone_texte.gd`), icônes sans emoji (`icones.gd`), repli des emoji dans la police (`polices.gd`) ; étape 4 : carte plein écran (`carte_decouverte.gd`), lettres animées (`animation_mot.gd`), choix devant la porte (`choix_porte.gd`), style des écrans de l'enfant (`style_jeu.gd`) ; étape 5 : carte de rappel et écran de fin (`carte_rappel.gd`), cases de lettres (`cases_lettres.gd`), écran des QCM et du relier (`ecran_exercice.gd`), visionneuse d'image au doigt (`visionneuse_image.gd`) ; étape 6 : l'atelier (`atelier.gd`), vignettes dessinées par code (`vignettes.gd`) ; étape 7 : décorer Ma maison (`meubler.gd`), panneau du temps de jeu (`panneau_temps.gd`) ; défilement au doigt des listes de l'enfant (`defilement_tactile.gd` : Décorer, atelier, cartes, QCM) |
| `scripts/jeu/` | mode Apprendre (`decouvrir.gd` : objets, scintillement, coches, tableaux), objets du Food Kit (`objets_a_trouver.gd` : taille, couleurs dans les sommets, un seul maillage par pièce, communs aux deux modes), shader du scintillement ; étape 5 : Interrogation (`rappel.gd` : mêmes objets, repères `repere_point.gdshader` et `repere_cercle.gdshader`), règles de l'app web (`regles_rappel.gd`), parties QCM et Paires (`partie_cartes.gd`), coffre (`coffre.gd`), meubles et objets rares (`recompenses.gd`) ; étape 7 : Ma maison meublée, sa grille et son inventaire (`ma_maison.gd`) ; retour iPad : se servir des objets de Ma maison (`actions_maison.gd` : manger, s'asseoir, s'allonger, lampes, toucher) |
| `scripts/autoload/sauvegarde.gd`, `voix.gd`, `temps_jeu.gd` | autoloads `Sauvegarde` (schéma 7 : étoiles, sac, meubles, éléments vus, progression des listes, tenue gardée, Ma maison meublée, temps de jeu, réglages ; copies tournantes), `Voix` (synthèse vocale : voix choisie par langue, débit, « Essayer la voix ») et `TempsJeu` (temps de jeu libre du jour) |
| `scripts/monde/` | économie d'images (`economie_images.gd` : 30 images/s monde figé et sans doigt), village (`village.gd`, `maison_exterieure.gd`, shader pastel), intérieurs (`interieur.gd` ; Ma maison a deux pièces reliées par un passage), fusion des maillages (`assembleur.gd`), grille de navigation des tests, bruits de pas, joueuse, caméra, joystick, compteur, actions du clavier |
| `scripts/perso/` | la fille chibi Quaternius assemblée par code (`personnage_quaternius.gd`), effet chibi (`modificateur_chibi.gd`), tête chibi (`tete_chibi.gd`), découpe du corps (`masque_corps.gd`) ; `modele_personnage.gd` garde la joueuse en formes simples comme repli ; étape 6 : visage kawaii (`visage_kawaii.gd`, `peau_visage.gdshader`), accessoires (`accessoires.gd`), garde-robe (`garde_robe.gd` : catalogue, tout gratuit, tenue portée) ; retour iPad : formes de tête (`FORMES_TETE`), animation Manger composée (`animation_manger.gd`) |
| `tests/` | `lancer_tests.gd` et les fichiers `test_*.gd` ; `reference_js/` : copie du JS de l'app web, exécutée par node pour vérifier que les parseurs donnent exactement le même résultat |
| `outils/` | scripts shell, capture, portrait du personnage (`portrait.gd`), textures du visage (`visages.py`), pièces et accessoires préparés (`preparer_personnage.gd`), icône (`icone.py`), compilation du plugin iOS (`compiler_plugin_ios.sh`) |
| `plugins_ios/selecteur_photos/` | code du plugin iOS « SelecteurPhotos » (photothèque, PHPickerViewController) : partie Godot en C++, partie iOS en Objective-C++, modèle `.gdip`. Compilé sur le Mac dans `ios/plugins/selecteur_photos/` (pas dans le dépôt) |
| `assets/icone/` | icône 1024 px générée par `outils/icone.py` |
| `assets/kenney/` | maisons, nature, meubles, objets et icônes Kenney (CC0), seulement les fichiers utilisés |
| `assets/sons/` | les sons doux, synthétisés par `outils/sons.py` (aucun pack) ; autoload `Sons` (`scripts/autoload/sons.gd`) |
| `assets/quaternius/` | corps, tenues Peasant et Ranger, coiffures et animations Quaternius (CC0) ; `genere/` : ressources dérivées (tête, pièces, textures claires, visage). Détail dans [ASSETS.md](ASSETS.md) |
