#!/usr/bin/env python3
"""Icône MuscuApp : M volt sur noir, générée (aucun binaire versionné)."""
import os

from PIL import Image, ImageDraw, ImageFont

BASE = os.path.join(
    os.path.dirname(os.path.abspath(__file__)),
    "..", "android", "app", "src", "main", "res")
TAILLES = [(48, "mipmap-mdpi"), (72, "mipmap-hdpi"), (96, "mipmap-xhdpi"),
           (144, "mipmap-xxhdpi"), (192, "mipmap-xxxhdpi")]
POLICES = ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]

for taille, dossier in TAILLES:
    img = Image.new("RGB", (taille, taille), (10, 10, 10))
    d = ImageDraw.Draw(img)
    police = ImageFont.load_default()
    for chemin in POLICES:
        if os.path.exists(chemin):
            police = ImageFont.truetype(chemin, int(taille * 0.62))
            break
    d.text((taille / 2, taille / 2), "M", font=police,
           fill=(212, 255, 63), anchor="mm")
    d.rectangle([taille * 0.18, taille * 0.84, taille * 0.82, taille * 0.89],
                fill=(212, 255, 63))
    sortie = os.path.join(BASE, dossier)
    os.makedirs(sortie, exist_ok=True)
    img.save(os.path.join(sortie, "ic_launcher.png"))
    print("icone", dossier)
