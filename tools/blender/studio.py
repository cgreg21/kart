"""Atelier commun : pièces sculptées -> maillage léger, UV, textures cuites, squelette, GLB et .blend modifiable.
Repère des modèles : celui de Godot (Y vers le haut, avant vers -Z)."""
import mmap
import os
import time
from concurrent.futures import ThreadPoolExecutor

import bpy
import numpy as np

import rangement
import volumes as V

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, "assets", "karts")
SHADOW = (.45, .45, .45)  # Part de l'ombre cuite mêlée à chaque couleur ; les décors la teintent (maconnerie.py).


def to_blender(p):
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)


def make(name, points, faces, as_is=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(np.asarray(points)).tolist(), [], faces if as_is else np.asarray(faces).tolist())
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
    sun = .07    # Part de clarté en plus sur le dessus, en moins dessous.
    edge = 0.0   # Largeur des arêtes éclaircies et des creux assombris, comme peints à la main. 0 : aucun.
    snaps = 2    # Pas de 6 mm pour ramener un point du maillage léger sur la vraie surface.

    """`paint(points)` -> couleur sRGB (N,3), rugosité, métal, lueur. `relief(points)` : hauteur (m) des détails fins.
    `team` : la pièce prend la couleur du pilote ; ou bien `team(points)` -> 0 à 1, peint dans la texture. `bones(points)` -> {os: poids}. `density` : finesse relative de la texture.
    `tucked` : pièce qui bouge contre une autre (yeux, paupières) : sans ombre cuite, elle ne garde pas de trace."""

    def __init__(self, name, shape, low, high, cell, triangles, paint, relief=None, team=False, bones=None, density=1.0, tucked=False):
        begin = time.time()
        points, faces = V.extract(shape, low, high, cell)
        self.mask, team = (team, False) if callable(team) else (None, team)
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
        for _ in range(self.snaps):  # Seuls les points encore loin de la surface continuent.
            off = np.asarray(self.shape(p), np.float32)
            todo = np.flatnonzero(np.abs(off) > 2e-5)
            if len(todo) == 0:
                break
            some = p[todo]
            p = p.copy()
            p[todo] = some - np.clip(off[todo], -0.006, 0.006)[:, None] * V.gradient(self.shape, some)
        colour, rough, metal, glow = self.paint(p)
        one = np.ones(len(p), np.float32)
        normal = V.gradient(self.shape, p, 0.0015)
        if self.edge:
            colour = self._drawn(p, normal, np.broadcast_to(colour, (len(p), 3)))
        if self.relief is not None:  # La pente ne compte que dans le plan de la surface : deux directions suffisent.
            aside = np.cross(normal, np.where(np.abs(normal[:, :1]) < .7, np.float32([[1, 0, 0]]), np.float32([[0, 1, 0]])))
            aside = (aside / np.maximum(V.length(aside), 1e-6)[:, None]).astype(np.float32)
            up = np.cross(normal, aside).astype(np.float32)
            slope = sum(d * ((self.relief(p + d * 0.0008) - self.relief(p - d * 0.0008)) / 0.0016)[:, None] for d in (aside, up))
            normal = normal - slope
            normal /= V.length(normal)[:, None]
        shared = one if self.mask is None else 1 - .5 * np.clip(self.mask(p), 0, 1)  # Alpha : 0,5 à la couleur du pilote.
        return np.concatenate([np.broadcast_to(colour, (len(p), 3)), shared[:, None]], -1), np.stack([one * glow, one * rough, one * metal], -1), normal


    def _drawn(self, p, normal, colour):
        """Volume souligné : arêtes saillantes plus claires, creux plus profonds et plus chauds, dessus un peu plus lumineux que le dessous."""
        ridge = V.smoothstep(.15, 1, 1 + self.shape(p - normal * self.edge) / self.edge)[:, None]
        hollow = V.smoothstep(.15, 1, 1 - self.shape(p + normal * self.edge) / self.edge)[:, None]
        colour = colour + (np.clip(colour * 1.22 + .09, 0, 1) - colour) * ridge * .6
        colour = colour * (1 - hollow * np.array((.3, .42, .34), np.float32))
        return (colour * (1 - .7 * self.sun + self.sun * normal[:, 1:2])).astype(np.float32)


