"""Zap, pilote robot du K-03 Volt : casque à écran, antennes, corps articulé et volant. Proportions relevées sur la planche
(1 pixel = 2,1 mm). Même squelette que Niko, topologie en boucles (cages.py) ; le visage est un écran à part (zap_ecran.py) dessiné par kart_screen.gdshader."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from cages import *
from studio import Retopo
from volumes import *

WHITE, CREAM, DARK, CYAN, STEEL = v(1, 1, 1), v(.93, .87, .84), v(.14, .13, .15), v(.25, 1, .97), v(.6, .59, .61)
SCREEN = v(.02, .022, .035)   # Comme le fond de kart_screen.gdshader.
D = v(0, .02, 0)              # Décalage du pilote dans le kart.
H = D + v(0, 1.25, .12)       # Centre de la tête.
WHEEL = D + v(0, .76, -.23)
COLUMN = v(0, .42, .91) / np.linalg.norm([.42, .91])
RISE = np.cross(COLUMN, v(1, 0, 0))

J = D + v(0, 0, -.02)
JOINTS = {"ROOT": v(0, 0, 0), "TORSO": J + v(0, .45, .17), "HEAD": J + v(0, 1.0, .14), "LEFT": J + v(-.2, .88, .16), "RIGHT": J + v(.2, .88, .16),
          "WHEEL": J + v(0, .75, -.2), **dict.fromkeys(["TAIL", "TAIL_MIDDLE", "TAIL_TIP"], D), "GOGGLES": D + v(0, 1.35, .42),
          **dict.fromkeys(["JAW", "CORNERS", "BROW_LEFT", "BROW_RIGHT", "EYE_LEFT", "EYE_RIGHT", "LIDS"], H)}
PARENTS = {"TORSO": "ROOT", "HEAD": "TORSO", "LEFT": "TORSO", "RIGHT": "TORSO", "WHEEL": "ROOT", "TAIL": "ROOT", "TAIL_MIDDLE": "TAIL",
           "TAIL_TIP": "TAIL_MIDDLE", **dict.fromkeys(["GOGGLES", "JAW", "CORNERS", "BROW_LEFT", "BROW_RIGHT", "EYE_LEFT", "EYE_RIGHT", "LIDS"], "HEAD")}


def rigid(bone):
    return lambda p: {bone: np.ones(len(p), F)}


def side(p):
    return np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)


def tile(colour, p):
    return np.tile(colour, (len(p), 1))


def grime(p):
    return (.96 + .07 * noise(p * 50))[:, None]


def nearest(parts, p):
    return np.argmin(np.stack([f(p) for f in parts], -1), -1)


def inside(polygon, x, y):
    """Points à l'intérieur d'un polygone."""
    result = np.zeros(len(x), bool)
    for (xa, ya), (xb, yb) in zip(polygon, polygon[1:] + polygon[:1]):
        result ^= ((ya > y) != (yb > y)) & (x < (xb - xa) * (y - ya) / (yb - ya + 1e-9) + xa)
    return result


# --- Tête
def skull(p):
    return box(H + v(0, .0, .005), (.252, .24, .255), .15)(p)


def visor(p, inset=0.0):
    """Contour de l'écran, vu de face."""
    q = p - H
    d = np.stack([np.abs(q[:, 0]) - .222, np.abs(q[:, 1] + .05) - .138], -1) + .075
    return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - .075 + inset


def contour(w, low, high, corner, n=20):
    """Rectangle arrondi à `n` sommets, vu de face ; les colonnes restent alignées d'une boucle à l'autre."""
    a = 2 * np.pi * (np.arange(n) + .5) / n
    x, y = np.cos(a), np.sin(a)
    k = (np.abs(x) ** corner + np.abs(y) ** corner) ** (-1 / corner)
    return np.stack([x * k * w, (low + high) / 2 + y * k * (high - low) / 2], -1)


