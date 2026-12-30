"""Riviera, la vie : oiseaux, dauphin, passants, pêcheur, chat, linge ; et des variantes d'arbres, de murets et de maisons contre la répétition.
Les mouvements sont dans tracks/sculpt.gdshaderinc : hanches des passants à 0,78 m, épaules à 1,24 m, bras au-delà de 0,25 à 0,33 m de l'axe,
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
    """Mouette joufflue, ailes ouvertes, 1,5 m d'envergure. Origine au centre."""
    M.SCALE = 4.0
    lift = lambda x: .03 + .07 * np.sin(min(x / .75, 1) * 2.6)
    wing = lambda s: [[(s * x, lift(x), z0), (s * x, lift(x) + .02, (z0 + z1) / 2), (s * x, lift(x), z1)]
            for x, z0, z1 in ((.05, -.15, .15), (.3, -.2, .13), (.55, -.14, .12), (.72, -.03, .12), (.8, .06, .11))]
    tail = [[(-.06, .02, .2), (.06, .02, .2)], [(-.14, .035, .4), (.14, .035, .4)]]

    def head(p):
        c = full(WHITE, p)
        return _eyes(p, c, .062, .085, p[:, 2] < -.27, (.034, .042), (.15, .3, .45)), .7, 0.0, 0.0, 0 * p[:, 0]
    return bake("mouette", [
        lambda: made("corps", *blob((0, -.01, .02), (.125, .115, .25), 3), lambda p: plain(p, WHITE)),
        lambda: made("tete", *blob((0, .07, -.27), (.105, .1, .1), 3), head, density=1.6),
        lambda: limb("bec", [([(0, .05, -.36), (0, .045, -.43), (0, .015, -.47)], [.035, .028, .012])], zones((1.0, .72, .12), (lambda p: p[:, 2] < -.445, (.95, .3, .15))), 5),
        lambda: made("ailes", *skin([wing(1), wing(-1)], .016), zones((.62, .7, .8), (lambda p: np.abs(p[:, 0]) > .64, (.2, .22, .28)), (lambda p: p[:, 2] > .07 + .02 * np.abs(np.sin(p[:, 0] * 24)), WHITE))),
        lambda: made("queue", *skin([tail], .014), lambda p: plain(p, WHITE))], 256)


def pigeon():
    """Pigeon rond comme une balle. Ailes ouvertes ; le jeu les replie au sol. Pattes à l'origine."""
    M.SCALE = 2.0
    wing = lambda s: [[(s * x, .2, z0), (s * x, .2, z1)] for x, z0, z1 in ((.06, -.12, .1), (.22, -.15, .09), (.42, -.03, .09))]
    tail = [[(-.05, .17, .1), (.05, .17, .1)], [(-.09, .16, .27), (.09, .16, .27)]]

    def plumage(p):
        neck = smoothstep(.2, .25, p[:, 1]) * smoothstep(0, -.05, p[:, 2])
        c = mix(full((.6, .68, .8), p), mix(full((.15, .62, .5), p), full((.6, .3, .7), p), smoothstep(.24, .3, p[:, 1])), neck)
        return c, .55, 0.0, 0.0, 0 * p[:, 0]

    def head(p):
        return _eyes(p, full((.5, .58, .72), p), .042, .335, p[:, 2] < -.1, (.022, .028), (1.0, .5, .1)), .6, 0.0, 0.0, 0 * p[:, 0]
    return bake("pigeon", [
        lambda: made("corps", *blob((0, .175, 0), (.1, .105, .15), 2, V.rot(x=-18)), plumage),
        lambda: made("tete", *blob((0, .32, -.12), (.068, .068, .066), 2), head, density=1.6),
        lambda: limb("bec", [([(0, .315, -.175), (0, .3, -.23)], [.02, .009])], lambda p: plain(p, (1.0, .7, .3), .4), 4),
        lambda: limb("pattes", [([(s * .045, .1, 0), (s * .045, .015, -.01), (s * .045, .01, -.05)], [.013, .016]) for s in (-1, 1)], lambda p: plain(p, (1.0, .42, .3)), 4),
        lambda: made("ailes", *skin([wing(1), wing(-1)], .012), zones((.68, .76, .86), (lambda p: np.abs(np.abs(p[:, 0]) - .2) < .035, (.25, .28, .4)), (lambda p: np.abs(p[:, 0]) > .36, (.4, .45, .58)))),
        lambda: made("queue", *skin([tail], .012), lambda p: plain(p, (.4, .45, .58)))], 256)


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


