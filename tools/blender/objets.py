"""Objets de course sculptés ici, en mètres et posés au sol : pétard, aimant, nuage d'orage, revenant, boomerang, ressort, poulpe, caisse piégée (mâchoire et couvercle),
potion, tornade (corps et vent), flèches d'échange, requin et sa mâchoire, enclume, poussins, piment, boule de neige, sablier.
Usage : tools/blender/build.sh objet_petard objet_boomerang… Visages devant et derrière : on les voit surtout de dos."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maconnerie as M
import studio
from maconnerie import *
from matieres import *
from riviera_vie import _eyes, blob

studio.FOLDER = os.path.join(studio.ROOT, "assets", "karts")
NAVY, STEEL, GOLD_ = (.13, .14, .3), (.93, .94, .97), (1.0, .76, .16)


def bake(name, makers, size=512):
    M.SCALE = 1.0
    return studio.build(name, makers, size)


def _paint(colour, rough=.35, metal=0.0, glow=0.0):
    return lambda p: (full(colour, p), rough, metal, glow + 0 * p[:, 0], 0 * p[:, 0])


def _grin(p, c, y, front, wide=.17, teeth=True):
    """Large sourire en coin, dents serrées."""
    x = p[:, 0]
    curve = y + 2.4 * x ** 2
    mouth = front & (np.abs(x) < wide) & (p[:, 1] > curve - .055 * (1 - (x / wide) ** 2)) & (p[:, 1] < curve + .012)
    c = np.where(mouth[:, None], v(.99, .98, .94) if teeth else v(.3, .06, .1), c)
    gaps = mouth & (np.abs(np.mod(x / .055 + .5, 1) - .5) < .06) & teeth
    line = front & (np.abs(x) < wide * 1.06) & ~mouth & (p[:, 1] > curve - .07 * (1 - (x / wide / 1.06) ** 2)) & (p[:, 1] < curve + .026)
    return np.where((gaps | line)[:, None], v(.08, .05, .1), c)


def _brows(p, c, at, y, front, colour):
    """Sourcils froncés."""
    x = np.abs(p[:, 0])
    brow = front & (np.abs(p[:, 1] - y - .55 * (x - at)) < .024) & (np.abs(x - at) < .085)
    return np.where(brow[:, None], v(*colour), c)


def petard():
    """Gros pétard rond et malicieux, 1 m avec sa mèche."""
    def body(p):
        x, y, z = p.T
        a = np.arctan2(x, z)
        c = full(NAVY, p)
        belt = np.abs(y - .15) < .055
        c = np.where(belt[:, None], np.where((np.mod(a * 9 / np.pi, 1) < .5)[:, None], v(1, .45, .08), v(1, .95, .82)), c)
        front = np.abs(z) > .1
        c = _eyes(p, c, .13, .55, front, (.082, .108), (1.0, .55, .1))
        c = _brows(p, c, .13, .685, front, (1, .45, .08))
        c = _grin(p, c, .345, front)
        return c, np.where(belt, .55, .22), 0.0, 0 * x, np.where(belt, .008, 0)
    rope = [((0, .86, 0), (.03, .96, .01), (.11, 1.03, .02), (.2, 1.02, .0))]

    def twine(p):
        twist = np.sin(p[:, 1] * 90 + p[:, 0] * 90 + 4 * p[:, 2])
        return mix(full((.86, .72, .5), p), full((.55, .4, .25), p), smoothstep(-.2, .8, twist)), .9, 0.0, 0 * twist, .005 * twist
    return bake("objet_petard", [
        lambda: made("boule", *blob((0, .43, 0), (.43, .43, .43), 7), body),
        lambda: made("bouchon", *spin([(.8, .17), (.82, .19), (.9, .19), (.92, .16), (.92, .03)], 14), _paint(GOLD_, .3, .8)),
        lambda: limb("meche", [(rope[0], [.034, .032, .03, .028])], twine, 7)])


def aimant():
    """Fer à cheval, ouvert vers l'avant, 0,9 m."""
    turn = np.linspace(-np.pi / 2, np.pi / 2, 9)
    path = [(-.3, .3, -.5), (-.3, .3, -.2)] + [(.3 * np.sin(a), .3, .02 + .3 * np.cos(a)) for a in turn] + [(.3, .3, -.2), (.3, .3, -.5)]

    def bar(p):
        x, y, z = p.T
        tip = z < -.27
        ring_ = np.abs(z + .27) < .022
        c = np.where((x < 0)[:, None], v(.95, .1, .12), v(.1, .4, .98))
        c = mix(c, np.where((x < 0)[:, None], v(1, .3, .1), v(.1, .65, 1)), smoothstep(-.08, .3, y - .3))
        c = np.where(tip[:, None], full(STEEL, p), np.where((np.abs(x) < .035)[:, None], full(GOLD_, p), c))
        c = np.where(ring_[:, None], full(GOLD_, p), c)
        return c, np.where(tip, .3, .28), np.where(tip, .15, 0.0), 0 * x, np.where(ring_ | (np.abs(x) < .035), .01, 0)
    return bake("objet_aimant", [lambda: limb("fer", [(path, [.135])], bar, 12)], 512)


def nuage():
    """Nuage d'orage furibond, 1,5 m de large ; son ventre s'éclaire."""
    lumps = [((0, .5, 0), (.5, .38, .4)), ((-.46, .4, .03), (.32, .27, .3)), ((.47, .42, -.02), (.33, .28, .31)), ((-.2, .75, .02), (.29, .26, .28)), ((.22, .72, -.03), (.31, .28, .3))]

    def fluff(p):
        x, y, z = p.T
        n = noise(p * 7)
        c = mix(full((.2, .17, .36), p), full((.52, .5, .72), p), smoothstep(.2, .85, y + .1 * n))
        belly = smoothstep(.34, .12, y)
        c = mix(c, full((1, .85, .35), p), .75 * belly)
        front = (np.abs(z) > .16) & (np.abs(x) < .4)
        c = _eyes(p, c, .16, .52, front, (.085, .1), (1.0, .8, .1))
        c = _brows(p, c, .16, .64, front, (.1, .07, .2))
        c = _grin(p, c, .33, front, .13, False)
        return c, .85, 0.0, .5 * belly, .012 * n
    return bake("objet_nuage", [lambda i=i, a=a: made("bosse%d" % i, *blob(*a, 5), fluff) for i, a in enumerate(lumps)], 512)


