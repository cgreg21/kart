"""Riviera, intérieurs : halle du marché (demi-largeur de route 9,75 m, murs à 15,25 m, faîte à 12,4 m) et galerie du palais (5,75, 7,95, 9,2 m)."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

PALE, OAK, DARK = v(.98, .9, .75), (.56, .37, .22), (.42, .27, .16)
BLOOM, SUN = (.93, .1, .46), ((.07, .2, .05), (.3, .5, .14))
CREAM = (.97, .94, .87)
none = lambda p: 0 * p[:, 0]


def timber(a, b, size):
    """Poutre carrée dans le plan XY, de a à b."""
    a, b = v(*a, 0), v(*b, 0)
    long = np.linalg.norm(b - a)
    r = V.rot(z=np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0])))
    low, high = (0, -size / 2, -size / 2), (long, size / 2, size / 2)
    shape, cage = block(low, high), crate(low, high, ("-x", "+x"))
    cage.points, cage.normals = cage.points @ r.T + a, cage.normals @ r.T
    return (lambda p: shape((p - a) @ r)), cage


def slanted(angle, colour):
    """Fibres le long d'une pente symétrique."""
    grain = wood(colour, 0, .9, 1)

    def f(p):
        s = np.sign(p[:, 0])
        q = np.stack([np.abs(p[:, 0]) * np.cos(angle) - p[:, 1] * np.sin(angle), np.abs(p[:, 0]) * np.sin(angle) + p[:, 1] * np.cos(angle), p[:, 2] + 7 * s], -1)
        return grain(q)
    return f


def charpente():
    X, HIGH, TOP, HALF = 10.1, 7.5, 12.4, 15.25
    # Longues pièces en tronçons : d'un seul tenant, elles imposeraient leur échelle à toute la texture.
    ends = [(HALF * .97 * (1 - t), 7.79 + (TOP - .25 - 7.79) * t) for t in (0, .35, .68, 1)]
    rafters = [timber((s * a[0], a[1]), (s * b[0], b[1]), .44) for s in (-1, 1) for a, b in zip(ends[:-1], ends[1:])]
    struts = [timber((s * X, HIGH - 2.0), (s * X - e * 1.9, HIGH), .33) for s in (-1, 1) for e in (-1, 1)] + [timber((0, HIGH + .4), (s * HALF * .5, 9.8), .3) for s in (-1, 1)]
    return bake("charpente", [
        lambda: made("entrait", *boxes([((HALF * a, HIGH - .28, -.28), (HALF * b, HIGH + .28, .28), ("-x", "+x")) for a, b in ((-1, -.6), (-.6, -.2), (-.2, .2), (.2, .6), (.6, 1))]), wood(OAK, 0, .56, 1)),
        lambda: made("arbaletriers", *group(*rafters), slanted(-.286, OAK)),
        lambda: made("liens", *group(*struts), slanted(-.8, DARK), density=.9),
        lambda: made("poteaux", *boxes([((s * X - .28, 1.3, -.28), (s * X + .28, HIGH - .28, .28), ("-y", "+y")) for s in (-1, 1)] + [((-.2, HIGH + .28, -.2), (.2, TOP - .3, .2), ("-y", "+y"))]
            + [((s * HALF * .5 - .15, HIGH + .28, -.15), (s * HALF * .5 + .15, 9.9, .15), ("-y", "+y")) for s in (-1, 1)]), wood(OAK, 1, .6, 0)),
        lambda: made("sommiers", *boxes([((s * X - .48, HIGH - .6, -.48), (s * X + .48, HIGH - .28, .48)) for s in (-1, 1)]), wood(DARK, 0, .4, 1)),
        lambda: made("socles", *boxes([((s * X - .5, -.35, -.5), (s * X + .5, 1.12, .5), ("-y", "+y")) for s in (-1, 1)] + [((s * X - .58, 1.1, -.58), (s * X + .58, 1.32, .58)) for s in (-1, 1)]), rock(1.0, .5, .03, light=PALE)),
        lambda: made("ferrures", *boxes([((s * X - .3, HIGH - 1.0, -.31), (s * X + .3, HIGH - .85, .31), ("-y", "+y")) for s in (-1, 1)] + [((-.24, HIGH - .34, -.32), (.24, HIGH + .8, .32), ("+y",))]), iron(), density=.6)], 512)


