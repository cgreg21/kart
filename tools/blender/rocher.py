"""Rocher calcaire de la côte, 24 m de large : strates, failles, pied noirci par la mer, herbe sèche au sommet. Origine au niveau de l'eau."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cages import ball, cast
from maconnerie import *
from maconnerie import build as bake


def rock():
    def rough(p):
        """Volume général : ellipsoïde entaillé de failles verticales et de ressauts horizontaux."""
        q = p / v(12.0, 9.5, 10.5)
        r = np.maximum(length(q), 1e-5)
        lump = fbm(p * .11 + 3, 3) - .5
        cliff = np.abs(noise(p * v(.24, .03, .24) + 17) - .5)
        ledge = np.abs(np.mod(p[:, 1] / 3.1 + 1.4 * noise(p * v(.1, 0, .1) + 8), 1) - .5)
        return (r - 1) * 9.5 - 5.0 * lump - 3.0 * cliff + 1.3 * ledge

    def shape(p):
        return rough(p) - .4 * (noise(p * .7) - .5)

    net = ball((0, 0, 0), (1, 1, 1), 6)
    net.points = cast(rough, net.points * 0, net.points, 30.0)
    net.normals = V.gradient(rough, net.points, .5)

    def paint(p):
        n, strata = fbm(p * .3), noise(p * v(.12, 1.5, .12))
        c = mix(np.tile(v(.9, .72, .5), (len(p), 1)), np.tile(v(1.0, .92, .76), (len(p), 1)), np.clip(.55 * strata + .6 * n, 0, 1))
        c = mix(c, np.tile(v(.74, .46, .3), (len(p), 1)), smoothstep(.55, .8, noise(p * v(.25, .5, .25) + 40)) * .55)
        crack = smoothstep(.05, .0, np.abs(noise(p * v(.7, .16, .7) + 5) - .5))
        c = c * (1 - .22 * crack)[:, None] * (.94 + .1 * noise(p * 2))[:, None]
        up = V.gradient(rough, p, .4)[:, 1]
        turf = smoothstep(.62, .68, up + .35 * (n - .5)) * smoothstep(2.5, 4.5, p[:, 1])
        c = mix(c, mix(np.tile(v(.36, .62, .17), (len(p), 1)), np.tile(v(.66, .82, .28), (len(p), 1)), noise(p * 1.7)), turf)
        wet = smoothstep(2.4, .4, p[:, 1] + 1.8 * (n - .5))
        c = mix(c, np.tile(v(.3, .33, .27), (len(p), 1)), wet * .8)
        return c, np.clip(.92 - .5 * wet, .3, 1), 0.0, 0.0

    def relief(p):
        crack = smoothstep(.06, .0, np.abs(noise(p * v(.7, .16, .7) + 5) - .5))
        return -.1 * crack + .16 * noise(p * v(.6, 2.6, .6))
    made = piece("roche", shape, net, paint, relief)
    made.edge = 0.0  # Volume bosselé : ses distances sont approchées, les arêtes dessineraient un quadrillage.
    return made


def build():
    return bake("rocher", [rock], 1024, (.4, .12))


if __name__ == "__main__":
    studio.run(build())