def revenant():
    """Petit fantôme chapardeur, 0,95 m : drap flottant, bras tendus."""
    def sheet(p):
        x, y, z = p.T
        a = np.arctan2(x, z)
        fold = np.sin(a * 7) * smoothstep(.55, .05, y)
        c = mix(full((.62, .72, 1.0), p), full((.98, .99, 1.0), p), smoothstep(.0, .55, y + .06 * fold))
        front = np.abs(z) > .05
        for s in (-1, 1):
            e = np.hypot((x - s * .115) / .06, (y - .62) / .095)
            c = np.where((front & (e < 1))[:, None], v(.07, .05, .18), c)
            c = np.where((front & (np.hypot((x - s * .115 + .02) / .02, (y - .665) / .028) < 1))[:, None], v(1, 1, 1), c)
            c = np.where((front & (np.hypot((x - s * .215) / .05, (y - .53) / .03) < 1))[:, None], mix(c, full((1, .55, .75), p), .7), c)
        mouth = np.hypot(x / .085, (y - .44) / .07)
        c = np.where((front & (mouth < 1))[:, None], np.where((y < .425)[:, None], v(1, .4, .5), v(.2, .05, .2)), c)
        return c, .5, 0.0, .22 + 0 * x, .02 * fold
    arms = [([(s * .27, .42, 0), (s * .4, .47, -.06), (s * .5, .58, -.1)], [.085, .085, .06]) for s in (-1, 1)]
    return bake("objet_revenant", [
        lambda: made("drap", *spin([(.12, .2), (.0, .3), (.03, .37), (.2, .34), (.45, .32), (.65, .31), (.8, .25), (.91, .13), (.95, .02)], 21), sheet),
        lambda: limb("bras", arms, _paint((.9, .94, 1.0), .5, 0.0, .22), 7)])


def boomerang():
    """Boomerang rieur, à plat, 1,1 m d'envergure ; son visage est sur le dessus, au coude."""
    path = [(-.52, .13, .34), (-.36, .13, .1), (-.16, .13, -.14), (0, .13, -.22), (.16, .13, -.14), (.36, .13, .1), (.52, .13, .34)]

    def coat(p):
        x, y, z = p.T
        reach = np.abs(x)
        c = mix(full((1.0, .42, .06), p), full((1.0, .66, .12), p), smoothstep(.1, .24, y))
        band = np.abs(reach - .33) < .03
        tip = reach > .4
        c = np.where(tip[:, None], v(.08, .62, .66), np.where(band[:, None], v(1, .96, .84), c))
        flat = np.stack([x, -z, y], 1)  # Le visage se lit d'en haut.
        c = _eyes(flat, c, .075, .2, y > .15, (.058, .072), (.1, .5, .55))
        c = _grin(flat, c, .085, y > .15, .09)
        return c, .28, 0.0, 0 * x, np.where(band, .008, 0)
    return bake("objet_boomerang", [lambda: limb("bois", [(path, [.105, .125, .14, .15, .14, .125, .105])], coat, 12)])


