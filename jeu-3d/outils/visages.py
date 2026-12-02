#!/usr/bin/env python3
"""Textures du visage kawaii et des peaux claires (étape 6), avec Pillow.

Utilisation (depuis jeu-3d/) :  python3 outils/visages.py
Écrit, dans assets/quaternius/genere/ :

  Peau (pour pouvoir aller vers le clair : le pack n'a que la texture « Dark ») :
  - T_Peau_Claire.png           la peau du corps de base (tête et cou), éclaircie et neutre :
                                le relief (pores, ombres douces) est gardé, la couleur devient un
                                blanc chaud que la teinte du matériau colore (4 teintes de peau) ;
  - T_Peau_Bras_Claire.png      même traitement pour la peau des bras de la tenue Ranger.

  Visage (dessiné dans le « repère du visage » : projection de face de la tête, voir
  PersonnageQuaternius.FENETRE_VISAGE ; 512 × 512, x de -0,09 à 0,09 m, y de 1,72 à 1,54 m) :
  - visage_couleur.png          RGBA : grands yeux (iris, reflets blancs, cils), petite bouche
                                souriante, nez à peine marqué ;
  - visage_masques.png          RGBA, quatre couches de maquillage en niveaux de gris :
                                R = blush (joues), G = fard à paupières, B = rouge à lèvres,
                                A = paillettes. Le shader du visage les colore et les dose ;
  - visage_sourcils.png         L : les sourcils (teintés par la couleur des cheveux).

Tout est dessiné 4 fois plus grand puis réduit (bords lisses). Les dimensions des yeux sont
reprises par les accessoires (lunettes) : YEUX ci-dessous = PersonnageQuaternius.YEUX_VISAGE.
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RACINE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
GENERE = os.path.join(RACINE, "assets", "quaternius", "genere")
PEAU_SOURCE = os.path.join(RACINE, "assets", "quaternius", "base", "T_Superhero_Female_Dark_BaseColor.png")
PEAU_BRAS_SOURCE = os.path.join(RACINE, "assets", "quaternius", "tenues", "T_Regular_Female_Dark_BaseColor.png")

COTE = 512
SUR = 4  # suréchantillonnage
# Centre des yeux (en pixels de la texture 512), demi-largeur et demi-hauteur.
YEUX = {"dx": 84, "y": 218, "rx": 46, "ry": 54}


# ---------------------------------------------------------------------------------------
# Peau claire
# ---------------------------------------------------------------------------------------

def peau_claire(source, destination, base=(252, 246, 241), relief=0.55):
    """Blanc chaud qui garde le relief : couleur = base × (1 + relief × (L / L_local − 1))."""
    image = Image.open(source).convert("RGB")
    lum = image.convert("L")
    flou = lum.filter(ImageFilter.GaussianBlur(24))
    l = lum.tobytes()
    f = flou.tobytes()
    sortie = bytearray(len(l) * 3)
    for i in range(len(l)):
        rapport = (l[i] + 1.0) / (f[i] + 1.0)
        k = 1.0 + relief * (rapport - 1.0)
        k = max(0.78, min(1.06, k))
        sortie[3 * i] = min(255, int(base[0] * k))
        sortie[3 * i + 1] = min(255, int(base[1] * k))
        sortie[3 * i + 2] = min(255, int(base[2] * k))
    Image.frombytes("RGB", image.size, bytes(sortie)).save(destination, optimize=True)
    print("%s : %d × %d" % (os.path.relpath(destination, RACINE), image.size[0], image.size[1]))


# ---------------------------------------------------------------------------------------
# Visage
# ---------------------------------------------------------------------------------------

def s(v):
    return int(round(v * SUR))


def boite(cx, cy, rx, ry):
    return [s(cx - rx), s(cy - ry), s(cx + rx), s(cy + ry)]


def calque():
    return Image.new("RGBA", (COTE * SUR, COTE * SUR), (0, 0, 0, 0))


def reduire(im):
    return im.resize((COTE, COTE), Image.LANCZOS)


def masque_ellipse(cx, cy, rx, ry):
    m = Image.new("L", (COTE * SUR, COTE * SUR), 0)
    ImageDraw.Draw(m).ellipse(boite(cx, cy, rx, ry), fill=255)
    return m


def degrade_vertical(haut, bas, y0, y1):
    """Image RGBA pleine hauteur : couleur `haut` jusqu'à y0, `bas` à partir de y1."""
    im = Image.new("RGBA", (1, COTE * SUR))
    for y in range(COTE * SUR):
        t = min(1.0, max(0.0, (y / SUR - y0) / max(1.0, y1 - y0)))
        im.putpixel((0, y), tuple(int(haut[k] + (bas[k] - haut[k]) * t) for k in range(3)) + (255,))
    return im.resize((COTE * SUR, COTE * SUR))


def coller(fond, couleur_ou_image, masque):
    if isinstance(couleur_ou_image, tuple):
        couche = Image.new("RGBA", fond.size, couleur_ou_image)
    else:
        couche = couleur_ou_image
    fond.paste(couche, (0, 0), masque)


