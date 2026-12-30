"""Décor de Riviera, d'après les modèles de tracks/riviera_models.gd : mêmes tailles, avant vers -Z, origine au sol.
Un modèle par fonction ; atelier.sh et build.sh les construisent par leur nom."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

GREEN = (.1, .33, .24)
WHITE = (.97, .95, .9)
BLOOM = (.93, .1, .46)


# --- Végétation
def cypres():
    return bake("cypres", [
        lambda: limb("tronc", [([(0, -.2, 0), (.02, .8, 0), (0, 1.6, 0)], [.3, .2])], bark(), 7),
        lambda: flame("feuillage", (0, .75, 0), 8.6, 1.25, leaves((.035, .15, .07), (.17, .42, .15), .3), sway=.45),
    ], 512)


def citronnier():
    lobes = [((-.1, 3.4, 0), (1.7, 1.2, 1.6)), ((1.2, 2.95, -.3), (1.1, .9, 1.1)), ((-1.2, 2.95, .4), (1.05, .85, 1.05))]
    seats = []
    blobs = V.union(*[V.ellipsoid(c, r) for c, r in lobes])
    for k in range(9):  # Posés juste à la surface des touffes, à mi-hauteur, pour qu'on les voie de la route.
        a, y = k * 2.4, 2.75 + (k % 3) * .42
        out, reach = v(np.cos(a), 0, np.sin(a)), 3.2
        for _ in range(30):
            reach -= float(blobs((v(0, y, 0) + out * reach)[None])[0]) * .7
        seats.append(tuple(v(0, y, 0) + out * (reach + .3)))
    return bake("citronnier", [
        lambda: limb("tronc", [([(.3, -.2, 0), (-.12, .9, .1), (.12, 1.9, 0), (0, 2.8, 0)], [.27, .2, .13]), ([(.1, 1.7, 0), (.6, 2.2, -.1), (1.0, 2.7, -.2)], [.13, .08]), ([(0, 1.6, .05), (-.6, 2.2, .2), (-1.0, 2.7, .3)], [.12, .07])], bark((.47, .37, .27)), 6),
        lambda: crown("feuillage", lobes, leaves((.05, .16, .04), (.3, .52, .13), .3), 60, .6, 3, .14, 5, puffs=22),
        lambda: fruits("citrons", seats, .21, lemon)], 512)


def pin():
    """Pin parasol : tronc nu et couronne plate."""
    lobes = [((0, 5.6, 0), (2.5, .85, 2.3)), ((1.3, 5.2, .7), (1.5, .65, 1.4)), ((-1.4, 5.25, -.6), (1.5, .65, 1.4))]
    return bake("pin", [
        lambda: limb("tronc", [([(0, -.2, 0), (.15, 1.8, .05), (.05, 3.6, 0), (0, 5.3, 0)], [.34, .24, .16]), ([(.08, 3.3, 0), (.7, 4.3, .4), (1.3, 5.0, .7)], [.14, .08]), ([(.05, 3.7, 0), (-.7, 4.5, -.3), (-1.4, 5.1, -.6)], [.13, .07])], bark((.5, .3, .19)), 7),
        lambda: crown("aiguilles", lobes, leaves((.05, .15, .06), (.27, .43, .14), .3), 110, .6, 3, .16, 9, droop=-.1)], 512)


def bougainvillier():
    return bake("bougainvillier", [lambda: crown("fleurs", [((0, .62, 0), (1.2, .78, .9)), ((.55, .5, .15), (.75, .55, .7))], leaves((.07, .2, .05), (.3, .5, .14), .22, BLOOM, .74), 40, .26, 3, .12, 11, puffs=14)], 512)


def lavande():
    """Coussin de lavande hérissé d'épis dodus."""
    luck, spikes = np.random.default_rng(17), []
    for k in range(11):
        a, reach = k * 2.4, .16 + 1.02 * np.sqrt(k / 11)
        x, z = np.cos(a) * reach * 1.12, np.sin(a) * reach * .8
        foot, high = .62 - .3 * reach, .34 + .16 * luck.random()
        r = V.rot(z=-np.degrees(np.arctan2(x * .42, 1)), x=np.degrees(np.arctan2(z * .42, 1)))
        at = v(x, foot - .08, z)
        shape, cage = spin([(.16, .05), (.24, .125), (.24 + high * .5, .115), (.24 + high, .035)], 5)
        cage.points, cage.normals = cage.points @ r.T + at, cage.normals @ r.T
        spikes.append(((lambda p, q=at, r=r, f=shape: f((p - q) @ r)), cage))

    def bloom(p):
        d, edge, tone = cells(p, .085)
        c = mix(full((.42, .2, .8), p), full((.78, .56, 1.0), p), np.clip(tone * .7 + .5 * (1 - d) - .1, 0, 1))
        return c * (.72 + .28 * smoothstep(0, .25, edge))[:, None], .6, 0.0, 0.0, .03 * (1 - d)
    return bake("lavande", [
        lambda: crown("coussin", [((.42, .28, .06), (.85, .46, .72)), ((-.48, .28, -.06), (.8, .46, .7))], leaves((.2, .34, .16), (.55, .68, .34), .2), 6, .34, 2, .1, 17, droop=-.6, puffs=8),
        lambda: made("epis", *group(*spikes), bloom)], 512)


