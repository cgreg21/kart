"""Riviera, demande du port : cité engloutie (portique, temple, triton, amphores, coffre, ancre, sous-marin, méduse) et bord de l'eau
(yacht, glacier, musoir de barrière). Origine au sol, avant vers -Z ; le portique enjambe la route."""
import maconnerie as M
from fonds_marins import _egg
from maconnerie import *
from maconnerie import build as bake
from matieres import *

MARBLE, PALE = (.93, .86, .7), (1, .97, .86)
GOLD, LAPIS = (.98, .72, .2), (.1, .36, .62)
CORAL, WEED = (.98, .38, .36), (.2, .5, .3)
WHITE, NAVY = (.97, .96, .93), (.09, .2, .36)
RED = (.88, .16, .13)


def antique(weed=2.6, wide=1.5, high=.9, joint=.05, coral=.7):
    """Marbre blond englouti : joints doux, algues au pied et sur les replats, taches de corail."""
    def f(p):
        g, t, b = courses(np.where(np.abs(p[:, 0]) > np.abs(p[:, 2]), p[:, 2], p[:, 0]), p[:, 1], wide, high, joint)
        c = mix(full(MARBLE, p), full(PALE, p), np.clip(.2 + .8 * t, 0, 1)) * (1 - .3 * g)[:, None]
        n = fbm(p * .7)
        green = smoothstep(.0, .5, n - .35 - .16 * np.clip(p[:, 1], 0, 9) / weed)
        c = mix(c, full(WEED, p) * (.8 + .5 * noise(p * 5))[:, None], .85 * green)
        spot = smoothstep(.8, .85, noise(p * 1.9 + 11)) * coral
        c = mix(c, mix(full(CORAL, p), full((1, .74, .3), p), smoothstep(.45, .55, noise(p * .5))) * (.85 + .3 * noise(p * 7))[:, None], spot)
        return c, .8, 0.0, 0.0, -.04 * g + .03 * b + .07 * spot * noise(p * 6) + .05 * green * noise(p * 5)
    return f


def fluted(top, seats, r=1.0):
    """Fûts cannelés, bague d'or et de lapis près du sommet."""
    base = antique()

    def f(p):
        c, rough, m, g, h = base(p)
        seat = np.array(seats, F)
        near = np.argmin(np.hypot(p[:, 0, None] - seat[None, :, 0], p[:, 2, None] - seat[None, :, 1]), 1)
        a = np.arctan2(p[:, 0] - seat[near, 0], p[:, 2] - seat[near, 1])
        groove = np.abs(np.sin(a * 6)) ** .6
        shaft = (p[:, 1] > .9) & (p[:, 1] < top - 1.1)
        c = np.where(shaft[:, None], c * (.7 + .34 * groove)[:, None], c)
        band = np.abs(p[:, 1] - (top - 1.7)) < .28
        c = np.where(band[:, None], np.where((np.mod(a * 6 / np.pi, 2) < 1)[:, None], full(GOLD, p), full(LAPIS, p)), c)
        return c, rough, .3 * band, 0.0, np.where(shaft, .09 * r * groove, h)
    return f


def shaft(x, z, high, r=1.0, whole=True, sides=12):
    line = [(-1.5, r * 1.5), (.35, r * 1.5), (.45, r * 1.25), (.8, r * 1.25), (.95, r)]
    line += [(high - 1.0, r * .86), (high - .75, r * .95), (high, r * 1.45)] if whole else [(high * .6, r * .93), (high - .3, r * .9), (high, r * .55), (high + .1, .05)]
    return spin(line, sides, (x, 0, z))


def portique():
    """Travée de la voie antique : deux colonnes de chaque côté de la route et une architrave à 7,2 m, rompue d'un bout. 25 m de large."""
    M.SCALE = 40.0
    seats = [(-11.6, -1.6), (11.6, -1.6), (-11.6, 1.6), (11.6, 1.6)]
    parts = [shaft(x, z, 7.2, .82, sides=10) for x, z in seats]
    beam = [((-13.2, 7.2, -2.5), (13.2, 8.3, 2.5)), ((-13.7, 8.3, -2.9), (8.2, 8.75, 2.9), ("-y",)), ((11.0, 8.3, -2.9), (13.7, 8.75, 2.9), ("-y",))]
    look = antique(5.0, 2.6, 1.1)

    def frieze(p):
        c, r, m, g, h = look(p)
        x, y = p[:, 0], p[:, 1]
        k = np.mod(x / 1.5, 1) - .5
        curl = np.abs(np.hypot(k * 1.5, y - 7.72) - .26) < .08
        wave = curl | (np.abs(y - 7.42 - .1 * np.sin(x * 4.2)) < .05)
        face = (np.abs(p[:, 2]) > 2.4) & (y < 8.2) & (y > 7.25)
        back = np.where((face & (np.abs(y - 7.72) < .44))[:, None], full(LAPIS, p) * (.85 + .3 * noise(p * 2))[:, None], c)
        c = np.where((face & wave)[:, None], full(GOLD, p), back)
        return c, r, .4 * (face & wave), 0.0, np.where(face & wave, .07, h)
    return bake("portique", [
        lambda: made("colonnes", *group(*parts), fluted(7.2, seats, .82)),
        lambda: made("architrave", *boxes(beam), frieze)], 1024)


