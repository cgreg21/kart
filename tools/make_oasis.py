#!/usr/bin/env python3
"""Tracé et relief de l'Oasis, d'après la fiche AG02 (tools/AG02_axe.json). Usage : python3 tools/make_oasis.py [--trace], puis
tools/blender/build.sh oasis_relief.
Écrit tracks/oasis/oasis_axis.gd (axe et dévers) et assets/decor/oasis_*.png (hauteurs, relief, masques du terrain).
Le plan de la fiche est agrandi de 1,4 pour douze karts ; les hauteurs sont les siennes, crêtes adoucies : au-delà de 55° un kart décroche."""
import json
import os
import sys

from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
POOL = ThreadPoolExecutor(3)
PLAN = 1.4
KNOT = 6.0  # Écart entre deux points écrits (m).
# Altitude et dévers selon la distance vue de dessus (m). Au-delà du dernier point donné, ceux de la fiche.
HEIGHT = [(0, 0), (18, 1), (48, 8), (78, 4), (125, 32), (165, 62), (190, 70), (222, 58.5), (262, 80), (300, 97), (325, 98), (486, 98), (548, 79), (582, 73.5), (800, 73.5),
          (865, 76), (938, 83), (1036, 89), (1089, 85), (1128, 71), (1150, 64), (1182, 64), (1206, 46.5), (1260, 34), (1318, 24), (1380, 19), (1449, 19)]
ROLL = [(225, -8), (300, -90), (380, -90), (438, -180), (490, -180), (572, 0), (630, 0), (665, -16), (735, -16), (785, 0), (815, 0), (868, -90), (905, -90), (985, 0), (1400, 0)]
LIP, LAND = 1182.0, 1206.0  # Bord du tremplin et reprise de la route.