def buisson():
    return bake("buisson", [lambda: crown("feuilles", [((0, .5, 0), (1.0, .66, .85))], leaves((.07, .2, .06), (.34, .54, .2), .2, (.99, .97, .92), .22), 26, .4, 2, .12, 13, puffs=9)], 256)


def touffe():
    """Herbe haute, quelques lames courbées."""
    luck, blades = np.random.default_rng(3), []
    for k in range(17):
        a, r, high = k * 2.4, .1 + .3 * luck.random(), .45 + .4 * luck.random()
        out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)]) * .055
        foot = out * r
        middle, tip = foot + out * .1 + [0, high * .6, 0], foot + out * (.28 + .2 * luck.random()) + [0, high, 0]
        blades.append([[foot - side, foot + side], [middle - side * .8, middle + side * .8], [tip - side * .1, tip + side * .1]])

    def grass(p):
        n = noise(p * 5)
        c = mix(full((.24, .34, .1), p), full((.66, .72, .32), p), np.clip(p[:, 1] / .8 + .5 * (n - .5), 0, 1))
        return c, .8, 0.0, 0.0, .01 * noise(p * 30)
    return bake("touffe", [lambda: made("herbe", *skin(blades, .02, False), grass)], 256, (.9, .8))


# --- Bord de route
def muret():
    """Muret de 6 m, chaperon de pierre, bougainvilliers et pot de fleurs."""
    wall = boxes([((-2.95, -.3, -.34), (2.95, 1.4, .34), ("-y", "+y"))])
    cap = boxes([((-3.0, 1.4, -.45), (3.0, 1.58, .45))])
    return bake("muret", [
        lambda: made("mur", *wall, rock(.62, .3, .04)),
        lambda: made("chaperon", *cap, rock(.9, 4.0, .04, light=v(.98, .9, .74))),
        lambda: crown("fleurs", [((-1.4, 1.75, 0), (1.45, .5, .62)), ((-2.0, 1.1, -.4), (.75, .65, .34))], leaves((.07, .2, .05), (.3, .5, .14), .18, BLOOM, .66), 60, .34, 2, .1, 23),
        lambda: made("pot", *pot((1.7, 1.56, 0), .75), clay(at=(1.7, 0))),
        lambda: crown("plante", [((1.7, 2.45, 0), (.46, .5, .46))], leaves((.08, .22, .06), (.34, .54, .18), .14, (.98, .96, .9), .3), 24, .3, 2, .06, 29)], 512)