def blob(c, r, n=2, turn=None):
    """Boule ou œuf de quads."""
    shape = V.ellipsoid(c, r, turn)
    return thin(shape, .5 * min(r)), ball(c, r, n, turn).on(shape, settle=False)


def _eyes(p, c, at, y, front, size=(.062, .088), iris=(.2, .42, .5), closed=False):
    """Grands yeux de dessin animé peints sur une tête : blanc, iris, pupille, reflet et cil. `at`, `y` : écart et hauteur des yeux ; `front` : face avant."""
    x = np.abs(p[:, 0]) - at
    h = p[:, 1] - y
    e = np.hypot(x / size[0], h / size[1])
    if closed:  # Œil rieur : un arc.
        arc = np.abs(h - size[1] * .5 * (1 - (x / size[0]) ** 2)) < size[1] * .2
        return np.where((front & arc & (np.abs(x) < size[0]))[:, None], v(.12, .07, .09), c)
    for limit, colour in ((np.where(h > 0, 1.17, 1.05), (.2, .11, .11)), (1.0, (.99, .99, .97))):
        c = np.where((front & (e < limit))[:, None], v(*colour), c)
    k = np.hypot((x + .012) / size[0], h / size[1])
    c = np.where((front & (k < .8))[:, None], v(*iris) * np.clip(1.15 - 1.5 * h / size[1] * .4, .6, 1.5)[:, None], c)
    c = np.where((front & (k < .52))[:, None], v(.05, .04, .06), c)
    shine = np.hypot((p[:, 0] - np.sign(p[:, 0]) * at + size[0] * .22) / size[0], (h - size[1] * .34) / size[1]) < .24
    return np.where((front & shine)[:, None], v(1, 1, 1), c)


def chat():
    """Gros chat roux assis, tête ronde et grands yeux verts, la queue sur le côté."""
    M.SCALE = 2.0
    ORANGE, DEEP, MILK = (.98, .58, .2), (.8, .34, .1), (1.0, .95, .87)

    def fur(p):
        x, y, z = p.T
        stripe = smoothstep(.62, .72, np.sin(y * 34 + 1.4 * np.cos(x * 9))) * (z > -.1)
        c = mix(full(ORANGE, p), full(DEEP, p), stripe)
        return np.where(((y < .05) | ((z < -.1) & (y < .33) & (np.abs(x) < .1 - .15 * np.abs(y - .2))) | (x > .33))[:, None], v(*MILK), c), .8, 0.0, 0.0, .004 * noise(p * 30)

    def face(p):
        x, y, z = p.T
        c = full(ORANGE, p)
        crown_ = (y > .56) & (np.abs(np.mod(x / .055 + .5, 1) - .5) < .22) & (np.abs(x) < .09)
        cheek = (np.abs(y - .47 + .03 * np.cos(x * 20)) < .012) & (np.abs(x) > .15)
        c = np.where((crown_ | cheek)[:, None], v(*DEEP), c)
        front = z < -.1
        c = np.where((front & (np.hypot(x / 1.35, y - .435) < .055))[:, None], v(*MILK), c)
        c = _eyes(p, c, .075, .52, front, (.04, .052), (.3, .72, .3))
        nose = front & (np.abs(x) < .022 - .8 * (.468 - y)) & (y < .468) & (y > .445)
        grin = front & (np.abs(y - .425 - .012 * np.cos(np.abs(x) * 95)) < .006) & (np.abs(x) < .05)
        c = np.where(nose[:, None], v(.95, .45, .5), np.where(grin[:, None], v(.35, .14, .12), c))
        return c, .75, 0.0, 0.0, .004 * noise(p * 26)

    def ear(s):
        shape, cage = spin([(0, .07), (.05, .058), (.115, .012)], 6)
        r = V.rot(z=-s * 22)
        cage.points, cage.normals = cage.points @ r.T + v(s * .1, .585, -.05), cage.normals @ r.T
        return (lambda p: shape((p - v(s * .1, .585, -.05)) @ r)), cage
    return bake("chat", [
        lambda: made("corps", *spin([(0, .13), (.05, .185), (.15, .18), (.28, .12), (.38, .08)], 10, (0, 0, .03)), fur),
        lambda: made("tete", *blob((0, .5, -.06), (.185, .158, .16), 4), face, density=2.0),
        lambda: limb("pattes", [([(s * .07, .2, -.1), (s * .075, .08, -.15), (s * .08, .035, -.19)], [.045, .045, .05]) for s in (-1, 1)] + [([(.1, .05, .16), (.24, .05, .2), (.35, .1, .13), (.37, .22, .08)], [.045, .05, .04])], fur, 6),
        lambda: made("oreilles", *group(ear(-1), ear(1)), zones(ORANGE, (lambda p: (p[:, 2] < -.075) & (np.abs(np.abs(p[:, 0]) - .108) < .03) & (p[:, 1] < .665), (1.0, .7, .62))))], 512)


