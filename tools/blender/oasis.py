"""Décor de l'Oasis solaire, d'après les planches AG02 : grès doré, lapis, or et lueurs turquoise. Avant vers -Z, origine au sol.
Un modèle par fonction ; ceux dont M.SCALE change sont aussi dans DecorSculpt.SCALES."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

GRES, CLAIR = (.76, .47, .26), (.97, .74, .47)
BLEU, OR, EAU = (.05, .12, .42), (.93, .62, .2), (.1, .9, .85)
sand = lambda wide=1.5, high=.75, joint=.05: rock(wide, high, joint, v(*GRES), v(*CLAIR))


# --- Matières
def gold(p):
    n = fbm(p * 1.3)
    return full(OR, p) * (.7 + .5 * n)[:, None], .34 + .2 * n, .75, 0.0, .02 * noise(p * 3)


def tiled(size=1.2, axes=(0, 1)):
    """Carreaux de lapis à étoile d'or."""
    def f(p):
        q = p[:, list(axes)] / size
        c, at = np.floor(q), np.mod(q, 1) - .5
        t = hash2(c[:, 0], c[:, 1])
        turn = np.stack([at[:, 0] + at[:, 1], at[:, 0] - at[:, 1]], -1) * .7071
        star = np.abs(np.minimum(np.abs(at).max(-1), np.abs(turn).max(-1)) - .3)
        line = smoothstep(.05, .03, star) + smoothstep(.46, .48, np.abs(at).max(-1))
        line = np.clip(line, 0, 1)
        c = mix(full(BLEU, p) * (.7 + .8 * t)[:, None], full(OR, p), line)
        return c, .3 + .1 * t, .5 * line, 0.0, .02 * line
    return f


def ribbed(count=16):
    """Coupole de lapis à côtes d'or. Autour de l'axe Y ; `at` ajouté par l'appelant."""
    def f(p):
        a = np.arctan2(p[:, 0], p[:, 2]) * count / (2 * np.pi)
        rib = smoothstep(.42, .47, np.abs(np.mod(a, 1) - .5))
        t = hash2(np.floor(a), np.floor(p[:, 1] * 2.2))
        c = mix(full(BLEU, p) * (.8 + .5 * t)[:, None], full(OR, p), rib)
        return c, .26, .6 * rib, 0.0, .04 * rib
    return f


def shifted(matter, by):
    return lambda p: matter(p - v(*by))


def glyphs(p, u, wide, low, high, cell=.62):
    """Colonne de signes gravés entre deux hauteurs : 1 dans le trait."""
    q = np.stack([u / cell, p[:, 1] / cell], -1)
    c, at = np.floor(q + v(.5, 0)[:2]), np.abs(np.mod(q + v(.5, 0)[:2], 1) - .5)
    k = np.floor(hash2(c[:, 1] * 3.3, np.abs(c[:, 0]) + 7) * 4)
    ring = np.abs(np.hypot(at[:, 0], at[:, 1]) - .24) < .07
    bars = (np.abs(at[:, 1] - .16) < .06) & (at[:, 0] < .36)
    cross = (at.min(-1) < .07) & (at.max(-1) < .36)
    wave = np.abs(at[:, 1] - .2 * np.abs(np.sin(q[:, 0] * 9))) < .07
    drawn = np.select([k == 0, k == 1, k == 2], [ring, bars, cross], wave)
    return (drawn & (np.abs(u) < wide) & (p[:, 1] > low) & (p[:, 1] < high)).astype(F)


def facade(pitch, base, row, half=.62, tall=1.5, lit=.6, frieze=None):
    """Mur de grès à baies en ogive, certaines éclairées, sous une frise de lapis (bas, haut)."""
    stones = sand(1.3, .62)

    def f(p):
        c, r, m, g, h = stones(p)
        side = np.abs(np.abs(p[:, 0]) - np.abs(p[:, 0]).max()) < .3
        u = np.where(side, p[:, 2], p[:, 0])
        k, l = np.floor(u / pitch), np.floor((p[:, 1] - base) / row)
        x, y = (u / pitch - k - .5) * pitch, p[:, 1] - base - l * row - row * .42
        point = np.where(y > 0, np.hypot(np.abs(x) + half * .55, y) - half * 1.55, np.maximum(np.abs(x) - half, -y - tall))
        inside, frame = point < 0, (point >= 0) & (point < .2)
        keep = (l >= 0) & ((frieze is None) or (p[:, 1] < (frieze or (0, 0))[0] - .3))
        warm = hash2(k + l * 7, side * 1.0) < lit
        lattice = np.maximum(np.abs(np.mod((x + y) / .32, 1) - .5), np.abs(np.mod((x - y) / .32, 1) - .5)) > .38
        hole = np.where(warm[:, None], v(1.0, .62, .25), v(.12, .08, .12)) * (1 - .7 * lattice)[:, None]
        c = np.where((inside & keep)[:, None], hole, np.where((frame & keep)[:, None], v(.99, .84, .6), c))
        glow = (inside & keep & warm & ~lattice) * .55
        h = np.where(inside & keep, -.12, np.where(frame & keep, .08, h))
        if frieze:
            band = (p[:, 1] > frieze[0]) & (p[:, 1] < frieze[1])
            t = tiled(1.0)(np.stack([u, p[:, 1] - frieze[0], 0 * u], -1).astype(F))
            c, r, m = np.where(band[:, None], t[0], c), np.where(band, t[1], r), np.where(band, t[2], m)
        return c.astype(F), np.broadcast_to(r, len(p)).astype(F), np.broadcast_to(m, len(p)).astype(F), glow.astype(F), h.astype(F)
    return f


# --- Pièces
def frustum(low, high, y0, y1, at=(0, 0), skip=()):
    """Tronc de pyramide. `low`, `high` : demi-côtés (x, z)."""
    a, b, c = v(*low), v(*high), v(at[0], 0, at[1])

    def f(p):
        q = p - c
        t = np.clip((q[:, 1] - y0) / (y1 - y0), 0, 1)[:, None]
        return np.maximum((np.abs(q[:, [0, 2]]) - (a * (1 - t) + b * t)).max(-1) * .97, np.maximum(y0 - q[:, 1], q[:, 1] - y1))
    ring = lambda s, y: [(-s[0], y, -s[1]), (s[0], y, -s[1]), (s[0], y, s[1]), (-s[0], y, s[1])]
    lo, hi, parts = ring(a, y0), ring(b, y1), []
    for k in range(4):
        i, j = k, (k + 1) % 4
        n = np.cross(v(*hi[i]) - v(*lo[i]) if max(b) > .05 else v(*hi[j]) * 0 + v(0, y1, 0) - v(*lo[i]), v(*lo[j]) - v(*lo[i]))
        n /= np.linalg.norm(n)
        out = v(lo[i][0] + lo[j][0], 0, lo[i][2] + lo[j][2])
        parts.append(plate([[lo[i], lo[j]], [hi[i], hi[j]]], n if n @ out > 0 else -n))
    if "+y" not in skip and max(b) > .05:
        parts.append(plate([[hi[0], hi[1]], [hi[3], hi[2]]], (0, 1, 0)))
    return f, moved(join(*parts), c)


