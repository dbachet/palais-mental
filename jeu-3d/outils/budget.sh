#!/usr/bin/env bash
# Mesure le budget de rendu (PLAN §7) sur des captures, depuis plusieurs points de vue :
#   dehors : 250 appels de dessin et 300 000 primitives au plus ;
#   dedans : 150 appels de dessin au plus ;
#   le personnage seul (étape 6) : 25 appels de dessin au plus, ombre comprise, et 45 000
#   triangles par passe (il est dessiné deux fois : l'image et l'ombre du soleil, une seule
#   cascade, donc 90 000 primitives au plus), avec la tenue la plus lourde et 8 accessoires
#   (différence entre la même vue avec et sans la joueuse) ;
#   les trois compagnons qui la suivent (lot 4) : 24 appels de dessin et 20 000 primitives au plus
#   (sans ombre portée : une seule passe ; différence entre la même vue avec et sans eux), et les
#   vues de la place et de Ma maison meublée avec elle et ses trois compagnons, dans les mêmes
#   limites que sans eux (250 / 150 appels) ;
#   la mare (lot 5) : elle y nage avec ses trois compagnons, dans les limites du dehors ;
#   les animaux du village (lot 6) : le village avec ses 13 animaux et trois compagnons, de près
#   d'un animal, à la mare avec les canards et leurs miettes, dans les limites du dehors ; et tous
#   les animaux seuls (même vue de haut avec et sans eux) : 60 appels de dessin et 60 000 primitives
#   au plus ;
#   la nuit (lot 7) : le village la nuit (étoiles, lune, lanternes, fenêtres, lucioles, monstres,
#   animaux endormis, compagnons qui brillent) depuis la place, de haut, vers le ciel et près d'un
#   monstre qui danse, dans les limites du dehors ; le crépuscule (transition) ; et les huit monstres
#   seuls (même vue de haut la nuit avec et sans eux) : 30 appels de dessin et 40 000 primitives au plus ;
#   l'aire de jeux et les enfants (lot 9) : l'aire avec ses quatre enfants et trois compagnons (de
#   l'entrée, de haut, elle sur la balançoire, en haut du toboggan, en jouant à chat), dans les limites
#   du dehors ; et les enfants seuls (même vue avec et sans eux) : 30 appels de dessin et 100 000
#   primitives au plus (sans ombre portée : une seule passe) ;
#   la piscine (lot 10) : le portail du village (jour et nuit), la piscine avec ses quatre enfants et trois
#   compagnons (de l'entrée, de haut, vers le sud, pendant un plongeon, en jouant au ballon), dans les
#   limites du dehors ; et ses enfants seuls (ballon compris), dans les mêmes limites que ceux de l'aire ;
#   la montagne (lot 11) : son portail du village, le bas du sentier, le camp de jour et la nuit (feu,
#   étoiles, lucioles), une guimauve et le belvédère, avec trois compagnons, dans les limites du dehors ;
#   la montagne agrandie : la forêt, le sommet et son sentier, un rocher, le chemin de pierres, la
#   longue-vue et la tente la nuit, dans les mêmes limites ;
#   le sac à dos et la valise (lot « Sac à dos, valise, cuisine et salle de bain ») : Ma maison avec sa
#   cuisine et sa salle de bain (dans le bain, sous la douche), elle avec ses deux bagages et trois
#   compagnons, des objets sortis dans le village, à la montagne et à la piscine, et l'annexe du magasin Meubles ;
#   l'école (lot 12) : devant elle (jour et nuit), la classe, et l'enquête (la question au panier, le guide
#   devant un indice qui brille, Noisette endormie, la fin dans la classe), dans les limites du dehors et
#   du dedans.
# Chaque mesure est une capture (outils/capture.sh, rendu Compatibility sous xvfb) avec le
# compteur affiché ; les images vont dans build/captures/budget/. Le tableau est écrit dans
# build/journaux/budget.txt. Échoue si un point de vue dépasse le budget.
#
# Utilisation : ./outils/budget.sh
set -euo pipefail
cd "$(dirname "$0")/.."
DOSSIER="build/captures/budget"
TABLEAU="build/journaux/budget.txt"
mkdir -p "$DOSSIER" "$(dirname "$TABLEAU")"
: >"$TABLEAU"
echecs=0

