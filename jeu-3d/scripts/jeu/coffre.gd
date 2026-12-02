class_name Coffre
extends Node3D
## Le coffre d'une maison (étape 5, « Le coffre » devant la porte) : un coffre en bois aux ferrures
## dorées, en formes simples fusionnées (un seul maillage à couleurs de sommets, PLAN §7), avec
## quelques étoiles qui scintillent doucement. Le toucher (ou « Ouvrir le coffre » à moins de
## 1,5 m) fige le monde et ouvre les jeux : QCM et paires (JeuCoffre).
##
## Il est posé par Interieur.place_coffre() sur une place libre près d'un mur, atteignable à pied,
## loin de la porte et des cachettes. Une boîte de collision : on ne le traverse pas.

const PORTEE := 2.0
const TAILLE := Vector3(0.7, 0.4, 0.46)
const TEXTURE_ETOILE := preload("res://assets/kenney/particle-pack/star_06.png")
const SHADER_SCINTILLEMENT := preload("res://scripts/jeu/scintillement.gdshader")
const BOIS := Color(0.78, 0.5, 0.32)
const BOIS_FONCE := Color(0.6, 0.36, 0.22)
const OR := Color(1.0, 0.78, 0.3)

var zone: Area3D


static func creer(transformation: Transform3D) -> Coffre:
	var c := Coffre.new()
	c.name = "Coffre"
	c.transform = transformation
	c._construire()
	return c


## Le centre du coffre (pour la distance du bouton), dans le repère du parent.
func centre() -> Vector3:
	return transform * Vector3(0, TAILLE.y * 0.6, 0)


func _construire() -> void:
	var a := Assembleur.new()
	var corps := BoxMesh.new()
	corps.size = TAILLE
	a.ajouter_forme(corps, Transform3D(Basis(), Vector3(0, TAILLE.y * 0.5, 0)), BOIS)
	# Le couvercle bombé : un demi-cylindre couché (le bas est caché dans le corps).
	var couvercle := CylinderMesh.new()
	couvercle.top_radius = TAILLE.z * 0.5
	couvercle.bottom_radius = TAILLE.z * 0.5
	couvercle.height = TAILLE.x
	couvercle.radial_segments = 16
	couvercle.rings = 1
	a.ajouter_forme(couvercle, Transform3D(Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(1.0, 0.62, 1.0)), Vector3(0, TAILLE.y, 0)), BOIS_FONCE)
	# Deux bandes dorées sur le corps et le couvercle, et la serrure.
	for x in [-TAILLE.x * 0.3, TAILLE.x * 0.3]:
		var bande := BoxMesh.new()
		bande.size = Vector3(0.06, TAILLE.y + 0.01, TAILLE.z + 0.02)
		a.ajouter_forme(bande, Transform3D(Basis(), Vector3(x, TAILLE.y * 0.5, 0)), OR)
		var arc := CylinderMesh.new()
		arc.top_radius = TAILLE.z * 0.5 + 0.012
		arc.bottom_radius = TAILLE.z * 0.5 + 0.012
		arc.height = 0.06
		arc.radial_segments = 16
		arc.rings = 1
		a.ajouter_forme(arc, Transform3D(Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(1.0, 0.62, 1.0)), Vector3(x, TAILLE.y, 0)), OR)
	var serrure := BoxMesh.new()
	serrure.size = Vector3(0.12, 0.14, 0.04)
	a.ajouter_forme(serrure, Transform3D(Basis(), Vector3(0, TAILLE.y * 0.82, TAILLE.z * 0.5 + 0.015)), OR)
	var mi := a.instance("Corps")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_construire_etoiles()
	var corps_physique := StaticBody3D.new()
	corps_physique.name = "Collision"
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(TAILLE.x, TAILLE.y * 1.4, TAILLE.z)
	forme.shape = boite
	forme.position.y = TAILLE.y * 0.7
	corps_physique.add_child(forme)
	add_child(corps_physique)
	zone = Area3D.new()
	zone.name = "ZoneCoffre"
	zone.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = false
	zone.set_meta("coffre", true)
	var forme_zone := CollisionShape3D.new()
	var boite_zone := BoxShape3D.new()
	boite_zone.size = Vector3(TAILLE.x + 0.1, TAILLE.y * 1.6, TAILLE.z + 0.1)
	forme_zone.shape = boite_zone
	forme_zone.position.y = TAILLE.y * 0.8
	zone.add_child(forme_zone)
	add_child(zone)


func _construire_etoiles() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_SCINTILLEMENT
	matiere.set_shader_parameter("etoile", TEXTURE_ETOILE)
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 4
	var places := [Vector3(-0.3, 0.72, 0.1), Vector3(0.25, 0.8, -0.05), Vector3(0.05, 0.95, 0.12), Vector3(0.38, 0.55, 0.2)]
	for e in 4:
		mm.set_instance_transform(e, Transform3D(Basis(), places[e]))
		mm.set_instance_custom_data(e, Color(e * 0.27, 0.22, 1.0 + e * 0.2, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Etoiles"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
