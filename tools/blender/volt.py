"""K-03 Volt : coque en coin, ailes enveloppantes, prise d'air haute et moteur électrique. Cotes relevées sur la planche :
1 pixel = 3,7 mm de profil, essieux à z = -0,78 et 0,74. Topologie construite boucle par boucle (cages.py) ;
les filets, joints et prises d'air sont peints, pas modelés."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from cages import *
from studio import Retopo
from volumes import *

TEAL, CYAN, DARK, STEEL = v(.16, .8, .76), v(.25, 1, .97), v(.115, .11, .125), v(.5, .48, .5)
REACH = (.42, .835), (.45, .86)   # Flancs intérieur et extérieur des ailes.
FRONT, REAR = v(.67, .3, -.78), v(.67, .355, .74)   # Essieux ; les mêmes que KartBody._volt.
HULL = [[-1.56, .225, .16, .07], [-1.44, .245, .29, .115], [-1.22, .295, .42, .17], [-1.0, .36, .42, .225], [-.75, .415, .4, .275], [-.5, .44, .42, .305],
        [-.2, .445, .47, .315], [.1, .45, .49, .32], [.35, .47, .485, .34], [.6, .5, .45, .36], [.85, .51, .41, .345], [1.0, .5, .37, .33], [1.09, .5, .36, .32]]


def side(p):
    return np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)


def nearest(parts, p):
    return np.argmin(np.stack([f(p) for f in parts], -1), -1)


def painter(parts, colours, rough, metal, glow=None):
    def paint(p):
        which, n = nearest(parts, p), noise(p * 45)
        lit = np.array(glow, F)[which] if glow else np.zeros(len(p), F)
        c = np.array(colours, F)[which] * np.where(lit > 0, 1, .95 + .09 * n)[:, None]
        return c, np.array(rough, F)[which] + .08 * (n - .5), np.array(metal, F)[which], lit
    return paint


def arch(axle, inner, outer, near, far, low):
    """Aile : bandeau autour du pneu, de l'écart `near` (noyé dans la coque) à `far`, ouvert vers le bas."""
    tyre = cylinder(axle - v(.5, 0, 0), axle + v(.5, 0, 0), inner, .001)
    drum = cylinder(v(near, *axle[1:]), v(far, *axle[1:]), outer, .045)
    return cut(drum, tyre, half_below(low), k=.018)


def half_below(y):
    return half(1, y)


def under(a, b):
    """Demi-plan sous la droite a-b, vu de profil : points (z, y)."""
    (za, ya), (zb, yb) = a, b
    n = 1 / np.hypot(zb - za, yb - ya)
    return lambda p: ((p[:, 1] - ya) * (zb - za) - (p[:, 2] - za) * (yb - ya)) * n


def fender(axle):
    """Volume d'une aile, côté x > 0."""
    if axle is FRONT:
        return union(arch(FRONT, .352, .425, *REACH[0], .17), box(v(.6275, FRONT[1] - .03, FRONT[2] - .39), (.2075, .115, .05), .04, rot(x=-18)), k=.03)
    return arch(REAR, .405, .48, *REACH[1], .27)


def bare_hull():
    """Caisse sans ses ailes ni l'habitacle."""
    spine = loft([[-1.5, .24, .07, .05], [-1.2, .37, .13, .12], [-.9, .53, .19, .15], [-.64, .64, .215, .15], [-.52, .65, .2, .12]], 2.2)
    hips = shift(loft([[.3, .7, .16, .1], [.55, .76, .2, .13], [.9, .8, .2, .1], [1.08, .79, .19, .065]], 3.4), .47)
    return union(union(loft(HULL, 3.4), spine, k=.05), hips, k=.05)


def hull_shape():
    return union(bare_hull(), mirror(union(fender(FRONT), fender(REAR))))


def sill(z):
    """Hauteur du bord de l'habitacle."""
    return .63 + .05 * smoothstep(-.36, -.54, z) + .2 * smoothstep(.22, .4, z)


# Boucles de la caisse, du nez à la poupe ; l'habitacle s'ouvre entre le dernier NOSE et le premier DECK.
NOSE = [-1.553, -1.52, -1.42, -1.25, -1.05, -.86, -.68, -.5]
PIT = [-.42, -.31, -.08, .16, .29]
DECK = [.385, .52, .68, .86, 1.0, 1.05]
SIDE, TOP = 6, 5   # Colonnes de l'axe du dessous au bord de l'habitacle, puis jusqu'à l'axe du dessus.
BACK = (.32, .245, .68)   # Renfoncement du moteur : demi-largeur, bas, haut.


