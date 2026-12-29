#!/usr/bin/env python3
"""Caustiques de l'eau : des rayons de soleil réfractés par une surface ondulée, recueillis au fond. Le carreau se raccorde
sur ses quatre bords. Rouge, vert et bleu se plient un peu différemment, d'où des bords irisés. Écrit assets/eau/caustiques.png.
Le fichier garde la racine de l'éclairement (voir tracks/caustics.gdshaderinc) : 1 = `TOP` fois la moyenne."""
import os

import numpy as np
from PIL import Image

SIZE, RAYS, TOP = 512, 3072, 9.0
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/eau/caustiques.png")

luck = np.random.default_rng(12)
waves = []
while len(waves) < 34:  # Ondes entières sur le carreau : il se répète sans couture.
    k = luck.integers(-9, 10, 2)
    size = np.hypot(*k)
    if 2.0 <= size <= 9.0:
        waves.append((k[0], k[1], luck.random() * 2 * np.pi, size ** -2.0 * (.6 + .8 * luck.random())))
line = (np.arange(RAYS, dtype=np.float32) + .5) / RAYS
total = [np.zeros(SIZE * SIZE) for _ in range(3)]
for start in range(0, RAYS, 256):
    y, x = np.meshgrid(line[start:start + 256], line, indexing="ij")
    gx, gy = np.zeros_like(x), np.zeros_like(x)
    for kx, ky, phase, high in waves:
        c = np.cos(2 * np.pi * (kx * x + ky * y) + phase) * high
        gx += kx * c
        gy += ky * c
    for channel, bend in enumerate((.0185, .0195, .0205)):
        u = np.floor((x - gx * bend) % 1 * SIZE).astype(np.int32) % SIZE
        w = np.floor((y - gy * bend) % 1 * SIZE).astype(np.int32) % SIZE
        total[channel] += np.bincount((w * SIZE + u).ravel(), minlength=SIZE * SIZE)
light = np.stack(total, -1).reshape(SIZE, SIZE, 3)
light /= light.mean()
for axis in (0, 1):  # Disque du soleil : les filets n'ont pas un tranchant de lame.
    light = .25 * np.roll(light, 1, axis) + .5 * light + .25 * np.roll(light, -1, axis)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
Image.fromarray((np.sqrt(np.clip(light / TOP, 0, 1)) * 255 + .5).astype(np.uint8)).save(OUT)
print("éclairement max %.1f fois la moyenne, saturé %.2f %%" % (light.max(), (light > TOP).mean() * 100))
