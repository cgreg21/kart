"""Tronçon de pile (3,2 x 8 x 3 m) qui s'empile : assises en relief, chaînage d'angle, bandeau."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maconnerie import *
from maconnerie import build as bake

X, Z, TOP = 1.6, 1.5, 8.0


def shaft():
    quoin = [block((sx * X - .55, 0, sz * Z - .55), (sx * X + (.1 if sx > 0 else .55) - (0 if sx > 0 else .0), TOP, sz * Z + .1)) for sx in (1,) for sz in (1,)]
    body = block((-X, 0, -Z), (X, TOP, Z))
    band = block((-X - .3, TOP - .6, -Z - .3), (X + .3, TOP, Z + .3))
    corner = lambda p: quoin[0](np.stack([np.abs(p[:, 0]), p[:, 1], np.abs(p[:, 2])], -1))
    shape = V.union(body, corner, band)
    cage = join(crate((-X, 0, -Z), (X, TOP - .6, Z), ("-y", "+y")), crate((-X - .3, TOP - .6, -Z - .3), (X + .3, TOP, Z + .3)))

    def look(p):
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], 1.05, 7.4 / 13)
        edge = np.minimum(np.abs(np.abs(p[:, 0]) - X), 9) + np.minimum(np.abs(np.abs(p[:, 2]) - Z), 9) < .66
        row = np.floor(p[:, 1] / (7.4 / 7))
        g2 = 1 - smoothstep(.012, .06, (.5 - np.abs(p[:, 1] / (7.4 / 7) - row - .5)) * 7.4 / 7)
        band = p[:, 1] > TOP - .62
        g = np.where(band, 0, np.where(edge, g2, g))
        return g, np.where(edge | band, .75 + .25 * hash2(row), t), np.where(edge | band, 1, b)

    def paint(p):
        g, t, b = look(p)
        return stone(p, t, g), .88 - .08 * t, 0.0, 0.0

    def relief(p):
        g, t, b = look(p)
        return rough_stone(p, g, b) + .05 * (t - .5) * (1 - g)
    return piece("fut", shape, cage, paint, relief)


def build():
    return bake("pile", [shaft], 512, ())


if __name__ == "__main__":
    studio.run(build())
