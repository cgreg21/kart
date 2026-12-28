"""Icône du jeu : Niko dans son K-01, fond transparent. blender --background --python tools/blender/icone.py -- sortie.png"""
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "..", "..", "assets", "karts")
TEAM = (0.78, 0.022, 0.016, 1)


def load(name):
    """Ajoute le modèle avec ses textures cuites et sa couleur d'équipe."""
    with bpy.data.libraries.load(os.path.join(HERE, name + ".blend")) as (source, wanted):
        wanted.objects = source.objects
    things = [thing for thing in wanted.objects if thing.type in ("MESH", "ARMATURE")]
    for thing in things:
        bpy.context.collection.objects.link(thing)
    mesh = next(thing for thing in things if thing.type == "MESH")
    material = bpy.data.materials.new(name + "_icone")
    material.use_nodes = True
    tree = material.node_tree
    shader = next(node for node in tree.nodes if node.type == "BSDF_PRINCIPLED")

    def texture(kind, data=True):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(os.path.join(ASSETS, "%s_%s.png" % (name, kind)))
        if data:
            node.image.colorspace_settings.name = "Non-Color"
        return node.outputs["Color"]

    def split(colour):
        node = tree.nodes.new("ShaderNodeSeparateColor")
        tree.links.new(colour, node.inputs[0])
        return node.outputs

    def mix(kind, factor, a, b):
        node = tree.nodes.new("ShaderNodeMix")
        node.data_type, node.blend_type = "RGBA", kind
        for slot, value in (("Factor", factor), ("A", a), ("B", b)):
            if hasattr(value, "links"):
                tree.links.new(value, node.inputs[slot])
            else:
                node.inputs[slot].default_value = value
        return node.outputs["Result"]
    layer = tree.nodes.new("ShaderNodeVertexColor")
    layer.layer_name = "equipe"
    tint = mix("MIX", split(layer.outputs["Color"])["Red"], TEAM, (1, 1, 1, 1))
    tree.links.new(mix("MULTIPLY", 1.0, texture("couleur", False), tint), shader.inputs["Base Color"])
    surface = split(texture("matiere"))
    tree.links.new(surface["Green"], shader.inputs["Roughness"])
    tree.links.new(surface["Blue"], shader.inputs["Metallic"])
    bumps = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(texture("relief"), bumps.inputs["Color"])
    tree.links.new(bumps.outputs[0], shader.inputs["Normal"])
    mesh.data.materials.clear()
    mesh.data.materials.append(material)
    return mesh


bpy.ops.wm.read_factory_settings(use_empty=True)
load("niko")
load("k01")
wheel = load("roue")
for x, y, radius, width in ((0.66, 0.76, 0.29, 0.27), (0.76, -0.64, 0.4, 0.42)):
    for side in (-1, 1):
        copy = wheel.copy()
        copy.location, copy.scale = (side * x, y, radius), (width, radius, radius)
        bpy.context.collection.objects.link(copy)
bpy.data.objects.remove(wheel)

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples, scene.cycles.use_denoising = 32, True
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.view_settings.view_transform = "Standard"
scene.world = bpy.data.worlds.new("ciel")
scene.world.use_nodes = True
sky = next(node for node in scene.world.node_tree.nodes if node.type == "BACKGROUND")
sky.inputs[0].default_value, sky.inputs[1].default_value = (0.95, 0.88, 0.8, 1), 0.8
for energy, turn in ((3.0, (-50, 0, -30)), (1.4, (-60, 0, 130))):
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy, sun.rotation_euler = energy, [math.radians(a) for a in turn]
    bpy.context.collection.objects.link(sun)
camera = bpy.data.objects.new("vue", bpy.data.cameras.new("vue"))
camera.data.lens, camera.location = 58, (-2.5, 4.9, 1.9)
camera.rotation_euler = (Vector((0.02, 0.1, 0.8)) - camera.location).to_track_quat("-Z", "Y").to_euler()
bpy.context.collection.objects.link(camera)
scene.camera = camera
scene.render.filepath = os.path.abspath(sys.argv[-1])
bpy.ops.render.render(write_still=True)
