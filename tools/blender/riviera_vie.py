"""Riviera, la vie : oiseaux, dauphin, passants, pêcheur, chat, linge ; et des variantes d'arbres, de murets et de maisons contre la répétition.
Les mouvements sont dans tracks/sculpt.gdshaderinc : hanches des passants à 0,78 m, épaules à 1,24 m, bras au-delà de 0,2 m de l'axe,
ailes le long de X, fil à linge à 2,6 m entre deux poteaux à 3 m de l'axe."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

WHITE, BLOOM = (.97, .95, .9), (.93, .1, .46)
TAN, BROWN = (.9, .66, .5), (.66, .45, .32)


def plain(p, c, rough=.8, h=0.0):
    c = np.broadcast_to(np.asarray(c, F), (len(p), 3)) * (.86 + .22 * fbm(p * 3.0))[:, None]
    return c, rough, 0.0, 0.0, h + .004 * noise(p * 14)


def zones(base, *pairs):
    """Couleurs par zones, la dernière l'emporte."""
    def f(p):
        c = full(base, p)
        for where, colour in pairs:
            c = np.where(where(p)[:, None], v(*colour), c)
        return plain(p, c)
    return f


# --- Bêtes
def mouette():
    """Ailes ouvertes, 1,5 m d'envergure. Origine au centre."""
    M.SCALE = 4.0
    wing = lambda s: [[(s * x, .02 + .07 * np.sin(min(x / .75, 1) * 2.6), z0 + .02), (s * x, .035 + .07 * np.sin(min(x / .75, 1) * 2.6), (z0 + z1) / 2), (s * x, .02 + .07 * np.sin(min(x / .75, 1) * 2.6), z1)]
            for x, z0, z1 in ((.05, -.14, .13), (.3, -.18, .1), (.54, -.12, .09), (.78, .04, .1))]
    tail = [[(-.05, .01, .2), (.05, .01, .2)], [(-.11, .02, .42), (.11, .02, .42)]]
    return bake("mouette", [
        lambda: limb("corps", [([(0, 0, .3), (0, .01, .12), (0, 0, -.1), (0, .05, -.27), (0, .05, -.36)], [.03, .1, .11, .075, .05])], zones(WHITE, (lambda p: (p[:, 2] < -.3) & (np.hypot(np.abs(p[:, 0]) - .05, p[:, 1] - .07) < .022), (.05, .05, .06))), 6),
        lambda: limb("bec", [([(0, .04, -.36), (0, .03, -.43), (0, .0, -.47)], [.03, .012])], lambda p: plain(p, (1, .62, .1), .5), 4),
        lambda: made("ailes", *skin([wing(1), wing(-1)], .012), zones((.66, .71, .77), (lambda p: np.abs(p[:, 0]) > .62, (.12, .13, .15)), (lambda p: p[:, 2] > .08, WHITE))),
        lambda: made("queue", *skin([tail], .012), lambda p: plain(p, WHITE))], 256)


def pigeon():
    """Ailes ouvertes ; le jeu les replie au sol. Pattes à l'origine."""
    M.SCALE = 2.0
    wing = lambda s: [[(s * x, .2, z0), (s * x, .2, z1)] for x, z0, z1 in ((.06, -.12, .1), (.22, -.14, .08), (.42, -.02, .08))]
    tail = [[(-.04, .17, .12), (.04, .17, .12)], [(-.07, .14, .3), (.07, .14, .3)]]

    def plumage(p):
        neck = (p[:, 1] > .2) & (p[:, 1] < .28) & (p[:, 2] < -.06)
        c = np.where(neck[:, None], mix(full((.12, .4, .32), p), full((.42, .2, .46), p), noise(p * 30)), v(.5, .55, .63))
        eye = np.hypot(p[:, 1] - .325, p[:, 2] + .165) < .012
        return plain(p, np.where(eye[:, None], v(.9, .4, .1), c), .6)
    return bake("pigeon", [
        lambda: limb("corps", [([(0, .16, .16), (0, .16, .05), (0, .18, -.06), (0, .26, -.13), (0, .33, -.15)], [.03, .085, .09, .055, .045])], plumage, 6),
        lambda: limb("bec", [([(0, .325, -.18), (0, .315, -.22), (0, .3, -.24)], [.015, .006])], lambda p: plain(p, (.25, .2, .2), .5), 4),
        lambda: limb("pattes", [([(s * .035, .11, 0), (s * .035, .05, 0), (s * .035, 0, -.02)], [.012, .014]) for s in (-1, 1)], lambda p: plain(p, (.85, .3, .25)), 4),
        lambda: made("ailes", *skin([wing(1), wing(-1)], .01), zones((.62, .66, .73), (lambda p: np.abs(np.abs(p[:, 0]) - .2) < .035, (.16, .17, .2)), (lambda p: np.abs(p[:, 0]) > .36, (.3, .32, .37)))),
        lambda: made("queue", *skin([tail], .01), lambda p: plain(p, (.35, .38, .44)))], 256)


