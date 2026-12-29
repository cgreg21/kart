"""Décors de pierre : volumes détaillés en mètres, cages de quads et matières peintes, à cuire par studio.py.
Les modèles sont construits au vingtième (ÉCHELLE) : les pas de l'atelier, prévus pour un kart, restent justes. DecorSculpt les agrandit."""
import os

import numpy as np

import studio
import volumes as V
from cages import Cage, join, lathe, slab, torus
from studio import Retopo
from volumes import F, length, mix, noise, smoothstep, v

SCALE = 20.0
studio.FOLDER = os.path.join(studio.ROOT, "assets", "decor")
OCHRE, CREAM, SHADOW = v(.86, .66, .42), v(.95, .84, .65), v(.42, .31, .22)


def metres(f):
    """Une forme écrite en mètres, rendue à l'échelle de l'atelier."""
    return lambda p: f(p * SCALE) / SCALE


def small(cage):
    cage.points = cage.points / SCALE
    return cage


def hash2(a, b=0.0):
    x = np.sin(np.asarray(a, np.float64) * 12.9898 + np.asarray(b, np.float64) * 78.233) * 43758.5453
    return (x - np.floor(x)).astype(F)


def fbm(p, octaves=4):
    out, size, total = 0, 1.0, 0.0
    for _ in range(octaves):
        out = out + noise(p / size + 37.7) * size
        total += size
        size *= .5
    return out / total


# --- Formes en mètres
def block(low, high):
    low, high = v(*low), v(*high)
    c, h = (low + high) / 2, (high - low) / 2

    def f(p):
        d = np.abs(p - c) - h
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0)
    return f


def archway(half, foot, spring, axis=2, centre=0.0):
    """Tunnel voûté en plein cintre, infini le long de `axis`. `spring` : naissance de la voûte."""
    across = 0 if axis == 2 else 2

    def f(p):
        x, y = np.abs(p[:, across] - centre), p[:, 1]
        round_ = np.hypot(x, y - spring) - half
        straight = np.maximum(x - half, y - spring)
        return np.maximum(np.where(y > spring, round_, straight), foot - y)
    return f


def revolve(profile):
    """Solide de révolution, axe Y. `profile` : (hauteur, rayon), de bas en haut."""
    line = np.array([(profile[0][0], 0)] + list(profile) + [(profile[-1][0], 0)], F)

    def f(p):
        q = np.stack([p[:, 1], np.hypot(p[:, 0], p[:, 2])], -1)
        best, within = np.full(len(q), 1e9, F), np.zeros(len(q), bool)
        for a, b in zip(line[:-1], line[1:]):
            ab = b - a
            if not ab.any():
                continue
            t = np.clip((q - a) @ ab / (ab @ ab), 0, 1)
            best = np.minimum(best, length(q - a - t[:, None] * ab))
            crosses = (a[0] > q[:, 0]) != (b[0] > q[:, 0])
            within ^= crosses & (q[:, 1] < a[1] + ab[1] * (q[:, 0] - a[0]) / (ab[0] if abs(ab[0]) > 1e-9 else 1e-9))
        return np.where(within, -best, best)
    return f


def around(f, angle):
    """La forme `f`, décrite face à +Z, tournée de `angle` degrés autour de Y."""
    turn = V.rot(y=angle)
    return lambda p: f(p @ turn)


# --- Cages en mètres. Chaque plan a ses propres sommets : arêtes franches, coutures naturelles.
def plate(rows, normal):
    """Grille de quads. `rows` : rangées de points de même longueur. `normal` : vecteur, ou un par point."""
    rows = np.asarray(rows, F)
    r, s = rows.shape[:2]
    faces = [(i * s + j, i * s + j + 1, (i + 1) * s + j + 1, (i + 1) * s + j) for i in range(r - 1) for j in range(s - 1)]
    cage = Cage(rows.reshape(-1, 3), faces)
    cage.normals = np.broadcast_to(np.asarray(normal, F).reshape(-1, 3), cage.points.shape).astype(F).copy()
    return cage


