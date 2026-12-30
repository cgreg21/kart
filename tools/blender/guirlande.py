"""Grappe de citrons et son feuillage, 3 m de haut, pendue par l'origine. Construite au quart : feuilles et fruits sont trop fins pour le vingtième."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maconnerie
maconnerie.SCALE = 4.0
from cages import ball, sweep
from maconnerie import *
from maconnerie import build as bake

luck = np.random.default_rng(7)


def bunch():
    lemons, leaves = [], []
    for k in range(8):
        a, y = k * 2.4, -.45 - 2.3 * k / 7
        lemons.append((v(.42 * np.cos(a), y, .42 * np.sin(a)) * v(1, 1, 1), .23 + .05 * luck.random()))
    for k in range(26):
        a, y = k * 2.39996, .1 - 2.5 * k / 25
        out = v(np.cos(a), -.25 - .5 * luck.random(), np.sin(a))
        out /= np.linalg.norm(out)
        leaves.append((v(.16 * np.cos(a), y, .16 * np.sin(a)), out, .62 + .3 * luck.random()))
    cages, fruit_shapes, blades = [], [], []
    for c, r in lemons:
        cage = ball(c, (r * .86, r * 1.28, r * .86), 2)
        f = V.ellipsoid(c, (r * .86, r * 1.28, r * .86))
        cage.on(f)
        cages.append(cage)
        fruit_shapes.append(f)
    for root, out, size in leaves:
        side = np.cross(out, v(0, 1, 0)); side /= np.linalg.norm(side)
        up = np.cross(side, out)
        rows, normals = [], []
        for t, w in ((0, .05), (.3, .27), (.7, .24), (1, .03)):
            middle = root + out * size * t - v(0, 1, 0) * size * .34 * t * t
            lean = up * np.cos(.6 * t) + out * np.sin(.6 * t)
            rows.append([middle - side * w * size * 1.25 + lean * .05 * w, middle + side * w * size * 1.25 + lean * .05 * w])
            normals += [lean, lean]
        cages.append(plate(rows, np.array(normals, F)))
        blades.append((root, out, side, up, size))
    stem = lambda p: V.along(np.array([(0, .15, 0), (.03, -1.2, .02), (0, -2.5, 0)], F), p)[0] - .05
    cages.append(sweep([(0, .15, 0), (.03, -1.2, .02), (0, -2.5, 0)], [.06, .03], 4).on(stem, settle=False))
    fruit = V.union(*fruit_shapes)

    def nearest(p):
        """Feuille la plus proche : abscisse, écart à la nervure, distance."""
        best, t, w, k = np.full(len(p), 9.0, F), np.zeros(len(p), F), np.zeros(len(p), F), np.zeros(len(p), F)
        for i, (root, out, side, up, size) in enumerate(blades):
            q = p - root
            a = q @ out / size
            b = q @ side / size
            d = np.abs(q @ up + size * .34 * a * a * abs(up[1])) + np.maximum(np.abs(b) - .26, 0) + np.maximum(np.abs(a - .5) - .5, 0)
            near = d < best
            best[near], t[near], w[near], k[near] = d[near], a[near], b[near], i
        return best, t, w, k

    def shape(p):  # Les feuilles sont des lames sans épaisseur : seuls fruits et tige ramènent les points à eux.
        return np.minimum(fruit(p), stem(p))

    def paint(p):
        d, t, w, k = nearest(p)
        ripe = fruit(p) < .02
        wood = stem(p) < .012
        vein = np.maximum(smoothstep(.022, .008, np.abs(w)), .6 * smoothstep(.12, .04, np.abs(np.mod(t * 7 - np.abs(w) * 9, 1) - .5)))
        leaf = mix(np.tile(v(.13, .46, .12), (len(p), 1)), np.tile(v(.48, .76, .2), (len(p), 1)), np.clip(.2 + .5 * hash2(k, 1) + .4 * noise(p * 6), 0, 1))
        leaf = mix(leaf, np.tile(v(.72, .9, .4), (len(p), 1)), vein * .55)
        skin = v(1.0, .8, .1) * 1.06 * (.88 + .16 * noise(p * 30))[:, None]
        c = np.where(wood[:, None], v(.33, .24, .13), leaf)
        return np.where(ripe[:, None], skin, c), np.where(ripe, .38, .55).astype(F), 0.0, 0.0
    made = piece("grappe", shape, join(*cages), paint, lambda p: .006 * noise(p * 34) * (fruit(p) < .03))
    made.edge = 0.0  # Lames sans épaisseur : pas d'arêtes à souligner.
    return made


def build():
    return bake("guirlande", [bunch], 512, (.45, .2))


if __name__ == "__main__":
    studio.run(build())
