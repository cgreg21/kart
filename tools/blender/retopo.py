"""Retopologie des modèles déposés en 60 000 triangles (tools/blender/sources/magic3d-model-*.glb) : maillage de quads, UV, textures cuites au format des karts.
Usage : tools/blender/build.sh kart_fusee [pilote_lapine…]. La forme d'origine sert de modèle détaillé, elle n'est pas modifiée.
Repère : celui de Blender, avant vers +Y (donc -Z dans Godot), origine au sol."""
import glob
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

import rangement
import studio

# source : fin du nom de fichier. turn : degrés pour mettre l'avant vers +Y. size : (axe, mètres).
# finer : zones à resserrer (x, y, z, rayon, gain), en mètres ; x > 0, l'autre côté suit.
# hard : carrosserie anguleuse, réduite en gardant ses arêtes plutôt que refaite par QuadriFlow. sharp : zone de texture plus fine (x, y, z, rayon, gain).
# shell : couleurs de la caisse là où elle touche les roues, pour ne pas partir avec elles. face : (z, rayon) de zones du visage à resserrer ; les mains suivent.
# grab : portée de la découpe des roues, en rayons ; plus large pour des pneus à crampons ou ovales.
# islands : la jante est posée dans le pneu sans y être soudée.
# hub : part du rayon où tout appartient à la roue, quelle que soit sa couleur.
# spokes : jante ajourée ; part des angles laissée derrière le profil, pour qu'il suive les rayons et non le vide.
# hook : (y, z haut, z bas) du câble de treuil, en mètres ; ce qui pend dessous devient un objet à part et le câble disparaît, le jeu le redessine.
# wheels : (y, z, rayon, flanc intérieur) et helm : (y, z, axe y, axe z[, rayon]) du volant, dans les unités de la source, avant vers +Y.
MODELS = {
    "kart_fusee": dict(source="d52c14bd3fe6", turn=-90, size=(1, 2.7), quads=4200, wheels=[(.483, -.277, .2165, .305), (-.560, -.275, .2165, .285)],
                       helm=(.093, .12, -.794, .61), look="kart", team=(.96, .43, .34), finer=[(0, -.50, 1.0, .22, 1.5), (.45, .69, .62, .16, 1.4), (0, 1.25, .26, .24, 1.4)]),
    "kart_vague": dict(source="06cd2956c0d8", turn=-90, size=(1, 2.7), quads=3600, wheels=[(.493, -.216, .195, .262), (-.531, -.171, .2475, .255)],
                       helm=(.169, .162, -.83, .56), look="kart", team=(.82, .19, .12), wheel=1, finer=[(0, -1.3, .70, .17, 1.8), (0, 1.27, .28, .24, 1.45)]),
    "pilote_lapine": dict(source="dc0ddcb3fa09", turn=180, size=(2, 1.75), quads=4600, tries=8, finer=[(0, .09, 1.33, .28, 1.45), (.40, 0, .77, .10, 1.7)], look="tissu"),
    "pilote_chat": dict(source="9e0287a96755", turn=180, size=(2, 1.75), quads=6000, finer=[(0, .26, 1.3, .36, 1.3), (.61, .30, .98, .10, 1.6), (.215, .33, 1.527, .075, 2.0), (.2, .06, 1.52, .06, 1.8)], look="tissu", mirrored=False),
    "kart_eclair": dict(source="682d39130d99", turn=-90, size=(1, 2.7), quads=6000, wheels=[(.4214, -.263, .195, .330), (-.6534, -.2274, .2445, .315)],
                        helm=(.136, .109, -.768, .643), look="kart", team=(.42, .21, .68), hard=True),
    "pico": dict(source="622c80338234", turn=180, size=(2, 2.7), quads=7500, hook=(.578, .86, .59), look="tissu", hard=True, sharp=(0, .35, 2.0, .42, 1.5), mirrored=False, texture=2048),
    "pilote_robot": dict(source="9f6aafec1cb8", turn=180, size=(2, 1.75), quads=5500, look="robot", team=(.42, .21, .68), hard=True, sharp=(0, .26, 1.22, .32, 1.6), mirrored=False),
    "kart_buggy": dict(source="965560dafa5b", turn=-90, size=(1, 2.7), quads=7000, wheels=[(0.517, -0.33, 0.272, 0.44), (-0.655, -0.33, 0.272, 0.435)],
                 helm=(0.207, 0.14, -0.9, 0.43, 0.1), look="kart", grab=1.1, islands=True, hard=True, mirrored=False, shell=[(0.78, 0.52, 0.16)]),
    "kart_requin": dict(source="479af98c47cf", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.5, -0.29, 0.21, 0.31), (-0.57, -0.29, 0.214, 0.303)],
                 helm=(0.197, 0.145, -0.833, 0.553, 0.115), look="kart", grab=1.1, islands=True, hub=.75, hard=True, shell=[(0.05, 0.6, 0.5), (0.9, 0.83, 0.68)]),
    "kart_bolide": dict(source="4e72869bd7f8", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.523, -0.239, 0.208, 0.329), (-0.555, -0.172, 0.279, 0.283)],
                 helm=(0.15, 0.167, -0.78, 0.625, 0.12), look="kart", grab=1.1, islands=True, hard=True, mirrored=False),
    "kart_enclume": dict(source="132e860840f6", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.55, -0.253, 0.275, 0.401), (-0.575, -0.252, 0.28, 0.338)],
                 helm=(0.187, 0.212, -0.79, 0.614, 0.135), look="kart", grab=1.1, islands=True, hard=True),
    "kart_vipere": dict(source="07f1e9b7ed9a", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.424, -0.2, 0.251, 0.307), (-0.607, -0.188, 0.265, 0.283)],
                 helm=(-0.195, 0.195, -0.837, 0.547, 0.12), look="kart", spokes=.85, grab=1.1, islands=True, hub=.75, hard=True, shell=[(0.04, 0.25, 0.15), (0.55, 0.75, 0.1)]),
    "kart_depanneuse": dict(source="dc5ffd8e82a5", turn=-90, size=(1, 2.7), quads=7000, wheels=[(0.457, -0.4, 0.252, 0.309), (-0.375, -0.371, 0.278, 0.301)],
                 helm=(0.202, 0.187, -0.72, 0.694, 0.125), look="kart", grab=1.1, islands=True, hub=.75, hard=True, shell=[(0.9, 0.82, 0.65)]),
    "kart_nocturne": dict(source="38008be9d84a", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.508, -0.187, 0.209, 0.291), (-0.487, -0.185, 0.213, 0.303)],
                 helm=(0.012, 0.167, -0.829, 0.559, 0.113), look="kart", grab=1.1, islands=True, hard=True, shell=[(0.2, 0.15, 0.3)]),
    "kart_crabe": dict(source="fd8ea2f196d4", turn=-90, size=(1, 2.6), quads=7000, wheels=[(0.316, -0.405, 0.275, 0.377), (-0.628, -0.392, 0.285, 0.373)],
                 helm=(0.231, 0.118, -0.775, 0.632, 0.13), look="kart", grab=1.1, islands=True, hub=.75, hard=True, shell=[(0.75, 0.12, 0.06)]),
    "kart_locomotive": dict(source="583b32740552", turn=-90, size=(1, 2.6), quads=7000, wheels=[(0.435, -0.378, 0.305, 0.363), (-0.558, -0.365, 0.316, 0.356)],
                 helm=(-0.136, 0.314, -0.756, 0.655, 0.142), look="kart", grab=1.1, islands=True, hard=True),
    "kart_neige": dict(source="d4839815b142", turn=-90, size=(1, 2.7), quads=6000, wheels=[(0.545, -0.347, 0.245, 0.291), (-0.541, -0.35, 0.245, 0.29)],
                 helm=(0.02, 0.08, -0.82, 0.573, 0.13), look="kart", grab=1.1, islands=True, hard=True, shell=[(0.75, 0.66, 0.58)]),
    "pilote_fennec": dict(source="c8c9921cb30b", turn=180, size=(2, 1.75), quads=6000, face=[(1.21, 0.3)], look="tissu", hard=True, mirrored=False),
    "pilote_loutre": dict(source="62111e1d142e", turn=180, size=(2, 1.75), quads=6000, face=[(1.48, 0.28)], look="tissu", mirrored=False),
    "pilote_raton": dict(source="85bb9c94f679", turn=180, size=(2, 1.75), quads=6000, face=[(1.32, 0.3)], look="tissu", mirrored=False),
    "pilote_bouc": dict(source="b732-887796bdc13d", turn=180, size=(2, 1.75), quads=6000, face=[(1.43, 0.28)], look="tissu", hard=True, mirrored=False),
    "pilote_vipere": dict(source="4315ae6d9af7", turn=180, size=(2, 1.75), quads=6000, face=[(1.37, 0.26)], look="tissu", hard=True, mirrored=False),
    "pilote_sanglier": dict(source="8eb3e50976d1", turn=180, size=(2, 1.75), quads=6000, face=[(1.27, 0.26)], look="tissu", mirrored=False),
    "pilote_nocturne": dict(source="78a1b5933cdf", turn=180, size=(2, 1.75), quads=6000, face=[(1.14, 0.28)], look="tissu", hard=True, mirrored=False),
    "pilote_crabe": dict(source="2fef7b1d337a", turn=180, size=(2, 1.75), quads=6000, face=[(1.63, 0.22), (1.33, 0.25)], look="tissu", hard=True, mirrored=False),
    "pilote_salamandre": dict(source="2d8b7af5ab78", turn=180, size=(2, 1.75), quads=6000, face=[(1.49, 0.26)], look="tissu", mirrored=False),
    "pilote_hibou": dict(source="a702c47c5f22", turn=180, size=(2, 1.75), quads=6000, face=[(1.45, 0.28)], look="tissu", hard=True, mirrored=False),
    "objet_caisse": dict(source="cc0aa1c9a4cb", turn=180, size=(2, 1.0), quads=2500, look="kart", hard=True, mirrored=False),
    "objet_fusee": dict(source="046c11a751f1", turn=180, size=(2, 1.0), quads=2000, look="kart", hard=True, mirrored=False),
    "objet_frelon": dict(source="7e069bdc7125", turn=180, size=(2, 1.0), quads=2500, look="kart", hard=True, mirrored=False),
}

