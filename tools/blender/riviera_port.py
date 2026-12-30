"""Riviera, bord de piste et port : tribune et public, panneaux, pneus, voiliers, pontons, arceau fleuri, parapet d'aqueduc."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *

LEAF, SUN = ((.05, .16, .04), (.3, .52, .13)), ((.07, .2, .05), (.3, .5, .14))
BLOOM, RED, WHITE = (.93, .1, .46), (.82, .15, .11), (.97, .94, .87)
PALE = v(.98, .9, .75)


def flat(p, c, rough=.6, metal=0.0, h=0.0):
    c = np.broadcast_to(np.asarray(c, F), (len(p), 3)) * (.9 + .16 * fbm(p * 2.0))[:, None]
    return c, rough, metal, 0.0, h + .002 * noise(p * 20)


def paint(*pairs):
    """Couleurs choisies par zones : (condition, couleur), la dernière l'emporte."""
    def f(p):
        c = np.zeros((len(p), 3), F)
        for where, colour in pairs:
            c = np.where(where(p)[:, None], v(*colour), c)
        return flat(p, c)
    return f


# --- Tribune
def tribune():
    steps = [((-11.5, .9 * r, -.8 + 1.6 * r), (11.5, .9 * (r + 1), .8 + 1.6 * r + (.0 if r < 4 else 0)), ("-x", "+x", "-y", "+z")) for r in range(5)]

    def seats(p):
        g, t, b = courses(p[:, 0], p[:, 1], 1.4, .45, .03)
        up = np.abs(np.mod(p[:, 1] + .02, .9)) < .045
        c, r, _, _, h = wood((.62, .4, .22), 0, .27, 2)(p)
        place = smoothstep(.05, .03, np.abs(np.mod(p[:, 0] / 1.5, 1) - .5) * 1.5)
        c = np.where(up[:, None], c * (1 - .4 * place)[:, None], stone(p, t, g, light=PALE))
        return c, .85, 0.0, 0.0, np.where(up, h, M.rough_stone(p, g, b))

    def rail(p):
        k = np.floor(p[:, 0] / 1.45)
        x, y = p[:, 0] / 1.45 - k - .5, p[:, 1] - .56
        c = np.where((np.mod(k, 2) == 0)[:, None], v(*RED), v(*WHITE))
        fruit = np.hypot(x * 1.45, y * 1.35) < .27
        c = np.where((fruit & (np.mod(k, 2) != 0))[:, None], v(1, .76, .08), c)
        c = np.where((fruit & (np.mod(k, 2) == 0))[:, None], v(*WHITE), c)
        edge = np.maximum(np.abs(y) > .46, np.abs(x) > .485)
        return flat(p, np.where(edge[:, None], v(.45, .28, .16), c), .7, 0.0, .02 * edge)
    zs = np.linspace(-1.9, 8.0, 7)
    bow = lambda x, z: 8.5 + .85 * np.sin(np.pi * (z + 1.9) / 9.9) - .12 * (np.mod((x + 11.85) / 3.95, 1) > .01) * 0
    xs = np.linspace(-11.85, 11.85, 7)
    top = [[(x, bow(x, z), z) for x in xs] for z in zs[::-1]]
    lip = [[(x, bow(x, zs[0]) - d, zs[0] - .02) for x in xs] for d in (0, .62)]
    bars = []
    for x in (-11.4, -3.8, 3.8, 11.4):
        bars += [[(x, 0, 7.5), (x, 5.0, 7.6), (x, 8.55, 7.4)], [(x, 5.4, 7.5), (x, 8.0, 3.4), (x, 8.35, -1.7)], [(x, 8.4, 7.4), (x, 9.15, 3.0), (x, 8.42, -1.75)]]
    bars += [[(-11.6, 8.4, -1.8), (0, 8.4, -1.8), (11.6, 8.4, -1.8)], [(-11.6, 8.5, 7.5), (0, 8.5, 7.5), (11.6, 8.5, 7.5)]]
    flags = [[[(x, 10.9, 3), (x + .8, 10.8, 3.08), (x + 1.6, 10.55, 2.95)], [(x, 10.0, 3), (x + .8, 10.1, 3.08), (x + 1.6, 10.45, 2.95)]] for x in (-10.5, -3.5, 3.5, 10.0)]
    return bake("tribune", [
        lambda: made("gradins", *boxes(steps), seats, density=.8),
        lambda: made("flancs", *boxes([((s * 11.75 - .25, -.3, -1.1), (s * 11.75 + .25, 5.4, 7.4), ("-y",)) for s in (-1, 1)] + [((-11.5, -.3, 7.2), (11.5, 5.4, 7.45), ("-y", "-x", "+x"))]), rock(1.2, .55, .04, light=PALE), density=.7),
        lambda: made("garde_corps", *boxes([((-11.5, 0, -1.12), (11.5, 1.12, -.9), ("-y", "-x", "+x"))]), rail, density=1.1),
        lambda: made("toile", *skin([top, lip]), cloth(RED, WHITE, 1.975, 0, 11.85), density=.7),
        lambda: made("charpente", *tubes(bars, .1, 5), iron((.2, .36, .33), .5), density=.5),
        lambda: made("mats", *tubes([[(x, 9.1, 3), (x, 10, 3), (x, 11, 3)] for x in (-10.5, -3.5, 3.5, 10.0)], .05, 4), iron(), density=.5),
        lambda: made("fanions", *skin(flags, .03), lambda p: flat(p, np.where((p[:, 0] < -7)[:, None], v(1, .77, .1), np.where((p[:, 0] < 0)[:, None], v(.1, .45, .4), np.where((p[:, 0] < 7)[:, None], v(*RED), v(.15, .4, .72))))), density=.6)], 1024)