def temple():
    """Temple en ruine, 17 x 13 m et 11 m de haut : façade à fronton encore debout, colonnes rompues derrière, fronton doré au soleil."""
    M.SCALE = 40.0
    steps = [((-9.4, -1.5, -7.4), (9.4, .5, 7.4), ("-y",)), ((-8.7, .5, -6.7), (8.7, 1.0, 6.7), ("-y",)), ((-8.0, 1.0, -6.0), (8.0, 1.5, 6.0), ("-y",))]
    tall = [(-6.6, -4.7), (-2.2, -4.7), (2.2, -4.7), (6.6, -4.7), (-6.6, -.6)]
    low = [(6.6, -.6, 4.2), (-6.6, 3.6, 5.2), (6.6, 3.6, 2.4), (-2.0, 3.9, 2.0)]
    up = v(0, 1.5, 0)

    def lift(pair):
        shape, cage = pair
        return lambda p: shape(p - up), moved(cage, up)
    cols = [lift(shaft(x, z, 6.6, .85, sides=10)) for x, z in tall] + [lift(shaft(x, z, h, .85, False, 10)) for x, z, h in low]
    beams = [((-8.0, 8.1, -5.8), (8.0, 9.1, -3.6)), ((-8.0, 8.1, -3.6), (-5.2, 9.1, .8), ("-z",)), ((-8.4, 9.1, -6.2), (8.4, 9.45, -3.2), ("-y",))]
    cella = [((-3.2, 1.5, 1.4), (3.4, 5.6, 2.2), ("-y",)), ((-3.2, 1.5, 2.2), (-2.4, 4.1, 5.4), ("-y", "-z"))]
    tri = lambda z: [[(-8.2, 9.45, z), (0, 9.45, z), (8.2, 9.45, z)], [(-4.1, 11.0, z), (0, 11.2, z), (4.1, 11.0, z)], [(-.3, 12.5, z), (0, 12.55, z), (.3, 12.5, z)]]
    slope = [[(-8.6, 9.4, -6.3), (-.0, 12.9, -6.3), (8.6, 9.4, -6.3)], [(-8.6, 9.4, -3.1), (0, 12.9, -3.1), (8.6, 9.4, -3.1)]]
    look = antique(3.4, 2.2, 1.0)

    def sun(p):
        """Tympan de lapis, soleil et vagues d'or."""
        c, r, m, g, h = look(p)
        x, y = p[:, 0], p[:, 1] - 10.6
        d, a = np.hypot(x, y), np.arctan2(x, y)
        gold = (d < .62) | ((d < 1.15) & (d > .74) & (np.abs(np.mod(a * 12 / (2 * np.pi), 1) - .5) < .26)) | ((np.abs(x) > 1.6) & (np.abs(p[:, 1] - 9.95 - .16 * np.sin(np.abs(x) * 3.4)) < .1))
        c = np.where(gold[:, None], full(GOLD, p), full(LAPIS, p) * (.8 + .35 * noise(p * 1.6))[:, None])
        return c, .5, .4 * gold, 0.0, .07 * gold
    return bake("temple", [
        lambda: made("degres", *boxes(steps + cella), look),
        lambda: made("colonnes", *group(*cols), fluted(8.1, [(x, z) for x, z in tall] + [(x, z) for x, z, _ in low], .85)),
        lambda: made("linteaux", *boxes(beams), look),
        lambda: made("tympan", *skin([tri(-5.6), tri(-3.8)], .12), sun),
        lambda: made("rampants", *skin([slope], .3), look)], 1024)