def pchip(x, y, at):
    """Interpolation monotone : pas de creux ni de bosse entre deux points."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    h, d = np.diff(x), np.diff(y) / np.diff(x)
    m = np.zeros(len(x))
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0:
            a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (a + b) / (a / d[i - 1] + b / d[i])
    k = np.clip(np.searchsorted(x, at, "right") - 1, 0, len(h) - 1)
    t = (at - x[k]) / h[k]
    return (2 * t**3 - 3 * t**2 + 1) * y[k] + (t**3 - 2 * t**2 + t) * h[k] * m[k] + (3 * t**2 - 2 * t**3) * y[k + 1] + (t**3 - t**2) * h[k] * m[k + 1]


def blur(line, sigma, step):
    n = int(4 * sigma / step)
    core = np.exp(-.5 * (np.arange(-n, n + 1) * step / sigma) ** 2)
    return np.convolve(np.pad(line, n, mode="edge"), core / core.sum(), "valid")


def axis():
    sheet = json.load(open(os.path.join(HERE, "AG02_axe.json")))
    p, r = np.array(sheet["axe_xyz_m"]) * [PLAN, 1, PLAN], np.array(sheet["roulis_deg"], float)
    h = np.r_[0, np.cumsum(np.hypot(*np.diff(p[:, [0, 2]], axis=0).T))]
    fine = np.arange(0, h[-1], .5)
    x, z = (blur(np.interp(fine, h, p[:, k]), 2.5, .5) for k in (0, 2))
    x[[0, -1]], z[[0, -1]] = p[0, 0], p[0, 2]
    y = np.where(fine < HEIGHT[-1][0], pchip(*zip(*HEIGHT), np.minimum(fine, HEIGHT[-1][0])), np.interp(fine, h, p[:, 1]))
    y = blur(y, 4.0, .5)
    y[0] = 0.0
    y = np.where((fine > LIP - 30) & (fine <= LIP), np.interp(fine, [LIP - 34, LIP - 24, LIP], [y[int((LIP - 34) * 2)], 64.2, 64]) + 3.2 * np.clip((fine - LIP + 30) / 30, 0, 1) ** 2, y)
    roll = np.interp(fine, h, r)
    a = (fine >= ROLL[0][0]) & (fine <= ROLL[-1][0])
    roll[a] = pchip(*zip(*ROLL), fine[a])
    roll = blur(roll, 5.0, .5)
    y = np.where((fine > LIP) & (fine < LAND), np.interp(fine, [LIP, LAND], [67.2, y[int(LAND * 2)]]), y)
    return fine, x, y, z, roll


def write_axis(fine, x, y, z, roll):
    at = np.unique(np.r_[np.arange(0, LIP, KNOT), LIP, LAND, np.arange(LAND + KNOT, fine[-1] - KNOT / 2, KNOT), fine[-1]])
    rows = [", ".join("%g" % round(float(np.interp(k, fine, line)), 2) for line in (np.arange(len(fine)) * .5, x, y, z, roll)) for k in at]
    text = ["class_name OasisAxis", "## Axe de l'Oasis, écrit par tools/make_oasis.py d'après la fiche AG02 : ne pas retoucher à la main.", "",
            "## Distance vue de dessus, x, y, z (m), dévers (degrés, positif vers la droite).", "const KNOTS: PackedFloat32Array = ["]
    text += ["\t" + ", ".join(rows[i:i + 5]) + "," for i in range(0, len(rows), 5)] + ["]", ""]
    open(os.path.join(ROOT, "tracks/oasis/oasis_axis.gd"), "w").write("\n".join(text))
    print("axe : %d points, %.0f m" % (len(rows), fine[-1]))


# --- Relief
X0, Z0, WIDE, DEEP, CELL = -140.0, -160.0, 1200.0, 960.0, 3.0
FINE = WIDE / 2048
GROUND = -.35
BASIN, DIAL, GORGE = (772.0, 152.0), (731.0, 315.0), (352.0, 118.0)


def noise(x, z, size, seed=0):
    rng = np.random.default_rng(seed)
    table = rng.random((256, 256), np.float32)
    u, w = (x / size).astype(np.float32), (z / size).astype(np.float32)
    i, j = np.floor(u).astype(int), np.floor(w).astype(int)
    a, b = u - i, w - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    get = lambda p, q: table[p % 256, q % 256]
    return (get(i, j) * (1 - a) + get(i + 1, j) * a) * (1 - b) + (get(i, j + 1) * (1 - a) + get(i + 1, j + 1) * a) * b


def fbm(x, z, size, seed=0, n=4):
    parts = POOL.map(lambda k: noise(x, z, size / 2**k, seed + k) / 2**k, range(n))
    return sum(parts) / (2 - .5 ** (n - 1))


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def terrain(gx, gz, road):
    """Altitude et part de roche. `road` : (distance, x, y, z, dévers), un point tous les 3 m."""
    s, x, y, z, roll = road
    warp = (fbm(gx, gz, 60, 5) - .5)
    dunes = 13 * (1 - np.abs(2 * noise(gx + 40 * warp, gz * .6, 95, 1) - 1)) ** 2 + 4 * fbm(gx, gz, 45, 2)
    height, rock, near = np.full(gx.shape, -99.), np.zeros(gx.shape), np.full(gx.shape, 200.)
    lid = np.full(gx.shape, 1e9)
    whole = (gx, gz, warp, height, rock, near, lid)
    for k in range(len(s)):  # Chaque point n'agit qu'autour de lui.
        i, j = int((x[k] - X0) / CELL), int((z[k] - Z0) / CELL)
        box = (slice(max(j - 62, 0), j + 63), slice(max(i - 62, 0), i + 63))
        gx, gz, warp, height, rock, near, lid = (g[box] for g in whole)
        d = np.hypot(gx - x[k], gz - z[k])
        flat = abs(roll[k]) < 45
        np.minimum(near, d, out=near)
        here = s[k]
        gap = LIP - 5 < here < LAND + 3
        sand = here < 268 or here > 1330
        # Le terrain passe sous la chaussée, plus bas du côté où elle penche ; loin dessous quand elle est sur la paroi ou au plafond.
        under = y[k] - .8 - (12.6 if here < 90 or here > 1330 else 8.2) * abs(np.sin(np.radians(roll[k]))) if flat else y[k] - 13
        lid[:] = np.minimum(lid, under + 1.2 * step(12.4, 15, d) + np.maximum(d - 15, 0) * (.7 if sand else 1.6))
        if gap or (not flat and not 800 < here < 990 and not 290 < here < 380):
            continue
        top = under if flat else y[k] - 13
        if sand:
            fall = np.maximum(d - 16 - 6 * warp, 0)
            h = top + 1.0 - fall * .58 + 2.2 * step(0, 30, fall) * (warp * 4)
        else:
            wide = 11 + 26 * noise(gx, gz, 34, 9) * (1 if here > 560 else .4)
            fall = np.maximum(d - wide, 0)
            h = top - np.minimum(fall * .16, 2.5) - np.maximum(fall - 5, 0) * 2.3
        higher = h > height
        rock[:] = np.where(higher, 0. if sand else 1., rock)
        np.maximum(height, h, out=height)
    gx, gz, warp, height, rock, near, lid = whole
    # Plateau du bassin, socle du cadran.
    for (cx, cz), radius, top, slope in ((BASIN, 94, 72.7, 2.4), (DIAL, 24, 62, 1.7), ((705, 385), 20, 70, 1.6)):
        d = np.hypot(gx - cx, gz - cz) + 34 * warp
        h = top - np.maximum(d - radius, 0) * slope
        rock = np.where(h > height, 1., rock)
        height = np.maximum(height, h)
    # Terrasses des falaises : la paroi avance et recule d'une strate à l'autre.
    band = height / 11 + 1.6 * fbm(gx, gz, 70, 21)
    ledge = (band - np.floor(band))
    height = height + rock * step(2, 12, near - 8) * (4.2 * (step(.25, .75, ledge) - ledge) + 3 * (fbm(gx, gz, 16, 31) - .5))
    base = GROUND + dunes * step(20, 75, near) * step(0, 1, np.minimum(np.minimum(gx - X0, X0 + WIDE - gx), np.minimum(gz - Z0, Z0 + DEEP - gz)) / 90)
    rock = np.where(height > base, rock, 0) * step(-1, 3, height - base)
    soft = np.maximum(height, base) + 3 * np.exp(-((height - base) / 7) ** 2) * (1 - rock)
    height = np.minimum(soft, lid)
    # Bassin suspendu : l'eau est à 72,4 m. Gorge : le lac est au niveau du sol.
    d = np.hypot(gx - BASIN[0], gz - BASIN[1]) + 26 * warp
    height = np.where(d < 74, np.minimum(height, 72.6 - 3.4 * step(74, 60, d)), height)
    d = np.hypot((gx - GORGE[0]) / 1.0, (gz - GORGE[1]) / 2.4) + 9 * warp
    height = np.where(d < 34, np.minimum(height, -4.5 + 26 * step(20, 34, d) ** 2 * 3), height)
    return height, rock, near


def write_relief(fine, x, y, z, roll):
    keep = slice(None, None, 6)
    road = [line[keep] for line in (fine, x, y, z, roll)]
    gx, gz = np.meshgrid(X0 + np.arange(int(WIDE / CELL) + 1) * CELL, Z0 + np.arange(int(DEEP / CELL) + 1) * CELL)
    h, rock, near = terrain(gx, gz, road)
    code = np.clip((h + 20) * 400, 0, 65535).astype(np.uint16)  # 0 à 163 m au-dessus de -20, au quart de centimètre.
    out = os.path.join(ROOT, "assets/decor")
    Image.fromarray(np.stack([code >> 8, code & 255, (rock * 255).astype(np.uint16)], -1).astype(np.uint8)).save(os.path.join(out, "oasis_hauteurs.png"))
    if "--trace" in sys.argv:  # Tracé et hauteurs seulement, pour régler la route.
        return
    # Relief fin : ce que le maillage ne montre pas, cuit en normales ; masques roche, verdure, ombre.
    fx, fz = np.meshgrid(X0 + (np.arange(2048) + .5) * FINE, Z0 + (np.arange(int(DEEP / FINE)) + .5) * FINE)
    u, w = (fx - X0) / CELL, (fz - Z0) / CELL
    i, j = np.minimum(u.astype(int), gx.shape[1] - 2), np.minimum(w.astype(int), gx.shape[0] - 2)
    a, b = u - i, w - j
    lift = lambda g: (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b
    H, R, N = lift(h), lift(rock), lift(near)
    warp = fbm(fx, fz, 24, 41)
    wind = np.abs(((fx * .8 + fz * .6) / 7.5 + 2.4 * warp) % 1 - .5) * 2
    ripple = .22 * wind**2 * step(.3, .7, noise(fx, fz, 55, 43)) + .7 * fbm(fx, fz, 12, 45, 3)
    crack = 1 - np.abs(2 * fbm(fx, fz, 9, 47, 4) - 1)
    detail = H + (1 - R) * ripple + R * (2.4 * crack**2 + 1.1 * fbm(fx, fz, 4, 51, 3))
    dz, dx = np.gradient(detail, FINE)
    n = np.stack([-dx, np.ones_like(dx), -dz], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(np.clip(n[..., [0, 2, 1]] * 127.5 + 127.5, 0, 255).astype(np.uint8)).save(os.path.join(out, "oasis_relief.png"))
    wide = np.asarray(Image.fromarray(detail.astype(np.float32)).resize((256, 205), Image.BOX).resize((2048, detail.shape[0]), Image.BICUBIC))
    shade = np.clip(1 - np.maximum(wide - detail, 0) / 9, .35, 1)
    wet = np.hypot(fx - BASIN[0], fz - BASIN[1]) + 30 * (warp - .5)
    gorge = np.hypot(fx - GORGE[0], (fz - GORGE[1]) / 2.0) + 30 * (warp - .5)
    ridge = np.exp(-((fz - 100) / 38.) ** 2) * step(380, 430, fx) * step(780, 700, fx)
    level = step(.86, .96, n[..., 1])
    green = level * np.maximum.reduce([step(104, 78, wet), step(70, 40, gorge) * (H < 30), .9 * ridge * (H > 60)]) * step(.3, .55, fbm(fx, fz, 20, 61))
    Image.fromarray(np.stack([(q * 255).astype(np.uint8) for q in (R, green, shade)], -1)).save(os.path.join(out, "oasis_masques.png"))
    print("relief : %.1f à %.1f m, %.0f %% de roche" % (h.min(), h.max(), 100 * rock.mean()))


if __name__ == "__main__":
    line = axis()
    slope = np.degrees(np.arctan(np.gradient(line[2], .5)))
    normal = np.cos(np.radians(slope)) * np.cos(np.radians(line[4]))
    solid = (line[0] < 225) | ((line[0] > 985) & (line[0] < LIP)) | ((line[0] > LAND) & (line[0] < 1400))
    print("pente %.0f à %.0f°, route la plus penchée hors antigravité %.0f°" % (slope[line[0] < LIP].max(), slope[solid].min(), np.degrees(np.arccos(normal[solid].min()))))
    write_axis(*line)
    write_relief(*line)