# Pilotes à qui pilotes.py donne une pose de conduite ; les autres sortent debout.
SEATED = ("pilote_lapine", "pilote_chat", "pilote_robot", "pilote_fennec", "pilote_loutre", "pilote_raton", "pilote_bouc", "pilote_vipere", "pilote_sanglier",
          "pilote_nocturne", "pilote_crabe", "pilote_salamandre", "pilote_hibou")


def array(mesh, what="vertices", field="co", wide=3):
    out = np.empty(len(getattr(mesh, what)) * wide, np.float32)
    getattr(mesh, what).foreach_get(field, out)
    return out.reshape(-1, wide)


def new(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(np.asarray(points).tolist(), [], [list(map(int, f)) for f in faces])
    mesh.update()
    mesh.shade_smooth()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(thing)
    return thing


def violet(colour):
    """Part de violet d'une couleur, de 0 à 1."""
    top = np.maximum(colour.max(-1), .02)
    return ramp(.1, .2, (np.minimum(colour[..., 0], colour[..., 2]) - colour[..., 1]) / top) * ramp(.1, .2, top)


def near(colour, paints):
    """Part, de 0 à 1, de la teinte d'une des peintures, claire ou à l'ombre."""
    top = np.maximum(colour.max(-1), .02)
    return np.max([(1 - ramp(.2, .35, np.abs(colour / top[..., None] - np.array(p) / max(p)).max(-1))) * ramp(.3, .45, top / max(p)) for p in paints], axis=0)


def mark_body(high, paints=None):
    """Marque les faces violettes ou de la teinte de `paints`, donc de carrosserie : une aile qui touche la roue ne part pas avec elle."""
    mesh = high.data
    picture = next(n for n in mesh.materials[0].node_tree.nodes if n.type == "TEX_IMAGE").image
    wide, tall = picture.size
    pixels = np.empty(wide * tall * 4, np.float32)
    picture.pixels.foreach_get(pixels)
    pixels = pixels.reshape(tall, wide, 4)
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    middle = np.array([uv[list(f.loop_indices)].mean(0) for f in mesh.polygons]) % 1
    seen = pixels[(middle[:, 1] * (tall - 1)).astype(int), (middle[:, 0] * (wide - 1)).astype(int), :3]
    mesh.attributes.new("caisse", "INT", "FACE").data.foreach_set("value", ((near(seen, paints) if paints else violet(seen)) > .5).astype(np.int32))


def load(spec):
    """Modèle d'origine soudé, tourné, mis à l'échelle et posé au sol. Rend aussi le passage source -> mètres."""
    path, = glob.glob(os.path.join(studio.ROOT, "tools", "blender", "sources", "magic3d-model-*%s.glb" % spec["source"]))
    bpy.ops.import_scene.gltf(filepath=path)
    high = next(t for t in bpy.context.selected_objects if t.type == "MESH")
    studio.only(high)
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.object.mode_set(mode="OBJECT")
    high.data.shade_smooth()
    high.data.transform(high.matrix_world)
    high.matrix_world = Matrix()
    high.data.transform(Matrix.Rotation(math.radians(spec["turn"]), 4, "Z"))
    p = array(high.data)
    axis, wanted = spec["size"]
    scale = wanted / float(np.ptp(p[:, axis]))
    middle = np.array([(p[:, 0].max() + p[:, 0].min()) / 2, 0, p[:, 2].min()])
    high.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation(Vector(-middle)))
    return high, scale, middle