def ringed(surfaces, count=36, sectors=8):
    """Anneaux autour de Y : (rayon, hauteur) -> (rayon, hauteur), normale (dehors, haut). En secteurs : une couronne entière gaspille la texture."""
    turns = np.linspace(0, 2 * np.pi, count + 1)
    step, out = -(-count // sectors), []
    for (r0, y0), (r1, y1), (nr, ny) in surfaces:
        for first in range(0, count, step):
            a = turns[first:first + step + 1]
            rows = [[(r * np.sin(k), y, r * np.cos(k)) for k in a] for r, y in ((r0, y0), (r1, y1))]
            out.append(plate(rows, np.array([(nr * np.sin(k), ny, nr * np.cos(k)) for k in a] * 2, F)))
    return join(*out)


def upright(pair):
    """Bascule une pièce d'axe Y sur l'axe Z."""
    shape, cage = pair
    turn = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], F)
    cage.points, cage.normals = cage.points @ turn.T, cage.normals @ turn.T
    return (lambda p: shape(p @ turn)), cage


def egg(c, r, n=4):
    shape, cage = V.ellipsoid(c, r), ball(c, r, n)
    cage.normals = V.gradient(shape, cage.points, .03)
    return shape, cage


def dome(at, R, sides=16):
    return spin([(h * R, r * R) for h, r in ((0, 1.0), (.28, 1.07), (.6, .93), (.88, .62), (1.06, .27), (1.18, .07))], sides, at)


def spike(at, R):
    return spin([(h * R, r * R) for h, r in ((1.12, .1), (1.25, .16), (1.36, .05), (1.5, .11), (1.62, .03), (1.95, .02))], 6, at)


def merlons(lines, y, size=(.5, .9, .35), gap=1.5):
    """Créneaux le long de segments ((x0, z0), (x1, z1))."""
    parts = []
    for (x0, z0), (x1, z1) in lines:
        n = max(int(round(np.hypot(x1 - x0, z1 - z0) / gap)), 1)
        flat = abs(x1 - x0) > abs(z1 - z0)
        for k in range(n):
            t = (k + .5) / n
            x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
            a, b = (size[0], size[2]) if flat else (size[2], size[0])
            parts.append(((x - a, y, z - b), (x + a, y + size[1], z + b), ("-y",)))
    return parts


# --- Grandes pièces
def obelisque():
    """Obélisque des crêtes, 25 m, signes turquoise allumés, pointe d'or."""
    def shaft(p):
        c, r, m, g, h = sand(2.6, 1.4, .06)(p)
        side = np.abs(p[:, 0]) > np.abs(p[:, 2])
        u = np.where(side, p[:, 2], p[:, 0])
        sign = glyphs(p, u, .9, 4.6, 20.6)
        edge = (np.abs(np.abs(u) - 1.12) < .06) & (p[:, 1] > 4.2) & (p[:, 1] < 21)
        c = np.where((sign > 0)[:, None], v(*EAU), np.where(edge[:, None], v(*OR), c))
        return c.astype(F), np.where(edge, .35, .8).astype(F), (.7 * edge).astype(F), (.85 * sign).astype(F), np.where(sign > 0, -.06, h).astype(F)
    return bake("obelisque", [
        lambda: made("fut", *frustum((1.75, 1.75), (1.2, 1.2), 3.2, 22.0), shaft),
        lambda: made("pointe", *group(frustum((1.2, 1.2), (.02, .02), 22.0, 25.0), frustum((1.4, 1.4), (1.35, 1.35), 21.7, 22.1)), gold),
        lambda: made("socle", *group(frustum((4.6, 4.6), (4.4, 4.4), -2.5, .9), frustum((3.4, 3.4), (3.2, 3.2), .9, 2.1), frustum((2.4, 2.4), (2.2, 2.2), 2.1, 3.2)), sand())], 512)


DIAL = 31.0


def cadran():
    """Grand cadran horizontal, 62 m de diamètre : la route pend le long de son bord. Origine au centre, sur le dessus."""
    M.SCALE = 60.0
    body = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - DIAL, np.abs(p[:, 1] + 1.6) - 1.6)

    def face(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        c, rough, m, g, h = sand(3.2, 1.6, .08)(p[:, [0, 2, 1]])
        ray = np.abs(np.mod(a * 12 / np.pi, 1) - .5)
        panel = (r > 23.4) & (r < 29.4) & (ray < .43)
        t = tiled(2.0)(np.stack([a * 26, r - 23.4, 0 * r], -1).astype(F))
        c = np.where(panel[:, None], t[0], c)
        mark = (r > 13) & (r < 22.6) & (ray * r * np.pi / 12 > r * np.pi / 24 - .32)
        wavy = np.abs(np.mod(a * 6 / np.pi + .25 * np.sin(r * .9), 1) - .5)
        sun = (r < 5.6) | ((r < 11.6) & (wavy > .18 + .032 * (r - 5.6) + .1))
        rim = (np.abs(r - 23.0) < .35) | (np.abs(r - 30.0) < .55) | (np.abs(r - 12.4) < .3)
        gilt = mark | sun | rim | (panel & (t[2] > .1))
        c = np.where((mark | sun | rim)[:, None], v(*OR) * (.75 + .4 * noise(p * .8))[:, None], c)
        side = r > DIAL - .1
        line = side & (np.abs(p[:, 1] + 1.6) < .5)
        c = np.where(line[:, None], v(*EAU), c)
        return c.astype(F), np.where(gilt, .36, rough).astype(F), (.7 * gilt).astype(F), (.9 * line).astype(F), np.where(gilt, .22, h * .5).astype(F)
    cage = ringed([((1.0, 0), (12.4, 0), (0, 1)), ((12.4, 0), (DIAL, 0), (0, 1)), ((DIAL, 0), (DIAL, -3.2), (1, 0)), ((DIAL, -3.2), (12.4, -3.2), (0, -1)), ((12.4, -3.2), (1.0, -3.2), (0, -1))], 40)
    # Le style : une lame qui part du centre et dont l'ombre court sur les heures.
    a, b, top = (0, 0, 24.0), (0, 0, -9.0), (0, 36.0, -9.0)
    wide = .9
    sheets = []
    for s in (-1, 1):
        q = [v(s * wide, 0, 0) + v(*k) for k in (a, b, top)]
        tri = Cage([q[0] - v(s * wide * .8, 0, 0), q[1], q[2] - v(s * wide * .5, 0, 0)], [(0, 1, 2)])
        tri.normals = np.tile(v(s, 0, 0), (3, 1))
        sheets.append(tri)
    sheets.append(plate([[(-wide, 0, -9), (wide, 0, -9)], [(-wide * .5, 36, -9), (wide * .5, 36, -9)]], (0, 0, -1)))
    sheets.append(plate([[(-wide * .2, 0, 24), (wide * .2, 0, 24)], [(-wide * .5, 36, -9), (wide * .5, 36, -9)]], (0, .68, .73)))
    blade = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - wide * (1 - .5 * np.clip(p[:, 1] / 36, 0, 1)), -9 - p[:, 2]), np.maximum(-p[:, 1], (p[:, 1] * .675 + (p[:, 2] - 24) * .737)))

    def style(p):
        c, r, m, g, h = gold(p)
        down = p[:, 1] * .675 + (p[:, 2] - 24) * .737
        edge = (down > -1.3) | (p[:, 2] < -7.9)
        inner = tiled(3.0, (2, 1))(p)
        return np.where(edge[:, None], c, inner[0]).astype(F), np.where(edge, r, inner[1]).astype(F), np.where(edge, m, inner[2]).astype(F), 0.0, .1 * edge
    return bake("cadran", [lambda: made("disque", body, cage, face), lambda: made("style", blade, join(*sheets), style),
            lambda: made("moyeu", *spin([(-.2, 4.4), (1.2, 4.2), (1.9, 3.0), (2.2, .8)], 16), gold)], 2048)