def triton():
    """Dieu de la mer à demi ensablé, 11 m : barbe en vagues, couronne de corail, trident doré. Bonhomme, pas menaçant."""
    M.SCALE = 30.0
    skin_look = antique(3.2, 9.0, 9.0, .01, 0.0)

    def body(p):
        c, r, m, g, h = skin_look(p)
        belt = np.abs(p[:, 1] - 4.7 + .25 * np.abs(p[:, 0])) < .16
        return np.where(belt[:, None], full(GOLD, p), c), r, .3 * belt, g, h

    def face(p):
        c, r, m, g, h = skin_look(p)
        x, y, front = np.abs(p[:, 0]), p[:, 1], p[:, 2] < -.4
        eye = np.hypot((x - .62) / .36, (y - 7.75) / .46)
        pupil = np.hypot((x - .56) / .19, (y - 7.72) / .27)
        c = np.where((front & (eye < 1))[:, None], full((1, 1, .96), p), c)
        c = np.where((front & (pupil < 1))[:, None], full((.05, .32, .42), p), c)
        c = np.where((front & (np.hypot(x - .48, y - 7.85) < .09))[:, None], full((1, 1, 1), p), c)
        smile = front & (np.abs(y - 6.55 - .22 * x * x) < .07) & (x < .72)
        cheek = front * smoothstep(.42, .1, np.hypot(x - 1.12, y - 7.05)) * .5
        c = mix(np.where(smile[:, None], full((.4, .16, .14), p), c), full(CORAL, p), cheek)
        return c, r, 0.0, 0.0, np.where(front & (eye < 1), .03, h * .3)

    def curls(p):
        k = np.sin(np.hypot(p[:, 0] * 1.0, p[:, 1] - 8.0) * 5 + 1.2 * np.sin(p[:, 0] * 2.6))
        c = mix(full((.1, .46, .5), p), full((.45, .85, .74), p), np.clip(.5 + .5 * k, 0, 1))
        return c, .6, 0.0, 0.0, .07 * k
    beard = [([(s * .15, 6.7, -1.35), (s * .5, 5.8, -1.75), (s * .25, 4.7, -1.75), (s * .55, 4.0, -1.6)], [.5, .62, .42, .16]) for s in (-1, 1)]
    beard += [([(s * 1.2, 7.1, -.85), (s * 1.45, 6.0, -1.2), (s * 1.15, 5.0, -1.45), (s * 1.5, 4.4, -1.35)], [.42, .52, .36, .15]) for s in (-1, 1)]
    beard += [([(s * .1, 6.95, -1.5), (s * .75, 6.85, -1.55), (s * 1.3, 7.15, -1.25)], [.22, .24, .13]) for s in (-1, 1)]
    hair = [([(s * 1.1, 8.9, .1), (s * 1.75, 8.0, .5), (s * 1.6, 6.8, .7), (s * 2.1, 5.9, .6)], [.6, .7, .55, .18]) for s in (-1, 1)] + [([(0, 9.3, .2), (0, 8.0, 1.25), (0, 6.2, 1.3)], [.7, 1.0, .3])]
    crown_ = []
    for k in range(7):
        a = 2 * np.pi * k / 7
        x, z = 1.15 * np.sin(a), 1.05 * np.cos(a)
        crown_ += [([(x, 9.0, z), (x * 1.2, 9.8, z * 1.2), (x * 1.15, 10.5 + .3 * np.sin(k * 3), z * 1.15)], [.2, .16, .12]), ([(x * 1.18, 9.7, z * 1.18), (x * 1.5, 10.2, z * 1.4 + .15)], [.13, .1])]
    arms = [([(2.3, 4.7, .1), (3.5, 3.6, -.3), (4.0, 4.6, -1.5), (4.1, 5.4, -1.8)], [.85, .75, .6, .5]), ([(-2.3, 4.7, .1), (-3.6, 3.2, -.2), (-3.5, 1.3, -1.2), (-3.0, -.4, -1.9)], [.85, .75, .6, .5])]
    fork = [([(4.1, -1.2, -1.85), (4.1, 9.6, -1.85)], [.2, .2]), ([(2.9, 11.9, -1.85), (2.95, 10.2, -1.85), (4.1, 9.5, -1.85), (5.25, 10.2, -1.85), (5.3, 11.9, -1.85)], [.12, .2, .24, .2, .12]), ([(4.1, 9.5, -1.85), (4.1, 12.4, -1.85)], [.22, .12])]
    gold = lambda p: (full(GOLD, p) * (.86 + .25 * noise(p * 3))[:, None], .32, .55, 0.0, .02 * noise(p * 4))
    return bake("triton", [
        lambda: made("buste", *group(_egg((0, 3.2, .2), (2.7, 3.0, 1.75), 4), _egg((0, -.2, .1), (2.3, 2.6, 1.6), 3)), body),
        lambda: limb("bras", arms, body, 8),
        lambda: made("tete", *group(_egg((0, 7.6, 0), (1.62, 1.95, 1.5), 5), _egg((0, 7.2, -1.52), (.34, .42, .36), 3)), face),
        lambda: limb("barbe", beard, curls, 7),
        lambda: limb("cheveux", hair, curls, 7),
        lambda: limb("couronne", crown_, lambda p: (full(CORAL, p) * (.85 + .3 * noise(p * 4))[:, None], .6, 0.0, 0.0, .03 * noise(p * 8)), 5),
        lambda: limb("trident", fork, gold, 7)], 1024)


