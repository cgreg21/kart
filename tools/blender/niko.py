"""Niko, pilote du K-01 : tête, corps, gants, lunettes, queue et volant. Lancer par tools/blender/build.sh.
Proportions relevées sur la planche de référence : 1 pixel = 1,77 mm, centre de la tête entre les yeux et les sourcils."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import studio
from studio import Part
from volumes import *

FUR, MASK, PALE, INNER = v(.44, .27, .2), v(.29, .18, .145), v(.96, .86, .71), v(.33, .2, .155)
CREAM, RED, LEATHER, STEEL, YELLOW = v(.96, .87, .73), v(1, 1, 1), v(.25, .21, .2), v(.62, .62, .63), v(.95, .66, .1)
D = v(0, .05, 0)          # Décalage du pilote dans le kart, comme KartBody.driver.
H = D + v(0, 1.25, .12)   # Centre de la tête.
WHEEL = D + v(0, .76, -.23)
COLUMN = v(0, .42, .91) / np.linalg.norm([.42, .91])
RISE = np.cross(COLUMN, v(1, 0, 0))   # Vers le haut dans le plan du volant.

# Mêmes articulations que KartBody._set_joints, dans l'ordre de KartDriver.Bone.
J = D + v(0, 0, -.02)
TAIL = [v(.22, .66, .36), v(.41, .84, .47), v(.56, .98, .66), v(.63, 1.18, .77), v(.58, 1.38, .78), v(.49, 1.49, .73)]
EYE = H + v(.08, -.017, -.202)
JOINTS = {"ROOT": v(0, 0, 0), "TORSO": J + v(0, .45, .17), "HEAD": J + v(0, 1.0, .14), "LEFT": J + v(-.2, .88, .16), "RIGHT": J + v(.2, .88, .16),
          "WHEEL": J + v(0, .75, -.2), "TAIL": TAIL[0], "TAIL_MIDDLE": TAIL[2], "TAIL_TIP": TAIL[3], "GOGGLES": D + v(0, 1.35, .42),
          "JAW": H + v(0, -.17, -.2), "CORNERS": H + v(0, -.1, -.25), "BROW_LEFT": H + v(-.085, .055, -.2), "BROW_RIGHT": H + v(.085, .055, -.2),
          "EYE_LEFT": EYE * v(-1, 1, 1), "EYE_RIGHT": EYE, "LIDS": EYE * v(0, 1, 1)}
PARENTS = {"TORSO": "ROOT", "HEAD": "TORSO", "LEFT": "TORSO", "RIGHT": "TORSO", "WHEEL": "ROOT", "TAIL": "ROOT", "TAIL_MIDDLE": "TAIL",
           "TAIL_TIP": "TAIL_MIDDLE", "GOGGLES": "HEAD", **dict.fromkeys(["JAW", "CORNERS", "BROW_LEFT", "BROW_RIGHT", "EYE_LEFT", "EYE_RIGHT", "LIDS"], "HEAD")}
MOUTH = .062  # Course de la mâchoire (m) entre bouche fermée et sourire de la planche.


def rigid(bone):
    return lambda p: {bone: np.ones(len(p), F)}


def plain(colour, rough=.7, metal=0.0, wear=.06):
    """Couleur unie, à peine nuancée."""
    def paint(p):
        n = noise(p * 40) * .6 + noise(p * 130) * .4
        return colour * (1 - wear + 2 * wear * n)[:, None], rough + .1 * (n - .5), metal, 0.0
    return paint


def shaded(colour, tint):
    return colour * tint[:, None]


# --- Tête
def head():
    def at(x, y, z):
        return H + v(x, y, z)

    skull = ellipsoid(H, (.255, .235, .25))
    base = union(skull,
                 mirror(ellipsoid(at(.14, -.09, -.055), (.134, .108, .15))),
                 ellipsoid(at(0, -.088, -.215), (.092, .06, .125)),
                 ellipsoid(at(0, -.15, -.155), (.09, .05, .1)), k=.07)
    base = union(base, mirror(ellipsoid(at(.085, .058, -.205), (.07, .022, .04), rot(z=-10))), k=.045)  # Arcades.
    turn = rot(x=6, z=-27)
    ear = mirror(cut(ellipsoid(at(.205, .185, .01), (.092, .128, .046), turn), ellipsoid(at(.203, .178, -.045), (.06, .092, .046), turn), k=.012))
    base = union(base, ear, k=.03)
    # Bouche ouverte en sourire, sous une lèvre qui remonte aux coins.
    smile = clip(ellipsoid(at(0, -.112, -.262), (.071, .066, .085)), lambda p: (p[:, 1] - H[1] + .113) - 2.6 * np.abs(p[:, 0]) ** 1.75, k=.006)
    base = cut(base, smile, k=.006)
    locks = []
    # Houppe : mèches pointues en éventail, la plus haute au centre, puis couchées vers l'arrière.
    for x, z, dx, tall, back, size in [(.0, -.09, .035, .135, .03, .034), (-.04, -.09, -.035, .085, .03, .03), (.045, -.09, .085, .1, .04, .032),
                                       (.085, -.06, .09, .055, .05, .028), (-.075, -.06, -.055, .05, .05, .026), (.02, -.03, .07, .13, .09, .036),
                                       (-.035, -.02, -.015, .115, .1, .036), (.06, .03, .07, .085, .14, .036), (-.06, .04, -.05, .08, .13, .036),
                                       (0, .07, .02, .06, .17, .04)]:
        y = .235 * np.sqrt(max(0, 1 - (x / .255) ** 2 - (z / .25) ** 2)) - .03
        locks.append(lock(at(x, y, z), at(x + dx, y + .03 + tall, z + back), size, (-dx * .25, .02, -.02)))
    # Nuque et côtés : quatre rangs serrés de mèches plates, pointes vers le bas et l'extérieur.
    for row, (y, out, drop, size, count, spread) in enumerate([(.185, .1, .0, .044, 5, 28), (.14, .11, -.005, .044, 8, 25), (.03, .075, -.12, .046, 9, 24), (-.035, .085, -.13, .046, 10, 22.5), (-.1, .075, -.12, .046, 11, 20), (-.15, .035, -.1, .044, 10, 20)]):
        for i in range(count):
            a = np.radians((i - (count - 1) / 2) * spread)
            d = v(np.sin(a), 0, np.cos(a))
            girth = np.sqrt(max(.1, 1 - (y / .235) ** 2))
            root = H + v(0, y, .0) + d * v(.23, 0, .222) * girth
            wave = .025 * np.sin(i * 2.3 + row * 1.7)
            locks.append(lock(root, root + d * out + v(wave, drop + wave * .6, 0), size, d * .022))
    # Côtés du visage : une mèche brune sous la sangle, puis les favoris clairs, vers l'extérieur et le bas.
    for x, y, z, w, h, size in [(.205, .035, -.03, .13, .0, .03), (.205, -.01, -.045, .15, -.04, .038), (.19, -.06, -.055, .155, -.075, .042), (.16, -.105, -.06, .14, -.105, .042), (.11, -.14, -.07, .09, -.085, .036)]:
        locks.append(mirror(lock(at(x, y, z), at(x + w, y + h, z + .035), size, (.01, -.012, -.01))))
    shape = union(base, *locks, k=.012)

    def paint(p):
        q = p - H
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        # Mèches de poils : stries rayonnant depuis la truffe.
        turnAngle = np.arctan2(q[:, 1] + .05, q[:, 0])
        away = length(q - v(0, -.05, -.34))
        strand = noise(np.stack([turnAngle * 38, away * 26, z * 6], -1))
        jag = (noise(np.stack([turnAngle * 22, away * 9, z * 2], -1)) - .5)
        front = smoothstep(.055, .0, z + jag * .1)
        # Masque : du coin de l'œil vers la joue, plus large au milieu.
        a = (x - .105) * .83 - (y + .03) * .56
        b = (x - .105) * .56 + (y + .03) * .83
        mask = smoothstep(.09, -.06, np.hypot(a / np.where(a > 0, .125, .085), b / np.where(a > 0, .058 - .12 * a, .064)) - 1 + jag * .3) * front
        # Clair : sourcils au-dessus du masque, joues, museau et menton.
        pale = smoothstep(.07, -.07, np.hypot((a - .015) / .165, (b - .014) / .097) - 1 + jag * .3)
        pale = np.maximum(pale, smoothstep(.07, -.07, np.hypot((x - .14) / .23, (y + .14) / .13) - 1 + jag * .35))
        pale = np.maximum(pale, smoothstep(.06, -.06, np.hypot(x / .1, (y + .11) / .075) - 1 + jag * .12) * smoothstep(-.1, -.16, z))
        pale *= front
        blaze = smoothstep(.01, -.01, x - (.021 + .045 * smoothstep(.0, .13, y)) + jag * .015) * smoothstep(-.085, -.05, y)
        pale *= 1 - blaze
        colour = mix(np.tile(FUR, (len(p), 1)), np.tile(PALE, (len(p), 1)), pale)
        colour = mix(colour, np.tile(MASK, (len(p), 1)), mask)
        # Oreilles : liseré clair, creux sombre.
        e = np.stack([x, y, z], -1) - v(.205, .185, .01)
        local = e @ turn
        high = smoothstep(.0, .03, y - .1 - .5 * (.2 - x)) * smoothstep(.17, .13, np.hypot(local[:, 0], local[:, 1])) * smoothstep(.12, .08, np.abs(local[:, 2])) * smoothstep(.095, .115, x)
        rim = np.hypot(local[:, 0] / .092, local[:, 1] / .128)
        ears = mix(np.tile(FUR * .85, (len(p), 1)), np.tile(PALE, (len(p), 1)), smoothstep(.62, .74, rim + jag * .08))
        high = high * smoothstep(.016, .004, ear(p))
        hollow = smoothstep(.012, -.004, ellipsoid(H + v(.203, .178, -.045), (.06, .092, .046), turn)(np.stack([x + H[0], p[:, 1], p[:, 2]], -1)))
        ears = mix(ears, np.tile(INNER, (len(p), 1)), hollow)
        colour = mix(colour, ears, high)
        # Pointes des mèches un peu plus claires, racines sombres.
        depth = smoothstep(-.005, .09, base(p))
        colour = shaded(colour, .9 + .15 * strand + .12 * depth)
        mouth = smoothstep(.006, .0, smile(p)) * smoothstep(-.12, -.2, z)
        colour = mix(colour, np.tile(v(.36, .07, .08), (len(p), 1)), mouth)
        return colour, .82 - .3 * mouth, 0.0, 0.0

    def relief(p):
        q = p - H
        a, away = np.arctan2(q[:, 1] + .05, q[:, 0]), length(q - v(0, -.05, -.34))
        calm = smoothstep(.0, .012, smile(p))
        return .0035 * calm * (noise(np.stack([a * 38, away * 26, q[:, 2] * 6], -1)) + .5 * noise(np.stack([a * 90, away * 40, q[:, 2] * 9], -1)) - .75)

    def bones(p):
        """Zones souples du visage. La mâchoire remonte chaque point jusqu'à la lèvre du haut, pas plus."""
        q = p - H
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        upper = -.113 + 2.6 * x ** 1.75
        gap = np.maximum(upper + .112 + .066 * np.sqrt(np.maximum(1 - (x / .071) ** 2, 0)), 0) * (x < .071)
        jaw = np.minimum(np.maximum(upper - y, 0), gap) / MOUTH * smoothstep(-.12, -.2, z) * smoothstep(-.27, -.19, y)
        corners = np.exp(-((x - .068) / .03) ** 2 - ((y + .095) / .04) ** 2) * smoothstep(-.1, -.17, z)
        brow = np.exp(-((x - .085) / .05) ** 2 - ((y - .06) / .032) ** 2) * smoothstep(-.08, -.15, z)
        jaw, corners = np.clip(jaw, 0, 1), corners * (1 - np.clip(jaw, 0, 1))
        right = q[:, 0] > 0
        return {"JAW": jaw, "CORNERS": corners, "BROW_RIGHT": brow * right, "BROW_LEFT": brow * ~right, "HEAD": np.maximum(1 - jaw - corners - brow, 0)}

    return Part("tete", shape, H - v(.46, .39, .42), H + v(.46, .5, .44), .0076, 5200, paint, relief, bones=bones, density=1.25)


