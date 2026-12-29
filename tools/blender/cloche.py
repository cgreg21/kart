"""Grosse cloche de bronze et son joug, suspendue par l'origine : elle se balance autour de X."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maconnerie import *
from maconnerie import build as bake

BELL = [(-3.95, .12), (-3.95, .32), (-3.55, .36), (-3.35, .12), (-1.0, .1), (-3.3, 1.55), (-3.5, 1.72), (-3.55, 1.95), (-3.3, 1.86), (-2.9, 1.5), (-2.1, 1.16), (-1.2, .98), (-.72, .82), (-.5, .45), (-.46, .1)]


def bell():
    outer = revolve([(-3.5, 1.9), (-3.3, 1.86), (-2.9, 1.5), (-2.1, 1.16), (-1.2, .98), (-.72, .82), (-.46, .1)])
    cage = turned(BELL, 20, cuts=(4, 7))

    clapper = revolve([(-3.95, .32), (-3.55, .36), (-3.35, .12), (-1.0, .1)])

    def shape(p):  # Coque épaisse de 30 cm, et battant.
        d = outer(p)
        return np.minimum(np.maximum(d, -(d + .3)), clapper(p))

    def paint(p):
        old = fbm(p * v(2, 1, 2) + 4)
        c = mix(np.tile(v(.62, .4, .15), (len(p), 1)), np.tile(v(.24, .42, .34), (len(p), 1)), smoothstep(.55, .8, old) * .7)
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        lines = np.maximum(smoothstep(.05, .02, np.abs(p[:, 1] + 1.35)), smoothstep(.05, .02, np.abs(p[:, 1] + 2.55)))
        return c * (1 - .35 * lines)[:, None], .34 + .3 * smoothstep(.5, .8, old), .85, 0.0

    def relief(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        lines = np.maximum(smoothstep(.07, .03, np.abs(p[:, 1] + 1.35)), smoothstep(.07, .03, np.abs(p[:, 1] + 2.55)))
        letters = (np.abs(p[:, 1] + 1.62) < .13) & (hash2(np.floor(a * 26 / (2 * np.pi) * 2.5), 2) > .35)
        return .04 * lines + .03 * letters
    made = piece("robe", shape, cage, paint, relief)
    return made


def yoke():
    shape = block((-1.9, -.5, -.42), (1.9, .35, .42))
    grain = lambda p: noise(p * v(.8, 9, 9))
    iron = lambda p: np.abs(np.abs(p[:, 0]) - .8) < .12
    return piece("joug", shape, crate((-1.9, -.5, -.42), (1.9, .35, .42)),
            lambda p: (np.where(iron(p)[:, None], v(.12, .12, .13), v(.36, .22, .12) * (.7 + .6 * grain(p))[:, None]), .7, (iron(p) * .7).astype(F), 0.0),
            lambda p: .03 * iron(p) + .015 * grain(p))


def build():
    return bake("cloche", [bell, yoke], 512)


if __name__ == "__main__":
    studio.run(build())