def head_cage(shape):
    """Du bord de l'écran à la nuque : vitre, joue de la visière, casque. Rien derrière l'écran, qui est une plaque à part."""
    loops = []
    for inset, start in ((-.026, "vitre"), (-.008, "bord"), (.014, "avant")):
        # Le vrai contour de l'écran, décalé : l'arête vive tombe pile sur une boucle, coins compris.
        aim = contour(.222, -.188, .088, 4.5)
        near, far = np.full(len(aim), .5), np.full(len(aim), 1.4)
        middle = np.array([0, -.05], F)
        for _ in range(24):
            t = (near + far) / 2
            ring = middle + (aim - middle) * t[:, None]
            out = visor(np.concatenate([ring, np.zeros((len(ring), 1))], -1).astype(F) + H) > inset
            near, far = np.where(out, near, t), np.where(out, t, far)
        p = np.concatenate([ring, np.full((len(ring), 1), -.5)], -1).astype(F) + H
        surface = (lambda q: skull(q) + .013) if start == "vitre" else (lambda q: skull(q) - (.006 if start == "bord" else .004))
        for _ in range(60):
            p[:, 2] += np.maximum(surface(p), 0) * .7
        loops.append(p)
    for w, low, high, corner, z in ((.247, -.232, .222, 3.4, -.13), (.252, -.24, .24, 3.2, -.03), (.252, -.24, .24, 3.2, .1), (.238, -.226, .226, 3.2, .2), (.17, -.165, .165, 2.8, .26)):
        ring = contour(w, low, high, corner)
        p = np.concatenate([ring, np.full((len(ring), 1), z)], -1).astype(F) + H
        loops.append(cast(skull, [H + v(0, 0, z * .8)] * len(p), p - H - v(0, 0, z * .8), .6))
    return rings(loops, end=True, cuts=(1, 4))


def head():
    recess = lambda p: np.maximum.reduce([visor(p), p[:, 2] - H[2] + .08, -(skull(p) + .016)])
    lip = lambda p: np.maximum.reduce([np.abs(visor(p, -.012)) - .014, skull(p) - .008, p[:, 2] - H[2] + .1])
    shape = cut(union(skull, lip, k=.012), recess, k=.005)
    neck = cylinder(H + v(0, -.32, .0), H + v(0, -.2, .0), .075, .01)
    parts = [shape, neck]

    def zones(p):
        q = side(p) - H * v(0, 1, 1)
        x, y, z = q.T
        glass = (visor(p) < -.004) & (z < -.08) & (skull(p) < -.004)
        cap = np.where(z < .08, y - .105 - .05 * smoothstep(.13, .24, x), y - .05 - np.maximum(x - .15, 0) * 1.1)
        cap = smoothstep(-.003, .003, cap)
        tiles = (np.mod(np.floor(q[:, 0] / .044 + .5) + np.floor((y - .02) / .038), 2) < 1) & (x < .066) & (y > .134) & (y < .21) & (z < -.05)
        return glass, cap * ~tiles, neck(p) < shape(p)

    def paint(p):
        glass, cap, throat = zones(p)
        c = mix(tile(CREAM, p), tile(WHITE, p), cap) * grime(p)
        c = np.where(throat[:, None], DARK, np.where(glass[:, None], SCREEN, c))
        return c, np.where(glass, .12, np.where(throat, .6, .32)), 0.0, 0.0

    def mask(p):
        glass, cap, throat = zones(p)
        return cap * ~glass * ~throat

    def relief(p):
        q = side(p) - H * v(0, 1, 1)
        x, y, z = q.T
        edge = np.where(z < .08, y - .105 - .05 * smoothstep(.13, .24, x), y - .05 - np.maximum(x - .15, 0) * 1.1)
        plate = np.where(z > .1, np.maximum(np.abs(x) - .13, np.abs(y + .15) - .04), 1)
        return -.004 * smoothstep(.006, .001, np.minimum(np.abs(edge), np.abs(plate)))
    shell = head_cage(shape)
    shell.on(skull, settle=False)
    first = np.arange(len(shell.points)) // 20
    out = shell.points - H - v(0, -.05, 0)
    shell.normals[first == 0] = v(0, 0, -1)
    shell.normals[first == 1] = (v(0, 0, -.9) - out * v(1, 1, 0))[first == 1]
    shell.normals /= length(shell.normals)[:, None]
    throat = lathe(H + v(0, -.32, 0), (0, 1, 0), [(0, .075), (.12, .075)], 8).on(neck, settle=False)
    return Retopo("tete", union(*parts), join(shell, throat), paint, relief, team=mask, bones=rigid("HEAD"), density=1.15)