def flatten(cage):
    """Normales franches d'une boîte (slab) : celles des faces, un sommet par face."""
    points, normals, faces = [], [], []
    middle = cage.points.mean(0)
    for face in cage.faces:
        a = cage.points[list(face)]
        n = np.cross(a[1] - a[0], a[2] - a[0])
        n /= np.linalg.norm(n)
        if n @ (a.mean(0) - middle) < 0:
            n = -n
        faces.append(tuple(range(len(points), len(points) + len(a))))
        points += list(a)
        normals += [n] * len(a)
    out = Cage(points, faces)
    out.normals = np.array(normals, F)
    return out


def crate(low, high, skip=()):
    """Boîte à arêtes franches, une face par côté utile."""
    x, y, z = zip(low, high)
    sides = {"-x": ([(x[0], y[0], z[0]), (x[0], y[0], z[1])], [(x[0], y[1], z[0]), (x[0], y[1], z[1])], (-1, 0, 0)),
             "+x": ([(x[1], y[0], z[0]), (x[1], y[0], z[1])], [(x[1], y[1], z[0]), (x[1], y[1], z[1])], (1, 0, 0)),
             "-z": ([(x[0], y[0], z[0]), (x[1], y[0], z[0])], [(x[0], y[1], z[0]), (x[1], y[1], z[0])], (0, 0, -1)),
             "+z": ([(x[0], y[0], z[1]), (x[1], y[0], z[1])], [(x[0], y[1], z[1]), (x[1], y[1], z[1])], (0, 0, 1)),
             "-y": ([(x[0], y[0], z[0]), (x[1], y[0], z[0])], [(x[0], y[0], z[1]), (x[1], y[0], z[1])], (0, -1, 0)),
             "+y": ([(x[0], y[1], z[0]), (x[1], y[1], z[0])], [(x[0], y[1], z[1]), (x[1], y[1], z[1])], (0, 1, 0))}
    return join(*[plate([a, b], n) for name, (a, b, n) in sides.items() if name not in skip])


def arch_wall(half, foot, top, opening, spring, depth, arc=10, sides=True, roof=True):
    """Mur percé d'une arche, face à Z. Boucle d'arêtes autour de l'ouverture, prolongée jusqu'aux bords."""
    inner = [(-opening, foot), (-opening, (foot + spring) / 2)]
    inner += [(-opening * np.cos(a), spring + opening * np.sin(a)) for a in np.linspace(0, np.pi, arc + 1)]
    inner += [(opening, (foot + spring) / 2), (opening, foot)]
    outer = [(-half, foot), (-half, (foot + spring) / 2)]
    for a in np.linspace(0, np.pi, arc + 1):  # Rayons prolongés jusqu'au rectangle.
        x, y = -np.cos(a), np.sin(a)
        reach = min(half / max(abs(x), 1e-6), (top - spring) / max(y, 1e-6))
        outer.append((x * reach, spring + y * reach))
    outer += [(half, (foot + spring) / 2), (half, foot)]
    parts = []
    for z, n in ((depth / 2, 1), (-depth / 2, -1)):
        parts.append(plate([[(x, y, z) for x, y in inner], [(x, y, z) for x, y in outer]], (0, 0, n)))
        # Les coins du rectangle, entre deux rayons.
        for s in (-1, 1):
            k = [i for i in range(2, 2 + arc + 1) if s * outer[i][0] > 0]
            on_side = [i for i in k if abs(abs(outer[i][0]) - half) < 1e-4]
            on_top = [i for i in k if abs(outer[i][1] - top) < 1e-4 and i not in on_side]
            if on_side and on_top:
                a = max(on_side, key=lambda i: outer[i][1])
                b = max(on_top, key=lambda i: abs(outer[i][0]))
                corner = Cage([(outer[a][0], outer[a][1], z), (s * half, top, z), (outer[b][0], outer[b][1], z)], [(0, 1, 2)])
                corner.normals = np.tile(v(0, 0, n), (3, 1))
                if outer[a][1] < top - 1e-3:
                    parts.append(corner)
    soffit = []
    for x, y in inner:
        soffit.append((1 if x < 0 else -1, 0, 0) if y <= spring + 1e-6 else (-x / opening, -(y - spring) / opening, 0))
    parts.append(plate([[(x, y, -depth / 2) for x, y in inner], [(x, y, depth / 2) for x, y in inner]], np.array(soffit * 2, F)))
    if sides:
        for s in (-1, 1):
            parts.append(plate([[(s * half, foot, -depth / 2), (s * half, foot, depth / 2)], [(s * half, top, -depth / 2), (s * half, top, depth / 2)]], (s, 0, 0)))
    if roof:
        parts.append(plate([[(-half, top, -depth / 2), (half, top, -depth / 2)], [(-half, top, depth / 2), (half, top, depth / 2)]], (0, 1, 0)))
    return join(*parts)