def dauphin():
    """2,6 m, le nez vers -Z, origine au milieu du corps."""
    M.SCALE = 8.0
    fins = [[[(0, .26, -.1), (0, .27, .3)], [(0, .5, .18), (0, .47, .36)], [(0, .66, .42), (0, .63, .46)]]]
    for s in (-1, 1):
        fins.append([[(s * .2, -.12, -.55), (s * .22, -.12, -.25)], [(s * .42, -.27, -.3), (s * .42, -.27, -.12)], [(s * .56, -.36, -.06), (s * .56, -.36, -.0)]])
        fins.append([[(0, .03, 1.12), (0, .03, 1.38)], [(s * .24, .04, 1.28), (s * .24, .04, 1.45)], [(s * .46, .05, 1.52), (s * .46, .05, 1.56)]])

    def hide(p):
        side = p[:, 1] + .1 * np.sin(p[:, 2] * 3)
        c = mix(full((.88, .91, .93), p), full((.42, .55, .66), p), smoothstep(-.14, -.05, side))
        c = mix(c, full((.2, .31, .43), p), smoothstep(.04, .16, side))
        eye = np.hypot(p[:, 1] - .0, p[:, 2] + .86) < .035
        smile = (np.abs(p[:, 1] + .055 + .03 * np.sin((p[:, 2] + 1.3) * 5)) < .01) & (p[:, 2] < -.9)
        c = np.where((eye | smile)[:, None], v(.05, .07, .1), c)
        return c, .22, 0.0, 0.0, .003 * noise(p * 6)
    return bake("dauphin", [
        lambda: limb("corps", [([(0, .03, 1.3), (0, .02, 1.0), (0, .02, .5), (0, 0, 0), (0, 0, -.45), (0, 0, -.85), (0, -.03, -1.03)], [.05, .1, .22, .29, .28, .2, .1]),
            ([(0, -.05, -.95), (0, -.06, -1.12), (0, -.06, -1.28)], [.085, .065, .04])], hide, 9),
        lambda: made("nageoires", *skin(fins, .025), lambda p: plain(p, (.22, .33, .45), .3))], 512)


