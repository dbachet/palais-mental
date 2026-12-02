#!/usr/bin/env python3
"""Génère l'icône de l'app (1024 x 1024, sans transparence, comme l'exige iOS) :
une petite maison pastel sur une colline, sous un ciel doux.

Utilisation : python3 outils/icone.py   (écrit assets/icone/icone.png)
"""
from pathlib import Path

from PIL import Image, ImageDraw

TAILLE = 1024
SORTIE = Path(__file__).resolve().parent.parent / "assets" / "icone" / "icone.png"


def degrade(haut, bas):
    image = Image.new("RGB", (TAILLE, TAILLE))
    dessin = ImageDraw.Draw(image)
    for y in range(TAILLE):
        t = y / (TAILLE - 1)
        couleur = tuple(round(a + (b - a) * t) for a, b in zip(haut, bas))
        dessin.line([(0, y), (TAILLE, y)], fill=couleur)
    return image


def main():
    # On dessine en 2x puis on réduit, pour des bords lisses.
    image = degrade((178, 216, 245), (250, 228, 240)).resize((TAILLE * 2, TAILLE * 2))
    d = ImageDraw.Draw(image)
    s = 2  # facteur de suréchantillonnage

    def r(*valeurs):
        return [v * s for v in valeurs]

    # Soleil et nuage
    d.ellipse(r(740, 120, 900, 280), fill=(255, 236, 160))
    for x, y, rayon in ((180, 230, 70), (260, 200, 90), (340, 235, 65)):
        d.ellipse(r(x - rayon, y - rayon, x + rayon, y + rayon), fill=(255, 255, 255))
    # Colline
    d.ellipse(r(-300, 720, 1324, 1500), fill=(168, 222, 160))
    # Maison : mur, toit, porte, fenêtre
    d.rounded_rectangle(r(300, 470, 724, 800), radius=30 * s, fill=(255, 204, 214))
    d.polygon(r(250, 500, 512, 260, 774, 500), fill=(196, 160, 232))
    d.rounded_rectangle(r(250, 470, 774, 520), radius=20 * s, fill=(196, 160, 232))
    d.rounded_rectangle(r(450, 620, 574, 800), radius=50 * s, fill=(246, 222, 170))
    d.ellipse(r(545, 705, 560, 720), fill=(150, 110, 80))
    d.rounded_rectangle(r(350, 560, 430, 640), radius=14 * s, fill=(190, 230, 250))
    d.rounded_rectangle(r(594, 560, 674, 640), radius=14 * s, fill=(190, 230, 250))
    # Cheminée et cœur
    d.rectangle(r(630, 330, 680, 420), fill=(196, 160, 232))
    d.ellipse(r(486, 375, 516, 405), fill=(255, 150, 180))
    d.ellipse(r(508, 375, 538, 405), fill=(255, 150, 180))
    d.polygon(r(488, 395, 536, 395, 512, 425), fill=(255, 150, 180))

    image = image.resize((TAILLE, TAILLE), Image.LANCZOS)
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    image.save(SORTIE)
    print(SORTIE)


if __name__ == "__main__":
    main()
