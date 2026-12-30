"""Construction à l'écran : blender --python tools/blender/live.py
Attend un ou plusieurs noms de modèles dans build/maillage/ordre.txt, puis montre chaque étape. Le calcul se fait dans un autre Blender,
sans fenêtre (ouvrier.py) : celui-ci ne fait qu'afficher, sinon le bureau le croit planté (« ne répond pas »). La vue tourne doucement pendant la sculpture ;
elle s'arrête dès qu'on l'oriente soi-même. Le modèle entier reste toujours dans le cadre."""
import math
import os
import shutil
import subprocess
import time
import traceback

import bpy
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
DESK = os.path.join(HERE, "..", "..", "build", "maillage")
ORDER, JOURNAL = os.path.join(DESK, "ordre.txt"), os.path.join(DESK, "journal.txt")
STAGES = os.path.join(DESK, "etapes")
shutil.rmtree(STAGES, ignore_errors=True)
os.makedirs(STAGES)
state = {"seen": 0.0, "worker": None, "number": 0, "read": 0, "wait": 0, "turn": math.radians(215), "last": None, "manual": False, "text": "En attente", "queue": [], "name": "", "idle": 40, "show": 0, "all": False, "failed": []}
# Images de la vue tournante entre deux étapes, le temps de regarder ; la cuisson, elle, n'attend pas.
LOOK, SHOW = {"sculpture": 6, "maillage léger": 10}, 26


def note(text):
    state["text"] = text
    with open(JOURNAL, "a") as out:
        out.write(text + "\n")


def view():
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == "VIEW_3D":
                return window, area, area.spaces.active
    return None, None, None


def dress():
    window, area, space = view()
    if not area:
        return
    space.shading.type = "SOLID"
    space.shading.light = "STUDIO"
    space.shading.color_type = "VERTEX"
    space.shading.show_cavity = True
    space.overlay.show_relationship_lines = False
    space.overlay.show_wireframes = True
    space.overlay.wireframe_threshold = 1.0
    space.region_3d.view_perspective = "PERSP"
    frame(space, True)


def frame(space, at_once=False):
    """Garde tout le modèle visible à l'écran : la sphère qui l'entoure tient dans le plus petit côté de la vue."""
    corners = [thing.matrix_world @ Vector(corner) for thing in bpy.data.objects
            if thing.type == "MESH" and thing.visible_get() for corner in thing.bound_box]
    if not corners:
        return
    low = Vector(min(c[i] for c in corners) for i in range(3))
    high = Vector(max(c[i] for c in corners) for i in range(3))
    centre, radius = (low + high) / 2, max((high - low).length / 2, 0.01)
    region = space.region_3d
    narrow = max(region.window_matrix[0][0], region.window_matrix[1][1], 0.5)  # 1 / tangente du demi-angle le plus étroit.
    wanted = radius * math.sqrt(1 + narrow * narrow) * 1.12
    space.clip_start, space.clip_end = min(radius * 0.01, 0.01), wanted * 10 + 100
    # Recule aussitôt, se rapproche en douceur : rien ne sort du cadre, même si l'on zoome.
    region.view_distance = wanted if at_once or region.view_distance < wanted else region.view_distance + (wanted - region.view_distance) * 0.08
    region.view_location = centre


def orbit():
    window, area, space = view()
    if not area:
        return
    region = space.region_3d
    if state["last"] is not None and region.view_rotation.rotation_difference(state["last"]).angle > 0.002:
        state["manual"] = True
    if not state["manual"]:
        state["turn"] += 0.012
        region.view_rotation = Quaternion((0, 0, 1), state["turn"]) @ Quaternion((1, 0, 0), math.radians(76))
    frame(space)
    state["last"] = region.view_rotation.copy()
    area.header_text_set("Atelier kart : " + state["text"])
    area.tag_redraw()


def snapshot(name):
    """Image de la seule vue 3D, pour la planche (planche.py)."""
    window, area, space = view()
    folder = os.path.join(DESK, "apercu")
    os.makedirs(folder, exist_ok=True)
    with bpy.context.temp_override(window=window, area=area):
        bpy.ops.screen.screenshot_area(filepath=os.path.join(folder, name + ".png"))


