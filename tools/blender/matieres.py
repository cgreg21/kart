"""Matières et pièces du décor, au-dessus de maconnerie.py. Une matière : points (m) -> (couleur, rugosité, métal, lueur, hauteur du relief en m)."""
import numpy as np

import maconnerie as M
import volumes as V
from cages import Cage, ball, cast, join, lathe, sweep
from maconnerie import block, courses, crate, fbm, hash2, moved, plate, stone, turned
from studio import Retopo
from volumes import F, length, mix, noise, smoothstep, v


def full(c, p):
    return np.tile(v(*c), (len(p), 1))


def made(name, shape, cage, matter, mask=None, density=1.0):
    """Pièce d'une seule matière. `mask` : zones teintées par le jeu."""
    s = M.SCALE
    few = matter(np.zeros((5, 3), F) + .37)  # Un mélange mal formé donnerait un tableau N x N et remplirait la mémoire.
    assert np.shape(few[0]) == (5, 3) and all(np.shape(q) in ((), (5,)) for q in few[1:]), "%s : matière mal formée %s" % (name, [np.shape(q) for q in few])
    return Retopo(name, M.metres(shape), M.small(cage), lambda p: matter(p * s)[:4], lambda p: matter(p * s)[4] / s, team=(lambda p: mask(p * s)) if mask else False, density=density)


def boxes(parts):
    """Plusieurs boîtes d'une même matière : (bas, haut, faces cachées)."""
    parts = [tuple(b) + ((),) * (3 - len(b)) for b in parts]
    return V.union(*[block(a, b) for a, b, _ in parts]), join(*[crate(a, b, tuple(skip)) for a, b, skip in parts])


def tubes(lines, radius, sides=5):
    """Barres et cordages. `lines` : listes de points."""
    shapes = [lambda p, q=np.array(line, F): V.along(q, p)[0] - radius for line in lines]
    shape = V.union(*shapes)
    return shape, join(*[sweep(line, [radius], sides, dome=.3).on(s, settle=False) for line, s in zip(lines, shapes)])


def spin(profile, sides, at=(0, 0, 0), cuts=(), start=False, end=False):
    solid, c = M.revolve(profile), v(*at)
    return (lambda p: solid(p - c)), moved(turned(profile, sides, cuts, start, end), at)


def group(*pairs):
    """Réunit des couples (forme, cage)."""
    return V.union(*[a for a, _ in pairs]), join(*[b for _, b in pairs])


def pot(at, size):
    line = [(0, .3), (.1, .34), (.35, .5), (.65, .48), (.85, .33), (.9, .42), (1.0, .43), (1.0, .32), (.9, .25)]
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
    return (lambda p: away(p) - thick), join(*cages)


# --- Matières
def rock(wide=1.1, high=.5, joint=.045, base=M.OCHRE, light=M.CREAM, damp=0.0):
    def f(p):
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], wide, high, joint)
        return stone(p, t, g, base, light, damp=smoothstep(damp, damp - 1.5, p[:, 1]) if damp else 0.0), .88 - .1 * t, 0.0, 0.0, M.rough_stone(p, g, b) + .04 * (t - .5) * (1 - g)
    return f


def wood(colour, along=0, plank=.3, across=1):
    """Bois veiné. `along` : axe des fibres ; `across` : axe où les planches se suivent."""
    stretch = np.array([6.0, 6.0, 6.0], F)
    stretch[along] = .7

    def f(p):
        row = np.floor(p[:, across] / plank + .5 * 0)
        gap = 1 - smoothstep(.006, .022, (.5 - np.abs(p[:, across] / plank - row - .5)) * plank)
        grain = fbm(p * stretch + hash2(row)[:, None] * 40, 3)
        c = v(*colour) * (.62 + .7 * grain + .22 * hash2(row, 2.0))[:, None]
        nail = np.abs(np.mod(p[:, along] + .3 * hash2(row, 5), 1.4) - .7) < .02
        c = c * (1 - .6 * gap - .3 * nail)[:, None]
        return c, .8 - .1 * grain, 0.0, 0.0, -.02 * gap + .012 * grain
    return f


def iron(colour=(.13, .135, .15), rough=.45):
    def f(p):
        n = noise(p * 9)
        c = mix(full(colour, p), full((.34, .2, .12), p), smoothstep(.72, .9, n) * .6)
        return c, rough + .25 * n, .55, 0.0, .004 * n
    return f


