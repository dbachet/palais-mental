#!/usr/bin/env python3
"""Sons doux du jeu, synthétisés (retour de Damien du 2 déc. 2026 : les sons Kenney sont désagréables).

Utilisation (depuis jeu-3d/) :
    python3 outils/sons.py            # écrit assets/sons/*.wav, puis affiche les mesures
    python3 outils/sons.py --mesurer  # mesure seulement les fichiers déjà écrits

Même esprit que l'app web (branche monde-virtuel, js/app.js : playTone(), playGlide(),
playStarSound(), playChestSound(), le « bloup » des kawaii, gamme PENTA ; data/notes-musicales.md) :
- gamme pentatonique majeure (do ré mi sol la), rien au-dessus de mi 6 (1318 Hz) pour les notes ;
- timbre de clochette ou de marimba : un sinus et quelques harmoniques qui s'éteignent plus vite ;
- enveloppe lente : attaque de 16 ms (moitié de la crête après 8 ms au moins) (jamais de clic), extinction exponentielle, et un
  fondu final en cosinus jusqu'à zéro ;
- petite réverbération : quelques échos atténués et adoucis ;
- tout ce qui dépasse 3 kHz est fortement atténué (filtre passe-bas d'ordre 8 sur le spectre) ;
- crête normalisée à -18 dBFS au plus (bouton et pas : bien plus bas).
WAV 44,1 kHz, mono, 16 bits. Python 3, module standard seulement (wave, math, random) ;
numpy, s'il est là, ne sert qu'aux mesures du spectre (centroïde, aigus).

Mesures (--mesurer) : durée, crête (dBFS), attaque (temps pour atteindre la moitié de la crête),
plus grand saut entre deux échantillons dans les 5 premières et dernières ms (un clic serait un
grand saut), niveau des 50 dernières ms sous la crête (queue), centroïde spectral (Hz) et part de
l'énergie au-dessus de 3 kHz.
"""
import math
import os
import random
import struct
import sys
import wave

try:
    import numpy as np  # seulement pour les mesures (spectre) ; la synthèse s'en passe
except ImportError:
    np = None

FREQ = 44100
DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
CRETE_MAX_DB = -18.0
COUPURE = 3000.0
DEUX_PI = 2 * math.pi

# Gamme pentatonique majeure (data/notes-musicales.md).
DO4, RE4, MI4, SOL4, LA4 = 261.63, 293.66, 329.63, 392.00, 440.00
DO5, RE5, MI5, SOL5, LA5 = 523.25, 587.33, 659.25, 783.99, 880.00
DO6, RE6, MI6 = 1046.50, 1174.66, 1318.51

# Timbres : (rang de l'harmonique, amplitude, vitesse d'extinction relative).
CLOCHETTE = [(1, 1.0, 1.0), (2, 0.28, 1.8), (3, 0.10, 2.6), (4.2, 0.05, 3.5)]
MARIMBA = [(1, 1.0, 1.0), (4, 0.12, 4.0), (2, 0.08, 2.0)]
DOUX = [(1, 1.0, 1.0), (2, 0.12, 1.6)]


# --- Petites briques (listes de flottants, module standard seulement) ---------------------------

def silence(duree):
    return [0.0] * int(duree * FREQ)


def montee(i, a):
    """Demi-cosinus de 0 à 1 sur `a` échantillons (attaque sans clic)."""
    return 0.5 - 0.5 * math.cos(math.pi * i / a) if i < a else 1.0


def enveloppe(n, attaque, extinction):
    """Attaque en demi-cosinus (douce), puis extinction exponentielle (temps caractéristique)."""
    a = max(1, int(attaque * FREQ))
    return [montee(i, a) * math.exp(-max(i / FREQ - attaque, 0.0) / extinction) for i in range(n)]


