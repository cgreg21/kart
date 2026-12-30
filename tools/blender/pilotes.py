"""Assied les pilotes retopologisés (retopo.py) dans leur kart, mains sur le volant, et leur donne les os de KartDriver.
Usage : tools/blender/build.sh pilote_lapine_assis pilote_chat_assis pilote_robot_assis (ou atelier.sh, à l'écran). Part de <nom>.blend, debout ; textures inchangées.
Repère : celui de Blender, avant vers +Y, x > 0 à droite. Les mesures « debout » sont celles du modèle, les mesures « assis » celles du kart."""
import math
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

import studio
from retopo import array

V = Vector
# Debout : articulations du côté x > 0. Assis : taille, bassin, inclinaison du buste (degrés vers l'arrière), chevilles ; volant : centre, axe vers le pilote, rayon.
# screen : visière qui devient un écran animé (centre et rayon de recherche, debout).
PILOTS = {
    "pilote_lapine": dict(
        hips=V((0, .07, .78)), chest=V((0, .07, .97)), neck=V((0, .06, 1.17)), crown=V((0, .02, 1.62)),
        leg=[V((.10, .07, .76)), V((.13, .06, .42)), V((.14, .03, .14)), V((.15, .22, .05))],
        arm=[V((.17, .08, 1.10)), V((.27, .07, .975)), V((.35, .07, .86)), V((.50, .08, .69))],
        head=[[V((.10, .02, 1.60)), V((.40, -.10, 1.58)), V((.54, -.12, 1.30))], [V((0, .03, 1.35)), V((.26, .03, 1.35))]],
        skull=lambda p: (p[:, 2] > 1.21) | ((np.abs(p[:, 0]) > .37) & (p[:, 2] > 1.08)),
        size=1.1, seat=V((0, -.23, .70)), lean=4, ankle=V((.14, .42, .57)),
        wheel=V((0, .132, .877)), column=V((0, -.775, .632)), rim=.187),
    "pilote_chat": dict(
        hips=V((0, .32, .68)), chest=V((0, .32, .86)), neck=V((0, .29, 1.12)), crown=V((0, .26, 1.60)),
        leg=[V((.12, .31, .66)), V((.13, .31, .42)), V((.14, .29, .20)), V((.15, .50, .06))],
        arm=[V((.19, .30, 1.02)), V((.34, .30, 1.01)), V((.45, .30, 1.01)), V((.665, .31, 1.02))],
        head=[[V((.12, .26, 1.45)), V((.27, .24, 1.70))], [V((0, .28, 1.32)), V((.30, .26, 1.28))]],
        skull=lambda p: p[:, 2] > 1.19,
        size=1.12, seat=V((0, -.09, .65)), lean=3, ankle=V((.14, .44, .54)),
        wheel=V((0, .244, .838)), column=V((0, -.796, .605)), rim=.187,
        tail=dict(start=.175, end=-.56, height=.66, width=.07,
                  path=[(0, -.22, .64), (.14, -.25, .67), (.29, -.27, .76), (.40, -.35, .92), (.41, -.47, 1.08), (.47, -.55, 1.22)])),
    "pilote_robot": dict(
        hips=V((0, .04, .64)), chest=V((0, .04, .80)), neck=V((0, .02, 1.00)), crown=V((0, 0, 1.50)),
        leg=[V((.11, .04, .62)), V((.15, .04, .47)), V((.19, 0, .25)), V((.20, .20, .06))],
        arm=[V((.20, .02, .90)), V((.31, .01, .78)), V((.45, .02, .64)), V((.60, .03, .48))],
        head=[[V((.36, -.03, 1.35)), V((.36, -.14, 1.70))], [V((0, .02, 1.25)), V((.36, .02, 1.20))]],
        skull=lambda p: p[:, 2] > 1.015,
        size=1.1, seat=V((0, -.16, .57)), lean=6, ankle=V((.18, .22, .55)),
        wheel=V((0, .205, .844)), column=V((0, -.713, .701)), rim=.198,
        screen=(V((0, 0, 1.20)), .30)),
}
BONES = ["ROOT", "TORSO", "HEAD", "LEFT", "RIGHT", "WHEEL", "TAIL", "TAIL_MIDDLE", "TAIL_TIP", "GOGGLES", "JAW", "CORNERS", "BROW_LEFT", "BROW_RIGHT", "EYE_LEFT", "EYE_RIGHT", "LIDS"]
PARENTS = {"TORSO": "ROOT", "HEAD": "TORSO", "LEFT": "TORSO", "RIGHT": "TORSO", "WHEEL": "ROOT", "TAIL": "ROOT", "TAIL_MIDDLE": "TAIL", "TAIL_TIP": "TAIL_MIDDLE",
           **dict.fromkeys(BONES[9:], "HEAD")}


