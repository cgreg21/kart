"""Roue du K-03 Volt, axe X, rayon 1 et demi-largeur 0,5 comme roue.py : flanc noir, anneau lumineux, jante sombre à six branches."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from cages import *
from studio import Retopo
from volumes import *


def polar(p):
    return p[:, 0], np.hypot(p[:, 1], p[:, 2]), np.arctan2(p[:, 2], p[:, 1])


def wheel():
    """Une seule pièce tournée. Le flanc extérieur est vers +X ; l'autre, tourné vers le kart, est un simple disque."""
    outer = [(.4, .1), (.4, .2), (.29, .235), (.37, .555), (.47, .6), (.5, .71), (.47, .9), (.37, .985), (.2, 1.0)]
    profile = outer + [(-.36, .99), (-.47, .9), (-.5, .7), (-.42, .55)]
    edge = np.array(profile, F)

    def shape(p):
        """Distance au profil, dans le plan (axe, rayon)."""
        q = np.stack([p[:, 0], np.hypot(p[:, 1], p[:, 2])], -1)
        line = np.concatenate([[(.4, 0)], edge, [(-.42, 0)]]).astype(F)
        best, within = np.full(len(q), 9, F), np.zeros(len(q), bool)
        for a, b in zip(line[:-1], line[1:]):
            t = np.clip((q - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            best = np.minimum(best, length(q - a - t[:, None] * (b - a)))
            crosses = ((a[0] > q[:, 0]) != (b[0] > q[:, 0]))
            within ^= crosses & (q[:, 1] < a[1] + (b[1] - a[1]) * (q[:, 0] - a[0]) / (b[0] - a[0] + 1e-9))
        return np.where(within, -best, best)
    cage = lathe((0, 0, 0), (1, 0, 0), profile, 20, True, True, cuts=(4, 9))
    # Normales du profil, adoucies d'une boucle à l'autre ; arête vive au bord de la cuvette.
    slope = np.gradient(edge, axis=0)
    n = np.stack([slope[:, 1], -slope[:, 0]], -1)
    n /= np.linalg.norm(n, axis=1)[:, None]
    n[0], n[-1] = (1, 0), (-1, 0)
    ray = cage.points * v(0, 1, 1)
    ray /= length(ray)[:, None]
    row = np.repeat(np.arange(len(edge)), 20)
    cage.normals = (n[row, :1] * v(1, 0, 0) + n[row, 1:] * ray).astype(F)

    def paint(p):
        x, r, a = polar(p)
        n = noise(p * 18)
        c = np.tile(v(.15, .145, .155), (len(p), 1)) * (.88 + .24 * n)[:, None]
        spoke = smoothstep(.12, .08, np.abs(np.mod(a / (np.pi / 3), 1) - .5) * r * 1.1)
        dish = (r < .61) & (x < .47)
        metal = mix(np.tile(v(.1, .1, .11), (len(p), 1)), np.tile(v(.4, .39, .42), (len(p), 1)), np.maximum(spoke, (r < .2).astype(F)))
        c = np.where(dish[:, None], metal, c)
        halo = smoothstep(.052, .042, np.abs(r - .66)) * (x > .4)
        return mix(c, np.tile(v(.25, 1, .97), (len(p), 1)), halo), np.where(dish, .35, .8).astype(F), (.7 * dish * np.maximum(spoke, r < .2)).astype(F), halo

    def relief(p):
        x, r, a = polar(p)
        tread = smoothstep(.03, .008, np.abs(np.abs(x) - .2)) + smoothstep(.03, .01, np.abs(np.mod(a / (np.pi / 9), 1) - .5) * .35) * (np.abs(x) > .2)
        return -.02 * np.clip(tread, 0, 1) * (r > .93) - .012 * smoothstep(.02, .006, np.abs(r - .85)) * (x > .4)
    return Retopo("roue", shape, cage, paint, relief)


def build():
    return studio.build("roue_volt", [wheel], 512)


if __name__ == "__main__":
    studio.run(build())
