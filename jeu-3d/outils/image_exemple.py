#!/usr/bin/env python3
"""Génère l'image d'exemple de la liste « Les volcans » ([📷 1]) : un volcan en coupe,
avec la chambre magmatique, la cheminée, le cratère, la lave et les cendres, et leurs noms.

Utilisation : python3 outils/image_exemple.py
(écrit donnees/listes_exemple/1-Les volcans/1.png ; il faut Pillow et la police DejaVu Sans)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

LARGEUR, HAUTEUR = 960, 640
SORTIE = Path(__file__).resolve().parent.parent / "donnees" / "listes_exemple" / "1-Les volcans" / "1.png"
POLICE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
TEXTE = (70, 45, 70)


def main():
    image = Image.new("RGB", (LARGEUR, HAUTEUR), (200, 228, 250))
    d = ImageDraw.Draw(image)
    sol = 380
    # Ciel en dégradé doux
    for y in range(sol):
        t = y / sol
        d.line([(0, y), (LARGEUR, y)], fill=(round(190 + 40 * t), round(222 + 20 * t), 250))
    # Sous-sol en couches
    d.rectangle([0, sol, LARGEUR, HAUTEUR], fill=(214, 188, 160))
    d.rectangle([0, sol + 110, LARGEUR, HAUTEUR], fill=(196, 168, 140))
    # Le cône du volcan, le cratère en haut
    sommet_g, sommet_d, haut = 430, 530, 120
    d.polygon([(150, sol), (sommet_g, haut), (sommet_d, haut), (810, sol)], fill=(168, 130, 120))
    d.polygon([(250, sol), (sommet_g + 20, haut + 70), (sommet_d - 20, haut + 70), (710, sol)], fill=(150, 114, 106))
    # Chambre magmatique et cheminée
    d.ellipse([340, 470, 620, 600], fill=(240, 110, 70))
    d.polygon([(466, 480), (462, haut + 6), (498, haut + 6), (494, 480)], fill=(240, 110, 70))
    # Lave qui coule sur le flanc droit et nuage de cendres
    d.polygon([(498, haut + 4), (520, haut + 4), (600, 250), (640, sol - 6), (600, sol - 6), (560, 260)], fill=(250, 130, 60))
    for x, y, r in [(470, 80, 38), (520, 60, 44), (575, 75, 34), (430, 55, 30), (500, 25, 30)]:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(150, 150, 160))
    # Les noms, avec un trait vers la partie
    police = ImageFont.truetype(POLICE, 30)
    def nom(texte, xy_texte, xy_partie):
        d.line([xy_texte, xy_partie], fill=TEXTE, width=3)
        x, y = xy_texte
        boite = d.textbbox((x, y), texte, font=police, anchor="lm")
        d.rounded_rectangle([boite[0] - 10, boite[1] - 6, boite[2] + 10, boite[3] + 6], 10, fill=(255, 250, 240))
        d.text((x, y), texte, font=police, fill=TEXTE, anchor="lm")
    nom("cendres", (640, 40), (590, 65))
    nom("cratère", (90, 110), (440, 125))
    nom("lave", (700, 250), (600, 255))
    nom("cheminée", (90, 300), (464, 330))
    nom("chambre magmatique", (60, 610), (380, 560))
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    image.save(SORTIE, optimize=True)
    print(SORTIE)


if __name__ == "__main__":
    main()