def note(freq, duree, volume=1.0, timbre=CLOCHETTE, attaque=0.016, extinction=None):
    """Une note de clochette ou de marimba (somme de partiels qui s'éteignent)."""
    n = int(duree * FREQ)
    ext = extinction if extinction else duree / 3.2
    sortie = [0.0] * n
    for rang, amp, vitesse in timbre:
        f = freq * rang
        if f > COUPURE * 1.4:
            continue
        env = enveloppe(n, attaque, ext / vitesse)
        w = DEUX_PI * f / FREQ
        for i in range(n):
            sortie[i] += amp * math.sin(w * i) * env[i]
    return [volume * v for v in sortie]


def glisse(points, volume=1.0, forme="sinus", attaque=0.02):
    """playGlide() : une note qui glisse (points = [(temps, fréquence), …]), en sinus ou triangle doux."""
    fin = points[-1][0]
    n = int((fin + 0.02) * FREQ)
    a = int(attaque * FREQ)
    palier = int(fin * 0.7 * FREQ)
    tau = fin * 0.12 + 0.01
    sortie = []
    phase = 0.0
    for i in range(n):
        t = i / FREQ
        # Fréquence interpolée en échelle logarithmique (exponentialRampToValueAtTime).
        f = points[-1][1]
        for (t0, f0), (t1, f1) in zip(points, points[1:]):
            if t <= t1:
                f = f0 * (f1 / f0) ** (max(t - t0, 0.0) / (t1 - t0))
                break
        phase += DEUX_PI * f / FREQ
        if forme == "triangle":
            onde = math.sin(phase) - math.sin(3 * phase) / 9 + math.sin(5 * phase) / 25
        else:
            onde = math.sin(phase)
        # Comme playGlide() : montée, palier jusqu'à 70 %, puis extinction.
        env = montee(i, a) * (math.exp(-(i - palier) / FREQ / tau) if i > palier else 1.0)
        sortie.append(volume * onde * env)
    return sortie


def bruit_feutre(duree, coupure, volume=1.0, graine=0, attaque=0.02, extinction=0.025, grave=0.0, f_grave=150.0):
    """Un pas très feutré : bruit filtré passe-bas très court, et un petit « toc » grave (bois)."""
    hasard = random.Random(graine)
    n = int(duree * FREQ)
    bruit = passe_bas([hasard.gauss(0.0, 1.0) for _ in range(n)], coupure, ordre=4)
    crete = max(abs(v) for v in bruit) + 1e-9
    env = enveloppe(n, attaque, extinction)
    env_grave = enveloppe(n, attaque, extinction * 1.4)
    w = DEUX_PI * f_grave / FREQ
    return [volume * (bruit[i] / crete * env[i] + grave * math.sin(w * i) * env_grave[i]) for i in range(n)]


def poser(piste, son, debut):
    """Ajoute `son` dans `piste` à partir de `debut` secondes (la piste s'allonge si besoin)."""
    i = int(debut * FREQ)
    if i + len(son) > len(piste):
        piste = piste + [0.0] * (i + len(son) - len(piste))
    for k, v in enumerate(son):
        piste[i + k] += v
    return piste


def _biquad(x, coupure, q):
    """Un filtre passe-bas du second ordre (formules de R. Bristow-Johnson)."""
    w0 = DEUX_PI * coupure / FREQ
    alpha = math.sin(w0) / (2 * q)
    c = math.cos(w0)
    a0 = 1 + alpha
    b0 = b2 = (1 - c) / 2 / a0
    b1 = (1 - c) / a0
    a1 = -2 * c / a0
    a2 = (1 - alpha) / a0
    y = []
    x1 = x2 = y1 = y2 = 0.0
    for v in x:
        s = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, s
        y.append(s)
    return y