def rangee():
    """Cinq supporters côte à côte, un tous les mètres et demi : ours, lapin, renard, cochon et panda. Origine sur le gradin.
    Le jeu agite ce qui dépasse 0,25 m de l'axe au-dessus de 0,85 m : les bras seulement."""
    from riviera_vie import _eyes, blob
    shirts = [(.95, .2, .18), (.12, .5, .9), (.12, .66, .5), (1.0, .8, .14), (.98, .42, .16)]
    furs = [(.7, .45, .27), (.93, .9, .87), (1.0, .55, .2), (1.0, .7, .7), (.98, .97, .94)]
    dark = [(.95, .78, .58), (1.0, .72, .75), (1.0, .95, .88), (.98, .55, .58), (.15, .14, .17)]  # Museau, creux de l'oreille ou taches.
    legs = [(.2, .32, .6), (.98, .86, .62), (.3, .3, .4), (.3, .56, .75), (.75, .3, .3)]
    X = [(i - 2) * 1.5 + .12 * np.sin(i * 2.3) for i in range(5)]

    def pick(p, *tables):
        k = np.abs(p[:, 0][:, None] - np.array(X, F)[None]).argmin(1)
        return (k, p[:, 0] - np.array(X, F)[k]) + tuple(np.array(t, F)[k] for t in tables)

    def dress(p):
        k, x, c, low = pick(p, shirts, legs)
        y = p[:, 1]
        c = np.where(((k % 2 == 1) & (np.mod(y / .17, 1) < .45))[:, None], v(1, .97, .9), c)
        star = (np.hypot(x, y - .62) < .1) & (p[:, 2] < 0) & (k % 2 == 0)
        c = np.where(star[:, None], v(1, .97, .9), c)
        c = np.where((y < .34)[:, None], low, c)
        fold = noise(p * 5)
        return c * (.93 + .1 * fold)[:, None], .85, 0.0, 0.0, .015 * fold

    def face(p):
        k, x, c, spot = pick(p, furs, dark)
        y, q = p[:, 1], np.stack([p[:, 0] * 0, p[:, 1], p[:, 2]], -1)
        q[:, 0] = x
        front = p[:, 2] < -.07
        fox = (k == 2) & (y < 1.1 + .28 * np.abs(x)) & front
        panda = (k == 4) & front & (np.hypot((np.abs(x) - .098) / .8, y - 1.175) < .085)
        c = np.where((fox | panda)[:, None], spot, c)
        c = _eyes(q, c, .088, 1.18, front, (.043, .058), (.3, .2, .14))
        snout = front & (np.hypot(x / 1.4, y - 1.065) < .068)
        c = np.where((snout & (k != 2) & (k != 4))[:, None], spot, c)
        nose = front & (np.hypot(x / 1.5, y - 1.105) < .023)
        c = np.where(nose[:, None], v(.2, .12, .13), c)
        mouth = front & (np.hypot(x / 1.35, np.maximum(y - 1.03, (1.03 - y) * .8)) < .045)  # Bouche ouverte : ils crient.
        c = np.where(mouth[:, None], np.where((y < 1.012)[:, None], v(1.0, .5, .5), v(.45, .12, .14)), c)
        return c, .75, 0.0, 0.0, 0 * x

    def horn(x, tall, wide, lean, y=1.3):  # Oreille, d'un côté ou de l'autre.
        def one(s):
            shape, cage = spin([(-.03, wide * .8), (tall * .4, wide), (tall * .85, wide * .55), (tall, wide * .1)], 5)
            r = V.rot(z=-s * lean)
            at = v(x + s * .115, y, .0)
            cage.points, cage.normals = cage.points @ r.T + at, cage.normals @ r.T
            return (lambda p: shape((p - at) @ r)), cage
        return [one(-1), one(1)]
    ears = [blob((X[i] + s * .155, 1.31, .01), (.075, .075, .05)) for i in (0, 4) for s in (-1, 1)] + horn(X[1], .42, .055, 9, 1.32) + horn(X[2], .2, .085, 14, 1.27) + horn(X[3], .13, .07, 26, 1.28)

    def ear(p):
        k, x, c, spot = pick(p, furs, dark)
        inner = (p[:, 2] < -.02) & (np.abs(np.abs(x) - .13 - .15 * np.maximum(p[:, 1] - 1.35, 0)) < .034) & (k != 4)
        return np.where((inner | (k == 4) | ((k == 2) & (p[:, 1] > 1.42)))[:, None], np.where((k == 2)[:, None], v(.25, .14, .12), spot), c), .8, 0.0, 0.0, 0 * x
    arms = []
    for i, x in enumerate(X):
        for s in (-1, 1):
            up = (i + (s > 0)) % 3 != 0
            arms.append(([(x + s * .13, .8, 0), (x + s * .25, .77, 0), (x + s * .42, .9 if up else .52, -.08), (x + s * (.44 if up else .3), 1.36 if up else .42, -.12 if up else -.32)], [.075, .075, .07, .09]))

    def sleeve(p):
        k, x, shirt, fur, spot = pick(p, shirts, furs, dark)
        bare = (p[:, 1] > 1.08) | ((p[:, 1] < .5) & (p[:, 2] < -.14))
        return np.where(bare[:, None], np.where((k == 4)[:, None], spot, fur), shirt), .8, 0.0, 0.0, 0 * x
    hats = [spin([(1.33, .2), (1.36, .3), (1.385, .19), (1.49, .17), (1.52, .03)], 8, (X[0], 0, 0), start=True), spin([(1.36, .13), (1.37, .15), (1.46, .11), (1.5, .02)], 7, (X[3], 0, 0), start=True)]

    def straw(p):
        k, x, shirt = pick(p, shirts)
        band = (p[:, 1] > 1.385) & (p[:, 1] < 1.43)
        c = np.where((k == 0)[:, None], v(1.0, .87, .55), v(.95, .25, .2))
        return np.where((band & (k == 0))[:, None], v(.95, .25, .2), c), .8, 0.0, 0.0, .006 * np.sin(p[:, 1] * 120)
    return bake("rangee", [
        lambda: made("corps", *group(*[spin([(-.02, .26), (.12, .33), (.36, .315), (.68, .25), (.96, .13)], 8, (x, 0, 0)) for x in X]), dress),
        lambda: limb("bras", arms, sleeve, 4),
        lambda: made("tetes", *group(*[blob((x, 1.13, 0), (.24, .235, .21), 3) for x in X]), face, density=2.4),
        lambda: made("oreilles", *group(*ears), ear),
        lambda: made("chapeaux", *group(*hats), straw)], 1024, (.5, .2))