def pots():
    return bake("pots", [
        lambda: made("terre", *group(pot((-.5, 0, 0), 1.15), pot((.75, 0, -.2), .75)), clay(at=(0, 0))),
        lambda: crown("feuilles", [((-.5, 1.42, 0), (.58, .55, .58)), ((.75, 1.0, -.2), (.42, .42, .42))], leaves((.08, .22, .06), (.34, .56, .18), .15, (1.0, .97, .9), .3), 60, .34, 2, .07, 31)], 512)


def cageot():
    slats = [((x0, y - .12, f * .56 - .03), (x1, y + .12, f * .56 + .03)) for f in (-1, 1) for y in (.16, .45, .74) for x0, x1 in ((-.78, .78),)]
    slats += [((f * .77 - .03, y - .12, -.55), (f * .77 + .03, y + .12, .55)) for f in (-1, 1) for y in (.16, .45, .74)]
    slats += [((x - .07, 0, f * .59 - .05), (x + .07, .94, f * .59 + .05)) for f in (-1, 1) for x in (-.7, .7)]
    seats = [((k % 4 - 1.5) * .36, .93 + .13 * (k % 2), (k // 4 - 1.0) * .32) for k in range(12)] + [(1.1, .16, -.5)]
    return bake("cageot", [
        lambda: made("lattes", *boxes(slats), wood((.72, .52, .31), 0, .3)),
        lambda: made("fond", *boxes([((-.74, .05, -.53), (.74, .8, .53), ("-y",))]), wood((.4, .27, .16), 0, .3)),
        lambda: fruits("citrons", seats, .15, lemon, 3)], 512)


def parasol():
    """Table de café, deux chaises, parasol écru."""
    canvas = [(2.25, 1.78), (2.45, 1.76), (2.95, .75), (3.3, .06)]
    seats = []
    for s in (-1, 1):
        seats += [((s * 1.05 - .25, .5, -.25), (s * 1.05 + .25, .57, .25)), ((min(s * 1.27, s * 1.33), .57, -.25), (max(s * 1.27, s * 1.33), 1.25, .25))]
        seats += [((s * 1.05 + x - .03, 0, z - .03), (s * 1.05 + x + .03, .5, z + .03), ("-y", "+y")) for x in (-.2, .2) for z in (-.2, .2)]

    def ribs(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        seam = smoothstep(.05, .01, np.abs(np.mod(a * 8 / (2 * np.pi), 1) - .5))
        weave = noise(p * 50)
        edge = p[:, 1] < 2.44
        c = np.where(edge[:, None], v(.8, .22, .16), v(.97, .91, .78)) * (.88 + .1 * weave - .12 * seam)[:, None]
        return c, .92, 0.0, 0.0, .04 * seam + .003 * weave
    under = spin([(3.26, .06), (2.92, .73), (2.42, 1.73)], 16)
    under[1].normals = -under[1].normals
    return bake("parasol", [
        lambda: made("toile", *spin(canvas, 16), ribs),
        lambda: made("dessous", (lambda p: -under[0](p)), under[1], ribs, density=.5),
        lambda: made("bois", *group(boxes(seats), tubes([[(0, 0, 0), (0, 1.6, 0), (0, 3.25, 0)]], .045, 6), spin([(.92, .03), (.92, .6), (.99, .6), (.99, .03)], 14)), wood((.56, .35, .2), 0, .12, 2)),
        lambda: made("pied", *spin([(0, .34), (.06, .32), (.1, .1), (.9, .08)], 8), iron())], 512)


# --- Village
W, D, H, PITCH = 4.0, 3.3, 6.6, .42
RIDGE = H + D * np.tan(PITCH)


def openings(p):
    """Façade, abscisse, et ouverture la plus proche : écart à son bord, genre, repère local."""
    x, y, z = p.T
    side, back = np.abs(x) > W - .06, z > D - .06
    u = np.where(side, z, x)
    front = ~side & ~back
    best, kind, lx, ly, wide = np.full(len(p), 9.0, F), np.zeros(len(p), int), np.zeros(len(p), F), np.zeros(len(p), F), np.ones(len(p), F)
    table = [(front, c, 4.7, .5, .8, 1) for c in (-2.5, .9, 2.9)] + [(front, -2.5, 1.55, .62, 1.25, 2), (front, 1.6, 1.5, 1.85, 1.05, 3)]
    table += [(side, c, h, .5, .8, 1) for c in (-1.4, 1.4) for h in (1.9, 4.7)] + [(back & ~side, c, h, .5, .8, 1) for c in (-2.4, 0, 2.4) for h in (1.9, 4.7)]
    for where, cu, cy, hw, hh, k in table:
        a, b = np.abs(u - cu) - hw, np.abs(y - cy) - hh
        d = np.maximum(a, b)
        if k == 2:  # Porte cintrée.
            d = np.where(y > cy + hh - hw, np.hypot(u - cu, y - (cy + hh - hw)) - hw, d)
        near = where & (d < best)
        best, kind, lx, ly, wide = np.where(near, d, best), np.where(near, k, kind), np.where(near, u - cu, lx), np.where(near, y - cy, ly), np.where(near, hw, wide)
    return u, y, best, kind, lx, ly, wide, side


def villa_wall(p):
    u, y, d, kind, lx, ly, wide, side = openings(p)
    c, rough, _, _, h = plaster()(p)
    half = np.where(side, D, W)
    corner, joint, tone = quoin(u, y, half)
    base = y < .55
    g, t, b = courses(u, y, .7, .55, .04)
    c = np.where((corner | base)[:, None], stone(p, np.where(base, t, .5 + .5 * tone), np.where(base, g, joint)), c)
    h = np.where(corner | base, .04 - .03 * np.where(base, g, joint) + .01 * noise(p * 6), h)
    frame = (d >= 0) & (d < .15)
    c = np.where(frame[:, None], stone(p, .9 + 0 * t, 0 * g, light=v(.99, .93, .8)), c)
    h = np.where(frame, .06, h)
    inside = d < 0
    rail = np.minimum(np.abs(lx), np.minimum(np.abs(ly), -d)) if True else 0
    bars = smoothstep(.05, .03, np.where(kind == 3, np.minimum(np.abs(np.mod(lx / .92 + .5, 1) - .5) * .92, np.minimum(np.abs(ly - .45), -d)), rail))
    sky = mix(full((.1, .16, .2), p), full((.42, .56, .62), p), smoothstep(-.8, .9, ly + .5 * lx))
    warm = mix(full((.35, .17, .07), p), full((.95, .62, .28), p), smoothstep(-1, .3, ly) * (.6 + .4 * noise(v(1, 1, 1) * p * 2.4)))
    glass = np.where((kind == 3)[:, None], warm, sky)
    curtain = (kind == 1) & (np.abs(lx) > .24 + .06 * np.sin(ly * 5))
    glass = np.where(curtain[:, None], v(.86, .82, .72) * (.75 + .25 * np.sin(lx * 60))[:, None], glass)
    pane = mix(glass, np.where((kind == 3)[:, None], v(.33, .2, .12), v(.93, .91, .85)), bars)
    plank = 1 - smoothstep(.0, .03, np.abs(np.mod(lx / .2, 1) - .5) * .2)
    door = v(*GREEN) * (.75 + .4 * noise(p * v(8, 1, 8)) - .5 * plank)[:, None]
    c = np.where(inside[:, None], np.where((kind == 2)[:, None], door, pane), c)
    glow = inside * (kind == 3) * (1 - bars) * .22
    return c, np.where(inside, np.where(kind == 2, .6, .22 + .4 * bars), rough).astype(F), 0.0, glow.astype(F), np.where(inside, -.05 + .04 * bars, h).astype(F)


def quoin(u, y, half):
    row = np.floor(y / .6)
    reach, edge = np.where(np.mod(row, 2) == 0, .75, .46), half - np.abs(u)
    joint = 1 - smoothstep(.012, .04, (.5 - np.abs(y / .6 - row - .5)) * .6)
    return edge < reach, np.maximum(joint, 1 - smoothstep(0, .04, np.abs(edge - reach))), hash2(row, np.sign(u))


def villa_mask(p):
    u, y, d, kind, lx, ly, wide, side = openings(p)
    corner, _, _ = quoin(u, y, np.where(side, D, W))
    return ((d > .15) & ~corner & (y > .55)) * (1 - chips(p))


def villa():
    gable = [((s * W, H, -D), (s * W, H, D), (s * W, RIDGE, 0)) for s in (-1, 1)]
    walls = [crate((-W, 0, -D), (W, H, D), ("-y", "+y"))]
    for s, tri in zip((-1, 1), gable):
        top = Cage(tri, [(0, 1, 2)])
        top.normals = np.tile(v(s, 0, 0), (3, 1))
        walls.append(top)
    house = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - W, np.abs(p[:, 2]) - D), np.maximum(-p[:, 1], (p[:, 1] - RIDGE + np.abs(p[:, 2]) * np.tan(PITCH)) * np.cos(PITCH)))
    peak, eave, long = RIDGE + .2, D + .72, W + .6
    low = peak - eave * np.tan(PITCH)
    n = v(0, np.cos(PITCH), np.sin(PITCH))
    panes = []
    for s in (-1, 1):
        up = n * v(1, 1, s)
        panes.append(plate([[(-long, peak, 0), (long, peak, 0)], [(-long, low, s * eave), (long, low, s * eave)]], up))
        panes.append(plate([[(-long, peak - .2, 0), (long, peak - .2, 0)], [(-long, low - .2, s * eave), (long, low - .2, s * eave)]], -up))
        panes.append(plate([[(-long, low, s * eave), (long, low, s * eave)], [(-long, low - .2, s * eave), (long, low - .2, s * eave)]], (0, 0, s)))
        for e in (-1, 1):
            panes.append(plate([[(e * long, peak, 0), (e * long, low, s * eave)], [(e * long, peak - .2, 0), (e * long, low - .2, s * eave)]], (e, 0, 0)))
    roof = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - long, np.abs(p[:, 2]) - eave), np.abs((p[:, 1] - peak + .1 + np.abs(p[:, 2]) * np.tan(PITCH)) * np.cos(PITCH)) - .09)
    leafs = []
    for cx in (-2.5, .9, 2.9):
        leafs += [((cx + s * .74 - .23, 3.88, -D - .1), (cx + s * .74 + .23, 5.52, -D + .02), ("+z",)) for s in (-1, 1)]
    for e in (-1, 1):
        for cz in (-1.4, 1.4):
            for cy in (1.9, 4.7):
                leafs += [((min(e * (W - .02), e * (W + .1)), cy - .82, cz + s * .74 - .23), (max(e * (W - .02), e * (W + .1)), cy + .82, cz + s * .74 + .23), ("+x",) if e < 0 else ("-x",)) for s in (-1, 1)]

    def louvre(p):
        slat = np.mod(p[:, 1] / .11, 1)
        n = noise(p * 5)
        return v(*GREEN) * (.55 + .5 * slat + .3 * n)[:, None], .55, 0.0, 0.0, .03 * slat
    tilt = np.tan(.42)
    front, y0 = -D, 3.1
    sheet = [[(-.6, y0, front - .02), (4.0, y0, front - .02)], [(-.6, y0 - 1.6 * tilt, front - 1.6), (4.0, y0 - 1.6 * tilt, front - 1.6)]]
    fringe = [sheet[1], [(x, y - .32, z) for x, y, z in sheet[1]]]
    bars = [[(-.55 + i * .47, 3.6, front - 1.05), (-.55 + i * .47, 4.35, front - 1.05)] for i in range(11)]
    bars += [[(-.62, 4.36, front - 1.05), (1.8, 4.36, front - 1.05), (4.22, 4.36, front - 1.05)]] + [[(x, 4.36, front - 1.05), (x, 4.36, front)] for x in (-.62, 4.22)]
    bars += [[(4.0, 3.2, front), (4.25, 3.5, front - .45), (4.25, 3.2, front - .8)]]
    slabs = [((-.65, 3.4, front - 1.12), (4.25, 3.6, front + .02), ("+z",)), ((-W - .5, -.2, -D - .9), (W + .5, .12, D + .5), ("-y",)), ((-3.4, .12, front - .5), (-1.6, .26, front), ("-y", "+z"))]
    slabs += [((x - .12, 3.0, front - .75), (x + .12, 3.4, front), ("+z", "+y")) for x in (-.3, 1.8, 3.9)]
    return bake("villa", [
        lambda: made("murs", house, join(*walls), villa_wall, villa_mask, 1.25),
        lambda: made("toit", roof, join(*panes), tiles(0, PITCH), density=.95),
        lambda: made("faitage", *tubes([[(-long, peak + .02, 0), (0, peak + .02, 0), (long, peak + .02, 0)]], .19, 6), tiles(0)),
        lambda: made("cheminee", *boxes([((2.0, RIDGE - .9, .5), (2.8, RIDGE + 1.0, 1.3), ("-y",)), ((1.88, RIDGE + 1.0, .38), (2.92, RIDGE + 1.18, 1.42))]), rock(.4, .2, .03)),
        lambda: made("volets", *boxes(leafs), louvre),
        lambda: made("store", *skin([sheet, fringe], .03), cloth((.83, .14, .1), WHITE, .58, 0, .6), density=.8),
        lambda: made("pierre", *boxes(slabs), rock(1.1, .5, .03, light=v(.98, .9, .76)), density=.7),
        lambda: made("ferronnerie", *tubes(bars, .028, 4), iron(), density=.6),
        lambda: made("lanterne", *spin([(2.72, .1), (2.8, .19), (3.08, .14), (3.2, .03)], 6, (4.25, 0, front - .8)), lambda p: (full((1, .8, .42), p), .3, 0.0, .8 * np.ones(len(p), F), 0 * p[:, 0]), density=.6),
        lambda: crown("fleurs", [((.3 + k * 1.55, 4.15, front - 1.12), (.68, .32, .3)) for k in range(3)] + [((-3.65, 2.5, front - .2), (.55, 1.55, .4))], leaves((.07, .2, .05), (.3, .5, .14), .17, BLOOM, .62), 70, .3, 2, .09, 41, density=.8),
        lambda: made("pot", *pot((-1.3, .12, front - .55), .75), clay(at=(-1.3, front - .55)), density=.7)], 1024)