def shoulder(z):
    """Ligne d'épaule : bord de l'habitacle, prolongé vers le nez et la poupe."""
    return float(np.interp(z, [-1.56, -1.2, -.86, -.5], [.25, .385, .55, sill(-.5)])) if z < -.5 else float(np.interp(z, [.385, .6, 1.05], [sill(.385), .82, .815])) if z > .385 else float(sill(z))


def hull_cage():
    """Demi-caisse : une grille continue de quads. Les colonnes du dessus s'arrêtent à l'habitacle, dont le bord forme une boucle entière."""
    shape = bare_hull()
    points, index = [], {}

    def section(z, whole):
        level = shoulder(z)
        out = cast(shape, [v(0, level, z)], [(1, 0, 0)])[0]
        low = cast(shape, [v(0, .4 if z > -1.2 else .235, z)], [(0, -1, 0)])[0]
        wide = cast(shape, [v(0, (low[1] + level) / 2, z)], [(1, 0, 0)])[0][0]
        keel = cast(shape, [v(wide * .72, .4 if z > -1.2 else .235, z)], [(0, -1, 0)])[0]
        heights = low[1] + (level - low[1]) * np.array([.1, .34, .62], F)
        row = [low, keel] + [cast(shape, [v(0, h, z)], [(1, 0, 0)])[0] for h in heights] + [cast(shape, [v(0, level - .035, z)], [(1, 0, 0)])[0], out]
        if whole:
            row += [cast(shape, [v(out[0] * x, level - .1, z)], [(0, 1, 0)])[0] for x in np.linspace(1, 0, TOP + 1)[1:]]
        return row
    rows = [(z, True) for z in NOSE] + [(z, False) for z in PIT] + [(z, True) for z in DECK]
    last_column = SIDE + TOP
    for i, (z, whole) in enumerate(rows):
        for j, p in enumerate(section(z, whole)):
            index[i, j] = len(points)
            points.append(p * v(0, 1, 1) if j in (0, last_column) else p)
    faces = [(index[i, j], index[i, j + 1], index[i + 1, j + 1], index[i + 1, j])
             for i in range(len(rows) - 1) for j in range(last_column) if all(k in index for k in ((i, j + 1), (i + 1, j + 1)))]
    faces += ladder([index[0, j] for j in range(last_column + 1)])   # Bout du nez.
    first, last = len(NOSE) - 1, len(NOSE) + len(PIT)
    hull = Cage(points, faces, [(index[i, 1], index[i + 1, 1]) for i in range(len(rows) - 1)] + [(index[i, 6], index[i + 1, 6]) for i in range(last, len(rows) - 1)]).on(shape, settle=False)
    middle = [k for (i, j), k in index.items() if j in (0, last_column)]
    hull.normals[middle] *= v(0, 1, 1)
    hull.normals /= length(hull.normals)[:, None]

    def facing(cage, normals):
        cage.normals = np.asarray(normals, F) / length(np.asarray(normals, F))[:, None]
        return cage
    # Bord de l'habitacle : de l'axe devant à l'axe derrière, puis la tablette et la paroi.
    border = [index[first, last_column - k] for k in range(TOP + 1)] + [index[i, SIDE] for i in range(first + 1, last)] + [index[last, SIDE + k] for k in range(TOP + 1)]
    outer = np.array([points[i] for i in border], F)
    inner = outer.copy()
    inner[:, 0] = np.minimum(outer[:, 0], .345)
    inner[:, 2] = np.clip(outer[:, 2], -.475, .36)
    n = len(border)
    for corner in (TOP, n - 1 - TOP):   # Coins arrondis.
        inner[corner, 0] = min(inner[corner, 0], .305)
    inner[:, 1] -= .004
    floor = np.stack([np.minimum(inner[:, 0], .33), np.full(n, .35, F), np.clip(inner[:, 2], -.465, .35)], -1)
    shelf = facing(rings([outer, inner], closed=False), np.concatenate([hull.normals[border] * .5 + v(0, .7, 0), np.tile(v(0, 1, 0), (n, 1))]))
    inside = rings([inner, floor], closed=False, cuts=(0,))
    facing(inside, (v(0, .5, -.05) - inside.points) * v(1, 0, 1) + v(0, 1e-4, 0))
    # Poupe : cadre plat, puis renfoncement sombre où loge le moteur.
    rim = np.array([points[index[len(rows) - 1, j]] for j in range(last_column + 1)], F)
    mouth = rim.copy()
    mouth[:, 0] = BACK[0] * v(0, .67, .97, 1, 1, 1, .91, .73, .55, .36, .18, 0)
    mouth[:, 1] = BACK[1] + (BACK[2] - BACK[1]) * v(0, 0, .06, .3, .55, .78, .98, 1, 1, 1, 1, 1)
    deep = mouth - v(0, 0, .12)
    plate = facing(rings([rim, mouth], closed=False, cuts=(0,)), np.tile(v(0, 0, 1), (2 * len(rim), 1)))
    hole = rings([mouth, deep], closed=False, cuts=(0,))
    facing(hole, (v(0, .43, 0) - hole.points) * v(1, 1, 0) + v(0, 1e-4, 0))
    bottom = facing(Cage(deep, ladder(list(range(len(deep))))), np.tile(v(0, 0, 1), (len(deep), 1)))
    return join(hull, shelf, inside, plate, hole, bottom)


