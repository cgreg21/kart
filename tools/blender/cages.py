"""Topologie de jeu : maillages en quads construits boucle par boucle, puis posés sur les volumes de volumes.py.
Chaque fonction rend une Cage. Les boucles d'arêtes suivent la forme ; les bouts sont fermés par des bandes de quads, sans pôle."""
import numpy as np

import volumes as V
from volumes import F, v


class Cage:
    """`seams` : arêtes où la texture est coupée. `normals` : celles de la vraie surface, données par `on`."""

    def __init__(self, points, faces, seams=()):
        self.points, self.faces, self.seams = np.asarray(points, F).reshape(-1, 3), [tuple(map(int, f)) for f in faces], {tuple(sorted(map(int, s))) for s in seams}
        self.normals = None

    def on(self, shape, reach=.03, settle=True):
        """Pose les sommets sur la surface `shape` et en prend les normales."""
        if settle:
            for _ in range(4):
                self.points = self.points - np.clip(shape(self.points), -reach, reach)[:, None] * V.gradient(shape, self.points)
        self.normals = V.gradient(shape, self.points)
        return self

    def outward(self, centre=None):
        """Retourne les faces dont l'enroulement contredit les normales."""
        for i, face in enumerate(self.faces):
            a = self.points[list(face)]
            n = np.cross(a[1] - a[0], a[2] - a[0]) + (np.cross(a[2] - a[0], a[-1] - a[0]) if len(face) > 3 else 0)
            if n @ self.normals[list(face)].sum(0) < 0:
                self.faces[i] = face[::-1]
        return self

    def flipped(self):
        """Copie symétrique, de l'autre côté de l'axe."""
        twin = Cage(self.points * v(-1, 1, 1), [f[::-1] for f in self.faces], self.seams)
        twin.normals = self.normals * v(-1, 1, 1)
        return twin


def join(*cages):
    points, normals, faces, seams, base = [], [], [], [], 0
    for cage in cages:
        points.append(cage.points)
        normals.append(cage.normals)
        faces += [tuple(i + base for i in f) for f in cage.faces]
        seams += [(a + base, b + base) for a, b in cage.seams]
        base += len(cage.points)
    whole = Cage(np.concatenate(points), faces, seams)
    whole.normals = np.concatenate(normals)
    return whole


def ladder(ring):
    """Ferme un anneau de sommets par une bande de quads."""
    n, faces, i, j = len(ring), [], 0, len(ring) - 1
    while j - i > 2:
        faces.append((ring[i], ring[i + 1], ring[j - 1], ring[j]))
        i, j = i + 1, j - 1
    if j - i == 2:
        faces.append((ring[i], ring[i + 1], ring[j]))
    return faces


def rings(loops, closed=True, start=False, end=False, seam=0, cuts=()):
    """Relie des boucles de même taille. `start`, `end` : bouts fermés. `cuts` : boucles où la texture est coupée."""
    loops = np.asarray(loops, F)
    r, s = loops.shape[:2]
    at = lambda i, j: i * s + j % s
    faces = [(at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j)) for i in range(r - 1) for j in range(s if closed else s - 1)]
    seams = [(at(i, seam), at(i + 1, seam)) for i in range(r - 1)] if closed else []
    for wanted, row in ((start, 0), (end, r - 1)):
        if wanted:
            faces += ladder([at(row, j) for j in range(s)])
            seams += [(at(row, j), at(row, j + 1)) for j in range(s)]
    for row in cuts:
        seams += [(at(row, j), at(row, j + 1)) for j in range(s if closed else s - 1)]
    return Cage(loops.reshape(-1, 3), faces, seams)


def frame(axis, hint=(0, 1, 0)):
    axis = v(*axis) / np.linalg.norm(axis)
    hint = v(*hint) if abs(axis @ v(*hint)) < .95 else v(0, 0, 1)
    side = np.cross(hint, axis); side /= np.linalg.norm(side)
    return axis, side, np.cross(axis, side)


def lathe(origin, axis, profile, sides, start=False, end=False, cuts=(), turn=0.0):
    """`profile` : (avancée sur l'axe, rayon). Tourné d'un demi-pas pour garder des flancs plats."""
    axis, a, b = frame(axis)
    w = np.linspace(0, 2 * np.pi, sides, endpoint=False) + turn + np.pi / sides
    circle = np.cos(w)[:, None] * a + np.sin(w)[:, None] * b
    return rings([v(*origin) + axis * h + circle * r for h, r in profile], True, start, end, 0, cuts)