# --- Étals. Le store prend la couleur du jeu.
def _awning(width, depth, at, drop=.9):
    x0, x1, (y, z) = -width / 2, width / 2, at
    n = int(round(width / .8)) + 1
    xs = np.linspace(x0, x1, 5)
    sag = lambda t: -.12 * np.sin(np.pi * t)
    rows = [[(x, y - drop * t + sag(t), z - depth * t) for x in xs] for t in (0, .5, 1)]
    lip = [[(x, y - drop - d, z - depth - .02) for x in xs] for d in (0, .42)]
    wide = width / (n - 1)
    stripe = lambda p: (np.mod(np.floor((p[:, 0] - x0) / wide), 2) == 0).astype(F)

    def toile(p):
        weave = noise(p * 60)
        c = full((.95, .94, .9), p) * (.86 + .1 * weave + .16 * (fbm(p * 1.7) - .5))[:, None]
        hem = smoothstep(.05, .02, np.abs(p[:, 1] - (y - drop - .36))) * (p[:, 2] < z - depth + .05)
        return c * (1 - .3 * hem)[:, None], .92, 0.0, 0.0, .003 * weave + .03 * (noise(p * 2) - .5)
    return lambda: made("store", *skin([rows, lip], .04), toile, stripe, .9)


def _posts(half, back, front, high, low):
    return [((s * half - .08, 0, back - .08), (s * half + .08, high, back + .08), ("-y",)) for s in (-1, 1)] + [((s * half - .08, 0, front - .08), (s * half + .08, low, front + .08), ("-y",)) for s in (-1, 1)] \
        + [((-half, high - .22, back - .06), (half, high - .08, back + .06), ("-x", "+x"))]