def chat():
    """Chat roux assis, la queue sur le côté."""
    M.SCALE = 2.0
    ears = [[[(s * .02, .5, -.12), (s * .1, .48, -.12)], [(s * .075, .6, -.12), (s * .08, .6, -.12)]] for s in (-1, 1)]

    def fur(p):
        c = mix(full((.93, .56, .22), p), full((.68, .32, .1), p), smoothstep(.1, .5, np.sin(p[:, 1] * 42 + 2 * noise(p * 6)) * (p[:, 2] > -.1)))
        c = np.where(((p[:, 1] < .06) | ((p[:, 2] < -.12) & (p[:, 1] < .42) & (np.abs(p[:, 0]) < .07)))[:, None], v(.97, .93, .86), c)
        front = p[:, 2] < -.17
        c = np.where((front & (np.hypot(np.abs(p[:, 0]) - .05, p[:, 1] - .45) < .02))[:, None], v(.1, .28, .1), c)
        return np.where((front & (np.hypot(p[:, 0], p[:, 1] - .41) < .014))[:, None], v(.8, .35, .35), c), .95, 0.0, 0.0, .01 * noise(p * 30)
    return bake("chat", [
        lambda: limb("corps", [([(0, .03, .08), (0, .14, .07), (0, .28, -.01), (0, .38, -.06)], [.13, .15, .11, .07])], fur, 8),
        lambda: made("tete", *spin([(.34, .05), (.38, .1), (.46, .125), (.53, .09), (.55, .02)], 8, (0, 0, -.1)), fur),
        lambda: limb("pattes", [([(s * .06, .24, -.08), (s * .06, .1, -.13), (s * .06, .02, -.15)], [.04, .032]) for s in (-1, 1)] + [([(.1, .05, .16), (.24, .05, .2), (.34, .1, .12), (.36, .2, .08)], [.035, .03, .022])], fur, 5),
        lambda: made("oreilles", *skin(ears, .012), lambda p: plain(p, (.8, .42, .16)))], 256)


# --- Gens
def _face(skin, hair, long=False):
    def f(p):
        x, y, z = p.T
        front = z < -.1
        c = full(skin, p)
        nape = (z > .02 + .35 * (1.52 - y)) | (y > 1.66)
        c = np.where(nape[:, None], full(hair, p) * (.8 + .5 * noise(p * v(30, 3, 30)))[:, None], c)
        c = np.where((front & (np.hypot((np.abs(x) - .08) * 1.3, y - 1.56) < .03))[:, None], v(.06, .04, .04), c)
        c = np.where((front & (np.abs(y - 1.445 - x * x * 2) < .016) & (np.abs(x) < .075))[:, None], v(.6, .18, .15), c)
        return c, .6, 0.0, 0.0, .004 * noise(p * 12)
    return f


HEAD = [(1.3, .08), (1.38, .15), (1.52, .2), (1.66, .17), (1.74, .05)]


def _arms(skin, sleeve, cut, bent=False):
    ends = [(.3, 1.22, 0), (.36, .98, .0), (.37, .74, -.05)]
    lines = [([(s * x, y, z) for x, y, z in ends], [.065, .055, .045]) for s in (-1, 1)]
    return lambda: limb("bras", lines, zones(skin, (lambda p: p[:, 1] > cut, sleeve)), 5)


def _legs(cloth_, shoe, thick=.09, top=.8, skin=None, cut=0.0):
    lines = [([(s * .12, top, 0), (s * .12, .42, 0), (s * .12, .06, 0)], [thick, thick * .8, thick * .7]) for s in (-1, 1)]
    feet = [([(s * .12, .06, .05), (s * .12, .055, -.05), (s * .12, .045, -.17)], [.07, .07, .05]) for s in (-1, 1)]
    return [lambda: limb("jambes", lines, zones(cloth_, (lambda p: p[:, 1] < cut, skin or cloth_)), 6), lambda: limb("souliers", feet, lambda p: plain(p, shoe, .6), 5)]


def _shirt(stripes):
    def f(p):
        c = full(WHITE, p) * (.82 + .2 * fbm(p * 6))[:, None]
        if stripes:
            c = np.where((np.mod(p[:, 1] / .1, 1) < .4)[:, None], v(.16, .24, .42), c)
        return c, .92, 0.0, 0.0, .012 * noise(p * 9)
    return f