def fut_cadran():
    """Tour qui porte le cadran, 40 m, évasée en haut. Origine au pied."""
    M.SCALE = 40.0

    def look(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        q = np.stack([a * 9.0, p[:, 1], 0 * r], -1).astype(F)
        c, rough, m, g, h = sand(2.2, 1.1, .07)(q)
        band = (np.mod(p[:, 1], 13) > 11.2) & (p[:, 1] < 38)
        t = tiled(1.7)(q)
        x, y = (np.mod(a * 6 / np.pi, 1) - .5) * np.pi * 9 / 6, np.mod(p[:, 1], 13) - 6
        niche = np.where(y > 0, np.hypot(np.abs(x) + .5, y) - 1.7, np.maximum(np.abs(x) - 1.2, -y - 4)) < 0
        lit = niche & (hash2(np.floor(a * 6 / np.pi), np.floor(p[:, 1] / 13)) < .55)
        c = np.where(band[:, None], t[0], np.where(niche[:, None], np.where(lit[:, None], v(1.0, .6, .25), v(.2, .11, .1)), c))
        return c.astype(F), np.where(band, t[1], rough).astype(F), np.where(band, t[2], 0).astype(F), (.5 * lit).astype(F), np.where(niche, -.3, h).astype(F)
    return bake("fut_cadran", [lambda: made("tour", *spin([(-14, 13), (0, 12), (1.6, 12), (1.6, 10), (13, 9), (26, 8.4), (32, 9), (37, 12.5), (40, 19)], 20), look)], 1024)


def anneau():
    """Anneau d'or et de lapis que la route traverse, axe Z, centré sur l'origine. Rayon libre : 12,5 m."""
    M.SCALE = 40.0
    R0, R1, Z = 12.5, 16.6, 1.7
    shape = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - (R0 + R1) / 2) - (R1 - R0) / 2, np.abs(p[:, 1]) - Z)
    cage = ringed([((R0, Z), (R1, Z), (0, 1)), ((R1, -Z), (R0, -Z), (0, -1)), ((R1, Z), (R1, -Z), (1, 0)), ((R0, -Z), (R0, Z), (-1, 0))], 40)

    def look(p):
        r, a = np.hypot(p[:, 0], p[:, 1]), np.arctan2(p[:, 0], p[:, 1])
        k = np.abs(np.mod(a * 12 / np.pi, 1) - .5)
        panel = (r > R0 + .85) & (r < R1 - .8) & (k < .42)
        t = tiled(1.2)(np.stack([a * 14.5, r, 0 * r], -1).astype(F))
        c, rough, m, g, h = gold(p)
        line = (r < R0 + .06) & (np.abs(p[:, 2]) < .5) | (np.abs(r - R0 - .45) < .12)
        c = np.where(line[:, None], v(*EAU), np.where(panel[:, None], t[0], c))
        return c.astype(F), np.where(panel, t[1], rough).astype(F), np.where(panel, t[2], np.where(line, 0, m)).astype(F), (.95 * line).astype(F), np.where(panel, -.12, h).astype(F)
    return bake("anneau", [lambda: made("anneau", *upright((shape, cage)), look)], 1024)


def balance():
    """Balance de pierre : socle à deux médaillons, fléau de 52 m penché de 9°. Attaches des plateaux : (±25,4, 15 ± 4, 0)."""
    M.SCALE = 40.0
    tilt = V.rot(z=9)

    def base(p):
        c, r, m, g, h = sand(2.4, 1.2, .08)(p)
        out = {}
        for y, R in ((6.0, 2.7), (12.0, 2.2)):
            d = np.hypot(p[:, 0], p[:, 1] - y)
            disc, ring = (d < R) & (np.abs(p[:, 2]) > 1.5), np.abs(d - R) < .28
            q = p - v(0, y, 0)
            loop = np.abs(np.hypot(q[:, 0] / .75, q[:, 1] - .75) - .7) < .22
            cross = ((np.abs(q[:, 0]) < .2) & (q[:, 1] < .2) & (q[:, 1] > -1.6)) | ((np.abs(q[:, 1]) < .2) & (np.abs(q[:, 0]) < 1.1))
            feather = (np.abs(np.hypot(q[:, 0] * 2.2, q[:, 1]) - 1.8) < .25) | ((np.abs(q[:, 0]) < .13) & (np.abs(q[:, 1]) < 1.9))
            sign = (loop | cross if y > 9 else feather) & disc
            c = np.where(disc[:, None], v(*BLEU), c)
            c = np.where(((ring & (np.abs(p[:, 2]) > 1.5)) | sign)[:, None], v(*OR), c)
            m = np.where((ring | sign) & (np.abs(p[:, 2]) > 1.5), .7, m)
            h = np.where(ring | sign, .15, np.where(disc, -.1, h))
        return c.astype(F), .75, m.astype(F), 0.0, h.astype(F)
    beam, sheets = [], []
    for s in (-1, 1):
        f, c = frustum((1.9, 2.0), (1.15, 1.35), 0.0, 25.0)
        lay = np.array([[0, s, 0], [-s, 0, 0], [0, 0, 1]], F) @ np.eye(3, dtype=F)
        turn = tilt @ lay
        c.points, c.normals = c.points @ turn.T + v(0, 15, 0), c.normals @ turn.T
        beam.append(lambda p, f=f, turn=turn: f((p - v(0, 15, 0)) @ turn)), sheets.append(c)

    def stone_beam(p):
        q = (p - v(0, 15, 0)) @ tilt
        c, r, m, g, h = sand(2.6, 1.1, .08)(q)
        band = np.abs(np.abs(q[:, 0]) - 22.5) < .5
        lamp = (np.abs(q[:, 1]) < .16) & (np.abs(q[:, 2]) > .9) & (np.abs(q[:, 0]) > 4)
        c = np.where(band[:, None], v(*OR), np.where(lamp[:, None], v(*EAU), c))
        return c.astype(F), np.where(band, .35, .82).astype(F), (.7 * band).astype(F), (.9 * lamp).astype(F), h
    ends = []
    for s in (-1, 1):
        at = tilt @ v(s * 25.4, 0, 0) + v(0, 15, 0)
        roll = spin([(-1.9, 1.0), (-1.9, 1.5), (1.9, 1.5), (1.9, 1.0)], 12)
        shape, cage = upright(roll)
        ends.append(((lambda p, shape=shape, at=at: shape(p - at)), moved(cage, at)))
    return bake("balance", [
        lambda: made("socle", *group(frustum((9.5, 4.6), (3.4, 2.4), -3, 16.4), frustum((11.5, 6.4), (11.2, 6.1), -6, 0)), base),
        lambda: made("fleau", V.union(*beam), join(*sheets), stone_beam),
        lambda: made("bouts", *group(*ends), gold),
        lambda: made("pivot", *upright(spin([(-3.4, .6), (-3.4, 2.4), (-2.9, 2.7), (2.9, 2.7), (3.4, 2.4), (3.4, .6)], 18, (0, 0, -15))), gold)], 1024)


