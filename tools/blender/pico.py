"""Donne à Pico (retopologisé par retopo.py) son squelette et ses paupières.
Usage : tools/blender/build.sh pico_anime. Part de pico.blend ; `build.sh pico` refait tout. Les poses sont dans gameplay/race/pico_figure.gd.
Repère : celui de Blender, avant vers +Y, x > 0 à droite de Pico, origine au sol sous le crochet."""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import studio
from retopo import array, ramp

# Articulations du côté x > 0. L'autre côté s'appelle _G.
JOINTS = {"CORPS": (0, 0, 1.2), "TETE": (0, .05, 1.72), "BEC": (0, .40, 1.90), "QUEUE": (0, -.27, 1.12),
          "AILE_D": (.42, .06, 1.60), "NACELLE_D": (.70, -.22, 1.69), "PATTE_D": (.26, .10, .88)}
PARENTS = {"TETE": "CORPS", "BEC": "TETE", "QUEUE": "CORPS"}
# Œil : centre (x, z), demi-axes, et profondeur au-delà de laquelle c'est le bec.
EYE = dict(x=.208, z=2.005, wide=.112, high=.102, front=.47)
LIDS = 1024


def shares(p):
    """{os: poids de 0 à 1} de chaque point. Le modèle est d'un seul tenant : chaque pièce se fond dans le corps sur quelques centimètres."""
    x, y, z = p.T
    side = np.abs(x)
    nacelle = ramp(.60, .67, side) * (1 - ramp(-.02, .04, y)) * ramp(1.52, 1.58, z)
    collar = np.where(y < -.12, .06, 0)  # Derrière, la poignée du sac monte jusqu'au casque.
    head = ramp(1.69 + collar, 1.78 + collar, z) * (1 - nacelle) * (1 - ramp(.57, .60, side))
    beak = ramp(.40, .47, y) * (1 - ramp(1.87, 1.895, z)) * head
    sleeve = ramp(.36, .47, side) * ramp(1.26, 1.36, z) * ramp(-.08, .04, y)
    mitt = ramp(.22, .30, side) * ramp(.36, .43, y) * ramp(1.35, 1.41, z)
    arm = np.maximum(sleeve, mitt) * (1 - ramp(1.60, 1.69, z)) * (1 - nacelle)
    foot = (1 - ramp(.82, .90, z)) * ramp(.05, .10, side)  # Sans le bout de câble, au milieu.
    tail = (1 - ramp(-.38, -.29, y)) * (1 - ramp(1.16, 1.20, z)) * (1 - foot)
    out = {"TETE": head - beak, "BEC": beak, "QUEUE": tail}
    for name, part in (("AILE", arm), ("NACELLE", nacelle), ("PATTE", foot)):
        out[name + "_D"], out[name + "_G"] = part * (x > 0), part * (x < 0)
    out["CORPS"] = np.clip(1 - sum(out.values()), 0, 1)
    return out


def lids(low):
    """Texture des paupières : rouge, hauteur dans l'œil (0 en haut, 1 en bas) ; vert, 1 dans l'œil ; bleu, 1 pour l'œil droit. Le jeu la compare au clignement."""
    scene = bpy.context.scene
    scene.render.engine, scene.cycles.device, scene.cycles.samples = "CYCLES", "CPU", 1
    scene.render.bake.use_selected_to_active, scene.render.bake.margin = False, 4
    look = bpy.data.materials.new("place")
    look.use_nodes = True
    nodes, links = look.node_tree.nodes, look.node_tree.links
    nodes.clear()
    glow = nodes.new("ShaderNodeEmission")
    links.new(nodes.new("ShaderNodeNewGeometry").outputs["Position"], glow.inputs["Color"])
    links.new(glow.outputs["Emission"], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    slot = nodes.new("ShaderNodeTexImage")
    slot.image = bpy.data.images.new("place", LIDS, LIDS, float_buffer=True, is_data=True)
    nodes.active = slot
    before = list(low.data.materials)
    low.data.materials.clear()
    low.data.materials.append(look)
    studio.only(low)
    bpy.ops.object.bake(type="EMIT")
    pixels = np.empty(LIDS * LIDS * 4, np.float32)
    slot.image.pixels.foreach_get(pixels)
    place = pixels.reshape(LIDS, LIDS, 4)[:, :, :3]
    across, up = (np.abs(place[:, :, 0]) - EYE["x"]) / EYE["wide"], (place[:, :, 2] - EYE["z"]) / EYE["high"]
    inside = (1 - ramp(.92, 1.06, np.hypot(across, up))) * (place[:, :, 1] > .2) * (place[:, :, 1] < EYE["front"])
    print("paupières : %d pixels" % (inside > .5).sum(), flush=True)
    studio._save("pico_paupieres", np.stack([np.clip(.5 - up * .5, 0, 1), inside, (place[:, :, 0] > 0) * 1.0], -1))
    low.data.materials.clear()
    for material in before:
        low.data.materials.append(material)


def build():
    studio.clear()
    source = os.path.join(studio.ROOT, "tools", "blender", "pico.blend")
    twin = source.replace(".blend", "_copie.blend")  # Blender refuse d'importer depuis le fichier qu'il vient d'enregistrer.
    shutil.copyfile(source, twin)
    try:
        with bpy.data.libraries.load(twin) as (_, wanted):
            wanted.objects = ["pico", "pico_crochet"]
    finally:
        os.remove(twin)
    low, hook = wanted.objects
    for thing in (low, hook):
        bpy.context.collection.objects.link(thing)
    lids(low)
    yield "paupières"
    low.vertex_groups.clear()
    amounts = shares(array(low.data))
    joints, parents = {}, dict(PARENTS)
    for bone, at in JOINTS.items():
        joints[bone] = at
        if bone.endswith("_D"):
            joints[bone[:-1] + "G"] = (-at[0], at[1], at[2])
            parents[bone] = parents[bone[:-1] + "G"] = "CORPS"
    for bone in joints:
        group = low.vertex_groups.new(name=bone)
        for i in np.flatnonzero(amounts[bone] > .003):
            group.add([int(i)], float(amounts[bone][i]), "REPLACE")
        print("os %s : %d points" % (bone, (amounts[bone] > .5).sum()), flush=True)
    studio._rig(low, {b: np.array([x, z, -y], np.float32) for b, (x, y, z) in joints.items()}, parents)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=source.replace(".blend", "_anime.blend"), compress=True)
    studio._export("pico", list(bpy.context.collection.objects), True)
    yield "terminé : pico, articulé"


if __name__ == "__main__":
    studio.run(build())