def other(p, side):
    return V((p.x * side, p.y, p.z))


def frame(along, up):
    """Rotation dont le premier axe suit `along` et le deuxième s'approche de `up`."""
    a = along.normalized()
    b = (up - a * up.dot(a)).normalized()
    return Matrix((a, b, a.cross(b))).transposed()


def bend(start, end, first, second, pole):
    """Milieu d'un membre à deux segments, plié vers `pole`. Rend aussi l'étirement nécessaire."""
    way = end - start
    far = way.length
    stretch = max(1.0, far / (first + second) * 1.002)
    first, second = first * stretch, second * stretch
    along = (first ** 2 - second ** 2 + far ** 2) / (2 * far)
    way.normalize()
    out = (pole - way * pole.dot(way)).normalized()
    return start + way * along + out * math.sqrt(max(first ** 2 - along ** 2, 0)), stretch


def bones_of(spec):
    """{nom: (début, fin)} du squelette temporaire, modèle debout."""
    out = {"hips": (spec["hips"], spec["chest"]), "chest": (spec["chest"], spec["neck"]), "head": (spec["neck"], spec["crown"])}
    for side in (1, -1):
        s = "+" if side > 0 else "-"
        for limb, names in (("leg", ("thigh", "shin", "foot")), ("arm", ("upper", "fore", "hand"))):
            for name, a, b in zip(names, spec[limb], spec[limb][1:]):
                out[name + s] = (other(a, side), other(b, side))
        for k, chain in enumerate(spec["head"]):  # Oreilles et joues : elles suivent la tête.
            for i, (a, b) in enumerate(zip(chain, chain[1:])):
                out["head%s%d%d" % (s, k, i)] = (other(a, side), other(b, side))
    return out