def _jar(at, size, tip=0.0, yaw=0.0):
    """Amphore à la place voulue ; `tip` : couchée (degrés). Rend la panse et ses anses."""
    line = [(0, .08), (.12, .2), (.7, .46), (1.25, .5), (1.62, .3), (1.8, .17), (2.1, .17), (2.18, .25), (2.24, .24), (2.24, .12), (2.0, .1)]
    shape, cage = spin([(y * size, r * size) for y, r in line], 10)
    turn = V.rot(x=tip, y=yaw)
    place = v(*at)
    out = Cage(cage.points @ turn.T + place, cage.faces, cage.seams)
    out.normals = cage.normals @ turn.T
    hold = [[tuple(v(s * a * size, y * size, 0) @ turn.T + place) for a, y in ((.15, 2.1), (.46, 1.98), (.42, 1.5))] for s in (-1, 1)]
    return (lambda p: shape((p - place) @ turn), out), hold


def amphores():
    """Cargaison d'amphores renversées, 5 m."""
    M.SCALE = 10.0
    jars = [_jar((-1.2, -.2, .3), 1.0, 6, 20), _jar((.1, -.3, .8), 1.15, -8, 70), _jar((1.5, .32, -.2), .95, 84, 40), _jar((-.4, .3, -1.0), .85, 82, -70), _jar((1.6, -.35, 1.2), .8, 14, 0)]

    def clay_(p):
        t = noise(p * v(.7, .1, .7) + 5)
        c = mix(full((.84, .4, .2), p), full((.98, .62, .34), p), t)
        k = np.mod(p[:, 1] * 2.6 + .3 * np.sin(p[:, 0] * 5), 1)
        c = np.where(((k < .16) & (fbm(p * .8) > .42))[:, None], full((.14, .22, .34), p), c)
        green = smoothstep(.55, .3, p[:, 1]) * smoothstep(.4, .55, fbm(p))
        return mix(c, full(WEED, p), .7 * green), .65, 0.0, 0.0, .012 * np.sin(p[:, 1] * 40)
    return bake("amphores", [
        lambda: made("panses", *group(*[j[0] for j in jars]), clay_),
        lambda: made("anses", *tubes([h for j in jars for h in j[1]], .06, 4), clay_, density=.7)], 512)


def ancre():
    """Vieille ancre plantée de biais, 6 m, et sa chaîne."""
    M.SCALE = 15.0
    bars = [([(0, -.4, 0), (.9, 5.4, .3)], [.26, .2]), ([(-2.3, 1.7, -.4), (-1.6, .3, -.2), (0, -.35, 0), (1.7, -.1, .1), (2.6, 1.0, .3)], [.1, .26, .34, .26, .1]), ([(-.7, 4.9, -1.5), (.8, 4.9, .3), (2.3, 4.9, 2.1)], [.15, .19, .15])]
    ring_ = [([(1.0 + .55 * np.cos(a), 6.0 + .55 * np.sin(a), .33) for a in np.linspace(-np.pi / 2, 1.5 * np.pi, 9)], [.1])]
    links = []
    for k in range(7):
        c = v(1.6 + .75 * k, max(5.4 - 1.55 * k, .25), .4 + .35 * np.sin(k * 1.4))
        d = v(.45, -.62 if k < 3 else 0, .1)
        d = d / np.linalg.norm(d)
        e = np.cross(d, (0, 0, 1) if k % 2 else (.3, .5, .9))
        e = e / np.linalg.norm(e)
        links.append(([tuple(c + d * .55 * np.cos(a) + e * .3 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 7)], [.09]))

    def rust(p):
        n = fbm(p * 1.4)
        c = mix(full((.32, .2, .17), p), full((.72, .36, .18), p), np.clip(2.2 * (n - .3), 0, 1))
        c = mix(c, full(WEED, p), .8 * smoothstep(.56, .66, noise(p * .9 + 3)))
        return c, .85, .1, 0.0, .04 * n
    return bake("ancre", [lambda: limb("verge", bars, rust, 7), lambda: limb("organeau", ring_ + links, rust, 4)], 512)