def ears():
    """Écouteurs et antennes."""
    hub = H + v(.0, -.065, .03)
    pad = union(cylinder(hub + v(.225, 0, 0), hub + v(.315, 0, 0), .148, .03), cylinder(hub + v(.3, 0, 0), hub + v(.335, 0, 0), .108, .015), k=.01)
    base, tip = H + v(.3, .055, .035), H + v(.325, .385, .16)
    axis = tip - base
    tall = np.linalg.norm(axis)
    axis = axis / tall
    across = np.cross(axis, v(1, 0, 0)); across /= np.linalg.norm(across)
    out = np.cross(across, axis)

    def local(p):
        q = p - base
        return q @ out, q @ axis, q @ across

    def blade(p):
        a, h, b = local(p)
        t = np.clip(h / tall, 0, 1)
        d = np.stack([np.abs(a) - .042 + .02 * t, np.abs(b) - .068 + .04 * t, np.abs(h - tall / 2) - tall / 2], -1) + .014
        return (length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - .014) * .93
    parts = [pad, blade]

    def paint(p):
        q = side(p)
        which, r = nearest(parts, q), np.hypot(q[:, 1] - hub[1], q[:, 2] - hub[2])
        outer = (q[:, 0] > H[0] + .318) & (which == 0)
        halo = outer * smoothstep(.007, .003, np.abs(r - .078) - .017)
        a, h, b = local(q)
        t = h / tall
        glow = (which == 1) * smoothstep(.003, -.003, np.maximum(np.abs(np.abs(t - .3) - 0) * tall - .075, np.maximum(np.abs(a), np.abs(b)) * 0 + np.where(np.abs(b) > np.abs(a) * 1.4, np.abs(a) - .02, np.abs(b) - .033 + .04 * (t - .15))))
        c = tile(WHITE, p) * grime(p)
        c = np.where((outer & (r < .1))[:, None], DARK * .6, c)
        lit = np.maximum(halo, glow)
        return mix(c, tile(CYAN, p), lit), np.where(outer, .3, .32), 0.0, lit

    def mask(p):
        q = side(p)
        which, r = nearest(parts, q), np.hypot(q[:, 1] - hub[1], q[:, 2] - hub[2])
        return (1 - paint(p)[3]) * ~((which == 0) & (r < .1) & (q[:, 0] > .318))
    dish = lathe(hub, (1, 0, 0), [(.215, .148), (.292, .148), (.315, .128), (.318, .108), (.335, .1)], 14, end=True, cuts=(2,)).on(pad, settle=False)
    # Lame : quatre pans et une boucle de chanfrein en haut.
    loops = []
    for t, shrink in ((-.02, 1), (.94, 1), (1, .72)):
        w, d = (.042 - .02 * t) * shrink, (.068 - .04 * t) * shrink
        loops.append([base + axis * tall * t + out * x * w + across * y * d for x, y in ((-1, -.55), (-.55, -1), (.55, -1), (1, -.55), (1, .55), (.55, 1), (-.55, 1), (-1, .55))])
    fin = rings(loops, end=True).on(blade, settle=False)
    return Retopo("antennes", mirror(union(*parts)), join(dish, fin), paint, team=mask, bones=rigid("HEAD"), mirrored=True)