def weights_of(low, spec, bones):
    """Poids par diffusion de chaleur depuis les os (Blender), complétés au plus proche."""
    scale = 10  # La diffusion est plus fiable sur un grand modèle.
    copy = low.copy()
    copy.data = low.data.copy()
    bpy.context.collection.objects.link(copy)
    copy.data.transform(Matrix.Scale(scale, 4))
    data = bpy.data.armatures.new("pose")
    rig = bpy.data.objects.new("pose", data)
    bpy.context.collection.objects.link(rig)
    studio.only(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (a, b) in bones.items():
        edit = data.edit_bones.new(name)
        edit.head, edit.tail = a * scale, b * scale
    bpy.ops.object.mode_set(mode="OBJECT")
    studio.only(copy, rig)
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = list(bones)
    out = np.zeros((len(copy.data.vertices), len(names)), np.float32)
    group = {g.index: names.index(g.name) for g in copy.vertex_groups}
    for v in copy.data.vertices:
        for g in v.groups:
            out[v.index, group[g.group]] = g.weight
    bpy.data.objects.remove(copy)
    bpy.data.objects.remove(rig)
    p = array(low.data)
    lost = out.sum(1) < .05
    print("%s : %d points sans poids, rattachés à l'os le plus proche" % (low.name, lost.sum()), flush=True)
    if lost.any():
        far = []
        for a, b in bones.values():
            a, way = np.array(a), np.array(b - a)
            t = np.clip((p[lost] - a) @ way / (way @ way), 0, 1)
            far.append(np.linalg.norm(p[lost] - a - t[:, None] * way, axis=1))
        out[lost] = np.eye(len(names))[np.argmin(far, 0)]
    skull = spec["skull"](p)
    out[skull] = 0
    out[skull, names.index("head")] = 1
    for i, name in enumerate(names):  # Un seul os de tête.
        if name.startswith("head") and name != "head":
            out[:, names.index("head")] += out[:, i]
            out[:, i] = 0
    return out / out.sum(1)[:, None], names


def seated(spec, bones):
    """{os: (matrice 3x3, ancien point, nouveau point)} de la pose assise, et les points utiles."""
    size = spec["size"]
    lean = Matrix.Rotation(math.radians(spec["lean"]), 3, "X")
    body = lambda p: spec["seat"] + lean @ ((p - spec["hips"]) * size)
    out = {name: (lean * size, spec["hips"], spec["seat"]) for name in ("hips", "chest")}
    neck = body(spec["neck"])
    out["head"] = (Matrix.Identity(3) * size, spec["neck"], neck)
    grips = {}
    for side in (1, -1):
        s = "+" if side > 0 else "-"
        # Jambes tendues vers l'avant, sous le capot.
        hip, knee, ankle, toe = (other(p, side) for p in spec["leg"])
        start, end = body(hip), other(spec["ankle"], side)
        middle, more = bend(start, end, (knee - hip).length * size, (ankle - knee).length * size, V((0, 0, 1)))
        for name, a, b, c, d in (("thigh", hip, knee, start, middle), ("shin", knee, ankle, middle, end)):
            out[name + s] = (frame(d - c, V((0, 0, 1))) @ frame(b - a, V((0, 1, 0))).transposed() * size * more, a, c)
        out["foot" + s] = (Matrix.Rotation(math.radians(38), 3, "X") * size, ankle, end)
        # Bras : la main longe la jante par l'extérieur, pouce vers le haut.
        shoulder, elbow, wrist, tip = (other(p, side) for p in spec["arm"])
        ahead = -spec["column"].normalized()
        up = V((0, ahead.z, -ahead.y)) * -1
        grip = spec["wheel"] + V((side * (spec["rim"] + .052), 0, 0))
        hand = frame(ahead, up) @ frame(tip - wrist, V((0, 1, 0))).transposed()
        end = grip - ahead * .075
        start = body(shoulder)
        middle, more = bend(start, end, (elbow - shoulder).length * size, (wrist - elbow).length * size, V((side * .7, -.2, -.8)))
        print("bras étiré de %d %%" % round((more - 1) * 100), flush=True)
        for name, a, b, c, d, turn in (("upper", shoulder, elbow, start, middle, .25), ("fore", elbow, wrist, middle, end, .7)):
            plain = (b - a).rotation_difference(d - c)
            full = (frame(d - c, up) @ frame(b - a, V((0, 1, 0))).transposed()).to_quaternion()
            if full.dot(plain) < 0:
                full.negate()
            out[name + s] = (plain.slerp(full, turn).to_matrix() * size * more, a, c)
        out["hand" + s] = (hand * size, wrist, end)
        grips[side] = (grip, ahead, up)
    return out, body, neck, grips


def curl(points, normals, share, grip, ahead, up, side, radius=.05):
    """Enroule les doigts autour de la jante : au-delà de la prise, la main tourne vers l'intérieur."""
    inward = V((-side, 0, 0))
    q = points - np.array(grip)
    along, inner = q @ np.array(ahead), q @ np.array(inward)
    angle = np.clip(along, 0, 2.7 * radius) / radius
    rest = np.maximum(along - 2.7 * radius, 0)
    arm = np.maximum(radius - inner, .012)
    new_along = np.where(along > 0, np.sin(angle) * arm + np.cos(angle) * rest, along)
    new_inner = np.where(along > 0, radius - np.cos(angle) * arm + np.sin(angle) * rest, inner)
    moved = points + (new_along - along)[:, None] * np.array(ahead) + (new_inner - inner)[:, None] * np.array(inward)
    na, ni = normals @ np.array(ahead), normals @ np.array(inward)
    turned = normals + (na * np.cos(angle) - ni * np.sin(angle) - na)[:, None] * np.array(ahead) + (ni * np.cos(angle) + na * np.sin(angle) - ni)[:, None] * np.array(inward)
    return points + (moved - points) * share[:, None], normals + (turned - normals) * share[:, None]


def spline(path, t):
    """Points et tangentes d'une courbe de Catmull-Rom, t de 0 à 1 proportionnel à la longueur."""
    p = np.array(path, float)
    p = np.concatenate([2 * p[:1] - p[1:2], p, 2 * p[-1:] - p[-2:-1]])
    fine = []
    for i in range(1, len(p) - 2):
        for u in np.linspace(0, 1, 40, endpoint=False):
            fine.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * u + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * u ** 2 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * u ** 3))
    fine = np.array(fine + [p[-2]])
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))])
    pick = lambda q: np.stack([np.interp(q * run[-1], run, fine[:, k]) for k in range(3)], -1)
    ways = pick(np.minimum(t + .02, 1)) - pick(np.maximum(t - .02, 0))
    return pick(t), ways / np.linalg.norm(ways, axis=1)[:, None]