def moved(cage, by=(0, 0, 0), turn=0.0):
    r = V.rot(y=turn)
    out = Cage(cage.points @ r.T + v(*by), cage.faces, cage.seams)
    out.normals = cage.normals @ r.T
    return out


def turned(profile, sides, cuts=(), start=False, end=False):
    """Cage de révolution autour de Y, normales douces du profil."""
    cage = lathe((0, 0, 0), (0, 1, 0), profile, sides, start, end, cuts)
    edge = np.array(profile, F)
    step = np.diff(edge, axis=0)
    n = np.stack([-step[:, 1], step[:, 0]], -1)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    each = np.concatenate([n[:1], n[:-1] + n[1:], n[-1:]])
    each /= np.maximum(np.linalg.norm(each, axis=1), 1e-6)[:, None]
    row = np.repeat(np.arange(len(edge)), sides)
    ray = cage.points * v(1, 0, 1)
    ray /= np.maximum(length(ray), 1e-6)[:, None]
    cage.normals = (each[row, :1] * v(0, 1, 0) + each[row, 1:] * ray).astype(F)
    return cage


# --- Matières. Coordonnées en mètres.
def courses(u, h, wide=1.15, high=.56, joint=.045):
    """Assises de pierres : (creux du joint de 0 à 1, teinte propre à chaque pierre, bombé)."""
    row = np.floor(h / high)
    lean = u / wide + .5 * np.mod(row, 2) + .22 * hash2(row, 3.1)
    col = np.floor(lean)
    du = (.5 - np.abs(lean - col - .5)) * wide
    dv = (.5 - np.abs(h / high - row - .5)) * high
    d = np.minimum(du, dv)
    return 1 - smoothstep(.012, joint, d), hash2(row, col), smoothstep(0, .16, d)


def stone(p, tone, groove, base=OCHRE, light=CREAM, damp=0.0):
    """Pierre dorée patinée : teinte par pierre, joints clairs, coulures, lichen."""
    n = fbm(p * v(.5, .5, .5))
    fine = noise(p * 5.1)
    c = mix(np.tile(base, (len(p), 1)), np.tile(light, (len(p), 1)), np.clip(.18 + .75 * tone * .7 + .45 * (n - .5), 0, 1))
    c = c * (.86 + .2 * fine + .12 * (n - .5))[:, None]
    streak = smoothstep(.56, .8, noise(p * v(1.3, .09, 1.3) + 11)) * .34
    c = mix(c, np.tile(SHADOW, (len(p), 1)), streak)
    moss = smoothstep(.62, .82, fbm(p * .33 + 9)) * .3
    c = mix(c, np.tile(v(.47, .5, .27), (len(p), 1)), moss)
    c = mix(c, np.tile(v(.36, .27, .19), (len(p), 1)), groove * .55)
    if np.ndim(damp):
        c = mix(c, np.tile(v(.2, .21, .14), (len(p), 1)), damp * .7)
    return c


def rough_stone(p, groove, bulge):
    """Hauteur (m) : joints creux, pierres bombées, grain."""
    return -.035 * groove + .02 * bulge + .03 * (noise(p * 2.7) - .5) + .012 * (noise(p * 9.0) - .5)


def piece(name, shape, cage, paint, relief, density=1.0):
    """Pièce Retopo décrite en mètres."""
    return Retopo(name, metres(shape), small(cage), lambda p: paint(p * SCALE), lambda p: relief(p * SCALE) / SCALE, density=density)


def build(name, makers, size, levels=(.45, .15)):
    """Cuisson complète, plus deux versions de loin."""
    return studio.build(name, makers, size, levels=levels)
