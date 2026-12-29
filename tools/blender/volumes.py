"""Volumes implicites : chaque forme est une fonction points (N,3) -> distance signée (N), négative à l'intérieur.
Les fusions douces donnent des surfaces continues, impossibles avec des primitives posées côte à côte."""
import numpy as np

F = np.float32


def v(*a):
    return np.array(a, F)


def length(p):
    return np.sqrt((p * p).sum(-1))


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * (t[..., None] if np.ndim(a) and np.ndim(t) else t)


# --- Formes
def ellipsoid(c, r, turn=None):
    c, r = v(*c), v(*r)

    def f(p):
        q = p - c
        if turn is not None:
            q = q @ turn
        k0 = length(q / r)
        k1 = length(q / (r * r))
        return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
    return f


def box(c, half, radius=0.01, turn=None):
    c, half = v(*c), v(*half)

    def f(p):
        q = p - c
        if turn is not None:
            q = q @ turn
        d = np.abs(q) - half + radius
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - radius
    return f


def cone(a, b, ra, rb):
    """Capsule de rayon variable."""
    a, b = v(*a), v(*b)
    ab = b - a
    d = float(ab @ ab)

    def f(p):
        t = np.clip(((p - a) @ ab) / d, 0, 1)
        return length(p - a - t[:, None] * ab) - (ra + (rb - ra) * t)
    return f


def cylinder(a, b, r, radius=0.006):
    a, b = v(*a), v(*b)
    axis = (b - a) / np.linalg.norm(b - a)
    h = np.linalg.norm(b - a) / 2
    c = (a + b) / 2

    def f(p):
        q = p - c
        y = q @ axis
        x = length(q - y[:, None] * axis)
        d = np.stack([x - r, np.abs(y) - h], -1) + radius
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - radius
    return f


def ring(c, axis, big, small):
    c, axis = v(*c), v(*axis) / np.linalg.norm(axis)

    def f(p):
        q = p - c
        y = q @ axis
        x = length(q - y[:, None] * axis)
        return np.hypot(x - big, y) - small
    return f


def curve(points, steps=6):
    """Courbe de Catmull-Rom échantillonnée."""
    pts = [v(*p) for p in points]
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return np.array(out, F)


def along(path, p):
    """Distance à une ligne brisée et abscisse de 0 à 1."""
    best = np.full(len(p), 1e9, F)
    at = np.zeros(len(p), F)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    total = seg.sum()
    start = 0.0
    for i in range(len(path) - 1):
        ab = path[i + 1] - path[i]
        t = np.clip(((p - path[i]) @ ab) / max(float(ab @ ab), 1e-12), 0, 1)
        d = length(p - path[i] - t[:, None] * ab)
        closer = d < best
        best[closer] = d[closer]
        at[closer] = (start + t[closer] * seg[i]) / total
        start += seg[i]
    return best, at


def tube(points, radius, steps=6, closed=False):
    """`radius` : nombre, ou liste de rayons répartis le long de la courbe."""
    path = curve(list(points) + ([points[0]] if closed else []), steps)
    radii = np.atleast_1d(np.array(radius, F))
    middle, reach = (path.min(0) + path.max(0)) / 2, (path.max(0) - path.min(0)) / 2 + radii.max()

    def f(p):
        # Loin de la courbe, la distance à sa boîte suffit : dix fois plus rapide.
        out = length(np.maximum(np.abs(p - middle) - reach, 0)) + 0.03
        near = out < 0.07
        d, t = along(path, p[near])
        out[near] = d - np.interp(t, np.linspace(0, 1, len(radii)), radii).astype(F)
        return out
    return f


def lock(root, tip, width, bend=(0, 0, 0), flat=1.0):
    """Mèche de poils : large à la base, courbée, effilée."""
    root, tip = v(*root), v(*tip)
    middle = (root + tip) / 2 + v(*bend)
    return tube([root, middle, tip], [width * 0.8, width, width * 0.62, 0.004], 4)


