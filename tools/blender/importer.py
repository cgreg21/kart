"""Réglages d'import Godot des textures de décor : compression GPU, mipmaps (versions réduites selon la distance), normal map pour _relief.
Usage : python3 tools/blender/importer.py, après un premier import par Godot, puis réimporter."""
import glob
import os
import re

FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "decor")
for path in glob.glob(os.path.join(FOLDER, "*.png.import")):
    text = open(path).read()
    if "_hauteurs" in path:  # Des nombres, pas une image : à lire tels quels.
        continue
    normal = "_relief" in path
    for key, value in {"compress/mode": 2, "compress/high_quality": "false", "compress/normal_map": 1 if normal else 2, "mipmaps/generate": "true", "detect_3d/compress_to": 0}.items():
        text = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), text)
    open(path, "w").write(text)
