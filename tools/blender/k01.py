"""K-01 Classic : coque, moteur, siège, chromes. Cotes relevées sur la planche de référence (vues de côté, de face et de dos),
à l'échelle des roues du jeu : essieux à z = -0,76 et 0,64, 1 pixel = 3,3 à 3,7 mm selon la vue."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from studio import Part
from volumes import *

CREAM, STEEL, DARK, RUBBER = v(.95, .87, .72), v(.62, .61, .6), v(.12, .11, .115), v(.2, .19, .2)
HULL = [[-1.26, .235, .27, .1], [-1.15, .28, .322, .15], [-.95, .36, .345, .21], [-.7, .445, .38, .275], [-.5, .488, .405, .313], [-.3, .488, .41, .313],
        [0, .488, .412, .312], [.3, .492, .412, .312], [.6, .502, .415, .316], [.85, .51, .405, .29], [.96, .515, .375, .215]]


def painter(parts, colours, rough, metal, glow=None):
    """Couleur et matière selon la forme la plus proche, à peine usées."""
    def paint(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        n = noise(p * 45)
        c = np.array(colours, F)[which] * (.97 + .06 * n)[:, None]
        g = np.array(glow, F)[which] if glow else 0.0
        return c, (np.array(rough, F)[which] + .1 * (n - .5)), np.array(metal, F)[which], g
    return paint


def frame(c, w, h, r, square=.55, axis=2):
    """Jonc fermé en superellipse, face à l'axe Z."""
    a = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    x, y = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** square * w, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** square * h
    return tube([v(c[0] + i, c[1] + j, c[2]) for i, j in zip(x, y)], r, 2, closed=True)


def solid_hull():
    pods = mirror(cone(v(.36, .375, -1.09), v(.325, .42, -.72), .098, .05))
    return union(loft(HULL, 3.1), pods, k=.055)


def sill(p):
    """Bord de l'habitacle vu de côté : bas au niveau du pilote, relevé vers le capot et l'arrière."""
    z = p[:, 2]
    up = .30 * smoothstep(-.27, -.47, z) + .30 * smoothstep(.12, .33, z)
    return (.56 + up - p[:, 1]) * .8


def shell_body():
    hull = solid_hull()
    cockpit = box(v(0, .66, -.02), (.335, .4, .43), .12)
    bay = box(v(0, .86, .66), (.285, .15, .245), .03)
    mouth = clip(loft([[-1.4, .225, .235, .075], [-1.17, .225, .235, .075]], 3.4), half(2, -1.17))
    back = box(v(0, .47, .985), (.175, .08, .05), .03)
    lamps = mirror(cylinder(v(.36, .375, -1.3), v(.36, .375, -1.15), .078, .01))
    shape = cut(cut(hull, sill, k=.035), cockpit, bay, mouth, back, lamps, k=.02)

    def paint(p):
        n = noise(p * 30)
        return v(1, 1, 1) * (.97 + .04 * n)[:, None], .3 + .06 * n, 0.0, 0.0

    def relief(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        nose = np.abs(z + 1.09 - .12 * (y - .3))
        tail = np.abs(z - .4) + .1 * smoothstep(.36, .3, x)
        return -.004 * smoothstep(.006, .001, np.minimum(nose, tail))
    return Part("coque", shape, (-.52, .08, -1.34), (.52, .92, 1.04), .0115, 3600, paint, relief, team=True, density=1.0)


def stripe():
    """Bande crème du nez au bord du capot, en légère surépaisseur."""
    hull = loft(HULL, 3.1)
    edge = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - .098, -p[:, 1] + .3), np.maximum(p[:, 2] + .5, -p[:, 2] - 1.235))
    shape = clip(shell(grow(hull, .004), .005), edge, k=.003)

    def paint(p):
        n = noise(p * 35)
        rim = smoothstep(.004, .0, np.abs(np.abs(p[:, 0]) - .089))
        return CREAM * (.96 + .06 * n - .1 * rim)[:, None], .34, 0.0, 0.0
    return Part("bande", shape, (-.12, .25, -1.3), (.12, .86, -.44), .0055, 420, paint)