# --- Gens : des animaux habillés, grosse tête et grands yeux, comme les pilotes
def _arms(fur, sleeve, cut):
    ends = [(.14, 1.23, 0), (.27, 1.17, 0), (.39, .98, .0), (.43, .74, -.05)]
    lines = [([(s * x, y, z) for x, y, z in ends], [.08, .075, .07]) for s in (-1, 1)]
    hands = [([(s * .435, .73, -.05), (s * .44, .66, -.07)], [.085, .075]) for s in (-1, 1)]
    return lambda: limb("bras", lines + hands, zones(fur, (lambda p: p[:, 1] > cut, sleeve)), 5)


def _legs(cloth_, shoe, thick=.11, top=.78):
    lines = [([(s * .13, top, 0), (s * .135, .42, 0), (s * .135, .1, 0)], [thick, thick * .85, thick * .8]) for s in (-1, 1)]
    feet = [([(s * .14, .08, .05), (s * .145, .085, -.08), (s * .15, .075, -.2)], [.09, .1, .085]) for s in (-1, 1)]
    return [lambda: limb("jambes", lines, lambda p: plain(p, cloth_), 5), lambda: limb("souliers", feet, zones(shoe, (lambda p: p[:, 1] < .035, (.97, .94, .87))), 6)]


def _shirt(stripes):
    def f(p):
        c = full(WHITE, p)
        if stripes:
            c = np.where((np.mod(p[:, 1] / .13, 1) < .45)[:, None], v(.13, .27, .55), c)
        else:  # Boutons et poche.
            button = (np.hypot(p[:, 0], np.mod(p[:, 1] / .14, 1) * .14 - .07) < .018) & (p[:, 2] < 0)
            c = np.where(button[:, None], v(.98, .8, .35), c)
        fold = noise(p * 4)
        return c * (.92 + .12 * fold)[:, None], .85, 0.0, 0.0, .02 * fold
    return f