def arc_epais(draw, cx, cy, rx, ry, debut, fin, epaisseur_milieu, epaisseur_bout, couleur, pas=90):
    """Arc d'ellipse dont l'épaisseur va de `epaisseur_bout` aux bouts à `epaisseur_milieu`."""
    for i in range(pas + 1):
        t = i / pas
        a = math.radians(debut + (fin - debut) * t)
        e = epaisseur_bout + (epaisseur_milieu - epaisseur_bout) * math.sin(math.pi * t)
        x = cx + rx * math.cos(a)
        y = cy + ry * math.sin(a)
        draw.ellipse(boite(x, y, e / 2, e / 2), fill=couleur)


def oeil(im, cx, sens):
    """Un grand œil kawaii centré en (cx, YEUX.y) ; sens = -1 (œil de gauche à l'écran) ou +1."""
    cy, rx, ry = YEUX["y"], YEUX["rx"], YEUX["ry"]
    # Blanc de l'œil (forme ovale), à peine bleuté.
    forme = masque_ellipse(cx, cy, rx, ry)
    coller(im, (252, 252, 255, 255), forme)
    # Iris : grand, un peu décalé vers le bas, dégradé prune foncé -> brun doré.
    irx, iry = rx * 0.80, ry * 0.86
    icy = cy + ry * 0.10
    iris = ImageChops.multiply(masque_ellipse(cx, icy, irx, iry), forme)
    coller(im, degrade_vertical((58, 30, 44), (168, 108, 76), icy - iry, icy + iry * 0.9), iris)
    # Anneau plus clair en bas de l'iris (effet « brillant »).
    lueur = ImageChops.multiply(masque_ellipse(cx, icy + iry * 0.42, irx * 0.62, iry * 0.36), iris)
    lueur = lueur.filter(ImageFilter.GaussianBlur(s(4)))
    coller(im, (214, 150, 112, 255), lueur)
    # Pupille.
    coller(im, (34, 18, 28, 255), ImageChops.multiply(masque_ellipse(cx, icy - iry * 0.05, irx * 0.46, iry * 0.50), iris))
    # Ombre douce de la paupière en haut de l'œil.
    ombre = ImageChops.multiply(masque_ellipse(cx, cy - ry * 0.95, rx * 1.1, ry * 0.42), forme)
    ombre = ombre.filter(ImageFilter.GaussianBlur(s(3))).point(lambda v: v * 0.55)
    coller(im, (40, 20, 32, 255), ombre)
    # Reflets blancs : un grand en haut (côté extérieur), un petit en bas (côté intérieur).
    coller(im, (255, 255, 255, 255), masque_ellipse(cx + sens * rx * 0.30, cy - ry * 0.22, rx * 0.27, ry * 0.25))
    coller(im, (255, 255, 255, 255), masque_ellipse(cx - sens * rx * 0.28, cy + ry * 0.40, rx * 0.12, ry * 0.11))
    coller(im, (255, 255, 255, 235), masque_ellipse(cx + sens * rx * 0.05, cy + ry * 0.05, rx * 0.06, ry * 0.06))
    # Contour : cils du haut épais, ligne du bas fine et douce.
    d = ImageDraw.Draw(im)
    cils = (42, 22, 34, 255)
    arc_epais(d, cx, cy + 2, rx * 1.04, ry * 1.02, 196, 344, 9.0, 3.0, cils)
    # Coin extérieur : deux petits cils qui remontent.
    angle_bout = 344 if sens > 0 else 196
    bx = cx + rx * 1.04 * math.cos(math.radians(angle_bout))
    by = cy + 2 + ry * 1.02 * math.sin(math.radians(angle_bout))
    for k, (long, angle) in enumerate([(15, -32), (12, -58)]):
        a = math.radians(angle)
        ex = bx + sens * long * math.cos(a)
        ey = by + long * math.sin(a)
        for i in range(21):
            t = i / 20
            e = 5.0 * (1 - t) + 1.2
            x = bx + (ex - bx) * t - sens * k * 6 * (1 - t)
            y = by + (ey - by) * t + k * 3
            d.ellipse(boite(x, y, e / 2, e / 2), fill=cils)
    arc_epais(d, cx, cy - 1, rx * 0.97, ry * 1.0, 40, 140, 2.6, 1.2, (120, 72, 80, 200))


