"""Campanile de Porto Sole : la route traverse la tour à 46 m de haut, selon Z. Enduit doré, chaînages de pierre, horloges, chambre des cloches,
coupole de majolique. Origine au sol, au centre."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maconnerie import *
from maconnerie import build as bake

HALF, FLOOR, SPRING, CROWN, OPEN = 8.1, 45.4, 56.0, 62.5, 5.2
PLASTER, LIGHT = v(.93, .66, .38), v(.97, .8, .54)
WINDOWS = [(22.6, 1.5), (37.6, 1.5)]
CLOCK = (54.6, 3.4)


def face(p):
    """Repère d'une façade : écart à son axe, hauteur, distance au centre. Les quatre côtés se valent."""
    ax, az = np.abs(p[:, 0]), np.abs(p[:, 2])
    side = ax > az
    return np.where(side, p[:, 2], p[:, 0]), p[:, 1], np.maximum(ax, az), side


def quoins(u, y, d, half):
    """Chaînage d'angle : pierres longues et courtes en alternance."""
    row = np.floor(y / .95)
    reach = np.where(np.mod(row, 2) == 0, 1.75, 1.1)
    edge = half - np.abs(u)
    joint = 1 - smoothstep(.02, .06, (.5 - np.abs(y / .95 - row - .5)) * .95)
    return edge < reach, np.maximum(joint, 1 - smoothstep(.0, .06, np.abs(edge - reach))) * (edge < reach + .03), hash2(row, np.sign(u))


def plaster(p, y, wear=1.0):
    n = fbm(p * .45)
    c = mix(np.tile(PLASTER, (len(p), 1)), np.tile(LIGHT, (len(p), 1)), smoothstep(.3, .75, n))
    streak = smoothstep(.55, .8, noise(p * v(1.2, .07, 1.2) + 3)) * .26
    c = mix(c, np.tile(v(.55, .36, .22), (len(p), 1)), streak)
    chip = smoothstep(.64, .7, fbm(p * 1.1 + 31)) * wear
    return c * (.93 + .12 * noise(p * 6))[:, None], chip


def shaft():
    body = block((-HALF, 4, -HALF), (HALF, FLOOR, HALF))
    foot = block((-HALF - .8, -2, -HALF - .8), (HALF + .8, 4, HALF + .8))
    belts = [block((-HALF - .5, y, -HALF - .5), (HALF + .5, y + .8, HALF + .5)) for y in (15.4, 30.4, 44.6)]

    def opening(p, grow=0.0):
        u, y, d, side = face(p)
        q = np.stack([u, y, 0 * u], -1).astype(F)
        out = np.full(len(p), 9.0, F)
        for height, wide in WINDOWS:
            out = np.minimum(out, archway(wide + grow, height - 3 - grow, height + 1)(q))
        return out

    def shape(p):
        u, y, d, side = face(p)
        walls = V.union(body, foot, *belts)(p)
        frame = np.maximum(d - HALF - .22, opening(p, .5))
        return np.maximum(np.minimum(walls, np.maximum(frame, 4 - d)), -np.maximum(opening(p), HALF - .55 - d))

    cage = join(crate((-HALF - .8, -2, -HALF - .8), (HALF + .8, 4, HALF + .8), ("-y",)), crate((-HALF, 4, -HALF), (HALF, FLOOR, HALF), ("-y", "+y")),
                *[crate((-HALF - .5, y, -HALF - .5), (HALF + .5, y + .8, HALF + .5)) for y in (15.4, 30.4, 44.6)])

    def look(p):
        u, y, d, side = face(p)
        corner, joint, tone = quoins(u, y, d, HALF)
        belt = (d > HALF + .3) & (y > 4)
        base = y < 4.02
        g, t, b = courses(u + 40 * side, y, 1.7, .8, .06)
        hole, trim = opening(p), opening(p, .5) < .02
        return u, y, d, corner & ~belt, joint, tone, belt, base, g, t, b, hole < .03, trim

    def paint(p):
        u, y, d, corner, joint, tone, belt, base, g, t, b, inside, trim = look(p)
        c, chip = plaster(p, y)
        c = mix(c, stone(p, t, g), chip)
        solid = corner | belt | trim
        c = np.where(solid[:, None], stone(p, .55 + .45 * tone, np.where(corner, joint, 0)), c)
        c = np.where(base[:, None], stone(p, t, g, damp=smoothstep(1.8, -1, y)), c)
        slat = np.abs(np.mod(y / .28, 1) - .5) * 2      # Persiennes vertes.
        leaf = np.where(np.abs(u) < .06, .25, .75 + .3 * slat)
        c = np.where(inside[:, None], v(.13, .4, .33) * leaf[:, None], c)
        return c, np.where(inside, .55, .87).astype(F), 0.0, 0.0

    def relief(p):
        u, y, d, corner, joint, tone, belt, base, g, t, b, inside, trim = look(p)
        chip = smoothstep(.62, .7, fbm(p * 1.1 + 31))
        wall = -.05 * chip + .02 * (noise(p * 2) - .5)
        return np.where(inside, .05 * np.mod(y / .28, 1), np.where(base, rough_stone(p, g, b), np.where(corner, .09 - .05 * joint, np.where(belt | trim, .02 * noise(p * 4), wall)))).astype(F)
    return piece("fut", shape, cage, paint, relief)