# --- Signalisation
def drapeau():
    rows = [[(.12, y - .10 * k, .04 * np.sin(k * 1.3)) if k == 0 else (.12 + k * .33, y - .07 * k, .13 * np.sin(k * 1.4 + y * .3)) for k in range(5)] for y in (6.9, 5.8, 4.7, 3.6, 2.5)]
    return bake("drapeau", [
        lambda: made("mat", *spin([(-.3, .1), (3.0, .09), (7.1, .06), (7.16, .15), (7.34, .13), (7.42, .03)], 7, cuts=(1, 2)), lambda p: flat(p, np.where((p[:, 1] > 7.12)[:, None], v(1, .77, .28), v(.93, .92, .88)), .4), density=.5),
        lambda: made("voile", *skin([rows], .03), lambda p: flat(p, np.where((np.mod(np.floor((p[:, 1] + p[:, 0] * .5) / .8), 2) == 0)[:, None], v(*RED), v(*WHITE)), .9, 0.0, .02 * noise(p * 6)))], 512)


def _board(name, art, half=3.5, low=1.85, high=4.15):
    frame = [((-half - .22, low - .2, -.1), (half + .22, low, .12)), ((-half - .22, high, -.1), (half + .22, high + .2, .12)), ((-half - .22, low, -.1), (-half, high, .12), ("-y", "+y")), ((half, low, -.1), (half + .22, high, .12), ("-y", "+y"))]
    posts = [((s * half * .72 - .13, -.3, .1), (s * half * .72 + .13, high, .34), ("-y",)) for s in (-1, 1)] + [((-half * .85, low + .5, .1), (half * .85, low + .72, .2)), ((-half * .85, high - .7, .1), (half * .85, high - .48, .2))]

    def board(p):
        x, y = p[:, 0] / half, (p[:, 1] - (low + high) / 2) / ((high - low) / 2)
        c = art(x, y, p)
        plank = smoothstep(.05, .0, np.abs(np.mod(p[:, 1] / .29, 1) - .5) * .29 * 0 + np.minimum(np.mod(p[:, 1], .29), .29 - np.mod(p[:, 1], .29)))
        worn = .5 * smoothstep(.68, .74, fbm(p * v(1.2, 4, 1.2) + 9))
        c = mix(c * (1 - .25 * plank)[:, None], full((.62, .45, .3), p), worn * .55)
        c = np.where((p[:, 2] > .02)[:, None], v(.45, .31, .2) * (.7 + .5 * noise(p * v(1, 9, 1)))[:, None], c)
        return c, .75, 0.0, 0.0, -.012 * plank - .005 * worn
    return bake(name, [
        lambda: made("affiche", *boxes([((-half, low, -.06), (half, high, .06), ("-x", "+x", "-y", "+y"))]), board, density=1.3),
        lambda: made("cadre", *boxes(frame), wood((.55, .35, .2), 0, .2, 1)),
        lambda: made("poteaux", *boxes(posts), wood((.42, .28, .18), 1, .26, 0), density=.7)], 512)


