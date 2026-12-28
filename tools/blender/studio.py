"""Atelier commun : pièces sculptées -> maillage léger, UV, textures cuites, squelette, GLB et .blend modifiable.
Repère des modèles : celui de Godot (Y vers le haut, avant vers -Z)."""
import os
import time
from concurrent.futures import ThreadPoolExecutor

import bpy
import numpy as np

import volumes as V

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, "assets", "karts")


def to_blender(p):
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)


def make(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(np.asarray(points)).tolist(), [], np.asarray(faces).tolist())
    mesh.update()
    mesh.shade_smooth()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(thing)
    return thing


def points_of(thing):
    p = np.empty(len(thing.data.vertices) * 3, np.float32)
    thing.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    return np.stack([p[:, 0], p[:, 2], -p[:, 1]], -1)


def only(*things):
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = things[-1]


class Part:
    """`paint(points)` -> couleur sRGB (N,3), rugosité, métal, lueur. `relief(points)` : hauteur (m) des détails fins.
    `team` : la pièce prend la couleur du pilote. `bones(points)` -> {os: poids}. `density` : finesse relative de la texture.
    `tucked` : pièce qui bouge contre une autre (yeux, paupières) : sans ombre cuite, elle ne garde pas de trace."""

    def __init__(self, name, shape, low, high, cell, triangles, paint, relief=None, team=False, bones=None, density=1.0, tucked=False):
        begin = time.time()
        points, faces = V.extract(shape, low, high, cell)
        self.name, self.team, self.bones, self.density, self.tucked = name, team, bones, density, tucked
        self.shape, self.paint, self.relief, self.cell = shape, paint, relief, cell
        self.low = make(name, points, faces)
        self.high = make(name + "_apercu", points, faces)  # Montré pendant la sculpture, sans rôle ensuite.
        colour = np.clip(np.broadcast_to(paint(points)[0], (len(points), 3)), 0, 1)
        layer = self.high.data.color_attributes.new("couleur", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.concatenate([(colour ** 2.2), np.ones((len(points), 1))], -1).astype(np.float32).ravel())
        ratio = triangles / len(faces)
        if ratio < 1:
            only(self.low)
            modifier = self.low.modifiers.new("alleger", "DECIMATE")
            modifier.ratio = ratio
            modifier.use_symmetry = False
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        # Normales de la vraie surface : le maillage léger garde le galbe du modèle fin.
        normals = to_blender(V.gradient(shape, points_of(self.low), cell * 0.5))
        self.low.data.shade_smooth()
        self.low.data.normals_split_custom_set_from_vertices(normals.tolist())
        print("%-12s %7d -> %5d triangles, %.1f s" % (name, len(faces), len(self.low.data.polygons), time.time() - begin), flush=True)

    def texels(self, p):
        """Peint des points proches de la surface : couleur, matière (lueur, rugosité, métal) et normale détaillée."""
        for _ in range(2):
            p = p - np.clip(self.shape(p), -0.006, 0.006)[:, None] * V.gradient(self.shape, p)
        colour, rough, metal, glow = self.paint(p)
        one = np.ones(len(p), np.float32)
        normal = V.gradient(self.shape, p, 0.0015)
        if self.relief is not None:
            slope = np.zeros_like(p)
            for a in range(3):
                step = np.zeros(3, np.float32)
                step[a] = 0.0008
                slope[:, a] = (self.relief(p + step) - self.relief(p - step)) / 0.0016
            normal = normal - (slope - (slope * normal).sum(-1)[:, None] * normal)
            normal /= V.length(normal)[:, None]
        return np.broadcast_to(colour, (len(p), 3)), np.stack([one * glow, one * rough, one * metal], -1), normal


def _probe(kind):
    """Matière qui affiche une grandeur géométrique : la cuisson la dépose dans l'atlas, texel par texel."""
    material = bpy.data.materials.new("sonde_" + kind)
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    if kind == "piece":
        source = tree.nodes.new("ShaderNodeAttribute")
        source.attribute_name = "piece"
        vector = source.outputs["Color"]
    elif kind == "tangente":
        source = tree.nodes.new("ShaderNodeTangent")
        source.direction_type = "UV_MAP"
        vector = source.outputs[0]
    else:
        source = tree.nodes.new("ShaderNodeNewGeometry")
        vector = source.outputs["Position" if kind == "position" else "Normal"]
    shift = tree.nodes.new("ShaderNodeVectorMath")  # Une émission négative serait perdue.
    shift.operation = "ADD"
    shift.inputs[1].default_value = (4, 4, 4)
    glow = tree.nodes.new("ShaderNodeEmission")
    out = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(vector, shift.inputs[0])
    tree.links.new(shift.outputs[0], glow.inputs["Color"])
    tree.links.new(glow.outputs[0], out.inputs[0])
    return material