def balance_plateau():
    """Plateau d'or plein d'eau turquoise, pendu à quatre chaînes. Origine à l'attache."""
    M.SCALE = 20.0
    lines = [[(0, 0, 0), (np.cos(a) * 3.0, -5, np.sin(a) * 3.0), (np.cos(a) * 6.0, -10, np.sin(a) * 6.0)] for a in np.arange(4) * np.pi / 2 + .5]

    def links(p):
        k = np.sin(p[:, 1] * 7) > 0
        return full((.72, .47, .18), p) * (.6 + .6 * k)[:, None], .45, .7, 0.0, .06 * k

    def petals(p):
        a = np.arctan2(p[:, 0], p[:, 2]) * 14 / (2 * np.pi)
        x, y = np.abs(np.mod(a, 1) - .5), (p[:, 1] + 13.4) / 3.0
        leaf = np.abs(x - .42 * np.sqrt(np.clip(1 - y, 0, 1))) < .05
        rim = p[:, 1] > -10.45
        c, r, m, g, h = gold(p)
        c = np.where(rim[:, None], v(*EAU), np.where(leaf[:, None], v(.55, .28, .08), c))
        return c.astype(F), r, np.where(rim, 0, m).astype(F), (.8 * rim).astype(F), (.06 * leaf).astype(F)
    water = lambda p: (full((.12, .7, .72), p), .12, 0.0, .3 * np.ones(len(p), F), .02 * noise(p * 2))
    return bake("balance_plateau", [
        lambda: made("chaines", *tubes(lines, .16, 4), links),
        lambda: made("coupe", *spin([(-13.6, .3), (-13.4, 2.2), (-12.6, 4.4), (-11.4, 6.0), (-10.0, 6.6), (-10.0, 6.1)], 20), petals),
        lambda: made("eau", *spin([(-10.35, 6.2), (-10.3, 3.0), (-10.3, .1)], 20), water)], 512)


def colosse():
    """Souverain assis, 23 m, coiffe rayée d'or et de lapis."""
    M.SCALE = 30.0
    seat = [((-5.4, -4, -1.0), (5.4, 9.2, 7.0), ("-y",)), ((-4.8, 9.2, 4.0), (4.8, 16.5, 6.6), ("-y",)), ((-5.8, -4, -9.0), (5.8, .6, -1.0), ("-y", "+z"))]
    limbs = []
    for s in (-1, 1):
        x = s * 2.35
        limbs += [frustum((1.35, 1.5), (1.5, 1.7), .6, 9.0, (x, -4.9)), frustum((1.35, 1.0), (1.3, .7), .6, 1.7, (x, -7.2))]
        limbs.append((block((x - 1.5, 8.6, -6.8), (x + 1.5, 11.4, 3.4)), crate((x - 1.5, 8.6, -6.8), (x + 1.5, 11.4, 3.4), ("+z",))))
        limbs += [frustum((.95, 1.2), (1.1, 1.3), 11.2, 17.6, (s * 4.0, 1.6)), (block((s * 3.4 - .8, 11.3, -5.8), (s * 3.4 + .8, 12.7, 1.6)), crate((s * 3.4 - .8, 11.3, -5.8), (s * 3.4 + .8, 12.7, 1.6), ("+z",)))]
    limbs += [frustum((2.6, 1.7), (3.9, 2.1), 11.0, 17.8, (0, 1.8)), spin([(17.4, 1.2), (18.6, 1.1)], 10, (0, 0, 1.6))]

    def skin_(p):
        c, r, m, g, h = sand(3.0, 1.5, .05)(p)
        chest = (p[:, 1] > 15.2) & (p[:, 1] < 17.7) & (np.abs(p[:, 0]) < 3.2) & (p[:, 2] < 1.5)
        ring = np.mod(np.hypot(p[:, 0], (p[:, 1] - 18.6)) / .5, 2) < 1
        belt = np.abs(p[:, 1] - 11.9) < .35
        c = np.where(chest[:, None], np.where(ring[:, None], v(*OR), v(*BLEU)), np.where((belt & (np.abs(p[:, 0]) < 2.6))[:, None], v(*OR), c))
        return c.astype(F), .82, (.4 * chest).astype(F), 0.0, h

    def head_(p):
        c, r, m, g, h = sand(4.0, 2.6, .03)(p)
        eye = np.hypot((np.abs(p[:, 0]) - .58) / .42, (p[:, 1] - 20.9) / .17) < 1
        brow = np.abs(p[:, 1] - 21.35 - .1 * np.cos(np.abs(p[:, 0]) * 2)) < .09
        mouth = (np.abs(p[:, 1] - 19.65) < .08) & (np.abs(p[:, 0]) < .5)
        c = np.where((eye & (p[:, 2] < 1))[:, None], v(*EAU), np.where(((brow | mouth) & (p[:, 2] < 1) & (np.abs(p[:, 0]) < 1.2))[:, None], v(.25, .14, .1), c))
        return c.astype(F), .8, 0.0, (.6 * eye * (p[:, 2] < 1)).astype(F), h

    def cloth_(p):
        k = np.mod(np.floor((p[:, 1] + .35 * np.abs(p[:, 0])) / .42), 2) == 0
        c = np.where(k[:, None], v(*OR), v(*BLEU)) * (.8 + .3 * noise(p * 2))[:, None]
        return c.astype(F), np.where(k, .38, .6).astype(F), (.6 * k).astype(F), 0.0, (.05 * k).astype(F)
    wig = lambda: group(egg((0, 21.6, 1.9), (2.0, 1.9, 1.8), 4), frustum((3.0, .7), (1.9, .9), 17.4, 21.6, (0, 2.3)), *[frustum((.62, .35), (.5, .4), 16.4, 20.6, (s * 1.85, -.1)) for s in (-1, 1)])
    return bake("colosse", [
        lambda: made("trone", *boxes(seat), facade(2.4, 1.5, 6.4, .6, 1.8, .0)),
        lambda: made("corps", *group(*limbs), skin_),
        lambda: made("tete", *group(egg((0, 20.6, .9), (1.45, 1.75, 1.5), 5), frustum((.22, .3), (.1, .12), 20.0, 21.2, (0, -.72)), frustum((.3, .25), (.22, .2), 17.4, 19.2, (0, -.5))), head_),
        lambda: made("coiffe", *wig(), cloth_)], 1024)


