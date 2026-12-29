"""Fonds marins, pour toutes les plongées : laminaire, posidonies, algue rouge. Racine à l'origine, dressées : le courant qui les couche
et les fait onduler est dans tracks/sculpt_motion.gdshaderinc (mouvement 13), qui suppose le pied au sol et la pointe en haut."""
import maconnerie as M
from maconnerie import *
from maconnerie import build as bake
from matieres import *



def _egg(c, r, n):
    """Ellipsoïde et sa cage."""
    shape = V.ellipsoid(c, r)
    return shape, ball(c, r, n).on(shape, settle=False)


def _frond(at, angle, high, wide, lean, wave, rows=7, ruffle=0.0):
    """Lame dressée : grille de rangs de trois points, vrillée, plus large au tiers de sa hauteur."""
    grid = []
    for t in np.linspace(0, 1, rows):
        a = angle + 1.1 * t * np.sin(wave)
        side, out = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(angle), 0, np.cos(angle)])
        spine = np.array(at, float) + out * (lean * high * t ** 1.5 + .05 * high * np.sin(t * 5 + wave)) + np.array([0, high * t, 0])
        w = wide * (.28 + 1.15 * np.sin(np.pi * min(t * .8 + .12, 1)) ** 1.2) * (1 - .9 * t ** 6)
        fold = np.cross(side, [0, 1, 0]) * w * .22
        curl = ruffle * w * np.sin(t * 17 + wave)
        grid.append([spine - side * w + fold + out * curl, spine, spine + side * w + fold - out * curl])
    return grid


def _blades(dark, light, tip, rib, veins):
    """Matière d'une lame, de la racine sombre à la pointe claire. `rib` : relief des stries (m), `veins` : leur serrage."""
    def f(p):
        t = np.clip(p[:, 1] / np.max([p[:, 1].max(), .5]), 0, 1)
        n = fbm(p * v(6, 1.2, 6))
        c = mix(full(dark, p), full(light, p), np.clip(t * 1.1 + .7 * (n - .5), 0, 1))
        c = mix(c, full(tip, p), smoothstep(.7, 1.0, t + .3 * (n - .5)))
        fine = noise(p * v(veins, 1.5, veins))
        return c * (.82 + .3 * fine)[:, None], .42 + .2 * n, 0.0, 0.0, rib * fine
    return f


def algue():
    """Laminaire : longues lames gaufrées, flotteurs et crampon de racines. 3,4 m."""
    M.SCALE = 8.0
    luck, fronds, floats = np.random.default_rng(3), [], []
    for i in range(7):
        a = i * 2.4
        at = (.2 * np.cos(a), .12, .2 * np.sin(a))
        fronds.append(_frond(at, a, 2.1 + 1.2 * ((i * 3) % 7) / 6, .17 + .05 * luck.random(), .16 + .1 * luck.random(), i * 1.7, 7, .35))
        if i % 2 == 0:
            floats.append(((.26 * np.cos(a), .42 + .05 * (i % 3), .26 * np.sin(a)), .07))
    roots = [([(0, .16, 0), (.18 * np.cos(a), .1, .18 * np.sin(a)), (.42 * np.cos(a), -.05, .42 * np.sin(a))], [.09, .04]) for a in np.arange(4) * 1.57]
    pods = [spin([(-r * 1.3, .012), (0, r * .95), (r * 1.3, .012)], 5, c) for c, r in floats]
    return bake("algue", [
        lambda: made("lames", *skin(fronds, .012, back=False), _blades((.1, .2, .07), (.34, .5, .13), (.72, .7, .24), .012, 16)),
        lambda: made("flotteurs", *group(*pods), lambda p: (full((.66, .6, .2), p), .35, 0.0, 0.0, 0 * p[:, 0]), density=.6),
        lambda: limb("crampon", roots, bark((.36, .28, .16)), 4)], 512)


def posidonie():
    """Touffe de posidonies : treize lames étroites, de 0,6 à 1,2 m."""
    M.SCALE = 4.0
    luck, fronds = np.random.default_rng(9), []
    for i in range(13):
        a, r = i * 2.4, .05 + .3 * np.sqrt(i / 13)
        fronds.append(_frond((r * np.cos(a), -.04, r * np.sin(a)), a + 1.57 + luck.random(), .6 + .62 * luck.random(), .035, .22 + .2 * luck.random(), i * 1.1, 4))
    return bake("posidonie", [lambda: made("lames", *skin(fronds, .007, back=False), _blades((.05, .2, .1), (.2, .52, .2), (.62, .74, .32), .004, 40))], 256)