# --- Corps
BOLT = [(.02, .068), (-.05, -.012), (-.008, -.012), (-.028, -.072), (.052, .014), (.01, .014), (.036, .068)]


def torso_bones(p):
    t = smoothstep(.42, .56, p[:, 1] - D[1])
    return {"TORSO": t, "ROOT": 1 - t}


def body():
    chest = union(box(D + v(0, .8, .155), (.148, .125, .118), .07), ellipsoid(D + v(0, .72, .155), (.115, .1, .1)), k=.05)
    waist = cylinder(D + v(0, .55, .16), D + v(0, .72, .155), .08, .01)
    pelvis = union(ellipsoid(D + v(0, .52, .155), (.15, .1, .13)), box(D + v(0, .56, .155), (.12, .05, .1), .04), k=.03)
    pack = box(D + v(0, .8, .27), (.075, .07, .025), .015)
    balls = mirror(ellipsoid(D + v(.195, .87, .145), (.068, .072, .072)))
    parts = [chest, waist, pelvis, pack, balls]

    def paint(p):
        which = nearest(parts, p)
        q = p - D
        c = np.array([WHITE, DARK, CREAM, DARK * 1.4, CREAM], F)[which] * grime(p)
        bolt = inside(BOLT, q[:, 0], q[:, 1] - .815) * (which == 0) * (q[:, 2] < .1)
        ports = (which == 3) * (np.abs(np.abs(q[:, 1] - .8) - .028) < .009) * (np.abs(q[:, 0]) < .045)
        lit = np.maximum(bolt, ports).astype(F)
        return mix(c, tile(CYAN, p), lit), np.array([.32, .6, .32, .45, .32], F)[which], 0.0, lit

    def mask(p):
        return (nearest(parts, p) == 0) * (1 - paint(p)[3])

    def relief(p):
        q = p - D
        return -.003 * smoothstep(.006, .001, np.abs(np.abs(q[:, 0]) - .1)) * (nearest(parts, p) == 0) * (q[:, 1] < .72)
    def stack(shape, levels, sides, start=False, end=False):
        """Boucles horizontales posées sur le volume, aux hauteurs données."""
        w = 2 * np.pi * (np.arange(sides) + .5) / sides
        d = np.stack([np.cos(w), np.zeros(sides), np.sin(w)], -1)
        return rings([cast(shape, [D + v(0, y, .155)] * sides, d, .4) for y in levels], start=start, end=end).on(shape, settle=False)
    trunk = stack(chest, (.655, .7, .77, .85, .9, .921), 12, end=True)
    middle = lathe(D + v(0, .56, .157), (0, 1, 0), [(0, .08), (.13, .08)], 8).on(waist, settle=False)
    hips = stack(pelvis, (.44, .48, .54, .59, .608), 10, start=True, end=True)
    socket = slab(D + v(0, .8, .27), (.075, .07, .025), .015, skip=("-z",)).on(pack, settle=False)
    knob = ball(D + v(.195, .87, .145), (.068, .072, .072)).on(balls, settle=False)
    return Retopo("corps", union(*parts, k=.004), join(trunk, middle, hips, socket, knob, knob.flipped()), paint, relief, team=mask, bones=torso_bones, density=1.1)


