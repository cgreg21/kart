"""Matières et pièces du décor, au-dessus de maconnerie.py. Une matière : points (m) -> (couleur, rugosité, métal, lueur, hauteur du relief en m)."""
import numpy as np

import maconnerie as M
import volumes as V
from cages import Cage, ball, cast, join, lathe, rings, slab, sweep
from maconnerie import block, courses, crate, fbm, hash2, moved, plate, stone, turned, vivid
from studio import Retopo
from volumes import F, length, mix, noise, smoothstep, v


def full(c, p):
    return np.tile(v(*c), (len(p), 1))


def made(name, shape, cage, matter, mask=None, density=1.0, edge=None, sun=.07):
    """Pièce d'une seule matière. `mask` : zones teintées par le jeu. `edge` : largeur (m) des arêtes éclaircies ; par défaut selon l'épaisseur de la pièce."""
    s = M.SCALE
    few = matter(np.zeros((5, 3), F) + .37)  # Un mélange mal formé donnerait un tableau N x N et remplirait la mémoire.
    assert np.shape(few[0]) == (5, 3) and all(np.shape(q) in ((), (5,)) for q in few[1:]), "%s : matière mal formée %s" % (name, [np.shape(q) for q in few])

    def paint(p):
        c, *rest = matter(p * s)[:4]
        return (vivid(c), *rest)
    part = Retopo(name, M.metres(shape), M.small(cage), paint, lambda p: matter(p * s)[4] / s, team=(lambda p: mask(p * s)) if mask else False, density=density)
    wide = min(max(.08, s * .004), .6 * getattr(shape, "thin", 9.0)) if edge is None else edge
    part.edge, part.sun = wide / s if wide > .006 else 0.0, sun
    return part


def thin(shape, size):
    """Note la demi-épaisseur d'une forme, pour la largeur de ses arêtes éclaircies."""
    shape.thin = size
    return shape


def bevelled(low, high, skip=()):
    """Boîte à vrais chanfreins. Vers une face cachée, les côtés filent jusqu'au bout ; chaque côté a sa propre zone de texture."""
    low, high = np.array(low, F), np.array(high, F)
    half = (high - low) / 2
    bevel = min(.09 * M.SCALE / 20, .45 * float(half.min()))
    a, b = low.copy(), high.copy()
    for face in skip:
        axis = "xyz".index(face[1])
        if face[0] == "+":
            b[axis] += bevel
        else:
            a[axis] -= bevel
    net = slab((a + b) / 2, (b - a) / 2, bevel, skip=tuple(skip))
    net.seams |= {tuple(sorted((f[k], f[(k + 1) % len(f)]))) for f in net.faces if (np.ptp(net.points[list(f)], axis=0) < 1e-6).any() for k in range(len(f))}
    net.points = np.clip(net.points, low, high)
    return net.on(block(a, b), settle=False)


def boxes(parts, bevel=None):
    """Plusieurs boîtes d'une même matière : (bas, haut, faces cachées). Les grosses pièces peu nombreuses ont de vrais chanfreins (`bevel` les force ou les refuse)."""
    parts = [tuple(b) + ((),) * (3 - len(b)) for b in parts]
    halves = [(np.array(b, F) - np.array(a, F)) / 2 for a, b, _ in parts]
    round_ = (len(parts) <= 14) if bevel is None else bevel
    cages = []
    for (a, b, skip), h in zip(parts, halves):
        if round_ and h.min() > .035 * M.SCALE / 20:
            cages.append(bevelled(a, b, skip))
        else:
            cages.append(crate(a, b, tuple(skip)))
    return thin(V.union(*[block(a, b) for a, b, _ in parts]), float(min(h.min() for h in halves))), join(*cages)


def tubes(lines, radius, sides=5):
    """Barres et cordages. `lines` : listes de points."""
    shapes = [lambda p, q=np.array(line, F): V.along(q, p)[0] - radius for line in lines]
    shape = thin(V.union(*shapes), radius)
    return shape, join(*[sweep(line, [radius], sides, dome=.3).on(s, settle=False) for line, s in zip(lines, shapes)])


def spin(profile, sides, at=(0, 0, 0), cuts=(), start=False, end=False):
    solid, c = M.revolve(profile), v(*at)
    return (lambda p: solid(p - c)), moved(turned(profile, sides, cuts, start, end), at)


def group(*pairs):
    """Réunit des couples (forme, cage)."""
    return thin(V.union(*[a for a, _ in pairs]), min(getattr(a, "thin", 9.0) for a, _ in pairs)), join(*[b for _, b in pairs])