def algue_rouge():
    """Algue rouge ramifiée, en éventail bas. 1,3 m."""
    M.SCALE = 4.0
    luck, fronds = np.random.default_rng(12), []
    for i in range(6):
        a = i * 1.05
        out = np.array([np.cos(a), 0, np.sin(a)])
        high = .75 + .45 * luck.random()
        fronds.append(_frond(out * .06, a - 1.57, high, .06, .42, i, 4))
        for k, (t, s) in enumerate(((.35, 1), (.5, -1), (.68, 1))):
            start = out * (.06 + .42 * high * t ** 1.5) + np.array([0, high * t, 0])
            fronds.append(_frond(start, a - 1.57 + s * .9, high * (.62 - .12 * k), .055, .55, i + k, 3, .3))
    return bake("algue_rouge", [lambda: made("rameaux", *skin(fronds, .009, back=False), _blades((.32, .03, .08), (.78, .12, .2), (1.0, .46, .4), .004, 30))], 256)


def _set(points, at, yaw=0.0, tilt=0.0, size=1.0):
    """Points d'un petit modèle : basculés vers l'arrière, tournés, agrandis puis posés en `at`."""
    q = np.asarray(points, float) * size
    y, z = q[..., 1] * np.cos(tilt) - q[..., 2] * np.sin(tilt), q[..., 1] * np.sin(tilt) + q[..., 2] * np.cos(tilt)
    x = q[..., 0]
    return np.stack([x * np.cos(yaw) + z * np.sin(yaw), y, -x * np.sin(yaw) + z * np.cos(yaw)], -1) + np.asarray(at, float)


def _valve(ribs=9, deep=.3, rows=5, scallops=.05):
    """Coquille en éventail, charnière à l'origine, ouverte vers -Z, bombée vers +Y, rayon 1."""
    grid = []
    for r in np.linspace(.06, 1, rows):
        line = []
        for k in range(ribs * 2 + 1):
            a = (k / (ribs * 2) - .5) * 2.5
            edge = r * (1 + scallops * (1 if k % 2 else -1) * r)
            line.append((edge * np.sin(a) * .98, deep * np.sin(np.pi * r) ** .75 * (1 - .55 * (a / 1.25) ** 2) + (.03 * r if k % 2 else 0), -edge * np.cos(a)))
        grid.append(line)
    return np.array(grid)


def _spiral(at, yaw, size, turns=2.6):
    """Coquillage en vis couché : tube conique enroulé."""
    t = np.linspace(0, 1, 15)
    a, grow = t * turns * 2 * np.pi, .12 + .88 * t ** 1.3
    line = np.stack([.3 * grow * np.cos(a), .3 * grow * np.sin(a) + .3, .75 - 1.15 * t], -1)
    return [tuple(q) for q in _set(line, at, yaw, 0, size)], [.05 * size, .13 * size, .3 * size]


def coquillages():
    """Coin de sable : deux coquilles Saint-Jacques, une vis, un petit buccin."""
    M.SCALE = 4.0
    fans = [((-.35, .02, .1), .5, 1.0, .42), ((.42, .0, -.25), -.7, .25, .34)]
    shells = [_set(_valve(5, rows=4), at, yaw, tilt, size) for at, yaw, tilt, size in fans]
    hinges = np.array([f[0] for f in fans], F)

    def pearl(p):
        r = np.min([length(p - h) for h in hinges], 0)
        ring = .5 + .5 * np.sin(r * 60)
        c = mix(full((.98, .86, .78), p), full((.93, .46, .42), p), np.clip(ring * .55 + .5 * r, 0, 1))
        return c * (.9 + .15 * noise(p * 20))[:, None], .3, 0.0, 0.0, .004 * ring
    whorls = [_spiral((.12, -.03, .42), 2.2, .5), _spiral((-.1, -.02, -.5), -.6, .34)]

    def horn(p):
        stripe = smoothstep(.45, .6, .5 + .5 * np.sin(p[:, 0] * 34 + p[:, 2] * 40 + 2 * noise(p * 8)))
        return mix(full((.97, .9, .76), p), full((.68, .38, .2), p), stripe * .8), .3, 0.0, 0.0, .004 * noise(p * v(40, 40, 40))
    return bake("coquillages", [
        lambda: made("eventails", *skin(shells, .012), pearl),
        lambda: limb("vis", whorls, horn, 5)], 256)