# --- Relief
def lump(R, height, seed):
    """Butte calcaire : flancs presque verticaux, sommet bombé."""
    def f(p):
        q = p + v(seed * 31, 0, seed * 17)
        r = np.hypot(p[:, 0], p[:, 2]) * (1 - .16 * (fbm(q * v(.03, 0, .03), 2) - .5) * 2) / R
        y = np.abs(p[:, 1]) / height
        body = ((r ** 3.2 + y ** 3.2) ** (1 / 3.2) - 1) * min(R, height)
        cliff = np.abs(noise(q * v(.075, .012, .075)) - .5)
        ledge = np.abs(np.mod(p[:, 1] / 9.5 + 1.2 * noise(q * v(.03, 0, .03) + 8), 1) - .5)
        return body - 9 * cliff * (r > .4) + 3.2 * ledge - 5 * (fbm(q * .05, 3) - .5)
    return f


def promontoire():
    """Cap de 130 m de large, maquis au sommet, hameau aux toits de tuiles. Vu de loin : construit au soixantième."""
    M.SCALE = 60.0
    parts = [((0, 0, 0), 44, 43, 0.0), ((47, 0, 14), 30, 33, 1.7), ((-45, 0, 10), 26, 29, 3.1)]
    solids, nets = [], []
    for c, R, h, s in parts:
        f = lump(R, h, s)
        g = lambda p, f=f, c=v(*c): f(p - c)
        net = ball((0, 0, 0), (1, 1, 1), 8 if s == 0 else 6)
        net.points = cast(g, np.tile(v(*c), (len(net.points), 1)), net.points * v(1, .8, 1), 140.0)
        under = net.points[:, 1] < -9
        net.faces = [q for q in net.faces if not all(under[list(q)])]
        net.normals = V.gradient(g, net.points, 2.0)
        used = sorted({k for q in net.faces for k in q})
        rename = {k: j for j, k in enumerate(used)}
        cut = Cage(net.points[used], [tuple(rename[k] for k in q) for q in net.faces], [(rename[a], rename[b]) for a, b in net.seams if a in rename and b in rename])
        cut.normals = net.normals[used]
        solids.append(g), nets.append(cut)
    land = V.union(*solids)
    rough = lambda p: land(p) - .9 * (noise(p * .22) - .5) - .4 * (noise(p * .6) - .5)

    def earth(p):
        n, strata = fbm(p * .06), noise(p * v(.03, .4, .03))
        c = mix(full((.92, .74, .52), p), full((1.0, .93, .77), p), np.clip(.6 * strata + .5 * n, 0, 1))
        c = mix(c, full((.75, .45, .28), p), smoothstep(.56, .8, noise(p * v(.06, .12, .06) + 40)) * .55)
        crack = smoothstep(.07, 0, np.abs(noise(p * v(.2, .04, .2) + 5) - .5))
        c = c * (1 - .16 * crack)[:, None]
        up = V.gradient(land, p, 1.5)[:, 1]
        turf = smoothstep(.45, .72, up + .4 * (n - .5)) * smoothstep(5, 11, p[:, 1])
        d, edge, tone = cells(p, 2.6)
        scrub = mix(full((.17, .4, .12), p), full((.5, .72, .24), p), np.clip(tone * .8 + .3 * (n - .5), 0, 1)) * (.72 + .28 * smoothstep(0, .3, edge))[:, None]
        c = mix(c, scrub, turf)
        return c, .93, 0.0, 0.0, (.5 * noise(p * v(.3, 1.6, .3)) - .5 * crack) * (1 - turf) + 1.1 * (1 - d) * turf
    spots = [(np.cos(k * 2.4) * (7 + k * 1.75), np.sin(k * 2.4) * (4.5 + k * 1.4)) for k in range(14)]
    seats = cast(land, [(x, 0, z) for x, z in spots], [(0, 1, 0)] * len(spots), 90.0)
    walls, roofs, wall_shapes, roof_shapes = [], [], [], []
    for k, (x, y, z) in enumerate(seats):
        w, d, h = 3.2 + .5 * (k % 3), 2.7, 5.0 + 1.2 * (k % 2)
        a, b = (x - w, y - 5, z - d), (x + w, y + h, z + d)
        walls.append(crate(a, b, ("-y", "+y"))), wall_shapes.append(block(a, b))
        top = y + h + 1.7
        for s in (-1, 1):
            roofs.append(plate([[(x - w - .6, top, z), (x + w + .6, top, z)], [(x - w - .6, y + h - .3, z + s * (d + .7)), (x + w + .6, y + h - .3, z + s * (d + .7))]], v(0, .86, .5 * s)))
        for s in (-1, 1):
            tri = Cage([(x + s * w, y + h, z - d), (x + s * w, y + h, z + d), (x + s * w, top - .3, z)], [(0, 1, 2)])
            tri.normals = np.tile(v(s, 0, 0), (3, 1))
            walls.append(tri)
        roof_shapes.append(lambda p, x=x, z=z, top=top, slope=(2.0) / (d + .7): np.maximum(np.abs(p[:, 0] - x) - 5, np.maximum(np.abs(p[:, 2] - z) - 3.6, (p[:, 1] - top + np.abs(p[:, 2] - z) * slope) * .86)))

    def homes(p):
        t = hash2(np.floor(p[:, 0] / 9), np.floor(p[:, 2] / 8))
        c = np.where((t < .35)[:, None], v(.95, .68, .46), np.where((t < .7)[:, None], v(.97, .87, .63), v(.92, .58, .44)))
        u = p[:, 0] + p[:, 2]
        hole = (np.abs(np.mod(u / 2.1, 1) - .5) < .2) & (np.abs(np.mod(p[:, 1] / 2.6, 1) - .5) < .27)
        return np.where(hole[:, None], v(.16, .26, .24), c * (.9 + .15 * noise(p))[:, None]), .85, 0.0, 0.0, -.2 * hole
    return bake("promontoire", [lambda: made("roche", rough, join(*nets), earth), lambda: made("maisons", V.union(*wall_shapes), join(*walls), homes, density=1.6),
            lambda: made("toits", V.union(*roof_shapes), join(*roofs), lambda p: (full(TILE, p) * (.7 + .5 * noise(p * 1.3))[:, None], .85, 0.0, 0.0, .15 * np.abs(np.sin(p[:, 0] * 4))), density=1.4)], 1024, (.4, .14))