def _image(name, size, fill):
    image = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.tile(np.array(fill + (1.0,), np.float32), size * size))
    return image


def _pixels(image):
    size = image.size[0]
    out = np.empty(size * size * 4, np.float32)
    image.pixels.foreach_get(out)
    return out.reshape(size, size, 4)[:, :, :3]


def _save(name, pixels):
    size = pixels.shape[0]
    image = bpy.data.images.new(name, size, size, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.concatenate([np.clip(pixels, 0, 1), np.ones((size, size, 1), np.float32)], -1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(FOLDER, name + ".png")
    image.file_format = "PNG"
    image.save()


def build(name, makers, size=1024, joints=None, parents=None, samples=24):
    """Sculpte, déplie, cuit et exporte. `joints` : {os: position}, dans l'ordre de KartDriver.Bone.
    Générateur : rend la main après chaque étape, pour que live.py la montre à l'écran."""
    os.makedirs(FOLDER, exist_ok=True)
    scene = bpy.context.scene
    parts = []
    for maker in makers:
        parts.append(maker())
        parts[-1].low.hide_set(True)
        yield "sculpture : " + parts[-1].name
    for part in parts:
        part.low.hide_set(False)
        part.high.hide_set(True)
    yield "maillage léger"
    lows = [part.low for part in parts]
    # Dépliage : chaque pièce est agrandie selon sa densité le temps du calcul.
    for part in parts:
        part.low.data.uv_layers.new(name="UVMap")
        part.low.scale = (part.density,) * 3
    only(*lows)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin_method="FRACTION", margin=3.0 / size, rotate=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    for part in parts:
        part.low.scale = (1, 1, 1)
    yield "dépliage UV"

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.use_clear = False
    scene.render.bake.margin = 6
    scene.render.bake.margin_type = "EXTEND"
    for i, part in enumerate(parts):
        part.high.hide_render = True
        layer = part.low.data.color_attributes.new("piece", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.tile(np.array([i + 1, 0, 0, 1], np.float32), len(part.low.data.vertices)))
    probes = {}
    for kind in ("piece", "position", "normale", "tangente"):
        material = _probe(kind)
        image = _image("sonde_" + kind, size, (0.0, 0.0, 0.0))
        slot = material.node_tree.nodes.new("ShaderNodeTexImage")
        slot.image = image
        material.node_tree.nodes.active = slot
        for low in lows:
            low.data.materials.clear()
            low.data.materials.append(material)
        only(*lows)
        bpy.ops.object.bake(type="EMIT")
        probes[kind] = _pixels(image).reshape(-1, 3) - 4
        yield "relevé : " + kind
    colour = np.full((size * size, 3), 0.5, np.float32)
    stuff = np.tile(np.array([0, 0.8, 0], np.float32), (size * size, 1))
    bumps = np.tile(np.array([0.5, 0.5, 1], np.float32), (size * size, 1))
    which = np.round(probes["piece"][:, 0]).astype(int)
    swap = lambda q: np.stack([q[:, 0], q[:, 2], -q[:, 1]], -1)
    for i, part in enumerate(parts):
        mine = np.flatnonzero(which == i + 1)

        def fill(some):
            colour[some], stuff[some], normal = part.texels(swap(probes["position"][some]))
            n, along = swap(probes["normale"][some]), swap(probes["tangente"][some])
            n /= V.length(n)[:, None]
            along -= (along * n).sum(-1)[:, None] * n
            along /= np.maximum(V.length(along), 1e-6)[:, None]
            local = np.stack([(normal * along).sum(-1), (normal * np.cross(n, along)).sum(-1), np.maximum((normal * n).sum(-1), 0.05)], -1)
            bumps[some] = local / V.length(local)[:, None] * 0.5 + 0.5
        with ThreadPoolExecutor(3) as pool:
            list(pool.map(fill, np.array_split(mine, len(mine) // 25000 + 1)))
        yield "peinture : " + part.name
    colour, stuff, bumps = [a.reshape(size, size, 3) for a in (colour, stuff, bumps)]
    target = bpy.data.materials.new("cuisson")
    target.use_nodes = True
    slot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = slot
    for low in lows:
        low.data.materials.clear()
        low.data.materials.append(target)
    # Ombres de contact, toutes pièces réunies.
    images = {"ombre": _image("cuit_ombre", size, (1.0, 1.0, 1.0))}
    slot.image = images["ombre"]
    scene.cycles.samples = samples
    scene.world = scene.world or bpy.data.worlds.new("monde")
    scene.world.light_settings.distance = 0.35
    for part in parts:
        part.low.hide_render = part.tucked
    only(*[part.low for part in parts if not part.tucked])
    bpy.ops.object.bake(type="AO")
    for part in parts:
        part.low.hide_render = False
    yield "cuisson : ombre"

    shade = _pixels(images["ombre"])
    glow = stuff[:, :, :1]
    # Une part de l'ombre va dans la couleur : elle reste visible en plein soleil.
    dark = 1 - (1 - shade) * 0.45 * (1 - glow)
    _save(name + "_couleur", colour * dark)
    _save(name + "_matiere", np.stack([shade[:, :, 0], stuff[:, :, 1], stuff[:, :, 2]], -1))
    _save(name + "_relief", bumps)
    if glow.max() > 0.1:
        _save(name + "_lueur", colour * glow)

    for part in parts:
        low = part.low
        # Rouge à 0 : la pièce prend la couleur du pilote (kart_sculpt.gdshader).
        low.data.color_attributes.remove(low.data.color_attributes["piece"])
        layer = low.data.color_attributes.new("equipe", "BYTE_COLOR", "POINT")
        layer.data.foreach_set("color", np.tile(np.array([0.0 if part.team else 1.0, 1, 1, 1], np.float32), len(low.data.vertices)))
        if joints:
            weights = part.bones(points_of(low))
            for bone in joints:
                group = low.vertex_groups.new(name=bone)
                if bone in weights:
                    amount = np.broadcast_to(weights[bone], len(low.data.vertices))
                    for i in np.flatnonzero(amount > 0.003):
                        group.add([int(i)], float(amount[i]), "REPLACE")
    look = bpy.data.materials.new(name)
    look.use_nodes = True
    shader = next(n for n in look.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shown = look.node_tree.nodes.new("ShaderNodeTexImage")
    shown.image = bpy.data.images.load(os.path.join(FOLDER, name + "_couleur.png"))
    look.node_tree.links.new(shown.outputs["Color"], shader.inputs["Base Color"])
    for low in lows:
        low.data.materials.clear()
        low.data.materials.append(look)
    only(*lows)
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.name = whole.data.name = name
    for part in parts:
        bpy.data.objects.remove(part.high)
    if joints:
        _rig(whole, joints, parents)
    print("%s : %d triangles, %d sommets" % (name, len(whole.data.polygons), len(whole.data.vertices)), flush=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "tools", "blender", name + ".blend"), compress=True)
    only(*[thing for thing in bpy.context.collection.objects])
    bpy.ops.export_scene.gltf(filepath=os.path.join(FOLDER, name + ".glb"), export_format="GLB", use_selection=True, export_yup=True,
            export_tangents=True, export_materials="NONE", export_vertex_color="NAME", export_vertex_color_name="equipe",
            export_active_vertex_color_when_no_material=True, export_all_vertex_colors=False,
            export_animations=False, export_skins=joints is not None)
    yield "terminé : " + name


def _rig(whole, joints, parents):
    data = bpy.data.armatures.new("squelette")
    rig = bpy.data.objects.new("squelette", data)
    bpy.context.collection.objects.link(rig)
    only(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, at in joints.items():
        edit = data.edit_bones.new(bone)
        edit.head = to_blender(np.array([at], np.float32))[0]
        edit.tail = edit.head + type(edit.head)((0, 0, 0.1))
        if parents.get(bone):
            edit.parent = data.edit_bones[parents[bone]]
    bpy.ops.object.mode_set(mode="OBJECT")
    if "LIDS" in joints:  # Yeux ouverts à l'écran ; l'export garde la pose de repos.
        lids = rig.pose.bones["LIDS"]
        lids.rotation_mode = "XYZ"
        lids.rotation_euler.x = 1.75
    whole.parent = rig
    whole.modifiers.new("squelette", "ARMATURE").object = rig


def clear():
    for thing in list(bpy.data.objects):
        bpy.data.objects.remove(thing)
    for store in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures):
        for block in list(store):
            store.remove(block)


def run(steps):
    """Sans fenêtre : enchaîne toutes les étapes."""
    clear()
    for step in steps:
        print("-", step, flush=True)
