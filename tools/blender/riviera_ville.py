"""Riviera, la ville haute : casino Belle Époque sur sa terrasse, immeuble en gradins de la montée.
Le casino a son origine au niveau de la place ; son rocher descend à 49 m plus bas. L'immeuble part du sol."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

COPPER, GOLD, IVORY = (.24, .62, .52), (.98, .74, .24), (.99, .93, .8)
PINK, RED = (.93, .1, .46), (.83, .14, .1)
SKY, DEEP = (.5, .72, .8), (.1, .2, .27)


def window(lx, ly, hw, hh, arch):
    """Distance signée à une baie, cintrée ou non ; négative dedans."""
    d = np.maximum(np.abs(lx) - hw, np.abs(ly) - hh)
    return np.where(ly > hh - hw, np.hypot(lx, ly - (hh - hw)) - hw, d) if arch else d


def glazing(p, lx, ly, lit, small):
    """Verre dessiné : reflet en biais, petits bois ; `lit` : fenêtre allumée."""
    sky = mix(full(DEEP, p), full(SKY, p), smoothstep(-.9, 1.2, ly + .6 * lx))
    streak = smoothstep(.12, .05, np.abs(np.mod(lx * .8 + ly * .5, 2.2) - .6))
    sky = mix(sky, full((.85, .95, .97), p), .45 * streak)
    warm = mix(full((.85, .45, .14), p), full((1, .84, .5), p), smoothstep(-1, 1.2, ly))
    bar = smoothstep(.07, .04, np.minimum(np.abs(np.mod(lx / small + .5, 1) - .5), np.abs(np.mod(ly / small, 1) - .5)) * small)
    return mix(np.where(lit[:, None], warm, sky), full((.97, .95, .88), p), bar), bar


# --- Casino
BAY = 3.4
WINGS = [((-17, -.3, -7), (17, 10, 9)), ((-7, -.3, -10), (7, 12.4, -6)), ((-7, 0, 8), (7, 12.4, 11))]
TOWERS = [(s * 9.6, -8.2) for s in (-1, 1)]
TOWER = 2.7
DROP = -49.0


def _front(p):
    """Façades du casino : abscisse le long du mur, baie la plus proche."""
    x, y, z = p.T
    body = np.where(np.abs(x) > 16.9, z - 1.0, x)
    u = np.where((np.abs(x) > 6.9) & (np.abs(x) < 7.1) & ((z < -7.05) | (z > 9.05)), z, body)
    lx = u - np.round(u / BAY) * BAY
    low, high = window(lx, y - 3.3, 1.02, 2.7, True), window(lx, y - 8.05, .8, .95, False)
    clock = np.hypot(x, y - 10.9) - 1.0
    main = (np.abs(x) < 5) & (np.abs(z) > 9.5)
    return u, lx, y, low, high, np.where(main, clock, 9.0)


def casino_wall(p):
    u, lx, y, low, high, clock = _front(p)
    pilaster = np.abs(np.abs(lx) - BAY / 2) < .3
    band = (np.abs(y - 6.6) < .28) | (np.abs(y - 9.6) < .25) | (y < .5) | (np.abs(y - 12.1) < .3)
    frame = ((low > 0) & (low < .24)) | ((high > 0) & (high < .2))
    g, t, b = courses(u, y, 1.5, .62, .035)
    base = full((.99, .84, .55), p) * (.9 + .12 * t)[:, None]
    c = np.where((pilaster | band | frame)[:, None], full(IVORY, p) * (.95 + .07 * noise(p * 2))[:, None], base * (1 - .16 * g)[:, None])
    swag = np.abs(y - 6.6 + .16 * np.cos(lx * 2 * np.pi / BAY)) < .07
    c = np.where(swag[:, None], full(GOLD, p), c)
    into = np.minimum(low, high) < 0
    ly = np.where(low < 0, y - 3.3, y - 8.05)
    lit = (low < 0) & (hash2(np.round(u / BAY), 3) > .3) | (hash2(np.round(u / BAY), 7) > .75)
    pane, bar = glazing(p, lx, ly, lit, .68)
    c = np.where(into[:, None], pane, c)
    # Horloge du fronton : cadran d'ivoire, cercle et aiguilles.
    x = p[:, 0]
    dial = clock < 0
    hand = np.minimum(np.abs(x) + 9 * ((y < 10.9) | (y > 11.65)), np.abs(y - 10.9 - .5 * x) + 9 * ((x < 0) | (x > .5)))
    tick = (np.hypot(x, y - 10.9) > .74) & (np.abs(np.mod(np.arctan2(x, y - 10.9) * 12 / (2 * np.pi) + .5, 1) - .5) < .12)
    face = np.where(((hand < .07) | tick)[:, None], full((.12, .13, .2), p), full((1, .98, .9), p))
    c = np.where(dial[:, None], face, np.where(((clock > 0) & (clock < .2))[:, None], full(GOLD, p), c))
    glow = np.where(into & lit, .3 * (1 - bar), np.where(dial, .15, 0))
    h = np.where(into, -.12 + .06 * bar, np.where(pilaster | band | frame, .09, -.03 * g + .012 * b))
    gold = (swag | ((clock > 0) & (clock < .2)))
    return c, np.where(into, .2, .7).astype(F), np.where(gold, .4, 0).astype(F), glow.astype(F), np.where(dial, .05, h).astype(F)


def tower_wall(p):
    x, y, z = p.T
    side = np.sign(x) * 9.6
    dx, dz = x - side, z + 8.2
    lx = np.where(np.abs(dx) > np.abs(dz), dz, dx)
    tall = window(lx, y - 15.6, .95, 2.1, True)
    slit = window(lx, y - 8.6, .42, 1.3, True)
    round_ = np.hypot(lx, y - 12.2) - .55
    edge = np.abs(lx) > TOWER - .45
    band = (np.abs(y - 11.2) < .2) | (np.abs(y - 13.1) < .18) | (y > 18.2)
    d = np.minimum(np.minimum(tall, slit), round_)
    frame = (d > 0) & (d < .2)
    g, t, b = courses(lx, y, 1.2, .62, .035)
    c = np.where((edge | band | frame)[:, None], full(IVORY, p), full((.99, .84, .55), p) * (.9 + .12 * t - .14 * g)[:, None])
    pane, bar = glazing(p, lx, y - 15.6, tall < 0, .6)
    c = np.where((d < 0)[:, None], pane, c)
    c = np.where((edge & (np.mod(y, 1.24) < .1))[:, None], c * .8, c)
    return c, np.where(d < 0, .25, .7).astype(F), 0.0, ((tall < 0) * .35 * (1 - bar)).astype(F), np.where(d < 0, -.12, np.where(edge | band | frame, .08, -.03 * g)).astype(F)


def copper(ribs, centre=None):
    """Cuivre vert à joints debout, coulures claires."""
    def f(p):
        if centre is None:
            across = np.abs(np.mod(np.where(np.abs(p[:, 0]) > 15.6, p[:, 2], p[:, 0]) / ribs + .5, 1) - .5) * ribs
        else:
            x = p[:, 0] - np.sign(p[:, 0]) * centre[0] if centre[0] else p[:, 0]
            a = np.arctan2(x, p[:, 2] - centre[1])
            across = np.abs(np.mod(a * ribs / (2 * np.pi) + .5, 1) - .5) * 2 * np.pi / ribs * 2.4
        seam = smoothstep(.13, .05, across)
        n = fbm(p * v(1.2, .25, 1.2))
        c = mix(full(COPPER, p) * .82, full((.55, .86, .72), p), np.clip(.25 + .9 * (n - .4) + .45 * seam, 0, 1))
        return c, .5, .15, 0.0, .07 * seam
    return f


def gilt(p):
    return full(GOLD, p) * (.92 + .16 * noise(p * 3))[:, None], .3, .6, 0.0, 0 * p[:, 0]


def mansard(low, high, tall, inset):
    """Toit à pans raides : tronc de pyramide sur un rectangle (x0, z0, x1, z1)."""
    (x0, z0), (x1, z1) = low, high
    a = [(x0, tall[0], z0), (x1, tall[0], z0), (x1, tall[0], z1), (x0, tall[0], z1)]
    b = [(x0 + inset, tall[1], z0 + inset), (x1 - inset, tall[1], z0 + inset), (x1 - inset, tall[1], z1 - inset), (x0 + inset, tall[1], z1 - inset)]
    lean = (tall[1] - tall[0]) / inset
    out = [(0, 1, -lean), (lean, 1, 0), (0, 1, lean), (-lean, 1, 0)]
    panes = [plate([[a[i], a[(i + 1) % 4]], [b[i], b[(i + 1) % 4]]], v(*out[i]) / np.linalg.norm(out[i])) for i in range(4)]
    panes.append(plate([[b[0], b[1]], [b[3], b[2]]], (0, 1, 0)))
    k = 1 / np.hypot(1, lean)

    def f(p):
        x, y, z = p.T
        slope = np.maximum(np.maximum(x0 - x, x - x1), np.maximum(z0 - z, z - z1)) + (y - tall[0]) / lean
        return np.maximum(slope * lean * k, np.maximum(tall[0] - y, y - tall[1]))
    return f, join(*panes)


def terrace_wall(p):
    """Soubassement : garde-corps, corniche, grandes arcades aveugles, puis le rocher."""
    r, a, y = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2]), p[:, 1]
    u = a * 27.5
    g, t, b = courses(u, y, 2.0, 1.0, .06)
    c = stone(p, .35 + .65 * t, g, damp=smoothstep(-40, -48, y))
    h = M.rough_stone(p, g, b)
    pitch = 2 * np.pi * 27.5 / 20
    lx = u - np.round(u / pitch) * pitch
    niche = window(lx, y + 14.0, 2.9, 8.5, True)
    c = np.where((niche < 0)[:, None], c * v(.6, .5, .48), np.where((niche < .6)[:, None], full((1, .9, .68), p) * (.88 + .12 * np.cos(np.arctan2(lx, y + 8.4) * 14))[:, None], c))
    h = np.where(niche < 0, -.35, np.where(niche < .6, .12, h))
    # Garde-corps ajouré.
    rail = y > -.02
    k = np.abs(np.mod(u / .9 + .5, 1) - .5) * .9
    stave = k < .17 + .1 * np.sin(np.clip(y, 0, 1) * np.pi)
    solid = stave | (y > .85) | (y < .14)
    c = np.where(rail[:, None], np.where(solid[:, None], full(IVORY, p), full((.45, .34, .3), p)), c)
    c = np.where((~rail & (y > -1.4))[:, None], full(IVORY, p) * (.95 - .1 * (np.abs(y + .7) < .08))[:, None], c)
    h = np.where(rail, np.where(solid, .05, -.1), np.where(y > -1.4, .05, h))
    # Lierre et bougainvilliers qui retombent.
    fall = y + 1.2 + 7.5 * noise(np.stack([u * .16, 0 * u, 0 * u], -1).astype(F)) ** 1.5 * 1.6
    leafy = (fall > 0) & (y < -.6) & (noise(np.stack([u * .16, 0 * u, 0 * u], -1).astype(F)) > .42)
    lc, lr, _, _, lh = leaves((.07, .24, .06), (.34, .56, .16), .5, PINK, .4)(p)
    return np.where(leafy[:, None], lc, c), np.where(leafy, lr, .8).astype(F), 0.0, 0.0, np.where(leafy, .2 + lh, h).astype(F)


def square(p):
    """Place : dallage en éventail, pelouses rondes et massifs."""
    x, y, z = p.T
    r = np.hypot(x, z)
    ring = np.mod(r / 1.1, 1)
    row = np.floor(r / 1.1)
    a = np.mod(np.arctan2(x, z) * np.maximum(row, 1) * .95 + .5 * np.mod(row, 2), 1)
    joint = np.maximum(smoothstep(.08, .02, np.minimum(ring, 1 - ring)), smoothstep(.1, .03, np.minimum(a, 1 - a)))
    c = mix(full((.99, .88, .7), p), full((.95, .62, .48), p), (np.mod(row, 3) == 0) * .8) * (1 - .25 * joint)[:, None]
    lawn = np.full(len(p), 9.0, F)
    for cx, cz in ((-13.5, -15.5), (13.5, -15.5), (0, 19.5), (-15, 15), (15, 15)):
        lawn = np.minimum(lawn, np.hypot(x - cx, z - cz) - 4.0)
    grass = full((.36, .62, .16), p) * (.85 + .3 * noise(p * 3))[:, None]
    c = np.where((lawn < 0)[:, None], np.where((np.abs(lawn + 1.3) < .4)[:, None], full((.95, .2, .42), p) * (.8 + .4 * noise(p * 5))[:, None], grass), np.where((lawn < .3)[:, None], full(IVORY, p), c))
    return c, .8, 0.0, 0.0, np.where(lawn < 0, .08 * noise(p * 4), -.03 * joint).astype(F)


def casino():
    walls = V.union(*[block(a, b) for a, b in WINGS])
    cages = [crate((-17, 0, -7), (17, 10, 9), ("-y",))]
    cages += [crate((-7, 0, -10), (7, 12.4, -6), ("-y",)), crate((-7, 0, 8), (7, 12.4, 11), ("-y",))]
    slabs = [((-17.5, 9.8, -7.5), (17.5, 10.3, 9.5)), ((-7.5, 12.2, -10.5), (7.5, 12.7, -5.6)), ((-7.5, 12.2, 7.6), (7.5, 12.7, 11.5)), ((-7.8, 0, -11.6), (7.8, .3, -9.9), ("-y", "+z"))]
    slabs += [((x - TOWER - .35, 18.6, z - TOWER - .35), (x + TOWER + .35, 19.15, z + TOWER + .35)) for x, z in TOWERS]
    # Fronton courbe entre les tours.
    slabs += [((-3.2, 12.7, -10.4), (3.2, 13.5, -9.6), ("-y",)), ((-1.8, 13.5, -10.4), (1.8, 14.2, -9.6), ("-y",))]
    roofs = group(mansard((-17, -7), (17, 9), (10.3, 14.2), 2.6), mansard((-7, -10), (7, -5.6), (12.7, 14.4), 1.4), mansard((-7, 7.6), (7, 11), (12.7, 14.4), 1.4))
    DOME = [(19.1, 2.9), (19.5, 3.0), (20.6, 2.95), (21.8, 2.5), (22.8, 1.75), (23.5, .95), (23.7, .8), (24.9, .8), (25.1, 1.0), (25.6, .7), (26.0, .16)]
    big = [(14.1, 4.6), (15.2, 4.6), (15.4, 5.0), (15.8, 5.0), (17.2, 4.7), (18.8, 3.7), (20.0, 2.2), (20.6, 1.0), (20.8, .9), (22.0, .9), (22.2, 1.1), (22.8, .75), (23.2, .16)]
    finials = [spin([(25.9, .2), (26.3, .42), (26.8, .2), (28.2, .05)], 6, (x, 0, z)) for x, z in TOWERS] + [spin([(23.1, .2), (23.7, .55), (24.3, .22), (26.2, .05)], 8, (0, 0, 1))]
    glass = [[[(-5.6, 4.9, -10), (-2, 5.3, -10), (2, 5.3, -10), (5.6, 4.9, -10)], [(-5.8, 4.3, -13.6), (-2, 4.9, -13.9), (2, 4.9, -13.9), (5.8, 4.3, -13.6)]]]
    posts = [[(x, .1, z), (x, 4.6, z)] for x, z in ((-5.4, -13.3), (5.4, -13.3), (-2, -13.6), (2, -13.6))]
    base = [(DROP, 31.0), (-40, 28.6), (-22, 27.6), (-2.0, 27.3), (-1.4, 28.2), (-.4, 28.3), (0, 27.9), (1.05, 27.9), (1.05, 27.5), (-.05, 27.5)]
    disc = spin([(-.05, 27.5), (-.03, 14.0), (0, 2.0)], 32, end=True)
    hedge = [((sx * 13.5 + 1.5 * np.sin(k * 2.1), .55, -15.5 + 1.5 * np.cos(k * 2.1)), (.95, .75, .95)) for sx in (-1, 1) for k in range(3)] + [((k * 1.6, .55, 19.5), (1.0, .8, 1.0)) for k in (-1, 0, 1)]
    return bake("casino", [
        lambda: made("murs", walls, join(*cages), casino_wall, density=1.4),
        lambda: made("tours", V.union(*[block((x - TOWER, 0, z - TOWER), (x + TOWER, 18.7, z + TOWER)) for x, z in TOWERS]),
                     join(*[crate((x - TOWER, 0, z - TOWER), (x + TOWER, 18.7, z + TOWER), ("-y", "+y")) for x, z in TOWERS]), tower_wall, density=1.4),
        lambda: made("toits", *roofs, copper(1.3)),
        lambda: made("coupoles", *group(*[spin(DOME, 16, (x, 0, z)) for x, z in TOWERS]), copper(12, TOWERS[1])),
        lambda: made("dome", *spin(big, 20, (0, 0, 1)), copper(16, (0, 1))),
        lambda: made("ors", *group(*finials), gilt),
        lambda: made("corniches", *boxes(slabs), lambda p: (full(IVORY, p) * (.95 + .08 * noise(p * 2))[:, None], .7, 0.0, 0.0, 0 * p[:, 0])),
        lambda: made("marquise", *skin(glass, .07), lambda p: (np.where((np.abs(np.mod(p[:, 0] / 1.3, 1) - .5) > .44)[:, None] | (p[:, 2] < -13.4)[:, None], full(GOLD, p), full((.62, .87, .9), p)), .2, .1, .1 + 0 * p[:, 0], 0 * p[:, 0])),
        lambda: made("poteaux", *tubes(posts, .13, 6), gilt),
        lambda: made("terrasse", *spin(base, 40), terrace_wall),
        lambda: made("place", *disc, square, density=.8),
        lambda: crown("massifs", hedge, leaves((.07, .24, .06), (.36, .6, .16), .3, PINK, .5), 40, .4, 2, .12, 11, density=.7, puffs=10)], 2048)


# --- Immeuble : trois gradins, balcons filants, stores, jardin sur le toit.
FLOOR = 3.3
STEPS = [((-7, 0, -6), (7, FLOOR * 8 + 1, 6)), ((-7, FLOOR * 8, -2.5), (7, FLOOR * 10 + 1, 6)), ((-3.5, FLOOR * 10, 0), (4.5, FLOOR * 11 + 1.2, 6))]


def _flat(p):
    x, y, z = p.T
    side = (np.abs(x) > 6.94) | ((y > FLOOR * 10 + 1.02) & ((x < -3.45) | (x > 4.45)))
    u = np.where(side, z + 1.4, x)
    level = np.floor((y - 1.0) / FLOOR)
    ly = y - 1.0 - (level + .5) * FLOOR
    pitch = 2.8
    lx = u - np.round(u / pitch) * pitch
    d = np.where(level == 0, window(lx, y - 2.1, .98, 1.75, True), window(lx, ly - .02, .66, 1.08, False))
    return u, y, level, lx, np.where(level == 0, y - 2.1, ly), d, side


def flat_wall(p):
    u, y, level, lx, ly, d, side = _flat(p)
    c, rough, _, _, h = plaster()(p)
    base = y < 4.35
    g, t, b = courses(u, y, 1.1, .6, .04)
    c = np.where(base[:, None], stone(p, t, g), c)
    white = (np.abs(ly - FLOOR / 2) < .17) & (level >= 0) | ((d > 0) & (d < .17))
    c = np.where(white[:, None], full(IVORY, p), c)
    shut = (level > 0) & (np.abs(np.abs(lx) - .98) < .3) & (np.abs(ly) < 1.1)  # Volets.
    tone = hash2(np.round(u / 2.8) + level * 7.0, 5)
    c = np.where(shut[:, None], full((.16, .5, .46), p) * (.7 + .4 * np.mod(p[:, 1] / .16, 1))[:, None], c)
    into = d < 0
    lit = tone > .8
    pane, bar = glazing(p, lx, ly, lit, .62)
    blind = (level > 0) & (tone < .3) & (ly > .1)  # Stores à demi baissés.
    pane = np.where(blind[:, None], np.where((np.mod(lx / .3, 1) < .5)[:, None], full((.96, .5, .2), p), full(IVORY, p)), pane)
    c = np.where(into[:, None], pane, c)
    h = np.where(into, -.1, np.where(white, .06, np.where(shut, .05, h)))
    return c, np.where(into, .25, rough).astype(F), 0.0, (into & lit & ~blind).astype(F) * .25 * (1 - bar), h.astype(F)


def flat_mask(p):
    u, y, level, lx, ly, d, side = _flat(p)
    shut = (level > 0) & (np.abs(np.abs(lx) - .98) < .3) & (np.abs(ly) < 1.1)
    white = (np.abs(ly - FLOOR / 2) < .17) & (level >= 0) | (d < .17)
    return (~shut & ~white & (y > 4.35)) * (1 - chips(p))


def immeuble():
    balconies = []
    for k in range(1, 8):
        y = 1 + FLOOR * k
        half = 6.3 if k % 2 else 3.4
        shift = 0 if k % 2 else (2.2 if k % 4 else -2.2)
        for face in (-1, 1):
            z = sorted((face * 6.0, face * 7.25))
            balconies.append(((shift - half, y - .22, z[0]), (shift + half, y + .95, z[1]), ("+z" if face < 0 else "-z",)))

    def balcony(p):
        y = np.mod(p[:, 1] - 1 + .22, FLOOR) - .22
        slab_ = (y < .06) | (y > .84)
        edge = np.where(np.abs(np.abs(p[:, 2]) - 7.25) < .03, p[:, 0], p[:, 2])
        stave = np.abs(np.mod(edge / .34, 1) - .5) < .27
        k = np.floor((p[:, 1] - .7) / FLOOR)
        flowers = (y > .62) & (noise(p * v(.9, 0, .9) + k[:, None] * 3.7) > .5)
        lc = np.where((noise(p * 6) > .52)[:, None], full(PINK, p), full((.24, .5, .14), p))
        c = np.where((slab_ | stave)[:, None], full(IVORY, p), full((.32, .42, .46), p))
        return np.where(flowers[:, None], lc, c), .7, 0.0, 0.0, np.where(flowers, .12 * noise(p * 6), np.where(slab_ | stave, .04, -.05)).astype(F)
    slabs = [((-7.35, FLOOR * 8 + .9, -6.35), (7.35, FLOOR * 8 + 1.5, 6.35)), ((-7.35, FLOOR * 10 + .9, -2.85), (7.35, FLOOR * 10 + 1.5, 6.35)), ((-3.9, FLOOR * 11 + 1.1, -.4), (4.9, FLOOR * 11 + 1.6, 6.35)), ((-7.2, 4.15, -6.25), (7.2, 4.5, 6.25))]
    awnings = [[[(x - 2.4, 3.9, -6.0), (x + 2.4, 3.9, -6.0)], [(x - 2.4, 3.15, -8.0), (x + 2.4, 3.15, -8.0)], [(x - 2.4, 2.8, -8.02), (x + 2.4, 2.8, -8.02)]] for x in (-3.6, 3.6)]
    top = FLOOR * 10 + 1.5
    deck = FLOOR * 8 + 1.5
    shade = [[[(-6.4, deck + 2.9, -2.6), (6.4, deck + 2.9, -2.6)], [(-6.4, deck + 2.3, -5.4), (6.4, deck + 2.3, -5.4)]]]
    poles = [[(x, deck, -5.3), (x, deck + 2.35, -5.3)] for x in (-6.2, 0, 6.2)]
    green = [((-5.6, top + .5, -1.6), (1.1, .9, .8)), ((5.8, top + .5, -1.5), (1.0, .8, .8)), ((-5.6, top + .9, 4.2), (1.2, 1.5, 1.2)), ((6.2, deck + .35, -5.9), (1.0, .6, .5)), ((-6.2, deck + .35, -5.9), (1.0, .6, .5)), ((.4, FLOOR * 11 + 1.9, 1.0), (2.6, .7, .7))]
    return bake("immeuble", [
        lambda: made("murs", V.union(*[block(a, b) for a, b in STEPS]), join(crate(*STEPS[0], ("-y", "+y")), crate(*STEPS[1], ("-y", "+y")), crate(*STEPS[2], ("-y", "+y"))), flat_wall, flat_mask, 1.3),
        lambda: made("balcons", *boxes(balconies, False), balcony, density=.9),
        lambda: made("dalles", *boxes(slabs), lambda p: (np.where((np.abs(p[:, 1] - np.round(p[:, 1] * 10) / 10) < 9)[:, None], full((.98, .84, .66), p) * (.92 + .1 * noise(p))[:, None], 0), .75, 0.0, 0.0, 0 * p[:, 0]), density=.6),
        lambda: made("stores", *skin(awnings, .05), cloth(RED, IVORY, .6), density=.7),
        lambda: made("voile", *skin(shade, .05), cloth((.98, .7, .16), IVORY, .8), density=.6),
        lambda: made("montants", *tubes(poles, .09, 4), iron((.9, .88, .8)), density=.5),
        lambda: crown("jardin", green, leaves((.07, .24, .06), (.36, .6, .16), .35, PINK, .35), 40, .4, 2, .12, 17, density=.6, puffs=9)], 2048)


MODELS = {f.__name__: f for f in (casino, immeuble)}