def detach(high, name, centre, axis, reach, back, seed, islands=False, hub=0, slab=0):
    """Coupe `high` par le plan (centre + axis * back) près de l'axe, et rend dans un objet à part ce qui tient à `seed(points)` devant ce plan."""
    import bmesh
    centre, axis = Vector(centre), Vector(axis).normalized()
    if len(high.data.materials) < 2:
        dark = bpy.data.materials.new("section")
        dark.use_nodes = True
        nodes = dark.node_tree.nodes
        nodes.clear()
        paint = nodes.new("ShaderNodeEmission")
        paint.inputs["Color"].default_value = (.09, .09, .1, 1)
        dark.node_tree.links.new(paint.outputs["Emission"], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
        high.data.materials.append(dark)
    bm = bmesh.new()
    bm.from_mesh(high.data)

    def place(co):
        along = (co - centre).dot(axis)
        return along, (co - centre - axis * along).length
    body_ = bm.faces.layers.int.get("caisse")
    near = [f for f in bm.faces if place(f.calc_center_median())[1] < reach]
    bmesh.ops.bisect_plane(bm, geom=near + list({e for f in near for e in f.edges}) + list({v for f in near for v in f.verts}),
                           plane_co=centre + axis * back, plane_no=axis, dist=1e-6)
    bm.faces.ensure_lookup_table()

    def inside(f):
        middle = f.calc_center_median()
        a, r = place(middle)
        if r >= reach or a <= back - slab or r >= hub and body_ and f[body_]:
            return False
        if a > back - 1e-5:
            return True
        out = (middle - centre - axis * a) / max(r, 1e-6)  # Derrière le plan, seulement le flanc intérieur du pneu : il regarde l'axe du kart, la caisse regarde la roue.
        return f.normal.dot(axis) < -.35 or r > .7 * reach and f.normal.dot(out) > .35
    todo = [f for f in bm.faces if inside(f) and seed(*place(f.calc_center_median()))]
    taken = set(todo)
    while todo:
        for edge in todo.pop().edges:
            for f in edge.link_faces:
                if f not in taken and inside(f):
                    taken.add(f)
                    todo.append(f)
    left = {f for f in bm.faces if inside(f) and f not in taken} if islands else set()
    while left:  # Jante ou moyeu posés dans le pneu sans y être soudés : ils ne tiennent au reste que par la coupe.
        todo = [left.pop()]
        piece, held = set(todo), False
        while todo:
            for edge in todo.pop().edges:
                for f in edge.link_faces:
                    if f in left:
                        left.remove(f)
                        piece.add(f)
                        todo.append(f)
                    elif f not in piece and any(place(v.co)[0] > back + 1e-4 for v in edge.verts):
                        held = True
        if not held:
            taken |= piece
    if hub:  # Au coeur du pneu il n'y a que la jante, même quand elle touche l'essieu ou porte la couleur de la caisse.
        taken |= {f for f in bm.faces if inside(f) and place(f.calc_center_median())[1] < hub}
    bm.faces.index_update()
    order = {f.index for f in taken}
    out = []
    for keep, label in ((True, name), (False, high.name)):
        part = bm.copy()
        part.faces.ensure_lookup_table()
        bmesh.ops.delete(part, geom=[f for f in part.faces if (f.index in order) != keep], context="FACES")
        caps = bmesh.ops.holes_fill(part, edges=[e for e in part.edges if e.is_boundary], sides=0)["faces"]  # Section de l'essieu ou de la colonne.
        for f in caps:
            f.material_index = 1
        bmesh.ops.triangulate(part, faces=[f for f in part.faces if len(f.verts) > 4])
        if keep:
            mesh = bpy.data.meshes.new(label)
            part.to_mesh(mesh)
            for material in high.data.materials:
                mesh.materials.append(material)
            mesh.shade_smooth()
            thing = bpy.data.objects.new(label, mesh)
            bpy.context.collection.objects.link(thing)
            out.append(thing)
        else:
            part.to_mesh(high.data)
            high.data.update()
        part.free()
    bm.free()
    return out[0]


def sweep(high, wheels):
    """Retire les éclats de pneu restés sur la caisse : morceaux isolés, petits ou sans couleur de caisse, contenus dans une roue. wheels : (centre, rayon)."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(high.data)
    body_ = bm.faces.layers.int.get("caisse")
    left, gone = set(bm.faces), []
    while left:
        todo = [left.pop()]
        piece = set(todo)
        while todo:
            for edge in todo.pop().edges:
                for f in edge.link_faces:
                    if f in left:
                        left.remove(f)
                        piece.add(f)
                        todo.append(f)
        points = [v.co for f in piece for v in f.verts]
        if any(all(p.x * c[0] > 0 and abs(p.x) > abs(c[0]) - .09 and math.hypot(p.y - c[1], p.z - c[2]) < far * 1.35 for p in points) for c, far in wheels) \
                and not (body_ and any(f[body_] for f in piece) and max(max(p[k] for p in points) - min(p[k] for p in points) for k in range(3)) > .2):
            gone += piece
    print("%d faces d'éclats retirées" % len(gone), flush=True)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(high.data)
    bm.free()


def seal(thing):
    """Referme ce que les découpes ont laissé ouvert, car QuadriFlow veut une peau fermée : chaque bord reçoit un éventail de triangles."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(thing.data)
    bad = lambda: sum(len(e.link_faces) != 2 for e in bm.edges)
    before = bad()
    for turn in range(40):
        if not bad():
            break
        if turn % 6 == 5:  # Un bord trop emmêlé : on élargit la brèche avant de la refermer.
            bmesh.ops.delete(bm, geom=list({f for e in bm.edges if len(e.link_faces) != 2 for v in e.verts for f in v.link_faces}), context="FACES")
        extra = {f for e in bm.edges if len(e.link_faces) > 2 for f in sorted(e.link_faces, key=lambda f: f.calc_area())[:-2]}
        bmesh.ops.delete(bm, geom=list(extra), context="FACES")
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context="EDGES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        twins = {}
        for f in bm.faces:
            twins.setdefault(frozenset(f.verts), []).append(f)
        bmesh.ops.delete(bm, geom=[f for same in twins.values() if len(same) > 1 for f in same], context="FACES")  # Feuilles sans épaisseur.
        for v in list(bm.verts):  # Deux bords qui se touchent en un point : un sommet pour chacun.
            fans, left = [], set(v.link_faces)
            while left:
                fan, todo = set(), [left.pop()]
                while todo:
                    f = todo.pop()
                    fan.add(f)
                    near = {g for e in f.edges if v in e.verts for g in e.link_faces if g in left}
                    left -= near
                    todo += near
                fans.append(fan)
            for fan in fans[1:]:
                twin = bm.verts.new(v.co, v)
                for f in fan:
                    ring = [twin if w is v else w for w in f.verts]
                    copy = bm.faces.new(ring, f)
                    for a, b in zip(copy.loops, f.loops):
                        a.copy_from(b)
                bmesh.ops.delete(bm, geom=list(fan), context="FACES_ONLY")
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context="EDGES")
        ahead = {}
        for e in bm.edges:
            if len(e.link_faces) == 1:
                loop = e.link_loops[0]
                ahead[loop.link_loop_next.vert] = loop.vert  # Sens inverse de la face voisine.
        while ahead:
            first, _ = next(iter(ahead.items()))
            chain, v = [first], ahead.pop(first)
            while v is not first and v in ahead:
                chain.append(v)
                v = ahead.pop(v)
            if len(chain) < 3:  # Bord replié sur lui-même : on l'agrandit, il se refermera au passage suivant.
                bmesh.ops.delete(bm, geom=list({f for w in chain for f in w.link_faces}), context="FACES")
                ahead.clear()
                break
            middle = bm.verts.new(sum((w.co for w in chain), Vector()) / len(chain))
            for a, b in zip(chain, chain[1:] + chain[:1]):
                bm.faces.new((a, b, middle)).material_index = 1
    print("%s : %d arêtes ouvertes, %d après réparation" % (thing.name, before, bad()), flush=True)
    bm.normal_update()
    bm.to_mesh(thing.data)
    bm.free()
    thing.data.shade_smooth()