def panneau_citron():
    def art(x, y, p):
        a = np.arctan2(y * .66, x * 2)
        c = np.where((np.mod(a * 12 / np.pi, 2) < 1)[:, None], v(.09, .48, .5), v(.14, .6, .6))
        r = np.hypot(x * 2.6, y * 1.25)
        c = np.where((r < 1.05)[:, None], v(*WHITE), c)
        c = np.where((np.hypot(x * 2.1 / 1.0, y * 1.45) + .12 * np.abs(x * 3) ** 3 < .9)[:, None], v(1, .78, .1), c)
        shine = np.hypot(x * 3 + .3, y * 1.6 - .32) < .17
        c = np.where(shine[:, None], v(1, .95, .6), c)
        for s in (-1, 1):  # Deux feuilles.
            u, w = (x * s - .3) * 3, y - .45 - (x * s - .3) * 1.1
            c = np.where(((np.abs(u) < .75) & (np.abs(w) < .22 * np.sqrt(np.clip(1 - (u / .75) ** 2, 0, 1))))[:, None], v(.13, .4, .16), c)
        return np.where((np.abs(np.abs(x) - .93) < .02)[:, None], v(*WHITE), c)
    return _board("panneau_citron", art)


def panneau_voile():
    def art(x, y, p):
        c = mix(full((1, .74, .3), p), full((.95, .42, .25), p), smoothstep(-.2, 1, y))
        c = np.where((np.hypot(x * 1.5 - .6, y - .1) < .42)[:, None], v(1, .93, .62), c)
        wave = -.38 + .09 * np.sin(x * 14)
        c = np.where((y < wave)[:, None], v(.06, .38, .52), c)
        c = np.where((y < wave - .28)[:, None], v(.04, .28, .43), c)
        sail = (y > -.25) & (x > -.48) & ((x + .48) * 1.7 < (.85 - y) * .62)
        jib = (y > -.25) & (x < -.52) & ((-.52 - x) * 1.7 < (.7 - y) * .45)
        c = np.where((sail | jib)[:, None], v(*WHITE), c)
        hull = (y < -.28) & (y > -.5) & (np.abs(x + .45) < .36 + (y + .28) * .5)
        return np.where(hull[:, None], v(.75, .13, .1), c)
    return _board("panneau_voile", art)


def _arrow(name, way, back, sign):
    """`way` : +1 vers la droite du pilote, qui voit -X à sa droite."""
    def art(x, y, p):
        u = -x * way * 1.45
        c = full(back, p)
        for shift in (-.85, 0, .85):
            d = u - shift + np.abs(y) * .62
            c = np.where(((d > -.06) & (d < .36) & (np.abs(y) < .72))[:, None], v(*sign), c)
        return np.where((np.maximum(np.abs(x) * 1.45 - .52, np.abs(y)) > .88)[:, None], v(*sign), c)
    return _board(name, art, 1.35, 1.15, 2.85)


def fleche_droite():
    return _arrow("fleche_droite", 1, (.78, .11, .09), WHITE)


def fleche_gauche():
    return _arrow("fleche_gauche", -1, (.78, .11, .09), WHITE)


def detour_droite():
    return _arrow("detour_droite", 1, (.1, .38, .36), (1, .83, .3))


def detour_gauche():
    return _arrow("detour_gauche", -1, (.1, .38, .36), (1, .83, .3))


def _fork(name, side):
    def art(x, y, p):
        u = -x
        c = np.where((u * side > 0)[:, None], v(1, .8, .17), v(.95, .94, .9))
        for s in (-1, 1):
            d = (u * s - .5) * 1.9 + np.abs(y) * .6
            c = np.where(((d > -.1) & (d < .28) & (np.abs(y) < .66))[:, None], v(.12, .15, .2), c)
        return np.where((np.abs(x) < .025)[:, None], v(.12, .15, .2), c)
    board = _board(name, art, 1.9, 2.4, 3.7)
    return board


def fourche_droite():
    return _fork("fourche_droite", 1)


def fourche_gauche():
    return _fork("fourche_gauche", -1)