def passante():
    """Brebis en robe d'été, capeline et panier de citrons. La robe et le ruban prennent la teinte du jeu."""
    FACE, WOOL = (.96, .78, .66), (1.0, .96, .88)

    def dots(p):
        d = cells(p, .17)[0]
        return d < .26

    def dress(p):
        fold = np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9) * smoothstep(1.0, .55, p[:, 1])
        hem = p[:, 1] < .5
        c = np.where((dots(p) | hem)[:, None], v(1, .98, .93), v(.94, .93, .92)) * (.94 + .08 * fold)[:, None]
        return c, .85, 0.0, 0.0, .025 * fold
    tinted = lambda p: (~dots(p) & (p[:, 1] >= .5)).astype(F)

    def face(p):
        x, y, z = p.T
        c = full(FACE, p)
        front = z < -.1
        c = np.where((front & (np.hypot(np.abs(x) - .165, y - 1.545) < .042))[:, None], v(1.0, .6, .56), c)
        c = _eyes(p, c, .112, 1.65, front, (.066, .09), (.45, .3, .16))
        lash = front & (np.abs(y - 1.72 - .8 * (np.abs(x) - .185)) < .012) & (np.abs(np.abs(x) - .195) < .025)
        nose = front & (np.abs(x) < .035 - .7 * (1.575 - y)) & (y < 1.575) & (y > 1.535)
        smile = front & (np.abs(y - 1.462 - 5 * x * x) < .011) & (np.abs(x) < .09)
        return np.where((lash | smile)[:, None], v(.4, .16, .14), np.where(nose[:, None], v(.86, .4, .42), c)), .7, 0.0, 0.0, 0 * x

    def wool(p):
        d, edge, tone = cells(p, .13)
        return full(WOOL, p) * (.84 + .16 * smoothstep(0, .3, edge))[:, None], .9, 0.0, 0.0, .03 * (1 - d)

    def straw(p):
        weave = np.abs(np.sin(p[:, 1] * 75 + np.hypot(p[:, 0], p[:, 2]) * 60))
        band = (p[:, 1] > 1.885) & (p[:, 1] < 1.95) & (np.hypot(p[:, 0], p[:, 2]) < .27)
        return np.where(band[:, None], v(.95, .25, .3), v(1.0, .84, .48) * (.88 + .16 * weave)[:, None]), .8, 0.0, 0.0, .008 * weave
    curls = [((s * .2, 1.79, -.04), (.13, .13, .15)) for s in (-1, 1)] + [((0, 1.7, .13), (.27, .25, .2))]
    ears = [([(s * .25, 1.68, 0), (s * .37, 1.63, -.02), (s * .44, 1.55, -.03)], [.045, .06, .035]) for s in (-1, 1)]
    return bake("passante", [
        lambda: made("robe", *spin([(.42, .32), (.46, .34), (.66, .3), (.9, .215), (1.02, .205), (1.2, .215), (1.3, .15), (1.4, .1)], 12), dress, tinted),
        *_legs(WOOL, (.92, .32, .3), .08, .6),
        _arms(FACE, (1, .97, .92), 1.1),
        lambda: made("tete", *blob((0, 1.6, -.05), (.27, .285, .24), 3), face, density=2.6),
        lambda: made("laine", *group(*[blob(c, r) for c, r in curls]), wool),
        lambda: limb("oreilles", ears, lambda p: plain(p, FACE), 5),
        lambda: made("chapeau", *spin([(1.84, .43), (1.87, .47), (1.9, .44), (1.9, .245), (2.02, .22), (2.09, .13), (2.1, .02)], 14, start=True), straw),
        lambda: made("panier", *spin([(.4, .1), (.46, .16), (.62, .19), (.65, .19)], 9, (.59, 0, -.08), start=True, end=True), lambda p: (full((.86, .6, .3), p) * (.75 + .3 * np.abs(np.sin(p[:, 1] * 50) * np.sin(np.arctan2(p[:, 2] + .08, p[:, 0] - .59) * 8)))[:, None], .85, 0.0, 0.0, .012 * np.sin(p[:, 1] * 50))),
        lambda: fruits("citrons", [(.52, .69, -.13), (.65, .7, -.07), (.55, .71, .02)], .075, lemon)], 1024)