def passe_bas(x, coupure, ordre=8):
    """Passe-bas de Butterworth d'ordre `ordre` (pair) : -48 dB par octave au-dessus de la coupure à l'ordre 8."""
    for k in range(ordre // 2):
        q = 1.0 / (2 * math.sin(math.pi * (2 * k + 1) / (2 * ordre)))
        x = _biquad(x, coupure, q)
    return x


def reverberation(x, quantite=0.25):
    """Quelques échos atténués et adoucis (une petite pièce en bois, pas une cathédrale)."""
    echos = [(0.031, 0.55), (0.047, 0.45), (0.071, 0.35), (0.097, 0.27), (0.131, 0.2), (0.173, 0.14), (0.229, 0.09)]
    longueur = len(x) + int(echos[-1][0] * FREQ)
    mouille = [0.0] * longueur
    for retard, gain in echos:
        i = int(retard * FREQ)
        for k, v in enumerate(x):
            mouille[i + k] += gain * v
    mouille = passe_bas(mouille, 1800, ordre=2)
    return [(x[k] if k < len(x) else 0.0) + quantite * mouille[k] for k in range(longueur)]


def finir(x, crete_db=CRETE_MAX_DB, duree_max=1.0, reverb=0.25):
    """Réverbération, passe-bas 3 kHz, coupe à la durée voulue, fondus, crête à `crete_db`."""
    if reverb > 0:
        x = reverberation(x, reverb)
    x = passe_bas(x, COUPURE)
    n = min(len(x), int(duree_max * FREQ))
    x = x[:n]
    # Fondu d'entrée de 3 ms et de sortie de 40 ms : le premier et le dernier échantillon valent 0.
    a = int(0.003 * FREQ)
    b = int(0.04 * FREQ)
    for i in range(a):
        x[i] *= montee(i, a)
    for i in range(b):
        x[n - 1 - i] *= montee(i, b)
    crete = max(abs(v) for v in x)
    gain = 10 ** (crete_db / 20) / crete if crete > 0 else 0.0
    return [v * gain for v in x]


# --- Les sons du jeu --------------------------------------------------------------------------

def sons():
    s = {}
    # Une carte s'ouvre : deux notes de clochette qui montent doucement (mi 5, la 5).
    p = silence(0.8)
    p = poser(p, note(MI5, 0.6, 0.8), 0.0)
    p = poser(p, note(LA5, 0.6, 0.6), 0.09)
    s["carte"] = finir(p, -20, 0.8)

    # Objet trouvé : le « bloup » des kawaii (glissé 420 -> 820 Hz) et une clochette do 6.
    p = silence(0.7)
    p = poser(p, glisse([(0, 420), (0.14, 820)], 1.0), 0.0)
    p = poser(p, note(DO6, 0.45, 0.45), 0.12)
    s["trouve"] = finir(p, -19, 0.7)

    # Bouton : un tout petit « tok » de marimba, très court, très doux (sol 4).
    p = note(SOL4, 0.2, 1.0, MARIMBA, attaque=0.016, extinction=0.03)
    s["bouton"] = finir(p, -30, 0.2, reverb=0.08)

    # Bonne réponse : playStarSound() (mi 5 puis do 6), en clochette.
    p = silence(0.75)
    p = poser(p, note(MI5, 0.45, 0.9), 0.0)
    p = poser(p, note(DO6, 0.55, 0.7), 0.1)
    s["juste"] = finir(p, -19, 0.75)

    # « À revoir » : neutre, jamais négatif. Une quinte ouverte (sol 4 + ré 5) de marimba, posée.
    p = silence(0.7)
    p = poser(p, note(SOL4, 0.6, 0.8, MARIMBA, attaque=0.02), 0.0)
    p = poser(p, note(RE5, 0.6, 0.5, MARIMBA, attaque=0.02), 0.0)
    s["a_revoir"] = finir(p, -22, 0.7)

    # Révéler : un petit arpège qui s'ouvre (do 5, mi 5, sol 5), léger.
    p = silence(0.8)
    for k, f in enumerate([DO5, MI5, SOL5]):
        p = poser(p, note(f, 0.5, 0.7 - 0.1 * k), 0.06 * k)
    s["reveler"] = finir(p, -21, 0.8)

    # Étoiles gagnées : trois scintillements de clochette (sol 5, do 6, mi 6), doux.
    p = silence(0.95)
    for k, f in enumerate([SOL5, DO6, MI6]):
        p = poser(p, note(f, 0.55, 0.75 - 0.12 * k), 0.11 * k)
    s["etoiles"] = finir(p, -20, 0.95)

    # Coffre : playChestSound() (do 5, mi 5, sol 5, do 6), en marimba.
    p = silence(1.0)
    for k, f in enumerate([DO5, MI5, SOL5]):
        p = poser(p, note(f, 0.3, 0.8, MARIMBA), 0.12 * k)
    p = poser(p, note(DO6, 0.6, 0.7, CLOCHETTE), 0.36)
    s["coffre"] = finir(p, -19, 1.0)

    # Niveau gagné : petite fanfare douce. do mi sol, la sol, puis l'accord do-mi-sol-do qui tient.
    p = silence(2.5)
    for debut, f in [(0.0, DO5), (0.16, MI5), (0.32, SOL5), (0.56, LA5), (0.72, SOL5)]:
        p = poser(p, note(f, 0.5, 0.8, CLOCHETTE), debut)
    for f, v in [(DO5, 0.55), (MI5, 0.45), (SOL5, 0.4), (DO6, 0.35)]:
        p = poser(p, note(f, 1.55, v, DOUX, attaque=0.03, extinction=0.36), 0.92)
    s["niveau"] = finir(p, -18, 2.5, reverb=0.3)

    # Ninja : une montée scintillante (sol 5 la 5 do 6 ré 6 mi 6) sur un do 5 tenu.
    p = silence(1.0)
    p = poser(p, note(DO5, 1.0, 0.45, DOUX, attaque=0.04, extinction=0.22), 0.0)
    for k, f in enumerate([SOL5, LA5, DO6, RE6, MI6]):
        p = poser(p, note(f, 0.45, 0.6), 0.07 * k)
    s["ninja"] = finir(p, -19, 1.0, reverb=0.3)

    # Entrer dans une maison : deux notes de bois qui montent (sol 4, do 5) ; sortir : qui descendent.
    p = silence(0.7)
    p = poser(p, note(SOL4, 0.4, 0.8, MARIMBA), 0.0)
    p = poser(p, note(DO5, 0.45, 0.7, MARIMBA), 0.12)
    s["entrer"] = finir(p, -22, 0.7)
    p = silence(0.7)
    p = poser(p, note(DO5, 0.4, 0.7, MARIMBA), 0.0)
    p = poser(p, note(SOL4, 0.45, 0.8, MARIMBA), 0.12)
    s["sortir"] = finir(p, -22, 0.7)

    # Saut (retour de l'enfant) : un petit « hop » de marimba, deux notes vives qui montent
    # (ré 5, sol 5), court et plus bas que les autres : on saute souvent.
    p = silence(0.4)
    p = poser(p, note(RE5, 0.25, 0.8, MARIMBA, attaque=0.016, extinction=0.05), 0.0)
    p = poser(p, note(SOL5, 0.3, 0.7, MARIMBA, attaque=0.016, extinction=0.06), 0.055)
    s["saut"] = finir(p, -26, 0.4, reverb=0.1)

    # Manger (retour iPad) : un tout petit « croc » feutré, deux souffles graves très courts
    # (comme une bouchée de biscuit) et un « tok » de marimba doux (sol 4), bas et bref.
    p = silence(0.32)
    p = poser(p, bruit_feutre(0.09, 1400, 0.9, graine=31, attaque=0.022, extinction=0.018, grave=0.4, f_grave=220), 0.0)
    p = poser(p, bruit_feutre(0.09, 1200, 0.7, graine=32, attaque=0.022, extinction=0.016, grave=0.3, f_grave=200), 0.065)
    p = poser(p, note(SOL4, 0.2, 0.35, MARIMBA, attaque=0.016, extinction=0.04), 0.03)
    s["croquer"] = finir(p, -27, 0.32, reverb=0.05)

    # Lampe (retour iPad) : un petit clic feutré puis une note de clochette douce qui s'ouvre (do 5, sol 5).
    p = silence(0.6)
    p = poser(p, bruit_feutre(0.05, 900, 0.25, graine=41, attaque=0.016, extinction=0.012, grave=0.5, f_grave=330), 0.0)
    p = poser(p, note(DO5, 0.5, 0.6, DOUX, attaque=0.02, extinction=0.12), 0.04)
    p = poser(p, note(SOL5, 0.45, 0.45, CLOCHETTE, attaque=0.02), 0.1)
    s["lampe"] = finir(p, -24, 0.6)

    # Minutes de jeu gagnées (fin d'une séance, 2 déc. 2026) : deux notes douces et rondes qui se
    # posent (sol 5 puis do 5, comme un « ding-dong » d'horloge feutré), plus bas que les étoiles.
    p = silence(0.9)
    p = poser(p, note(SOL5, 0.6, 0.7, DOUX, attaque=0.02, extinction=0.2), 0.0)
    p = poser(p, note(DO5, 0.7, 0.8, DOUX, attaque=0.02, extinction=0.24), 0.16)
    s["minutes"] = finir(p, -25, 0.9)

    # Bonbon (bonbonnière, 2 déc. 2026) : le couvercle de verre qu'on soulève, un petit « tinc » de
    # clochette très doux (mi 6) sur un souffle feutré, puis un sol 5 léger.
    p = silence(0.5)
    p = poser(p, bruit_feutre(0.05, 1600, 0.2, graine=51, attaque=0.012, extinction=0.01), 0.0)
    p = poser(p, note(MI6, 0.35, 0.55, CLOCHETTE, attaque=0.012), 0.02)
    p = poser(p, note(SOL5, 0.4, 0.4, DOUX, attaque=0.02), 0.1)
    s["bonbon"] = finir(p, -27, 0.5)

    # Plouf (lot 5, la mare) : entrer dans l'eau, un petit bond en nageant. Un « bloup » rond (une note
    # qui glisse vers le haut, comme une bulle), un souffle d'eau très feutré, puis une petite bulle
    # plus légère. Doux et bas : on l'entend souvent.
    p = silence(0.5)
    p = poser(p, bruit_feutre(0.22, 1300, 0.45, graine=61, attaque=0.02, extinction=0.06), 0.0)
    p = poser(p, glisse([(0, 260), (0.1, 560)], 0.9), 0.01)
    p = poser(p, glisse([(0, 420), (0.07, 760)], 0.4), 0.13)
    s["plouf"] = finir(p, -26, 0.5, reverb=0.12)

    # Animaux (lot 6) : des sons d'animaux très doux, jamais criards (on caresse souvent).
    # Ronron (chat) : un petit « mrrp » qui monte, puis un ronronnement grave, feutré, qui pulse.
    p = silence(1.0)
    p = poser(p, glisse([(0, 240), (0.12, 330)], 0.5, forme="triangle", attaque=0.03), 0.0)
    hasard = random.Random(71)
    n = int(0.85 * FREQ)
    souffle = passe_bas([hasard.gauss(0.0, 1.0) for _ in range(n)], 420, ordre=4)
    crete = max(abs(v) for v in souffle) + 1e-9
    ronron = []
    for i in range(n):
        t = i / FREQ
        pulse = 0.5 + 0.5 * math.sin(DEUX_PI * 24 * t)  # 24 battements par seconde
        env = montee(i, int(0.08 * FREQ)) * min(1.0, (0.85 - t) / 0.25)
        ronron.append(env * pulse * (0.55 * souffle[i] / crete + 0.45 * math.sin(DEUX_PI * 150 * t)))
    p = poser(p, ronron, 0.12)
    s["ronron"] = finir(p, -27, 1.0, reverb=0.08)

    # Ouaf (chien) : un « wouf » rond et bas qui descend, feutré, puis un plus petit.
    p = silence(0.6)
    for debut, volume, f0 in ((0.0, 1.0, 360), (0.24, 0.6, 400)):
        p = poser(p, glisse([(0, f0), (0.05, f0 * 1.08), (0.16, f0 * 0.62)], volume, forme="triangle", attaque=0.018), debut)
        p = poser(p, bruit_feutre(0.12, 900, 0.25 * volume, graine=72, attaque=0.015, extinction=0.04), debut)
    s["ouaf"] = finir(p, -26, 0.6, reverb=0.08)

    # Coin (canard) : deux « couin » doux et nasillards (triangle filtré), qui descendent un peu.
    p = silence(0.6)
    for debut, f0 in ((0.0, 560), (0.2, 520)):
        p = poser(p, glisse([(0, f0), (0.04, f0 * 1.05), (0.13, f0 * 0.86)], 0.8, forme="triangle", attaque=0.016), debut)
        p = poser(p, glisse([(0, f0 * 2), (0.04, f0 * 2.1), (0.13, f0 * 1.72)], 0.18, attaque=0.02), debut)
    s["coin"] = finir(p, -27, 0.6, reverb=0.1)

    # Piou (poule, poussin) : deux petits « piou » qui montent (jamais au-dessus de mi 6).
    p = silence(0.45)
    p = poser(p, glisse([(0, 880), (0.09, 1250)], 0.7, attaque=0.016), 0.0)
    p = poser(p, glisse([(0, 990), (0.08, 1300)], 0.5, attaque=0.016), 0.16)
    s["piou"] = finir(p, -29, 0.45, reverb=0.12)

    # Siffle (« Montagne agrandie » : la marmotte debout qui guette) : un petit sifflet doux qui monte puis
    # redescend un peu (sinus, jamais au-dessus de ré 6), puis un second plus court, très bas.
    p = silence(0.55)
    p = poser(p, glisse([(0, 1050), (0.08, 1180), (0.2, 1120)], 0.7, attaque=0.02), 0.0)
    p = poser(p, glisse([(0, 1080), (0.07, 1160), (0.13, 1100)], 0.45, attaque=0.02), 0.28)
    s["siffle"] = finir(p, -31, 0.55, reverb=0.15)

    # Caresse (lapin, hérisson, écureuil) : un petit froissement feutré et deux notes de clochette douces.
    p = silence(0.7)
    p = poser(p, bruit_feutre(0.25, 1100, 0.18, graine=73, attaque=0.05, extinction=0.08), 0.0)
    p = poser(p, note(MI5, 0.5, 0.55, DOUX, attaque=0.02, extinction=0.14), 0.04)
    p = poser(p, note(SOL5, 0.5, 0.45, CLOCHETTE, attaque=0.02), 0.16)
    s["caresse"] = finir(p, -27, 0.7)

    # La nuit (lot 7) : rien de grave ni de brusque, ce sont des monstres gentils.
    # Rire (un petit monstre) : « hi-hi-hi » tout léger, trois petites notes qui sautillent vers le haut
    # puis redescendent (triangle doux), très bas.
    p = silence(0.6)
    for k, (debut, f0) in enumerate(((0.0, SOL5), (0.11, LA5), (0.22, DO6), (0.34, LA5))):
        p = poser(p, glisse([(0, f0 * 0.94), (0.05, f0 * 1.04), (0.09, f0)], 0.7 - 0.08 * k, forme="triangle", attaque=0.022), debut)
    s["rire"] = finir(p, -30, 0.6, reverb=0.12)

    # Coucou (dire bonjour, trouvé au cache-cache) : « cou-cou » qui monte (mi 5, la 5), puis une
    # petite pluie d'étincelles de clochette (do 6, mi 6), doux.
    p = silence(0.9)
    p = poser(p, glisse([(0, MI5 * 0.97), (0.12, MI5)], 0.6, forme="triangle", attaque=0.02), 0.0)
    p = poser(p, glisse([(0, LA5 * 0.97), (0.14, LA5)], 0.6, forme="triangle", attaque=0.02), 0.17)
    for k, (debut, f) in enumerate(((0.36, DO6), (0.44, MI6), (0.52, SOL5), (0.6, DO6))):
        p = poser(p, note(f, 0.3, 0.32, CLOCHETTE, attaque=0.012), debut)
    s["coucou"] = finir(p, -27, 0.9)

    # Nuit (la nuit vient) : une petite berceuse qui descend, lente (sol 5, mi 5, ré 5, do 5).
    p = silence(1.0)
    for debut, f in ((0.0, SOL5), (0.2, MI5), (0.4, RE5), (0.6, DO5)):
        p = poser(p, note(f, 0.45, 0.55, CLOCHETTE, attaque=0.02), debut)
    s["nuit"] = finir(p, -26, 1.0)

    # Matin (le jour revient) : la même qui remonte, plus claire (do 5, mi 5, sol 5, do 6).
    p = silence(1.0)
    for debut, f in ((0.0, DO5), (0.16, MI5), (0.32, SOL5), (0.5, DO6)):
        p = poser(p, note(f, 0.45, 0.55, CLOCHETTE, attaque=0.02), debut)
    s["matin"] = finir(p, -26, 1.0)

    # Boing (lot 10, la piscine : le ballon de plage) : un « boing » rond et grave qui remonte un peu,
    # comme un ballon gonflé qu'on tape doucement, puis un tout petit rebond. Très doux : on l'entend à
    # chaque passe.
    p = silence(0.5)
    p = poser(p, glisse([(0, 190), (0.05, 300), (0.22, 250)], 0.9, forme="triangle", attaque=0.024), 0.0)
    p = poser(p, bruit_feutre(0.05, 700, 0.18, graine=81, attaque=0.024, extinction=0.03), 0.0)
    p = poser(p, glisse([(0, 260), (0.04, 330), (0.12, 300)], 0.35, forme="triangle", attaque=0.014), 0.24)
    s["boing"] = finir(p, -28, 0.5, reverb=0.08)

    # Feu (lot 11, la montagne : « Allumer le feu ») : un souffle doux qui gonfle (la flamme prend), un
    # petit grondement chaud dessous, puis s'éteint lentement ; aucune attaque sèche.
    p = bruit_feutre(1.0, 520, 1.0, graine=91, attaque=0.18, extinction=0.35, grave=0.35, f_grave=95)
    p = poser(p, glisse([(0, 150), (0.3, 210), (0.8, 180)], 0.18, forme="sinus", attaque=0.12), 0.05)
    s["feu"] = finir(p, -28, 1.0, reverb=0.1)

    # Crépitement (lot 11, le feu de camp) : une seconde qui boucle sans couture (Sons.jouer_boucle) :
    # un souffle grave très bas, fait d'un bruit filtré « circulaire » (filtré sur trois tours, on garde
    # celui du milieu : la fin rejoint le début), et quelques petits craquements de bois feutrés (attaque
    # de 3 ms au moins, rien d'aigu), loin des deux bouts. Joué tout doucement, plus fort près du feu.
    hasard = random.Random(1103)
    n = FREQ
    bruit = [hasard.gauss(0.0, 1.0) for _ in range(n)]
    lisse = passe_bas(bruit * 3, 260, ordre=4)[n:2 * n]
    crete_lisse = max(abs(v) for v in lisse) + 1e-9
    p = [0.35 * v / crete_lisse for v in lisse]
    for k in range(11):
        debut = 0.03 + hasard.random() * 0.88
        craque = bruit_feutre(0.03 + hasard.random() * 0.03, 900 + hasard.random() * 700, 0.5 + hasard.random() * 0.5,
                              graine=200 + k, attaque=0.003, extinction=0.012, grave=0.3, f_grave=180 + 40 * k)
        p = poser(p, craque, debut)
    p = passe_bas(p[:n] * 3, COUPURE, ordre=4)[n:2 * n]
    crete = max(abs(v) for v in p)
    s["crepite"] = [v * 10 ** (-30 / 20) / crete for v in p]

    # Pas : très feutrés, 4 variantes par surface. Herbe : souffle un peu plus clair ; bois : sourd.
    for k in range(4):
        p = bruit_feutre(0.16, 900 + 120 * k, 1.0, graine=10 + k, extinction=0.02)
        s["pas_herbe_%d" % (k + 1)] = finir(p, -34, 0.16, reverb=0.0)
        p = bruit_feutre(0.16, 420 + 40 * k, 0.8, graine=20 + k, extinction=0.016, grave=0.7, f_grave=140 + 12 * k)
        s["pas_bois_%d" % (k + 1)] = finir(p, -33, 0.16, reverb=0.05)
    return s


# --- Fichiers et mesures ------------------------------------------------------------------------

def ecrire(chemin, x):
    with wave.open(chemin, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(FREQ)
        f.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, round(v * 32767)))) for v in x))