class Surface:
    """La forme d'origine, pour y reposer des points et y lire des normales adoucies."""

    def __init__(self, thing):
        mesh = thing.data
        mesh.calc_loop_triangles()
        self.points = array(mesh)
        self.faces = array(mesh, "loop_triangles", "vertices").astype(int)
        a, b, c = (self.points[self.faces[:, i]] for i in range(3))
        flat = np.cross(b - a, c - a)
        smooth = np.zeros_like(self.points)
        for _ in range(6):  # Normale moyenne sur le voisinage : la normal map garde le détail, pas le maillage.
            np.add.at(smooth, self.faces.ravel(), np.repeat(flat, 3, 0))
            smooth /= np.maximum(np.linalg.norm(smooth, axis=1), 1e-9)[:, None]
            area = np.linalg.norm(np.cross(b - a, c - a), axis=1)[:, None]
            flat, smooth_, smooth = smooth[self.faces].mean(1) * area, smooth, np.zeros_like(self.points)
        self.normals = smooth_
        self.tree = BVHTree.FromPolygons(self.points.tolist(), self.faces.tolist())

    def visible(self):
        """Un point sur cinq, parmi ceux qui se voient du dehors : ce qui est enfoui dans la forme ne compte pas."""
        if not hasattr(self, "shown"):
            ways = np.random.default_rng(1).normal(size=(60, 3))
            ways /= np.linalg.norm(ways, axis=1)[:, None]
            free = lambda p, n: any(w @ n > .05 and self.tree.ray_cast(p + n * 1e-3, w)[0] is None for w in ways)
            self.shown = np.array([p for p, n in zip(self.points[::5], self.normals[::5]) if free(p, n)])
        return self.shown

    def drop(self, points):
        """Point le plus proche et normale adoucie."""
        where, normals = np.empty_like(points), np.empty_like(points)
        for i, p in enumerate(points):
            at, _, face, _ = self.tree.find_nearest(p)
            abc = self.faces[face]
            where[i] = at
            normals[i] = barycentric_transform(at, *(Vector(self.points[k]) for k in abc), *(Vector(self.normals[k]) for k in abc))
        return where, normals / np.maximum(np.linalg.norm(normals, axis=1), 1e-9)[:, None]


def swell(points, zones):
    """Gonfle des boules de la forme : un remaillage régulier y laisse, une fois dégonflé, des mailles plus fines."""
    out = points.copy()
    both = all(zone[0] >= 0 for zone in zones)  # Sinon les deux côtés sont déjà donnés.
    for x, y, z, radius, gain in zones:
        for side in (1, -1) if x and both else (1,):
            way = points - np.array([x * side, y, z], np.float32)
            far = np.linalg.norm(way, axis=1)[:, None]
            out += way / np.maximum(far, 1e-9) * np.minimum(far, radius) * (gain - 1)
    return out


def detailed(high, faces):
    """Zones à resserrer d'un personnage debout : `faces` (z, rayon) à l'avant de la tête, et ses deux mains, là où il est le plus large."""
    if not faces:
        return ()
    p, zones = array(high.data), []
    for z, radius in faces:
        front = p[(np.abs(p[:, 0]) < .12) & (np.abs(p[:, 2] - z) < .1), 1].max()
        zones.append((0, float(front) - .12, z, radius, 1.4))
    for side in (1, -1):
        arm = p[(p[:, 2] > .4) & (p[:, 2] < 1.15) & (p[:, 0] * side > 0)]
        hand = arm[np.abs(arm[:, 0]) > np.abs(arm[:, 0]).max() - .12].mean(0)
        zones.append((*map(float, hand), .12, 1.6))
    return zones


def edges_of(faces):
    """{arête: nombre de faces}"""
    count = {}
    for f in faces:
        for a, b in zip(f, f[1:] + f[:1]):
            key = (a, b) if a < b else (b, a)
            count[key] = count.get(key, 0) + 1
    return count


def halved(thing):
    """Garde la moitié x >= 0, bord net sur l'axe."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(thing.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0), dist=2e-4, clear_inner=True)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=2e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for _ in range(3):  # Pas de face pincée ni couchée sur l'axe.
        flat = [f for f in bm.faces if all(abs(v.co.x) < 1e-6 for v in f.verts)]
        bmesh.ops.delete(bm, geom=flat, context="FACES")
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context="EDGES")
        extra = {f for e in bm.edges if len(e.link_faces) > 2 for f in sorted(e.link_faces, key=lambda f: f.calc_area())[:-2]}
        if not extra:
            break
        bmesh.ops.delete(bm, geom=list(extra), context="FACES")
    bm.to_mesh(thing.data)
    bm.free()


def attempt(surface, swollen, quads, mirrored, seed):
    """Un passage de QuadriFlow, reposé sur l'original. Rend points, faces, arêtes fautives et écart à l'original."""
    work = new("travail", swollen, surface.faces)
    if mirrored:
        halved(work)
    work.data.transform(Matrix.Scale(100, 4))  # QuadriFlow refuse les arêtes de moins d'un dixième de millimètre, que laissent les coupes.
    studio.only(work)
    work.data.use_mirror_x = False
    try:
        done = bpy.ops.object.quadriflow_remesh(use_mesh_symmetry=False, use_preserve_boundary=mirrored, mode="FACES", target_faces=quads // (2 if mirrored else 1), seed=seed) == {"FINISHED"}
    except RuntimeError:
        done = False
    points, faces = array(work.data) / 100, [list(f.vertices) for f in work.data.polygons]
    bpy.data.objects.remove(work)
    if not done:
        return None
    sound = np.isfinite(points).all(1)
    if not sound.all():  # Points sans position : leurs faces partent, mend() rebouche.
        print("points perdus : %d sur %d" % ((~sound).sum(), len(sound)), flush=True)
        if sound.mean() < .98:
            return None
        place = np.cumsum(sound) - 1
        points, faces = points[sound], [[int(place[v]) for v in f] for f in faces if sound[f].all()]
    for i, p in enumerate(points):  # Dégonfle : même place dans le même triangle.
        at, _, face, _ = surface.swollen.find_nearest(p)
        abc = surface.faces[face]
        points[i] = barycentric_transform(at, *(Vector(swollen[k]) for k in abc), *(Vector(surface.points[k]) for k in abc))
    on_axis = np.abs(points[:, 0]) < (4e-3 if mirrored else -1)
    faults = sum(count != 2 and not (count == 1 and on_axis[a] and on_axis[b]) for (a, b), count in edges_of(faces).items())
    tree = BVHTree.FromPolygons(points.tolist(), faces)
    seen = surface.points[surface.points[:, 0] >= 0] if mirrored else surface.points
    gaps = np.array([tree.find_nearest(p)[3] for p in seen[::9]])
    return points, faces, faults, float(np.sqrt((gaps ** 2).mean()))


def mend(points, faces, mirrored):
    """Retire les faces en trop, ramène sur l'axe la ligne médiane qui s'en écarte et bouche les petits trous que QuadriFlow laisse parfois."""
    import bmesh
    thing = new("reprise", points, faces)
    bm = bmesh.new()
    bm.from_mesh(thing.data)
    for _ in range(6):
        extra = {f for e in bm.edges if len(e.link_faces) > 2 for f in sorted(e.link_faces, key=lambda f: f.calc_area())[:-2]}
        bmesh.ops.delete(bm, geom=list(extra), context="FACES")
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context="EDGES")
        rims, holes = {e for e in bm.edges if e.is_boundary}, []
        while rims:  # Un bord qui touche l'axe est la ligne médiane, les autres sont des trous.
            chain, todo = set(), [rims.pop()]
            while todo:
                edge = todo.pop()
                chain.add(edge)
                near = [e for v in edge.verts for e in v.link_edges if e in rims]
                rims.difference_update(near)
                todo += near
            ends = {v for e in chain for v in e.verts}
            if mirrored and min(abs(v.co.x) for v in ends) < .004:
                for v in ends:
                    v.co.x = 0
            else:
                holes += chain
        if not extra and not holes:
            break
        bmesh.ops.holes_fill(bm, edges=holes, sides=0)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(thing.data)
    bm.free()
    points, faces = array(thing.data), [list(f.vertices) for f in thing.data.polygons]
    bpy.data.objects.remove(thing)
    left = sum(count != 2 and not (mirrored and count == 1 and points[a, 0] == 0 == points[b, 0]) for (a, b), count in edges_of(faces).items())
    print("arêtes fautives après reprise : %d" % left, flush=True)
    return points, faces


def reduced(surface, quads, mirrored):
    """Carrosserie : les faces s'en vont là où la forme est plate, les arêtes vives et les tôles minces restent ; puis les triangles se regroupent en quads."""
    work = new("travail", surface.points, surface.faces)
    if mirrored:
        halved(work)
    studio.only(work)
    fewer = work.modifiers.new("moins", "DECIMATE")
    fewer.ratio = min(1, quads * (1 if mirrored else 2) / len(work.data.polygons))
    bpy.ops.object.modifier_apply(modifier=fewer.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.tris_convert_to_quads(face_threshold=math.radians(30), shape_threshold=math.radians(75))
    bpy.ops.object.mode_set(mode="OBJECT")
    points, faces = mend(array(work.data), [list(f.vertices) for f in work.data.polygons], mirrored)
    bpy.data.objects.remove(work)
    twins = {}
    for f in faces:
        twins.setdefault(frozenset(f), []).append(f)
    faces = [same[0] for same in twins.values() if len(same) == 1]  # Sans les feuilles sans épaisseur.
    used = np.unique(np.concatenate(faces))
    place = np.zeros(len(points), int)
    place[used] = np.arange(len(used))
    points, faces = points[used], [[int(place[v]) for v in f] for f in faces]
    seen = surface.visible()
    tree = BVHTree.FromPolygons(points.tolist(), faces)
    gaps = np.array([tree.find_nearest(p)[3] for p in (seen[seen[:, 0] >= 0] if mirrored else seen)])
    print("réduction : écart %.1f mm, au plus %.0f mm" % (math.sqrt((gaps ** 2).mean()) * 1000, gaps.max() * 1000), flush=True)
    normals = surface.drop(points)[1]
    ways = [np.cross(points[f[1]] - points[f[0]], points[f[2]] - points[f[0]]) @ normals[f].mean(0) for f in faces]
    if sum(ways) < 0:
        faces = [f[::-1] for f in faces]
    # Les grandes faces l'emportent : un panneau plat s'éclaire à plat, sans que la normal map ait à redresser un dégradé (remous dans les reflets).
    broad = np.zeros_like(points)
    for f in faces:
        corners = points[f]
        broad[f] += np.cross(corners[2] - corners[0], corners[-1] - corners[1] if len(f) == 4 else corners[2] - corners[1])
    length = np.linalg.norm(broad, axis=1)[:, None]
    normals = np.where(length > 1e-9, broad / np.maximum(length, 1e-9), normals)
    centre = np.empty(0, int)
    if mirrored:
        rims = np.unique([v for edge, count in edges_of(faces).items() if count == 1 for v in edge]).astype(int)
        centre = rims[np.abs(points[rims, 0]) < 1e-4]
        points[centre, 0] = normals[centre, 0] = 0
        inner = set(centre.tolist())
        faces = [f for f in faces if not inner.issuperset(f)]  # Couchées sur l'axe, elles se doubleraient au miroir.
        normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-9)[:, None]
    return points, faces, normals, centre