def pneus():
    spots = [(x * 1.03 - 1.55 + (.5 if y == 2 else 0), .17 + y * .335, x, y) for y in range(3) for x in range(4 if y < 2 else 3)]
    ring = [(-.165, .3), (-.165, .46), (-.08, .52), (.08, .52), (.165, .46), (.165, .3), (-.165, .3)]
    pairs = []
    for x, y, i, j in spots:
        tyre = V.ring((x, y, 0), (0, 1, 0), .4, .13)
        solid = M.revolve([(-.165, .46), (-.08, .52), (.08, .52), (.165, .46)])
        shape = lambda p, c=v(x, y, 0): np.maximum(solid(p - c), .3 - np.hypot(p[:, 0] - c[0], p[:, 2]))
        cage = moved(turned([(-.165, .3), (-.165, .46), (-.08, .52), (.08, .52), (.165, .46), (.165, .3)], 10), (x, y, 0))
        pairs.append((shape, cage))

    def rubber(p):
        row = np.floor(p[:, 1] / .335)
        col = np.floor((p[:, 0] + 2.07 - np.where(row == 2, .5, 0)) / 1.03)
        k = np.mod(row + col, 2) == 0
        r = np.hypot(p[:, 0] - (col * 1.03 - 1.55 + np.where(row == 2, .5, 0)), p[:, 2])
        a = np.arctan2(p[:, 2], p[:, 0] - (col * 1.03 - 1.55 + np.where(row == 2, .5, 0)))
        tread = (r > .47) * (np.abs(np.mod(a * 9 / np.pi + 3 * np.abs(p[:, 1] - .17 - row * .335), 1) - .5) < .14)
        c = np.where(k[:, None], np.where((row == 1)[:, None], v(*WHITE), v(*RED)), v(.11, .11, .12))
        dirt = smoothstep(.45, .75, fbm(p * 3))
        return mix(c, full((.45, .36, .26), p), dirt * .35) * (1 - .35 * tread)[:, None], .82, 0.0, 0.0, -.02 * tread
    return bake("pneus", [lambda: made("pile", *group(*pairs), rubber)], 512, (.4, .15))


# --- Port
def _hull(stations, sides=7):
    """Coque ouverte : (z, demi-largeur, fond, plat-bord), de la proue à la poupe."""
    rows = []
    for z, wide, low, high in stations:
        a = np.linspace(-np.pi / 2, np.pi / 2, sides)
        rows.append([(wide * np.sign(np.sin(t)) * abs(np.sin(t)) ** .6, high - (high - low) * max(np.cos(t), 0) ** .6, z) for t in a])
    return rows


def _lid(stations, drop):
    return [[(-wide * .97, high - drop, z), (0, high - drop + .04, z), (wide * .97, high - drop, z)] for z, wide, low, high in stations]


def voilier():
    st = [(-5.0, .06, 1.25, 1.62), (-4.3, .5, .45, 1.55), (-2.9, 1.05, .1, 1.45), (-.5, 1.42, -.1, 1.38), (1.8, 1.35, -.05, 1.38), (3.7, 1.02, .2, 1.45)]
    hull = _hull(st)
    stern = [[(x, y, 3.7) for x, y, _ in hull[-1]], [(x * .98, 1.45, 3.7) for x, y, _ in hull[-1]]]
    main, jib = [], []
    for t in np.linspace(0, .985, 6):
        w, y = 4.3 * (1 - t), 2.75 + 9.1 * t
        main.append([(.05 + .55 * np.sin(np.pi * k) * (1 - .5 * t), y + .12 * k, -.62 + w * k) for k in np.linspace(0, 1, 5)])
        w, y = 3.3 * (1 - t), 2.1 + 8.2 * t
        jib.append([(.04 + .42 * np.sin(np.pi * k) * (1 - .4 * t), y, -4.75 + 3.75 * t + w * k) for k in np.linspace(0, 1, 4)])

    def planks(p):
        y = p[:, 1]
        c = np.where((y > 1.28)[:, None], v(.52, .3, .16), np.where((y > 1.12)[:, None], v(.1, .3, .44), v(.96, .95, .91)))
        c = np.where((y < .28)[:, None], v(.55, .13, .1), c)
        seam = smoothstep(.03, 0, np.abs(np.mod(y / .2, 1) - .5) * .2)
        return c * (.88 + .14 * fbm(p * 1.3) - .12 * seam)[:, None], .4, 0.0, 0.0, -.012 * seam

    def sail(p):
        seam = smoothstep(.04, 0, np.abs(np.mod(p[:, 1] / 1.45, 1) - .5) * 1.45)
        return full((.97, .95, .9), p) * (.92 + .1 * fbm(p) - .14 * seam)[:, None], .9, 0.0, 0.0, .03 * seam + .04 * noise(p * 1.4)
    band = lambda p: ((p[:, 1] > 4.3) & (p[:, 1] < 6.0)).astype(F)
    ropes = [[(0, 11.9, -.8), (0, 6.5, -3.0), (0, 1.6, -4.95)], [(0, 11.9, -.8), (0, 6.5, 1.5), (0, 1.5, 3.65)]] + [[(0, 9.6, -.8), (s * .75, 5.4, -.75), (s * 1.36, 1.4, -.7)] for s in (-1, 1)]
    return bake("voilier", [
        lambda: made("coque", *skin([hull, stern], .03, False), planks),
        lambda: made("pont", *skin([_lid(st, .16)[::-1]], .03, False), wood((.7, .49, .29), 2, .16, 0), density=.8),
        lambda: made("cabine", *boxes([((-.72, 1.2, -.3), (.72, 1.95, 1.7), ("-y",)), ((-.8, 1.95, -.4), (.8, 2.05, 1.8))]), paint((lambda p: p[:, 1] > -9, WHITE), (lambda p: (np.abs(p[:, 1] - 1.62) < .15) & (np.abs(np.mod(p[:, 2] / .62, 1) - .5) < .36), (.1, .2, .26)), (lambda p: p[:, 1] > 1.94, (.6, .38, .2))), density=.9),
        lambda: made("greement", *group(spin([(1.2, .12), (6, .1), (12.0, .06), (12.05, .01)], 6, (0, 0, -.8)), tubes([[(0.02, 2.6, -.7), (.05, 2.65, 1.5), (.05, 2.75, 3.75)]], .075, 5)), wood((.6, .4, .22), 1, .5, 0), density=.7),
        lambda: made("haubans", *tubes(ropes, .04, 3), iron((.3, .3, .32)), density=.5),
        lambda: made("voiles", *skin([main, jib], .03), sail, band, .8)], 1024)


