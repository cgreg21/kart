"""Construction à l'écran : blender --python tools/blender/live.py
Attend un nom de modèle dans build/maillage/ordre.txt, puis montre chaque étape. La vue tourne doucement pendant la sculpture ;
elle s'arrête dès qu'on l'oriente soi-même."""
import importlib
import math
import os
import sys
import traceback

import bpy
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
DESK = os.path.join(HERE, "..", "..", "build", "maillage")
ORDER, JOURNAL = os.path.join(DESK, "ordre.txt"), os.path.join(DESK, "journal.txt")
os.makedirs(DESK, exist_ok=True)
state = {"seen": 0.0, "steps": None, "wait": 0, "turn": math.radians(215), "last": None, "manual": False, "text": "En attente"}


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
    region = space.region_3d
    region.view_location = Vector((0.05, -0.05, 0.95))
    region.view_distance = 2.3
    region.view_perspective = "PERSP"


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
    state["last"] = region.view_rotation.copy()
    area.header_text_set("Atelier kart : " + state["text"])
    area.tag_redraw()


def tick():
    try:
        if state["steps"] is None:
            if os.path.exists(ORDER) and os.path.getmtime(ORDER) != state["seen"]:
                state["seen"] = os.path.getmtime(ORDER)
                name = open(ORDER).read().strip()
                for module in ("volumes", "studio", name):
                    if module in sys.modules:
                        del sys.modules[module]
                import studio
                studio.clear()
                dress()
                state["manual"], state["last"] = False, None
                note("début : " + name)
                state["steps"] = importlib.import_module(name).build()
            return 0.3
        orbit()
        state["wait"] += 1
        if state["wait"] >= 22:  # Une petite seconde pour regarder chaque pièce.
            state["wait"] = 0
            note(next(state["steps"]))
    except StopIteration:
        state["steps"] = None
        note("FIN")
    except Exception:
        state["steps"] = None
        note("ERREUR\n" + traceback.format_exc())
    return 0.04


bpy.app.timers.register(tick, first_interval=1.0, persistent=True)