def coffre():
    """Coffre entrouvert, débordant d'or qui brille. 2,6 m."""
    M.SCALE = 6.0
    body = [((-1.3, -.2, -.8), (1.3, .95, .8), ("-y",))]
    lid = []
    for x in (-1.32, 1.32):
        lid.append([(x, .95 + .9 * np.sin(a) * .95 + .15 * np.cos(a), .85 + .9 * np.sin(a) * .35 - .9 * (np.cos(a) - 1) * .1) for a in np.linspace(0, .1, 2)])
    arc = [(y, z) for y, z in ((1.0, .85), (1.75, 1.35), (2.35, 1.3), (2.6, .85), (2.5, .45))]
    top = [[[(x, y, z) for x in (-1.35, -.45, .45, 1.35)] for y, z in arc]]

    def planks(p):
        x, y = p[:, 0], p[:, 1]
        c, r, m, g, h = wood((.56, .32, .16), 0, .3, 1)(p)
        band = (np.abs(np.abs(x) - .85) < .13) | (np.abs(np.abs(x) - 1.3) < .1) | (np.abs(y - .88) < .08) | (y < .05)
        lock = (np.abs(x) < .22) & (np.abs(y - .72) < .24) & (p[:, 2] < -.7)
        stud = band & (np.hypot(np.mod(y / .3, 1) - .5, np.abs(np.abs(x) - .85) / .3) < .22)
        c = np.where((band | lock)[:, None], np.where((stud | lock)[:, None], full((1, .82, .35), p), full((.86, .6, .2), p)), c)
        return c, np.where(band | lock, .35, r), .5 * (band | lock), 0.0, np.where(band | lock, .03, h)

    def coins(p):
        d, edge, tone = cells(p, .2)
        c = mix(full((.96, .6, .1), p), full((1, .92, .42), p), tone)
        gem = tone > .9
        c = np.where(gem[:, None], np.where((np.mod(tone * 97, 1) > .5)[:, None], full((.9, .1, .3), p), full((.1, .75, .6), p)), c)
        return c, .25, .6, .32 + 0 * tone, .03 * smoothstep(0, .06, edge)
    return bake("coffre", [
        lambda: made("caisse", *boxes(body), planks),
        lambda: made("couvercle", *skin(top, .08), planks),
        lambda: made("or", *group(_egg((0, .9, .02), (1.18, .52, .7), 4), _egg((1.0, -.02, -1.3), (.75, .28, .5), 3), _egg((-1.2, -.04, -1.1), (.5, .2, .4), 3)), coins)], 512)


def sous_marin():
    """Petit sous-marin jaune de touristes, 9 m, nez vers -Z, hublots éclairés."""
    M.SCALE = 12.0
    hull = [(-4.6, .1), (-4.4, .75), (-3.7, 1.35), (-2.4, 1.72), (.2, 1.78), (2.2, 1.5), (3.6, .85), (4.4, .3), (4.5, .05)]
    solid, cage = spin(hull, 16)
    way = np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0]], F)  # Y du tour -> Z, vers l'arrière.
    out = Cage(cage.points @ way, [f[::-1] for f in cage.faces], cage.seams)
    out.normals = cage.normals @ way
    body = (lambda p: solid(p @ way), out)

    def paint_(p):
        x, y, z = p.T
        r = np.hypot(np.mod(z / 1.45 + .5, 1) * 1.45 - .725, y - .25)
        side = (np.abs(x) > .9) & (z > -3.1) & (z < 1.7)
        glass, rim = side & (r < .36), side & (r < .52)
        nose = (z < -3.05) & (np.hypot(x, y - .1) < 1.25)
        band = np.abs(y + .62) < .16
        c = full((1, .78, .1), p) * (.92 + .12 * noise(p))[:, None]
        c = np.where((y < -.62)[:, None], full((.93, .3, .16), p), np.where(band[:, None], full(WHITE, p), c))
        seam = smoothstep(.05, .01, np.abs(np.mod(z / 1.9, 1) - .5) * 1.9)
        c = np.where(rim[:, None], full((.85, .86, .84), p), c * (1 - .22 * seam)[:, None])
        warm = full((1, .9, .6), p)
        c = np.where((glass | nose)[:, None], np.where(nose[:, None], mix(full((.12, .4, .5), p), full((.7, .96, 1), p), smoothstep(-.9, 1.2, y + .5 * x)), warm), c)
        return c, np.where(glass | nose, .1, .35), 0.0, np.where(glass, .75, np.where(nose, .25, 0)), np.where(rim & ~glass, .05, -.02 * seam)
    tower = group(spin([(1.4, 1.0), (2.6, .82), (2.75, .9), (2.9, .88), (2.95, .05)], 10, (0, 0, -.5)))
    fins = [[[(s * 1.2, -.1, 2.2), (s * 1.0, -.1, 3.6)], [(s * 2.5, -.05, 3.1), (s * 2.4, -.05, 3.9)]] for s in (-1, 1)] + [[[(0, 1.2, 2.4), (0, .7, 3.7)], [(0, 2.3, 3.2), (0, 2.2, 4.0)]], [[(0, -1.2, 2.4), (0, -.7, 3.7)], [(0, -2.1, 3.2), (0, -2.0, 4.0)]]]
    blades_ = []
    for k in range(4):
        a = k * np.pi / 2
        d, e = v(np.cos(a), np.sin(a), 0), v(-np.sin(a), np.cos(a), 0)
        blades_.append([[tuple(v(0, 0, 4.6) + d * r - e * w + v(0, 0, .12)), tuple(v(0, 0, 4.6) + d * r + e * w - v(0, 0, .12))] for r, w in ((.1, .1), (.6, .3), (1.05, .2))])
    red = lambda p: (full(RED, p), .4, 0.0, 0.0, 0 * p[:, 0])
    lamps = [_egg((s * .75, -1.35, -3.5), (.3, .3, .34), 2) for s in (-1, 1)]
    return bake("sous_marin", [
        lambda: made("coque", *body, paint_),
        lambda: made("kiosque", *tower, lambda p: (np.where((np.abs(p[:, 1] - 2.1) < .14)[:, None], full(RED, p), full((1, .78, .1), p)), .35, 0.0, 0.0, 0 * p[:, 0])),
        lambda: limb("periscope", [([(.2, 2.8, -.3), (.2, 4.0, -.3), (.2, 4.15, -.75)], [.1, .1, .16])], lambda p: (np.where((p[:, 2] < -.72)[:, None], full((.6, .95, 1), p), full((.8, .8, .78), p)), .3, .3, 0.0, 0 * p[:, 0]), 6),
        lambda: made("ailerons", *skin(fins, .06), red),
        lambda: made("helice", *skin(blades_, .04), lambda p: (full((.9, .66, .24), p), .3, .6, 0.0, 0 * p[:, 0])),
        lambda: made("phares", *group(*lamps), lambda p: (full((1, .97, .8), p), .1, 0.0, .9 * (p[:, 2] < -3.55), 0 * p[:, 0]))], 512)