def pot(at, size):
    line = [(0, .3), (.06, .36), (.35, .54), (.6, .52), (.78, .37), (.8, .5), (.97, .52), (1.0, .46), (.97, .36), (.9, .3)]
    return spin([(h * size, r * size) for h, r in line], 12, at)


def far_from(triangles):
    """Distance à un ensemble de triangles."""
    t = np.asarray(triangles, F).reshape(-1, 3, 3)
    centres = t.mean(1)
    radii = np.sqrt(((t - centres[:, None]) ** 2).sum(-1)).max(1)

    def f(p):
        best = np.full(len(p), 1e9, F)
        middle = (p.min(0) + p.max(0)) / 2 if len(p) else v(0, 0, 0)
        gap = np.maximum(length(centres - middle) - radii, 0)
        near = (length(centres - middle)).min() + 2 * length((p - middle)).max() if len(p) else 0
        for a, b, c in t[gap <= near]:
            n = np.cross(b - a, c - a)
            n2 = max(n @ n, 1e-12)
            inside = np.ones(len(p), bool)
            for q, r in ((a, b), (b, c), (c, a)):
                e = r - q
                k = np.clip((p - q) @ e / max(e @ e, 1e-12), 0, 1)
                best = np.minimum(best, length(p - q - k[:, None] * e))
                inside &= (p - q) @ np.cross(n, e) >= 0
            best = np.where(inside, np.minimum(best, np.abs((p - a) @ n) / np.sqrt(n2)), best)
        return best
    return f


def skin(grids, thick=.05, back=True):
    """Toiles, voiles et coques : grilles de points, `thick` de part et d'autre. `back` : revers visible."""
    triangles, cages = [], []
    for rows in grids:
        g = np.asarray(rows, F)
        du, dv = np.gradient(g, axis=1), np.gradient(g, axis=0)
        n = np.cross(du, dv)
        n /= np.maximum(np.linalg.norm(n, axis=-1), 1e-9)[..., None]
        for i in range(len(g) - 1):
            for j in range(g.shape[1] - 1):
                a, b, c, d = g[i, j], g[i, j + 1], g[i + 1, j + 1], g[i + 1, j]
                for tri in ((a, b, c), (a, c, d)):
                    if np.linalg.norm(np.cross(tri[1] - tri[0], tri[2] - tri[0])) > 1e-6:
                        triangles.append(tri)
        for s in ((1, -1) if back else (1,)):
            cages.append(plate(g + n * thick * s, (n * s).reshape(-1, 3)))
    away = far_from(triangles)
    return thin(lambda p: away(p) - thick, thick), join(*cages)


# --- Matières
def rock(wide=1.1, high=.5, joint=.045, base=M.OCHRE, light=M.CREAM, damp=0.0):
    """Grosses pierres rebondies : un tiers de plus que la taille demandée."""
    def f(p):
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], wide * 1.35, high * 1.35, joint * 1.5)
        return stone(p, t, g, base, light, damp=smoothstep(damp, damp - 1.5, p[:, 1]) if damp else 0.0), .8 - .1 * t, 0.0, 0.0, M.rough_stone(p, g, b)
    return f


def wood(colour, along=0, plank=.3, across=1):
    """Bois dessiné : planches rebondies, veines en courbes, nœuds et gros clous. `along` : axe des fibres ; `across` : axe où les planches se suivent."""
    stretch = np.array([2.6, 2.6, 2.6], F)
    stretch[along] = .42
    base = np.clip(v(*colour) * v(1.2, 1.14, 1.05), 0, 1)

    def f(p):
        k = p[:, across] / plank
        row = np.floor(k)
        own = hash2(row, 2.0)
        d = (.5 - np.abs(k - row - .5)) * plank
        r = min(.05, .22 * plank)
        gap, dome = 1 - smoothstep(.004, .022, d), smoothstep(0, r, d)
        field = fbm(p * stretch + own[:, None] * 40, 2)
        knot = noise(p * stretch * 1.7 + own[:, None] * 17 + 5)
        field = field + .5 * smoothstep(.66, .9, knot)
        vein = smoothstep(.55, .95, .5 + .5 * np.sin(field * 62))
        c = base * (.9 + .28 * own)[:, None]
        c = mix(c, c * v(.66, .55, .46), .62 * vein)
        c = c + (np.clip(c * 1.25 + .05, 0, 1) - c) * (smoothstep(r * .4, r * .9, d) * (1 - smoothstep(r, r * 1.9, d)) * .5)[:, None]
        beat = 1.5
        nail = np.hypot(np.mod(p[:, along] + .3 * hash2(row, 5), beat) - beat / 2, (k - row - .5) * plank) - min(.035, .2 * plank)
        c = np.where((nail < 0)[:, None], v(.3, .27, .27), c * (1 - .35 * smoothstep(.02, 0, nail))[:, None])
        c = mix(c, full((.27, .14, .09), p), gap * .8)
        return c, .68 - .1 * vein, 0.0, 0.0, -.03 * gap + .022 * dome - .006 * vein + .012 * (nail < 0)
    return f


