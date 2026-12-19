#!/usr/bin/env python3
"""Icône MuscuApp : monogramme M géométrique noir/blanc/volt.

Deux montants blancs + pointe volt centrale, aucun texte, lisible en
petit. Générée en CI (aucun binaire versionné), même dessin que
LogoMuscu (Flutter) et drawable/ic_logo.xml (Android).
"""
import os

from PIL import Image, ImageDraw

BASE = os.path.join(
    os.path.dirname(os.path.abspath(__file__)),
    "..", "android", "app", "src", "main", "res")
TAILLES = [(48, "mipmap-mdpi"), (72, "mipmap-hdpi"), (96, "mipmap-xhdpi"),
           (144, "mipmap-xxhdpi"), (192, "mipmap-xxxhdpi")]
NOIR = (10, 10, 10)
BLANC = (255, 255, 255)
VOLT = (212, 255, 63)
# Coordonnées normalisées du monogramme (identiques partout).
MONTANT_G = [(0.06, 0.88), (0.06, 0.12), (0.27, 0.12), (0.27, 0.88)]
MONTANT_D = [(0.73, 0.88), (0.73, 0.12), (0.94, 0.12), (0.94, 0.88)]
POINTE = [(0.27, 0.12), (0.50, 0.54), (0.73, 0.12),
          (0.73, 0.36), (0.50, 0.78), (0.27, 0.36)]


def dessiner(taille):
    # Supersampling x8 pour des bords nets même en 48 px.
    ss = 8
    img = Image.new("RGB", (taille * ss, taille * ss), NOIR)
    d = ImageDraw.Draw(img)
    marge = 0.16  # zone de sécurité pour les masques launcher
    def pts(poly):
        return [((marge + x * (1 - 2 * marge)) * taille * ss,
                 (marge + y * (1 - 2 * marge)) * taille * ss)
                for x, y in poly]
    d.polygon(pts(MONTANT_G), fill=BLANC)
    d.polygon(pts(MONTANT_D), fill=BLANC)
    d.polygon(pts(POINTE), fill=VOLT)
    return img.resize((taille, taille), Image.LANCZOS)


for taille, dossier in TAILLES:
    sortie = os.path.join(BASE, dossier)
    os.makedirs(sortie, exist_ok=True)
    dessiner(taille).save(os.path.join(sortie, "ic_launcher.png"))
    print("icone", dossier)