def canot():
    st = [(-2.7, .05, .62, .98), (-2.1, .48, .25, .86), (-.8, .85, .02, .72), (.8, .88, .0, .7), (2.0, .66, .14, .78)]
    hull = _hull(st)
    stern = [[(x, y, 2.0) for x, y, _ in hull[-1]], [(x * .98, .78, 2.0) for x, y, _ in hull[-1]]]

    def side(p):
        y = p[:, 1]
        seam = smoothstep(.025, 0, np.abs(np.mod(y / .17, 1) - .5) * .17)
        c = np.where((y > .58)[:, None], v(.95, .93, .87), v(.92, .92, .92))
        inner = p[:, 1] > 99
        return c * (.86 + .18 * fbm(p * 2) - .15 * seam)[:, None], .5, 0.0, 0.0, -.015 * seam
    oars = [[(s * .55, .8, 1.6), (s * .5, .75, 0), (s * .45, .8, -1.5)] for s in (-1, 1)]
    return bake("canot", [
        lambda: made("coque", *skin([hull, stern], .035), side, lambda p: (p[:, 1] < .58).astype(F)),
        lambda: made("bancs", *boxes([((-.8, .5, -.75), (.8, .58, -.4)), ((-.82, .5, .7), (.82, .58, 1.1)), ((-.3, .68, -2.2), (.3, .74, -1.7))]), wood((.68, .46, .27), 0, .2, 2)),
        lambda: made("rames", *tubes(oars, .04, 4), wood((.76, .58, .36), 2, .3, 0))], 512)


def ponton():
    """Tronçon de 12 m, tablier à 1,3 m, vers -Z."""
    luck = [np.sin(i * 7.7) * 43.3 % 1 for i in range(24)]
    planks = [((-1.8 - .12 * luck[i], 1.12 + .03 * luck[-i], -.5 * i - .46), (1.8 + .12 * luck[(i * 5) % 24], 1.26 + .03 * luck[-i], -.5 * i), ("-y",)) for i in range(24)]
    posts = [(s * 1.78, z) for s in (-1, 1) for z in (-1.0, -7.0)]
    ropes = [[(s * 1.78, 1.95, -1), (s * 1.78, 1.55, -2.5), (s * 1.78, 1.42, -4), (s * 1.78, 1.55, -5.5), (s * 1.78, 1.95, -7)] for s in (-1, 1)] + [[(s * 1.78, 1.95, -7), (s * 1.78, 1.55, -8.5), (s * 1.78, 1.42, -10), (s * 1.78, 1.55, -11.5), (s * 1.78, 1.95, -13)] for s in (-1, 1)]

    def pole(p):
        c, r, m, g, h = bark((.42, .29, .19))(p)
        c = mix(c, full((.14, .24, .12), p), smoothstep(.75, .1, p[:, 1]))
        return np.where((p[:, 1] > 2.02)[:, None], v(.93, .91, .84), c), r, m, g, h
    return bake("ponton", [
        lambda: made("tablier", *boxes(planks), wood((.66, .47, .3), 0, .5, 2)),
        lambda: made("longerons", *boxes([((s * 1.3 - .14, .86, -12), (s * 1.3 + .14, 1.12, 0), ("+y",)) for s in (-1, 1)]), wood((.4, .28, .18), 2, .4, 1), density=.5),
        lambda: made("pieux", *group(*[spin([(-2.8, .2), (.5, .2), (2.0, .19), (2.03, .24), (2.16, .2), (2.22, .02)], 7, (x, 0, z)) for x, z in posts]), pole, density=.8),
        lambda: made("cordage", *tubes(ropes, .045, 4), cord(), density=.7)], 512)


def cord(colour=(.8, .66, .42)):
    def f(p):
        twist = np.abs(np.sin((p[:, 0] + p[:, 1] + p[:, 2]) * 38))
        return full(colour, p) * (.6 + .45 * twist)[:, None], .95, 0.0, 0.0, .015 * twist
    return f


