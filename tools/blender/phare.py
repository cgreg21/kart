"""Phare de Porto Sole : 79 m, bandes rouges et crème, soubassement de pierre, fenêtres en niche, galerie sur consoles, lanterne et coupole."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maconnerie import *
from maconnerie import build as bake

RED, WHITE, BRONZE = v(.74, .1, .075), v(.95, .92, .85), v(.2, .47, .42)
SHAFT = [(-6, 12.6), (2.4, 12.2), (2.6, 12.7), (3.3, 12.7), (3.6, 12.1), (4.4, 10.6), (5.2, 10.1), (14, 9.5), (24, 8.85), (34, 8.25), (45, 7.6), (55.4, 7.05)]
HEAD = [(55.4, 7.05), (55.8, 7.5), (56.5, 7.5), (56.9, 7.1), (58.6, 7.3), (60.0, 8.5), (60.9, 10.3), (61.1, 10.8), (61.9, 10.8), (62.0, 10.4), (62.05, 5.4), (64.1, 5.3), (64.3, 5.7), (64.7, 5.7), (64.8, 5.05)]
GLASS = [(64.8, 5.05), (67.0, 5.05), (69.2, 5.05)]
DOME = [(69.2, 5.05), (69.4, 5.9), (70.0, 6.0), (70.3, 5.6), (71.9, 4.9), (73.4, 3.6), (74.5, 2.0), (75.0, .8), (75.5, .75), (75.9, 1.05), (76.5, 1.05), (76.9, .6), (77.1, .16), (81, .07)]
SIDES = 32
WINDOWS = [(11.5 + 7.6 * k, 40 + 83 * k) for k in range(6)]


def polar(p):
    return np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])


def niches(grow=0.0, top=0.0):
    """Fenêtres hautes à linteau rond, creusées dans le fût."""
    made = []
    for height, angle in WINDOWS:
        tunnel = archway(.95 + grow, height - 1.7 - grow, height + .8)
        made.append((tunnel, np.radians(angle)))

    def f(p):
        out = np.full(len(p), 9.0, F)
        r, a = polar(p)
        for (height, _), (tunnel, angle) in zip(WINDOWS, made):
            turn = np.mod(a - angle + np.pi, 2 * np.pi) - np.pi
            near = (np.abs(turn) < .5) & (np.abs(p[:, 1] - height) < 5)
            if near.any():
                q = np.stack([turn[near] * r[near], p[near, 1], np.zeros(near.sum(), F)], -1).astype(F)
                out[near] = np.minimum(out[near], tunnel(q))
        return out
    return f


def tower():
    solid, hole, trim = revolve(SHAFT), niches(), niches(.42)

    def shape(p):
        r, a = polar(p)
        body = solid(p)
        frame = np.maximum(body - .16, trim(p))          # Encadrement en saillie.
        carved = np.maximum(np.minimum(body, frame), -np.maximum(hole(p), -(body + .55)))
        return carved

    def look(p):
        r, a = polar(p)
        base = p[:, 1] < 5.0
        g, t, b = courses(a * 11.5, p[:, 1], 1.9, .85, .07)
        g2, t2, b2 = courses(a * 8.4, p[:, 1], 1.5, .72, .04)
        inside = hole(p) < .02
        return base, np.where(base, g, g2 * .45), np.where(base, t, t2), np.where(base, b, .3), inside, trim(p) < 0

    def paint(p):
        base, g, t, b, inside, trimmed = look(p)
        r, a = polar(p)
        band = np.mod(np.floor((p[:, 1] - 5.0) / 7.2), 2) == 0
        wear = fbm(p * .9)
        coat = np.where(band[:, None], RED, WHITE) * (.9 + .16 * t + .16 * (wear - .5))[:, None]
        rust = smoothstep(.54, .82, noise(p * v(1.1, .06, 1.1) + 5)) * .3
        coat = mix(coat, np.tile(v(.45, .29, .2), (len(p), 1)), rust)
        chip = smoothstep(.66, .72, fbm(p * 1.5 + 21)) * .8  # Enduit écaillé : la pierre reparaît.
        coat = mix(coat, stone(p, t, g), chip)
        rock = stone(p, t, g, damp=smoothstep(2.2, -1.5, p[:, 1] + 1.6 * wear))
        c = np.where(base[:, None], rock, coat)
        c = np.where((trimmed & ~base & ~inside)[:, None], stone(p, .8 + 0 * t, 0 * g), c)
        # Vitre à petits carreaux au fond des niches.
        pane = np.zeros(len(p), F)
        for height, angle in WINDOWS:
            turn = (np.mod(a - np.radians(angle) + np.pi, 2 * np.pi) - np.pi) * r
            bar = np.minimum(np.abs(np.mod(turn / .62 + .5, 1) - .5) * .62, np.abs(np.mod((p[:, 1] - height) / .8 + .5, 1) - .5) * .8)
            pane = np.maximum(pane, (np.abs(turn) < 1) * (np.abs(p[:, 1] - height) < 3) * smoothstep(.04, .07, bar))
        c = np.where(inside[:, None], mix(np.tile(v(.93, .9, .83), (len(p), 1)), np.tile(v(1.0, .72, .33), (len(p), 1)), pane), c)
        return c, np.where(inside, .25 + .4 * (1 - pane), .72 + .2 * chip).astype(F), 0.0, (inside * pane * .42).astype(F)

    def relief(p):
        base, g, t, b, inside, trimmed = look(p)
        chip = smoothstep(.64, .72, fbm(p * 1.5 + 21))
        return np.where(inside | (trimmed & ~base), 0, rough_stone(p, g, b * base) - .035 * chip * ~base).astype(F)
    # Boucles serrées aux changements de couleur : la silhouette reste ronde, les coutures suivent les bandes.
    return piece("fut", shape, turned(SHAFT, SIDES, cuts=(5, 8)), paint, relief)


def head():
    solid = revolve(HEAD)

    def look(p):
        r, a = polar(p)
        corbel = (np.abs(np.mod(a * 20 / (2 * np.pi), 1) - .5) < .26) & (p[:, 1] > 57.2) & (p[:, 1] < 60.9) & (r > 6)
        return r, a, corbel

    def paint(p):
        r, a, corbel = look(p)
        c = stone(p, .75 + .25 * corbel, 0 * r, light=v(.98, .93, .82))
        c = np.where(((p[:, 1] > 57) & (p[:, 1] < 60.9) & ~corbel & (r > 6))[:, None], c * .72, c)
        wall = (p[:, 1] > 62.1) & (r < 6)
        return np.where(wall[:, None], RED * (.9 + .2 * noise(p * 3))[:, None], c), .75, 0.0, 0.0

    def relief(p):
        r, a, corbel = look(p)
        planks = (np.abs(p[:, 1] - 62.03) < .08) & (r > 5.5)
        joint = 1 - smoothstep(.02, .05, np.abs(np.mod(a * 48 / (2 * np.pi), 1) - .5) * 2 * np.pi * r / 48)
        return .28 * corbel - .04 * joint * planks + .02 * (noise(p * 3) - .5)
    return piece("tete", solid, turned(HEAD, SIDES, cuts=(6, 9)), paint, relief)


def lantern():
    solid = revolve(GLASS + [(69.21, 1.0)])

    def bars(p):
        r, a = polar(p)
        across = np.abs(np.mod(a * 12 / (2 * np.pi) + p[:, 1] / 4.4, 1) - .5) * 2 * np.pi * 5 / 12
        other = np.abs(np.mod(a * 12 / (2 * np.pi) - p[:, 1] / 4.4, 1) - .5) * 2 * np.pi * 5 / 12
        return smoothstep(.13, .08, np.minimum(np.minimum(across, other), np.minimum(p[:, 1] - 64.8, 69.2 - p[:, 1])))

    def paint(p):
        b = bars(p)
        warm = mix(np.tile(v(1, .78, .34), (len(p), 1)), np.tile(v(1, .96, .78), (len(p), 1)), smoothstep(2.0, .3, np.abs(p[:, 1] - 67)))
        return mix(warm, np.tile(v(.12, .11, .1), (len(p), 1)), b), .2 + .3 * b, .6 * b, .95 * (1 - b)
    return piece("lanterne", solid, turned(GLASS, 24), paint, lambda p: .08 * bars(p), .8)


def dome():
    solid = revolve(DOME)

    def ribs(p):
        r, a = polar(p)
        return smoothstep(.16, .08, np.abs(np.mod(a * 12 / (2 * np.pi), 1) - .5) * 2 * np.pi * r / 12) * (p[:, 1] > 70.2) * (p[:, 1] < 75)

    def paint(p):
        old = fbm(p * v(1.2, .5, 1.2))
        c = mix(np.tile(BRONZE, (len(p), 1)), np.tile(v(.42, .68, .6), (len(p), 1)), smoothstep(.42, .75, old))
        c = mix(c, np.tile(v(.36, .22, .12), (len(p), 1)), smoothstep(.45, .25, old) * .7)
        gold = (p[:, 1] > 75.2)
        return np.where(gold[:, None], v(.95, .7, .25), c * (1 - .12 * ribs(p))[:, None]), np.where(gold, .3, .5).astype(F), np.where(gold, .9, .55).astype(F), 0.0
    return piece("coupole", solid, turned(DOME, 24, cuts=(3,)), paint, lambda p: .1 * ribs(p) + .01 * noise(p * 5), .9)


def rail():
    """Garde-corps de la galerie."""
    posts = 16
    top, low = ring3(10.45, 63.35, .11), ring3(10.45, 62.7, .07)
    cages = [torus((0, 63.35, 0), (0, 1, 0), 10.45, .11, SIDES, 4), torus((0, 62.7, 0), (0, 1, 0), 10.45, .07, SIDES, 3)]
    stakes = []
    for k in range(posts):
        a = 2 * np.pi * k / posts
        x, z = 10.45 * np.sin(a), 10.45 * np.cos(a)
        cages.append(lathe((x, 61.9, z), (0, 1, 0), [(0, .13), (1.45, .13)], 4))
        stakes.append((x, z))

    def shape(p):
        r, a = polar(p)
        near = np.mod(a * posts / (2 * np.pi) + .5, 1) - .5
        stake = np.hypot(near * 2 * np.pi * 10.45 / posts, r - 10.45) - .13
        return np.minimum(np.minimum(top(p), low(p)), np.maximum(stake, p[:, 1] - 63.4))
    cage = join(*[c.on(shape, settle=False) if c.normals is None else c for c in cages])
    return piece("rambarde", shape, cage, lambda p: (np.tile(v(.93, .93, .9), (len(p), 1)) * (.85 + .2 * noise(p * 3))[:, None], .45, .2, 0.0), lambda p: 0 * p[:, 0], 1.0)


def ring3(big, height, small_):
    return lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - big, p[:, 1] - height) - small_


def build():
    return bake("phare", [tower, head, lantern, dome, rail], 2048)


if __name__ == "__main__":
    studio.run(build())
