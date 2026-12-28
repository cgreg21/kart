"""Roue du K-01, axe X, rayon 1 et demi-largeur 0,5 : KartVisuals la met à l'échelle de chaque essieu.
D'après la planche : pneu gonflé à fines rainures, jante sarcelle creuse, moyeu acier."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from studio import Part
from volumes import *

TEAL, STEEL = v(.07, .6, .56), v(.66, .65, .64)


def polar(p):
    return np.abs(p[:, 0]), np.hypot(p[:, 1], p[:, 2]), np.arctan2(p[:, 2], p[:, 1])


def tyre():
    def shape(p):
        x, r, a = polar(p)
        d = np.stack([x - .5, np.abs(r - .745) - .255], -1) + .16
        body = length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - .16
        for at in (.1, .27):  # Rainures de la bande de roulement.
            body = np.maximum(body, -(np.hypot(x - at, r - 1.0) - .02))
        return body

    def paint(p):
        x, r, a = polar(p)
        n = noise(p * 18)
        lines = smoothstep(.008, .002, np.abs(r - .68)) + smoothstep(.008, .002, np.abs(r - .86)) * (x > .3)
        return v(.17, .16, .165) * (.88 + .24 * n + .12 * smoothstep(.9, 1, r) - .3 * lines)[:, None], .82, 0.0, 0.0

    def relief(p):
        x, r, a = polar(p)
        return -.012 * (smoothstep(.014, .004, np.abs(r - .68)) + smoothstep(.014, .004, np.abs(r - .86))) * (x > .3)
    return Part("pneu", shape, (-.56, -1.06, -1.06), (.56, 1.06, 1.06), .031, 1000, paint, relief)


def rim():
    def dish(p):
        x, r, a = polar(p)
        wall = np.stack([np.abs(r - .475) - .03, x - .47], -1) + .02
        wall = length(np.maximum(wall, 0)) + np.minimum(wall.max(-1), 0) - .02
        lip = np.hypot(r - .48, x - .455) - .045
        plate = np.stack([r - .46, x - .3 + .12 * smoothstep(.12, .42, r)], -1).max(-1)
        holes = np.hypot(r * np.cos(np.mod(a, np.pi * .4) - np.pi * .2) - .31, r * np.sin(np.mod(a, np.pi * .4) - np.pi * .2)) - .052
        return np.minimum(np.minimum(wall, lip), np.maximum(plate, -np.maximum(holes, .14 - x)))

    def hub(p):
        x, r, a = polar(p)
        d = np.stack([r - .15, x - .4], -1) + .05
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - .05

    def paint(p):
        x, r, a = polar(p)
        steel = (hub(p) < dish(p))[:, None]
        n = noise(p * 14)
        light = .86 + .2 * smoothstep(.42, .5, r) + .08 * n
        c = np.where(steel, STEEL, TEAL) * light[:, None]
        return c, np.where(steel[:, 0], .3, .34).astype(F), np.where(steel[:, 0], .85, .1).astype(F), 0.0
    return Part("jante", union(dish, hub, k=.03), (-.56, -.6, -.6), (.56, .6, .6), .021, 800, paint)


def build():
    return studio.build("roue", [tyre, rim], 512)


if __name__ == "__main__":
    studio.run(build())
