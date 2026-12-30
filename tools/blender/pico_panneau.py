"""Panneau de demi-tour que Pico tient devant lui quand un joueur roule à contresens.
Usage : tools/blender/build.sh pico_panneau. Modelé à sa place dans le repère de Pico : avant vers -Z, mêmes mesures que pico.blend."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import studio
import volumes as V
from volumes import box, cut, cylinder, mix, smoothstep, union, v

AT, HALF, RIM = v(0, .98, -.80), (.70, .48), .085
ORANGE, CREAM, RED, NAVY = (.98, .42, .08), (.98, .94, .84), (.86, .07, .06), (.04, .06, .16)


def flat(p):
    """Place sur le panneau, vu par le joueur : droite, haut."""
    return -(p[:, 0] - AT[0]), p[:, 1] - AT[1]


def arrow(p):
    """Distance, à plat, à la flèche : elle monte à droite, tourne et redescend à gauche."""
    x, y = flat(p)
    y = y - .045
    bend = np.abs(np.hypot(x, y) - .19)
    line = np.where(y > 0, bend, np.hypot(np.abs(x - .19), np.maximum(-.34 - y, 0)))
    left = np.hypot(np.abs(x + .19), np.maximum(-.08 - y, 0))
    body = np.minimum(line, np.where(y > 0, bend, left)) - .062
    tip = y + .34
    head = np.maximum(np.abs(x + .19) * .80 - tip * .60, tip - .27)  # Pointe en bas.
    return np.minimum(body, head)


def panel():
    plate = box(AT, (HALF[0], HALF[1], .028), .02)
    frame = cut(box(AT, (HALF[0], HALF[1], .05), .035), box(AT, (HALF[0] - RIM, HALF[1] - RIM, .2), .03), k=.01)
    sign = lambda p: np.maximum(arrow(p) - .002, np.abs(p[:, 2] - AT[2] + .035) - .022)
    bolts = [cylinder((s * .60, AT[1] + t * .385, -.875), (s * .60, AT[1] + t * .385, -.80), .022, .008) for s in (-1, 1) for t in (-1, 1)]
    shape = union(plate, frame, sign, *bolts, k=.004)

    def paint(p):
        x, y = flat(p)
        front = p[:, 2] < AT[2]
        edge = np.maximum(np.abs(x) - (HALF[0] - RIM), np.abs(y) - (HALF[1] - RIM))
        stripes = smoothstep(-.12, .12, np.sin((x + y) * 24))
        c = np.broadcast_to(v(*CREAM), (len(p), 3))
        c = mix(c, np.broadcast_to(v(*NAVY), c.shape), smoothstep(.022, .014, arrow(p)) * front)
        inside = smoothstep(.003, -.003, arrow(p)) * front
        c = mix(c, np.broadcast_to(v(*RED), c.shape), inside)
        c = mix(c, mix(np.broadcast_to(v(*ORANGE), c.shape), np.broadcast_to(v(*CREAM), c.shape), stripes), smoothstep(-.004, .004, edge))
        bolt = np.hypot(np.abs(x) - .60, np.abs(y) - .385) < .024
        c = np.where((bolt & front)[:, None], v(.72, .74, .78), c)
        c = np.where((~front & (edge < 0))[:, None], v(.30, .33, .38), c)
        return c.astype(np.float32), .88, 0.0, .55 * inside

    part = studio.Part("panneau", shape, AT - v(.76, .54, .11), AT + v(.76, .54, .09), .011, 5200, paint)
    return part


def build():
    yield from studio.build("pico_panneau", [panel], 1024)


if __name__ == "__main__":
    studio.run(build())