def iron(colour=(.13, .135, .15), rough=.4):
    """Fer peint, lisse et propre."""
    base = np.clip(v(*colour) * 1.25 + .02, 0, 1)

    def f(p):
        n = noise(p * 4)
        return full(base, p) * (.92 + .16 * n)[:, None], rough + .1 * n, .25, 0.0, .003 * n
    return f


def cloth(one, two, wide=.5, axis=0, shift=0.0):
    """Toile à larges rayures franches, ourlets piqués, plis doux."""
    def f(p):
        k = (p[:, axis] + shift) / wide
        c = np.where((np.mod(np.floor(k), 2) == 0)[:, None], v(*one), v(*two))
        side = (.5 - np.abs(np.mod(k, 1) - .5)) * wide
        seam = smoothstep(.03, .012, np.abs(side - .05))
        fold = noise(p * 1.6)
        return c * (.93 + .1 * fold - .1 * seam)[:, None], .85, 0.0, 0.0, .05 * fold + .012 * smoothstep(0, .06, side)
    return f


def clay(colour=(.86, .4, .2), at=(0, 0)):
    """Terre cuite : tour de potier, frise claire en zigzag."""
    def f(p):
        a = np.arctan2(p[:, 2] - at[1], p[:, 0] - at[0])
        r = np.hypot(p[:, 0] - at[0], p[:, 2] - at[1])
        rings = np.sin(p[:, 1] * 42) * .5 + .5
        c = full(colour, p) * (.9 + .16 * noise(p * 3) + .06 * rings)[:, None]
        c = mix(c, full((.98, .84, .64), p), smoothstep(.62, .72, fbm(p * 2.0 + 5, 2)) * .35)
        return c, .62, 0.0, 0.0, .006 * rings
    return f


def cells(p, size):
    """Cellules irrégulières : distance au germe, écart à la frontière, teinte propre."""
    q = p / size
    base = np.floor(q)
    best, second, tone = np.full(len(p), 9, F), np.full(len(p), 9, F), np.zeros(len(p), F)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                c = base + v(i, j, k)
                code = c[:, 0] * 7.13 + c[:, 1] * 157.7 + c[:, 2] * 113.5
                seed = np.stack([hash2(code, 1.0), hash2(code, 2.0), hash2(code, 3.0)], -1)
                d = length(q - c - .1 - .8 * seed)
                near = d < best
                second = np.where(near, best, np.minimum(second, d))
                tone = np.where(near, hash2(code, 4.0), tone)
                best = np.where(near, d, best)
    return best, second - best, tone