def requad(high, quads, zones=(), mirrored=True, tries=4, hard=False):
    """Quads réguliers (QuadriFlow) posés sur la vraie surface : le meilleur de plusieurs essais. `mirrored` : ne rend que la moitié x >= 0."""
    surface = Surface(high)
    if hard:
        return reduced(surface, quads, mirrored)
    swollen = swell(surface.points, zones)
    surface.swollen = BVHTree.FromPolygons(swollen.tolist(), surface.faces.tolist())
    found = [(seed, attempt(surface, swollen, quads + 40 * seed, mirrored, seed)) for seed in range(tries)]
    found = [(seed, f) for seed, f in found if f]
    if not found:  # Peau qu'il refuse : réduite, comme une carrosserie.
        print("%s : QuadriFlow a échoué, forme réduite à la place" % high.name, flush=True)
        return reduced(surface, quads, mirrored)
    print("%s : essais (arêtes fautives, écart mm) %s" % (high.name, " | ".join("%d, %.1f" % (f[2], f[3] * 1000) for _, f in found)), flush=True)
    points, faces = min((f for _, f in found), key=lambda f: f[3] * (1 + f[2] * .04))[:2]
    points, faces = mend(points, faces, mirrored)
    outside = surface.drop(points)[1]
    ways = [np.cross(points[f[1]] - points[f[0]], points[f[2]] - points[f[0]]) @ outside[f].mean(0) for f in faces]
    if sum(ways) < 0:
        faces = [f[::-1] for f in faces]
    if mirrored:
        rims = np.unique([v for edge, count in edges_of(faces).items() if count == 1 for v in edge]).astype(int)
        centre = rims[points[rims, 0] == 0]
    else:
        centre = np.empty(0, int)
    pairs = np.array(sorted({tuple(sorted(e)) for f in faces for e in zip(f, f[1:] + f[:1])}))
    count = np.maximum(np.bincount(pairs.ravel(), minlength=len(points)), 1)[:, None]
    for step in range(4):  # Détend les mailles sans quitter la surface.
        mean = np.zeros_like(points)
        np.add.at(mean, pairs[:, 0], points[pairs[:, 1]])
        np.add.at(mean, pairs[:, 1], points[pairs[:, 0]])
        _, normals = surface.drop(points)
        pull = mean / count - points
        pull -= (pull * normals).sum(1)[:, None] * normals
        pull[centre] = 0
        points, normals = surface.drop(points + pull * .4)
        points[centre, 0] = 0
        normals[centre, 0] = 0
    normals /= np.maximum(np.linalg.norm(normals, axis=1), 1e-9)[:, None]
    return points, faces, normals, centre


def simplify(line, slack):
    """Garde les points d'un profil qui en font la forme (Douglas-Peucker)."""
    if len(line) < 3:
        return line
    a, b = line[0], line[-1]
    way = (b - a) / max(np.linalg.norm(b - a), 1e-9)
    off = np.abs((line - a)[:, 0] * way[1] - (line - a)[:, 1] * way[0])
    k = int(off.argmax())
    if off[k] < slack:
        return np.array([a, b])
    return np.concatenate([simplify(line[:k + 1], slack)[:-1], simplify(line[k:], slack)])


def turned(high, sides=24, slack=.022, spokes=.5):
    """Roue refaite par révolution : profil relevé sur l'original, boucles là où il tourne. Axe X, rayon 1, beau côté vers +X."""
    surface = Surface(high)
    angles = np.linspace(0, 2 * np.pi, 48, endpoint=False)
    wide = np.abs(surface.points[:, 0]).max() + .1

    def face(way):
        out = []
        for r in np.linspace(0, .9, 37):
            hits = [surface.tree.ray_cast((way * wide, r * math.cos(a), r * math.sin(a)), (-way, 0, 0))[0] for a in angles]
            out.append((way * np.quantile([way * h.x for h in hits if h], spokes if way > 0 else .5), r))
        return out
    left, right = face(-1), face(1)
    tread = []
    for x in np.linspace(left[-1][0], right[-1][0], 40):
        hits = [surface.tree.ray_cast((x, 1.3 * math.cos(a), 1.3 * math.sin(a)), (0, -math.cos(a), -math.sin(a)))[0] for a in angles]
        r = np.median([math.hypot(h.y, h.z) for h in hits if h])
        if r > .9:
            tread.append((x, r))
    k = len(tread) // 2
    line = np.concatenate([simplify(np.array(left + tread[:k + 1]), slack)[:-1], simplify(np.array(tread[k:] + right[::-1]), slack)])
    points, faces, seams = [(line[0][0], 0, 0)], [], set()
    for x, r in line[1:-1]:
        points += [(x, r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 2 * np.pi, sides, endpoint=False)]
    points.append((line[-1][0], 0, 0))
    rings, last = len(line) - 2, len(points) - 1
    at = lambda ring, i: 1 + ring * sides + i % sides
    radii = line[1:-1, 1]
    broad = np.flatnonzero(radii > .93)
    for i in range(sides):
        faces.append((0, at(0, i + 1), at(0, i)))
        faces.append((last, at(rings - 1, i), at(rings - 1, i + 1)))
        faces += [(at(k, i), at(k, i + 1), at(k + 1, i + 1), at(k + 1, i)) for k in range(rings - 1)]
        seams |= {tuple(sorted((at(k, i), at(k, i + 1)))) for k in (broad[0], broad[-1])}
    seams |= {tuple(sorted((at(k, 0), at(k + 1, 0)))) for k in range(broad[0], broad[-1])}
    points = np.array(points, np.float32)
    flat = np.zeros_like(points)
    for f in faces:
        a, b, c = points[list(f[:3])]
        flat[list(f)] += np.cross(b - a, c - a)
    if (flat * points).sum() < 0:
        faces, flat = [f[::-1] for f in faces], -flat
    return points, faces, flat / np.linalg.norm(flat, axis=1)[:, None], seams