def benitier():
    """Bénitier entrouvert, manteau bleu et perle. La valve du haut (au-dessus du plan de la charnière) bat : mouvement 14."""
    M.SCALE = 6.0
    low = _set(_valve(5, .34, 5, .1) * [1, -1, 1], (0, .39, .55), 0, 0, 1.0)
    high = _set(_valve(5, .34, 5, .1), (0, .41, .55), 0, .62, 1.0)
    lips = [_set(_valve(5, .1, 3, .16) * [.86, 1, .86], (0, .36, .5), 0, .04, 1.0)]

    def shell(p):
        band = .5 + .5 * np.sin(length(p - v(0, .39, .55)) * 24 + noise(p * 5))
        c = mix(full((.93, .89, .78), p), full((.63, .54, .43), p), band * .6 + .4 * (fbm(p * 6) - .5))
        return c, .7, 0.0, 0.0, .014 * band

    def mantle(p):
        spots = smoothstep(.55, .7, noise(p * 16))
        return mix(full((.08, .36, .72), p), full((.25, .95, .85), p), spots), .25, 0.0, .1 * spots, .006 * spots
    return bake("benitier", [
        lambda: made("bas", *skin([low], .03), shell),
        lambda: made("haut", *skin([high], .03), shell),
        lambda: made("manteau", *skin(lips, .03), mantle),
        lambda: made("perle", *spin([(-.13, .02), (-.08, .1), (.02, .13), (.1, .08), (.13, .02)], 8, (0, .5, -.02)), lambda p: (full((.98, .95, .92), p), .08, .1, .12, 0 * p[:, 0]))], 512)


def etoile_mer():
    """Étoile de mer posée à plat, bras légèrement courbés. 0,9 m."""
    M.SCALE = 3.0
    arms = []
    for i in range(5):
        a = i * 2 * np.pi / 5
        arms.append(([(0, .05, 0), (.22 * np.cos(a), .06, .22 * np.sin(a)), (.45 * np.cos(a + .18), .025, .45 * np.sin(a + .18))], [.14, .1, .03]))

    def hide(p):
        r = np.hypot(p[:, 0], p[:, 2])
        d, edge, tone = cells(p, .055)
        dots = smoothstep(.45, .2, d)
        c = mix(full((.95, .42, .12), p), full((.85, .2, .14), p), np.clip(r * 2, 0, 1))
        return mix(c, full((1.0, .84, .55), p), dots * .8), .7, 0.0, 0.0, .009 * dots
    return bake("etoile_mer", [lambda: limb("bras", arms, hide, 6)], 256)


def crabe():
    """Crabe rouge, 0,9 m d'envergure. Pinces au-delà de 0,2 m en avant (-Z), pattes au-delà de 0,26 m de l'axe : mouvement 15."""
    M.SCALE = 3.0
    legs = []
    for s in (-1, 1):
        for k, z in enumerate((-.06, .06, .18)):
            legs.append(([(s * .2, .2, z), (s * .37, .3, z * 1.5), (s * .5, .0, z * 2.2)], [.035, .02]))
        legs.append(([(s * .18, .2, -.14), (s * .33, .24, -.27), (s * .24, .3, -.4)], [.04, .035]))
    claws = []
    for s in (-1, 1):
        claws.append(([(s * .24, .29, -.36), (s * .2, .34, -.5), (s * .11, .36, -.58)], [.075, .06, .015]))
        claws.append(([(s * .26, .3, -.4), (s * .3, .36, -.52), (s * .25, .4, -.6)], [.05, .035, .012]))
    eyes = [([(s * .07, .28, -.18), (s * .08, .42, -.21)], [.018, .018]) for s in (-1, 1)]
    red = lambda p: (mix(full((.86, .2, .1), p), full((1.0, .5, .26), p), np.clip(smoothstep(.16, .05, p[:, 1]) + .5 * (fbm(p * 9) - .5), 0, 1)), .4, 0.0, 0.0, .006 * noise(p * 22))
    return bake("crabe", [
        lambda: made("carapace", *_egg((0, .22, .02), (.29, .11, .21), 3), red),
        lambda: limb("pattes", legs, red, 4),
        lambda: limb("pinces", claws, red, 5),
        lambda: limb("yeux", eyes, red, 4),
        lambda: made("pupilles", *group(*[spin([(-.04, .01), (-.02, .035), (.02, .035), (.04, .01)], 6, (s * .08, .44, -.21)) for s in (-1, 1)]), lambda p: (np.where((p[:, 2] < -.228)[:, None], v(.03, .03, .04), v(.97, .97, .95)), .15, 0.0, 0.0, 0 * p[:, 0]))], 256)


FISH = [(0, 0, 0), (.62, .22, .35), (-.55, .3, .42), (.2, -.36, .62), (-.3, .58, .95), (.85, -.12, 1.05), (-.95, -.15, 1.1), (.35, .4, 1.35), (-.25, -.3, 1.6), (.95, .5, 1.75), (-.8, .28, 1.85)]