def sweep(points, radii, sides, start=True, end=True, hint=(0, 1, 0), dome=.6):
    """Tube le long de points donnés ; bouts bombés. Les boucles sont exactement aux points : à placer aux articulations."""
    path = np.array([v(*p) for p in points], F)
    radii = np.interp(np.linspace(0, 1, len(path)), np.linspace(0, 1, len(np.atleast_1d(radii))), np.atleast_1d(radii))
    ahead = np.gradient(path, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1)[:, None]
    _, side, _ = frame(ahead[0], hint)
    w = np.linspace(0, 2 * np.pi, sides, endpoint=False) + np.pi / sides
    loops = []
    for i, p in enumerate(path):
        side = side - ahead[i] * (side @ ahead[i]); side /= np.linalg.norm(side)
        circle = np.cos(w)[:, None] * side + np.sin(w)[:, None] * np.cross(ahead[i], side)
        if i == 0 and start:
            loops.append(p - ahead[i] * radii[i] * dome * .8 + circle * radii[i] * .55)
        loops.append(p + circle * radii[i])
        if i == len(path) - 1 and end:
            loops.append(p + ahead[i] * radii[i] * dome * .8 + circle * radii[i] * .55)
    return rings(loops, True, start, end)


def slab(c, half, bevel, turn=None, skip=()):
    """Boîte à arêtes chanfreinées. `skip` : faces cachées à omettre, par exemple "-y"."""
    c, h = v(*c), v(*half)
    names, points, faces = {}, [], []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                s = v(sx, sy, sz)
                for axis in range(3):
                    p = (h - bevel) * s
                    p[axis] = h[axis] * s[axis]
                    names[(sx, sy, sz), axis] = len(points)
                    points.append(p)
    seams = []
    sign = lambda axis, s, u, w: tuple(s if i == axis else (u if i == (axis + 1) % 3 else w) for i in range(3))
    for axis in range(3):
        for s in (-1, 1):
            loop = [names[sign(axis, s, u, w), axis] for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            if "%s%s" % ("+" if s > 0 else "-", "xyz"[axis]) not in skip:
                faces.append(loop)
        for u in (-1, 1):       # Chanfreins le long de cet axe.
            for w in (-1, 1):
                a, b = sign(axis, -1, u, w), sign(axis, 1, u, w)
                one, two = (axis + 1) % 3, (axis + 2) % 3
                if any("%s%s" % ("+" if k[t] > 0 else "-", "xyz"[t]) in skip for k in (a,) for t in (one, two)):
                    continue
                faces.append((names[a, one], names[b, one], names[b, two], names[a, two]))
                if axis != 1:
                    seams.append((names[a, one], names[b, one]))
    for corner in {k for k, _ in names}:
        if not any("%s%s" % ("+" if corner[t] > 0 else "-", "xyz"[t]) in skip for t in range(3)):
            faces.append(tuple(names[corner, t] for t in range(3)))
    points = np.array(points, F)
    if turn is not None:
        points = points @ turn.T
    return Cage(points + c, faces, seams)


def ball(c, radii, n=2, turn=None):
    """Sphère de quads, sans pôle : un cube subdivisé puis gonflé."""
    index, points, faces, seams = {}, [], [], []

    def add(p):
        key = tuple(np.round(p, 4))
        if key not in index:
            index[key] = len(points)
            q = np.tan(np.array(p) * np.pi / 4)
            points.append(q / np.linalg.norm(q))
        return index[key]
    for axis in range(3):
        for s in (-1, 1):
            grid = []
            for i in range(n + 1):
                for j in range(n + 1):
                    p = [0, 0, 0]
                    p[axis], p[(axis + 1) % 3], p[(axis + 2) % 3] = s, 2 * i / n - 1, 2 * j / n - 1
                    grid.append(add(p))
            at = lambda i, j: grid[i * (n + 1) + j]
            faces += [(at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)) for i in range(n) for j in range(n)]
            if axis == 1:
                seams += [(at(0, j), at(0, j + 1)) for j in range(n)] + [(at(n, j), at(n, j + 1)) for j in range(n)] + [(at(i, 0), at(i + 1, 0)) for i in range(n)]
    points = np.array(points, F) * v(*radii)
    if turn is not None:
        points = points @ turn.T
    return Cage(points + v(*c), faces, seams)


def torus(c, axis, big, small, around, sides):
    axis, a, b = frame(axis)
    loops = []
    for w in np.linspace(0, 2 * np.pi, around, endpoint=False):
        out = np.cos(w) * a + np.sin(w) * b
        t = np.linspace(0, 2 * np.pi, sides, endpoint=False) + np.pi / sides
        loops.append(v(*c) + out * (big + small * np.cos(t))[:, None] + axis * (small * np.sin(t))[:, None])
    cage = rings(loops)
    s = sides
    last = (around - 1) * s
    cage.faces += [(last + j, last + (j + 1) % s, (j + 1) % s, j) for j in range(s)]
    cage.seams |= {tuple(sorted((j, (j + 1) % s))) for j in range(s)} | {(0, last)}
    return cage


def cast(shape, origins, directions, far=1.4):
    """Tire des rayons de l'extérieur vers `origins` et rend le premier point touché : grille régulière sur une forme quelconque."""
    origins, d = np.asarray(origins, F).reshape(-1, 3), np.asarray(directions, F).reshape(-1, 3)
    d = d / np.linalg.norm(d, axis=1)[:, None]
    t = np.full(len(d), far, F)
    for _ in range(60):
        t = np.maximum(t - np.maximum(shape(origins + d * t[:, None]), 0) * .8, 0)
    return origins + d * t[:, None]
