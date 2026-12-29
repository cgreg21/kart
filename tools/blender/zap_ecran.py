"""Écran du casque de Zap : fine plaque bombée posée sur le visage, UV de 0 à 1. Animée par kart_screen.gdshader."""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
import volumes as V
import zap

COLUMNS, ROWS = 10, 6
LOW, HIGH = (-.2, -.176), (.2, .076)   # Autour du centre de la tête.


def build():
    points, uvs = [], []
    for j in range(ROWS + 1):
        for i in range(COLUMNS + 1):
            u, w = i / COLUMNS, j / ROWS
            points.append(zap.H + V.v(LOW[0] + (HIGH[0] - LOW[0]) * u, LOW[1] + (HIGH[1] - LOW[1]) * w, -.2))
            uvs.append((1 - u, w))   # Vu de face, la droite de l'image est vers -X.
    points = np.array(points, V.F)
    surface = lambda p: zap.skull(p) + .012
    for _ in range(40):              # Glisse chaque point en profondeur jusqu'à la vitre.
        points[:, 2] += surface(points)
    assert np.abs(surface(points)).max() < .001, "un coin de l'écran dépasse du casque"
    faces = []
    for j in range(ROWS):
        for i in range(COLUMNS):
            a = j * (COLUMNS + 1) + i
            b = a + COLUMNS + 1
            faces += [(a, b, a + 1), (a + 1, b, b + 1)]
    thing = studio.make("zap_ecran", points, faces)
    layer = thing.data.uv_layers.new(name="UVMap")
    for loop in thing.data.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    thing.data.normals_split_custom_set_from_vertices(studio.to_blender(V.gradient(surface, points)).tolist())
    yield "écran"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(studio.ROOT, "tools", "blender", "zap_ecran.blend"), compress=True)
    studio.only(thing)
    bpy.ops.export_scene.gltf(filepath=os.path.join(studio.FOLDER, "zap_ecran.glb"), export_format="GLB", use_selection=True, export_yup=True,
                              export_materials="NONE", export_animations=False)
    yield "terminé : zap_ecran"


if __name__ == "__main__":
    studio.run(build())