def legs():
    thigh = tube([D + v(.09, .5, .12), D + v(.15, .56, -.08), D + v(.17, .57, -.22)], [.07, .062, .058], 3)
    guard = cone(D + v(.135, .555, -.03), D + v(.165, .575, -.17), .092, .083)
    knee = ellipsoid(D + v(.17, .575, -.25), (.066, .066, .066))
    shin = union(cone(D + v(.17, .52, -.3), D + v(.165, .4, -.42), .085, .108), box(D + v(.165, .37, -.44), (.095, .05, .1), .04), k=.04)
    disc = cylinder(D + v(.255, .445, -.375), D + v(.283, .445, -.375), .046, .01)
    shoe = union(box(D + v(.165, .335, -.5), (.085, .035, .135), .03), ellipsoid(D + v(.165, .365, -.55), (.08, .06, .09)), k=.03)
    parts = [thigh, guard, knee, shin, disc, shoe]
    flat = mirror(union(*parts, k=.006))

    def zones(p):
        q = side(p)
        which = nearest(parts, q)
        r = np.hypot(q[:, 1] - D[1] - .445, q[:, 2] + .375)
        plate = (which == 3) & (q[:, 0] > .2) & (r < .085)
        toe = (which == 5) & (q[:, 1] > D[1] + .335)
        return which, r, plate, toe

    def paint(p):
        which, r, plate, toe = zones(p)
        c = np.array([DARK, WHITE, DARK, WHITE, DARK, WHITE], F)[which]
        c = np.where((plate | toe)[:, None], CREAM, c) * grime(p)
        lit = (which == 4) * smoothstep(.034, .03, r)
        return mix(c, tile(CYAN, p), lit), np.array([.6, .32, .55, .32, .4, .34], F)[which], 0.0, lit

    def mask(p):
        which, r, plate, toe = zones(p)
        return np.isin(which, [1, 3, 5]) & ~plate & ~toe

    def bones(p):
        t = smoothstep(.42, .56, p[:, 1] - D[1]) * smoothstep(-.12, .02, p[:, 2])
        return {"TORSO": t, "ROOT": 1 - t}
    # Boucles serrées au genou ; le pied, surtout caché par le capot, reste simple.
    upper = sweep([D + v(.09, .5, .12), D + v(.15, .56, -.08), D + v(.17, .57, -.22)], [.07, .062, .058], 6, False, False).on(thigh, settle=False)
    plate = sweep([D + v(.135, .555, -.03), D + v(.165, .575, -.17)], [.092, .083], 8, dome=.45).on(guard, .02)
    joint = ball(D + v(.17, .575, -.25), (.066, .066, .066)).on(knee, settle=False)
    a, b = D + v(.17, .52, -.3), D + v(.165, .385, -.43)
    boot = sweep([a, a + (b - a) * .45, b, D + v(.165, .35, -.45)], [.082, .098, .108, .106], 8, True, False, dome=.5).on(shin, .03)
    badge = lathe(D + v(.245, .445, -.375), (1, 0, 0), [(0, .046), (.03, .046), (.038, .038)], 10, end=True).on(disc, settle=False)
    foot = slab(D + v(.165, .345, -.52), (.085, .06, .13), .032).on(shoe, .02)
    return Retopo("jambes", mirror(union(*parts)), join(upper, plate, joint, boot, badge, foot), paint, team=mask, bones=bones, density=.85, mirrored=True)