def fender_cage(axle, inner, outer, start, stop, steps):
    """Aile : profil fermé (deux flancs, deux chanfreins, dessus, dessous) balayé autour de l'essieu."""
    alone, near, far = fender(axle), *REACH[axle is REAR]
    loops = []
    for turn in np.radians(np.linspace(start, stop, steps + 1)):
        d = v(0, np.sin(turn), -np.cos(turn))
        centre = lambda x: v(x, axle[1], axle[2])
        reach = np.linalg.norm(cast(alone, [centre(.63)], [d], .75)[0] - centre(.63))
        loops.append([centre(x) + d * r for x, r in ((near, inner), (near, reach - .04), (near + .04, reach), (far - .04, reach), (far, reach - .04), (far, inner))])
    cage = rings(loops, start=True, end=True, seam=5, cuts=())
    cage.seams |= {(r * 6 + j, r * 6 + 6 + j) for r in range(steps) for j in (0, 5)}
    cage.on(alone, settle=False)
    # Flancs francs : le dessous ne doit pas adoucir leur bord.
    edge = np.arange(len(cage.points)) % 6
    cage.normals[edge == 0], cage.normals[edge == 5] = v(-1, 0, 0), v(1, 0, 0)
    return cage


def shift(f, x):
    """Déplace en x une forme symétrique décrite autour de l'axe."""
    return lambda p: f(np.stack([np.abs(p[:, 0]) - x, p[:, 1], p[:, 2]], -1))


def trims(p):
    """Zones turquoise puis noires de la carrosserie."""
    q = side(p)
    x, y, z = q.T
    wide = .07 + (z + 1.5) * .165
    dark = (z + 1.14) / .5 * .165
    top = smoothstep(.17, .2, y) * smoothstep(-.56, -.58, z)
    band = smoothstep(.004, -.004, x - wide) * top
    insert = smoothstep(.004, -.004, x - dark) * top * (z > -1.14)
    flank = np.maximum.reduce([under((-.31, .4), (.2, .56))(p), -under((-.38, .25), (.2, .53))(p), .4 - x, z - .17, -.36 - z])
    tail = np.maximum.reduce([-under((.32, .72), (.62, .81))(p), -under((.62, .805), (1.1, .8))(p), .43 - x, x - .665, .32 - z])
    foot = np.maximum.reduce([np.abs(y - .2) - .026, np.abs(z - .34) - .04, .4 - x])
    teal = np.maximum(band, smoothstep(.004, -.004, np.minimum(np.minimum(flank, tail), foot)))
    return teal * (1 - insert), insert