def amarre():
    """Anneau de fer et rouleau de cordage contre la barrière."""
    def coil(big, y, z, tilt):
        a = np.linspace(0, 2 * np.pi, 9)
        return [(np.cos(t) * big + .02 * tilt, y + np.sin(t) * big, z + tilt * .05 * np.sin(t)) for t in a]
    return bake("amarre", [
        lambda: made("fer", *group(spin([(.5, .03), (.56, .12), (.68, .12), (.74, .03)], 8, (0, 0, -.05)), tubes([coil(.13, .52, -.13, 1)], .035, 5)), iron((.16, .17, .19))),
        lambda: made("corde", *tubes([coil(.2, .33, -.15, 1), coil(.215, .31, -.22, -1), coil(.17, .35, -.27, 2)], .042, 5), cord())], 256)


def pieux():
    """Bord d'un ponton rompu : trois pieux moussus, cordage et contrefiche, le long de -Z."""
    pairs = [spin([(-7.4, .38), (-1, .38), (1.6 - .9 * i, .42), (1.72 - .9 * i, .34), (1.76 - .9 * i, .03)], 9, (.05 * i, 0, 2.2 - 2.6 * i)) for i in range(3)]

    def pole(p):
        c, r, m, g, h = bark((.47, .33, .22))(p)
        moss = smoothstep(-.6, -2.2, p[:, 1] + .8 * (noise(p * 2) - .5))
        return mix(c, full((.16, .27, .1), p), moss * .85), r, m, g, h
    coils = []
    for i in range(3):
        for k in range(3):
            a = np.linspace(0, 2 * np.pi, 10)
            coils.append([(.05 * i + np.cos(t) * .46, .75 - .9 * i + .11 * k + .02 * np.sin(t), 2.2 - 2.6 * i + np.sin(t) * .46) for t in a])
    coils.append([(0, .95, 1.75), (.12, .25, .9), (.05, .05, 0)])
    return bake("pieux", [
        lambda: made("pieux", *group(*pairs), pole),
        lambda: made("cordes", *tubes(coils, .06, 4), cord()),
        lambda: made("contrefiche", *tubes([[(0, -.9, 2.2), (0, -3, .9), (0, -5.0, -.4)]], .15, 6), bark((.36, .25, .17)))], 512)


def planches():
    """Bout de tablier arraché, 6,5 m de large, vers le vide (-Z)."""
    parts = []
    for i in range(9):
        long = .7 + (np.sin(i * 7.7) * 91.3 % 1) * 1.9
        x = (i - 4) * .73
        parts.append(((x - .33, -.8 + .05 * np.sin(i * 3), -long), (x + .33, -.64 + .05 * np.sin(i * 3), 1.4)))

    def split(p):
        c, r, m, g, h = wood((.64, .45, .28), 2, .73, 0)(p)
        raw = smoothstep(-.5, -1.4, p[:, 2]) * smoothstep(.35, .7, noise(p * v(9, 2, 1.5)))
        return mix(c, full((.9, .72, .48), p), raw * .7), r, m, g, h + .04 * raw
    return bake("planches", [lambda: made("planches", *boxes(parts), split),
            lambda: made("traverse", *boxes([((-3.3, -1.1, .5), (3.3, -.8, .85), ("+y",))]), wood((.4, .28, .18), 0, .3, 1), density=.6)], 512)


def epave():
    """Caisse, planches, bouée et citrons à la dérive."""
    turn = lambda p, c, y, x: (p - v(*c)) @ V.rot(x=x, y=y)
    def loose(low, high, c, y, x):
        shape, cage = block(low, high), crate(low, high)
        r = V.rot(x=x, y=y)
        cage.points, cage.normals = cage.points @ r.T + v(*c), cage.normals @ r.T
        return (lambda p: shape(turn(p, c, y, x))), cage
    a = np.linspace(0, 2 * np.pi, 13)
    ring = [(-1.6 + .65 * np.cos(t), .14 + .06 * np.sin(t), 1.1 + .65 * np.sin(t)) for t in a]
    seats = [(.9 + i * .5, .08, -.8 - .3 * (i % 2)) for i in range(4)]
    return bake("epave", [
        lambda: made("caisse", *loose((-.8, -.6, -.6), (.8, .6, .6), (0, .1, 0), 28, 17), wood((.68, .48, .3), 0, .3, 1)),
        lambda: made("planches", *group(loose((-1.7, -.08, -.25), (1.7, .08, .25), (2.2, .06, 1.0), 40, 2), loose((-1.4, -.08, -.25), (1.4, .08, .25), (-1.8, .06, -1.1), -23, 2)), wood((.55, .38, .24), 0, .5, 2)),
        lambda: made("bouee", *tubes([ring], .2, 7), paint((lambda p: p[:, 0] > -99, RED), (lambda p: np.mod(np.arctan2(p[:, 2] - 1.1, p[:, 0] + 1.6) * 2 / np.pi + .25, 1) < .4, WHITE))),
        lambda: fruits("citrons", seats, .2, lemon)], 512)