def passage():
    """Étage traversé par la route : voûte étoilée, claveaux, horloges sur les flancs."""
    shape = V.union(V.cut(block((-HALF, FLOOR, -HALF), (HALF, CROWN, HALF)), archway(OPEN, 0, SPRING)),
                    lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 1] - SPRING) - OPEN - 1.1, OPEN - np.hypot(p[:, 0], p[:, 1] - SPRING)), np.maximum(np.abs(p[:, 2]) - HALF - .16, SPRING - p[:, 1])),
                    lambda p: np.maximum(np.hypot(p[:, 2], p[:, 1] - CLOCK[0]) - CLOCK[1] - .3, np.abs(p[:, 0]) - HALF - .14))

    def look(p):
        x, y, z = p.T
        r, a = np.hypot(x, y - SPRING), np.arctan2(y - SPRING, x)
        flank = np.abs(x) > HALF - .05
        inside = (np.where(y > SPRING, r, np.abs(x)) < OPEN + .1) & ~flank
        ring = (r < OPEN + 1.12) & (y > SPRING) & ~inside & ~flank
        return x, y, z, r, a, flank, inside, ring

    def paint(p):
        x, y, z, r, a, flank, inside, ring = look(p)
        u = np.where(flank, z, x)
        c, chip = plaster(p, y)
        g, t, b = courses(np.where(inside, z, u), y, 1.4, .7, .05)
        c = mix(c, stone(p, t, g), chip)
        corner, joint, tone = quoins(u, y, 0 * u, HALF)
        c = np.where(corner[:, None], stone(p, .55 + .45 * tone, joint), c)
        wedge = 1 - smoothstep(.02, .07, (.5 - np.abs(np.mod(a * 15 / np.pi, 1) - .5)) * np.pi / 15 * r)
        c = np.where(ring[:, None], stone(p, .4 + .6 * hash2(np.floor(a * 15 / np.pi)), wedge), c)
        # Voûte : ciel bleu nuit semé d'étoiles, côtes de pierre.
        cu, cz = a * OPEN / 1.9, z / 1.9
        row = np.floor(cu)
        sx, sz = np.mod(cu, 1) - .5, np.mod(cz + .5 * np.mod(row, 2), 1) - .5
        turn = np.mod(np.arctan2(sz, sx) + 6 * hash2(row, np.floor(cz + .5 * np.mod(row, 2))), 2 * np.pi / 5) - np.pi / 5
        star = np.hypot(sx, sz) * (np.cos(turn) + 1.38 * np.abs(np.sin(turn))) < .2  # Cinq branches.
        sky = np.where(star[:, None], v(1, .8, .32), v(.09, .2, .42) * (.85 + .3 * noise(p * 1.5))[:, None])
        rib = np.abs(np.mod(z / 5.4 + .5, 1) - .5) * 5.4 < .45
        vault = inside & (y > SPRING)
        c = np.where((inside & ~vault)[:, None], stone(p, t, g), np.where(vault[:, None], np.where(rib[:, None], stone(p, .8 + 0 * t, 0 * t), sky), c))
        # Horloge.
        d, w = np.hypot(z, y - CLOCK[0]), np.arctan2(z * np.sign(x), y - CLOCK[0])
        dial = flank & (d < CLOCK[1] + .32)
        tick = (np.abs(np.mod(w * 12 / (2 * np.pi) + .5, 1) - .5) < .07) & (d > 2.45) & (d < 3.05)
        hand = ((np.abs(np.sin(w - 1.05)) * d < .11) & (np.cos(w - 1.05) > 0) & (d < 2.5)) | ((np.abs(np.sin(w + 1.0)) * d < .16) & (np.cos(w + 1.0) > 0) & (d < 1.7)) | (d < .25)
        disc = np.where((tick | hand)[:, None], v(.1, .09, .12), np.where((d > CLOCK[1] - .15)[:, None], v(.85, .62, .24), v(.98, .95, .86)))
        c = np.where(dial[:, None], disc, c)
        glow = (vault & star & ~rib) * .6 + dial * (d < CLOCK[1] - .15) * ~(tick | hand) * .16
        return c, np.where(dial, .4, .86).astype(F), (dial & (d > CLOCK[1] - .15)) * .7, glow.astype(F)

    def relief(p):
        x, y, z, r, a, flank, inside, ring = look(p)
        g, t, b = courses(np.where(inside, z, np.where(flank, z, x)), y, 1.4, .7, .05)
        wedge = 1 - smoothstep(.02, .07, (.5 - np.abs(np.mod(a * 15 / np.pi, 1) - .5)) * np.pi / 15 * r)
        rib = (np.abs(np.mod(z / 5.4 + .5, 1) - .5) * 5.4 < .45) & (y > SPRING)
        d = np.hypot(z, y - CLOCK[0])
        chip = smoothstep(.62, .7, fbm(p * 1.1 + 31))
        return np.where(flank & (d < CLOCK[1] + .3), .12 * (d > CLOCK[1] - .15), np.where(inside, np.where(y < SPRING, rough_stone(p, g, b), .15 * rib), np.where(ring, -.05 * wedge, -.05 * chip))).astype(F)
    return piece("passage", shape, arch_wall(HALF, FLOOR, CROWN, OPEN, SPRING, 2 * HALF, 12, roof=False), paint, relief, 1.35)