def arms():

    def rim(angle, r, rise):
        a = np.radians(angle)
        return WHEEL + v(.155, 0, 0) + v(1, 0, 0) * r * np.cos(a) + COLUMN * r * np.sin(a) + RISE * rise
    upper = tube([D + v(.21, .865, .14), D + v(.285, .83, .09), D + v(.325, .79, .03)], [.046, .044, .046], 3)
    a, b = D + v(.33, .785, .02), D + v(.262, .79, -.11)
    cuff = cylinder(a, b, .076, .02)
    palm = ellipsoid(rim(40, .062, 0), (.04, .062, .05), rot(x=25))
    wrist = cone(b, rim(40, .062, 0), .045, .04)
    fingers = [tube([rim(50, .062, w), rim(-20, .056, w), rim(-95, .052, w), rim(-170, .047, w)], [.026, .0265, .025, .021], 3) for w in (-.05, 0, .05)]
    thumb = tube([rim(60, .07, .03), rim(100, .056, .06), rim(145, .05, .072)], [.026, .024, .021], 3)
    parts = [upper, cuff, union(palm, wrist, k=.02), union(*fingers, thumb)]
    along_cuff = (b - a) / np.linalg.norm(b - a)

    def zones(p):
        q = side(p)
        return nearest(parts, q), (q - a) @ along_cuff / np.linalg.norm(b - a)

    def paint(p):
        which, t = zones(p)
        band = (which == 1) & (t > .3) & (t < .68)
        c = np.array([DARK, WHITE, DARK * 1.15, WHITE * .62], F)[which]
        return np.where(band[:, None], CREAM, c) * grime(p), np.array([.6, .32, .5, .4], F)[which], 0.0, 0.0

    def mask(p):
        which, t = zones(p)
        return ((which == 1) & ~((t > .3) & (t < .68))) | (which == 3)
    joint = JOINTS["RIGHT"]

    def bones(p):
        t = smoothstep(-.03, .04, np.abs(p[:, 0]) - joint[0] - (p[:, 1] - joint[1]) * .3)
        right = p[:, 0] > 0
        return {"RIGHT": t * right, "LEFT": t * ~right, "TORSO": 1 - t}
    # Boucles à l'épaule et au coude ; doigts à cinq pans, une boucle par phalange.
    sleeve = sweep([D + v(.21, .865, .14), D + v(.25, .85, .115), D + v(.285, .83, .09), D + v(.31, .81, .06), D + v(.325, .79, .03)], .046, 6, False, False).on(upper, settle=False)
    tall = np.linalg.norm(b - a)
    band = lathe(a, b - a, [(0, .05), (.0, .066), (.012, .076), (tall - .012, .076), (tall, .066), (tall, .045)], 10, start=True, cuts=(1,)).on(cuff, settle=False)
    hand = ball(rim(40, .062, 0), (.04, .062, .05), 2, rot(x=25)).on(palm, settle=False)
    link = lathe(b, rim(40, .062, 0) - b, [(0, .045), (.06, .042)], 6).on(wrist, settle=False)
    grips = [sweep([rim(50, .062, w), rim(-20, .056, w), rim(-95, .052, w), rim(-170, .047, w)], [.026, .0265, .025, .021], 5, False, True).on(f, settle=False) for w, f in zip((-.05, 0, .05), fingers)]
    grips.append(sweep([rim(60, .07, .03), rim(100, .056, .06), rim(145, .05, .072)], [.026, .024, .021], 5, False, True).on(thumb, settle=False))
    whole = union(*parts)
    return Retopo("bras", mirror(whole), join(sleeve, band, hand, link, *grips), paint, team=mask, bones=bones, mirrored=True)


def steering():
    hoop = ring(WHEEL, COLUMN, .155, .024)
    hub = union(cylinder(WHEEL - COLUMN * .03, WHEEL + COLUMN * .014, .045, .01),
                cone(WHEEL + v(-.14, 0, 0), WHEEL + v(.14, 0, 0), .015, .015), cone(WHEEL, WHEEL - RISE * .14, .015, .015), k=.012)
    parts = [hoop, hub]

    def paint(p):
        which = nearest(parts, p)
        return np.array([DARK * 1.1, STEEL], F)[which], np.array([.6, .3], F)[which], np.array([0, .85], F)[which], 0.0
    pieces = [torus(WHEEL, COLUMN, .155, .024, 16, 6).on(hoop, settle=False), lathe(WHEEL - COLUMN * .03, COLUMN, [(0, .045), (.036, .045), (.044, .036)], 8, end=True).on(hub, .004)]
    for a, b in ((WHEEL - v(.14, 0, 0), WHEEL + v(.14, 0, 0)), (WHEEL, WHEEL - RISE * .14)):
        pieces.append(lathe(a, b - a, [(0, .015), (np.linalg.norm(b - a), .015)], 4).on(cone(a, b, .015, .015), settle=False))
    return Retopo("volant", union(*parts), join(*pieces), paint, bones=rigid("WHEEL"), density=.8)


def build():
    return studio.build("zap", [head, ears, body, legs, arms, steering], 1024, JOINTS, PARENTS)


if __name__ == "__main__":
    studio.run(build())