def _fruits(name, colours):
    W, luck = 6.4, np.random.default_rng(len(name))
    wide = W / len(colours)
    slope = .22
    crates, tops, seats = [], [], []
    lift = lambda z: 1.36 + (z + .65) * np.tan(slope)
    for i in range(len(colours)):
        x = ((i + .5) / len(colours) - .5) * W
        a, b = x - wide / 2 + .07, x + wide / 2 - .07
        tops.append([[(a + .05, lift(z) + .02, z) for a in np.linspace(a, b, 3)] for z in (.82, .1, -.6)])
        crates += [((a, 1.0, -.68), (b, 1.47, -.6), ("-y",)), ((a, 1.0, .82), (b, 1.86, .9), ("-y",)), ((a - .04, 1.0, -.68), (a + .04, 1.55, .9), ("-y",)), ((b - .04, 1.0, -.68), (b + .04, 1.55, .9), ("-y",))]
        for k in range(6):
            z = -.4 + (k // 3) * .6 + .1 * luck.random()
            seats.append((x + ((k % 3) - 1) * wide * .28 + .12 * (luck.random() - .5), lift(z) + .13, z))

    def fruit(p):
        k = np.clip(np.floor((p[:, 0] / W + .5) * len(colours)), 0, len(colours) - 1).astype(int)
        d, edge, tone = cells(p * v(1, .3, 1), .3)
        c = np.array(colours, F)[k] * (.72 + .4 * tone)[:, None] * (.35 + .65 * smoothstep(0, .28, edge))[:, None]
        return c, .4, 0.0, 0.0, .16 * np.sqrt(np.clip(1 - d * d * 2, 0, 1))

    def skin_(p):
        k = np.clip(np.floor((p[:, 0] / W + .5) * len(colours)), 0, len(colours) - 1).astype(int)
        return np.array(colours, F)[k] * (.85 + .25 * noise(p * 9))[:, None], .35, 0.0, 0.0, .003 * noise(p * 50)
    hanging = [((i - 1) * 2.0, 2.7, .4) for i in range(3)]
    return bake(name, [
        lambda: made("comptoir", *boxes([((-W / 2, 0, -.7), (W / 2, 1.05, 1.05), ("-y",))]), wood((.6, .41, .25), 1, .34, 0)),
        lambda: made("montants", *boxes(_posts(W / 2, 1.2, -.8, 4.05, 3.35)), wood(DARK, 1, .3, 0), density=.6),
        lambda: made("cagettes", *boxes(crates), wood((.75, .56, .35), 0, .16, 1), density=.8),
        lambda: made("fruits", *skin(tops, .02, False), fruit, density=1.2),
        lambda: fruits("dessus", seats, .17, skin_),
        lambda: crown("tresses", [(c, (.2, .52, .2)) for c in hanging], leaves((.55, .34, .12), (.95, .78, .42), .16), 18, .2, 2, .06, 3, density=.7),
        lambda: made("ficelles", *tubes([[(x, 3.1, z), (x, 3.25, z), (x, 3.42, z)] for x, _, z in hanging], .03, 3), wood(DARK, 1), density=.4),
        _awning(W + .5, 2.6, (4.0, 1.2))], 512)


def etal_agrumes():
    return _fruits("etal_agrumes", [(1, .8, .12), (.98, .5, .1), (.82, .13, .1), (.5, .68, .2)])


def etal_primeurs():
    return _fruits("etal_primeurs", [(.4, .12, .36), (1, .8, .12), (.86, .3, .12)])


def etal_fleurs():
    W = 6.0
    seats = [((i - 2.5) * .95, .4 + s * .4, -.6 + s * .7) for s in range(3) for i in range(6)]
    petals = [(.93, .1, .46), (1, .8, .12), (.99, .97, .93), (.95, .35, .2), (.58, .38, .84)]

    def bunch(p):
        i, s = np.clip(np.round(p[:, 0] / .95 + 2.5), 0, 5), np.clip(np.round((p[:, 2] + .6) / .7), 0, 2)
        c = np.array(petals, F)[np.mod(i + s * 2, 5).astype(int)]
        d, edge, tone = cells(p, .14)
        base = p[:, 1] - (.4 + s * .4)
        bloom = smoothstep(.62, .72, base + .2 * (tone - .5))
        g = mix(full((.08, .22, .06), p), full((.32, .52, .18), p), tone)
        c = mix(g, c * (.75 + .4 * tone)[:, None], bloom) * (.45 + .55 * smoothstep(0, .3, edge))[:, None]
        return c, .7, 0.0, 0.0, .05 * (1 - d)

    def zinc(p):
        ring = smoothstep(.012, .0, np.abs(np.mod(p[:, 1] - .02, .2) - .1))
        return full((.66, .7, .72), p) * (.75 + .3 * noise(p * 5))[:, None], .38, .7, 0.0, .012 * ring
    return bake("etal_fleurs", [
        lambda: made("gradins", *boxes([((-W / 2, 0, -.95 + s * .7), (W / 2, .4 + s * .4, -.25 + s * .7), ("-y", "+z") if s < 2 else ("-y",)) for s in range(3)]), wood((.66, .47, .29), 0, .2, 1)),
        lambda: made("montants", *boxes(_posts(W / 2, 1.25, -.9, 4.05, 3.35)), wood(DARK, 1, .3, 0), density=.6),
        lambda: made("seaux", *group(*[spin([(0, .19), (.5, .27), (.5, .2)], 7, s) for s in seats]), zinc, density=.7),
        lambda: crown("bouquets", [((x, y + .68, z), (.36, .3, .34)) for x, y, z in seats], bunch, 108, .26, 2, .07, 5, density=.9, droop=-.3),
        _awning(W + .5, 2.7, (4.0, 1.25))], 512)


def _lying(profile, sides, at):
    """Révolution couchée le long de Z."""
    shape, cage = spin(profile, sides)
    r, c = V.rot(x=90), v(*at)
    cage.points, cage.normals = cage.points @ r.T + c, cage.normals @ r.T
    return (lambda p: shape((p - c) @ r)), cage


def etal_vin():
    spots = [(-1.6 + i * 1.7 + row * .85, .8 + row * 1.32, .9) for i in range(3) for row in range(2 if i < 2 else 1)]

    def cask(p):
        c = v(*OAK)
        near = np.stack([np.hypot(p[:, 0] - x, p[:, 1] - y) for x, y, _ in spots], -1).argmin(-1)
        s = np.array(spots, F)[near]
        a, r = np.arctan2(p[:, 1] - s[:, 1], p[:, 0] - s[:, 0]), np.hypot(p[:, 0] - s[:, 0], p[:, 1] - s[:, 1])
        z = p[:, 2] - s[:, 2]
        end = np.abs(z) > .86
        k = np.where(end, p[:, 0] / .22, a * 18 / np.pi)
        gap = smoothstep(.12, 0, .5 - np.abs(np.mod(k, 1) - .5))
        g = fbm(np.stack([k * 3, r * 4, z * .8], -1).astype(F))
        hoop = (np.abs(np.abs(z) - .46) < .06) | (np.abs(np.abs(z) - .82) < .05)
        bung = end & (np.hypot(p[:, 0] - s[:, 0], p[:, 1] - s[:, 1] + .35) < .07)
        c = c * (.7 + .6 * g + .2 * hash2(np.floor(k), near))[:, None] * (1 - .5 * gap)[:, None]
        hoop = hoop & ~end
        c = np.where(hoop[:, None], v(.17, .17, .18), np.where(bung[:, None], v(.2, .1, .06), c))
        return c, np.where(hoop, .45, .75).astype(F), np.where(hoop, .6, 0).astype(F), 0.0, .025 * hoop - .012 * gap * ~hoop
    bottles = [spin([(1.22, .1), (1.52, .1), (1.62, .045), (1.86, .042), (1.88, .01)], 6, (-1.9 + i * .7, 0, -.9)) for i in range(6)]

    def glass(p):
        i = np.round((p[:, 0] + 1.9) / .7)
        c = np.where((np.mod(i, 2) == 0)[:, None], v(.09, .26, .12), v(.38, .05, .09))
        label = (p[:, 1] > 1.3) & (p[:, 1] < 1.44)
        cork = p[:, 1] > 1.76
        return np.where(label[:, None], v(.95, .91, .8), np.where(cork[:, None], v(.75, .15, .12), c)), np.where(label, .8, .12).astype(F), 0.0, 0.0, none(p)

    def slate(p):
        x, y = p[:, 0] - 2.9, p[:, 1]
        frame = (np.abs(x) > .47) | (y < .2) | (y > 1.5)
        chalk = (np.abs(np.mod(y / .2, 1) - .5) < .14) & (np.abs(x) < .3 + .1 * np.sin(np.floor(y / .2) * 3)) & (noise(p * v(26, 3, 26)) > .47) & (y < 1.3)
        c = np.where(chalk[:, None], v(.9, .9, .86), v(.11, .14, .13) * (.8 + .4 * fbm(p * 3))[:, None])
        return np.where(frame[:, None], v(*OAK), c), .85, 0.0, 0.0, .02 * frame
    return bake("etal_vin", [
        lambda: made("tonneaux", *group(*[_lying([(-.9, .04), (-.89, .6), (-.4, .76), (0, .8), (.4, .76), (.89, .6), (.9, .04)], 12, s) for s in spots]), cask),
        lambda: made("comptoir", *boxes([((-2.15, 0, -1.2), (2.15, 1.1, -.6), ("-y", "+y")), ((-2.3, 1.08, -1.35), (2.3, 1.22, -.45))]), lambda p: (np.where((p[:, 1] < 1.07)[:, None], v(.5, .14, .12) * (.8 + .35 * fbm(p * v(2, 8, 2)))[:, None], wood(OAK, 0, .3, 2)(p)[0]), .7, 0.0, 0.0, -.015 * smoothstep(.03, .0, np.abs(np.mod(p[:, 0] / .54, 1) - .5) * .54))),
        lambda: made("bouteilles", *group(*bottles), glass),
        lambda: made("ardoise", *boxes([((2.35, .1, -.76), (3.45, 1.6, -.66))]), slate)], 512)


# --- Suspensions, façade
def _lantern(at):
    x, y, z = at
    return spin([(-.36, .05), (-.3, .2), (.12, .26), (.2, .1)], 8, at)


def _shine(p):
    rib = smoothstep(.06, .0, np.abs(np.mod(np.arctan2(p[:, 2], p[:, 0]) * 4 / np.pi, 1) - .5))
    return full((1, .84, .5), p), .35, 0.0, .85 * np.ones(len(p), F), .02 * rib


def guirlande_halle():
    half, top = 9.75, 7.8
    t = np.linspace(-1, 1, 25)
    drape = lambda s: top - 1.3 * (1 - np.abs(np.sin(s * np.pi * 1.5 + np.pi / 2)) ** .9)
    line = [(s * half, drape(s), 0) for s in t]
    lobes = [((s * half, drape(s) - .02, 0), (.86, .36, .45)) for s in np.linspace(-.97, .97, 17)]
    seats = [(s * half, drape(s) - .4, .3 * (-1) ** i) for i, s in enumerate(np.linspace(-.93, .93, 12))]
    lamps = [(x * half, top - 1.66, 0) for x in (-.5, 0, .5)]
    return bake("guirlande_halle", [
        lambda: crown("feuilles", lobes, leaves((.05, .16, .04), (.3, .52, .13), .2, (1, .98, .92), .12), 70, .42, 2, .09, 61),
        lambda: fruits("citrons", seats, .17, lemon),
        lambda: made("fils", *tubes([[(x, top - .1, z), (x, top - .8, z), (x, top - 1.45, z)] for x, _, z in lamps], .035, 3), iron(), density=.4),
        lambda: made("chapeaux", *group(*[spin([(.12, .33), (.18, .32), (.36, .1), (.4, .02)], 8, at) for at in lamps]), iron((.2, .36, .33)), density=.7),
        lambda: made("globes", *group(*[_lantern(at) for at in lamps]), _shine, density=.8)], 512)


def horloge():
    half, door, y = 9.75, 8.4, 11.1
    lobes = []
    for s in (-1, 1):
        for i in range(6):
            a = .3 + i * .26
            lobes.append(((s * np.cos(a) * (half + 1.2), 2.6 + np.sin(a) * (door - 1.2), -.7), (1.35, .75, .5)))
        lobes += [((s * (half + 1.6 + .4 * (k % 2)), .7 + k * 1.0, -.7), (.85, .85, .45)) for k in range(3)]

    def dial(p):
        x, h = p[:, 0], p[:, 1] - y
        r, a = np.hypot(x, h), np.arctan2(x, h)
        c = full((.97, .95, .88), p) * (.86 + .16 * fbm(p * 2))[:, None]
        hour = np.abs(np.mod(a * 6 / np.pi + .5, 1) - .5) * np.pi / 6 * r
        mark = (r > .84) & (r < 1.1) & (hour < .045)
        def hand(ang, long, wide):
            along_, off = x * np.sin(ang) + h * np.cos(ang), np.abs(x * np.cos(ang) - h * np.sin(ang))
            return (along_ > -.18) & (along_ < long) & (off < wide * (1.1 - along_ / long * .7))
        ink = mark | hand(-.92, .62, .075) | hand(.17, .86, .055) | (r < .1) | (np.abs(r - 1.16) < .02)
        c = np.where(ink[:, None], v(.1, .12, .15), c)
        rim = r > 1.22
        g = smoothstep(.04, .0, np.abs(np.mod(a * 6 / np.pi, 1) - .5) * .7)
        return np.where(rim[:, None], stone(p, hash2(np.floor(a * 6 / np.pi)), g * rim, light=PALE), c), .7, 0.0, 0.0, np.where(rim, .02 - .04 * g, .012 * ink)
    seats = [(s * (half + 5.2), door + 1.8, -.25) for s in (-1, 1)]
    return bake("horloge", [
        lambda: made("cadran", *_lying([(-.76, .02), (-.755, 1.2), (-.84, 1.25), (-.82, 1.5), (-.3, 1.52)], 24, (0, y, 0)), dial, density=1.2),
        lambda: crown("fleurs", lobes, leaves(*SUN, .22, BLOOM, .66), 170, .42, 2, .12, 67),
        lambda: fruits("ecussons", seats, .5, lemon)], 1024)


# --- Galerie du palais
def doubleau():
    half, wall, rise, x, high = 7.95 - .25, 5.6, 3.6 - .25, 6.12, 7.486
    a = np.linspace(0, np.pi, 15)
    line = np.array([(-half, 0), (-half, 2.8)] + [(-half * np.cos(t), wall + rise * np.sin(t)) for t in a] + [(half, 2.8), (half, 0)], F)
    step = np.gradient(line, axis=0)
    out = np.stack([-step[:, 1], step[:, 0]], -1)
    out /= np.linalg.norm(out, axis=1)[:, None]
    away = far_from([[(*p, 0), (*q, 0), (*q, .001)] for p, q in zip(line[:-1], line[1:])])
    inn = line - out * .3
    ext, cages = line + out * .25, []
    for low in range(0, len(line) - 1, 5):  # En quatre tronçons, pour la texture.
        k = slice(low, min(low + 6, len(line)))
        cages += [plate([[(p, q, z * .42) for p, q in inn[k]], [(p, q, z * .42) for p, q in ext[k]]], (0, 0, z)) for z in (-1, 1)]
        cages.append(plate([[(p, q, -.42) for p, q in inn[k]], [(p, q, .42) for p, q in inn[k]]], np.tile(np.concatenate([-out[k], 0 * out[k][:, :1]], -1), (2, 1))))

    def panel(p):
        s = np.where(p[:, 1] > wall, np.arctan2((p[:, 1] - wall) / rise, p[:, 0] / half) * 8, p[:, 1] * np.sign(p[:, 0]))
        k = np.floor(s / 1.1)
        u = (s / 1.1 - k - .5) * 1.1
        under = np.abs(p[:, 2]) < .4
        box_ = np.maximum(np.abs(u) - .42, np.abs(p[:, 2]) - .27)
        rosette = np.hypot(u, p[:, 2]) - .16 - .05 * np.cos(6 * np.arctan2(u, p[:, 2]))
        gold = under & (rosette < 0)
        c = np.where((under & (box_ < 0))[:, None], v(.35, .58, .74), v(.95, .9, .8)) * (.85 + .2 * fbm(p * 2))[:, None]
        return np.where(gold[:, None], v(.93, .7, .3), c), np.where(gold, .4, .75).astype(F), .5 * gold, 0.0, np.where(under & (box_ < 0), -.04, 0) + .05 * gold

    def marble(p):
        vein = smoothstep(.05, 0, np.abs(noise(p * v(1.3, .8, 1.3) + 1.5 * noise(p * 2)[:, None]) - .5))
        c = full((.95, .91, .83), p) * (.9 + .12 * fbm(p * 2))[:, None]
        flute = np.cos(np.arctan2(p[:, 2], np.abs(p[:, 0]) - x) * 12) * ((p[:, 1] > 1.4) & (p[:, 1] < high - 1.3))
        return mix(c, full((.72, .6, .48), p), vein * .55), .35, 0.0, 0.0, .018 * flute

    def gilt(p):
        ang = np.arctan2(p[:, 2], np.abs(p[:, 0]) - x)
        leaf = np.abs(np.sin(ang * 4)) * smoothstep(0, .6, p[:, 1] - high + 1.1)
        return full((.93, .72, .34), p) * (.5 + .55 * leaf)[:, None], .42, .55, 0.0, .06 * leaf
    r = .32
    return bake("doubleau", [
        lambda: made("arc", lambda p: np.maximum(away(p * v(1, 1, 0)) - .3, np.abs(p[:, 2]) - .42), join(*cages), panel),
        lambda: made("colonnes", *group(*[spin([(0, r * 1.5), (.9, r * 1.5), (.95, r * 1.25), (1.1, r * 1.3), (1.25, r), (high - 1.15, r * .88)], 12, (s * x, 0, 0)) for s in (-1, 1)]), marble),
        lambda: made("chapiteaux", *group(*[spin([(high - 1.2, r * .9), (high - 1.1, r * 1.12), (high - .9, r), (high - .15, r * 1.6), (high + .4, r * 1.6)], 12, (s * x, 0, 0)) for s in (-1, 1)]), gilt)], 512)


def lustre():
    top = 9.2
    a = np.linspace(0, 2 * np.pi, 8, endpoint=False)
    hoop = [(1.7 * np.cos(t), top - 2.2, 1.7 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 21)]
    arms = [[(0, top - 1.5, 0), (.85 * np.cos(t), top - 2.15, .85 * np.sin(t)), (1.7 * np.cos(t), top - 2.2, 1.7 * np.sin(t))] for t in a[::2]]
    cups = [(1.7 * np.cos(t), top - 2.12, 1.7 * np.sin(t)) for t in a]
    return bake("lustre", [
        lambda: made("fer", *tubes([hoop[k:k + 5] for k in range(0, 20, 4)] + arms + [[(0, top, 0), (0, top - .7, 0), (0, top - 1.6, 0)]], .06, 5), iron((.5, .36, .16), .4)),
        lambda: made("coupelles", *group(*[spin([(0, .04), (.06, .15), (.1, .15)], 6, c) for c in cups]), iron((.6, .43, .18), .4), density=.6),
        lambda: made("bougies", *group(*[spin([(.08, .07), (.34, .065), (.36, .085), (.5, .1), (.68, .01)], 6, c) for c in cups]), lambda p: (np.where((p[:, 1] > top - 1.77)[:, None], v(1, .8, .4), v(.97, .93, .82)), .5, 0.0, (p[:, 1] > top - 1.77) * 1.0, none(p)))], 256)


def urne():
    z = .3

    def glaze(p):
        a, h = np.arctan2(p[:, 2] - z, p[:, 0]), p[:, 1] - 1.23
        blue, white = v(.1, .3, .62), v(.96, .94, .87)
        wave = np.sin(a * 6) * .06
        c = np.where((np.abs(h - .56 - wave) < .15)[:, None], white, blue)
        dots = np.hypot(np.mod(a * 6 / np.pi, 1) - .5, (h - .56 - wave) * 3.4) < .2
        c = np.where(dots[:, None], v(1, .78, .14), c)
        c = np.where(((np.abs(h - .3) < .025) | (np.abs(h - .86) < .025) | (h > 1.14))[:, None], v(.93, .7, .3), c)
        return c * (.88 + .14 * noise(p * 5))[:, None], .18, 0.0, 0.0, .006 * dots
    return bake("urne", [
        lambda: made("socle", *boxes([((-.5, 0, z - .4), (.5, 1.08, z + .4), ("-y", "+y")), ((-.58, 1.06, z - .48), (.58, 1.24, z + .48))]), rock(2.0, 1.2, .02, light=PALE)),
        lambda: made("jarre", *spin([(1.23, .26), (1.33, .24), (1.75, .5), (2.0, .54), (2.3, .36), (2.4, .32), (2.5, .43), (2.52, .3)], 12, (0, 0, z)), glaze),
        lambda: crown("feuilles", [((0, 3.0, z), (.62, .6, .55))], leaves((.05, .16, .04), (.3, .52, .13), .2), 40, .36, 3, .1, 71),
        lambda: fruits("citrons", [(np.cos(i * 1.05) * .55, 2.8 + .2 * (i % 3), z + np.sin(i * 1.05) * .48) for i in range(6)], .14, lemon)], 512)


def fenetre():
    """Arcade aveugle du rez-de-chaussée, volets et jardinière ; corniche à 6,6 m. Tournée vers -Z."""
    def wall(p):
        x, h = p[:, 0], p[:, 1]
        arch = np.where(h > 3.4, np.hypot(x, h - 3.4) - 2.0, np.abs(x) - 2.0)
        ring_ = (arch > 0) & (arch < .5)
        s = np.where(h > 3.4, np.arctan2(h - 3.4, x) * 2.2, h)
        k = np.floor(s / .62)
        g = 1 - smoothstep(.01, .04, (.5 - np.abs(s / .62 - k - .5)) * .62)
        c = full((.93, .84, .68), p) * (.88 + .16 * fbm(p * 1.5))[:, None]
        w = np.maximum(np.abs(x) - .62, np.abs(h - 2.75) - 1.05)
        bars_ = np.minimum(np.abs(x), np.abs(np.mod((h - 1.7) / .7, 1) - .5) * .7) < .035
        glass = mix(full((.1, .17, .2), p), full((.45, .6, .65), p), smoothstep(1.7, 3.8, h + x))
        c = np.where((w < 0)[:, None], np.where(bars_[:, None], v(.93, .91, .85), glass), c)
        c = np.where(((w > 0) & (w < .12) | ring_)[:, None], stone(p, hash2(k), g * ring_, light=PALE), c)
        return c, np.where(w < 0, .25, .88).astype(F), 0.0, 0.0, np.where(ring_, .06 - .04 * g, np.where(w < 0, -.05, 0)).astype(F)

    def louvre(p):
        slat = np.mod(p[:, 1] / .11, 1)
        return v(.1, .33, .24) * (.55 + .5 * slat + .3 * noise(p * 5))[:, None], .55, 0.0, 0.0, .03 * slat
    return bake("fenetre", [
        lambda: made("arcade", *boxes([((-2.5, 0, -.16), (2.5, 5.95, .1), ("-y", "+z"))]), wall),
        lambda: made("corniche", *boxes([((-4.5, 6.35, -.3), (4.5, 6.62, .2), ("-x", "+x")), ((-4.5, 6.62, -.48), (4.5, 6.85, .2), ("-x", "+x"))]), rock(1.5, 2.0, .025, light=PALE), density=.7),
        lambda: made("volets", *boxes([((s * .97 - .34, 1.68, -.26), (s * .97 + .34, 3.82, -.14), ("+z",)) for s in (-1, 1)]), louvre),
        lambda: made("jardiniere", *boxes([((-1.0, 1.2, -.62), (1.0, 1.5, -.16), ("+z",))]), clay(at=(0, 0)), density=.7),
        lambda: crown("fleurs", [((-.5, 1.6, -.42), (.6, .3, .3)), ((.5, 1.6, -.42), (.6, .32, .3))], leaves(*SUN, .16, BLOOM, .62), 36, .28, 2, .08, 73, density=.8)], 512)


MODELS = {f.__name__: f for f in (charpente, etal_agrumes, etal_primeurs, etal_fleurs, etal_vin, guirlande_halle, horloge, doubleau, lustre, urne, fenetre)}
