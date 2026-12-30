"""Travée d'aqueduc (20 x 11 x 3 m, origine au milieu de la base) : claveaux, impostes, corniche, assises en relief."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maconnerie import *
from maconnerie import build as bake

HALF, TOP, OPEN, SPRING, DEPTH = 10.0, 11.0, 7.6, 2.0, 3.0


def bay():
    ring = lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 1] - SPRING) - OPEN - 1.05, OPEN - np.hypot(p[:, 0], p[:, 1] - SPRING)), np.maximum(np.abs(p[:, 2]) - DEPTH / 2 - .14, SPRING - p[:, 1]))
    key = block((-.62, SPRING + OPEN - .02, -DEPTH / 2 - .26), (.62, SPRING + OPEN + 1.25, DEPTH / 2 + .26))
    wall = V.cut(block((-HALF, 0, -DEPTH / 2), (HALF, TOP, DEPTH / 2)), archway(OPEN, -9, SPRING))
    shape = V.union(wall, ring, key)

    def look(p):
        r, a = np.hypot(p[:, 0], p[:, 1] - SPRING), np.arctan2(p[:, 1] - SPRING, p[:, 0])
        vault = (r < OPEN + 1.06) & (p[:, 1] > SPRING)
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], 1.7, .82)
        g2, t2, b2 = courses(r * 0 + p[:, 2] + 40, a * OPEN / 1.0, 1.5, OPEN * np.pi / 17)  # Un claveau par rang.
        face = np.abs(p[:, 2]) > DEPTH / 2 - .02
        g2 = np.where(face, 1 - smoothstep(.012, .05, (.5 - np.abs(np.mod(a * 17 / np.pi, 1) - .5)) * np.pi / 17 * OPEN), g2)
        g2 = np.maximum(g2, face * (1 - smoothstep(.0, .06, np.abs(r - OPEN - 1.05))))
        t2 = np.where(face, hash2(np.floor(a * 17 / np.pi), 5.0), t2)
        return np.where(vault, g2, g), np.where(vault, .35 + .65 * t2, t), np.where(vault, b2, b), vault

    def paint(p):
        g, t, b, vault = look(p)
        c = stone(p, t, g)
        c = c * (1.0 - .22 * smoothstep(1.2, 0, TOP - .9 - p[:, 1]) * (p[:, 1] < TOP - .9))[:, None]  # Coulure sous la corniche.
        return c, .88 - .08 * t, 0.0, 0.0

    def relief(p):
        g, t, b, vault = look(p)
        return rough_stone(p, g, b) + .05 * (t - .5) * (1 - g)
    return piece("travee", shape, arch_wall(HALF, 0, TOP - .9, OPEN, SPRING, DEPTH, 12, sides=False, roof=False), paint, relief)


def trims():
    """Corniche moulurée et impostes."""
    z = DEPTH / 2
    cornice = V.union(block((-HALF, TOP - .9, -z - .35), (HALF, TOP - .45, z + .35)), block((-HALF, TOP - .45, -z - .6), (HALF, TOP, z + .6)))
    imposts = [block((s * HALF - (3.0 if s > 0 else 0), SPRING - .45, -z - .3), (s * HALF + (0 if s > 0 else 3.0), SPRING, z + .3)) for s in (-1, 1)]
    shape = V.union(cornice, *imposts)
    dentil = lambda p: (np.abs(np.mod(p[:, 0] / .8, 1) - .5) < .27) & (p[:, 1] < TOP - .5) & (p[:, 1] > TOP - .8)
    cage = join(crate((-HALF, TOP - .9, -z - .35), (HALF, TOP - .45, z + .35), ("-x", "+x", "+y")),
                crate((-HALF, TOP - .45, -z - .6), (HALF, TOP, z + .6), ("-x", "+x")),
                crate((-HALF, SPRING - .45, -z - .3), (-HALF + 3.0, SPRING, z + .3), ("-x",)),
                crate((HALF - 3.0, SPRING - .45, -z - .3), (HALF, SPRING, z + .3), ("+x",)))

    def paint(p):
        joint = 1 - smoothstep(.012, .045, (.5 - np.abs(np.mod(p[:, 0] / 1.6, 1) - .5)) * 1.6)
        c = stone(p, .6 + .4 * hash2(np.floor(p[:, 0] / 1.6)), joint, light=v(1.0, .92, .72))
        return c * (1 - .3 * (dentil(p) == 0) * (p[:, 1] < TOP - .46) * (p[:, 1] > TOP - .9))[:, None], .8, 0.0, 0.0

    def relief(p):
        joint = 1 - smoothstep(.012, .045, (.5 - np.abs(np.mod(p[:, 0] / 1.6, 1) - .5)) * 1.6)
        return .1 * dentil(p) - .03 * joint + .02 * (noise(p * 4.0) - .5)
    return piece("corniche", shape, cage, paint, relief, 1.0)


def build():
    return bake("arche", [bay, trims], 1024, (.62, .32))


if __name__ == "__main__":
    studio.run(build())