def face():
    """Yeux, truffe et langue."""
    eye = EYE
    turn = rot(y=-13)
    eyes = mirror(ellipsoid(eye, (.054, .056, .05), turn))
    nose = union(ellipsoid(H + v(0, -.055, -.34), (.035, .024, .026)), ellipsoid(H + v(0, -.07, -.336), (.018, .018, .02)), k=.01)
    tongue = union(mirror(ellipsoid(H + v(.016, -.156, -.232), (.028, .016, .055))), ellipsoid(H + v(0, -.16, -.22), (.036, .015, .055)), k=.012)
    parts = [eyes, nose, tongue]

    def paint(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1) - eye
        q = q @ turn
        x, y = q[:, 0] + .006, q[:, 1]
        r = np.hypot(x / .9, y)
        front = q[:, 2] < 0
        c = np.tile(v(.98, .97, .94), (len(p), 1))
        c = mix(c, np.tile(v(.24, .1, .04), (len(p), 1)), smoothstep(.0405, .038, r) * front)
        amber = mix(np.tile(v(.42, .17, .05), (len(p), 1)), np.tile(v(.8, .42, .12), (len(p), 1)), smoothstep(.015, -.03, y))
        c = mix(c, amber, smoothstep(.0365, .034, r) * front)
        c = mix(c, np.tile(v(.03, .02, .02), (len(p), 1)), smoothstep(.025, .023, r) * front)
        spark = np.maximum(smoothstep(.0105, .0085, np.hypot(p[:, 0] - np.sign(p[:, 0]) * eye[0] + .014, p[:, 1] - eye[1] - .02)),
                           .7 * smoothstep(.006, .0045, np.hypot(p[:, 0] - np.sign(p[:, 0]) * eye[0] - .012, p[:, 1] - eye[1] + .018))) * front
        c = mix(c, np.tile(v(1, 1, 1), (len(p), 1)), spark)
        lid = smoothstep(.045, .051, q[:, 1] - .05 * x)  # Fin trait de cils.
        c = mix(c, np.tile(MASK * .45, (len(p), 1)), lid)
        c[which == 1] = v(.07, .06, .065)
        c[which == 2] = v(.86, .36, .37)
        return c, np.where(which == 2, .5, .12).astype(F), 0.0, spark * .5
    def bones(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        return {"EYE_LEFT": ((which == 0) & (p[:, 0] < 0)).astype(F), "EYE_RIGHT": ((which == 0) & (p[:, 0] > 0)).astype(F),
                "HEAD": (which == 1).astype(F), "JAW": (which == 2).astype(F)}
    return Part("visage", union(*parts), H + v(-.17, -.2, -.38), H + v(.17, .11, -.12), .0062, 1000, paint, bones=bones, density=1.7, tucked=True)


def lids():
    """Paupières fermées ; KartDriver les fait tourner autour des yeux pour les rentrer sous l'arcade."""
    ball = ellipsoid(EYE, (.0585, .0585, .0585))
    low, high = v(0, np.sin(np.radians(40)), -np.cos(np.radians(40))), v(0, np.sin(np.radians(-20)), -np.cos(np.radians(-20)))
    shape = mirror(clip(ball, lambda p: -((p - EYE) @ low), lambda p: -((p - EYE) @ high), lambda p: np.abs(p[:, 0] - EYE[0]) - .05, k=.002))

    def paint(p):
        q = p - EYE
        lash = smoothstep(.2, .1, np.arctan2(q[:, 1], -q[:, 2]) + np.radians(50))
        return mix(np.tile(MASK * .95, (len(p), 1)), np.tile(MASK * .3, (len(p), 1)), lash) * (.94 + .12 * noise(p * 90))[:, None], .75, 0.0, 0.0
    return Part("paupieres", shape, H + v(-.15, -.09, -.28), H + v(.15, .06, -.12), .005, 420, paint, bones=rigid("LIDS"), density=1.2, tucked=True)


# --- Lunettes : dessinées à plat puis enroulées autour du front.
GY, GR = .142, .226


def unrolled(p):
    """Largeur, hauteur et profondeur le long du bandeau, qui descend vers la nuque."""
    q = p - H
    u = np.arctan2(q[:, 0], -q[:, 2]) * GR
    w = q[:, 1] - GY + .075 * smoothstep(.12, .62, np.abs(u))
    # Le masque se couche sur le front ; le bandeau suit le tour de tête, plus large.
    return u, w, np.hypot(q[:, 0], q[:, 2]) - GR - .042 * smoothstep(.14, .3, np.abs(u)) + .4 * w * smoothstep(.24, .16, np.abs(u))


def outline(u, w):
    """Masque de ski : rectangle arrondi, échancré au-dessus du nez."""
    d = np.stack([np.abs(u) - .162, np.abs(w) - .068 - .008 * np.cos(u * 9)], -1) + .055
    plate = length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - .055
    notch = np.hypot(u, w + .112) - .066
    h = np.clip(.5 - .5 * (-notch - plate) / .03, 0, 1)
    return -notch + (plate + notch) * h + .03 * h * (1 - h)


def slab(edge, middle, thick, radius=.007):
    d = np.stack([edge, np.abs(middle) - thick], -1) + radius
    return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - radius


def goggles():
    def frame(p):
        u, w, r = unrolled(p)
        o = outline(u, w)
        return slab(np.abs(o + .009) - .0125, r - .014, .024)

    def lens(p):
        u, w, r = unrolled(p)
        return slab(outline(u, w) + .012, r - .014, .012)

    def paint(p):
        u, w, r = unrolled(p)
        o = outline(u, w)
        glass = smoothstep(-.021, -.024, o)
        shine = smoothstep(.012, .0, np.abs((u * .8 + w * .6 + .05) - .0)) + .6 * smoothstep(.006, .0, np.abs(u * .8 + w * .6 + .022))
        teal = mix(np.tile(v(.03, .36, .38), (len(p), 1)), np.tile(v(.18, .7, .68), (len(p), 1)), smoothstep(-.05, .06, w))
        teal = mix(teal, np.tile(v(.7, .95, .92), (len(p), 1)), np.clip(shine, 0, 1) * .55)
        rim = np.tile(v(.74, .73, .72), (len(p), 1))
        rim[r < .004] = v(.24, .21, .2)
        rim = mix(rim, np.tile(v(.22, .2, .2), (len(p), 1)), smoothstep(-.0165, -.0195, o))
        return mix(rim, teal, glass), mix(.35, .08, glass).astype(F), (.25 * (1 - glass)).astype(F), 0.0
    return Part("lunettes", union(frame, lens), H + v(-.23, .03, -.34), H + v(.23, .24, -.05), .006, 1500, paint, bones=rigid("GOGGLES"), density=1.2)


def strap():
    def band(p):
        u, w, r = unrolled(p)
        return np.maximum(slab(np.abs(w) - .026, r - .012, .008, .004), .15 - np.abs(u))

    low = H + v(0, GY - .075, 0)
    buckle = cut(box(low + v(0, 0, .286), (.04, .037, .016), .01), box(low + v(0, 0, .3), (.02, .018, .03), .004))
    # Passants sombres : deux de chaque côté, comme sur la planche.
    def clips(p):
        u, w, r = unrolled(p)
        a = np.minimum(np.abs(np.abs(u) - .2) - .028, np.abs(np.abs(u) - .335) - .024)
        return np.maximum(slab(np.abs(w) - .031, r - .012, .013, .005), a)
    parts = [band, buckle, clips]

    def paint(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        u, w, r = unrolled(p)
        c = np.tile(YELLOW, (len(p), 1))
        stitch = smoothstep(.0022, .0008, np.abs(np.abs(w) - .019)) * (np.modf(np.abs(u) / .014)[0] < .6)
        c = mix(c, np.tile(v(.6, .38, .04), (len(p), 1)), stitch)
        c[which == 1] = STEEL
        c[which == 2] = LEATHER
        return c, np.choose(which, [.6, .3, .6]).astype(F), np.choose(which, [0, .8, 0]).astype(F), 0.0
    return Part("sangle", union(*parts), H + v(-.34, .0, -.27), H + v(.34, .2, .34), .0062, 1200, paint, bones=rigid("GOGGLES"))


# --- Corps
def torso_core():
    return union(ellipsoid(D + v(0, .5, .16), (.2, .13, .165)), ellipsoid(D + v(0, .68, .155), (.185, .2, .15)),
                 ellipsoid(D + v(0, .84, .16), (.2, .12, .14)), cone(D + v(0, .86, .16), D + v(0, 1.02, .15), .13, .1), k=.06)


def torso_bones(p):
    t = smoothstep(.42, .56, p[:, 1])
    return {"TORSO": t, "ROOT": 1 - t}


def jumper():
    core = torso_core()
    hood = union(tube([D + v(0, .99, .035), D + v(.13, 1.0, .1), D + v(.14, .99, .2), D + v(0, .97, .31), D + v(-.14, .99, .2), D + v(-.13, 1.0, .1)], .046, closed=True),
                 ellipsoid(D + v(0, .93, .29), (.15, .085, .07)), k=.05)
    def opening(p):
        q = p - D
        return np.maximum((np.abs(q[:, 0]) - .75 * (q[:, 1] - .885)) * .8, q[:, 2] - .12)
    shape = union(core, cut(hood, opening, k=.012), k=.012)

    def paint(p):
        c, r, m, g = plain(CREAM, .88, wear=.03)(p)
        seam = smoothstep(.004, .001, np.abs(p[:, 0])) * (p[:, 2] < .1) * (p[:, 1] > D[1] + .8)
        c = mix(c, np.tile(v(.55, .5, .42), (len(p), 1)), seam)
        return mix(c, np.tile(FUR * .8, (len(p), 1)), smoothstep(.004, -.006, opening(p))), r, m, g

    def relief(p):
        fold = noise(np.stack([p[:, 0] * 14, p[:, 1] * 34, p[:, 2] * 14], -1))
        return .006 * (fold - .5) + .0012 * noise(p * 260)
    return Part("pull", shape, D + v(-.27, .33, -.05), D + v(.27, 1.09, .42), .0095, 1100, paint, relief, bones=torso_bones)


def gear(x, y, r):
    a = np.arctan2(y, x)
    d = np.hypot(x, y)
    teeth = r * (.78 + .22 * smoothstep(-.25, .25, np.cos(a * 8)))
    return smoothstep(.002, -.002, d - teeth) * smoothstep(-.002, .002, d - r * .38)


def overalls():
    core = grow(torso_core(), .014)

    def region(p):
        q = p - D
        waist = q[:, 1] - .665                        # Partout sous la taille…
        bib = np.maximum(np.abs(q[:, 0]) - (.13 - .12 * (q[:, 1] - .66)), q[:, 1] - .83)  # … et bavette devant, dossier derrière.
        h = np.clip(.5 + .5 * (bib - waist) / .05, 0, 1)
        return bib + (waist - bib) * h - .05 * h * (1 - h)
    straps = mirror(tube([D + v(.095, .8, .02), D + v(.115, .9, .025), D + v(.125, .985, .1), D + v(.12, .985, .2), D + v(.09, .88, .31), D + v(.05, .76, .315)], .021, 6))
    legs = mirror(union(tube([D + v(.09, .49, .12), D + v(.15, .56, -.1), D + v(.17, .57, -.24)], [.115, .105, .09]),
                        tube([D + v(.17, .57, -.24), D + v(.165, .45, -.36), D + v(.16, .38, -.42)], [.092, .085, .07]), k=.03))
    shape = union(clip(core, region, k=.008), straps, legs, k=.012)

    def paint(p):
        q = p - D
        c, r, m, g = plain(RED * .94, .78, wear=.08)(p)
        stitch = smoothstep(.003, .001, np.abs(region(p) + .014)) * (np.modf(np.abs(q[:, 1] * 70 + q[:, 0] * 70))[0] < .55) * (q[:, 1] > .5)
        c = mix(c, np.tile(v(1, .8, .62), (len(p), 1)), stitch * .8)
        return c, r, m, g

    def relief(p):
        return .007 * (noise(np.stack([p[:, 0] * 16, p[:, 1] * 30, p[:, 2] * 16], -1)) - .5) - .0015 * smoothstep(.004, 0, np.abs(region(p) + .02))
    return Part("salopette", shape, D + v(-.33, .28, -.52), D + v(.33, 1.05, .43), .0095, 1900, paint, relief, team=True, bones=lambda p: _leg_bones(p))


def _leg_bones(p):
    t = smoothstep(.42, .56, p[:, 1]) * smoothstep(-.12, .02, p[:, 2])
    return {"TORSO": t, "ROOT": 1 - t}


def trims():
    """Ceinture, boucles, écusson, genouillères et chaussures."""
    core = torso_core()
    belt = clip(shell(grow(core, .02), .01), lambda p: np.abs(p[:, 1] - D[1] - .585) - .026, k=.006)
    buckle = cut(box(D + v(0, .585, -.012), (.05, .036, .016), .01), box(D + v(0, .585, -.03), (.028, .017, .02), .004))
    pouch = union(box(D + v(.215, .55, .1), (.026, .05, .045), .014), box(D + v(.22, .582, .1), (.028, .016, .05), .01), k=.008)
    clips = mirror(union(box(D + v(.1, .83, -.002), (.032, .026, .012), .007), box(D + v(.112, .885, .0), (.026, .012, .012), .005)))
    pad = box(D + v(.18, .64, -.335), (.068, .066, .12), .03, rot(x=-48))
    knees = mirror(clip(shell(ellipsoid(D + v(.17, .57, -.25), (.104, .104, .104)), .009), pad, k=.01))
    boots = mirror(union(ellipsoid(D + v(.16, .345, -.53), (.075, .06, .125)), cone(D + v(.16, .4, -.43), D + v(.16, .35, -.46), .078, .075), k=.04))
    soles = mirror(clip(grow(ellipsoid(D + v(.16, .345, -.52), (.078, .062, .135)), .006), half(1, D[1] + .325), k=.006))
    # Pantalon : panneau à damier sur l'extérieur des cuisses.
    thigh = tube([D + v(.09, .49, .12), D + v(.15, .56, -.1), D + v(.17, .57, -.24)], [.117, .107, .092])
    checks = mirror(clip(grow(thigh, .007), lambda p: .205 - p[:, 0], lambda p: np.abs(p[:, 2] + .09) - .125, k=.004))
    bands = mirror(ring(D + v(.163, .41, -.40), v(0, -.75, -.62), .073, .017))
    clasps = mirror(clip(shell(grow(boots, .008), .007), lambda p: np.abs(p[:, 2] + .545 - .3 * (p[:, 1] - D[1] - .36)) - .021, half(1, -(D[1] + .335), -1), k=.006))
    wrench = union(box(D + v(.222, .65, .1), (.009, .055, .012), .006), cut(ellipsoid(D + v(.222, .715, .1), (.012, .03, .03)), box(D + v(.222, .738, .1), (.03, .022, .011), .004)), k=.008)
    badge = clip(shell(grow(core, .017), .004), lambda p: np.maximum(np.abs(p[:, 0]) - .062, np.abs(p[:, 1] - D[1] - .745) - .05), half(2, .1), k=.004)
    parts = [belt, buckle, pouch, clips, knees, boots, soles, badge, checks, bands, clasps, wrench]
    colours = [LEATHER, YELLOW * v(.95, .9, .9), LEATHER * 1.2, YELLOW, CREAM, v(.72, .17, .14), v(.2, .18, .18), v(.74, .15, .12), v(.74, .15, .12), LEATHER, YELLOW, STEEL * 1.1]

    def paint(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        c = np.array(colours, F)[which] * (.92 + .16 * noise(p * 60))[:, None]
        q = p - D
        wheel = gear(q[:, 0], q[:, 1] - .745, .043) * (which == 7) * (q[:, 2] < .1)
        c = mix(c, np.tile(CREAM, (len(p), 1)), wheel)
        toe = smoothstep(-.55, -.58, q[:, 2]) * (which == 5)
        c = mix(c, np.tile(CREAM, (len(p), 1)), toe)
        tiles = np.mod(np.floor(q[:, 1] / .034 + .3) + np.floor(q[:, 2] / .034), 2) * (which == 8)
        c = mix(c, np.tile(CREAM, (len(p), 1)), tiles)
        around = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)
        stitch = smoothstep(.003, .0012, np.abs(pad(around) + .013)) * (noise(p * 150) > .42) * (which == 4)
        c = mix(c, np.tile(v(.6, .5, .4), (len(p), 1)), stitch)
        patch = smoothstep(.034, .031, np.abs(around[:, 0] - .163)) * (q[:, 2] < -.42) * (which == 9)
        c = mix(c, np.tile(CREAM, (len(p), 1)), patch)
        metal = np.isin(which, [1, 3, 11])
        return c, np.where(metal, .32, .7).astype(F), np.where(metal, .55, 0).astype(F), 0.0

    def bones(p):
        t = (p[:, 2] > -.1) * smoothstep(.42, .56, p[:, 1])
        return {"TORSO": t, "ROOT": 1 - t}
    return Part("garnitures", union(*parts), D + v(-.29, .25, -.7), D + v(.29, .94, .4), .0075, 2600, paint, bones=bones)


# --- Bras : manche retroussée, avant-bras et gant aux doigts refermés sur la jante.
def arm(side):
    s = v(side, 1, 1)
    grip = WHEEL + v(side * .155, 0, 0)
    sleeve = union(tube([(D + v(.165, .885, .155)), (D + v(.25, .855, .12)), (D + v(.315, .8, .07))], [.085, .083, .08]),
                   ring(D + v(.322, .793, .058), v(.5, -.45, -.6), .056, .03), k=.02)
    fore = tube([D + v(.325, .79, .055), D + v(.318, .772, -.03), D + v(.262, .785, -.13)], [.052, .05, .042])
    out = v(1, 0, 0)

    def rim(angle, r, rise):
        a = np.radians(angle)
        return WHEEL + v(.155, 0, 0) + out * r * np.cos(a) + COLUMN * r * np.sin(a) + RISE * rise
    cuff = union(cone(D + v(.29, .78, -.085), D + v(.245, .79, -.15), .058, .05), ring(D + v(.294, .779, -.078), v(.045, -.01, .065), .05, .013), k=.01)
    palm = ellipsoid(rim(40, .062, .0), (.036, .06, .05), rot(x=25))
    fingers = [tube([rim(55, .06, w * 1.0), rim(0, .055, w), rim(-60, .052, w), rim(-125, .05, w), rim(-175, .046, w)], [.02, .0205, .02, .019, .016], 4)
               for w in (-.054, -.018, .018, .054)]
    thumb = tube([rim(60, .07, .02), rim(95, .055, .055), rim(140, .05, .07)], [.022, .021, .018], 4)
    glove = union(union(cuff, palm, k=.03), *fingers, thumb, k=.007)
    plate = box(D + v(.285, .833, -.115), (.03, .012, .03), .008, rot(z=-22, y=35))
    parts = [sleeve, fore, glove, plate]
    flip = lambda f: lambda p: f(p * s)

    def paint(p):
        q = p * s
        which = np.argmin(np.stack([f(q) for f in parts], -1), -1)
        n = noise(p * 55)
        c = np.array([CREAM, v(.76, .49, .28), LEATHER * 1.05, v(.5, .49, .5)], F)[which] * (.96 + .08 * n)[:, None]
        # Écusson rouge à roue dentée sur l'épaule.
        e = q - (D + v(.262, .85, .105))
        ahead = v(.165, -.105, -.105) / np.linalg.norm([.165, .105, .105])
        face = v(.72, .6, .35); face = face - ahead * (face @ ahead); face /= np.linalg.norm(face)
        a, b = e @ ahead, e @ np.cross(ahead, face)
        patch = smoothstep(.043, .041, np.maximum(np.abs(a), np.abs(b))) * (which == 0) * (e @ face > .02)
        c = mix(c, np.tile(v(.74, .17, .14), (len(p), 1)), patch)
        c = mix(c, np.tile(CREAM, (len(p), 1)), gear(a, b, .031) * patch)
        return c, np.choose(which, [.88, .85, .62, .4]).astype(F), np.choose(which, [0, 0, 0, .5]).astype(F), 0.0

    def relief(p):
        q = p * s
        cloth = sleeve(q) < np.minimum(fore(q), glove(q))
        return np.where(cloth, .006 * (noise(p * v(26, 26, 26)) - .5), .0012 * (noise(p * 170) - .5))

    bone, joint = ("LEFT", JOINTS["LEFT"]) if side < 0 else ("RIGHT", JOINTS["RIGHT"])

    def bones(p):
        t = smoothstep(-.06, .05, (p[:, 0] - joint[0]) * side - (p[:, 1] - joint[1]) * .3)
        return {bone: t, "TORSO": 1 - t}
    low, high = D + v(.07, .6, -.36), D + v(.45, 1.0, .26)
    if side < 0:
        low, high = low * v(1, 1, 1), high.copy()
        low[0], high[0] = -(D + v(.45, 0, 0))[0], -(D + v(.07, 0, 0))[0]
    return Part("bras_" + bone, flip(union(union(sleeve, fore, k=.006), union(glove, plate))), low, high, .0068, 1700, paint, relief, bones=bones)


# --- Queue touffue, plus large au milieu, en neuf bandes.
def tail():
    path = curve(TAIL, 10)
    radii = np.array([.085, .135, .165, .178, .18, .17, .145, .07], F)
    shape = tube(TAIL, radii, 10)

    def coords(p):
        d, t = along(path, p)
        k = np.minimum((t * (len(path) - 1)).astype(int), len(path) - 2)
        ahead = path[k + 1] - path[k]
        ahead /= length(ahead)[:, None]
        side = np.cross(ahead, v(.3, .1, 1)); side /= length(side)[:, None]
        q = p - path[k]
        return t, np.arctan2((q * np.cross(ahead, side)).sum(-1), (q * side).sum(-1))

    def strands(p):
        t, a = coords(p)
        ringed = np.stack([np.cos(a) * 9, np.sin(a) * 9, t * 26], -1)
        return t, noise(ringed), noise(ringed * v(2.6, 2.6, 2.2) + 7)

    def paint(p):
        t, big, small = strands(p)
        band = np.sin((t * 8.0 + (big - .5) * .3) * np.pi)
        c = mix(np.tile(v(.27, .18, .15), (len(p), 1)), np.tile(v(.88, .69, .46), (len(p), 1)), smoothstep(-.12, .12, -band))
        return shaded(c, .84 + .2 * small + .12 * big), .85, 0.0, 0.0

    def relief(p):
        t, big, small = strands(p)
        return .009 * (big - .5) + .006 * (small - .5)

    names = ["TAIL", "TAIL_MIDDLE", "TAIL_TIP"]

    def bones(p):
        _, t = along(path, p)
        k = np.clip(t * 3.0, 0, 2)
        return {name: np.clip(1 - np.abs(k - i), 0, 1) for i, name in enumerate(names)}
    low, high = path.min(0) - .2, path.max(0) + .2
    return Part("queue", shape, low, high, .0095, 1800, paint, relief, bones=bones, density=.9)


# --- Volant
def steering():
    hoop = ring(WHEEL, COLUMN, .155, .024)
    hub = cylinder(WHEEL - COLUMN * .03, WHEEL + COLUMN * .012, .042, .01)
    spokes = [cone(WHEEL + v(-.14, 0, 0), WHEEL + v(.14, 0, 0), .014, .014), cone(WHEEL, WHEEL - RISE * .14, .014, .014)]
    parts = [hoop, union(hub, *spokes, k=.012)]

    def paint(p):
        which = np.argmin(np.stack([f(p) for f in parts], -1), -1)
        return np.array([LEATHER * .7, STEEL], F)[which], np.array([.65, .3], F)[which], np.array([0, .85], F)[which], 0.0

    def relief(p):
        q = p - WHEEL
        return .0014 * smoothstep(.3, .0, np.abs(np.modf(np.arctan2(q @ RISE, q[:, 0]) * 7 + 40)[0] - .5)) * (parts[0](p) < .002)
    return Part("volant", union(*parts), WHEEL - .21, WHEEL + .21, .0065, 1100, paint, relief, bones=rigid("WHEEL"), density=.8)


def build():
    makers = [head, face, lids, goggles, strap, jumper, overalls, trims, lambda: arm(-1), lambda: arm(1), tail, steering]
    return studio.build("niko", makers, 1024, JOINTS, PARENTS)


if __name__ == "__main__":
    studio.run(build())