def minaret():
    """Tour à coupole de lapis, 34 m."""
    M.SCALE = 30.0
    line = [(-3, 3.7), (1.6, 3.7), (1.6, 3.0), (19.6, 2.5), (20.6, 3.5), (21.6, 3.5), (21.6, 2.0), (26.4, 1.9), (27.2, 2.6), (27.9, 2.6)]

    def look(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        return facade(2.2, 3.0, 5.4, .45, 1.4, .6, (17.4, 19.2))(np.stack([a * 2.8, p[:, 1], 0 * a + .01], -1).astype(F))
    return bake("minaret", [lambda: made("tour", *spin(line, 12), look), lambda: made("coupole", *dome((0, 27.9, 0), 2.5), ribbed(12)), lambda: made("fleche", *spike((0, 27.9, 0), 2.5), gold),
            lambda: made("balustre", *boxes(merlons([((-2.6, -2.6), (2.6, -2.6)), ((-2.6, 2.6), (2.6, 2.6)), ((-2.6, -2.6), (-2.6, 2.6)), ((2.6, -2.6), (2.6, 2.6))], 21.4, (.35, .8, .2), 1.3)), sand())], 512)


def palais():
    """Palais du quartier haut : corps à baies éclairées, tourelles d'angle, trois coupoles. 26 x 16 m."""
    M.SCALE = 30.0
    W, D, H = 13.0, 8.0, 12.0
    walls = [((-W, -3, -D), (W, H, D), ("-y",)), ((-W * .45, H, -D * .55), (W * .45, H + 4.2, D * .55), ("-y",))]
    edge = [((-W, -D), (W, -D)), ((-W, D), (W, D)), ((-W, -D), (-W, D)), ((W, -D), (W, D))]
    towers = [spin([(-3, 2.0), (H + 2.4, 1.8), (H + 2.9, 2.4), (H + 3.6, 2.4)], 10, (sx * W, 0, sz * D)) for sx in (-1, 1) for sz in (-1, 1)]
    small = [(sx * W, H + 3.6, sz * D) for sx in (-1, 1) for sz in (-1, 1)]
    return bake("palais", [
        lambda: made("murs", *boxes(walls), facade(2.6, .4, 5.4, .72, 1.7, .55, (H - 1.5, H - .3))),
        lambda: made("tours", *group(*towers), sand(1.2, .6)),
        lambda: made("creneaux", *boxes(merlons(edge, H, (.5, .95, .3), 1.9)), sand()),
        lambda: made("coupole", *dome((0, H + 4.0, 0), 5.0, 20), ribbed(20)),
        lambda: made("coupolettes", *group(*[dome(at, 2.2, 10) for at in small]), lambda p: ribbed(10)(np.stack([np.abs(p[:, 0]) - W, p[:, 1], np.abs(p[:, 2]) - D], -1))),
        lambda: made("fleches", *group(spike((0, H + 4.0, 0), 5.0), *[spike(at, 2.2) for at in small]), gold)], 1024)


def rempart():
    """Pan de muraille de 10 m, 36 m de haut : la route court sur sa face -Z. Origine au pied, sous le milieu."""
    M.SCALE = 40.0
    H = 36.0
    tooth = [((x - .95, H, z - .35), (x + .95, H + 1.9, z + .35), ("-y",)) for x in (-3.75, -1.25, 1.25, 3.75) for z in (-1.75, 1.75)]
    return bake("rempart", [
        lambda: made("mur", *boxes([((-5, -10, -2), (5, H, 2), ("-y", "-x", "+x"))]), facade(5.0, 3.0, 11.0, 1.15, 3.6, .5, (H - 3.4, H - 1.2))),
        lambda: made("contrefort", *boxes([((-.9, -10, 2), (.9, H - 4.5, 3.6), ("-y", "-z")), ((-5, H - .9, -2.3), (5, H, 2.5), ("-x", "+x"))]), sand(1.6, .8)),
        lambda: made("creneaux", *boxes(tooth), sand())], 1024)


def porte():
    """Porte du souk : arc brisé de lapis entre deux tourelles. Passage de 19 m sur 14."""
    M.SCALE = 30.0
    H, OPEN, SPRING = 19.0, 9.7, 4.6
    wall = V.cut(block((-14, -2, -2.4), (14, H, 2.4)), archway(OPEN, -9, SPRING))
    stones = sand(1.6, .8)

    def look(p):
        c, r, m, g, h = stones(p)
        d = np.where(p[:, 1] > SPRING, np.hypot(p[:, 0], p[:, 1] - SPRING), np.abs(p[:, 0])) - OPEN
        front = np.abs(p[:, 2]) > 2.35
        band = front & (d > .5) & (d < 2.1)
        t = tiled(1.6)(np.stack([np.arctan2(p[:, 0], p[:, 1] - SPRING) * 11, d - .5, 0 * d], -1).astype(F))
        top = front & (p[:, 1] > H - 2.4) & (p[:, 1] < H - .7)
        u = tiled(1.7)(p - v(0, H - 2.4, 0))
        lamp = front & (d > .12) & (d < .38)
        c = np.where(band[:, None], t[0], np.where(top[:, None], u[0], np.where(lamp[:, None], v(*EAU), c)))
        return c.astype(F), np.where(band | top, .32, r).astype(F), np.where(band, t[2], np.where(top, u[2], 0)).astype(F), (.9 * lamp).astype(F), h
    towers = [spin([(-2, 3.3), (H + 1.5, 2.8), (H + 2.2, 3.6), (H + 3.2, 3.6)], 12, (s * 15.4, 0, 0)) for s in (-1, 1)]
    round_ = lambda p: ribbed(12)(np.stack([np.abs(p[:, 0]) - 15.4, p[:, 1], p[:, 2]], -1))

    def tower_(p):
        a = np.arctan2(np.abs(p[:, 0]) - 15.4, p[:, 2])
        return facade(2.4, 4.0, 6.0, .5, 1.6, .7, (H - 1.4, H + .4))(np.stack([a * 3.1, p[:, 1], 0 * a + .01], -1).astype(F))
    return bake("porte", [
        lambda: made("mur", wall, arch_wall(14, 0, H, OPEN, SPRING, 4.8, 12, sides=False), look),
        lambda: made("tourelles", *group(*towers), tower_),
        lambda: made("coupoles", *group(*[dome((s * 15.4, H + 3.2, 0), 3.4, 12) for s in (-1, 1)]), round_),
        lambda: made("fleches", *group(*[spike((s * 15.4, H + 3.2, 0), 3.4) for s in (-1, 1)]), gold),
        lambda: made("creneaux", *boxes(merlons([((-12, -1.8), (12, -1.8)), ((-12, 1.8), (12, 1.8))], H, (.6, 1.2, .35), 2.2)), sand())], 1024)


def arche_gres():
    """Arche naturelle de grès strié, passage de 22 m sur 13."""
    M.SCALE = 40.0
    line = np.array([(-17, -6, 1), (-16.6, 4, .6), (-13.5, 12.5, 0), (-6, 18.0, -.4), (2, 19.4, 0), (10, 16.8, .5), (15.4, 9.5, .3), (17.5, 1, 0), (18.4, -6, 0)], F)
    radii = [6.4, 4.4, 3.5, 3.1, 3.0, 3.3, 3.9, 5.0, 7.0]

    def shape(p):
        d, t = V.along(line, p)
        ledge = np.abs(np.mod(p[:, 1] / 2.6 + noise(p * .14), 1) - .5)
        return d - np.interp(t, np.linspace(0, 1, len(radii)), radii).astype(F) + .9 * (fbm(p * .16) - .5) * 2 + .8 * (.25 - ledge)

    def strata(p):
        n = fbm(p * .3)
        b = noise(np.stack([0 * n, p[:, 1] * .9 + 1.4 * noise(p * .12), 0 * n], -1).astype(F))
        crack = smoothstep(.06, 0, np.abs(noise(p * v(.5, .12, .5) + 3) - .5))
        c = mix(full((.62, .3, .18), p), full((.95, .62, .36), p), np.clip(b * .9 + .3 * (n - .4), 0, 1))
        return c * (1 - .4 * crack)[:, None], .92, 0.0, 0.0, .25 * b + .1 * n - .25 * crack
    from cages import sweep
    return bake("arche_gres", [lambda: made("roche", shape, sweep(line, radii, 14, start=False).on(shape), strata)], 1024)


def colonne():
    """Colonne à chapiteau de lotus, 11 m."""
    M.SCALE = 40.0
    def look(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        c, r, m, g, h = sand(1.6, 1.1)(np.stack([a * 1.1, p[:, 1], 0 * a], -1).astype(F))
        band = (np.abs(p[:, 1] - 7.6) < .3) | (np.abs(p[:, 1] - 2.0) < .25)
        petal = (p[:, 1] > 8.4) & (np.abs(np.mod(a * 8 / (2 * np.pi), 1) - .5) < .4 * np.clip((10.4 - p[:, 1]) / 2, 0, 1))
        c = np.where(band[:, None], v(*OR), np.where(petal[:, None], v(.08, .3, .5), c))
        return c.astype(F), .78, (.6 * band).astype(F), 0.0, h + .05 * petal
    return bake("colonne", [lambda: made("fut", *spin([(-2, 1.5), (.6, 1.5), (.6, 1.1), (8.0, .92), (8.6, 1.0), (10.3, 1.75), (10.5, 1.75)], 14), look), lambda: made("abaque", *boxes([((-1.5, 10.5, -1.5), (1.5, 11.4, 1.5), ("-y",))]), sand())], 512)


def colonne_brisee():
    """Fût rompu et tambour couché."""
    M.SCALE = 40.0
    cut = lambda p: p[:, 1] - 5.0 - .7 * p[:, 0] - .5 * (noise(p * 1.6) - .5)
    solid, cage = spin([(-2, 1.5), (.6, 1.5), (.6, 1.1), (3.2, 1.05), (5.9, 1.0), (5.9, .05)], 14)
    shape = lambda p: np.maximum(solid(p), cut(p) * .8)
    high = cage.points[:, 1] > 4
    cage.points[high, 1] = np.minimum(cage.points[high, 1], 5.0 + .7 * cage.points[high, 0])
    low = upright(spin([(-1.5, .05), (-1.5, 1.0), (1.4, 1.0), (1.4, .05)], 12))
    at = v(2.9, .85, -.8)
    return bake("colonne_brisee", [lambda: made("fut", shape, cage, sand(1.6, 1.1)), lambda: made("tambour", lambda p: low[0](p - at), moved(low[1], at), sand(1.1, 1.0))], 512)


# --- Végétation
def fronds(count, long, high, at, seed, droop=1.0):
    """Palmes : deux demi-lames pliées, bord en dents."""
    luck, grids = np.random.default_rng(seed), []
    for k in range(count):
        a, lift = k * 2.39996, (.95 - 1.25 * k / count)
        out, side = v(np.cos(a), 0, np.sin(a)), v(-np.sin(a), 0, np.cos(a))
        reach, spine = long * (.85 + .3 * luck.random()), []
        for t in np.linspace(0, 1, 9):
            spine.append(v(*at) + out * reach * t * (1 - .12 * t) + v(0, 1, 0) * (reach * (lift * t - (.75 + .35 * lift) * droop * t * t) * high))
        for s in (-1, 1):
            rows = []
            for i, q in enumerate(spine):
                t = i / 8
                wide = long * .21 * np.sin(np.pi * min(t * .93 + .1, 1)) ** .7 * (1.0 if i % 2 else .55)
                rows.append([q, q + side * s * wide - v(0, 1, 0) * wide * .5 + out * wide * .5])
            grids.append(rows)
    return grids


def palm_leaf(p):
    n, stripe = fbm(p * 1.4), np.abs(np.mod((p[:, 0] + p[:, 2]) * 3.2 + p[:, 1] * 1.6, 1) - .5)
    c = mix(full((.08, .2, .06), p), full((.44, .56, .16), p), np.clip(.2 + stripe * 1.1 + .5 * (n - .5), 0, 1))
    return mix(c, full((.72, .58, .26), p), smoothstep(.6, .8, n) * .5), .65, 0.0, 0.0, .03 * stripe


def palm_bark(p):
    k = np.mod(p[:, 1] / .34 + .3 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3), 1)
    return full((.46, .31, .19), p) * (.55 + .7 * k + .2 * noise(p * 5))[:, None], .92, 0.0, 0.0, .07 * k


def palm(name, line, radii, count, long, seed):
    top = line[-1]
    dates = [(top[0] + .55 * np.cos(k * 2.1), top[1] - .75, top[2] + .55 * np.sin(k * 2.1)) for k in range(3)]
    return bake(name, [
        lambda: limb("stipe", [(line, radii)], palm_bark, 8),
        lambda: made("palmes", *skin(fronds(count, long, 1.0, v(*top) + v(0, .1, 0), seed), .015, False), palm_leaf),
        lambda: made("dattes", *group(*[egg(at, (.26, .55, .26), 3) for at in dates]), lambda p: (full((.62, .25, .08), p) * (.7 + .5 * noise(p * 9))[:, None], .5, 0.0, 0.0, .05 * noise(p * 11)))], 512, (.7, .4))


def palmier():
    M.SCALE = 40.0
    return palm("palmier", [(0, -.6, 0), (.35, 2.6, .05), (.55, 5.4, .1), (.4, 8.3, 0)], [.42, .27, .24, .27], 13, 3.9, 3)


def palmier_courbe():
    M.SCALE = 40.0
    return palm("palmier_courbe", [(0, -.6, 0), (1.1, 2.0, .1), (2.5, 4.2, .1), (3.5, 6.6, 0)], [.45, .28, .25, .28], 12, 3.7, 8)


def palmier_nain():
    M.SCALE = 40.0
    return palm("palmier_nain", [(0, -.4, 0), (.05, .6, 0), (0, 1.3, 0)], [.5, .42, .36], 12, 2.5, 5)


def roseaux():
    """Papyrus : tiges et ombelles."""
    M.SCALE = 40.0
    luck, grids = np.random.default_rng(4), []
    for k in range(13):
        a, r, high = k * 2.4, .15 + .5 * luck.random(), 1.6 + 1.3 * luck.random()
        out, side = v(np.cos(a), 0, np.sin(a)), v(-np.sin(a), 0, np.cos(a)) * .05
        foot, tip = out * r - v(0, .5, 0), out * (r + .3) + v(0, high, 0)
        grids.append([[foot - side, foot + side], [tip - side * .7, tip + side * .7]])
        for j in range(4):
            b = j * 1.57 + k
            o, s = v(np.cos(b), 0, np.sin(b)), v(-np.sin(b), 0, np.cos(b))
            grids.append([[tip, tip + s * .03], [tip + o * .34 + v(0, .22, 0) - s * .13, tip + o * .34 + v(0, .22, 0) + s * .13]])
    tone = lambda p: (mix(full((.12, .27, .09), p), full((.62, .7, .28), p), np.clip(p[:, 1] / 2.6 + .3 * (noise(p * 5) - .5), 0, 1)), .7, 0.0, 0.0, .01 * noise(p * 20))
    return bake("roseaux", [lambda: made("tiges", *skin(grids, .02, False), tone)], 256, (.8, .6))


def lotus():
    """Trois feuilles rondes et une fleur rose. Origine au niveau de l'eau."""
    M.SCALE = 6.0
    pads = [((-.75, .3), .8), ((.85, .55), .62), ((.15, -.95), .7)]
    discs = [spin([(.0, r), (.05, r * 1.02), (.03, r * .55), (.02, .02)], 14, (x, 0, z)) for (x, z), r in pads]

    def pad(p):
        best = np.full(len(p), 9, F)
        angle = np.zeros(len(p), F)
        for (x, z), r in pads:
            d = np.hypot(p[:, 0] - x, p[:, 2] - z)
            angle = np.where(d < best, np.arctan2(p[:, 0] - x, p[:, 2] - z), angle)
            best = np.minimum(best, d)
        vein = smoothstep(.06, .0, np.abs(np.mod(angle * 9 / np.pi, 1) - .5))
        return mix(full((.1, .3, .12), p), full((.4, .6, .25), p), np.clip(best + .3 * noise(p * 6) - .1 + .5 * vein, 0, 1)), .4, 0.0, 0.0, .01 * vein
    grids = []
    for ring, (n, long, up) in enumerate(((8, .62, .35), (8, .55, .75), (5, .42, 1.25))):
        for k in range(n):
            a = 2 * np.pi * (k + .5 * ring) / n
            o, s = v(np.cos(a), 0, np.sin(a)), v(-np.sin(a), 0, np.cos(a))
            rise = v(0, 1, 0)
            rows = [[o * .06 - s * .05 + rise * .08, o * .06 + s * .05 + rise * .08], [o * long * .6 - s * .17 + rise * long * up * .5, o * long * .6 + s * .17 + rise * long * up * .5], [o * long - s * .02 + rise * long * up, o * long + s * .02 + rise * long * up]]
            grids.append(rows)
    petal = lambda p: (mix(full((1.0, .92, .95), p), full((.96, .42, .62), p), smoothstep(.12, .6, np.hypot(p[:, 0], p[:, 2]))), .5, 0.0, .1 * np.ones(len(p), F), 0 * p[:, 0])
    return bake("lotus", [lambda: made("feuilles", *group(*discs), pad), lambda: made("fleur", *skin(grids, .012), petal),
            lambda: made("coeur", *egg((0, .2, 0), (.12, .12, .12), 3), lambda p: (full((1.0, .8, .2), p), .5, 0.0, .25 * np.ones(len(p), F), .02 * noise(p * 30)))], 256)


# --- Vie du souk
def lanterne():
    """Mât à crosse, lanterne ajourée allumée. 4,8 m."""
    pole = [[(0, y, 0), (0, y + .75, 0), (0, y + 1.5, 0)] for y in (0, 1.5, 3.0)] + [[(0, 4.45, 0), (0, 4.78, -.3), (0, 4.7, -.8), (0, 4.45, -.95)]]  # En tronçons, pour remplir la texture.

    def glass(p):
        a = np.arctan2(p[:, 0], p[:, 2] + .95) * 6 / np.pi
        bars = (np.abs(np.mod(a, 1) - .5) > .42) | (np.abs(np.mod((p[:, 1] - 3.6) / .24, 1) - .5) > .43)
        k = np.mod(np.floor(a), 2)
        c = np.where((k == 0)[:, None], v(1.0, .7, .25), v(.2, .95, .85))
        return np.where(bars[:, None], v(.45, .28, .1), c).astype(F), .35, (.7 * bars).astype(F), (.95 * ~bars).astype(F), .01 * bars
    return bake("lanterne", [lambda: made("mat", *group(tubes(pole, .07, 6), spin([(-.8, .32), (.35, .28), (.5, .12)], 8)), iron((.4, .26, .12))),
            lambda: made("verre", *spin([(3.45, .14), (3.6, .3), (4.05, .33), (4.2, .24)], 8, (0, 0, -.95)), glass),
            lambda: made("coiffe", *group(spin([(4.2, .36), (4.3, .3), (4.5, .06)], 8, (0, 0, -.95)), spin([(3.25, .03), (3.45, .16)], 6, (0, 0, -.95))), gold)], 256)


def tente():
    """Échoppe : toile rayée tendue sur quatre mâts, tapis, coussins, épices en cônes. Toile teintée par le jeu."""
    M.SCALE = 6.0
    W, D = 2.7, 1.9
    rows = []
    for i, z in enumerate(np.linspace(-D - .5, D + .3, 6)):
        t = i / 5
        rows.append([(x, 2.65 + .95 * np.sin(np.pi * t) ** .8 - .12 * np.cos(x / W * np.pi * 1.5) + .1 * (abs(x) / W), z) for x in np.linspace(-W - .3, W + .3, 9)])
    fringe = [rows[0], [(x, y - .38, z - .02) for x, y, z in rows[0]]]
    weave = lambda p: cloth((1, 1, 1), (1.0, .93, .8), .55)(p)
    mask = lambda p: (np.mod(np.floor(p[:, 0] / .55), 2) == 0).astype(F)
    colours = [(.93, .55, .08), (.72, .13, .07), (.55, .6, .15), (.95, .78, .25)]
    bowls = [((-1.65 + k * 1.1), .72, -1.25) for k in range(4)]

    def spice(p):
        k = np.clip(np.floor((p[:, 0] + 2.2) / 1.1), 0, 3).astype(int)
        return np.array(colours, F)[k] * (.8 + .3 * noise(p * 20))[:, None], .95, 0.0, 0.0, .02 * noise(p * 25)

    def rug(p):
        x, z = np.abs(p[:, 0]) / 2.4, np.abs(p[:, 2] - .3) / 1.4
        e = np.maximum(x, z)
        d = np.mod((x + z) * 4, 1)
        c = np.where((e > .86)[:, None], v(.08, .16, .4), np.where((d < .5)[:, None], v(.62, .1, .1), v(.86, .56, .22)))
        return c * (.8 + .3 * noise(p * 30))[:, None], .95, 0.0, 0.0, .01 * noise(p * 40)
    return bake("tente", [
        lambda: made("toile", *skin([rows, fringe], .025), weave, mask),
        lambda: made("mats", *tubes([[(sx * W, 0, sz), (sx * W, 1.4, sz), (sx * W, 2.75, sz)] for sx in (-1, 1) for sz in (-D, D)], .07, 6), wood((.45, .29, .17), 1, .5, 0)),
        lambda: made("table", *boxes([((-2.3, .0, -1.75), (2.3, .72, -.75), ("-y",))]), wood((.5, .31, .18), 0, .18, 1)),
        lambda: made("epices", *group(*[spin([(0, .42), (.12, .4), (.5, .04)], 9, at) for at in bowls]), spice),
        lambda: made("tapis", *boxes([((-2.4, 0, -1.1), (2.4, .06, 1.7), ("-y",))]), rug),
        lambda: made("coussins", *group(*[egg((x, .32, z), (.48, .28, .42), 3) for x, z in ((-1.5, .8), (-.3, 1.1), (1.2, .7))]), lambda p: (np.where((p[:, 0] < -.9)[:, None], v(.08, .42, .45), np.where((p[:, 0] < .5)[:, None], v(.85, .35, .1), v(.45, .12, .35))), .9, 0.0, 0.0, .02 * noise(p * 12)))], 512)


def chameau():
    """Dromadaire bâté, 2,6 m au garrot, tête vers -Z."""
    M.SCALE = 6.0
    coat = (.8, .56, .33)

    def fur(p):
        n = fbm(p * 2.2)
        c = full(coat, p) * (.75 + .5 * n)[:, None]
        c = mix(c, full((.42, .26, .14), p), smoothstep(2.75, 3.1, p[:, 1]) * smoothstep(-.6, .2, p[:, 2]) * .6)
        eye = np.hypot(np.abs(p[:, 0]) - .17, np.hypot(p[:, 1] - 3.0, p[:, 2] + 2.02)) < .06
        nose = p[:, 2] < -2.5
        return np.where(eye[:, None], v(.05, .03, .03), np.where(nose[:, None], v(.5, .32, .22), c)).astype(F), .9, 0.0, 0.0, .02 * n
    legs = [[(s * .33, 0, z), (s * .34, .75, z + .06), (s * .3, 1.55, z)] for s in (-1, 1) for z in (-.85, .8)]
    neck = [(0, 1.85, -1.0), (0, 1.75, -1.55), (0, 2.25, -1.95), (0, 2.85, -2.0)]
    body = lambda: group(egg((0, 1.85, 0), (.62, .62, 1.3), 5), egg((0, 2.45, .1), (.36, .55, .52), 4), tubes(legs, .13, 6), tubes([neck], .23, 7), egg((0, 2.98, -2.2), (.2, .22, .46), 4), tubes([[(0, 2.0, 1.2), (0, 1.7, 1.42), (0, 1.2, 1.45)]], .05, 4))

    def cover(p):
        k = np.mod(np.floor(p[:, 2] / .16), 3)
        c = np.where((k == 0)[:, None], v(*OR), np.where((k == 1)[:, None], v(.7, .1, .12), v(.07, .2, .5)))
        return c * (.8 + .3 * noise(p * 25))[:, None], .92, 0.0, 0.0, .01 * noise(p * 30)
    saddle = [[(np.sin(a) * .72, 1.85 + np.cos(a) * 1.02 * (1 if abs(a) < 1.2 else .95), z) for a in np.linspace(-1.75, 1.75, 11)] for z in (-.55, -.2, .2, .7)]
    return bake("chameau", [lambda: made("corps", *body(), fur), lambda: made("tapis", *skin([saddle], .03), cover),
            lambda: made("pompons", *group(*[egg((s * .74, 1.55, z), (.08, .14, .08), 2) for s in (-1, 1) for z in (-.5, 0, .6)]), gold)], 512)


def ballon():
    """Montgolfière de lapis et d'or, 17 m. Origine sous la nacelle."""
    M.SCALE = 6.0
    line = [(4.2, .9), (5.6, 2.4), (8.2, 4.7), (11.2, 5.6), (14.2, 4.5), (16.2, 2.3), (17.0, .2)]

    def silk(p):
        a = np.arctan2(p[:, 0], p[:, 2]) * 8 / np.pi
        k = np.mod(np.floor(a), 2)
        band = np.abs(p[:, 1] - 11.0) < 1.1
        star = tiled(2.2)(np.stack([a * 1.1, p[:, 1] - 9.9, 0 * a], -1).astype(F))[0]
        c = np.where((k == 0)[:, None], v(*BLEU) * 1.5, v(.97, .8, .5))
        c = np.where(band[:, None], star, c)
        seam = smoothstep(.44, .49, np.abs(np.mod(a, 1) - .5))
        return c * (1 - .35 * seam)[:, None], .7, 0.0, (.16 * np.exp(-(p[:, 1] - 4.2) / 5)).astype(F), .05 * (1 - seam)
    return bake("ballon", [lambda: made("enveloppe", *spin(line, 20), silk), lambda: made("cordes", *tubes([[(x * .75, 1.2, z * .75), (x * .85, 2.8, z * .85), (x * .95, 4.4, z * .95)] for x in (-.7, .7) for z in (-.7, .7)], .04, 4), wood((.6, .45, .28), 1, .5, 0)),
            lambda: made("nacelle", *boxes([((-.8, 0, -.8), (.8, 1.25, .8), ())]), lambda p: (full((.6, .38, .18), p) * (.7 + .4 * (np.abs(np.mod((p[:, 0] + p[:, 2]) / .2, 1) - .5) + np.abs(np.mod(p[:, 1] / .14, 1) - .5)))[:, None], .9, 0.0, 0.0, .02 * np.sin(p[:, 1] * 45)))], 512)


MODELS = {f.__name__: f for f in (obelisque, cadran, fut_cadran, anneau, balance, balance_plateau, colosse, minaret, palais, rempart, porte, arche_gres, colonne, colonne_brisee,
        palmier, palmier_courbe, palmier_nain, roseaux, lotus, lanterne, tente, chameau, ballon)}
