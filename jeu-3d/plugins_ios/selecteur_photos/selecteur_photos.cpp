// Plugin iOS « SelecteurPhotos » : partie Godot (C++ pur, en-têtes de Godot 4.7.2).
// Compilé deux fois par outils/compiler_plugin_ios.sh : avec DEBUG_ENABLED (modèle d'export
// « debug ») et sans (modèle « release »), car la disposition des classes de Godot en dépend.

#include "selecteur_photos.h"

#include "selecteur_photos_ios.h"

#include "core/config/engine.h"

SelecteurPhotos *SelecteurPhotos::singleton = nullptr;

SelecteurPhotos *SelecteurPhotos::get_singleton() {
	return singleton;
}

SelecteurPhotos::SelecteurPhotos() {
	singleton = this;
}

SelecteurPhotos::~SelecteurPhotos() {
	if (singleton == this) {
		singleton = nullptr;
	}
}

void SelecteurPhotos::_bind_methods() {
	ClassDB::bind_method(D_METHOD("ouvrir"), &SelecteurPhotos::ouvrir);
	ClassDB::bind_method(D_METHOD("est_en_cours"), &SelecteurPhotos::est_en_cours);
	ClassDB::bind_method(D_METHOD("_terminer", "chemin", "erreur"), &SelecteurPhotos::_terminer);

	ADD_SIGNAL(MethodInfo("photo_choisie", PropertyInfo(Variant::STRING, "chemin")));
	ADD_SIGNAL(MethodInfo("annule"));
	ADD_SIGNAL(MethodInfo("echec", PropertyInfo(Variant::STRING, "message")));
}

// Ouvre la photothèque. Une seule à la fois : un second appui pendant qu'elle est ouverte ne fait rien.
bool SelecteurPhotos::ouvrir() {
	if (en_cours) {
		return false;
	}
	en_cours = selecteur_photos_ios_ouvrir();
	return en_cours;
}

bool SelecteurPhotos::est_en_cours() const {
	return en_cours;
}

void SelecteurPhotos::_terminer(const String &p_chemin, const String &p_erreur) {
	en_cours = false;
	if (!p_chemin.is_empty()) {
		emit_signal(SNAME("photo_choisie"), p_chemin);
	} else if (!p_erreur.is_empty()) {
		emit_signal(SNAME("echec"), p_erreur);
	} else {
		emit_signal(SNAME("annule"));
	}
}

// Appelée par le .mm sur le thread principal d'iOS (celui où tourne aussi la boucle de Godot).
// On passe quand même par call_deferred : le signal part pendant une image du jeu, pas au milieu
// d'un rappel d'UIKit.
void selecteur_photos_resultat(const char *p_chemin, const char *p_erreur) {
	SelecteurPhotos *s = SelecteurPhotos::get_singleton();
	if (s == nullptr) {
		return;
	}
	s->call_deferred(SNAME("_terminer"), String::utf8(p_chemin ? p_chemin : ""), String::utf8(p_erreur ? p_erreur : ""));
}

static SelecteurPhotos *selecteur_photos = nullptr;

void selecteur_photos_init() {
	GDREGISTER_CLASS(SelecteurPhotos);
	selecteur_photos = memnew(SelecteurPhotos);
	Engine::get_singleton()->add_singleton(Engine::Singleton("SelecteurPhotos", selecteur_photos));
}

void selecteur_photos_deinit() {
	if (selecteur_photos != nullptr) {
		if (Engine::get_singleton()->has_singleton("SelecteurPhotos")) {
			Engine::get_singleton()->remove_singleton("SelecteurPhotos");
		}
		memdelete(selecteur_photos);
		selecteur_photos = nullptr;
	}
}