def seat():
    cushion = box(v(0, .56, .1), (.265, .06, .2), .05, rot(x=4))
    back = box(v(0, .86, .36), (.265, .32, .055), .05, rot(x=14))
    wings = mirror(union(tube([v(.265, .58, -.06), v(.285, .62, .12), v(.29, .72, .27), v(.27, .95, .35), v(.21, 1.12, .41)], [.045, .055, .055, .052, .045]), k=.03))
    top = tube([v(-.21, 1.12, .41), v(0, 1.155, .43), v(.21, 1.12, .41)], .05)
    shape = union(cushion, back, wings, top, k=.035)

    def ribs(p):
        return np.abs(np.mod(p[:, 0] + .0375, .075) - .0375)

    def inner(p):
        return smoothstep(.2, .17, np.abs(p[:, 0])) * smoothstep(1.09, 1.05, p[:, 1])

    def paint(p):
        n = noise(p * 60)
        crease = smoothstep(.007, .001, ribs(p)) * inner(p)
        return v(.2, .185, .19) * (.9 + .2 * n - .45 * crease)[:, None], .58 + .1 * n, 0.0, 0.0

    def relief(p):
        return .013 * inner(p) * (np.sqrt(np.clip(ribs(p) / .0375, 0, 1)) - .8)
    return Part("siege", shape, (-.4, .43, -.2), (.4, 1.26, .55), .0095, 1300, paint, relief)


def lining():
    """Habitacle, fonds de calandres, dessous et essieux sombres."""
    tub = clip(cut(box(v(0, .5, -.02), (.355, .3, .45), .1), box(v(0, .62, -.02), (.33, .38, .425), .09)), half(1, .55), k=.01)
    belly = box(v(0, .185, -.12), (.2, .025, .8), .012)
    parts = [tub, belly, box(v(0, .225, -1.2), (.25, .085, .03), .02), box(v(0, .47, .945), (.18, .085, .02), .01),
             cylinder(v(-.6, .4, .64), v(.6, .4, .64), .045), cylinder(v(-.55, .29, -.76), v(.55, .29, -.76), .034), box(v(0, .72, .66), (.275, .02, .235), .01)]
    return Part("habitacle", union(*parts), (-.66, .12, -1.27), (.66, .8, 1.0), .0125, 1100,
                painter(parts, [DARK, STEEL * .55, DARK * .7, DARK * .7, STEEL * .5, STEEL * .7, STEEL * .4], [.8, .5, .8, .8, .45, .4, .5], [0, .6, 0, 0, .7, .8, .7]), density=.7)


def chrome():
    nose = frame(v(0, .225, -1.262), .272, .108, .036)
    slats = [cone(v(-.23, .225 + y, -1.225), v(.23, .225 + y, -1.225), .009, .009) for y in (-.045, -.015, .015, .045)]
    bumper = mirror(tube([v(.27, .2, -1.2), v(.41, .195, -1.19), v(.485, .205, -1.1), v(.475, .235, -.93), v(.4, .28, -.8)], .04))
    bezels = mirror(ring(v(.36, .375, -1.17), v(0, 0, 1), .086, .019))
    pipe = mirror(union(tube([v(.44, .27, -.44), v(.455, .27, -.2), v(.455, .27, .1), v(.455, .285, .19), v(.45, .35, .235), v(.44, .42, .2), v(.38, .43, .19)], .042), ellipsoid(v(.44, .27, -.45), (.045, .045, .03)), k=.01))
    grill = frame(v(0, .47, .978), .178, .082, .019)
    vents = [cone(v(-.155, .47 + y, .97), v(.155, .47 + y, .97), .011, .011) for y in (-.045, -.015, .015, .045)]
    arms = mirror(union(cone(v(.18, .33, -.9), v(.5, .3, -.77), .02, .024), cone(v(.18, .33, -.6), v(.5, .3, -.75), .02, .024)))
    under = union(tube([v(-.4, .24, .86), v(-.15, .215, .9), v(.15, .215, .9), v(.4, .24, .86)], .034), mirror(box(v(.3, .235, .89), (.03, .05, .05), .012)))
    column = union(cone(v(0, .6, -.62), v(0, .79, -.275), .026, .026), cylinder(v(0, .7, -.44), v(0, .75, -.35), .043, .012))
    parts = [nose, bumper, bezels, pipe, grill, arms, under, column] + slats + vents
    metal = [STEEL * 1.12] * 5 + [STEEL * .8] * 2 + [STEEL] + [STEEL * .55] * 4 + [STEEL * .9] * 4
    return Part("chromes", union(*parts), (-.6, .1, -1.34), (.6, .86, 1.03), .0092, 3000,
                painter(parts, metal, [.26] * 8 + [.4] * 8, [.9] * 16), density=.85)