def passante():
    """Robe d'été, capeline et panier. La robe et le ruban prennent la teinte du jeu."""
    def dress(p):
        dots = cells(p * v(1, 1, 1), .13)[0] < .2
        fold = np.sin(np.arctan2(p[:, 0], p[:, 2]) * 11) * smoothstep(1.0, .5, p[:, 1])
        c = np.where(dots[:, None], v(1, .98, .93), v(.86, .84, .82)) * (.9 + .1 * fold)[:, None]
        return c, .92, 0.0, 0.0, .015 * fold
    plaid = lambda p: (cells(p, .13)[0] >= .2).astype(F)
    straw = lambda p: (np.where((np.abs(p[:, 1] - 1.7) < .025)[:, None], v(.85, .2, .16), v(.95, .82, .54)) * (.8 + .25 * np.abs(np.sin(p[:, 1] * 150)))[:, None], .95, 0.0, 0.0, .004 * np.sin(p[:, 1] * 150))
    basket = [(.42, .08), (.5, .13), (.64, .15)]
    return bake("passante", [
        lambda: made("robe", *spin([(.44, .34), (.62, .28), (.88, .19), (1.02, .175), (1.2, .21), (1.31, .1)], 10), dress, plaid),
        *_legs(TAN, (.8, .3, .2), .07, .6),
        _arms(TAN, TAN, 9),
        lambda: made("tete", *spin(HEAD, 8), _face(TAN, (.32, .16, .08)), density=1.5),
        lambda: made("chapeau", *spin([(1.64, .4), (1.67, .4), (1.7, .2), (1.8, .17), (1.84, .04)], 12, start=True), straw),
        lambda: made("panier", *spin(basket, 8, (.54, 0, -.06), start=True, end=True), lambda p: (full((.74, .52, .28), p) * (.7 + .4 * np.abs(np.sin(p[:, 1] * 70)))[:, None], .95, 0.0, 0.0, .01 * np.sin(p[:, 1] * 70))),
        lambda: fruits("citrons", [(.49, .68, -.1), (.59, .69, -.05), (.52, .7, .02)], .065, lemon)], 512)


def passant():
    """Chemise teintée par le jeu, pantalon clair, canotier."""
    return bake("passant", [
        lambda: made("chemise", *spin([(.74, .2), (.8, .215), (1.0, .2), (1.2, .24), (1.31, .1)], 9), _shirt(False), lambda p: (np.abs(p[:, 0]) > .02).astype(F)),
        *_legs((.88, .82, .7), (.42, .26, .16)),
        _arms(BROWN, WHITE, 1.02),
        lambda: made("tete", *spin(HEAD, 8), _face(BROWN, (.12, .08, .06)), density=1.5),
        lambda: made("canotier", *spin([(1.66, .29), (1.685, .29), (1.69, .185), (1.8, .18), (1.81, .02)], 12, start=True), zones((.96, .87, .62), (lambda p: np.abs(p[:, 1] - 1.725) < .03, (.12, .2, .42))))], 512)


def pecheur():
    """Assis au bord d'un ponton, les jambes dans le vide, sa ligne à l'eau, vers -Z. Origine sur le tablier."""
    M.SCALE = 8.0
    legs = [([(s * .12, .14, .1), (s * .13, .15, -.3), (s * .13, -.2, -.38), (s * .13, -.42, -.4)], [.1, .09, .07]) for s in (-1, 1)]
    arms = [([(s * .24, .62, 0), (s * .3, .42, -.16), (s * .1, .38, -.4)], [.065, .055, .045]) for s in (-1, 1)]
    shift = lambda p: p + v(0, .66, 0)
    return bake("pecheur", [
        lambda: made("mariniere", *spin([(.08, .22), (.2, .23), (.4, .21), (.6, .23), (.7, .1)], 9), lambda p: _shirt(True)(p)),
        lambda: limb("jambes", legs, zones((.2, .33, .5), (lambda p: p[:, 1] < -.2, BROWN)), 6),
        lambda: limb("bras", arms, zones(BROWN, (lambda p: p[:, 1] > .45, WHITE)), 5),
        lambda: made("tete", *spin([(y - .66, r) for y, r in HEAD], 8), lambda p: _face(BROWN, (.75, .74, .72))(shift(p)), density=1.5),
        lambda: made("casquette", *spin([(.95, .215), (1.02, .21), (1.1, .15), (1.13, .02)], 9, start=True), lambda p: plain(p, (.13, .2, .36))),
        lambda: made("canne", *tubes([[(0, .36, -.36), (0, 1.1, -1.7), (0, 1.55, -3.1)]], .025, 4), lambda p: plain(p, (.62, .44, .22))),
        lambda: made("fil", *tubes([[(0, 1.55, -3.1), (0, .1, -3.2), (0, -1.9, -3.22)]], .02, 3), lambda p: plain(p, WHITE), density=.5),
        lambda: made("seau", *spin([(0, .13), (.05, .14), (.28, .18)], 8, (.62, 0, .1), end=True), lambda p: plain(p, (.2, .48, .55), .4))], 512)