def bodywork():
    shape = hull_shape()

    def paint(p):
        teal, dark = trims(p)
        n = noise(p * 30)
        c = mix(np.tile(v(1, 1, 1), (len(p), 1)), np.tile(TEAL, (len(p), 1)), teal)
        c = mix(c, np.tile(DARK, (len(p), 1)), dark)
        # Fond des prises d'air, de l'habitacle et passages de roue.
        q = side(p)
        x, y, z = q.T
        hollow = np.maximum(np.abs(y - .215) - .062 + .02 * (z > .1), np.abs(z - .01) - .27 - .25 * (y - .215)) < 0  # Prise d'air latérale.
        hollow |= (x < .336) & (np.abs(z + .05) < .44) & (y < sill(z) - .012)
        hollow |= (z > .91) & (x < BACK[0] + .004) & (y > BACK[1] - .004) & (y < BACK[2] + .004)
        for axle, r in ((FRONT, .356), (REAR, .409)):
            hollow |= (np.hypot(y - axle[1], z - axle[2]) < r) & (x > .38) & (y < .58 if axle is FRONT else y < .7)
        hollow |= y < np.interp(z, [-1.5, -1.2, -.8, .6, 1.05], [.0, .135, .15, .155, .2])
        c = np.where(hollow[:, None], DARK * .8, c)
        return c * (.97 + .05 * n)[:, None], np.where(hollow, .7, .3) + .05 * n + .2 * dark, 0.0, 0.0

    def mask(p):
        teal, dark = trims(p)
        c, rough, _, _ = paint(p)
        return np.clip(1 - teal - dark, 0, 1) * (rough < .6)

    def relief(p):
        """Joints entre panneaux : ailes, capot, trappe arrière."""
        q = side(p)
        x, y, z = q.T
        seams = np.stack([np.where(z < -.4, np.abs(x - .485), 1), np.where(z > .4, np.abs(x - .475), 1),
                          np.where(y > .4, np.abs(z + .585), 1), np.where((x < .5) & (y > .6), np.abs(z - .46), 1),
                          np.where((z < -.58) & (y > .3), np.abs(x - .07 - (z + 1.5) * .165), 1)], -1).min(-1)
        return -.005 * smoothstep(.008, .002, seams)
    cage = join(hull_cage(), fender_cage(FRONT, .352, .425, 0, 180, 9), fender_cage(REAR, .405, .48, -8, 188, 10))
    return Retopo("coque", shape, cage, paint, relief, team=mask, mirrored=True)


def scoop():
    """Prise d'air au-dessus du dossier."""
    turn = rot(x=4)
    at = v(0, 1.195, .72)
    shell_box = box(at, (.225, .125, .26), .05, turn)
    mouth = box(at + v(0, .0, -.24), (.18, .078, .17), .025, turn)
    shape = cut(shell_box, mouth, k=.008)
    slats = [box(at + v(0, h, -.2), (.185, .009, .03), .006, rot(x=20)) for h in (-.043, 0, .043)]
    parts = [shape, union(*slats)]

    def contour(w, h, r, z):
        """Rectangle arrondi à douze sommets, dans le repère de la pièce."""
        ring = []
        for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            corner = [(w * sx, (h - r) * sy), ((w - r * .3) * sx, (h - r * .3) * sy), ((w - r) * sx, h * sy)]
            ring += corner if sx * sy > 0 else corner[::-1]
        return (np.array([(x, y, z) for x, y in ring], F) @ turn.T) + at
    skin = rings([contour(.18, .08, .02, .26), contour(.225, .125, .05, .215), contour(.225, .125, .05, -.215), contour(.2, .1, .035, -.26),
                  contour(.18, .078, .025, -.255), contour(.18, .078, .025, -.08)], start=True, end=True, cuts=(3,)).on(shape, settle=False)
    blades = []
    for h in (-.043, 0, .043):       # Lamelles : dessus et tranche seulement.
        tilt = rot(x=20)
        row = lambda y, z: [(v(x, y, z) @ tilt.T + v(0, h, -.2)) @ turn.T + at for x in (-.182, .182)]
        blades.append(rings([row(.009, .03), row(.009, -.026), row(-.009, -.03), row(-.009, .03)], closed=False).on(parts[1], settle=False))

    def strip(p):
        q = (p - at) @ turn
        return smoothstep(.003, -.001, np.maximum(np.abs(q[:, 1] - .02) - .011, np.abs(q[:, 2] - .02) - .12)) * (np.abs(q[:, 0]) > .2)

    def paint(p):
        c, r, m, g = painter(parts, [v(1, 1, 1), DARK * 1.6, v(1, 1, 1)], [.3, .45, .3], [0, .3, 0])(p)
        deep = (mouth(p) < .004) & (nearest(parts, p) == 0)
        return mix(np.where(deep[:, None], DARK * .6, c), np.tile(CYAN, (len(p), 1)), strip(p)), np.where(deep, .8, r), m, strip(p)

    def mask(p):
        return ((nearest(parts, p) != 1) & (mouth(p) >= .004)) * (1 - strip(p))
    column = slab(v(0, .97, .7), (.16, .14, .2), .045, skip=("-y", "+y"))
    parts.append(box(v(0, .97, .7), (.16, .14, .2), .045))
    column.on(parts[2], settle=False)
    return Retopo("prise_air", union(*parts), join(skin, column, *blades), paint, team=mask)