def loft(sections, square=3.0):
    """Coque le long de Z : [z, y, demi-largeur, demi-hauteur], section superelliptique."""
    s = np.array(sections, F)

    def f(p):
        z = np.clip(p[:, 2], s[0, 0], s[-1, 0])
        # Interpolation d'Hermite monotone, pour une ligne tendue.
        i = np.clip(np.searchsorted(s[:, 0], z) - 1, 0, len(s) - 2)
        t = (z - s[i, 0]) / (s[i + 1, 0] - s[i, 0])
        slope = np.gradient(s[:, 1:], s[:, 0], axis=0)
        h = (s[i + 1, 0] - s[i, 0])[:, None]
        t = t[:, None]
        q = (2 * t ** 3 - 3 * t ** 2 + 1) * s[i, 1:] + (t ** 3 - 2 * t ** 2 + t) * h * slope[i] + (-2 * t ** 3 + 3 * t ** 2) * s[i + 1, 1:] + (t ** 3 - t ** 2) * h * slope[i + 1]
        x, y = np.abs(p[:, 0]) / q[:, 1], np.abs(p[:, 1] - q[:, 0]) / q[:, 2]
        side = ((x ** square + y ** square) ** (1 / square) - 1) * np.minimum(q[:, 1], q[:, 2])
        end = np.abs(p[:, 2] - (s[0, 0] + s[-1, 0]) / 2) - (s[-1, 0] - s[0, 0]) / 2
        r = 0.03
        d = np.stack([side, end], -1) + r
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - r
    return f


# --- Combinaisons
def union(*fs, k=0.0):
    def f(p):
        near = nearby(fs, p) if k == 0 else fs
        out = near[0](p)
        for g in near[1:]:
            b = g(p)
            if k <= 0:
                out = np.minimum(out, b)
            else:
                h = np.clip(0.5 + 0.5 * (b - out) / k, 0, 1)
                out = b + (out - b) * h - k * h * (1 - h)
        return out
    return f


def cut(f, *gs, k=0.0):
    def h(p):
        out = f(p)
        for g in gs:
            b = -g(p)
            if k <= 0:
                out = np.maximum(out, b)
            else:
                m = np.clip(0.5 - 0.5 * (b - out) / k, 0, 1)
                out = b + (out - b) * m + k * m * (1 - m)
        return out
    return h


def clip(f, *gs, k=0.0):
    return cut(f, *[lambda p, g=g: -g(p) for g in gs], k=k)


def grow(f, r):
    return lambda p: f(p) - r


def shell(f, t):
    return lambda p: np.abs(f(p)) - t


def half(axis, at, sign=1):
    """Demi-espace : intérieur du côté `sign` * coordonnée < at."""
    return lambda p: sign * p[:, axis] - at


def mirror(f):
    """Copie symétrique : la forme est décrite du côté x > 0."""
    return lambda p: f(np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1))


def rot(x=0, y=0, z=0):
    """Rotation à appliquer aux formes (degrés) ; `q @ turn` ramène un point dans leur repère."""
    x, y, z = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return (ry @ rx @ rz).astype(F)


# --- Bruit
def noise(p):
    base = np.floor(p)
    f = (p - base).astype(F)
    i = base.astype(np.int64)
    u = f * f * (3 - 2 * f)
    w = 1 - u
    n = i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 2147483647
    out = np.zeros(len(p), F)
    for dx in (0, 1):
        for dy in (0, 1):
            side = (u if dx else w)[:, 0] * (u if dy else w)[:, 1]
            for dz in (0, 1):
                m = n + (dx * 374761393 + dy * 668265263 + dz * 2147483647)
                m ^= m >> 13
                m *= 1274126177
                m &= 0xffffffff
                m ^= m >> 16
                m &= 0xffff
                out += m.astype(F) * side * (u if dz else w)[:, 2]
    return out / F(65535)