def engine():
    y0 = .74
    crank = box(v(0, y0 + .05, .66), (.2, .075, .19), .03)
    core = box(v(0, .95, .66), (.165, .16, .145), .02)
    fins = [box(v(0, .885 + i * .041, .66), (.218, .0115, .192), .009) for i in range(5)]
    cover = union(box(v(0, 1.098, .66), (.21, .03, .185), .02), box(v(0, 1.13, .66), (.15, .03, .13), .02), k=.02)
    intake = cut(union(box(v(0, 1.195, .63), (.112, .058, .1), .028), box(v(0, 1.145, .63), (.085, .03, .075), .015), k=.02),
                 box(v(0, 1.2, .74), (.07, .026, .1), .012), box(v(0, 1.2, .53), (.07, .026, .04), .012))
    plug = union(cylinder(v(.135, 1.1, .745), v(.135, 1.185, .745), .036, .01), cylinder(v(.135, 1.17, .745), v(.135, 1.205, .745), .024, .008))
    cap = [mirror(cylinder(v(.115, y0 + .05, .84), v(.115, y0 + .05, .875), .042, .012)), mirror(cylinder(v(.19, y0 + .07, .7), v(.232, y0 + .07, .7), .06, .012))]
    bolts = [mirror(ellipsoid(v(.17, 1.13, z), (.022, .014, .022))) for z in (.53, .79)] + [mirror(ellipsoid(v(.115, y0 + .05, .876), (.016, .016, .012)))]
    parts = [crank, core, union(*fins), cover, intake, plug, union(*cap), union(*bolts)]
    colours = [STEEL * .72, STEEL * .3, STEEL * .98, STEEL * 1.05, STEEL * 1.08, STEEL * .85, STEEL * .95, v(.72, .56, .32)]
    return Part("moteur", union(*parts), (-.26, .68, .44), (.26, 1.28, .9), .0078, 3400,
                painter(parts, colours, [.45, .6, .32, .28, .26, .35, .3, .35], [.8, .7, .85, .9, .9, .85, .9, .85]))


def exhaust():
    a, b = v(-.29, .84, .84), v(-.4, 1.05, 1.17)
    d = (b - a) / np.linalg.norm(b - a)
    horn = cut(union(cone(a - d * .05, a + d * .05, .046, .05), cone(a + d * .07, b, .062, .082), ring(a + d * .07, d, .056, .018), ring(b, d, .078, .012), k=.01),
               cone(a + d * .2, b + d * .1, .05, .07), half(0, -9), k=.004)
    end = lambda p: (p - b) @ d - .002
    horn = clip(horn, end, k=.004)
    bend = tube([v(-.12, .8, .8), v(-.21, .79, .82), v(-.275, .8, .83), a], .042)
    parts = [horn, bend]

    def paint(p):
        c, r, m, g = painter(parts, [STEEL * 1.08, v(.5, .38, .28)], [.27, .4], [.9, .85])(p)
        t = (p - a) @ d
        hole = smoothstep(.058, .05, length(p - a - t[:, None] * d)) * (t > .16)
        soot = smoothstep(.24, .4, t) * .25
        return mix(c * (1 - soot)[:, None], np.tile(v(.04, .04, .045), (len(p), 1)), hole), r + .4 * hole, m * (1 - hole), g
    return Part("echappement", union(*parts, k=.008), (-.52, .7, .74), (-.06, 1.18, 1.3), .0072, 900, paint)


def lamps():
    lens = mirror(ellipsoid(v(.36, .375, -1.155), (.078, .078, .035)))

    def paint(p):
        r = np.hypot(np.abs(p[:, 0]) - .36, p[:, 1] - .375)
        c = mix(np.tile(v(1, .78, .4), (len(p), 1)), np.tile(v(1, .97, .82), (len(p), 1)), smoothstep(.07, .02, r))
        ridge = .93 + .07 * np.sin(p[:, 0] * 420)
        return c * ridge[:, None], .15, 0.0, .8 * smoothstep(.08, .05, r)
    return Part("phares", lens, (-.46, .28, -1.21), (.46, .47, -1.1), .0085, 300, paint)


def build():
    return studio.build("k01", [shell_body, stripe, seat, lining, chrome, engine, exhaust, lamps], 1024)


if __name__ == "__main__":
    studio.run(build())