# --- Linge
def linge():
    """Corde de 6 m entre deux poteaux : draps, chemise, serviettes."""
    pieces = [(-2.55, 1.35, 1.35, (.97, .96, .93)), (-1.1, .62, .8, (.9, .28, .2)), (-.35, 1.0, 1.15, (.99, .82, .3)), (.8, .58, .72, (.95, .95, .92)), (1.5, 1.15, 1.4, (.35, .62, .78))]
    grids, bounds_ = [], []
    for k, (x, wide, long, colour) in enumerate(pieces):
        grids.append([[(x + wide * u, 2.6 - .05 * np.sin(np.pi * (x + wide * u + 3) / 6) - long * t, .1 * t * np.sin(u * 5 + k)) for u in (0, .5, 1)] for t in (0, .5, 1)])

    def fabric(p):
        c = full(WHITE, p)
        for x, wide, long, colour in pieces:
            inside = (p[:, 0] > x - .03) & (p[:, 0] < x + wide + .03)
            stripe = np.mod(np.floor((p[:, 1]) / .17), 2) * (wide < .7)
            c = np.where(inside[:, None], v(*colour) * (1 - .3 * stripe)[:, None], c)
        fold = noise(p * v(7, 1.2, 1))
        return c * (.84 + .2 * fold)[:, None], .95, 0.0, 0.0, .03 * fold
    rope = [[(x, 2.6 - .05 * np.sin(np.pi * (x + 3) / 6), 0) for x in (-3, -1.5, 0, 1.5, 3)]]
    return bake("linge", [
        lambda: made("toiles", *skin(grids, .015), fabric),
        lambda: made("corde", *tubes(rope, .035, 4), lambda p: plain(p, (.75, .66, .5)), density=.6),
        lambda: made("poteaux", *group(*[spin([(-.2, .08), (1.4, .07), (2.72, .06), (2.76, .02)], 6, (s * 3, 0, 0)) for s in (-1, 1)]), wood((.5, .34, .2), 1, .3, 0), density=.7)], 512)


# --- Variantes végétales
def cypres_fourchu():
    """Cyprès plus large, à deux têtes."""
    return bake("cypres_fourchu", [
        lambda: limb("tronc", [([(0, -.2, 0), (-.03, .7, 0), (0, 1.5, 0)], [.3, .2])], bark(), 6),
        lambda: crown("feuillage", [((-.1, 3.3, 0), (1.2, 2.6, 1.1)), ((-.4, 5.4, .1), (.62, 2.4, .6)), ((.55, 4.6, -.1), (.55, 2.0, .55))], leaves((.045, .14, .07), (.2, .37, .15), .24), 95, .6, 3, .17, 8, droop=-.9)], 512)


def olivier():
    """Vieil olivier : tronc tordu, feuillage argenté et clair."""
    lobes = [((-.9, 3.0, .2), (1.35, .85, 1.2)), ((.95, 3.35, -.2), (1.3, .8, 1.15)), ((.1, 3.95, .1), (1.05, .65, 1.0))]
    return bake("olivier", [
        lambda: limb("tronc", [([(.15, -.2, 0), (-.2, .6, .1), (.1, 1.3, -.1), (-.1, 1.9, 0)], [.42, .3, .24]), ([(-.1, 1.7, 0), (-.6, 2.3, .15), (-1.0, 2.9, .2)], [.2, .1]), ([(-.05, 1.7, 0), (.5, 2.4, -.1), (1.0, 3.2, -.2)], [.2, .1])], bark((.44, .38, .32)), 7),
        lambda: crown("feuillage", lobes, leaves((.17, .23, .15), (.6, .66, .5), .22), 110, .5, 3, .2, 15, droop=.05)], 512)