def begin(name):
    """Confie le modèle à un Blender sans fenêtre."""
    state["number"] += 1
    state["read"], state["begun"] = 0, time.time()
    open(told(), "w").close()
    state["worker"] = subprocess.Popen([bpy.app.binary_path, "--background", "--factory-startup", "--python", os.path.join(HERE, "ouvrier.py"),
                                        "--", name, str(state["number"])] + ["--tout"] * state["all"])


def told():
    return os.path.join(STAGES, "%d.txt" % state["number"])


def news():
    """Prochaine annonce de l'ouvrier : (sorte, fichier, texte), ou rien."""
    ended = state["worker"].poll() is not None  # Avant de lire : ce qu'il a écrit en dernier est alors dans le fichier.
    with open(told()) as source:
        lines = source.read().split("\n")[:-1]
    if state["read"] < len(lines):
        state["read"] += 1
        return lines[state["read"] - 1].split("\t")
    return ("erreur", "", "L'ouvrier s'est arrêté sans prévenir, code %s." % state["worker"].returncode) if ended else None


def show(path):
    """Remplace la scène par l'étape que l'ouvrier vient de déposer."""
    bpy.data.batch_remove([block for store in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures) for block in store])
    path = os.path.join(STAGES, path)
    with bpy.data.libraries.load(path) as (there, here):
        here.objects = there.objects
    for thing in here.objects:
        bpy.context.scene.collection.objects.link(thing)
    os.remove(path)


def tick():
    try:
        if state["show"]:  # Modèle fini, texturé : un tour, une image, puis le suivant.
            orbit()
            state["show"] -= 1
            if state["show"] == 1:
                snapshot(state["name"])
            return 0.04
        if state["worker"] is None:
            if os.path.exists(ORDER) and os.path.getmtime(ORDER) != state["seen"]:
                state["seen"] = os.path.getmtime(ORDER)
                words = open(ORDER).read().split()
                state["all"] = "--tout" in words
                state["queue"], state["failed"], state["idle"] = [word for word in words if not word.startswith("--")], [], 0
                state["open"] = True
            if state["queue"]:
                name = state["name"] = state["queue"].pop(0)
                state["manual"], state["last"], state["idle"] = False, None, 0
                begin(name)
                state["text"] = "calcul de " + name
                return 0.04
            if state.pop("open", False):
                note("FIN" + (" ; échecs : " + " ".join(state["failed"]) if state["failed"] else ""))
            if state["idle"] < 40:  # Au repos, la vue ne tourne plus : la carte graphique reste au jeu.
                orbit()
                state["idle"] += 1
                return 0.04
            return 1.0
        orbit()
        if state["wait"] > 0:
            state["wait"] -= 1
            return 0.04
        what = news()
        if what is None:
            return 0.04
        kind, path, text = what
        if kind == "etape":
            if state["read"] == 1:
                note("début : " + state["name"])
            show(path)
            note(text)
            if state["read"] == 1:
                dress()
            state["wait"] = LOOK.get(text.split(" :")[0], 0)
            return 0.04
        state["worker"].wait()  # Sa dernière ligne écrite, il ne lui reste qu'à se fermer.
        state["worker"] = None
        if kind == "saute":
            note(text)
            return 0.04
        if kind == "erreur":
            state["failed"].append(state["name"])
            note("ERREUR " + state["name"] + "\n" + text.replace("\\n", "\n"))
            return 0.04
        note("durée : %s %.0f s" % (state["name"], time.time() - state["begun"]))
        window, area, space = view()
        if area:
            space.shading.color_type = "TEXTURE"  # Modèle fini : ses textures cuites.
            space.overlay.show_wireframes = False
            state["turn"] = math.radians(200)  # Aperçu toujours de trois quarts, façade visible.
        state["show"] = SHOW
    except Exception:  # Un modèle raté n'arrête pas les autres.
        if state["worker"]:
            state["worker"].kill()
            state["worker"].wait()
            state["worker"] = None
        state["failed"].append(state["name"])
        note("ERREUR " + state["name"] + "\n" + traceback.format_exc())
    return 0.02


bpy.app.timers.register(tick, first_interval=1.0, persistent=True)