def gradient(f, p, e=0.002):
    g = np.zeros_like(p)
    for a in range(3):
        d = np.zeros(3, F)
        d[a] = e
        g[:, a] = f(p + d) - f(p - d)
    return g / np.maximum(length(g), 1e-9)[:, None]


def nearby(fs, p, slack=1.5):
    """Formes qui peuvent être la plus proche d'au moins un point de `p` : une distance ne varie pas plus vite que le déplacement.
    Utile parce que l'atelier peint par petits paquets de points voisins."""
    if len(fs) < 5 or len(p) < 64:
        return fs
    low, high = p.min(0), p.max(0)
    middle, reach = ((low + high) / 2)[None].astype(F), float(length((high - low)[None])[0]) / 2
    far = np.array([float(f(middle)[0]) for f in fs])
    return [f for f, d in zip(fs, far) if d <= far.min() + 2 * reach * slack]


# --- Extraction (surface nets)
def extract(f, low, high, cell):
    low, high = np.array(low, F), np.array(high, F)
    n = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[a] + np.arange(n[a]) * cell for a in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3).astype(F)
    values = np.concatenate([f(grid[i:i + 200000]) for i in range(0, len(grid), 200000)]).reshape(n)
    inside = values < 0
    grown_low, grown_high = low.copy(), high.copy()
    for a in range(3):  # Boîte trop juste : on l'agrandit du côté touché.
        side = np.moveaxis(inside, a, 0)
        grown_low[a] -= 6 * cell * side[0].any()
        grown_high[a] += 6 * cell * side[-1].any()
    if (grown_low != low).any() or (grown_high != high).any():
        return extract(f, grown_low, grown_high, cell)
    corners = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    cell_shape = tuple(n - 1)
    count = np.zeros(cell_shape, np.int8)
    take = lambda arr, o: arr[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]
    for o in corners:
        count += take(inside, o)
    active = (count > 0) & (count < 8)
    where = np.argwhere(active)
    index = np.full(cell_shape, -1, np.int64)
    index[active] = np.arange(len(where))
    total = np.zeros((len(where), 3), F)
    hits = np.zeros(len(where), F)
    for a in corners:
        for axis in range(3):
            if a[axis]:
                continue
            b = list(a)
            b[axis] = 1
            va = values[where[:, 0] + a[0], where[:, 1] + a[1], where[:, 2] + a[2]]
            vb = values[where[:, 0] + b[0], where[:, 1] + b[1], where[:, 2] + b[2]]
            cross = (va < 0) != (vb < 0)
            t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            point = np.tile(np.array(a, F), (len(where), 1))
            point[:, axis] = t
            total += point * cross[:, None]
            hits += cross
    points = low + (where + total / hits[:, None]) * cell
    points = points.astype(F)
    start = points.copy()
    for _ in range(4):  # Rapproche chaque sommet de la vraie surface sans quitter sa maille.
        g = gradient(f, points, cell * 0.25)
        points = points - np.clip(f(points), -cell * 0.4, cell * 0.4)[:, None] * g
        points = start + np.clip(points - start, -cell * 0.7, cell * 0.7)
    faces = []
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        lo, hi = [slice(None)] * 3, [slice(None)] * 3
        lo[axis], hi[axis] = slice(0, -1), slice(1, None)
        change = inside[tuple(lo)] != inside[tuple(hi)]
        e = np.argwhere(change)
        e = e[(e[:, u] > 0) & (e[:, w] > 0) & (e[:, u] < n[u] - 1) & (e[:, w] < n[w] - 1)]
        out = inside[tuple(e.T)]
        quad = []
        for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            q = e.copy()
            q[:, u] += du
            q[:, w] += dw
            quad.append(index[tuple(q.T)])
        quad = np.stack(quad, -1)
        quad[~out] = quad[~out][:, ::-1]
        faces += [quad[:, [0, 1, 2]], quad[:, [0, 2, 3]]]
    return points, np.concatenate(faces)