def cabin():
    """Baquet, fond d'habitacle, dessous, essieux, colonne de direction."""
    cushion, back = box(v(0, .5, .12), (.25, .055, .2), .045), box(v(0, .8, .37), (.24, .31, .05), .045, rot(x=11))
    spine = [v(.255, .52, -.04), v(.265, .56, .16), v(.262, .74, .31), v(.235, .96, .37), v(.15, 1.09, .4)]
    girth = [.036, .045, .046, .042, .03]
    bolster = mirror(tube(spine, girth, 4))
    floor = box(v(0, .33, -.03), (.36, .03, .46), .02)
    axles = union(cylinder(FRONT * v(-1, 1, 1), FRONT, .035), cylinder(REAR * v(-1, 1, 1), REAR, .045))
    rod, sleeve = (v(0, .62, -.62), v(0, .79, -.275)), (v(0, .69, -.46), v(0, .75, -.34))
    column = union(cone(*rod, .026, .026), cylinder(*sleeve, .045, .012))
    parts = [union(cushion, back), bolster, floor, axles, column]
    path = [spine[0], spine[1], (spine[1] + spine[2]) / 2 + v(0, -.03, .02), spine[2], spine[3], spine[4]]
    side_tube = sweep(path, girth, 6).on(tube(spine, girth, 4), settle=False)
    pieces = [slab(v(0, .5, .12), (.25, .055, .2), .045, skip=("-y",)).on(cushion, settle=False), slab(v(0, .8, .37), (.24, .31, .05), .045, rot(x=11), skip=("-y",)).on(back, settle=False),
              side_tube, side_tube.flipped(), Cage([(-.35, .36, -.47), (.35, .36, -.47), (.35, .36, .37), (-.35, .36, .37)], [(0, 1, 2, 3)]).on(half(1, .36), settle=False)]
    for axle, r in ((FRONT, .035), (REAR, .045)):
        pieces.append(rings([lathe(axle * v(s, 1, 1), (1, 0, 0), [(0, r)], 6).points for s in (-1, 1)]).on(cylinder(axle * v(-3, 1, 1), axle * v(3, 1, 1), r), settle=False))
    tall, short = np.linalg.norm(rod[1] - rod[0]), np.linalg.norm(sleeve[1] - sleeve[0])
    pieces.append(lathe(rod[0], rod[1] - rod[0], [(0, .026), (tall, .026)], 6).on(cone(*rod, .026, .026), settle=False))
    pieces.append(lathe(sleeve[0], sleeve[1] - sleeve[0], [(0, .034), (.012, .045), (short - .012, .045), (short, .034)], 8, True, True).on(cylinder(*sleeve, .045, .012), settle=False))
    base = painter(parts, [v(.17, .165, .18), v(.15, .145, .16), DARK * .8, STEEL * .7, STEEL * 1.1], [.6, .55, .8, .45, .3], [0, 0, 0, .8, .85])

    def paint(p):
        c, r, m, g = base(p)
        q = side(p)
        edge = smoothstep(.012, .004, np.abs(q[:, 0] - .222)) * (nearest(parts, p) == 1) * (p[:, 1] > .58)
        crease = smoothstep(.008, .002, np.abs(q[:, 0] - .1)) + smoothstep(.008, .002, np.abs(np.mod(p[:, 1], .17) - .085))
        c = c * (1 - .4 * np.clip(crease, 0, 1) * (nearest(parts, p) == 0))[:, None]
        return mix(c, np.tile(TEAL, (len(p), 1)), edge), r, m, g

    def relief(p):
        q = side(p)
        return -.006 * smoothstep(.012, .002, np.minimum(np.abs(q[:, 0] - .1), np.abs(np.mod(p[:, 1], .17) - .085))) * (nearest(parts, p) == 0)
    return Retopo("habitacle", union(*parts), join(*pieces), paint, relief, density=.75)