def agave():
    """Rosette de longues feuilles bleutées bordées de jaune."""
    luck, blades = np.random.default_rng(5), []
    for ring, (count, lean, long) in enumerate(((8, 1.15, 1.25), (7, .7, 1.2), (4, .3, 1.05))):
        for k in range(count):
            a = 2 * np.pi * (k + .37 * ring) / count + .15 * luck.random()
            out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
            rows = []
            for t, w in ((0, .1), (.4, .15), (.75, .1), (1, .012)):
                tilt = lean * (.75 + .35 * t)
                spine = out * (.08 + long * t * np.sin(tilt)) + np.array([0, .05 + long * t * np.cos(tilt), 0])
                rows.append([spine - side * w + [0, .05 * (w > .05), 0], spine, spine + side * w + [0, .05 * (w > .05), 0]])
            blades.append(rows)

    def leaf(p):
        r = length(p)
        c = mix(full((.2, .36, .3), p), full((.55, .68, .55), p), np.clip(r / 1.2 + .4 * (noise(p * 5) - .5), 0, 1))
        return c, .55, 0.0, 0.0, .006 * noise(p * v(20, 4, 20))
    return bake("agave", [lambda: made("feuilles", *skin(blades, .018), leaf)], 512)


# --- Muret bas, maison haute
def muret_bas():
    """Muret de pierre sèche à demi éboulé, agave en pot renversé et lierre."""
    tops = [.95, 1.1, 1.0, .72, .5, .8, 1.02]
    parts = [((-2.95 + i * .845, -.3, -.32 + .03 * (i % 2)), (-2.95 + (i + 1) * .845, h, .32 + .03 * (i % 3)), ("-y",)) for i, h in enumerate(tops)]
    fallen = [((.3, -.1, -.95), (.75, .26, -.55), ("-y",)), ((1.05, -.1, -.8), (1.36, .2, -.5), ("-y",)), ((-.2, -.1, .5), (.25, .24, .85), ("-y",))]
    return bake("muret_bas", [
        lambda: made("mur", *boxes(parts), rock(.5, .26, .045, light=v(.96, .87, .68))),
        lambda: made("eboulis", *boxes(fallen), rock(.8, .5, .03)),
        lambda: crown("lierre", [((-1.9, .95, -.12), (.95, .42, .5)), ((-2.4, .5, -.3), (.5, .5, .3))], leaves((.05, .17, .05), (.28, .46, .14), .17), 46, .32, 2, .1, 27),
        lambda: crown("fleurs", [((2.3, 1.0, 0), (.62, .36, .5))], leaves((.09, .22, .06), (.36, .54, .18), .15, (.98, .7, .2), .45), 26, .3, 2, .08, 33)], 512)


MW, MD, MH, PITCH = 3.1, 3.2, 9.6, .38
TOP = MH + MD * np.tan(PITCH)
FLOORS = (4.75, 7.75)


def _holes(p):
    """Maison haute. Distance à l'ouverture la plus proche, genre (1 fenêtre, 2 arcade, 3 loggia), repère local."""
    x, y, z = p.T
    side, back = np.abs(x) > MW - .06, z > MD - .06
    u, front = np.where(side, z, x), ~side & ~back
    table = [(front, 0, 1.62, 1.75, 1.6, 2), (front, 0, 7.6, 1.9, .95, 3)] + [(front, c, 4.75, .46, .85, 1) for c in (-1.7, 1.7)]
    table += [(~front, c, h, .46, .85, 1) for c in (-1.4, 1.4) for h in FLOORS]
    best, kind, lx, ly = np.full(len(p), 9.0, F), np.zeros(len(p), int), np.zeros(len(p), F), np.zeros(len(p), F)
    for where, cu, cy, hw, hh, k in table:
        d = np.maximum(np.abs(u - cu) - hw, np.abs(y - cy) - hh)
        if k == 2:
            d = np.where(y > cy + hh - 1.0, np.maximum(d, np.hypot((u - cu) / hw, np.maximum(y - (cy + hh - 1.0), 0)) - 1), d)
        if k == 3:  # Trois petites arcades.
            w = np.mod((u - cu) / 1.266 + .5, 1) - .5
            d = np.maximum(d, np.where(y > cy + .35, np.hypot(w * 1.266, y - cy - .35) - .5, np.abs(w) * 1.266 - .5))
        near = where & (d < best)
        best, kind, lx, ly = np.where(near, d, best), np.where(near, k, kind), np.where(near, u - cu, lx), np.where(near, y - cy, ly)
    return u, y, best, kind, lx, ly