def screen(name, low, spec, points, neck):
    """Écran animé (kart_screen.gdshader) : plaque ronde aux angles, au contour de la visière sombre peinte sur le modèle, assise avec la tête."""
    centre, far = spec["screen"]
    mesh = low.data
    mesh.calc_loop_triangles()
    corners = np.array([t.loops for t in mesh.loop_triangles])
    spots = np.array([l.vertex_index for l in mesh.loops])[corners]
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    tree = BVHTree.FromPolygons(points.tolist(), spots.tolist())
    picture = bpy.data.images.load(os.path.join(studio.FOLDER, name + "_couleur.png"))
    wide, tall = picture.size
    pixels = np.empty(wide * tall * 4, np.float32)
    picture.pixels.foreach_get(pixels)
    pixels = pixels.reshape(tall, wide, 4)

    def hit(x, z):
        """Point et normale de la tête, vue de face."""
        at, normal, face, _ = tree.ray_cast(V((x, 2, z)), V((0, -1, 0)))
        return at, normal, face

    def bright(x, z):
        at, _, face = hit(x, z)
        if at is None:
            return True
        a, b, c = (V(points[k]) for k in spots[face])
        q = barycentric_transform(at, a, b, c, *(V((*uv[k], 0)) for k in corners[face]))
        return pixels[int(q.y * (tall - 1)) % tall, int(q.x * (wide - 1)) % wide, 0] > .45  # La vitre et ses dessins cyan ont peu de rouge.
    reach = []
    for angle in np.linspace(0, 2 * np.pi, 96, endpoint=False):
        way = np.array([math.cos(angle), math.sin(angle)])
        steps = np.arange(.05, far, .003)
        lit = [bright(centre.x + way[0] * r, centre.z + way[1] * r) for r in steps]
        reach.append(next((steps[i] for i in range(len(steps) - 2) if all(lit[i:i + 3])), far))
    reach = np.array(reach)
    reach = np.minimum(reach, reach[(np.arange(96) * -1 + 48) % 96])  # Même contour à gauche et à droite.
    reach = np.minimum(np.median([np.roll(reach, k) for k in range(-2, 3)], 0), reach + .004) - .003
    rim = np.stack([np.cos(np.linspace(0, 2 * np.pi, 96, endpoint=False)) * reach, np.sin(np.linspace(0, 2 * np.pi, 96, endpoint=False)) * reach], -1)[::2]
    high, low_ = rim[:, 1].max(), rim[:, 1].min()
    print("écran : %.3f x %.3f m" % (np.ptp(rim[:, 0]), high - low_), flush=True)
    rings, flat = (.15, .3, .45, .6, .75, .88, 1.0), [(0.0, 0.0)]
    for share in rings:
        flat += (rim * share).tolist()
    out, normals = [], []
    for x, z in flat:
        at, normal, _ = hit(centre.x + x, centre.z + z)
        inner = min(1, 1.4 - 1.4 * math.hypot(x, z) / max(math.hypot(*rim[np.argmax(rim @ np.array([x, z]) / np.linalg.norm(rim, axis=1))]), 1e-6))
        for turn in range(16):  # Les yeux et la bouche sont en relief : la vitre passe devant.
            for wide_ in (.012, .025):
                beside = hit(centre.x + x + math.cos(turn * math.pi / 8) * wide_ * inner, centre.z + z + math.sin(turn * math.pi / 8) * wide_ * inner)[0]
                at.y = max(at.y, beside.y)
        out.append(at), normals.append(normal)
    out, normals = np.array(out), np.array(normals)
    count = len(rim)
    faces = [(0, 1 + i, 1 + (i + 1) % count) for i in range(count)]
    for k in range(len(rings) - 1):
        a, b = 1 + k * count, 1 + (k + 1) * count
        faces += [(a + i, b + i, b + (i + 1) % count, a + (i + 1) % count) for i in range(count)]
    near = {}
    for f in faces:
        for a in f:
            near.setdefault(a, set()).update(f)
    for _ in range(12):  # Vitre lisse, un cheveu devant la visière peinte.
        normals = np.array([normals[list(near[i])].mean(0) for i in range(len(out))])
        normals /= np.linalg.norm(normals, axis=1)[:, None]
        depth = np.array([out[list(near[i]), 1].mean() for i in range(len(out))])
        out[:, 1] = np.maximum(depth, out[:, 1])
    out[:, 1] += .003
    flat = np.array(flat)
    middle, height = (high + low_) / 2, high - low_
    around = np.stack([.5 - flat[:, 0] / (height * 1.587), .5 + (flat[:, 1] - middle) / height], -1)  # Vu de face, la droite de l'image est vers -X.
    placed = (out - np.array(spec["neck"])) * spec["size"] + np.array(neck)
    mesh = bpy.data.meshes.new(name + "_ecran")
    way = np.cross(placed[faces[0][1]] - placed[0], placed[faces[0][2]] - placed[0])
    mesh.from_pydata(placed.tolist(), [], faces if way[1] > 0 else [f[::-1] for f in faces])
    mesh.shade_smooth()
    layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        layer.data[loop.index].uv = around[loop.vertex_index]
    mesh.normals_split_custom_set_from_vertices(normals.tolist())
    thing = bpy.data.objects.new(name + "_ecran", mesh)
    bpy.context.collection.objects.link(thing)
    return thing