def belfry():
    z, half, top = 5.8, 6.6, 76.0
    wall = V.cut(block((-half, 63.7, z - .8), (half, top, z + .8)), archway(2.7, 0, 71.0))
    walls = [around(wall, a) for a in (0, 90, 180, 270)]
    low, high = block((-HALF - .9, CROWN, -HALF - .9), (HALF + .9, 63.7, HALF + .9)), block((-half - 1.0, top, -half - 1.0), (half + 1.0, 77.4, half + 1.0))
    shape = V.union(low, high, *walls)
    side = arch_wall(half, 63.7, top, 2.7, 71.0, 1.6, 8, sides=False, roof=False)
    side.points = side.points + v(0, 0, z)
    cage = join(crate((-HALF - .9, CROWN, -HALF - .9), (HALF + .9, 63.7, HALF + .9)), crate((-half - 1.0, top, -half - 1.0), (half + 1.0, 77.4, half + 1.0)),
                *[moved(side, turn=a) for a in (0, 90, 180, 270)])

    def look(p):
        u, y, d, side = face(p)
        slabs = (y < 63.72) | (y > top - .02)
        return u, y, d, slabs, quoins(u, y, d, half), courses(u + 40 * side, y, 1.4, .7, .05), np.abs(np.mod(u / 1.1, 1) - .5) < .27

    def paint(p):
        u, y, d, slabs, (corner, joint, tone), (g, t, b), dentil = look(p)
        c, chip = plaster(p, y)
        c = mix(c, stone(p, t, g), chip)
        r = np.hypot(u, y - 71)
        c = np.where((corner | ((np.where(y > 71, r, np.abs(u)) < 3.4) & (d > 4.9)))[:, None], stone(p, .5 + .5 * tone, joint * corner), c)
        c = np.where((d < 5.05)[:, None], c * .55, c)
        return np.where(slabs[:, None], stone(p, .7 + .3 * dentil, 0 * t), c), .86, 0.0, 0.0

    def relief(p):
        u, y, d, slabs, (corner, joint, tone), (g, t, b), dentil = look(p)
        return np.where(slabs, .1 * dentil * (np.mod(y, 1) > .3), np.where(corner, .06 - .05 * joint, .02 * noise(p * 2))).astype(F)
    return piece("clocher", shape, cage, paint, relief)