def ressort():
    """Ressort à boudin entre deux plateaux, 1 m : le jeu l'étire et le comprime."""
    turn = np.linspace(0, 2 * np.pi * 3.5, 43)
    coil = [(.27 * np.cos(a), .1 + .8 * a / turn[-1], .27 * np.sin(a)) for a in turn]
    pieces = [(coil[i:i + 7], [.05]) for i in range(0, 42, 6)]  # D'un seul tenant, il se déplierait en une bande bien trop longue.

    def disc(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        stripe = np.mod(a * 4 / np.pi, 1) < .5
        return np.where(stripe[:, None], v(.95, .12, .14), v(1, .95, .85)), .3, 0.0, 0 * a, 0 * a
    return bake("objet_ressort", [
        lambda: limb("fil", pieces, _paint((1.0, .78, .15), .25, .35), 7),
        lambda: made("socle", *spin([(.0, .02), (.0, .36), (.03, .4), (.09, .4), (.12, .36), (.12, .02)], 16), disc),
        lambda: made("plateau", *spin([(.88, .02), (.88, .36), (.91, .4), (.97, .4), (1.0, .36), (1.0, .02)], 16), disc)])


def poulpe():
    """Poulpe farceur, 1 m, les joues gonflées d'encre."""
    def flesh(p):
        x, y, z = p.T
        c = mix(full((.42, .12, .72), p), full((.78, .34, .96), p), smoothstep(.25, .95, y))
        for sx, sy, r in ((-.17, .9, .05), (.13, .95, .035), (.22, .84, .04), (-.05, .97, .03)):
            c = np.where((np.hypot(x - sx, y - sy) < r)[:, None], v(.95, .6, 1), c)
        front = np.abs(z) > .08
        c = _eyes(p, c, .125, .62, front, (.092, .12), (.95, .75, .1))
        for s in (-1, 1):
            c = np.where((front & (np.hypot((x - s * .24) / .055, (y - .47) / .035) < 1))[:, None], mix(c, full((1, .45, .7), p), .75), c)
        lips = np.hypot(x / .075, (y - .42) / .06)
        c = np.where((front & (lips < 1))[:, None], np.where((lips < .6)[:, None], v(.07, .04, .12), v(1, .5, .75)), c)
        return c, .24, 0.0, 0 * x, np.where(front & (lips < 1) & (lips > .6), .012, 0)

    def arm(p):
        under = smoothstep(.09, .04, p[:, 1])
        cups = np.sin(np.hypot(p[:, 0], p[:, 2]) * 70) > .2
        c = mix(full((.55, .2, .82), p), full((1, .66, .86), p), under * np.where(cups, 1, .6))
        return c, .28, 0.0, 0 * p[:, 0], 0 * p[:, 0]
    arms = []
    for i in range(8):
        a = (i + .5) * np.pi / 4
        d = np.array([np.sin(a), 0, np.cos(a)])
        bend = np.array([np.cos(a), 0, -np.sin(a)]) * (.1 if i % 2 else -.1)
        arms.append(([tuple(d * r + bend * k + np.array([0, h, 0])) for r, h, k in ((.14, .34, 0), (.27, .17, .2), (.41, .075, .6), (.52, .11, 1.2), (.55, .2, 1.7))], [.095, .09, .075, .055, .035]))
    return bake("objet_poulpe", [
        lambda: made("tete", *blob((0, .64, 0), (.35, .36, .33), 7), flesh),
        lambda: limb("tentacules", arms, arm, 7)])


def _case(p, low, high):
    """Caisse violette aux coins dorés : la vraie est turquoise, un œil attentif fait la différence."""
    x, y, z = p.T
    near = lambda q, a, b: (q < a + .15) | (q > b - .15)
    corner = near(x, -.5, .5) & near(z, -.5, .5) & near(y, low, high)
    strap = (np.abs(x) < .07) | (np.abs(z) < .07)
    c = np.where(strap[:, None], v(.1, .7, .62), full((.6, .1, .5), p))
    c = np.where(corner[:, None], v(1.0, .74, .14), c)
    panel = (np.abs(x) < .34) & (np.abs(z) > .45) | (np.abs(z) < .34) & (np.abs(x) > .45)
    return c, corner, np.where(corner, .012, np.where(panel & ~strap, -.01, 0))


def _teeth(y, way):
    """Rangée de crocs tout autour, sauf du côté de la charnière (-Z)."""
    seats = [(x, .4) for x in (-.36, -.18, 0, .18, .36)] + [(s * .4, z) for s in (-1, 1) for z in (.2, 0, -.2)]
    if way < 0:  # Ceux du haut tombent entre ceux du bas.
        seats = [(x, .42) for x in (-.27, -.09, .09, .27)] + [(s * .42, z) for s in (-1, 1) for z in (.3, .1, -.1)]
    fang = [(0, .075), (.07, .05), (.15, .008)] if way > 0 else [(-.15, .008), (-.07, .05), (0, .075)]
    return made("crocs", *group(*[spin(fang, 7, (x, y, z)) for x, z in seats]), _paint((1, .98, .9), .25))


def piege_bas():
    """Mâchoire de la caisse piégée : 1 m de côté, langue pendante."""
    def case(p):
        c, corner, bump = _case(p, 0, .46)
        mouth = (p[:, 1] > .43) & (np.abs(p[:, 0]) < .46) & (np.abs(p[:, 2]) < .46)
        return np.where(mouth[:, None], v(.35, .03, .1), c), .35, np.where(corner, .5, 0), 0 * bump, np.where(mouth, 0, bump)
    lick = [((0, .45, -.25), (0, .5, .1), (0, .5, .42), (.02, .38, .58), (.05, .22, .6))]
    return bake("objet_piege_bas", [
        lambda: made("caisse", *boxes([((-.5, 0, -.5), (.5, .46, .5))], True), case),
        lambda: _teeth(.44, 1),
        lambda: limb("langue", [(lick[0], [.1, .12, .12, .1, .07])], _paint((1, .32, .45), .3), 9)])


def piege_haut():
    """Couvercle de la caisse piégée, yeux méchants vers +Z ; charnière en bas de la face -Z."""
    def case(p):
        x, y, z = p.T
        c, corner, bump = _case(p, 0, .5)
        front = z > .38
        c = np.where((front & (np.abs(x) < .34))[:, None], v(.6, .1, .5), c)
        c = _eyes(p, c, .16, .25, front, (.105, .13), (1.0, .62, .05))
        c = _brows(p, c, .16, .4, front, (.14, .02, .14))
        mouth = (y < .03) & (np.abs(x) < .46) & (np.abs(z) < .46)
        return np.where(mouth[:, None], v(.35, .03, .1), c), .35, np.where(corner, .5, 0), 0 * x, np.where(mouth | front & ~corner, 0, bump)
    return bake("objet_piege_haut", [
        lambda: made("couvercle", *boxes([((-.5, 0, -.5), (.5, .5, .5))], True), case),
        lambda: _teeth(.02, -1)])


def potion():
    """Fiole ronde de potion de croissance, 1 m, bouchon de liège."""
    def glass(p):
        x, y, z = p.T
        wave = .5 + .025 * np.sin(np.arctan2(x, z) * 3)
        juice = y < wave
        c = np.where(juice[:, None], mix(full((.1, .62, .18), p), full((.55, 1.0, .25), p), smoothstep(.02, .5, y)), v(.8, .95, .92))
        c = np.where((np.abs(y - wave) < .018)[:, None], v(.85, 1, .6), c)
        for bx, by, r in ((-.2, .2, .05), (.12, .13, .035), (.24, .3, .04), (-.05, .36, .03), (-.27, .38, .028)):
            c = np.where((np.hypot(x - bx, y - by) < r)[:, None], v(.85, 1, .55), c)
        front = np.abs(z) > .1  # Étiquette : une flèche vers le haut.
        tag = front & (np.hypot(x, (y - .29)) < .15)
        c = np.where(tag[:, None], v(1, .97, .86), c)
        head = front & (y > .29) & (np.abs(x) < .095 - (y - .29))
        stem = front & (y > .2) & (y <= .3) & (np.abs(x) < .036)
        c = np.where((head | stem)[:, None], v(.95, .2, .15), c)
        return c, .1, 0.0, np.where(juice & ~tag, .25, .05), 0 * x
    return bake("objet_potion", [
        lambda: made("fiole", *spin([(.0, .02), (.0, .2), (.08, .33), (.22, .4), (.36, .38), (.5, .28), (.6, .15), (.68, .115), (.78, .115), (.8, .15), (.85, .15), (.86, .02)], 20), glass),
        lambda: made("bouchon", *spin([(.84, .02), (.84, .095), (.98, .115), (1.0, .09), (1.0, .02)], 12), _paint((.72, .48, .26), .85))])


def tornade_corps():
    """Cœur de la tornade, 1 m de haut : un entonnoir gris-bleu au visage furieux, qui ne tourne pas."""
    def funnel(p):
        x, y, z = p.T
        a = np.arctan2(x, z)
        band = np.sin(y * 34 + a * 2)
        c = mix(full((.45, .56, .72), p), full((.82, .9, 1.0), p), smoothstep(-.3, .8, band))
        front = z > .02
        c = _eyes(p, c, .115, .72, front, (.085, .1), (1.0, .5, .08))
        c = _brows(p, c, .115, .845, front, (.12, .14, .28))
        c = _grin(p, c, .52, front, .13)
        return c, .7, 0.0, .1 + 0 * x, .008 * band
    return bake("objet_tornade_corps", [lambda: made("corps", *spin([(.0, .03), (.06, .07), (.2, .09), (.35, .14), (.5, .2), (.65, .27), (.8, .34), (.92, .37), (.98, .3), (1.0, .02)], 20), funnel)])


def tornade_vent():
    """Rubans de vent en hélice, évasés vers le haut : ils tournent autour du corps."""
    def gust(p):
        n = np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + p[:, 1] * 25)
        return mix(full((.62, .74, .9), p), full((1, 1, 1), p), smoothstep(-.5, .6, n)), .6, 0.0, .18 + 0 * n, 0 * n
    pieces = []
    for start in (0, np.pi):
        a = np.linspace(0, 2 * np.pi * 1.75, 29)
        k = a / a[-1]
        line = [((.17 + .42 * t ** 1.2) * np.cos(b + start), .06 + .88 * t, (.17 + .42 * t ** 1.2) * np.sin(b + start)) for t, b in zip(k, a)]
        pieces += [(line[i:i + 8], [.02 + .035 * i / 28, .02 + .035 * (i + 7) / 28]) for i in range(0, 28, 7)]
    return bake("objet_tornade_vent", [lambda: limb("rubans", pieces, gust, 6)])