def unfold(low, size, seams=None):
    low.data.uv_layers.new(name="UVMap")
    studio.only(low)
    if seams is not None:
        for edge in low.data.edges:
            edge.use_seam = tuple(sorted(edge.vertices)) in seams
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    if seams is None:
        bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=0.0, scale_to_bounds=False)
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.seams_from_islands(mark_seams=True)
    bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    from bpy_extras.mesh_utils import mesh_linked_uv_islands
    print("%s : %d morceaux dépliés, texture occupée à %d %%" % (low.name, len(mesh_linked_uv_islands(low.data)), round(rangement.pack([low.data], size) * 100)), flush=True)


def flatten(low, size, sharp=None):
    """Dépliage d'une forme en coques : pas de miettes, pas de morceau écrasé, peu de place pour ce qui ne se voit pas."""
    from bpy_extras.mesh_utils import mesh_linked_uv_islands
    mesh = low.data
    layer = mesh.uv_layers.new(name="UVMap")
    studio.only(low)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    count = len(mesh.polygons)
    points, areas = array(mesh), np.array([f.area for f in mesh.polygons])
    normals, middles = np.array([f.normal[:] for f in mesh.polygons]), np.array([f.center[:] for f in mesh.polygons])
    label = np.empty(count, int)
    for k, island in enumerate(mesh_linked_uv_islands(mesh)):
        label[list(island)] = k
    sides = {}
    for f in mesh.polygons:
        for key in f.edge_keys:
            sides.setdefault(key, []).append(f.index)
    for _ in range(6):  # Les miettes rejoignent le voisin qui regarde à peu près du même côté.
        many = np.bincount(label, minlength=label.max() + 1)
        facing = np.zeros((len(many), 3))
        np.add.at(facing, label, normals * areas[:, None])
        facing /= np.maximum(np.linalg.norm(facing, axis=1), 1e-12)[:, None]
        wish = {}
        for (a, b), pair in sides.items():
            if len(pair) == 2:
                for f, g in (pair, pair[::-1]):
                    if label[f] != label[g] and many[label[f]] < 6 and many[label[g]] > many[label[f]] and normals[f] @ facing[label[g]] > .35:
                        length = float(np.linalg.norm(points[a] - points[b]))
                        if length > wish.get(f, (0, 0))[0]:
                            wish[f] = (length, label[g])
        if not wish:
            break
        for f, (_, k) in wish.items():
            label[f] = k
    for edge in mesh.edges:
        pair = sides[tuple(sorted(edge.vertices))]
        edge.use_seam = bool(len(pair) != 2 or label[pair[0]] != label[pair[1]])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    layer = mesh.uv_layers[0]
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    layer.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2).astype(float)
    corners = [np.arange(f.loop_start, f.loop_start + f.loop_total) for f in mesh.polygons]
    vertex = np.array([l.vertex_index for l in mesh.loops])
    tree = BVHTree.FromPolygons(points.tolist(), [list(f.vertices) for f in mesh.polygons])
    ways = np.random.default_rng(1).normal(size=(60, 3))
    ways /= np.linalg.norm(ways, axis=1)[:, None]
    seen = np.array([any(w @ n > .05 and tree.ray_cast(c + n * 1e-3, w)[0] is None for w in ways) for c, n in zip(middles, normals)])

    def signed(flat, faces):
        out = []
        for f in faces:
            x, y = flat[corners[f]].T
            out.append((x * np.roll(y, -1) - y * np.roll(x, -1)).sum() / 2)
        return np.array(out)

    def stretch(flat, faces):
        """Déformation moyenne d'un morceau ; un morceau retourné sur lui-même ne vaut rien."""
        got, real = signed(flat, faces), areas[faces]
        if got.sum() < 0:
            got = -got
        if got.sum() <= 1e-12:
            return 1e9
        ratio = got / got.sum() * real.sum() / np.maximum(real, 1e-12)
        return float((np.abs(np.log(np.clip(ratio, 1e-3, 1e3))) * real).sum() / real.sum())
    shape = mesh_linked_uv_islands(mesh)
    swapped = 0
    for island in shape:
        faces = np.array(sorted(island))
        loops = np.concatenate([corners[f] for f in faces])
        axis = (normals[faces] * areas[faces, None]).sum(0)
        axis /= max(np.linalg.norm(axis), 1e-12)
        side = np.cross(axis, (0, 0, 1) if abs(axis[2]) < .9 else (0, 1, 0))
        side /= np.linalg.norm(side)
        plain = uv.copy()
        plain[loops] = np.stack([points[vertex[loops]] @ side, points[vertex[loops]] @ np.cross(axis, side)], 1)
        if stretch(uv, faces) > min(.35, stretch(plain, faces)):
            uv[loops] = plain[loops]
            swapped += 1
        scale = math.sqrt(areas[faces].sum() / max(abs(signed(uv, faces).sum()), 1e-12))
        if not seen[faces].any():
            scale *= .35
        if sharp:
            at = (middles[faces] * areas[faces, None]).sum(0) / areas[faces].sum()
            if np.linalg.norm(at - np.array(sharp[:3])) < sharp[3] and axis[1] > .6:
                scale *= sharp[4]
        uv[loops] = (uv[loops] - uv[loops].mean(0)) * scale
    layer.data.foreach_set("uv", uv.astype(np.float32).ravel())
    mesh.update()
    print("%s : %d morceaux dépliés, dont %d projetés, texture occupée à %d %%" % (low.name, len(shape), swapped, round(rangement.pack([mesh], size) * 100)), flush=True)


def blur(pixels, reach):
    """Moyenne sur un carré de 2 reach + 1 pixels."""
    for axis in (0, 1):
        pixels = sum(np.roll(pixels, k, axis) for k in range(-reach, reach + 1)) / (2 * reach + 1)
    return pixels