def passant():
    """Gros ours en chemise d'été, bermuda et canotier. La chemise prend la teinte du jeu."""
    FUR, SNOUT = (.64, .4, .24), (.95, .77, .56)

    def face(p):
        x, y, z = p.T
        c = full(FUR, p)
        front = z < -.1
        c = _eyes(p, c, .115, 1.69, front, (.058, .078), (.42, .26, .12))
        brow = front & (np.abs(y - 1.795 + .35 * (np.abs(x) - .1)) < .016) & (np.abs(np.abs(x) - .1) < .05)
        return np.where(brow[:, None], v(.3, .16, .1), c), .8, 0.0, 0.0, .006 * noise(p * 16)

    def snout(p):
        x, y, z = p.T
        nose = (np.hypot(x / 1.45, y - 1.625) < .042) & (z < -.29)
        smile = (np.abs(y - 1.475 - 5 * x * x) < .012) & (np.abs(x) < .105) | (np.abs(x) < .008) & (y > 1.475) & (y < 1.6)
        return np.where(nose[:, None], v(.16, .1, .1), np.where(smile[:, None], v(.4, .2, .14), v(*SNOUT))), np.where(nose, .3, .75).astype(F), 0.0, 0.0, 0 * x
    return bake("passant", [
        lambda: made("chemise", *spin([(.7, .25), (.78, .3), (.93, .295), (1.12, .25), (1.27, .19), (1.38, .13)], 11), _shirt(False), lambda p: ((np.abs(p[:, 0]) > .035) | (p[:, 2] > 0)).astype(F)),
        *_legs((.98, .86, .62), (.35, .5, .72), .125),
        _arms(FUR, (.97, .95, .9), 1.02),
        lambda: made("tete", *blob((0, 1.63, 0), (.31, .3, .275), 3), face, density=2.4),
        lambda: made("museau", *blob((0, 1.545, -.215), (.165, .12, .14), 2), snout, density=2.4),
        lambda: made("oreilles", *group(*[blob((s * .27, 1.84, .03), (.1, .1, .06)) for s in (-1, 1)]), zones(FUR, (lambda p: p[:, 2] < -.0, SNOUT))),
        lambda: made("canotier", *spin([(1.86, .33), (1.885, .345), (1.91, .33), (1.91, .205), (2.03, .2), (2.045, .16), (2.05, .02)], 14, start=True), zones((1.0, .88, .54), (lambda p: (p[:, 1] > 1.915) & (p[:, 1] < 1.975) & (np.hypot(p[:, 0], p[:, 2]) < .23), (.16, .3, .66))))], 1024)