DRUM = [(77.4, 5.6), (80.4, 5.6), (80.6, 6.1), (81.3, 6.1), (81.4, 5.5), (83.2, 5.2), (85.0, 4.3), (86.6, 2.9), (87.6, 1.5), (87.8, 1.6), (90.0, 1.5), (90.2, 1.9), (91.6, .9), (92.4, .3), (95.2, .06)]


def dome():
    solid = revolve(DRUM)
    polar = lambda p: (np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2]))

    def tiles(p):
        """Écailles vernissées en quinconce."""
        r, a = polar(p)
        row = np.floor(p[:, 1] / .42)
        x = np.mod(a * 44 / (2 * np.pi) + .5 * np.mod(row, 2), 1) - .5
        y = p[:, 1] / .42 - row
        return row, np.floor(a * 44 / (2 * np.pi) + .5 * np.mod(row, 2)), smoothstep(1.0, .8, np.hypot(x * 2, 1 - y)) , y

    def paint(p):
        r, a = polar(p)
        row, col, scale, y = tiles(p)
        skin = (p[:, 1] > 81.35) & (p[:, 1] < 87.7)
        pick = np.mod(row + 2 * np.abs(np.mod(col, 8) - 4), 6)
        glaze = np.where((pick < 2)[:, None], v(.95, .74, .2), np.where((pick < 4)[:, None], v(.1, .47, .36), v(.93, .9, .78)))
        glaze = glaze * (.55 + .5 * scale)[:, None] * (.88 + .24 * hash2(row, col))[:, None]
        window = (p[:, 1] < 80.3) & (np.abs(np.mod(a * 8 / (2 * np.pi), 1) - .5) * 2 * np.pi * r / 8 < .75) & (p[:, 1] > 78)
        c, chip = plaster(p, p[:, 1])
        c = np.where(window[:, None], v(.14, .16, .2), c)
        gold = p[:, 1] > 91.5
        c = np.where(skin[:, None], glaze, np.where(gold[:, None], v(.95, .7, .26), c))
        return c, np.where(skin, .22, np.where(gold, .3, .85)).astype(F), (gold * .9).astype(F), 0.0

    def relief(p):
        row, col, scale, y = tiles(p)
        return np.where((p[:, 1] > 81.35) & (p[:, 1] < 87.7), .09 * scale * (1 - .5 * y), 0).astype(F)
    return piece("dome", solid, turned(DRUM, 24, cuts=(4, 8, 11)), paint, relief, 1.3)


def build():
    return bake("campanile", [shaft, passage, belfry, dome], 2048)


if __name__ == "__main__":
    studio.run(build())
