"""Réunit les aperçus de l'atelier sur une planche : python3 planche.py <sortie.jpg> [modèles…], tous par défaut."""
import glob
import os
import sys

from PIL import Image, ImageDraw

DESK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "build", "maillage", "apercu")
names = sys.argv[2:] or sorted(os.path.basename(path)[:-4] for path in glob.glob(os.path.join(DESK, "*.png")))
SIDE, WIDE = 300, 6
sheet = Image.new("RGB", (SIDE * WIDE, SIDE * ((len(names) + WIDE - 1) // WIDE)))
for i, name in enumerate(names):
    shot = Image.open(os.path.join(DESK, name + ".png")).convert("RGB")
    half = min(shot.size) // 2
    x, y = shot.width // 2, shot.height // 2
    at = (i % WIDE * SIDE, i // WIDE * SIDE)
    sheet.paste(shot.crop((x - half, y - half, x + half, y + half)).resize((SIDE, SIDE)), at)
    ImageDraw.Draw(sheet).text((at[0] + 6, at[1] + 6), name, fill=(255, 220, 120))
sheet.save(sys.argv[1])