_WAYS = np.array([(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if abs(x) + abs(y) + abs(z) == 2], F) / np.sqrt(2)


def leaflets(p, size):
    """Petites feuilles bombées qui se chevauchent, la pointe plutôt vers le bas : (distance au bord, avancée vers la pointe, écart à la nervure, teinte, vecteur au centre)."""
    q = p / size
    base = np.floor(q)
    n = len(p)
    top, rim, tip, off, tone, where = np.full(n, -9, F), np.full(n, -1, F), np.zeros(n, F), np.ones(n, F), np.zeros(n, F), np.ones((n, 3), F)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                c = base + v(i, j, k)
                code = c[:, 0] * 7.13 + c[:, 1] * 157.7 + c[:, 2] * 113.5
                seed = np.stack([hash2(code, 1.0), hash2(code, 2.0), hash2(code, 3.0)], -1)
                o = q - c - .1 - .8 * seed
                way = np.stack([hash2(code, 5.0) - .5, hash2(code, 6.0) - 1.1, hash2(code, 7.0) - .5], -1)
                way = way / np.maximum(length(way), 1e-3)[:, None]
                t = (o * way).sum(-1)
                r = length(o - t[:, None] * way)
                m = .56 * (1 - (t / .84) ** 2) - r
                high = np.where(m > 0, m * .55 + hash2(code, 8.0) * .5, -5 + m)
                near = high > top
                top = np.where(near, high, top)
                rim, tip, off = np.where(near, m, rim), np.where(near, t, tip), np.where(near, r, off)
                tone = np.where(near, hash2(code, 4.0), tone)
                where = np.where(near[:, None], o, where)
    return rim.astype(F), tip.astype(F), off.astype(F), tone.astype(F), where.astype(F)


def leaves(dark, light, size=.32, bloom=None, share=0.0, ground=0.0):
    """Feuillage en grosses feuilles rondes, du vert profond au vert clair. `bloom` : couleur des fleurs à cinq pétales, sur une part `share`."""
    dark, light = v(*dark), v(*light)
    low, high = np.clip(mix(dark, light, .42) * 1.08, 0, 1), np.clip(light * 1.28 + v(.03, .05, .0), 0, 1)

    def f(p):
        rim, tip, off, tone, o = leaflets(p, size * 1.3)
        lit = np.clip(.12 + .5 * tone + .42 * (tip + .5) + .35 * (fbm(p * .7, 2) - .5), 0, 1)
        c = mix(full(low, p), full(high, p), lit)
        c = mix(c, full(np.clip(high * 1.15 + .04, 0, 1), p), smoothstep(.05, .02, off) * .45)
        c = c * (1 - .3 * smoothstep(.07, 0, rim))[:, None]
        body = smoothstep(-.03, .03, rim)
        c = mix(full(low * v(.95, 1.02, 1.0), p), c, body)
        rise = body * (.5 + .5 * smoothstep(0, .3, rim)) - .25 * smoothstep(.05, .0, off) * body
        if bloom is not None:
            r = length(o)
            lobe = ((o / np.maximum(r, 1e-3)[:, None]) @ _WAYS.T).max(-1)
            petal = .5 + .16 * smoothstep(.86, .99, lobe) - r
            here = np.abs(hash2(tone * 91, 7.0) + .25 * (fbm(p * 1.1 + 4, 2) - .5)) < share
            on = smoothstep(0, .03, petal) * here
            flower = full(bloom, p) * (.86 + .28 * tone)[:, None]
            flower = mix(flower, np.clip(flower * 1.25 + .16, 0, 1), smoothstep(.2, .45, r))
            flower = mix(flower, full((1.0, .82, .25), p), smoothstep(.17, .13, r))
            c = mix(c, flower, on)
            rise = rise * (1 - on) + (1.0 - .5 * smoothstep(.35, .0, petal)) * on
        return c, .6 + .12 * tone, 0.0, 0.0, (size * .3 * rise).astype(F)
    return f


def bark(colour=(.4, .29, .2)):
    """Écorce à larges plaques."""
    base = np.clip(v(*colour) * v(1.15, 1.16, 1.14) + .03, 0, 1)

    def f(p):
        d, edge, tone = cells(p * v(1, .42, 1), .2)
        crack = smoothstep(.12, .02, edge)
        c = full(base, p) * (.82 + .36 * tone)[:, None]
        c = mix(c, full(base * v(.5, .42, .42), p), crack * .75)
        return c, .85, 0.0, 0.0, .035 * smoothstep(0, .25, edge)
    return f


TILE = (.93, .4, .17)


def tiles(axis=0, slope=None, wide=.34, long=.62):
    """Tuiles canal dodues : `axis` suit le faîtage ; les rangs descendent la pente `slope` (angle en radians, le long de Z)."""
    wide, long = wide * 1.45, long * 1.3

    def f(p):
        u = p[:, axis] / wide
        down = np.abs(p[:, 2 if axis == 0 else 0]) / np.cos(slope or 0) / long
        col = np.floor(u)
        row = np.floor(down + .22 * hash2(col, 9.0))
        x, y = u - col - .5, down + .22 * hash2(col, 9.0) - row
        dome = np.sqrt(np.clip(1 - (x * 2.05) ** 2, 0, 1))
        t = hash2(row, col)
        c = mix(full(TILE, p), full((1.0, .64, .34), p), t * .75)
        c = mix(c, full((.74, .24, .15), p), smoothstep(.72, .76, hash2(col, row + 3)) * .7)
        c = mix(c, np.clip(c * 1.2 + .07, 0, 1), smoothstep(.75, .95, dome) * .5)
        lip = smoothstep(.86, .93, y)  # Bout rond de chaque tuile, éclairé.
        c = mix(c, np.clip(c * 1.2 + .1, 0, 1), lip * .6)
        c = mix(c, full((.42, .15, .13), p), smoothstep(.45, 0, dome) * .75)
        c = c * (1 - .5 * smoothstep(.14, 0, y))[:, None]
        return c, .62, 0.0, 0.0, .13 * dome + .06 * y
    return f


def plaster(tint=(1, 1, 1), corner=None):
    """Enduit peint à la brosse, éclaté par endroits sur de grosses pierres. Blanc : la couleur vient du jeu."""
    def f(p):
        n = fbm(p * .7, 2)
        c = full(tint, p) * (.9 + .12 * n)[:, None]
        c = c * (1 - .1 * smoothstep(.6, .8, noise(p * v(1.1, .2, 1.1) + 7)))[:, None]
        k = fbm(p * 1.05 + 31)
        chip = smoothstep(.685, .7, k)
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], .8, .42, .05)
        c = mix(c, full((.93, .9, .86), p), smoothstep(.655, .67, k) * (1 - chip))  # Tranche claire de l'enduit.
        c = mix(c, stone(p, t, g), chip)
        return c, .82, 0.0, 0.0, np.where(chip > .5, -.05 - .015 * g + .02 * b, .012 * noise(p * 2.5))
    return f