def dessiner_visage():
    couleur = calque()
    oeil(couleur, COTE / 2 - YEUX["dx"], -1)
    oeil(couleur, COTE / 2 + YEUX["dx"], 1)
    d = ImageDraw.Draw(couleur)
    # Nez : un tout petit arc, à peine plus foncé que la peau.
    arc_epais(d, COTE / 2, 286, 7, 4, 20, 160, 3.0, 1.5, (200, 120, 110, 110))
    # Bouche : petit sourire ouvert en « D » couché (haut plat, bas arrondi), langue rose.
    bx, by = COTE / 2, 334
    bouche = Image.new("L", couleur.size, 0)
    db = ImageDraw.Draw(bouche)
    db.chord(boite(bx, by - 6, 20, 17), 0, 180, fill=255)
    coller(couleur, (122, 46, 60, 255), bouche)
    langue = ImageChops.multiply(masque_ellipse(bx, by + 9, 11, 6), bouche)
    coller(couleur, (238, 124, 138, 255), langue)
    # Coins de la bouche relevés (petits traits).
    for sens in (-1, 1):
        x0, y0 = bx + sens * 19, by - 6
        for i in range(11):
            t = i / 10
            d.ellipse(boite(x0 + sens * 4 * t, y0 - 4 * t * t, 1.4, 1.4), fill=(122, 46, 60, 255))

    # Masques de maquillage.
    r = Image.new("L", couleur.size, 0)  # blush
    for sens in (-1, 1):
        ImageDraw.Draw(r).ellipse(boite(COTE / 2 + sens * 118, 292, 40, 22), fill=255)
    r = r.filter(ImageFilter.GaussianBlur(s(9)))
    g = Image.new("L", couleur.size, 0)  # fard : au-dessus de l'œil, sous le sourcil
    for sens in (-1, 1):
        cx = COTE / 2 + sens * YEUX["dx"]
        ImageDraw.Draw(g).ellipse(boite(cx + sens * 5, YEUX["y"] - YEUX["ry"] * 0.72, YEUX["rx"] * 1.18, YEUX["ry"] * 0.5), fill=255)
    g = g.filter(ImageFilter.GaussianBlur(s(6)))
    b = Image.new("L", couleur.size, 0)  # lèvres : la bouche et un liseré
    ImageDraw.Draw(b).chord(boite(bx, by - 6, 24, 21), 0, 180, fill=255)
    ImageDraw.Draw(b).rectangle([s(bx - 24), s(by - 9), s(bx + 24), s(by - 4)], fill=255)
    b = b.filter(ImageFilter.GaussianBlur(s(1.5)))
    a = Image.new("L", couleur.size, 0)  # paillettes : petites étoiles au coin des yeux et sur les joues
    da = ImageDraw.Draw(a)
    etoiles = [(150, 196, 7), (160, 228, 4), (140, 255, 3), (100, 300, 3), (136, 312, 4.5), (84, 280, 2.5)]
    for sens in (-1, 1):
        for x, y, t in etoiles:
            cx = COTE / 2 + sens * x
            pts = []
            for k in range(8):
                ang = math.pi / 4 * k - math.pi / 2
                rr = t if k % 2 == 0 else t * 0.32
                pts.append((s(cx + rr * math.cos(ang)), s(y + rr * math.sin(ang))))
            da.polygon(pts, fill=255)
    # Chaque couche est réduite à part : Pillow réduit un RGBA en alpha prémultiplié, ce qui
    # effacerait R, G et B là où A (les paillettes) est nul.
    masques = Image.merge("RGBA", tuple(reduire(c) for c in (r, g, b, a)))
    sourcils = Image.new("L", couleur.size, 0)
    ds = ImageDraw.Draw(sourcils)
    for sens in (-1, 1):
        cx = COTE / 2 + sens * (YEUX["dx"] + 4)
        arc_epais(ds, cx, 160, 30, 12, 205 if sens < 0 else 215, 325 if sens < 0 else 335, 7.0, 3.0, 255)
    return reduire(couleur), masques, reduire(sourcils)


def principal():
    os.makedirs(GENERE, exist_ok=True)
    peau_claire(PEAU_SOURCE, os.path.join(GENERE, "T_Peau_Claire.png"))
    peau_claire(PEAU_BRAS_SOURCE, os.path.join(GENERE, "T_Peau_Bras_Claire.png"))
    couleur, masques, sourcils = dessiner_visage()
    for nom, im in (("visage_couleur.png", couleur), ("visage_masques.png", masques), ("visage_sourcils.png", sourcils)):
        chemin = os.path.join(GENERE, nom)
        im.save(chemin, optimize=True)
        print("%s : %d × %d" % (os.path.relpath(chemin, RACINE), im.size[0], im.size[1]))
    if "--apercu" in sys.argv:
        fond = Image.new("RGBA", couleur.size, (250, 222, 205, 255))
        for canal, teinte, dose in (("G", (200, 160, 230, 255), 0.6), ("B", (230, 80, 110, 255), 0.7), ("A", (255, 255, 210, 255), 1.0)):
            fond.paste(Image.new("RGBA", couleur.size, teinte), (0, 0), masques.getchannel(canal).point(lambda v, d=dose: v * d))
        rose = Image.new("RGBA", couleur.size, (255, 140, 160, 255))
        fond.paste(rose, (0, 0), masques.getchannel("R").point(lambda v: v * 0.5))
        fond.paste(Image.new("RGBA", couleur.size, (110, 70, 50, 255)), (0, 0), sourcils)
        fond.alpha_composite(couleur)
        fond.save(os.path.join(RACINE, "build", "apercu_visage.png"))


if __name__ == "__main__":
    principal()