def cloth(one, two, wide=.5, axis=0, shift=0.0):
    """Toile à larges rayures, un peu passée."""
    def f(p):
        k = np.mod(np.floor((p[:, axis] + shift) / wide), 2)
        c = np.where((k == 0)[:, None], v(*one), v(*two))
        weave = noise(p * 60)
        fade = fbm(p * 1.7)
        return c * (.86 + .1 * weave + .16 * (fade - .5))[:, None], .92, 0.0, 0.0, .004 * weave + .03 * (noise(p * 2.2) - .5)
    return f


def clay(colour=(.74, .34, .19), at=(0, 0)):
    def f(p):
        r = np.hypot(p[:, 0] - at[0], p[:, 2] - at[1])
        rings = np.sin(p[:, 1] * 130) * .5 + .5
        old = smoothstep(.5, .85, fbm(p * 3.0 + 5))
        c = mix(full(colour, p) * (.85 + .3 * noise(p * 6))[:, None], full((.86, .74, .6), p), old * .5)
        return c, .85, 0.0, 0.0, .003 * rings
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


def leaves(dark, light, size=.32, bloom=None, share=0.0, ground=0.0):
    """Feuillage touffu : une feuille par cellule, ombre entre elles. `bloom` : couleur des fleurs, sur une part `share`."""
    def f(p):
        d, edge, tone = cells(p * v(1, 1.25, 1), size)
        c = mix(full(dark, p), full(light, p), np.clip(.1 + .75 * tone + .3 * (fbm(p * .8) - .5), 0, 1))
        c = mix(c, full(light, p) * 1.12, smoothstep(.35, .1, d) * .35)
        if bloom is not None:
            petal = smoothstep(-.02, .02, share - np.abs(hash2(tone * 91, 7.0) + .25 * (fbm(p * 1.1 + 4) - .5)))
            c = mix(c, full(bloom, p) * (.72 + .5 * tone)[:, None], petal)
        c = c * (.42 + .58 * smoothstep(0, .3, edge))[:, None]
        return c, .62 + .2 * tone, 0.0, 0.0, size * (.3 * (1 - d) + .12 * smoothstep(0, .25, edge))
    return f


def bark(colour=(.4, .29, .2)):
    def f(p):
        n = fbm(p * v(6, 1.2, 6), 3)
        crack = smoothstep(.06, 0, np.abs(noise(p * v(7, 1.6, 7) + 3) - .5))
        return full(colour, p) * (.6 + .75 * n - .3 * crack)[:, None], .92, 0.0, 0.0, .03 * n - .03 * crack
    return f


TILE = (.8, .37, .19)


def tiles(axis=0, slope=None, wide=.34, long=.62):
    """Tuiles canal : `axis` suit le faîtage ; les rangs descendent la pente `slope` (angle en radians, le long de Z)."""
    def f(p):
        u = p[:, axis] / wide
        down = np.abs(p[:, 2 if axis == 0 else 0]) / np.cos(slope or 0) / long
        col = np.floor(u)
        row = np.floor(down + .35 * hash2(col, 9.0))
        x, y = u - col - .5, down + .35 * hash2(col, 9.0) - row
        dome = np.sqrt(np.clip(1 - (x * 2.15) ** 2, 0, 1))
        t = hash2(row, col)
        c = mix(full(TILE, p), full((.93, .6, .36), p), t * .7)
        c = mix(c, full((.56, .26, .17), p), smoothstep(.6, .95, hash2(col, row + 3)) * .7)
        c = mix(c, full((.45, .42, .28), p), smoothstep(.6, .85, fbm(p * .9 + 2)) * .35)
        c = c * (.4 + .6 * dome)[:, None] * (1 - .4 * smoothstep(.12, 0, y))[:, None]
        return c, .82, 0.0, 0.0, .1 * dome + .035 * (1 - y)
    return f


def plaster(tint=(1, 1, 1), corner=None):
    """Enduit à la chaux, écaillé par endroits sur la pierre. Blanc : la couleur vient du jeu."""
    def f(p):
        n = fbm(p * .8)
        c = full(tint, p) * (.8 + .2 * n + .07 * noise(p * 9))[:, None]
        streak = smoothstep(.56, .82, noise(p * v(1.6, .14, 1.6) + 7)) * .2
        c = c * (1 - streak)[:, None]
        chip = chips(p)
        g, t, b = courses(p[:, 0] + p[:, 2], p[:, 1], .7, .34, .03)
        c = mix(c, stone(p, t, g), chip)
        return c, .9, 0.0, 0.0, np.where(chip > .5, -.02 - .015 * g, .008 * noise(p * 7))
    return f


