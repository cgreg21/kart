"""Désert de l'Oasis : reprend les hauteurs de tools/make_oasis.py et en fait un maillage léger, serré sous la route et sur les falaises,
large sur les dunes, en 24 morceaux que le jeu n'affiche que s'ils sont dans le champ. Usage : tools/blender/build.sh oasis_relief"""
import os
import sys

import bpy
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
X0, Z0, CELL, TRIANGLES, SIDE = -140.0, -160.0, 3.0, 52000, 200.0
sys.path.insert(0, os.path.join(ROOT, "tools"))
import re

bpy.ops.wm.read_factory_settings(use_empty=True)
image = bpy.data.images.load(os.path.join(ROOT, "assets", "decor", "oasis_hauteurs.png"))
image.colorspace_settings.name = "Non-Color"
wide, deep = image.size
pixels = np.empty(wide * deep * 4, np.float32)
image.pixels.foreach_get(pixels)
code = np.round(pixels.reshape(deep, wide, 4)[::-1] * 255)
h = (code[..., 0] * 256 + code[..., 1]) / 400 - 20
i, j = np.meshgrid(np.arange(wide), np.arange(deep))
points = np.stack([X0 + i * CELL, -(Z0 + j * CELL), h], -1).reshape(-1, 3)
a = (j[:-1, :-1] * wide + i[:-1, :-1]).ravel()
faces = np.stack([a, a + wide, a + wide + 1, a + 1], -1)
mesh = bpy.data.meshes.new("relief")
mesh.from_pydata(points, [], faces)
thing = bpy.data.objects.new("relief", mesh)
bpy.context.collection.objects.link(thing)
bpy.context.view_layer.objects.active = thing

# Sous la route et à ses abords, le maillage garde tous ses points : rien ne doit percer la chaussée.
text = open(os.path.join(ROOT, "tracks", "oasis", "oasis_axis.gd")).read()
knots = np.array([float(n) for n in re.search(r"= \[(.*)\]", text, re.S).group(1).replace("\n", " ").split(",") if n.strip()]).reshape(-1, 5)
away = np.full(len(points), 1e9)
for _, x, y, z, _ in knots:
    away = np.minimum(away, np.hypot(points[:, 0] - x, points[:, 1] + z))
group = thing.vertex_groups.new(name="libre")
for low, high, weight in ((17, 40, .45), (40, 90, .8), (90, 1e9, 1.0)):
    group.add(np.nonzero((away >= low) & (away < high))[0].tolist(), weight, "REPLACE")
light = thing.modifiers.new("allege", "DECIMATE")
light.ratio, light.vertex_group, light.vertex_group_factor = TRIANGLES / (2 * len(faces)), "libre", 1.0
bpy.ops.object.modifier_apply(modifier=light.name)
bpy.ops.object.modifier_apply(modifier=thing.modifiers.new("triangles", "TRIANGULATE").name)
print("RELIEF : %d triangles" % len(thing.data.polygons))
thing.vertex_groups.clear()

# Découpe : les morceaux gardent les mêmes sommets sur leurs bords, donc aucune fente.
polygons = thing.data.polygons
corners = np.empty(len(polygons) * 3, np.int64)
polygons.foreach_get("vertices", corners)
corners = corners.reshape(-1, 3)
place = np.empty(len(thing.data.vertices) * 3)
thing.data.vertices.foreach_get("co", place)
place = place.reshape(-1, 3)
middle = place[corners].mean(1)
tile = np.floor((middle[:, 0] - X0) / SIDE).astype(int) * 100 + np.floor((-middle[:, 1] - Z0) / SIDE).astype(int)
bpy.data.objects.remove(thing)
for key in np.unique(tile):
    here = corners[tile == key]
    used, renamed = np.unique(here, return_inverse=True)
    piece = bpy.data.meshes.new("relief_%d" % key)
    piece.from_pydata(place[used], [], renamed.reshape(-1, 3))
    piece.shade_smooth()
    bpy.context.collection.objects.link(bpy.data.objects.new(piece.name, piece))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "tools", "blender", "oasis_relief.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "decor", "oasis_relief.glb"), export_format="GLB", export_yup=True, export_materials="NONE", export_texcoords=False)