def _facade(p):
    u, y, d, kind, lx, ly = _holes(p)
    c, rough, _, _, h = plaster()(p)
    base = y < .8
    band = (np.abs(y - 3.45) < .13) | (np.abs(y - 6.35) < .1) | (y > MH - .22)
    g, t, b = courses(u, y, .75, .4, .035)
    c = np.where((base | band)[:, None], stone(p, t, np.where(band, 0, g), light=v(.99, .92, .78)), c)
    h = np.where(base | band, .05 - .03 * g * base, h)
    frame = (d >= 0) & (d < .14)
    c = np.where(frame[:, None], stone(p, .9 + 0 * t, 0 * g, light=v(.99, .93, .8)), c)
    h = np.where(frame, .06, h)
    inside = d < 0
    bars = smoothstep(.05, .03, np.minimum(np.abs(lx), np.minimum(np.abs(ly), -d))) * (kind == 1)
    glass = mix(full((.1, .16, .2), p), full((.42, .56, .62), p), smoothstep(-.8, .9, ly + .5 * lx))
    slab = 1 - smoothstep(0, .03, np.abs(np.mod(lx / .24, 1) - .5) * .24)
    gate_ = v(.5, .24, .12) * (.75 + .4 * noise(p * v(8, 1, 8)) - .45 * slab)[:, None]
    room = mix(full((.3, .16, .08), p), full((.78, .5, .26), p), smoothstep(-.9, .6, ly + .3 * noise(p * 2)))
    pane = np.where((kind == 2)[:, None], gate_, np.where((kind == 3)[:, None], room, mix(glass, full((.95, .93, .87), p), bars)))
    return np.where(inside[:, None], pane, c), np.where(inside, .4, rough).astype(F), 0.0, (inside * (kind == 3) * .16).astype(F), np.where(inside, -.05 + .04 * bars, h).astype(F)


def _painted(p):
    u, y, d, kind, lx, ly = _holes(p)
    band = (np.abs(y - 3.45) < .13) | (np.abs(y - 6.35) < .1) | (y > MH - .22) | (y < .8)
    return ((d > .14) & ~band) * (1 - chips(p))


