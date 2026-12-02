// Plugin iOS « SelecteurPhotos » : le singleton vu par GDScript.
//
//   if Engine.has_singleton("SelecteurPhotos"):
//       var s := Engine.get_singleton("SelecteurPhotos")
//       s.photo_choisie.connect(...)   # chemin: String, JPEG dans le dossier temporaire de l'app
//       s.annule.connect(...)          # le parent a fermé la photothèque
//       s.echec.connect(...)           # message: String
//       s.ouvrir()                     # vrai si la photothèque s'est ouverte
//
// Les signaux sont émis par call_deferred, donc pendant une image normale du jeu.

#pragma once

#include "core/object/class_db.h"
#include "core/object/object.h"

class SelecteurPhotos : public Object {
	GDCLASS(SelecteurPhotos, Object);

	static SelecteurPhotos *singleton;
	bool en_cours = false;

protected:
	static void _bind_methods();

public:
	static SelecteurPhotos *get_singleton();

	bool ouvrir();
	bool est_en_cours() const;

	// Appelée en différé (call_deferred) par selecteur_photos_resultat().
	void _terminer(const String &p_chemin, const String &p_erreur);

	SelecteurPhotos();
	~SelecteurPhotos();
};

// Appelées par le code généré par l'export iOS de Godot (fichier .gdip : initialization et
// deinitialization). Liaison C++ : l'export les déclare « extern void nom(); ».
void selecteur_photos_init();
void selecteur_photos_deinit();