def meduse():
    """Méduse lumineuse, 1,3 m d'ombrelle et 3 m de filaments."""
    M.SCALE = 6.0
    arms = []
    for k in range(7):
        a = 2 * np.pi * k / 7
        r = .42 if k % 2 else .22
        arms.append(([(r * np.cos(a), .0, r * np.sin(a)), (r * 1.3 * np.cos(a + .3), -.7, r * 1.3 * np.sin(a + .3)), (r * .9 * np.cos(a - .2), -1.4, r * .9 * np.sin(a - .2)), (r * 1.4 * np.cos(a + .2), -2.1 - .3 * (k % 2), r * 1.4 * np.sin(a + .2))], [.075 if k % 2 else .13, .07, .05, .012]))

    def bell(p):
        a, r = np.arctan2(p[:, 0], p[:, 2]), np.hypot(p[:, 0], p[:, 2])
        ray = np.abs(np.sin(a * 6)) ** 3
        c = mix(full((.98, .5, .75), p), full((1, .86, .92), p), np.clip(.7 * ray + .4 * smoothstep(.5, .1, r), 0, 1))
        spots = np.hypot(np.mod(a * 5 / np.pi, 1) - .5, (r - .42) * 3) < .24
        c = np.where(spots[:, None], full((.75, .3, .9), p), c)
        return c, .25, 0.0, .35 + .2 * ray, .015 * ray
    return bake("meduse", [
        lambda: made("ombrelle", *spin([(.05, .3), (-.06, .55), (0, .66), (.2, .62), (.42, .46), (.56, .22), (.6, .03)], 14), bell),
        lambda: limb("filaments", arms, lambda p: (mix(full((1, .6, .8), p), full((.72, .5, 1), p), smoothstep(0, -2.0, p[:, 1])), .3, 0.0, .35 + 0 * p[:, 0], 0 * p[:, 0]), 4)], 256)