def build(name):
    """`name` : un des pilotes de PILOTS."""
    spec = PILOTS[name]
    studio.clear()  # Importé dans la scène en cours : ouvrir le fichier couperait l'atelier de sa fenêtre.
    source = os.path.join(studio.ROOT, "tools", "blender", name + ".blend")
    twin = source.replace(".blend", "_copie.blend")  # Blender refuse d'importer depuis le fichier qu'il vient d'enregistrer.
    shutil.copyfile(source, twin)
    try:
        with bpy.data.libraries.load(twin) as (_, wanted):
            wanted.objects = [name]
    finally:
        os.remove(twin)
    low, = wanted.objects
    bpy.context.collection.objects.link(low)
    points = array(low.data)
    normals = np.zeros_like(points)
    normals[[l.vertex_index for l in low.data.loops]] = [tuple(n.vector) for n in low.data.corner_normals]
    bones = bones_of(spec)
    weights, names = weights_of(low, spec, bones)
    tail = spec.get("tail")
    if tail:  # Le bâton de la queue suit une courbe, pas les os.
        t = (tail["start"] - points[:, 1]) / (tail["start"] - tail["end"])
        round_ = np.hypot(points[:, 0], points[:, 2] - tail["height"]) < tail["width"]
        in_tail = round_ & (t > 0)
        weights[in_tail] = np.eye(len(names))[names.index("hips")]
    yield "poids"
    pose, body, neck, grips = seated(spec, bones)
    new_points, new_normals = np.zeros_like(points), np.zeros_like(points)
    for i, bone in enumerate(names):
        if bone in pose:
            turn, old, new = pose[bone]
            m = np.array(turn)
            new_points += weights[:, i:i + 1] * ((points - np.array(old)) @ m.T + np.array(new))
            new_normals += weights[:, i:i + 1] * (normals @ m.T)
    for side, (grip, ahead, up) in grips.items():
        share = weights[:, names.index("hand" + ("+" if side > 0 else "-"))]
        share = np.clip((share - .5) * 2.5, 0, 1)
        new_points, new_normals = curl(new_points, new_normals, share, grip, ahead, up, side)
    if tail:
        at, way = spline(tail["path"], np.clip(t[in_tail], 0, 1))
        across = np.cross(way, (0, 0, 1.0))
        across /= np.linalg.norm(across, axis=1)[:, None]
        over = np.cross(across, way)
        blend = np.clip(t[in_tail] / .06, 0, 1)[:, None]
        q, n = points[in_tail], normals[in_tail]
        offset = (across * q[:, :1] + over * (q[:, 2:] - tail["height"])) * spec["size"]
        new_points[in_tail] = new_points[in_tail] * (1 - blend) + (at + offset) * blend
        new_normals[in_tail] = new_normals[in_tail] * (1 - blend) + (across * n[:, :1] + over * n[:, 2:] - way * n[:, 1:2]) * blend
    new_normals /= np.maximum(np.linalg.norm(new_normals, axis=1), 1e-9)[:, None]
    low.data.vertices.foreach_set("co", new_points.astype(np.float32).ravel())
    low.data.update()
    low.data.normals_split_custom_set_from_vertices(new_normals.tolist())
    yield "assis"
    # Os du jeu, en repère Godot.
    total = lambda *parts: sum(weights[:, names.index(b)] for b in parts)
    low.vertex_groups.clear()
    amounts = {"TORSO": total("chest") + total("hips") * np.clip((points[:, 2] - spec["hips"].z) / (spec["chest"] - spec["hips"]).length, 0, 1),
               "HEAD": total("head"), "RIGHT": total("upper+", "fore+", "hand+"), "LEFT": total("upper-", "fore-", "hand-")}
    if tail:
        amounts["TORSO"][in_tail] = 0
        reach = np.where(in_tail, t, 0)
        step = lambda a: np.clip((reach - a) / .12 + .5, 0, 1) * in_tail
        tip, middle, first = step(.68), step(.36), step(.08)
        amounts.update(TAIL=first - middle, TAIL_MIDDLE=middle - tip, TAIL_TIP=tip)
    amounts["ROOT"] = np.clip(1 - sum(amounts.values()), 0, 1)
    for bone in BONES:
        group = low.vertex_groups.new(name=bone)
        if bone in amounts:
            for i in np.flatnonzero(amounts[bone] > .003):
                group.add([int(i)], float(amounts[bone][i]), "REPLACE")
    shoulder = body(spec["arm"][0])
    joints = {"ROOT": V((0, 0, 0)), "TORSO": spec["seat"] + V((0, 0, .03)), "HEAD": neck, "LEFT": other(shoulder, -1), "RIGHT": shoulder, "WHEEL": spec["wheel"],
              **dict.fromkeys(BONES[6:9], spec["seat"]), "GOGGLES": neck + V((0, .25, .4)), **dict.fromkeys(BONES[10:], neck)}
    if tail:
        at, _ = spline(tail["path"], np.array([.08, .36, .68]))
        joints.update(zip(BONES[6:9], map(V, at)))
    godot = {bone: np.array([joints[bone].x, joints[bone].z, -joints[bone].y], np.float32) for bone in BONES}
    studio._rig(low, godot, PARENTS)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(studio.ROOT, "tools", "blender", name + "_assis.blend"), compress=True)
    glass = None
    if "screen" in spec:
        glass = screen(name, low, spec, points, neck)
        studio.only(glass)
        bpy.ops.export_scene.gltf(filepath=os.path.join(studio.FOLDER, name + "_ecran.glb"), export_format="GLB", use_selection=True, export_yup=True,
                                  export_materials="NONE", export_animations=False)
    studio._export(name, [thing for thing in bpy.context.collection.objects if thing is not glass], True)
    yield "terminé : %s, assis" % name


if __name__ == "__main__":
    studio.run(build(sys.argv[sys.argv.index("--") + 1].removesuffix("_assis")))