def lire(chemin):
    with wave.open(chemin, "rb") as f:
        assert f.getnchannels() == 1 and f.getsampwidth() == 2 and f.getframerate() == FREQ, chemin
        octets = f.readframes(f.getnframes())
    return [v / 32767 for (v,) in struct.iter_unpack("<h", octets)]


def mesurer(x):
    crete = max(abs(v) for v in x)
    bord = int(0.005 * FREQ)
    m = {
        "duree": len(x) / FREQ,
        "crete_db": 20 * math.log10(crete) if crete > 0 else -120.0,
        "debut": abs(x[0]),
        "fin": abs(x[-1]),
        "saut_debut": max(abs(b - a) for a, b in zip(x[:bord], x[1:bord])),
        "saut_fin": max(abs(b - a) for a, b in zip(x[-bord:], x[-bord + 1:])),
        # Attaque : temps pour atteindre la moitié de la crête (8 ms au moins : pas de clic).
        "attaque": next(i for i, v in enumerate(x) if abs(v) >= crete / 2) / FREQ,
        # Queue : niveau efficace des 50 dernières ms, sous la crête (le son s'est éteint avant la fin).
        "queue_db": 10 * math.log10(sum(v * v for v in x[-int(0.05 * FREQ):]) / int(0.05 * FREQ) / crete ** 2 + 1e-12),
        "centroide": float("nan"),
        "aigus": float("nan"),
    }
    if np is not None:
        spectre = np.abs(np.fft.rfft(np.array(x))) ** 2
        f = np.fft.rfftfreq(len(x), 1 / FREQ)
        total = float(np.sum(spectre)) + 1e-20
        m["centroide"] = float(np.sum(f * spectre)) / total
        m["aigus"] = float(np.sum(spectre[f > COUPURE])) / total
    return m


def tableau(noms):
    lignes = ["%-12s %6s %8s %8s %9s %9s %8s %10s %7s" % (
        "son", "durée", "crête", "attaque", "saut déb", "saut fin", "queue", "centroïde", ">3kHz")]
    for nom in noms:
        m = mesurer(lire(os.path.join(DOSSIER, nom + ".wav")))
        lignes.append("%-12s %5.2fs %5.1fdB %6.1fms %9.5f %9.5f %5.0fdB %8.0fHz %6.2f%%" % (
            nom, m["duree"], m["crete_db"], 1000 * m["attaque"], m["saut_debut"], m["saut_fin"], m["queue_db"],
            m["centroide"], 100 * m["aigus"]))
    return "\n".join(lignes)


def main():
    os.makedirs(DOSSIER, exist_ok=True)
    if "--mesurer" not in sys.argv:
        for nom, x in sons().items():
            ecrire(os.path.join(DOSSIER, nom + ".wav"), x)
    noms = sorted(f[:-4] for f in os.listdir(DOSSIER) if f.endswith(".wav"))
    print(tableau(noms))


if __name__ == "__main__":
    main()