def yacht():
    """Yacht à moteur, 26 m, proue vers -Z, trois ponts en gradins. Coque teintée ; flottaison à 1,5 m."""
    M.SCALE = 30.0
    stations = [(-13.0, .12, 2.6, 4.6), (-11.4, 1.0, 1.3, 4.4), (-8.0, 2.3, .4, 4.15), (-3.0, 3.1, .1, 3.9), (4.0, 3.25, .1, 3.75), (10.0, 3.0, .3, 3.7)]
    rows = [[(x * np.sin(a) ** .55 * w, lo + (hi - lo) * t, z) for x, a, t in [(-1, 1.571, 1.0), (-1, 1.2, .62), (-1, .7, .25), (-1, .02, 0), (1, .7, .25), (1, 1.2, .62), (1, 1.571, 1.0)]] for z, w, lo, hi in stations]
    stern = [[(x, y, 10.0) for x, y, _ in rows[-1]], [(x, 3.7, 10.0) for x, y, _ in rows[-1]]]
    deck = [[(-w * .98, hi - .25, z), (0, hi - .2, z), (w * .98, hi - .25, z)] for z, w, lo, hi in stations]

    def side(p):
        x, y, z = p.T
        port = (np.abs(y - 2.75) < .24) & (np.abs(np.mod(z / 1.9, 1) - .5) < .3) & (z > -8.5) & (z < 8.5)
        line = np.abs(y - 1.78) < .1
        c = np.where((y < 1.62)[:, None], full((.62, .12, .1), p), full((.96, .96, .96), p))
        c = np.where(line[:, None], full(GOLD, p), np.where(port[:, None], full((.08, .16, .22), p), c))
        return c, np.where(port, .12, .28), 0.0, .15 * port, np.where(port, -.05, 0)

    def house(low, high, rake, wide):
        """Pont vitré : flancs inclinés, pare-brise couché."""
        z0, z1 = wide
        w = (2.55, 2.3) if low < 4 else (2.0, 1.75)
        ring_ = lambda y, z0, z1, w: [(-w, y, z1), (-w, y, z0 + .9), (-w * .55, y, z0), (w * .55, y, z0), (w, y, z0 + .9), (w, y, z1), (-w, y, z1)]
        return [ring_(low, z0, z1, w[0]), ring_(high, z0 + rake, z1, w[1])]
    first, second = house(3.6, 6.0, 1.6, (-6.4, 6.0)), house(6.1, 8.0, 1.4, (-3.4, 3.4))
    roofs = [((-2.7, 5.95, -5.2), (2.7, 6.15, 8.0)), ((-2.1, 7.95, -2.4), (2.1, 8.15, 4.8))]

    def glass(p):
        x, y, z = p.T
        base = np.where(y < 6.05, 3.6, 6.1)
        t = (y - base) / np.where(y < 6.05, 2.4, 1.9)
        u = np.where(np.abs(x) > 1.6, z, x)
        pane = (t > .3) & (t < .86) & (np.abs(np.mod(u / 1.7, 1) - .5) < .44)
        c = np.where(pane[:, None], mix(full((.05, .13, .2), p), full((.5, .8, .9), p), smoothstep(-.4, 1.0, t + .3 * np.sin(u * .9))), full(WHITE, p))
        return c, np.where(pane, .08, .35), 0.0, 0.0, np.where(pane, -.04, 0)
    pads = [((-1.7, 3.75, -8.6), (-.2, 4.35, -6.9)), ((.2, 3.75, -8.6), (1.7, 4.35, -6.9)), ((-2.2, 3.55, 7.4), (2.2, 4.2, 8.8)), ((-1.4, 6.15, 5.2), (1.4, 6.6, 6.8))]
    rails = [[(s * w * .97, hi + .75, z) for z, w, lo, hi in stations[:4]] for s in (-1, 1)] + [[(s * stations[k][1] * .97, stations[k][3] - .2, stations[k][0]), (s * stations[k][1] * .97, stations[k][3] + .75, stations[k][0])] for s in (-1, 1) for k in (1, 2, 3)]
    mast = group(tubes([[(-1.2, 8.1, 2.4), (-.9, 9.8, 2.9), (0, 10.1, 3.0), (.9, 9.8, 2.9), (1.2, 8.1, 2.4)], [(0, 10.0, 3.0), (0, 12.0, 3.2)]], .12, 5), _egg((0, 10.6, 2.9), (.5, .4, .5), 2))
    return bake("yacht", [
        lambda: made("coque", *skin([rows, stern], .05, False), side, lambda p: ((p[:, 1] > 1.9) & (p[:, 1] < 9)).astype(F)),
        lambda: made("pont", *skin([deck[::-1]], .05, False), wood((.78, .55, .33), 2, .22, 0), density=.8),
        lambda: made("salons", *skin([first, second], .05, False), glass),
        lambda: made("toits", *boxes(roofs), lambda p: (full(WHITE, p), .4, 0.0, 0.0, 0 * p[:, 0])),
        lambda: made("coussins", *boxes(pads), lambda p: (np.where((np.mod(p[:, 0] / .5, 1) < .5)[:, None], full((.98, .55, .25), p), full(WHITE, p)), .9, 0.0, 0.0, .02 * noise(p * 3))),
        lambda: made("bastingages", *tubes(rails, .05, 3), iron((.85, .86, .88), .25), density=.5),
        lambda: made("mat", *mast, lambda p: (full(WHITE, p), .35, 0.0, 0.0, 0 * p[:, 0]))], 1024)