def montagne():
    """Massif bleuté de l'arrière-pays, 500 m de large."""
    M.SCALE = 250.0

    def high(x, z):
        q = np.stack([x, 0 * x, z], -1).astype(F)
        ridge = 1 - np.abs(noise(q * .011 + 9) - .5) * 2
        fine = 1 - np.abs(noise(q * .03 + 2) - .5) * 2
        dome = np.zeros(len(x), F)
        for cx, cz, r, h in ((0, 0, 165, 185), (-140, 40, 115, 118), (135, 60, 120, 128)):
            dome = np.maximum(dome, h * np.clip(1 - (np.hypot(x - cx, z - cz) / r) ** 1.15, -.1, 1))
        return dome * (.62 + .38 * ridge) + (12 * fine - 8) * np.clip(dome / 40, 0, 1)
    xs, zs = np.linspace(-250, 250, 23), np.linspace(-150, 200, 15)
    gx, gz = np.meshgrid(xs, zs)
    y = high(gx.ravel().astype(F), gz.ravel().astype(F)) - 4
    shape = lambda p: (p[:, 1] - high(p[:, 0], p[:, 2]) + 4) * .6
    points = np.stack([gx.ravel(), y, gz.ravel()], -1).astype(F).reshape(15, 23, 3)
    net = plate(points, (0, 1, 0))
    net.normals = V.gradient(shape, net.points, 6.0)

    def crag(p):
        up = V.gradient(shape, p, 4.0)[:, 1]
        n = fbm(p * .03)
        c = mix(full((.4, .48, .58), p), full((.62, .68, .74), p), smoothstep(.3, .8, n + .3 * (up - .6)))
        c = mix(c, full((.33, .46, .43), p), smoothstep(.55, .8, up) * smoothstep(110, 40, p[:, 1]) * .7)
        c = mix(c, full((.9, .93, .97), p), smoothstep(135, 165, p[:, 1] + 30 * (n - .5)) * smoothstep(.35, .6, up))
        return c, .95, 0.0, 0.0, 3 * noise(p * v(.09, .03, .09))
    return bake("montagne", [lambda: made("massif", shape, net, crag)], 512, (.45, .2))


MODELS = {f.__name__: f for f in (cypres, citronnier, pin, bougainvillier, lavande, buisson, touffe, muret, pots, cageot, parasol, villa, promontoire, montagne)}
import riviera_halle
import riviera_port
import riviera_vie
import riviera_ville
import riviera_fond
import fonds_marins
import oasis

MODELS.update(riviera_port.MODELS)
MODELS.update(riviera_halle.MODELS)
MODELS.update(riviera_vie.MODELS)
MODELS.update(riviera_ville.MODELS)
MODELS.update(riviera_fond.MODELS)
MODELS.update(fonds_marins.MODELS)
MODELS.update(oasis.MODELS)

if __name__ == "__main__":
    studio.run(MODELS[sys.argv[-1]]())