class Retopo(Part):
    """Pièce dont le maillage vient d'une Cage (cages.py) au lieu d'être décimé. `mirrored` : la cage ne décrit que le côté x > 0 ;
    l'autre moitié est ajoutée après la cuisson et partage la même zone de texture."""
    snaps = 5

    def __init__(self, name, shape, cage, paint, relief=None, team=False, bones=None, density=1.0, mirrored=False):
        self.mask, team = (team, False) if callable(team) else (None, team)
        self.name, self.team, self.bones, self.density, self.tucked = name, team, bones, density, False
        self.shape, self.paint, self.relief, self.mirrored = shape, paint, relief, mirrored
        cage.outward()
        for face in cage.faces:
            a = cage.points[list(face)]
            size = np.linalg.norm(np.cross(a[1] - a[0], a[2] - a[0])) + np.linalg.norm(np.cross(a[2] - a[0], a[-1] - a[0]))
            assert size > 1e-6, "%s : face nulle en %s" % (name, a.round(3).tolist())
        self.low = self.high = self._object(name, cage)
        edges = {tuple(sorted(edge.vertices)): edge for edge in self.low.data.edges}
        for seam in cage.seams:
            if seam in edges:
                edges[seam].use_seam = True
        layer = self.low.data.color_attributes.new("couleur", "FLOAT_COLOR", "POINT")
        colour = np.clip(np.broadcast_to(paint(cage.points)[0], (len(cage.points), 3)), 0, 1)
        layer.data.foreach_set("color", np.concatenate([colour ** 2.2, np.ones((len(colour), 1))], -1).astype(np.float32).ravel())
        self.twin = self._object(name + "_miroir", cage.flipped()) if mirrored else None
        sizes = [len(f) for f in cage.faces]
        print("%-12s %5d quads, %3d triangles%s" % (name, sizes.count(4), sizes.count(3), " (x 2)" if mirrored else ""), flush=True)

    @staticmethod
    def _object(name, cage):
        thing = make(name, cage.points, cage.faces, as_is=True)
        thing.data.normals_split_custom_set_from_vertices(to_blender(cage.normals).tolist())
        return thing


def _survey(parts, size):
    """Ce que montre chaque point de la texture : pièce (0 : rien), position, normale et tangente, dans le repère de Blender."""
    piece = np.zeros((size, size), np.int32)
    values = np.zeros((size, size, 9), np.float32)
    for number, part in enumerate(parts):
        mesh = part.low.data
        mesh.calc_loop_triangles()
        mesh.calc_tangents(uvmap="UVMap")
        count = len(mesh.loops)
        uv, normal, tangent = np.empty(count * 2, np.float32), np.empty(count * 3, np.float32), np.empty(count * 3, np.float32)
        at, corner = np.empty(len(mesh.vertices) * 3, np.float32), np.empty(count, np.int32)
        mesh.uv_layers[0].data.foreach_get("uv", uv)
        mesh.loops.foreach_get("normal", normal)
        mesh.loops.foreach_get("tangent", tangent)
        mesh.loops.foreach_get("vertex_index", corner)
        mesh.vertices.foreach_get("co", at)
        triangles = np.empty(len(mesh.loop_triangles) * 3, np.int32)
        mesh.loop_triangles.foreach_get("loops", triangles)
        mesh.free_tangents()
        known = np.concatenate([at.reshape(-1, 3)[corner], normal.reshape(-1, 3), tangent.reshape(-1, 3)], -1)
        uv = uv.reshape(-1, 2) * size - .5
        for t in triangles.reshape(-1, 3):
            a, b, c = uv[t]
            low = np.maximum(np.ceil(np.minimum(np.minimum(a, b), c) - 1e-3), 0).astype(int)
            high = np.minimum(np.floor(np.maximum(np.maximum(a, b), c) + 1e-3), size - 1).astype(int)
            area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if abs(area) < 1e-9 or (high < low).any():
                continue
            x, y = np.arange(low[0], high[0] + 1)[None], np.arange(low[1], high[1] + 1)[:, None]
            v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
            w = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
            rows, columns = np.nonzero((v >= -1e-3) & (w >= -1e-3) & (v + w <= 1.001))
            v, w = v[rows, columns][:, None], w[rows, columns][:, None]
            rows, columns = rows + low[1], columns + low[0]
            piece[rows, columns] = number + 1
            values[rows, columns] = known[t[0]] * (1 - v - w) + known[t[1]] * v + known[t[2]] * w
    # Marge : chaque point vide proche d'un morceau reprend le point peint le plus proche.
    source = np.where(piece > 0, np.arange(size * size).reshape(size, size), -1)
    for _ in range(6):
        for shift, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            source = np.where(source < 0, np.roll(source, shift, axis), source)
    source = np.where(source < 0, np.arange(size * size).reshape(size, size), source).ravel()
    values = values.reshape(-1, 9)
    return piece.ravel(), values[:, :3], values[:, 3:6], values[:, 6:], source


