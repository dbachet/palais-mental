// Pont entre la partie Godot (selecteur_photos.cpp, C++ pur) et la partie iOS
// (selecteur_photos_ios.mm, Objective-C++ pur). Seules des chaînes UTF-8 le traversent :
// aucun en-tête de Godot n'est inclus dans le .mm, aucun en-tête d'Apple dans le .cpp.

#pragma once

// Ouvre la photothèque (PHPickerViewController : images seulement, une seule, sans demande
// d'autorisation). À appeler sur le thread principal. Faux si rien n'a pu être présenté.
bool selecteur_photos_ios_ouvrir();

// Appelé par la partie iOS, toujours sur le thread principal, une seule fois par ouverture :
// - chemin non vide : un JPEG (1600 px au plus, qualité 0,85) dans le dossier temporaire de l'app ;
// - chemin et erreur vides : le parent a fermé la photothèque sans choisir ;
// - erreur non vide : la photo n'a pas pu être lue ou convertie.
void selecteur_photos_resultat(const char *p_chemin, const char *p_erreur);