def ramp(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def matter(colour, look):
    """Rugosité et métal, absents des fichiers d'origine : estimés d'après la couleur, adoucie pour ne pas moucheter."""
    colour = blur(colour, 3)
    top, low = colour.max(-1), colour.min(-1)
    if look == "robot":  # Coques vernies, articulations mates.
        return .62 - .3 * ramp(.12, .3, top), np.zeros_like(top)
    if look == "tissu":
        return .6 + .12 * ramp(.08, .2, top), np.zeros_like(top)
    metal = (1 - ramp(.12, .2, (top - low) / np.maximum(top, .05))) * ramp(.26, .36, top)
    dark = (.85, .4) if look == "roue" else (.6, .38)
    return dark[0] + (dark[1] - dark[0]) * ramp(.12, .24, top), metal * .5


def tinted(shaded, colour, team):
    """Zones rouges, ou violettes si `team` l'est, à la couleur d'équipe : alpha à 0,5 et teinte divisée d'avance, pour retrouver l'original avec `team` (kart_sculpt.gdshader)."""
    top = np.maximum(colour[:, :, 0], .02)
    mask = ramp(.42, .56, (top - np.maximum(colour[:, :, 1], colour[:, :, 2])) / top) * ramp(.1, .2, top)
    if team[2] > team[0]:
        mask = violet(colour)
    linear = np.clip(shaded, 0, 1) ** 2.2 / (1 + (np.array(team) ** 2.2 - 1) * mask[:, :, None])
    return np.concatenate([np.clip(linear, 0, 1) ** (1 / 2.2), 1 - .5 * mask[:, :, None]], -1)


def bake(name, low, high, size, look, reach, team=None, deep=None):
    """Reporte l'original sur le maillage léger : couleur, relief, ombre ; puis enregistre les textures du jeu."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    setup = scene.render.bake
    setup.use_selected_to_active, setup.use_clear, setup.margin, setup.margin_type = True, True, 8, "EXTEND"
    setup.cage_extrusion, setup.max_ray_distance = reach, deep or reach * 2.5
    source = high.data.materials[0].node_tree
    texture = next(n for n in source.nodes if n.type == "TEX_IMAGE")
    texture.image.colorspace_settings.name = "Non-Color"  # Valeurs recopiées telles quelles.
    glow = source.nodes.new("ShaderNodeEmission")
    source.links.new(texture.outputs["Color"], glow.inputs["Color"])
    source.links.new(glow.outputs["Emission"], next(n for n in source.nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
    target = bpy.data.materials.new("cuisson")
    target.use_nodes = True
    slot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = slot
    low.data.materials.clear()
    low.data.materials.append(target)
    scene.world = scene.world or bpy.data.worlds.new("monde")
    scene.world.light_settings.distance = .35
    done = {}
    for kind, samples, side in (("EMIT", 4, size), ("NORMAL", 4, size), ("AO", 64, size // 2)):
        slot.image = studio._image("cuit_" + kind, side, (.5, .5, 1.0))
        scene.cycles.samples = samples
        studio.only(high, low)
        bpy.ops.object.bake(type=kind)
        done[kind] = studio._pixels(slot.image)
        yield "cuisson : " + kind.lower()
    colour, shade = done["EMIT"], studio._smooth(blur(done["AO"], 1), 2)
    rough, metal = matter(colour, look)
    shaded = colour * (1 - (1 - shade) * .35)
    studio._save(name + "_couleur", shaded if team is None else tinted(shaded, colour, team))
    studio._save(name + "_matiere", np.stack([shade[:, :, 0], rough, metal], -1))
    studio._save(name + "_relief", done["NORMAL"])


def whole(name, half, centre):
    """Maillage final. Avec `centre` (points de l'axe) : ajoute l'autre côté, qui partage la même zone de texture."""
    mesh = half.data
    points = array(mesh)
    normals = np.array([tuple(n.vector) for n in mesh.corner_normals], np.float32)
    corner = np.array([l.vertex_index for l in mesh.loops])
    each = np.zeros_like(points)
    each[corner] = normals
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    faces, coords = [list(f.vertices) for f in mesh.polygons], [uv[list(f.loop_indices)] for f in mesh.polygons]
    if centre is not None:
        other = np.arange(len(points)) + len(points)
        other[centre] = centre
        far = np.setdiff1d(np.arange(len(points)), centre)
        other[far] = len(points) + np.arange(len(far))
        flip = np.array([-1, 1, 1], np.float32)
        faces += [[int(other[v]) for v in reversed(f)] for f in faces]
        coords += [c[::-1] for c in coords]
        points, each = np.concatenate([points, points[far] * flip]), np.concatenate([each, each[far] * flip])
    out = new(name, points, faces)
    twins = len(faces) - len({frozenset(f) for f in faces})
    if twins:
        print("%s : %d faces en double" % (name, twins), flush=True)
    out.data.uv_layers.new(name="UVMap").data.foreach_set("uv", np.concatenate(coords).astype(np.float32).ravel())
    out.data.normals_split_custom_set_from_vertices(each.tolist())
    layer = out.data.color_attributes.new("equipe", "BYTE_COLOR", "POINT")
    layer.data.foreach_set("color", np.ones(len(points) * 4, np.float32))
    return out


def finish(name, things):
    look = bpy.data.materials.new(name)
    look.use_nodes = True
    nodes, links = look.node_tree.nodes, look.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    for map_, raw in (("couleur", False), ("matiere", True), ("relief", True)):
        shown = nodes.new("ShaderNodeTexImage")
        shown.image = bpy.data.images.load(os.path.join(studio.FOLDER, "%s_%s.png" % (name, map_)))
        shown.image.filepath = "//../../assets/karts/%s_%s.png" % (name, map_)
        shown.image.alpha_mode = "CHANNEL_PACKED"
        if raw:
            shown.image.colorspace_settings.name = "Non-Color"
        if map_ == "couleur":
            links.new(shown.outputs["Color"], shader.inputs["Base Color"])
        elif map_ == "relief":
            bump = nodes.new("ShaderNodeNormalMap")
            links.new(shown.outputs["Color"], bump.inputs["Color"])
            links.new(bump.outputs["Normal"], shader.inputs["Normal"])
        else:
            split = nodes.new("ShaderNodeSeparateColor")
            links.new(shown.outputs["Color"], split.inputs["Color"])
            links.new(split.outputs["Green"], shader.inputs["Roughness"])
            links.new(split.outputs["Blue"], shader.inputs["Metallic"])
    for thing in things:
        thing.data.materials.clear()
        thing.data.materials.append(look)
        thing.data.calc_loop_triangles()
        sizes = [len(f.vertices) for f in thing.data.polygons]
        print("RETOPO %s : %d quads, %d triangles isolés, %d triangles affichés, %d sommets" % (thing.name, sizes.count(4), sizes.count(3), len(thing.data.loop_triangles), len(thing.data.vertices)), flush=True)
    for thing in list(bpy.data.objects):
        if thing not in things:
            bpy.data.objects.remove(thing)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(studio.ROOT, "tools", "blender", name + ".blend"), compress=True)
    if name not in SEATED:  # Ceux-là s'exportent assis (pilotes.py).
        studio._export(name, things, False)


def join(parts):
    """Réunit (points, quads, normales, axe) ; rend aussi le nombre de faces de chaque pièce."""
    points, faces, normals, centre, start = [], [], [], [], 0
    for p, f, n, c in parts:
        points.append(p), normals.append(n), centre.append(c + start)
        faces += [[v + start for v in face] for face in f]
        start += len(p)
    return np.concatenate(points), faces, np.concatenate(normals), np.concatenate(centre)


def body(name, spec):
    """Caisse et volant, ou personnage entier."""
    size = spec.get("texture", 1024)
    high, scale, middle = load(spec)
    if "shell" in spec or spec.get("team", (1, 1, 0))[2] > .5 and "wheels" in spec:
        mark_body(high, spec.get("shell"))
    highs, wheels = [high], []
    metres = lambda y, z: np.array([0, y * scale, (z - middle[2]) * scale], np.float32)
    for y, z, radius, inner in spec.get("wheels", ()):
        for side in (1, -1):
            c = metres(y, z)
            c[0] = side * inner * scale
            wheel = detach(high, "roue", c, (side, 0, 0), radius * scale * spec.get("grab", 1.04), 0, lambda a, r: r > radius * scale * .93, spec.get("islands", False), spec.get("hub", 0) * radius * scale, .022 * scale if spec.get("islands") else 0)
            p = array(wheel.data)
            out = np.abs(p[:, 0]).max()
            low_x = np.percentile(np.abs(p[np.hypot(p[:, 1] - c[1], p[:, 2] - c[2]) > radius * scale * .9][:, 0]), .5)
            wheels.append((wheel, c, radius * scale))
            if side > 0:  # Valeurs pour KartBody : écart à l'axe, longueur (avant vers -Z), rayon, largeur.
                print("ANCRAGE %s : roue [%.3f, %.3f, %.3f, %.3f]" % (name, (out + low_x) / 2, -c[1], radius * scale, out - low_x), flush=True)
    if spec.get("islands"):
        sweep(high, [(c, far) for _, c, far in wheels])
    parts, helm = [], None
    if "helm" in spec:
        y, z, ay, az, reach = (*spec["helm"], None)[:5]
        least, most = (reach - .03, reach + .03) if reach else (.085, .15)
        c, axis = metres(y, z), np.array([0, ay, az]) / math.hypot(ay, az)
        for _ in range(4):  # Cale centre et axe sur la jante.
            p = array(high.data) - c
            along = p @ axis
            r = np.linalg.norm(p - along[:, None] * axis, axis=1)
            rim = p[(np.abs(along) < .05 * scale / 1.42) & (r > least * scale) & (r < most * scale) & (np.abs(p[:, 0]) < max(most, .15) * scale)]
            c = c + np.array([0, *((rim.max(0) + rim.min(0)) / 2)[1:]])
            fit = np.linalg.svd(rim - rim.mean(0), full_matrices=False)[2][2]
            axis = np.array([0, fit[1], fit[2]]) * np.sign(fit[2])
            axis /= np.linalg.norm(axis)
        print("ANCRAGE %s : volant centre (0, %.3f, %.3f), axe (0, %.3f, %.3f)" % (name, c[2], -c[1], axis[2], -axis[1]), flush=True)
        helm = detach(high, "volant", c, axis, (reach + .055 if reach else .16) * scale, -.05 * scale, lambda a, r: r > (reach * .85 if reach else .1) * scale and abs(a) < .02 * scale)
    label, apart = "_volant", 420
    if "hook" in spec:
        y, top, low_z = spec["hook"]
        rope = detach(high, "cable", (0, y, top), (0, 0, -1), .3, 0, lambda a, r: r < .05 and a < .1)
        helm = detach(rope, "crochet", (0, y, low_z), (0, 0, -1), .3, 0, lambda a, r: r < .06 and a < .1)
        bpy.data.objects.remove(rope)
        label, apart = "_crochet", 700
        print("ANCRAGE %s : câble (0, %.3f, %.3f), crochet (0, %.3f, %.3f)" % (name, top, -y, low_z, -y), flush=True)
    for part in highs if len(high.data.materials) > 1 else ():
        seal(part)
    if helm:
        seal(helm)
    yield "pièces détachées"
    mirrored = spec.get("mirrored", True)
    parts.append(requad(high, spec["quads"], spec.get("finer") or detailed(high, spec.get("face", ())), mirrored, spec.get("tries", 4), spec.get("hard", False)))
    first = len(parts[0][1])
    if helm:
        parts.append(requad(helm, apart, mirrored=False))
        highs.append(helm)
    points, faces, normals, centre = join(parts)
    low = new(name + "_demi", points, faces)
    low.data.normals_split_custom_set_from_vertices(normals.tolist())
    yield "quads"
    if spec.get("hard"):
        flatten(low, size, spec.get("sharp") or ((*detailed(high, spec["face"])[0][:4], 1.5) if "face" in spec else None))
    else:
        unfold(low, size)
    if helm:
        studio.only(helm, high)
        bpy.ops.object.join()
    for wheel, _, _ in wheels:
        wheel.hide_render = True
    yield "dépliage UV"
    yield from bake(name, low, high, size, spec["look"], .02, spec.get("team"))
    if helm:  # Le volant reste un objet à part : il tourne.
        things = []
        for title, start, stop in ((name, 0, first), (name + label, first, len(faces))):
            used = np.unique(np.concatenate(faces[start:stop]))
            copy = low.copy()
            copy.data = low.data.copy()
            bpy.context.collection.objects.link(copy)
            keep_only(copy, start, stop)
            things.append(whole(title, copy, np.flatnonzero(np.isin(used, centre)) if start == 0 and mirrored else None))
    else:
        things = [whole(name, low, centre if mirrored else None)]
    finish(name, things)
    yield "terminé : " + name
    if name in SEATED:
        import pilotes
        yield from pilotes.build(name)
    elif name == "pico":
        import pico
        yield from pico.build()


def keep_only(thing, start, stop):
    import bmesh
    normals = np.zeros((len(thing.data.vertices), 3), np.float32)
    normals[[l.vertex_index for l in thing.data.loops]] = [tuple(n.vector) for n in thing.data.corner_normals]
    used = np.unique([v for f in list(thing.data.polygons)[start:stop] for v in f.vertices])
    bm = bmesh.new()
    bm.from_mesh(thing.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not start <= f.index < stop], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")  # Points restés seuls sur l'axe.
    bm.to_mesh(thing.data)
    bm.free()
    assert len(thing.data.vertices) == len(used)
    thing.data.normals_split_custom_set_from_vertices(normals[used].tolist())


def wheel(name, spec, size=512):
    """Roue du kart : rayon 1, largeur 1, mise à l'échelle de chaque essieu par le jeu."""
    high, scale, middle = load(spec)
    y, z, radius, inner = spec["wheels"][spec.get("wheel", 0)]
    c = Vector((inner * scale, y * scale, (z - middle[2]) * scale))
    if "shell" in spec or spec.get("team", (1, 1, 0))[2] > .5:
        mark_body(high, spec.get("shell"))
    piece = detach(high, "roue", c, (1, 0, 0), radius * scale * spec.get("grab", 1.04), 0, lambda a, r: r > radius * scale * .93, spec.get("islands", False), spec.get("hub", 0) * radius * scale, .022 * scale if spec.get("islands") else 0)
    bpy.data.objects.remove(high)
    p = (array(piece.data) - np.array(c)) / (radius * scale)
    far = np.hypot(p[:, 1], p[:, 2]) > .9
    span = np.percentile(p[far, 0], .5), p[:, 0].max()
    piece.data.transform(Matrix.Translation((-(span[0] + span[1]) / 2, 0, 0)) @ Matrix.Scale(1 / (radius * scale), 4) @ Matrix.Translation(-c))
    yield "roue détachée"
    points, faces, normals, seams = turned(piece, spokes=spec.get("spokes", .5))
    low = new(name + "_brut", points, faces)
    low.data.normals_split_custom_set_from_vertices(normals.tolist())
    unfold(low, size, seams)
    yield "révolution"
    yield from bake(name, low, piece, size, "roue", .09, deep=.6 if "spokes" in spec else None)
    out = whole(name, low, None)
    kept = array(out.data)
    radius = float(np.hypot(kept[:, 1], kept[:, 2]).max())
    out.data.transform(Matrix.Diagonal((1 / float(np.ptp(kept[:, 0])), 1 / radius, 1 / radius, 1)))
    finish(name, [out])
    yield "terminé : " + name


def build(name):
    if name.startswith("roue_"):
        return wheel(name, MODELS["kart_" + name[5:]])
    return body(name, MODELS[name])


if __name__ == "__main__":
    studio.run(build(sys.argv[sys.argv.index("--") + 1]))