def _shared(size, fill):
    """Tableau que les processus de _spread remplissent ensemble."""
    out = np.frombuffer(mmap.mmap(-1, size * len(fill) * 4), np.float32).reshape(size, len(fill))
    out[:] = np.array(fill, np.float32)
    return out


def _gathered(items, places):
    """Range des points par voisinage (courbe de Morton) : chaque paquet reste dans un petit volume."""
    if len(items) < 4000:
        return items
    q = places[items]
    q = ((q - q.min(0)) / max(float((q.max(0) - q.min(0)).max()), 1e-6) * 63.99).astype(np.int64)
    code = sum(((q[:, a] >> bit) & 1) << (3 * bit + a) for bit in range(6) for a in range(3))
    return items[np.argsort(code, kind="stable")]


def _spread(work, items):
    """Applique `work` à des tranches de `items`, un processus par cœur : des fils se gêneraient, Python n'en calcule qu'un à la fois."""
    cores = os.cpu_count() or 4
    slices = np.array_split(items, max(len(items) // 4000, cores))  # Petits paquets : ils tiennent dans le cache du processeur.
    if not hasattr(os, "fork"):
        with ThreadPoolExecutor(cores) as pool:
            list(pool.map(work, slices))
        return
    children = []
    for core in range(cores):
        child = os.fork()
        if child == 0:  # Ne touche ni à Blender ni à l'écran : du calcul, puis sortie immédiate.
            status = 1
            try:
                for some in slices[core::cores]:
                    work(some)
                status = 0
            finally:
                os._exit(status)
        children.append(child)
    failed = [child for child in children if os.waitpid(child, 0)[1] != 0]
    if failed:  # Refait ici, pour voir l'erreur.
        for some in slices:
            work(some)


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
    image = bpy.data.images.new(name, size, size, alpha=pixels.shape[2] == 4)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.concatenate([np.clip(pixels, 0, 1), np.ones((size, size, 4 - pixels.shape[2]), np.float32)], -1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(FOLDER, name + ".png")
    image.file_format = "PNG"
    image.save()


def _smooth(pixels, times):
    """Agrandit une image `times` fois, en fondu."""
    if times == 1:
        return pixels
    size = pixels.shape[0] * times
    at = np.clip((np.arange(size) + .5) / times - .5, 0, pixels.shape[0] - 1)
    low = np.floor(at).astype(int)
    high, part = np.minimum(low + 1, pixels.shape[0] - 1), (at - low).astype(np.float32)
    rows = pixels[low] * (1 - part)[:, None, None] + pixels[high] * part[:, None, None]
    return rows[:, low] * (1 - part)[None, :, None] + rows[:, high] * part[None, :, None]


def build(name, makers, size=1024, joints=None, parents=None, samples=24, levels=()):
    """Sculpte, déplie, cuit et exporte. `joints` : {os: position}, dans l'ordre de KartDriver.Bone.
    `levels` : versions allégées pour l'affichage de loin, en part de triangles gardés ; mêmes textures, fichiers <nom>_loin1.glb…
    Générateur : rend la main après chaque étape, pour que live.py la montre à l'écran."""
    os.makedirs(FOLDER, exist_ok=True)
    scene = bpy.context.scene
    parts = []
    for maker in makers:
        parts.append(maker())
        if parts[-1].low is not parts[-1].high:
            parts[-1].low.hide_set(True)
        yield "sculpture : " + parts[-1].name
    for part in parts:
        part.high.hide_set(True)
        part.low.hide_set(False)
    yield "maillage léger"
    lows = [part.low for part in parts]
    # Dépliage : chaque pièce est agrandie selon sa densité le temps du calcul.
    for part in parts:
        part.low.data.uv_layers.new(name="UVMap")
        part.low.scale = (part.density,) * 3
    only(*lows)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    if all(isinstance(part, Retopo) for part in parts):  # Coutures posées par les cages.
        bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.0)
    else:
        bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for part in parts:
        part.low.scale = (1, 1, 1)
    used = rangement.pack([low.data for low in lows], size)
    print("texture occupée à %d %%" % round(used * 100), flush=True)
    assert used > .3, "dépliage raté"
    yield "dépliage UV"

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.use_clear = False
    scene.render.bake.margin = 6
    scene.render.bake.margin_type = "EXTEND"
    for part in parts:
        part.high.hide_render = part.high is not part.low
    which, places, normals, tangents, source = _survey(parts, size)
    yield "relevé"
    colour, stuff, bumps = _shared(size * size, (0.5, 0.5, 0.5, 1)), _shared(size * size, (0, 0.8, 0)), _shared(size * size, (0.5, 0.5, 1))
    swap = lambda q: np.stack([q[:, 0], q[:, 2], -q[:, 1]], -1)
    for i, part in enumerate(parts):
        mine = _gathered(np.flatnonzero(which == i + 1), places)

        def fill(some):
            colour[some], stuff[some], normal = part.texels(swap(places[some]))
            n, along = swap(normals[some]), swap(tangents[some])
            n /= V.length(n)[:, None]
            along -= (along * n).sum(-1)[:, None] * n
            along /= np.maximum(V.length(along), 1e-6)[:, None]
            lost = ~((normal * n).sum(-1) > .05)  # Surface cachée ou sans pente nette : la normale du maillage.
            normal = np.where(lost[:, None], n, normal)
            local = np.stack([(normal * along).sum(-1), (normal * np.cross(n, along)).sum(-1), np.maximum((normal * n).sum(-1), 0.05)], -1)
            bumps[some] = local / V.length(local)[:, None] * 0.5 + 0.5
        _spread(fill, mine)
        yield "peinture : " + part.name
    colour, stuff, bumps = [a[source].reshape(size, size, -1) for a in (colour, stuff, bumps)]
    colour, shared = colour[:, :, :3], colour[:, :, 3:]
    target = bpy.data.materials.new("cuisson")
    target.use_nodes = True
    slot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = slot
    for low in lows:
        low.data.materials.clear()
        low.data.materials.append(target)
    # Ombres de contact, toutes pièces réunies.
    coarse = 2 if size >= 1024 else 1  # L'ombre est douce : à demi-taille, elle coûte quatre fois moins.
    slot.image = _image("cuit_ombre", size // coarse, (1.0, 1.0, 1.0))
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

    shade = _smooth(_pixels(slot.image), coarse).reshape(-1, 3)[source].reshape(size, size, 3)
    glow = stuff[:, :, :1]
    # Une part de l'ombre va dans la couleur : elle reste visible en plein soleil.
    dark = 1 - (1 - shade) * np.array(SHADOW, np.float32) * (1 - glow)
    masked = any(part.mask for part in parts)
    _save(name + "_couleur", np.concatenate([colour * dark, shared], -1) if masked else colour * dark)
    _save(name + "_matiere", np.stack([shade[:, :, 0], stuff[:, :, 1], stuff[:, :, 2]], -1))
    _save(name + "_relief", bumps)
    if glow.max() > 0.1:
        _save(name + "_lueur", colour * glow)

    for part in parts:
        if getattr(part, "mirrored", False):
            _reflect(part)
    lows = [low for part in parts for low in [part.low, getattr(part, "twin", None)] if low]
    for part, low in [(part, low) for part in parts for low in [part.low, getattr(part, "twin", None)] if low]:
        # Rouge à 0 : la pièce prend la couleur du pilote (kart_sculpt.gdshader).
        for old in list(low.data.color_attributes):
            low.data.color_attributes.remove(old)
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
    shown.image.alpha_mode = "CHANNEL_PACKED"
    look.node_tree.links.new(shown.outputs["Color"], shader.inputs["Base Color"])
    for low in lows:
        low.data.materials.clear()
        low.data.materials.append(look)
    only(*lows)
    bpy.ops.object.join()
    whole = bpy.context.view_layer.objects.active
    whole.name = whole.data.name = name
    for part in parts:
        if isinstance(part, Part) and not isinstance(part, Retopo):
            bpy.data.objects.remove(part.high)
    if joints:
        _rig(whole, joints, parents)
    whole.data.calc_loop_triangles()
    print("%s : %d triangles, %d sommets" % (name, len(whole.data.loop_triangles), len(whole.data.vertices)), flush=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "tools", "blender", name + ".blend"), compress=True)
    _export(name, list(bpy.context.collection.objects), joints is not None)
    for rank, share in enumerate(levels):
        far = _lighter(whole, "%s_loin%d" % (name, rank + 1), share)
        whole.hide_set(True)
        _export(far.name, [far], False)
        yield "version de loin %d : %d triangles" % (rank + 1, len(far.data.loop_triangles))
        whole.hide_set(False)
        bpy.data.objects.remove(far)
    yield "terminé : " + name


def _export(name, things, skins):
    only(*things)
    bpy.ops.export_scene.gltf(filepath=os.path.join(FOLDER, name + ".glb"), export_format="GLB", use_selection=True, export_yup=True,
            export_tangents=True, export_materials="NONE", export_vertex_color="NAME", export_vertex_color_name="equipe",
            export_active_vertex_color_when_no_material=True, export_all_vertex_colors=False,
            export_animations=False, export_skins=skins)


def _lighter(whole, name, share):
    """Copie à moins de triangles, dépliée comme l'original et avec ses normales : les textures cuites servent à toutes les versions."""
    far = whole.copy()
    far.data = whole.data.copy()
    far.name = far.data.name = name
    bpy.context.collection.objects.link(far)
    only(far)
    before = len(whole.data.loop_triangles)
    flat = far.modifiers.new("plans", "DECIMATE")  # D'abord les arêtes inutiles à la forme.
    flat.decimate_type = "DISSOLVE"
    flat.angle_limit = 0.03 if share > 0.3 else 0.12
    flat.delimit = {"SEAM", "UV", "SHARP"}
    bpy.ops.object.modifier_apply(modifier=flat.name)
    far.data.calc_loop_triangles()
    if len(far.data.loop_triangles) > before * share:
        less = far.modifiers.new("alleger", "DECIMATE")
        less.ratio = before * share / len(far.data.loop_triangles)
        bpy.ops.object.modifier_apply(modifier=less.name)
    shade = far.modifiers.new("normales", "DATA_TRANSFER")
    shade.object = whole
    shade.use_loop_data = True
    shade.data_types_loops = {"CUSTOM_NORMAL"}
    shade.loop_mapping = "POLYINTERP_NEAREST"
    bpy.ops.object.modifier_apply(modifier=shade.name)
    cut = far.modifiers.new("triangles", "TRIANGULATE")  # Les tangentes n'acceptent que triangles et quads.
    cut.keep_custom_normals = True
    bpy.ops.object.modifier_apply(modifier=cut.name)
    far.data.calc_loop_triangles()
    return far


def _reflect(part):
    """Donne à la moitié symétrique les coordonnées de texture de l'original."""
    source, target = part.low.data.uv_layers[0].data, part.twin.data.uv_layers.new(name="UVMap").data
    for mine, other in zip(part.low.data.polygons, part.twin.data.polygons):
        uv = {part.low.data.loops[i].vertex_index: source[i].uv.copy() for i in mine.loop_indices}
        for i in other.loop_indices:
            target[i].uv = uv[part.twin.data.loops[i].vertex_index]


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
