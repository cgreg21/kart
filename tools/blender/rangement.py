"""Range les morceaux dépliés dans la texture. Ceux de Blender sont lents (20 à 50 s pour cent morceaux) ou gaspillent la place ;
ici, les grands morceaux s'emboîtent selon leur vraie forme sur une grille, les petits comme des rectangles : une à deux secondes."""
import numpy as np
from bpy_extras.mesh_utils import mesh_linked_uv_islands

GRID = 512


def _upright(q):
    """Tourne un morceau pour que son rectangle soit le plus petit possible, grand côté couché."""
    a = np.radians(np.arange(0, 90, 2.5))
    x = q[:, :1] * np.cos(a) - q[:, 1:] * np.sin(a)
    y = q[:, :1] * np.sin(a) + q[:, 1:] * np.cos(a)
    best = ((x.max(0) - x.min(0)) * (y.max(0) - y.min(0))).argmin()
    q = np.stack([x[:, best], y[:, best]], -1)
    q -= q.min(0)
    wide, high = q.max(0)
    return np.stack([high - q[:, 1], q[:, 0]], -1) if high > wide else q


def _quarter(q, times):
    for _ in range(times):
        q = np.stack([q[:, 1].max() - q[:, 1], q[:, 0]], -1)
    return q


def _mask(q, triangles, pad):
    """Cases touchées par un morceau, plus une marge de `pad` cases."""
    wide, high = np.ceil(q.max(0)).astype(int) + 1 + 2 * pad
    out = np.zeros((high + 2, wide + 2), bool)
    for t in triangles:
        a, b, c = q[t] + pad + 1
        low, top = np.floor(np.minimum(np.minimum(a, b), c)).astype(int), np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x, y = np.meshgrid(np.arange(low[0], top[0]) + .5, np.arange(low[1], top[1]) + .5)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        inside = np.ones(x.shape, bool)
        for u, w in ((a, b), (b, c), (c, a)):  # Une demi-diagonale de tolérance : toute case effleurée compte.
            e = (w - u) * np.sign(area)
            inside &= e[0] * (y - u[1]) - e[1] * (x - u[0]) > -.75 * np.hypot(*e)
        out[low[1]:top[1], low[0]:top[0]] |= inside[:out.shape[0] - low[1], :out.shape[1] - low[0]]
    for _ in range(pad):
        grown = out.copy()
        grown[1:] |= out[:-1]; grown[:-1] |= out[1:]; grown[:, 1:] |= out[:, :-1]; grown[:, :-1] |= out[:, 1:]
        out = grown
    return out[1:-1, 1:-1]


def _first(free):
    """Première place libre, de bas en haut."""
    rows = free.any(1)
    if not rows.any():
        return None
    row = int(rows.argmax())
    return row, int(free[row].argmax())


def _place(islands, scale, pad):
    taken = np.zeros((GRID, GRID), bool)
    seats = []
    for q, triangles, big in islands:
        q, best = q * scale, None
        if big:
            field = np.fft.rfft2(taken.astype(np.float32))
        else:
            table = np.zeros((GRID + 1, GRID + 1), np.int32)
            table[1:, 1:] = taken.cumsum(0, dtype=np.int32).cumsum(1)
        for turn in range(4 if big else 2):
            r = _quarter(q, turn)
            if big:
                mask = _mask(r, triangles, pad)
                h, w = mask.shape
                if h > GRID or w > GRID:
                    continue
                hits = np.fft.irfft2(field * np.conj(np.fft.rfft2(mask.astype(np.float32), (GRID, GRID))), (GRID, GRID))[:GRID - h + 1, :GRID - w + 1]
                seat = _first(hits < .5)
            else:
                w, h = np.ceil(r.max(0)).astype(int) + 2 * pad
                if h > GRID or w > GRID:
                    continue
                mask = np.ones((h, w), bool)
                seat = _first(table[h:, w:] - table[:-h, w:] - table[h:, :-w] + table[:-h, :-w] == 0)
            if seat and (best is None or seat[0] + h < best[0]):
                best = (seat[0] + h, seat, r, mask)
        if best is None:
            return None
        (row, col), r, mask = best[1:]
        taken[row:row + mask.shape[0], col:col + mask.shape[1]] |= mask
        seats.append((r + (col + pad, row + pad)) / GRID)
    return seats


def pack(meshes, size):
    """Range tous les morceaux de `meshes` (UV proportionnels aux surfaces) dans un même carré, avec trois pixels entre eux."""
    pad = max(int(np.ceil(1.5 * GRID / size)), 1)
    islands, homes, area = [], [], 0.0
    arrays = []
    for number, mesh in enumerate(meshes):
        uv = np.empty(len(mesh.loops) * 2, np.float32)
        mesh.uv_layers[0].data.foreach_get("uv", uv)
        arrays.append(uv.reshape(-1, 2))
        for faces in mesh_linked_uv_islands(mesh):
            loops, triangles = [], []
            for face in faces:
                k = list(mesh.polygons[face].loop_indices)
                triangles += [(len(loops), len(loops) + i, len(loops) + i + 1) for i in range(1, len(k) - 1)]
                loops += k
            q = _upright(arrays[number][loops])
            t = q[np.array(triangles)]
            one, two = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
            area += float(np.abs(one[:, 0] * two[:, 1] - one[:, 1] * two[:, 0]).sum()) / 2
            islands.append((q, np.array(triangles)))
            homes.append((number, loops))
    order = sorted(range(len(islands)), key=lambda i: -float(np.prod(islands[i][0].max(0))))
    whole = area / .7
    ready = [(*islands[i], rank < 30 and float(np.prod(islands[i][0].max(0))) > whole * .004) for rank, i in enumerate(order)]
    scale = np.sqrt(.84 / area) * GRID
    while True:
        seats = _place(ready, scale, pad)
        if seats:
            break
        scale *= .965
    for i, seat in zip(order, seats):
        number, loops = homes[i]
        arrays[number][loops] = seat
    for mesh, uv in zip(meshes, arrays):
        mesh.uv_layers[0].data.foreach_set("uv", uv.astype(np.float32).ravel())
    return area * (scale / GRID) ** 2