def maison():
    """Maison étroite de trois étages : porte de remise en arc, loggia, pignon sur rue."""
    walls = [crate((-MW, 0, -MD), (MW, MH, MD), ("-y", "+y"))]
    for s in (-1, 1):  # Pignons devant et derrière : le faîtage court vers la rue.
        tri = Cage([(-MW, MH, s * MD), (MW, MH, s * MD), (0, MH + MW * np.tan(PITCH), s * MD)], [(0, 1, 2)])
        tri.normals = np.tile(v(0, 0, s), (3, 1))
        walls.append(tri)
    ridge = MH + MW * np.tan(PITCH)
    house = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - MW, np.abs(p[:, 2]) - MD), np.maximum(-p[:, 1], (p[:, 1] - ridge + np.abs(p[:, 0]) * np.tan(PITCH)) * np.cos(PITCH)))
    peak, eave, long = ridge + .2, MW + .6, MD + .55
    low = peak - eave * np.tan(PITCH)
    panes = []
    for s in (-1, 1):
        up = v(s * np.sin(PITCH), np.cos(PITCH), 0)
        panes.append(plate([[(0, peak, -long), (0, peak, long)], [(s * eave, low, -long), (s * eave, low, long)]], up))
        panes.append(plate([[(0, peak - .2, -long), (0, peak - .2, long)], [(s * eave, low - .2, -long), (s * eave, low - .2, long)]], -up))
        panes.append(plate([[(s * eave, low, -long), (s * eave, low, long)], [(s * eave, low - .2, -long), (s * eave, low - .2, long)]], (s, 0, 0)))
        for e in (-1, 1):
            panes.append(plate([[(0, peak, e * long), (s * eave, low, e * long)], [(0, peak - .2, e * long), (s * eave, low - .2, e * long)]], (0, 0, e)))
    roof = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - eave, np.abs(p[:, 2]) - long), np.abs((p[:, 1] - peak + .1 + np.abs(p[:, 0]) * np.tan(PITCH)) * np.cos(PITCH)) - .09)
    leafs = [((c + s * .7 - .22, 3.9, -MD - .1), (c + s * .7 + .22, 5.6, -MD + .02), ("+z",)) for c in (-1.7, 1.7) for s in (-1, 1)]
    for e in (-1, 1):
        leafs += [((min(e * (MW - .02), e * (MW + .1)), h - .85, z + s * .7 - .22), (max(e * (MW - .02), e * (MW + .1)), h + .85, z + s * .7 + .22), ("+x",) if e < 0 else ("-x",)) for z in (-1.4, 1.4) for h in FLOORS for s in (-1, 1)]

    def louvre(p):
        slat = np.mod(p[:, 1] / .11, 1)
        return v(.2, .42, .58) * (.6 + .5 * slat + .3 * noise(p * 5))[:, None], .55, 0.0, 0.0, .03 * slat
    f = -MD
    slabs = [((-2.2, 6.36, f - .7), (2.2, 6.56, f + .02), ("+z",)), ((-MW - .4, -.2, -MD - .7), (MW + .4, .12, MD + .4), ("-y",))]
    bars = [[(-2.15 + i * .43, 6.56, f - .64), (-2.15 + i * .43, 7.3, f - .64)] for i in range(11)] + [[(-2.18, 7.31, f - .64), (0, 7.31, f - .64), (2.18, 7.31, f - .64)]] + [[(x, 7.31, f - .64), (x, 7.31, f)] for x in (-2.18, 2.18)]
    bars += [[(0, 9.3, f), (0, 9.4, f - .7), (0, 9.25, f - 1.0)]]
    return bake("maison", [
        lambda: made("murs", house, join(*walls), _facade, _painted, 1.25),
        lambda: made("toit", roof, join(*panes), tiles(2, PITCH), density=.95),
        lambda: made("faitage", *tubes([[(0, peak + .02, -long), (0, peak + .02, 0), (0, peak + .02, long)]], .18, 6), tiles(2)),
        lambda: made("cheminee", *boxes([((-2.2, MH, 1.2), (-1.5, ridge + .5, 1.9), ("-y",)), ((-2.3, ridge + .5, 1.1), (-1.4, ridge + .66, 2.0))]), rock(.4, .2, .03)),
        lambda: made("volets", *boxes(leafs), louvre),
        lambda: made("pierre", *boxes(slabs), rock(1.1, .5, .03, light=v(.98, .9, .76)), density=.7),
        lambda: made("ferronnerie", *tubes(bars, .028, 4), iron(), density=.6),
        lambda: crown("fleurs", [((-1.3, 6.95, f - .72), (.6, .3, .26)), ((1.2, 6.95, f - .72), (.7, .3, .26)), ((2.75, 1.7, f - .2), (.42, 1.3, .34))], leaves((.07, .2, .05), (.3, .5, .14), .17, (.98, .42, .2), .55), 50, .3, 2, .09, 43, density=.8),
        lambda: made("pot", *pot((2.7, .1, f - .42), .7), clay(at=(2.7, f - .42)), density=.7)], 1024)


MODELS = {f.__name__: f for f in (mouette, pigeon, dauphin, chat, passante, passant, pecheur, linge, cypres_fourchu, olivier, agave, muret_bas, maison)}