def bar(a, b, tall, deep):
    """Barre de feu rectangulaire entre deux points."""
    ahead = (b - a) / np.linalg.norm(b - a)
    out = np.cross(ahead, v(0, 1, 0)); out /= np.linalg.norm(out)
    turn = np.stack([ahead, np.cross(out, ahead), out], -1).astype(F)
    size = (np.linalg.norm(b - a) / 2, tall, deep)
    return box((a + b) / 2, size, .013, turn), slab((a + b) / 2, size, .013, turn)


def drive():
    """Moteur électrique à l'arrière, diffuseur et feux."""
    c = v(0, .46, 0)
    profile = [(.9, .185), (1.0, .185), (1.02, .168), (1.02, .142), (1.008, .135), (1.008, .098), (1.022, .09), (1.036, .07)]

    def can(p):
        """Tambour tourné selon `profile`."""
        r = np.hypot(p[:, 0], p[:, 1] - c[1])
        edge = np.array(profile[::-1], F)
        return np.maximum(p[:, 2] - np.interp(r, edge[:, 1], edge[:, 0]), r - .185) * .7
    drum = lathe(c, (0, 0, 1), profile, 16, end=True, cuts=(1,)).on(can, settle=False)
    hoop = [v(-.2, .59, 1.0), v(-.13, .67, 1.0), v(.13, .67, 1.0), v(.2, .59, 1.0)]
    roof = tube(hoop, .022, 1)
    rods = [(v(.17, y, .96), v(.36, y, .96)) for y in (.5, .42)]
    pipes = mirror(union(*[cone(a, b, .02, .02) for a, b in rods]))
    fins = box(v(0, .19, 1.03), (.31, .06, .05), .025)
    tail, head = box(v(.45, .785, 1.055), (.125, .017, .014), .006), bar(v(.155, .232, -1.535), v(.39, .278, -1.347), .021, .024)
    parts = [can, roof, pipes, fins, mirror(tail), mirror(head[0])]
    pieces = [drum, sweep(hoop, .022, 5).on(roof, settle=False), slab(v(0, .19, 1.03), (.31, .06, .05), .025, skip=("-z",)).on(fins, settle=False)]
    lit = slab(v(.45, .785, 1.055), (.125, .017, .014), .006, skip=("-z",)).on(tail, settle=False)
    lamp = head[1].on(head[0], settle=False)
    for a, b in rods:
        pipe = lathe(a, b - a, [(0, .02), (.19, .02)], 5).on(cone(a, b, .02, .02), settle=False)
        pieces += [pipe, pipe.flipped()]
    pieces += [lit, lit.flipped(), lamp, lamp.flipped()]
    base = painter(parts, [STEEL * .55, STEEL * 1.1, STEEL, DARK * 1.7, CYAN, CYAN], [.38, .3, .3, .5, .2, .2], [.75, .85, .85, .1, 0, 0], [0, 0, 0, 0, 1, 1])

    def paint(p):
        """Anneau lumineux du moteur et ouvertures du diffuseur : peints, sans polygone."""
        col, rough, metal, glow = base(p)
        which, r = nearest(parts, p), np.hypot(p[:, 0], p[:, 1] - c[1])
        halo = smoothstep(.006, .002, np.abs(r - .117) - .015) * (which == 0) * (p[:, 2] > 1.0)
        x, y = np.abs(p[:, 0]), p[:, 1]
        gap = (which == 3) & (np.maximum(np.abs(x - .155) - .11 + .5 * np.abs(y - .19), np.abs(y - .19) - .036) < 0) & (p[:, 2] > 1.05)
        col = np.where(gap[:, None], DARK * .5, col)
        return mix(col, np.tile(CYAN, (len(p), 1)), halo), np.where(gap, .8, rough), metal * ~gap * (1 - halo), np.maximum(glow, halo)
    return Retopo("moteur", union(*parts), join(*pieces), paint)


def build():
    return studio.build("volt", [bodywork, scoop, cabin, drive], 1024)


if __name__ == "__main__":
    studio.run(build())