def echange():
    """Deux flèches qui se poursuivent en rond, à plat, 1 m de large : elles tournent au-dessus des karts."""
    arcs, tips = [], []
    for k in range(2):
        a = np.linspace(.35, 2.35, 7) + k * np.pi
        arcs.append([(.36 * np.cos(b), .12, .36 * np.sin(b)) for b in a])
        b = a[-1]
        at, way = np.array(arcs[-1][-1]), np.array([-np.sin(b), 0, np.cos(b)])
        tips.append([tuple(at - way * .02), tuple(at + way * .12), tuple(at + way * .27)])

    def coat(p):
        a = np.mod(np.arctan2(p[:, 2], p[:, 0]) + .1, 2 * np.pi)
        return np.where((a < np.pi)[:, None], v(.1, .85, .8), v(1.0, .35, .6)), .25, 0.0, .15 + 0 * a, 0 * a
    return bake("objet_echange", [
        lambda: limb("fleches", [(line, [.085]) for line in arcs], coat, 10),
        lambda: limb("pointes", [(line, [.2, .11, .015]) for line in tips], coat, 10)])


def _ease(z, at, values):
    """Interpolation monotone, sans cassure : `at` croissant."""
    x, y = np.asarray(at, F), np.asarray(values, F)
    h, d = np.diff(x), np.diff(y) / np.diff(x)
    m = np.concatenate([d[:1], np.where(d[1:] * d[:-1] > 0, 2 * d[1:] * d[:-1] / np.where(np.abs(d[1:] + d[:-1]) < 1e-9, 1, d[1:] + d[:-1]), 0), d[-1:]])
    z = np.clip(z, x[0], x[-1])
    i = np.clip(np.searchsorted(x, z) - 1, 0, len(h) - 1)
    t = (z - x[i]) / h[i]
    return (y[i] * (1 + 2 * t) * (1 - t) ** 2 + m[i] * h[i] * t * (1 - t) ** 2 + y[i + 1] * t * t * (3 - 2 * t) + m[i + 1] * h[i] * t * t * (t - 1)).astype(F)