mesurer() { # nom limite_appels limite_primitives options...
	local nom="$1" appels_max="$2" prims_max="$3"
	shift 3
	local ligne
	ligne=$(./outils/capture.sh sortie="$DOSSIER/$nom.png" perfs=1 "$@" 2>&1 | grep "^Mesure" || true)
	local appels prims
	appels=$(echo "$ligne" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/')
	prims=$(echo "$ligne" | sed -E 's/.* ([0-9]+) primitives.*/\1/')
	if [ -z "$ligne" ]; then
		echo "ÉCHEC : pas de mesure pour $nom" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local etat="ok"
	if [ "$appels" -gt "$appels_max" ] || [ "$prims" -gt "$prims_max" ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" "$appels_max" "$prims" "$prims_max" "$etat" | tee -a "$TABLEAU"
}

# Dehors : depuis la place (quatre directions), de haut, depuis les coins et devant une maison.
mesurer place_nord 250 300000
mesurer place_est 250 300000 lacet=-90
mesurer place_sud 250 300000 lacet=180
mesurer place_ouest 250 300000 lacet=90
mesurer place_de_haut 250 300000 distance=16 tangage=-40
mesurer coin_nord_ouest 250 300000 pos=-26,-26 rot=45
mesurer coin_sud_est 250 300000 pos=26,26 rot=225
mesurer coin_nord_est 250 300000 pos=27.5,-27.5 rot=-45
mesurer coin_sud_ouest 250 300000 pos=-27,27 rot=135
mesurer devant_maison_3 250 300000 pos=0,-11.8 rot=180
# Dedans : chaque maison, vue d'entrée.
for n in 1 2 3 4 5 6; do
	mesurer "dedans_maison_$n" 150 300000 entrer=$n
done
# Dedans en mode « Apprendre » (étape 4, d'abord « Découvrir ») : 12 objets, le scintillement, 11 coches et 6 tableaux
# (toutes les places reçoivent une image), vue d'entrée et vue de haut.
for n in 1 2 3; do
	mesurer "decouvrir_maison_$n" 150 300000 decouvrir=$n demo_tableaux=1 vus=11
done
mesurer decouvrir_maison_1_de_haut 150 300000 decouvrir=1 demo_tableaux=1 vus=11 distance=4.6 tangage=-32
# En « Interrogation » : les mêmes 12 objets, leurs repères (points, cercles) et des coches.
mesurer interrogation_maison_1 150 300000 interrogation=1 repondus=4 a_revoir=1:3

# L'atelier (étape 6) : Ma maison, la caméra de l'atelier.
mesurer atelier 150 300000 atelier=vetements

# Le jeu libre (étape 7) : Ma maison meublée de tout ce qu'on peut gagner (6 meubles offerts,
# 14 meubles de niveau, 10 gourmandises), vue d'entrée, de haut, et en décorant (grille, vignettes).
mesurer ma_maison_meublee 150 300000 cadeaux=1 meublee=30
mesurer ma_maison_meublee_de_haut 150 300000 cadeaux=1 meublee=30 distance=4.5 tangage=-35
mesurer ma_maison_decorer 150 300000 cadeaux=1 meublee=30 decorer=1
# La deuxième pièce (la chambre) : meublée de 16 objets (et la grande pièce de 30, visible par le
# passage), vue d'entrée de la chambre, vue du seuil vers la chambre, et en la décorant.
mesurer chambre_meublee 150 300000 cadeaux=1 meublee=30 meublee2=16 piece=2
mesurer chambre_depuis_le_seuil 150 300000 cadeaux=1 meublee=30 meublee2=16 passage=1
mesurer chambre_decorer 150 300000 cadeaux=1 meublee=30 meublee2=16 piece=2 decorer=1

# Le personnage seul : même vue, avec et sans la joueuse ; la tenue la plus lourde, 8 accessoires.
mesurer_personnage() { # nom options...
	local nom="$1"
	shift
	local avec sans
	avec=$(./outils/capture.sh sortie="$DOSSIER/personnage_avec.png" "$@" 2>&1 | grep "^Mesure" || true)
	sans=$(./outils/capture.sh sortie="$DOSSIER/personnage_sans.png" joueuse=0 "$@" 2>&1 | grep "^Mesure" || true)
	if [ -z "$avec" ] || [ -z "$sans" ]; then
		echo "ÉCHEC : pas de mesure pour le personnage" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local appels prims
	appels=$(( $(echo "$avec" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') - $(echo "$sans" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') ))
	prims=$(( $(echo "$avec" | sed -E 's/.* ([0-9]+) primitives.*/\1/') - $(echo "$sans" | sed -E 's/.* ([0-9]+) primitives.*/\1/') ))
	local etat="ok"
	if [ "$appels" -gt 25 ] || [ "$prims" -gt 90000 ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" 25 "$prims" "90000 = 2 × 45 000" "$etat" | tee -a "$TABLEAU"
}
mesurer_personnage personnage_seul tenue=exploratrice accessoires=noeud,serre_tete,lunettes,couronne,sac,barrettes,fleur,oreilles_chat interface=0 distance=3
# Lot 3 : les vêtements cousus par code (robe à nœud, ballerines, peau des bras et des jambes) et la
# salopette (T-shirt, baskets), avec 8 accessoires.
mesurer_personnage personnage_robe tenue=fete accessoires=noeud,serre_tete,lunettes,couronne,sac,barrettes,fleur,oreilles_chat interface=0 distance=3
mesurer_personnage personnage_salopette tenue=salopette accessoires=noeud,serre_tete,lunettes,couronne,sac,barrettes,fleur,oreilles_chat interface=0 distance=3

# Lot 4 : les trois compagnons qui la suivent. Sur la place et dans Ma maison meublée (totaux), et
# seuls (même vue avec et sans eux ; les plus lourds : mouton, chat-licorne, lapin).
mesurer place_nord_compagnons 250 300000 compagnons=fee,lapin,dragon
mesurer ma_maison_compagnons 150 300000 cadeaux=1 meublee=30 compagnons=mouton,licorne,lapin
mesurer_compagnons() { # nom options...
	local nom="$1"
	shift
	local avec sans
	avec=$(./outils/capture.sh sortie="$DOSSIER/compagnons_avec.png" compagnons=mouton,licorne,lapin "$@" 2>&1 | grep "^Mesure" || true)
	sans=$(./outils/capture.sh sortie="$DOSSIER/compagnons_sans.png" "$@" 2>&1 | grep "^Mesure" || true)
	if [ -z "$avec" ] || [ -z "$sans" ]; then
		echo "ÉCHEC : pas de mesure pour les compagnons" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local appels prims
	appels=$(( $(echo "$avec" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') - $(echo "$sans" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') ))
	prims=$(( $(echo "$avec" | sed -E 's/.* ([0-9]+) primitives.*/\1/') - $(echo "$sans" | sed -E 's/.* ([0-9]+) primitives.*/\1/') ))
	local etat="ok"
	if [ "$appels" -gt 24 ] || [ "$prims" -gt 20000 ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" 24 "$prims" 20000 "$etat" | tee -a "$TABLEAU"
}
mesurer_compagnons trois_compagnons interface=0 distance=3

# Lot 5 : la mare où l'on nage (creux, eau, ronds, gouttes) : elle nage au milieu avec trois
# compagnons, vue de la rive, de haut, et juste après un « plouf » (les gouttes).
mesurer mare_nage 250 300000 pos=21,-20.6 rot=200 lacet=20 compagnons=fee,lapin,dragon images=120
mesurer mare_de_haut 250 300000 pos=21,-20.6 rot=200 lacet=20 distance=12 tangage=-45 compagnons=mouton,licorne,lapin images=120
mesurer mare_plouf 250 300000 pos=21,-20.6 rot=200 lacet=20 compagnons=fee,lapin,dragon images=120 saut=0.12

# Lot 6 : les animaux du village (faits par code). Le village vu de haut (tous les animaux, presque tous
# en copie lointaine), sur la place avec trois compagnons, tout près du chien et d'un chat, à la mare
# avec les canards (miettes), et les animaux seuls (même vue avec et sans eux).
mesurer village_animaux_de_haut 250 300000 pos=0,8 distance=24 tangage=-50 compagnons=fee,lapin,dragon images=120
mesurer place_animaux_compagnons 250 300000 compagnons=mouton,licorne,lapin images=200 lacet=30
mesurer pres_du_chien 250 300000 animal=chien compagnons=mouton,licorne,lapin images=60
mesurer pres_du_chat 250 300000 animal=chat:1 compagnons=fee,lapin,dragon caresser=0.4 images=60
mesurer canards_miettes 250 300000 animal=canard compagnons=fee,lapin,dragon images=200 caresser=0.6
mesurer_animaux() { # nom options...
	local nom="$1"
	shift
	local avec sans
	avec=$(./outils/capture.sh sortie="$DOSSIER/animaux_avec.png" "$@" 2>&1 | grep "^Mesure" || true)
	sans=$(./outils/capture.sh sortie="$DOSSIER/animaux_sans.png" animaux=0 "$@" 2>&1 | grep "^Mesure" || true)
	if [ -z "$avec" ] || [ -z "$sans" ]; then
		echo "ÉCHEC : pas de mesure pour les animaux" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local appels prims
	appels=$(( $(echo "$avec" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') - $(echo "$sans" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') ))
	prims=$(( $(echo "$avec" | sed -E 's/.* ([0-9]+) primitives.*/\1/') - $(echo "$sans" | sed -E 's/.* ([0-9]+) primitives.*/\1/') ))
	local etat="ok"
	if [ "$appels" -gt 60 ] || [ "$prims" -gt 60000 ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" 60 "$prims" 60000 "$etat" | tee -a "$TABLEAU"
}
mesurer_animaux animaux_seuls pos=0,8 distance=24 tangage=-50 interface=0 images=120
mesurer_animaux animaux_seuls_place interface=0 images=200 lacet=30

# Lot 7 : la nuit. Sur la place (quatre directions de la caméra, trois compagnons qui brillent), de haut,
# vers le ciel (étoiles et lune), près d'un monstre à qui elle dit bonjour (danse, étincelles), pendant
# le crépuscule, et les monstres seuls (même vue de haut la nuit avec et sans eux).
mesurer nuit_place_nord 250 300000 nuit=1 compagnons=fee,lapin,dragon images=120
mesurer nuit_place_sud 250 300000 nuit=1 compagnons=mouton,licorne,lapin images=120 lacet=180
mesurer nuit_place_est 250 300000 nuit=1 compagnons=fee,lapin,dragon images=120 lacet=-90
mesurer nuit_place_ouest 250 300000 nuit=1 compagnons=fee,lapin,dragon images=120 lacet=90
mesurer nuit_ciel 250 300000 nuit=1 images=120 tangage=25 distance=4
mesurer nuit_de_haut 250 300000 nuit=1 pos=0,8 distance=24 tangage=-50 compagnons=fee,lapin,dragon images=120
mesurer nuit_bonjour 250 300000 nuit=1 monstre=pompon compagnons=mouton,licorne,lapin bonjour=0.6
mesurer nuit_mare 250 300000 nuit=1 pos=21,-20.6 rot=200 lacet=20 compagnons=fee,lapin,dragon images=120
mesurer crepuscule 250 300000 basculer=2.0 compagnons=fee,lapin,dragon images=60
mesurer_monstres() { # nom options...
	local nom="$1"
	shift
	local avec sans
	avec=$(./outils/capture.sh sortie="$DOSSIER/monstres_avec.png" nuit=1 "$@" 2>&1 | grep "^Mesure" || true)
	sans=$(./outils/capture.sh sortie="$DOSSIER/monstres_sans.png" nuit=1 monstres=0 "$@" 2>&1 | grep "^Mesure" || true)
	if [ -z "$avec" ] || [ -z "$sans" ]; then
		echo "ÉCHEC : pas de mesure pour les monstres" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local appels prims
	appels=$(( $(echo "$avec" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') - $(echo "$sans" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') ))
	prims=$(( $(echo "$avec" | sed -E 's/.* ([0-9]+) primitives.*/\1/') - $(echo "$sans" | sed -E 's/.* ([0-9]+) primitives.*/\1/') ))
	local etat="ok"
	if [ "$appels" -gt 30 ] || [ "$prims" -gt 40000 ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" 30 "$prims" 40000 "$etat" | tee -a "$TABLEAU"
}
mesurer_monstres monstres_seuls pos=0,8 distance=24 tangage=-50 interface=0 images=120

# Lot 8 : les magasins. Dehors (de jour, de nuit avec les vitrines éclairées), dedans (vue d'entrée,
# avec trois compagnons), devant le miroir magique pendant un essai (deuxième image : la caméra du
# miroir), devant l'étal du Magasin de meubles et les gradins des gourmandises.
mesurer devant_boutique_habits 250 300000 pos=-17.5,0 rot=-90 compagnons=fee,lapin,dragon images=60
mesurer devant_magasin_meubles 250 300000 pos=17.5,0 rot=90 compagnons=mouton,licorne,lapin images=60
mesurer nuit_devant_magasins 250 300000 nuit=1 pos=-17.5,0 rot=-90 compagnons=fee,lapin,dragon images=120
for n in 7 8; do
	mesurer "dedans_magasin_$n" 150 300000 magasin=$n compagnons=fee,lapin,dragon
done
mesurer boutique_miroir_essai 150 300000 magasin=7 essayer=fete miroir=1 compagnons=mouton,licorne,lapin
mesurer boutique_mannequins 150 300000 magasin=7 article=fete compagnons=fee,lapin,dragon
mesurer magasin_etal_prendre 150 300000 magasin=8 article=meuble:radio prendre=1 compagnons=fee,lapin,dragon
mesurer magasin_gourmandises 150 300000 magasin=8 article=objet:cupcake compagnons=mouton,licorne,lapin

# Lot 9 : l'aire de jeux et ses enfants. De l'entrée de l'aire, de haut, elle sur la balançoire, en haut
# du toboggan, en jouant à chat (trois compagnons), et les enfants seuls (même vue avec et sans eux).
mesurer aire_entree 250 300000 pos=15.4,16.4 rot=45 compagnons=fee,lapin,dragon images=120
mesurer aire_de_haut 250 300000 pos=19.9,19.9 distance=14 tangage=-45 compagnons=mouton,licorne,lapin images=120
mesurer aire_balancoire 250 300000 aire=balancoire:0 apres=3 compagnons=fee,lapin,dragon
mesurer aire_toboggan 250 300000 aire=toboggan apres=1.6 compagnons=mouton,licorne,lapin
mesurer aire_chat 250 300000 enfant=0 jouer=chat apres=2 compagnons=fee,lapin,dragon
mesurer_enfants() { # nom options...
	local nom="$1"
	shift
	local avec sans
	avec=$(./outils/capture.sh sortie="$DOSSIER/enfants_avec.png" "$@" 2>&1 | grep "^Mesure" || true)
	sans=$(./outils/capture.sh sortie="$DOSSIER/enfants_sans.png" enfants=0 "$@" 2>&1 | grep "^Mesure" || true)
	if [ -z "$avec" ] || [ -z "$sans" ]; then
		echo "ÉCHEC : pas de mesure pour les enfants" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local appels prims
	appels=$(( $(echo "$avec" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') - $(echo "$sans" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/') ))
	prims=$(( $(echo "$avec" | sed -E 's/.* ([0-9]+) primitives.*/\1/') - $(echo "$sans" | sed -E 's/.* ([0-9]+) primitives.*/\1/') ))
	local etat="ok"
	if [ "$appels" -gt 30 ] || [ "$prims" -gt 100000 ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" 30 "$prims" 100000 "$etat" | tee -a "$TABLEAU"
}
mesurer_enfants enfants_seuls pos=15.4,16.4 rot=45 interface=0 images=120

# Lot 10 : la piscine (un lieu à part, en plein air : limites du dehors). Devant le portail du village (de
# jour, et la nuit fermé) ; dans la piscine avec ses quatre enfants et trois compagnons : de l'entrée, de
# haut, vers le sud (transats, cabines, pataugeoire), pendant le plongeon, en jouant au ballon (en
# maillot) ; et ses enfants seuls (même vue avec et sans eux, ballon compris).
mesurer portail_piscine 250 300000 pos=-13,-25.5 rot=180 compagnons=fee,lapin,dragon images=60
mesurer nuit_portail_piscine 250 300000 nuit=1 pos=-13,-26.5 rot=180 compagnons=fee,lapin,dragon images=120
mesurer piscine_entree 250 300000 piscine=vue compagnons=fee,lapin,dragon images=120
mesurer piscine_de_haut 250 300000 piscine=vue pos=0,4 rot=180 distance=7 tangage=-45 compagnons=mouton,licorne,lapin images=120
mesurer piscine_vers_le_sud 250 300000 piscine=vue pos=2,-8 rot=0 compagnons=fee,lapin,dragon images=120
mesurer piscine_plongeon 250 300000 piscine=plonger apres=3.8 compagnons=mouton,licorne,lapin
mesurer piscine_ballon 250 300000 piscine=ballon maillot=1 apres=1.5 compagnons=fee,lapin,dragon
mesurer_enfants enfants_piscine_seuls piscine=vue pos=-3,4 rot=180 interface=0 images=120

# Lot 11 : la montagne (un lieu à part, en plein air : limites du dehors). Devant son portail du village ; le
# bas du sentier, le camp (de jour, et la nuit le feu allumé, étoiles et lucioles), une guimauve, le
# belvédère (vallée, village lointain) ; toujours avec trois compagnons.
mesurer portail_montagne 250 300000 pos=-26,-16 rot=-90 compagnons=fee,lapin,dragon images=60
mesurer montagne_bas 250 300000 montagne=bas compagnons=fee,lapin,dragon images=120
mesurer montagne_camp 250 300000 montagne=camp compagnons=mouton,licorne,lapin images=120
mesurer nuit_montagne_camp 250 300000 montagne=camp nuit=1 compagnons=fee,lapin,dragon images=120
mesurer montagne_guimauve 250 300000 montagne=guimauve apres=2 compagnons=mouton,licorne,lapin
mesurer montagne_belvedere 250 300000 montagne=sommet compagnons=fee,lapin,dragon images=120
# Montagne agrandie : la forêt de sapins (sa clairière), le sommet de la montagne blanche (cairn, drapeau,
# vue), le sentier qui y monte, debout sur un rocher, sur le chemin de pierres de la forêt, dans la
# longue-vue, sous la tente ; toujours avec trois compagnons.
mesurer montagne_foret 250 300000 montagne=foret compagnons=fee,lapin,dragon images=120
mesurer montagne_cime 250 300000 montagne=cime compagnons=mouton,licorne,lapin images=120
mesurer montagne_vers_cime 250 300000 montagne=vue pos=-35.8,-21 rot=0 lacet=180 compagnons=fee,lapin,dragon images=120
mesurer montagne_rocher 250 300000 montagne=rocher compagnons=fee,lapin,dragon images=120
mesurer montagne_pierres 250 300000 montagne=pierres compagnons=mouton,licorne,lapin images=120
mesurer montagne_longue_vue 250 300000 montagne=longue_vue apres=4.5 compagnons=fee,lapin,dragon
mesurer nuit_montagne_tente 250 300000 montagne=tente_allongee nuit=1 apres=1.5 compagnons=fee,lapin,dragon

# Lot « Sac à dos, valise, cuisine et salle de bain » : Ma maison avec sa cuisine et sa salle de bain
# (outils/capture_sac.gd), elle avec son sac à dos et sa valise et trois compagnons : vue de la cuisine,
# dans le bain (mousse), sous la douche (cabine transparente, pluie) ; dans le village avec des objets
# sortis par terre ; sur la place ; dans l'annexe du Magasin de meubles.
export CAPTURE=capture_sac.gd
mesurer ma_maison_cuisine_bain 150 300000 amenager=1 vue=cuisine porter=sac,valise compagnons=mouton,licorne,lapin
mesurer ma_maison_bain_mousse 150 300000 amenager=1 utiliser=bain apres=1.5 face=150 porter=sac,valise compagnons=fee,lapin,dragon
mesurer ma_maison_douche 150 300000 amenager=1 utiliser=douche apres=1.5 face=160 porter=sac,valise compagnons=mouton,licorne,lapin
mesurer village_objets_dehors 250 300000 porter=sac,valise contenu=8 dehors=4 compagnons=fee,lapin,dragon
mesurer place_nord_sac_valise 250 300000 porter=sac,valise compagnons=mouton,licorne,lapin
# Demande du parent (3 déc. 2026) : des objets sortis au camp de la montagne et sur la plage de la piscine,
# avec trois compagnons (un objet en train de servir à la piscine : elle mange).
mesurer montagne_objets_sortis 250 300000 porter=sac,valise contenu=6 dehors=4 lieu=montagne ici=3.2,6.2,180 compagnons=fee,lapin,dragon
mesurer piscine_objets_sortis 250 300000 porter=sac objets=deco:pizza,objet:cupcake,meuble:radio,deco:glass contenu=4 dehors=4 lieu=piscine ici=-2,7,90 geste=1 apres=1.2 compagnons=mouton,licorne,lapin
unset CAPTURE

# Lot 12 : l'école et l'enquête « Le mystère de la mascotte ». Devant l'école (de jour, et la nuit), dans la
# classe (vue d'entrée avec trois compagnons, devant la maîtresse), et pendant l'enquête
# (outils/capture_ecole.gd) : la question au panier (une révision ; la dictée ajoute le clavier, 2D, comme
# dans les maisons 2 et 3), le guide dans le village devant un indice qui brille,
# Noisette endormie, et la fin dans la classe (Noisette dans son panier, élèves, panneau de fin).
mesurer devant_ecole 250 300000 pos=-15.5,15.5 rot=-45 compagnons=fee,lapin,dragon images=60
mesurer nuit_devant_ecole 250 300000 nuit=1 pos=-15.5,15.5 rot=-45 compagnons=mouton,licorne,lapin images=120
mesurer dedans_ecole 150 300000 entrer=11 compagnons=fee,lapin,dragon
export CAPTURE=capture_ecole.gd
mesurer ecole_classe 150 300000 ecole=classe
mesurer ecole_question 150 300000 ecole=question liste=1
mesurer enquete_guide 250 300000 ecole=guide liste=1
mesurer enquete_noisette 250 300000 ecole=noisette liste=2
mesurer enquete_fin 150 300000 ecole=fin liste=1
unset CAPTURE
mesurer magasin_annexe 150 300000 magasin=8 article=deco:kitchenStove compagnons=fee,lapin,dragon
mesurer magasin_annexe_bain 150 300000 magasin=8 article=deco:shower compagnons=mouton,licorne,lapin

if [ "$echecs" -gt 0 ]; then
	echo "ÉCHEC : $echecs point(s) de vue hors budget (voir $TABLEAU)."
	exit 1
fi
echo "BUDGET RESPECTÉ"
