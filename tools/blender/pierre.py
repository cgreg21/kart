"""Carreaux qui se répètent sans couture, sans maillage : pierre de taille (6,6 x 6 m) des ouvrages, tuiles (4,08 x 4,96 m) des salles.
Usage : blender --background --python tools/blender/pierre.py"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maconnerie as M
import studio
from maconnerie import stone
from volumes import F, noise, smoothstep, v

SIZE = 1024


def grid(wide, high):
    x, y = np.meshgrid((np.arange(SIZE) + .5) / SIZE * wide, (np.arange(SIZE) + .5) / SIZE * high)
    return x.ravel().astype(F), y.ravel().astype(F)


def seamless(f, u, h, wide, high):
    """Fond les bords opposés du carreau : `f(points)` -> tableau."""
    a, b, out = smoothstep(.8, 1, u / wide), smoothstep(.8, 1, h / high), 0
    for i, wx in ((0, 1 - a), (1, a)):
        for j, wy in ((0, 1 - b), (1, b)):
            got = f(np.stack([u - i * wide, h - j * high, 0 * u + 3.3], -1).astype(F))
            out = out + got * ((wx * wy)[:, None] if got.ndim > 1 else wx * wy)
    return out


def store(name, colour, height, rough, wide, high, depth):
    height = height.reshape(SIZE, SIZE)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * wide / SIZE)
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / (2 * high / SIZE)
    normal = np.stack([-dx, -dy, np.ones_like(dx)], -1)
    normal /= np.linalg.norm(normal, axis=-1)[..., None]
    soft = sum(np.roll(height, (a, b), (0, 1)) for a in range(-8, 9, 4) for b in range(-8, 9, 4)) / 25
    shade = np.clip(1 - np.clip(soft - height, 0, 1) / depth, .3, 1)
    studio._save(name + "_couleur", colour.reshape(SIZE, SIZE, 3).astype(F))
    studio._save(name + "_relief", (normal * .5 + .5).astype(F))
    studio._save(name + "_matiere", np.stack([shade, rough.reshape(SIZE, SIZE), 0 * shade], -1).astype(F))


# Pierre : rang et colonne pris modulo le carreau.
u, h = grid(6.6, 6.0)
row = np.floor(h / .5)
lean = u / 1.1 + .5 * np.mod(row, 2) + .22 * M.hash2(row, 3.1)
col = np.floor(lean)
d = np.minimum((.5 - np.abs(lean - col - .5)) * 1.1, (.5 - np.abs(h / .5 - row - .5)) * .5)
groove, tone, bulge = 1 - smoothstep(.012, .045, d), M.hash2(row, np.mod(col, 6)), smoothstep(0, .16, d)
store("pierre", seamless(lambda p: stone(p, tone, groove, light=v(.98, .9, .76)), u, h, 6.6, 6.0),
    seamless(lambda p: M.rough_stone(p, groove, bulge), u, h, 6.6, 6.0) + .03 * (tone - .5) * (1 - groove), .9 - .1 * tone, 6.6, 6.0, .07)

# Tuiles canal : douze de large, huit rangs, la pente vers le bas du carreau.
u, h = grid(4.08, 4.96)
col = np.floor(u / .34)
down = h / .62 + .35 * M.hash2(col, 9.0)
row = np.mod(np.floor(down), 8)
x, y = u / .34 - col - .5, down - np.floor(down)
dome = np.sqrt(np.clip(1 - (x * 2.15) ** 2, 0, 1))
tone = M.hash2(row, col)


def fired(p):
    c = np.tile(v(.8, .37, .19), (len(p), 1)) * (1 + .3 * (M.fbm(p * 2) - .5))[:, None]
    c = c + (v(.93, .6, .36) - c) * (tone * .7)[:, None]
    c = c + (v(.56, .26, .17) - c) * (smoothstep(.6, .95, M.hash2(col, row + 3)) * .7)[:, None]
    return c * (.4 + .6 * dome)[:, None] * (1 - .4 * smoothstep(.12, 0, y))[:, None]


store("tuiles", seamless(fired, u, h, 4.08, 4.96), .1 * dome + .035 * y, .8 + .1 * tone, 4.08, 4.96, .12)