def _hull(table, stations, sides=22, square=2.3, start=True, end=True):
    """Coque le long de Z. `table` : [z, demi-largeur, sommet, hauteur du plus large, dessous] ; `stations` : boucles du maillage."""
    table = np.array(sorted(table), F)
    at = lambda z: [_ease(z, table[:, 0], table[:, k]) for k in range(1, 5)]

    def shape(p):
        w, top, mid, low = at(p[:, 2])
        h = np.where(p[:, 1] > mid, top - mid, mid - low)
        q = (np.abs(p[:, 0] / w) ** square + np.abs((p[:, 1] - mid) / h) ** square) ** (1 / square)
        off = np.maximum(np.maximum(table[0, 0] - p[:, 2], p[:, 2] - table[-1, 0]), 0)
        return ((q - 1) * np.minimum(w, h) + off).astype(F)
    turn = np.linspace(0, 2 * np.pi, sides, endpoint=False) + np.pi / sides
    c, s = np.cos(turn), np.sin(turn)
    loops = []
    for z in stations:
        w, top, mid, low = [float(k[0]) for k in at(np.array([z], F))]
        y = mid + np.where(s > 0, top - mid, mid - low) * np.sign(s) * np.abs(s) ** (2 / square)
        loops.append(np.stack([w * np.sign(c) * np.abs(c) ** (2 / square), y, np.full(sides, z)], -1))
    return shape, rings(loops, True, start, end, seam=sides * 3 // 4).on(shape, settle=False), at


def _blade(path, chords, thick, chord, sides=10):
    """Nageoire plate : ligne médiane, demi-cordes et demi-épaisseurs, sens de la corde."""
    q = V.curve(path, 3)
    k = np.linspace(0, 1, len(q))
    a, b = [np.interp(k, np.linspace(0, 1, len(r)), r).astype(F) for r in (chords, thick)]
    u = v(*chord) / np.linalg.norm(chord)
    ahead = np.gradient(q, axis=0)
    n = np.cross(ahead, u)
    n /= np.linalg.norm(n, axis=1)[:, None]

    def shape(p):
        _, t = V.along(q, p)
        c = np.stack([np.interp(t, k, q[:, i]) for i in range(3)], -1)
        side = np.stack([np.interp(t, k, n[:, i]) for i in range(3)], -1)
        aa, bb = np.interp(t, k, a), np.interp(t, k, b)
        return ((np.sqrt((((p - c) @ u) / aa) ** 2 + (((p - c) * side).sum(-1) / bb) ** 2) - 1) * bb).astype(F)
    w = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    loops = [q[i] + np.cos(w)[:, None] * u * a[i] + np.sin(w)[:, None] * n[i] * b[i] for i in range(len(q))]
    return thin(shape, .03), rings(loops, True, False, True).on(shape, settle=False)


def _teeth(name, seats, way):
    """Dents pointues : (pied, longueur, rayon), vers le bas ou le haut."""
    pairs = []
    for (x, y, z), long, r in seats:
        line = [(x, y, z), (x * .99, y + way * long * .55, z - .01), (x * .95, y + way * long, z + .01)]
        pairs.append(([v(*q) for q in line], [r, r * .72, .012]))
    return limb(name, pairs, _paint((1.0, .985, .92), .16, 0, .05), 6)


SHARK_BLUE, SHARK_DEEP, SHARK_MILK, SHARK_GUM = (.13, .47, .88), (.05, .24, .6), (.96, .97, .98), (.5, .05, .12)
SHARK = [(-2.27, .07, .93, .86, .81), (-2.23, .19, .99, .86, .755), (-2.12, .34, 1.06, .85, .7), (-1.93, .47, 1.14, .82, .665), (-1.65, .6, 1.23, .79, .645), (-1.35, .7, 1.29, .78, .635),
         (-1.05, .77, 1.3, .77, .63), (-.86, .795, 1.285, .75, .6), (-.72, .8, 1.265, .6, .12), (-.4, .8, 1.21, .57, .02), (.1, .74, 1.12, .55, .0), (.5, .63, 1.04, .56, .07), (.9, .48, .97, .6, .2),
         (1.3, .31, .9, .64, .37), (1.65, .18, .85, .68, .51), (1.95, .1, .83, .71, .6)]
SHARK_JAW = [(-1.98, .06, .56, .49, .43), (-1.94, .17, .585, .5, .37), (-1.82, .31, .595, .5, .3), (-1.6, .46, .6, .5, .22), (-1.3, .6, .6, .5, .15), (-.95, .71, .6, .48, .09), (-.62, .74, .56, .42, .08)]


def requin():
    """Requin de dessin animé, 4,6 m de long, nez vers -Z : il porte le pilote dans une bouée, deux fusées sanglées aux flancs. La mâchoire est à part."""
    shape, cage, at = _hull(SHARK, [-2.27, -2.24, -2.17, -2.05, -1.88, -1.65, -1.38, -1.1, -.88, -.8, -.72, -.55, -.25, .1, .45, .8, 1.12, 1.4, 1.68, 1.95])

    def hide(p):
        x, y, z = p.T
        w, top, mid, low = at(z)
        ax = np.abs(x)
        n = noise(p * 3.1)
        line = .52 + .1 * np.sin(z * 2.6 + .6) + .05 * n + .12 * smoothstep(.5, 1.7, z) + .25 * smoothstep(-.9, -1.3, z)
        c = mix(full(SHARK_BLUE, p), full(SHARK_DEEP, p), smoothstep(.55, 1.0, (y - mid) / np.maximum(top - mid, .01) + .12 * n))
        c = mix(c, full((.3, .66, 1.0), p), .55 * smoothstep(.2, .0, np.abs(y - line - .16)) * smoothstep(-1.0, -.6, z))
        c = mix(full(SHARK_MILK, p), c, smoothstep(-.03, .03, y - line))
        for sx, sy, sz, r in ((.42, 1.17, -.45, .085), (.56, 1.04, -.22, .055), (.3, 1.2, -.12, .05), (.5, .98, .3, .07), (.36, 1.0, .62, .05), (.2, 1.19, -1.62, .045), (.36, 1.13, -1.72, .035)):  # Taches claires.
            c = mix(c, full((.38, .7, 1.0), p), .8 * smoothstep(r, r * .7, np.sqrt((ax - sx) ** 2 + (y - sy) ** 2 + (z - sz) ** 2)))
        bow = z + .16 * (1 - ((y - .7) / .3) ** 2)
        gills = (ax > .45) & (np.abs(y - .7) < .25) & (np.abs(np.mod((bow + .28) / .15 + .5, 1) - .5) < .13) & (np.abs(bow + .13) < .21)
        c = np.where(gills[:, None], v(.02, .1, .32), c)
        nose = np.sqrt((ax - .17) ** 2 + (y - 1.0) ** 2 * .6 + (z + 2.09) ** 2)
        c = np.where((nose < .042)[:, None], v(.02, .08, .25), c)
        inside = (z < -.7) & (y < low + np.where(z < -.84, .055, .9)) & (y < .66 + .1 * (z < -2.05)) & (ax < .87 * w)
        lip = (z < -.84) & (np.abs(y - low - .062) < .014)
        c = np.where(lip[:, None], v(.02, .1, .32), c)
        c = np.where(inside[:, None], mix(full(SHARK_GUM, p), full((.13, .01, .04), p), smoothstep(-1.5, -.8, z)), c)
        # Sparadrap sur le crâne.
        a, b = (x - .24) * .8 + (z + .92) * .6, -(x - .24) * .6 + (z + .92) * .8
        tape = (np.maximum(np.abs(a) - .15, 0) ** 2 + np.maximum(np.abs(b) - .035, 0) ** 2 < .035 ** 2) & (y > 1.1)
        c = np.where(tape[:, None], np.where((np.abs(a) < .055)[:, None], v(1, .93, .82), v(.96, .7, .48)), c)
        return c, np.where(inside, .3, .22), 0.0, 0 * x, np.where(gills, -.022, 0) + np.where(tape, .012, 0) + np.where(nose < .042, -.015, 0)

    def fin(p):
        edge = smoothstep(.1, .8, noise(p * 2.3) + .5)
        far = np.maximum(np.abs(p[:, 0]) - .9, p[:, 1] - 1.2)
        return mix(full(SHARK_BLUE, p), full(SHARK_DEEP, p), smoothstep(-.1, .35, far) * (.7 + .3 * edge)), .25, 0.0, 0 * p[:, 0], 0 * p[:, 0]
    fins = [_blade([(0, .9, .92), (0, 1.25, 1.08), (0, 1.52, 1.32), (0, 1.62, 1.5)], [.34, .25, .13, .04], [.1, .07, .04, .015], (0, 0, 1)),
            _blade([(0, .7, 1.8), (0, .98, 2.0), (0, 1.27, 2.26), (0, 1.47, 2.5)], [.2, .19, .12, .03], [.09, .06, .035, .012], (0, -.25, 1)),
            _blade([(0, .72, 1.8), (0, .5, 1.96), (0, .3, 2.13), (0, .16, 2.3)], [.19, .16, .1, .03], [.085, .055, .035, .012], (0, .25, 1))]
    fins += [_blade([(s * .6, .42, -.32), (s * .95, .34, -.12), (s * 1.28, .3, .16), (s * 1.5, .32, .42)], [.32, .27, .17, .04], [.1, .075, .045, .015], (0, 0, 1)) for s in (-1, 1)]

    def eye(p):
        s = np.sign(p[:, 0])
        q = (p - np.stack([s * .54, 0 * s + .97, 0 * s - 1.36], -1)) / .245
        out = q * np.stack([s, 0 * s + 1, 0 * s + 1], -1)
        look = v(.52, .1, -.85) / np.linalg.norm((.52, .1, -.85))
        across = v(.85, 0, .52)  # Vers la tempe.
        far = np.arccos(np.clip(out @ look / V.length(out), -1, 1))
        c = full((1, 1, .98), p)
        c = np.where((far < .56)[:, None], v(.75, .22, .0), c)
        c = np.where((far < .5)[:, None], mix(full((1.0, .8, .15), p), full((1.0, .45, .03), p), smoothstep(-.4, .5, out[:, 1])), c)
        c = np.where((far < .27)[:, None], v(.03, .02, .05), c)
        shine = np.hypot(out @ across - .05 - .1, out[:, 1] - .36)
        c = np.where((shine < .12)[:, None], v(1, 1, 1), c)
        lid = out[:, 1] - .36 - .5 * (out @ across)  # Paupière qui tombe vers le nez : il a l'air féroce.
        back = far > 1.45
        c = np.where((lid > -.07)[:, None], v(.02, .08, .28), c)
        c = np.where(((lid > 0) | back)[:, None], mix(full(SHARK_BLUE, p), full(SHARK_DEEP, p), smoothstep(.5, 1, out[:, 1])), c)
        return c, np.where((lid > 0) | back, .25, .06), 0.0, 0 * far, .02 * smoothstep(0, .1, lid)

    def belt(p):
        x, y, z = p.T
        c = np.where((np.abs(np.abs(z - .78) - .055) < .012)[:, None], v(1, .93, .8), v(.93, .2, .1))
        buckle = (np.abs(x) < .1) & (y > .8)
        c = np.where(buckle[:, None], np.where(((np.abs(x) < .06) & (np.abs(z - .78) < .045))[:, None], v(.4, .06, .04), v(*GOLD_)), c)
        return c, .45, np.where(buckle, .6, 0), 0 * x, 0 * x
    strap = []
    for z, more in ((.68, -.02), (.69, .03), (.87, .03), (.88, -.02)):
        w, top, mid, low = [float(k[0]) for k in at(np.array([z], F))]
        turn = np.linspace(0, 2 * np.pi, 22, endpoint=False) + np.pi / 22
        co, si = np.cos(turn), np.sin(turn)
        strap.append(np.stack([(w + more) * np.sign(co) * np.abs(co) ** (2 / 2.3), mid + np.where(si > 0, top - mid + more, mid - low + more) * np.sign(si) * np.abs(si) ** (2 / 2.3), np.full(22, z)], -1))
    band = thin(lambda p: np.maximum(shape(p) - .03, np.abs(p[:, 2] - .78) - .1), .03)

    def rocket(p):
        z = p[:, 2]
        c = np.where((z < .62)[:, None], v(.93, .2, .1), v(.97, .96, .93))
        c = np.where((np.abs(z - .68) < .03)[:, None], v(*GOLD_), c)
        c = np.where((z > 1.16)[:, None], v(.3, .32, .4), c)
        c = np.where((z > 1.31)[:, None], v(.12, .06, .05), c)
        return c, np.where(z > 1.16, .35, .25), np.where((z > 1.16) | (np.abs(z - .68) < .03), .6, 0), 0 * z, 0 * z
    tubes_ = []
    for s in (-1, 1):
        c = v(s * .66, .6, 0)
        profile = [(.32, .02), (.36, .075), (.46, .13), (.6, .155), (.64, .165), (.72, .165), (.74, .155), (1.12, .15), (1.17, .11), (1.2, .115), (1.33, .165), (1.32, .13), (1.24, .06)]
        solid = lambda p, c=c: _spindle(p - c, profile)
        tubes_.append((solid, lathe(c, (0, 0, 1), profile, 14, True, True).on(solid, settle=False)))

    def buoy(p):
        a = np.arctan2(p[:, 0], p[:, 2] - .28)
        red = np.mod(a / (np.pi / 2) + .25, 1) < .5
        rim = np.abs(np.abs(np.mod(a / (np.pi / 2) + .25, .5) - .25) - .25) < .016
        c = np.where(red[:, None], v(.95, .16, .1), v(1, .97, .9))
        return np.where(rim[:, None], v(*GOLD_), c), .3, 0.0, .04 + 0 * a, .008 * rim
    floats = thin(V.ring((0, 1.1, .28), (0, 1, -.16), .43, .125), .1)
    eyes = [blob((s * .54, .97, -1.36), (.245,) * 3, 6) for s in (-1, 1)]
    row = lambda z: (float(at(np.array([z], F))[0][0]) * .9, float(at(np.array([z], F))[3][0]) + .03)
    seats = [((s * row(z)[0], row(z)[1], z), long, .08 + .1 * (long - .1)) for s in (-1, 1) for z, long in ((-1.0, .1), (-1.18, .15), (-1.38, .13), (-1.58, .2), (-1.78, .16), (-1.97, .22))]
    seats += [((s * .11, .765, -2.12), .13, .075) for s in (-1, 1)]
    return bake("objet_requin", [
        lambda: made("corps", thin(shape, .3), cage, hide, density=1.2),
        lambda: made("nageoires", *group(*fins), fin),
        lambda: made("yeux", *group(*eyes), eye, density=1.7),
        lambda: _teeth("dents", seats, -1),
        lambda: made("sangle", band, rings(strap, seam=16).on(band, settle=False), belt),
        lambda: made("fusees", *group(*tubes_), rocket),
        lambda: made("bouee", floats, torus((0, 1.1, .28), (0, 1, -.16), .43, .125, 22, 9).on(floats, settle=False), buoy)], 1024)


def _spindle(p, profile):
    """Révolution autour de Z, le profil pouvant rentrer sur lui-même."""
    q = np.stack([length(p[:, :2]), p[:, 2]], -1)
    line = np.array([(r, h) for h, r in profile], F)
    best, sign = np.full(len(q), 1e9, F), np.ones(len(q), F)
    for a, b in zip(line[:-1], line[1:]):
        e = b - a
        t = np.clip((q - a) @ e / (e @ e), 0, 1)
        off = q - a - t[:, None] * e
        d = length(off)
        closer = d < best
        best = np.where(closer, d, best)
        sign = np.where(closer, np.where(off @ v(e[1], -e[0]) > 0, 1, -1), sign)
    return (best * sign).astype(F)


def requin_machoire():
    """Mâchoire du requin, dans le même repère : elle tourne autour de (0, 0,45, -0,72)."""
    shape, cage, at = _hull(SHARK_JAW, [-1.98, -1.95, -1.88, -1.75, -1.55, -1.3, -1.0, -.78, -.62], 20, 2.4)

    def flesh(p):
        x, y, z = p.T
        w, top, mid, low = at(z)
        inside = (y > mid + .035) & (np.abs(x) < .85 * w) & (z > -1.92)
        lip = (np.abs(y - mid - .035) < .013) & ~inside
        c = mix(full((.8, .87, .95), p), full(SHARK_MILK, p), smoothstep(low + .02, mid, y))
        c = np.where(lip[:, None], v(.35, .45, .6), c)
        return np.where(inside[:, None], mix(full(SHARK_GUM, p), full((.13, .01, .04), p), smoothstep(-1.4, -.8, z)), c), .28, 0.0, 0 * x, 0 * x

    def lick(p):
        groove = np.abs(p[:, 0]) < .014
        return np.where(groove[:, None], v(.75, .18, .28), mix(full((.86, .25, .35), p), full((1.0, .45, .52), p), smoothstep(-1.0, -1.6, p[:, 2]))), .22, 0.0, 0 * p[:, 0], np.where(groove, -.01, 0)
    row = lambda z: (float(at(np.array([z], F))[0][0]) * .88, float(at(np.array([z], F))[1][0]) - .04)
    seats = [((s * row(z)[0], row(z)[1], z), long, .072 + .1 * (long - .1)) for s in (-1, 1) for z, long in ((-1.09, .1), (-1.28, .14), (-1.48, .12), (-1.68, .17), (-1.85, .13))]
    seats += [((s * .09, .53, -1.92), .12, .06) for s in (-1, 1)]
    return bake("objet_requin_machoire", [
        lambda: made("machoire", thin(shape, .12), cage, flesh),
        lambda: made("langue", *blob((0, .58, -1.2), (.3, .085, .48), 5), lick),
        lambda: _teeth("dents", seats, 1)], 512)


def enclume():
    """Enclume de dessin animé, 1 m de haut, « 1 T » sur ses flancs."""
    def iron_(p):
        x, y, z = p.T
        n = noise(p * 6)
        c = mix(full((.17, .19, .27), p), full((.36, .4, .52), p), smoothstep(.1, 1.0, y + .15 * n))
        c = mix(c, full((.72, .78, .9), p), .8 * smoothstep(.95, .99, y))
        flank = (np.abs(z) > .2) & (y > .62) & (y < .92)
        one = flank & (np.abs(x * np.sign(z) + .13) < .032)
        tee = flank & ((np.abs(x * np.sign(z) - .1) < .032) | ((y > .85) & (np.abs(x * np.sign(z) - .1) < .11)))
        c = np.where((one | tee)[:, None], v(1.0, .82, .2), c)
        return c, .38, .35, 0 * x, .006 * n
    return bake("objet_enclume", [
        lambda: made("bloc", *boxes([((-.5, .58, -.26), (.42, 1.0, .26)), ((-.2, .22, -.17), (.2, .62, .17)), ((-.42, 0, -.3), (.42, .25, .3))], True), iron_),
        lambda: limb("corne", [([(.36, .84, 0), (.65, .86, 0), (.92, .92, 0)], [.17, .12, .025])], iron_, 10)])


def poussins():
    """Trois poussins qui tournent en rond au-dessus d'un pilote sonné, 1,1 m de large."""
    seats = [(a, np.array([.45 * np.sin(a), 0, .45 * np.cos(a)])) for a in np.arange(3) * 2 * np.pi / 3]

    def chick(a, at):
        out, way = at / .45, np.array([np.cos(a), 0, -np.sin(a)])

        def down(p):
            q = p - at
            ahead, wide, y = q @ way, q @ out, p[:, 1]
            c = mix(full((1.0, .68, .08), p), full((1.0, .92, .3), p), smoothstep(.02, .3, y))
            for s in (-1, 1):
                e = np.hypot(wide - s * .065, y - .24)
                c = np.where(((ahead > .05) & (e < .042))[:, None], v(.06, .04, .06), c)
                c = np.where(((ahead > .05) & (np.hypot(wide - s * .065 + .012, y - .255) < .013))[:, None], v(1, 1, 1), c)
            return c, .7, 0.0, .1 + 0 * y, 0 * y
        return down
    birds = [lambda a=a, at=at, i=i: made("poussin%d" % i, *blob(tuple(at + [0, .17, 0]), (.155, .165, .155), 4), chick(a, at)) for i, (a, at) in enumerate(seats)]
    beaks, wings = [], []
    for a, at in seats:
        way, out = np.array([np.cos(a), 0, -np.sin(a)]), at / .45
        beaks.append(([tuple(at + way * .13 + [0, .19, 0]), tuple(at + way * .24 + [0, .175, 0])], [.05, .008]))
        wings += [([tuple(at + out * s * .12 + [0, .18, 0]), tuple(at + out * s * .25 - way * .06 + [0, .27, 0])], [.055, .02]) for s in (-1, 1)]
    return bake("objet_poussins", birds + [
        lambda: limb("becs", beaks, _paint((1.0, .4, .05), .4), 6),
        lambda: limb("ailes", wings, _paint((1.0, .6, .05), .7), 6)])


def piment():
    """Piment rouge hilare, 1 m avec sa queue."""
    def skin(p):
        x, y, z = p.T
        c = mix(full((.62, .02, .04), p), full((1.0, .16, .06), p), smoothstep(.02, .75, y + .5 * np.abs(x)))
        c = mix(c, full((1.0, .5, .1), p), .7 * smoothstep(.2, .02, y))
        front = np.abs(z) > .05
        c = _eyes(p, c, .082, .67, front, (.058, .078), (1.0, .75, .1))
        c = _brows(p, c, .085, .775, front, (.35, .0, .03))
        c = _grin(p, c, .5, front, .125)
        return c, .16, 0.0, .06 + 0 * x, 0 * x
    return bake("objet_piment", [
        lambda: limb("corps", [([(0, .9, 0), (0, .76, 0), (0, .58, 0), (.015, .4, 0), (.06, .23, 0), (.16, .09, 0), (.3, .05, 0)], [.1, .2, .215, .185, .13, .07, .012])], skin, 16),
        lambda: limb("queue", [([(0, .84, 0), (0, .93, 0), (-.03, 1.0, 0), (-.11, 1.06, 0)], [.13, .06, .04, .05])], _paint((.2, .62, .12), .45), 9)])


def boule_neige():
    """Boule de neige grognon, 1 m de diamètre, brindilles et carotte prises dedans."""
    def snow(p):
        x, y, z = p.T
        n = noise(p * 4) + .5 * noise(p * 11)
        lump = np.sin(9 * x + 2 * n) * np.sin(8 * y + 1) * np.sin(9 * z + 2)  # Paquets de neige tassée, creux bleutés.
        c = mix(full((.2, .45, .85), p), full((.6, .8, 1.0), p), smoothstep(-.6, .0, n + lump))
        c = mix(c, full((.93, .97, 1.0), p), smoothstep(.0, .45, n + lump))
        front = np.abs(z) > .15
        c = _eyes(p, c, .15, .62, front, (.085, .11), (.15, .6, 1.0))
        c = _brows(p, c, .15, .76, front, (.1, .16, .4))
        c = _grin(p, c, .36, front, .19)
        return c, .95, 0.0, 0 * x, .03 * n + .02 * lump
    twigs = [([(.4, .6, .05), (.6, .72, .08), (.72, .86, .06)], [.035, .028, .012]), ([(.59, .71, .08), (.72, .7, .14)], [.022, .01]),
             ([(-.42, .42, -.06), (-.6, .34, -.1), (-.74, .4, -.14)], [.035, .028, .012])]
    return bake("objet_boule_neige", [
        lambda: made("boule", *blob((0, .5, 0), (.5, .5, .5), 7), snow),
        lambda: limb("brindilles", twigs, _paint((.42, .24, .12), .9), 5),
        lambda: limb("carotte", [([(.1, .93, .1), (.16, 1.08, .16), (.22, 1.22, .22)], [.075, .05, .01])], _paint((1.0, .45, .08), .5), 8)])


def sablier():
    """Sablier ensommeillé, 1 m : socles dorés, quatre colonnes, sable qui coule."""
    def glass(p):
        x, y, z = p.T
        r = np.hypot(x, z)
        sand = (y < .27) | ((y > .5) & (y < .74)) | ((r < .075) & (y < .6))
        grain = noise(p * 40)
        c = np.where(sand[:, None], mix(full((.98, .66, .2), p), full((1.0, .86, .42), p), smoothstep(-.4, .5, grain)), v(.72, .93, 1.0))
        front = np.abs(z) > .08
        for s in (-1, 1):  # Paupières lourdes.
            e = np.hypot((x - s * .095) / .07, (y - .72) / .085)
            c = np.where((front & (e < 1.12))[:, None], v(.2, .1, .22), c)
            c = np.where((front & (e < .95))[:, None], np.where((y > .72)[:, None], v(.78, .5, .95), v(1, 1, 1)), c)
            c = np.where((front & (np.hypot((x - s * .095) / .035, (y - .695) / .04) < 1) & (y < .72))[:, None], v(.08, .04, .12), c)
        yawn = np.hypot(x / .04, (y - .585) / .035)
        c = np.where((front & (yawn < 1))[:, None], v(.35, .06, .16), c)
        return c, .12, 0.0, np.where(sand, .12, .05), 0 * x
    posts = [[(r * np.cos(a), .06, r * np.sin(a)), (r * np.cos(a), .94, r * np.sin(a))] for r in (.34,) for a in np.arange(4) * np.pi / 2 + np.pi / 4]
    gold = _paint(GOLD_, .28, .35)
    return bake("objet_sablier", [
        lambda: made("verre", *spin([(.1, .02), (.1, .24), (.2, .29), (.33, .26), (.44, .12), (.5, .075), (.56, .12), (.67, .27), (.8, .29), (.9, .24), (.9, .02)], 18), glass),
        lambda: made("socle", *spin([(.0, .02), (.0, .4), (.03, .43), (.09, .43), (.12, .38), (.12, .02)], 18), gold),
        lambda: made("chapeau", *spin([(.88, .02), (.88, .38), (.91, .43), (.97, .43), (1.0, .4), (1.0, .02)], 18), gold),
        lambda: made("colonnes", *tubes(posts, .032, 6), _paint((.55, .25, .75), .4))])


MODELS = {"objet_" + f.__name__: f for f in (petard, aimant, nuage, revenant, boomerang, ressort, poulpe, piege_bas, piege_haut,
                                             potion, tornade_corps, tornade_vent, echange, requin, requin_machoire, enclume, poussins,
                                             piment, boule_neige, sablier)}

if __name__ == "__main__":
    studio.run(MODELS[sys.argv[-1]]())