def chips(p):
    return smoothstep(.66, .69, fbm(p * 1.05 + 31))


# --- Feuillages
def canopy(lobes, bump=.16):
    """Volume d'un feuillage : ellipsoïdes (centre, rayons) fondus et bosselés."""
    solid = V.union(*[V.ellipsoid(c, r) for c, r in lobes], k=.3)
    return lambda p: solid(p) - bump * (noise(p * 1.7) - .5) * 2 - bump * .5 * (noise(p * 4.1) - .5)


def crown(name, lobes, matter, blades=80, size=.5, n=3, bump=.16, seed=1, density=1.0, droop=.25):
    """Couronne de quads, sans les faces cachées entre deux lobes, et lames de feuillage qui brisent la silhouette."""
    luck = np.random.default_rng(seed)
    shape = canopy(lobes, bump)
    cages, seats = [], []
    area = np.array([r[0] * r[1] + r[1] * r[2] + r[0] * r[2] for _, r in lobes])
    for i, (c, r) in enumerate(lobes):
        net = ball(c, r, n)
        others = [V.ellipsoid(a, b) for k, (a, b) in enumerate(lobes) if k != i]
        if others:
            deep = V.union(*others)(net.points) < -.12 * min(r)
            net.faces = [f for f in net.faces if not all(deep[list(f)])]
            used = sorted({k for f in net.faces for k in f})
            rename = {k: j for j, k in enumerate(used)}
            net = Cage(net.points[used], [tuple(rename[k] for k in f) for f in net.faces], [(rename[a], rename[b]) for a, b in net.seams if a in rename and b in rename])
        # Assez près de la vraie surface pour ne pas plier les quads.
        for _ in range(6):
            net.points = net.points - np.clip(shape(net.points), -.2, .2)[:, None] * V.gradient(shape, net.points, .05) * .7
        net.normals = V.gradient(shape, net.points, .15)
        cages.append(net)
        count = int(round(blades * area[i] / area.sum()))
        for k in range(count):
            y = 1 - 2 * (k + .5) / count
            a = k * 2.39996 + i
            seats.append(v(*c) + v(np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)) * v(*r))
    seats = np.array(seats, F)
    for _ in range(6):
        seats = seats - shape(seats)[:, None] * V.gradient(shape, seats, .05) * .8
    normals = V.gradient(shape, seats, .1)
    for at, up in zip(seats, normals):
        side = np.cross(up, luck.normal(size=3)); side /= np.linalg.norm(side)
        lean = up * (.75 + .3 * luck.random()) + np.cross(side, up) * (.5 - luck.random()) - v(0, 1, 0) * droop
        lean = (lean / np.linalg.norm(lean)).astype(F)
        long, wide = size * (.7 + .6 * luck.random()), size * .3
        base = at - up * size * .15
        rows = [[base - side * wide * w + lean * long * t, base + side * wide * w + lean * long * t] for t, w in ((0, .5), (.55, 1.0), (1, .08))]
        cages.append(plate(rows, up))
    return made(name, shape, join(*cages), matter, density=density)


def fruits(name, seats, radius, matter):
    """Fruits à facettes adoucies. `seats` : centres."""
    r = radius
    pairs = [spin([(-1.3 * r, .12 * r), (-.55 * r, .85 * r), (.55 * r, .85 * r), (1.3 * r, .12 * r)], 6, at) for at in seats]
    shape, cage = group(*pairs)
    return made(name, shape, cage, matter)


def lemon(p):
    return full((1.0, .79, .09), p) * (.85 + .2 * noise(p * 14))[:, None], .4, 0.0, 0.0, .004 * noise(p * 60)


def limb(name, lines, matter, sides=6):
    """Tronc et branches : (points, rayons)."""
    pairs = []
    for line, radii in lines:
        q = np.array(line, F)
        taper = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(radii)), radii)

        def shape(p, q=q, taper=taper):
            d, t = V.along(q, p)
            return d - np.interp(t, np.linspace(0, 1, len(taper)), taper).astype(F)
        pairs.append((shape, sweep(line, radii, sides, start=False).on(shape, settle=False)))
    shape, cage = group(*pairs)
    return made(name, shape, cage, matter)