def banc():
    """Banc de onze poissons, le nez vers -Z. Leur couleur vient du jeu ; le ventre et la bande restent clairs."""
    M.SCALE = 8.0
    size = [1 + .25 * np.sin(i * 2.7) for i in range(len(FISH))]
    middle = np.array([(x, y, z - .9) for x, y, z in FISH], F)
    bodies = [_egg(c, (.075 * k, .15 * k, .27 * k), 2) for c, k in zip(middle, size)]
    fins = []
    for (x, y, z), k in zip(middle, size):
        fins.append([[(x, y - .03 * k, z + .22 * k), (x, y + .03 * k, z + .22 * k)], [(x, y - .15 * k, z + .43 * k), (x, y + .15 * k, z + .43 * k)]])
        fins.append([[(x, y + .12 * k, z - .1 * k), (x, y + .12 * k, z + .14 * k)], [(x, y + .23 * k, z + .06 * k), (x, y + .19 * k, z + .2 * k)]])

    def seat(p):
        which = np.argmin(np.stack([length(p - c) for c in middle]), 0)
        return (p - middle[which]) / np.array(size, F)[which][:, None]

    def light(q):
        return np.clip(smoothstep(-.03, -.08, q[:, 1]) + smoothstep(.045, .025, np.abs(q[:, 2] + .06)), 0, 1)

    def scales_(p):
        q = seat(p)
        c = mix(full((.9, .9, .9), p), full((.98, .98, .95), p), light(q))
        eye = np.hypot(q[:, 1] - .03, q[:, 2] + .17)
        c = np.where((eye < .034)[:, None], v(1, 1, 1), c)
        c = np.where((eye < .02)[:, None], v(.02, .02, .03), c)
        return c, .25, 0.0, 0.0, .003 * noise(p * v(60, 60, 60))
    return bake("banc", [
        lambda: made("corps", *group(*bodies), scales_, lambda p: (1 - light(seat(p))) * (np.hypot(seat(p)[:, 1] - .03, seat(p)[:, 2] + .17) > .036)),
        lambda: made("nageoires", *skin(fins, .012), lambda p: (full((.85, .85, .85), p), .4, 0.0, 0.0, .004 * np.sin(p[:, 1] * 160)), lambda p: 1.0 + 0 * p[:, 0])], 512)


def tortue():
    """Tortue marine, 1,7 m, le nez vers -Z. Palettes avant au-delà de 0,45 m de l'axe : mouvement 17."""
    M.SCALE = 6.0
    fins = []
    for s in (-1, 1):
        fins.append([[(s * .4, -.02, -.5), (s * .42, -.03, -.18)], [(s * .75, .0, -.52), (s * .78, -.01, -.2)], [(s * 1.08, .02, -.3), (s * 1.06, .01, -.06)], [(s * 1.3, .03, .06), (s * 1.24, .03, .14)]])
        fins.append([[(s * .3, -.04, .42), (s * .2, -.04, .62)], [(s * .52, -.04, .68), (s * .38, -.04, .82)], [(s * .58, -.03, .92), (s * .5, -.03, .97)]])

    def plates(p):
        d, edge, tone = cells(p * v(1, .6, 1), .27)
        joint = smoothstep(.09, .02, edge)
        c = mix(full((.3, .42, .16), p), full((.62, .55, .24), p), np.clip(.15 + tone * .8, 0, 1))
        c = mix(c, full((.93, .85, .55), p), joint * .8)
        return np.where((p[:, 1] < -.03)[:, None], v(.93, .87, .66), c), .35, 0.0, 0.0, .014 * (1 - joint)

    def skin_(p):
        d, edge, tone = cells(p, .1)
        c = mix(full((.88, .85, .62), p), full((.28, .42, .3), p), smoothstep(.04, .16, edge))
        eye = np.hypot(p[:, 1] - .06, p[:, 2] + .93) < .035
        return np.where((eye & (np.abs(p[:, 0]) > .06))[:, None], v(.03, .04, .05), c), .45, 0.0, 0.0, .005 * smoothstep(0, .15, edge)
    return bake("tortue", [
        lambda: made("carapace", *_egg((0, .03, .05), (.56, .25, .7), 4), plates),
        lambda: limb("tete", [([(0, 0, -.55), (0, .02, -.78), (0, .03, -.98), (0, .0, -1.1)], [.11, .12, .13, .06])], skin_, 8),
        lambda: made("palettes", *skin(fins, .022), skin_)], 512)


MODELS = {f.__name__: f for f in (algue, posidonie, algue_rouge, coquillages, benitier, etoile_mer, crabe, banc, tortue)}
