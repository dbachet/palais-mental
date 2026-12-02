# Planches du prototype chibi (Pillow) : python3 -I planches.py <dossier captures> <dossier sortie>
import sys, os, shutil
from PIL import Image, ImageDraw, ImageFont
src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
F = ImageFont.load_default(size=30)
def tuile(nom, titre, w, h, rogner=None):
    im = Image.open(os.path.join(src, nom + '.png')).convert('RGB')
    if rogner: im = im.crop(rogner)
    im = im.resize((w, h))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w, 40), fill=(255, 255, 255))
    d.text((12, 6), titre, fill=(60, 40, 40), font=F)
    return im
def planche(cases, cols, w, h, sortie, rogner=None):
    lignes = (len(cases) + cols - 1) // cols
    b = Image.new('RGB', (cols * w + (cols - 1) * 6, lignes * h + (lignes - 1) * 6), (255, 255, 255))
    for i, (n, t) in enumerate(cases):
        b.paste(tuile(n, t, w, h, rogner), ((i % cols) * (w + 6), (i // cols) * (h + 6)))
    b.save(os.path.join(dst, sortie))
# Comparaison actuel / prototype (même caméra, même échelle) : on rogne le milieu.
r = (270, 0, 910, 800)
planche([('cmp_actuel_face', 'Actuel - face'), ('cmp_proto_face', 'Prototype - face'),
         ('cmp_actuel_profil', 'Actuel - profil'), ('cmp_proto_profil', 'Prototype - profil')],
        4, 448, 560, 'comparaison_actuel_prototype.png', r)
# Récapitulatif (rendu Mobile, comme l'iPad)
planche([('mobile_buste_face', 'Face'), ('mobile_buste_trois_quarts', 'Trois quarts'),
         ('mobile_buste_profil', 'Profil'), ('mobile_buste_dos', 'Dos'),
         ('mobile_tete_face', 'Tete de face'), ('mobile_tete_profil', 'Tete de profil'),
         ('mobile_pied_face', 'En pied, face'), ('mobile_pied_profil', 'En pied, profil'),
         ('mobile_marche', 'Marche (Walk)'), ('mobile_course', 'Course (Jog_Fwd)'),
         ('cmp_actuel_profil', 'Actuel (profil)'), ('cmp_proto_profil', 'Prototype (profil)')],
        4, 590, 410, 'planche.png')
for f in os.listdir(src):
    if f.endswith('.png'):
        shutil.copy(os.path.join(src, f), dst)