def pecheur():
    """Vieux morse en marinière assis au bord d'un ponton, les jambes dans le vide, sa ligne à l'eau, vers -Z. Origine sur le tablier."""
    M.SCALE = 8.0
    HIDE, PALE_ = (.62, .47, .42), (.86, .7, .6)
    legs = [([(s * .15, .16, .1), (s * .17, .17, -.32), (s * .17, -.2, -.41), (s * .17, -.38, -.42)], [.13, .12, .1]) for s in (-1, 1)]
    boots = [([(s * .17, -.4, -.41), (s * .17, -.47, -.45), (s * .175, -.48, -.6)], [.125, .12, .1]) for s in (-1, 1)]
    arms = [([(s * .27, .6, 0), (s * .34, .4, -.18), (s * .1, .38, -.42)], [.09, .085, .075]) for s in (-1, 1)]

    def face(p):
        x, y, z = p.T
        c = full(HIDE, p)
        front = z < -.08
        c = _eyes(p, c, .11, 1.05, front, (.042, .052), (.25, .45, .6))
        brow = front & (np.abs(y - 1.14 + .25 * (np.abs(x) - .1)) < .025) & (np.abs(np.abs(x) - .11) < .065)
        return np.where(brow[:, None], v(.96, .95, .92), c), .6, 0.0, 0.0, .006 * noise(p * 9)
    beard = [((s * .085, .92, -.23), (.12, .085, .1)) for s in (-1, 1)]
    tusks = [spin([(-.17, .012), (-.08, .03), (.02, .035)], 6, (s * .075, .87, -.25)) for s in (-1, 1)]

    def whiskers(p):
        dot = cells(p, .05)[0] < .22
        return np.where((dot & (p[:, 1] < .95))[:, None], v(.45, .3, .27), v(*PALE_)), .7, 0.0, 0.0, 0 * p[:, 0]
    return bake("pecheur", [
        lambda: made("mariniere", *spin([(.03, .28), (.14, .35), (.34, .34), (.56, .28), (.7, .19), (.8, .14)], 11), _shirt(True)),
        lambda: limb("jambes", legs, lambda p: plain(p, (.24, .42, .68)), 7),
        lambda: limb("bottes", boots, lambda p: plain(p, (1.0, .76, .16), .35), 7),
        lambda: limb("bras", arms, zones(HIDE, (lambda p: (p[:, 1] > .4) | (np.abs(p[:, 0]) > .2), WHITE)), 6),
        lambda: made("tete", *blob((0, .99, 0), (.29, .29, .265), 4), face, density=2.4),
        lambda: made("moustache", *group(*[blob(c, r, 3) for c, r in beard]), whiskers, density=1.8),
        lambda: made("defenses", *group(*tusks), lambda p: plain(p, (1.0, .96, .84), .35)),
        lambda: made("nez", *blob((0, .985, -.29), (.05, .036, .035)), lambda p: plain(p, (.25, .16, .17), .3)),
        lambda: made("casquette", *group(spin([(1.12, .262), (1.18, .272), (1.27, .25), (1.35, .13), (1.37, .02)], 12, start=True), blob((0, 1.15, -.24), (.17, .025, .13))), zones((.15, .27, .52), (lambda p: np.abs(p[:, 1] - 1.17) < .025, (.98, .8, .35)))),
        lambda: made("canne", *tubes([[(0, .36, -.36), (0, 1.1, -1.7), (0, 1.55, -3.1)]], .03, 5), lambda p: plain(p, (.8, .55, .25))),
        lambda: made("fil", *tubes([[(0, 1.55, -3.1), (0, .1, -3.2), (0, -1.8, -3.22)]], .02, 3), lambda p: plain(p, WHITE), density=.5),
        lambda: made("bouchon", *blob((0, -1.8, -3.22), (.1, .13, .1)), zones((.95, .2, .16), (lambda p: p[:, 1] < -1.8, WHITE))),
        lambda: made("seau", *spin([(0, .16), (.05, .17), (.3, .215), (.33, .23), (.33, .2)], 10, (.68, 0, .1), end=True), lambda p: plain(p, (.2, .62, .72), .35)),
        lambda: made("poisson", *blob((.68, .36, .1), (.05, .14, .09), 2), zones((.98, .6, .2), (lambda p: np.hypot(p[:, 1] - .43, p[:, 2] - .07) < .022, (.06, .05, .07))))], 1024)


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
    """Deux flammes torsadées sur un même tronc, la grande et la petite."""
    green = leaves((.045, .17, .07), (.22, .46, .16), .3)
    return bake("cypres_fourchu", [
        lambda: limb("tronc", [([(0, -.2, 0), (-.03, .7, 0), (0, 1.5, 0)], [.36, .24])], bark(), 7),
        lambda: flame("grande", (-.25, .7, .1), 7.1, 1.12, green, 2.2, sway=-.5),
        lambda: flame("petite", (.62, .85, -.15), 5.1, .85, green, -2.4, rings_=9, sway=.45)], 512)


def olivier():
    """Vieil olivier : tronc tordu, feuillage argenté et clair."""
    lobes = [((-.9, 3.0, .2), (1.35, .85, 1.2)), ((.95, 3.35, -.2), (1.3, .8, 1.15)), ((.1, 3.95, .1), (1.05, .65, 1.0))]
    return bake("olivier", [
        lambda: limb("tronc", [([(.15, -.2, 0), (-.2, .6, .1), (.1, 1.3, -.1), (-.1, 1.9, 0)], [.42, .3, .24]), ([(-.1, 1.7, 0), (-.6, 2.3, .15), (-1.0, 2.9, .2)], [.2, .1]), ([(-.05, 1.7, 0), (.5, 2.4, -.1), (1.0, 3.2, -.2)], [.2, .1])], bark((.44, .38, .32)), 7),
        lambda: crown("feuillage", lobes, leaves((.17, .23, .15), (.6, .66, .5), .24), 72, .5, 3, .2, 15, droop=.05)], 512)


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