def chips(p):
    return smoothstep(.65, .665, fbm(p * 1.05 + 31))


# --- Feuillages
def culled(net, others, depth):
    """Retire les faces noyées dans une autre forme."""
    deep = others(net.points) < -depth
    faces = [f for f in net.faces if not all(deep[list(f)])]
    used = sorted({k for f in faces for k in f})
    rename = {k: j for j, k in enumerate(used)}
    return Cage(net.points[used], [tuple(rename[k] for k in f) for f in faces], [(rename[a], rename[b]) for a, b in net.seams if a in rename and b in rename])


def crown(name, lobes, matter, blades=80, size=.5, n=3, bump=.16, seed=1, density=1.0, droop=.25, puffs=None):
    """Feuillage en grosses touffes rondes, comme des nuages, et quelques larges feuilles qui dépassent. `puffs` : nombre de touffes."""
    luck = np.random.default_rng(seed)
    area = np.array([r[0] * r[1] + r[1] * r[2] + r[0] * r[2] for _, r in lobes])
    few = len(lobes) > 5  # Longue guirlande : une ou deux touffes par lobe suffisent.
    total = (int(1.6 * len(lobes)) if few else max(int(blades * .26), 5 * len(lobes))) if puffs is None else puffs
    solids, balls = [], []
    for i, (c, r) in enumerate(lobes):
        count = max(int(round(total * area[i] / area.sum())), 1 if few else 3)
        big = min(np.sqrt(4 * area[i] / 3 / count) * 1.12, 1.05 * min(r))
        inner = tuple(q - .5 * big for q in r)
        solids.append(V.ellipsoid(c, inner))
        balls.append((v(*c), v(*inner), 2 if count > 4 else 0, None))  # Peu de touffes : elles couvrent déjà le cœur.
        for k in range(count):
            y = .1 if count == 1 else 1 - 1.72 * (k + .5) / count  # Peu de touffes dessous, on ne les voit pas.
            a = k * 2.39996 + i * 1.3
            seat = v(*c) + v(np.sqrt(max(1 - y * y, 0)) * np.cos(a), y, np.sqrt(max(1 - y * y, 0)) * np.sin(a)) * (v(*r) - .5 * big) * (count > 1)
            own = big * (.82 + .36 * luck.random())
            shape = v(own * 1.06, own * .92, own * 1.06) if count > 1 else v(*r)
            solids.append(V.ellipsoid(seat, shape))
            balls.append((seat, shape, 2, V.rot(y=float(luck.random() * 90)) if count > 1 else None))
    shape = V.union(*solids, k=.02 * M.SCALE / 20)
    cages = []
    for i, (c, r, fine, turn) in enumerate(balls):
        if not fine:
            continue
        net = ball(c, r * (1.05 if fine == 2 else 1), fine, turn)
        net = culled(net, V.union(*[q for k, q in enumerate(solids) if k != i]), .06 * float(min(r)))
        if net.faces:
            net.normals = V.gradient(shape, net.points, .02)
            cages.append(net)
    count = int(round(blades * .26))
    seats = []
    for i, (c, r) in enumerate(lobes):
        some = int(round(count * area[i] / area.sum()))
        for k in range(some):
            y = 1 - 2 * (k + .5) / some
            a = k * 2.39996 + i
            seats.append(v(*c) + v(np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)) * v(*r))
    if seats:
        seats = np.array(seats, F)
        for _ in range(6):
            seats = seats - shape(seats)[:, None] * V.gradient(shape, seats, .05) * .8
        for at, up in zip(seats, V.gradient(shape, seats, .1)):
            side = np.cross(up, luck.normal(size=3)); side /= np.linalg.norm(side)
            lean = up * (.8 + .3 * luck.random()) + np.cross(side, up) * (.5 - luck.random()) - v(0, 1, 0) * droop
            lean = (lean / np.linalg.norm(lean)).astype(F)
            long, wide = size * (.7 + .5 * luck.random()), size * .34
            base = at - up * size * .12
            rows = [[base - side * wide * w + lean * long * t - up * long * .22 * t * t, base + side * wide * w + lean * long * t - up * long * .22 * t * t] for t, w in ((0, .35), (.4, 1.0), (.78, .72), (1, .12))]
            cages.append(plate(rows, up))
    return made(name, shape, join(*cages), matter, density=density, edge=min(.28 * M.SCALE / 20, .3 * float(min(min(q[1]) for q in balls))), sun=.2)