# --- Arceau du viaduc, parapet d'aqueduc
def berceau():
    """Arche de pierre fleurie, 13,75 m de demi-ouverture, citrons en grappes."""
    H, S, R = 14.65, 4.0, 5.4
    a = np.linspace(0, np.pi, 17)
    line = [(-H, -.6), (-H, 1.7)] + [(-H * np.cos(t), S + R * np.sin(t)) for t in a] + [(H, 1.7), (H, -.6)]
    line = np.array(line, F)
    step = np.gradient(line, axis=0)
    out = np.stack([-step[:, 1], step[:, 0]], -1)
    out /= np.linalg.norm(out, axis=1)[:, None]
    away = far_from([[(*p, 0), (*q, 0), (*q, .001)] for p, q in zip(line[:-1], line[1:])])
    flat_ = lambda p: away(p * v(1, 1, 0))
    band = lambda half, thick: (lambda p: np.maximum(flat_(p) - thick, np.abs(p[:, 2]) - half))

    def rib(half, thick):
        inn, ext = line - out * thick, line + out * thick
        cages = []
        for low in range(0, len(line) - 1, 5):  # En tronçons : d'un seul tenant, la bande imposerait son échelle à toute la texture.
            k = slice(low, min(low + 6, len(line)))
            for z in (-1, 1):
                cages.append(plate([[(x, y, z * half) for x, y in inn[k]], [(x, y, z * half) for x, y in ext[k]]], (0, 0, z)))
            for edge, s in ((inn, -1), (ext, 1)):
                cages.append(plate([[(x, y, -half) for x, y in edge[k]], [(x, y, half) for x, y in edge[k]]], np.tile(np.concatenate([out[k] * s, 0 * out[k][:, :1]], -1), (2, 1))))
        return band(half, thick), join(*cages)

    def voussoir(p):
        ang = np.where(p[:, 1] > S, np.arctan2((p[:, 1] - S) / R, p[:, 0] / H) * 11.5, np.sign(p[:, 0]) * -p[:, 1])
        k = np.floor(ang / 1.15)
        d = (.5 - np.abs(ang / 1.15 - k - .5)) * 1.15
        g = 1 - smoothstep(.015, .06, d)
        t = hash2(k, 1.0)
        return stone(p, t, g, light=PALE), .85, 0.0, 0.0, M.rough_stone(p, g, d)
    lobes, seats = [], []
    for i in range(13):
        t = np.pi * (i + .5) / 13
        lobes.append(((-np.cos(t) * (H + .55), S + np.sin(t) * (R + .75), 0), (1.75, .8, 1.3)))
    for i in range(16):
        t = np.pi * (i + .5) / 16
        seats.append((-np.cos(t) * (H + .35), S + np.sin(t) * (R + .15) - .3, (1.25 if i % 2 else -1.25) + .15 * np.sin(i * 5)))
    feet = [((s * H - 1.2, -.5, -1.3), (s * H + 1.2, 1.1, 1.3), ("-y",)) for s in (-1, 1)] + [((s * H - 1.05, 3.75, -1.12), (s * H + 1.05, 4.1, 1.12)) for s in (-1, 1)] + [((-.65, S + R - .75, -1.15), (.65, S + R + .85, 1.15))]
    return bake("berceau", [
        lambda: made("arc", *rib(.85, .62), voussoir),
        lambda: made("socles", *boxes(feet), rock(1.2, .55, .04, light=PALE)),
        lambda: crown("feuillage", lobes, leaves(*LEAF, .3, BLOOM, .3), 60, .45, 2, .18, 47, density=.8),
        lambda: fruits("citrons", seats, .22, lemon)], 1024)


def parapet():
    """Module de 5,5 m : corniche, pilette, balustres dodus, bougainvilliers retombants vers -Z. Origine au bord du tablier."""
    turned_ = [(.14, .14), (.38, .2), (.76, .085), (1.0, .13)]
    return bake("parapet", [
        lambda: made("pierre", *boxes([((-2.75, -.4, -.28), (2.75, .16, .25), ("-x", "+x"))] + [((-3.15, .16, -.4), (-2.35, 1.5, .4), ("-y", "+y")), ((-3.27, 1.48, -.52), (-2.23, 1.78, .52))]), rock(1.1, .5, .035, light=PALE)),
        lambda: made("lisse", *boxes([((-2.4, .98, -.2), (2.4, 1.24, .2), ("-x", "+x"))]), rock(1.0, 1.0, .03, light=v(1, .95, .82)), density=.8),
        lambda: made("balustres", *group(*[spin(turned_, 6, (x, 0, 0)) for x in np.linspace(-1.85, 1.9, 5)]), rock(3, 3, .01, light=v(1, .95, .82)), density=.8),
        lambda: crown("fleurs", [((-.9, -.25, -.45), (1.5, .55, .5)), ((.9, -.6, -.42), (1.15, .8, .42)), ((1.3, -1.5, -.38), (.6, .85, .32))], leaves(*SUN, .22, BLOOM, .7), 14, .4, 2, .1, 53, puffs=7)], 512)


MODELS = {f.__name__: f for f in (tribune, rangee, drapeau, panneau_citron, panneau_voile, fleche_droite, fleche_gauche, detour_droite, detour_gauche, fourche_droite, fourche_gauche, pneus,
        voilier, canot, ponton, amarre, pieux, planches, epave, berceau, parapet)}