def glacier():
    """Kiosque de glaces, 4 m, coiffé d'un cornet géant à trois boules ; comptoir vers -Z."""
    M.SCALE = 15.0

    def wall(p):
        x, y, z = p.T
        a = np.arctan2(x, z)
        stripe = np.mod(a * 10 / (2 * np.pi), 1) < .5
        hatch = (z < -.6) & (np.abs(x) < 1.35) & (y > 1.35) & (y < 2.75)
        c = np.where(stripe[:, None], full((.98, .62, .7), p), full((1, .97, .88), p))
        c = np.where((np.abs(y - 1.2) < .1)[:, None] | (y < .25)[:, None], full((.3, .72, .7), p), c)
        tub = np.mod(x / .45, 3).astype(int)
        inside = np.where((y < 1.75)[:, None], np.array([[.98, .5, .6], [.98, .9, .5], [.55, .85, .6]], F)[tub], full((.45, .25, .22), p))
        c = np.where(hatch[:, None], inside, c)
        return c, .5, 0.0, .12 * hatch, np.where(hatch, -.08, 0)

    def cone_(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        k = np.minimum(np.abs(np.mod(a * 2.4 + p[:, 1] * 1.9, 1) - .5), np.abs(np.mod(a * 2.4 - p[:, 1] * 1.9, 1) - .5))
        g = smoothstep(.16, .04, k)
        return mix(full((.95, .66, .32), p), full((.68, .38, .15), p), g), .8, 0.0, 0.0, -.05 * g

    def scoop(p):
        c = np.where((p[:, 1] > 8.0)[:, None], full((.99, .95, .8), p), np.where((p[:, 0] > 0)[:, None], full((.98, .45, .58), p), full((.6, .87, .62), p)))
        chip = noise(p * 5) > .78
        return np.where(chip[:, None], full((.4, .2, .14), p), c), .45, 0.0, 0.0, .06 * fbm(p * 2.5)
    awn = []
    for k in range(10):
        a, b = 2 * np.pi * k / 10, 2 * np.pi * (k + 1) / 10
        awn.append([[(r * np.sin(t), y, r * np.cos(t)) for t in (a, b)] for r, y in ((.7, 4.0), (2.7, 3.1), (2.75, 2.75))])

    def awning(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        c = np.where((np.mod(a * 10 / (2 * np.pi), 1) < .5)[:, None], full((.3, .72, .7), p), full((1, .97, .9), p))
        return c, .8, 0.0, 0.0, 0 * a
    return bake("glacier", [
        lambda: made("murs", *spin([(-.3, 1.9), (3.3, 1.9), (3.3, 1.8)], 20), wall),
        lambda: made("comptoir", *boxes([((-1.6, 1.15, -2.35), (1.6, 1.32, -1.5))]), wood((.8, .56, .34), 0, .3, 2)),
        lambda: made("store", *skin(awn, .04), awning),
        lambda: made("cornet", *spin([(3.7, .15), (3.9, .25), (6.5, 1.15), (6.75, 1.25), (6.9, 1.15)], 14), cone_),
        lambda: made("boules", *group(_egg((-.55, 7.3, .1), (.85, .8, .85), 3), _egg((.55, 7.35, -.1), (.85, .8, .85), 3), _egg((0, 8.4, 0), (.85, .8, .85), 3)), scoop),
        lambda: made("cerise", *_egg((0, 9.3, 0), (.3, .3, .3), 2), lambda p: (full((.9, .08, .12), p), .15, 0.0, .1 + 0 * p[:, 0], 0 * p[:, 0]))], 512)


def musoir():
    """Borne qui termine une barrière : socle de pierre, calotte rouge à bande blanche. 1,5 m."""
    M.SCALE = 6.0

    def look(p):
        y = p[:, 1]
        c = stone(p, .6 + 0 * y, 0 * y)
        c = np.where((y > .82)[:, None], np.where((np.abs(y - 1.02) < .1)[:, None], full((1, .97, .92), p), full(RED, p)), c)
        return c, np.where(y > .82, .35, .8), 0.0, 0.0, .02 * noise(p * 5) * (y < .8)
    return bake("musoir", [lambda: made("borne", *spin([(-.6, .56), (.12, .56), (.2, .47), (.74, .42), (.8, .52), (1.12, .52), (1.34, .4), (1.46, .2), (1.5, .03)], 12), look)], 256)


MODELS = {f.__name__: f for f in (portique, temple, triton, amphores, ancre, coffre, sous_marin, meduse, yacht, glacier, musoir)}