def flame(name, foot, high, wide, matter, twist=2.6, folds=5, sides=10, rings_=13, sway=.0, seed=1, density=1.0):
    """Cyprès de dessin animé : une flamme torsadée, à gros plis, la pointe qui penche. `foot` : base ; `high`, `wide` : hauteur et rayon."""
    f = v(*foot)

    def shape(p):
        q = p - f
        t = np.clip(q[:, 1] / high, 0, 1)
        lean = sway * t ** 3
        x, z = q[:, 0] - lean, q[:, 2] - .35 * lean
        body = wide * np.interp(t, (0, .06, .16, .32, .5, .7, .86, .95, 1), (.3, .72, .94, 1, .9, .64, .36, .17, .02)).astype(F)
        a = np.arctan2(z, x)
        fold = 1 + .34 * np.abs(np.cos(folds * .5 * (a + twist * t * 2))) - .17 + .05 * np.sin(t * 31 + 2 * np.cos(a))
        d = np.hypot(x, z) - body * fold
        return np.maximum(d * .8, np.maximum(-q[:, 1], q[:, 1] - high))
    loops = []
    for t in np.concatenate([[.004, .05], np.linspace(.13, .94, rings_ - 3), [.995]]):
        a = np.linspace(0, 2 * np.pi, sides, endpoint=False) - twist * t * 2
        out = np.stack([np.cos(a), 0 * a, np.sin(a)], -1).astype(F)
        middle = f + v(sway * t ** 3, high * t, .35 * sway * t ** 3)
        reach = np.full(sides, .01, F)
        for _ in range(24):
            reach = np.maximum(reach - shape(middle + out * reach[:, None]) * .9, .01)
        loops.append(middle + out * reach[:, None])
    net = rings(loops, True, True, True)
    net.normals = V.gradient(shape, net.points, .06)
    return made(name, shape, net, matter, density=density, edge=.22, sun=.16)


def fruits(name, seats, radius, matter, fine=2):
    """Fruits ronds et dodus. `seats` : centres."""
    r = radius * 1.2
    solids = [V.union(V.ellipsoid(at, (r, 1.06 * r, r)), V.ellipsoid(v(*at) - v(0, 1.02 * r, 0), (.3 * r, .3 * r, .3 * r)), k=.2 * r) for at in seats]
    nets = [ball(at, (1.02 * r, 1.12 * r, 1.02 * r), fine).on(shape, settle=False) for at, shape in zip(seats, solids)]
    return made(name, V.union(*solids), join(*nets), matter, edge=0.0)


def lemon(p):
    return mix(full((1.0, .68, .0), p), full((1.0, .83, .12), p), noise(p * 5)), .3, 0.0, .13, .003 * noise(p * 40)


def limb(name, lines, matter, sides=6):
    """Tronc et branches : (points, rayons)."""
    pairs = []
    for line, radii in lines:
        q = np.array(line, F)
        taper = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(radii)), radii)

        def shape(p, q=q, taper=taper):
            d, t = V.along(q, p)
            return d - np.interp(t, np.linspace(0, 1, len(taper)), taper).astype(F)
        pairs.append((thin(shape, float(min(radii))), sweep(line, radii, sides, start=False).on(shape, settle=False)))
    shape, cage = group(*pairs)
    return made(name, shape, cage, matter)
