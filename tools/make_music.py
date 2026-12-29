#!/usr/bin/env python3
"""Compose et synthétise les musiques du jeu dans resources/music (Ogg Vorbis). Thèmes originaux, aucun échantillon.
    python3 tools/make_music.py [dossier [morceau…]]        (demande numpy et ffmpeg)

Chaque circuit donne quatre fichiers : boucle, couche de tête (`_lead`, jouée quand le joueur mène) et leurs versions
du dernier tour (`_final`), 1,2 fois plus rapides et un demi-ton plus haut. Tout est écrit en cercle, échos compris :
la fin d'une boucle retombe exactement sur son début."""
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import songs

RATE = 44100
FINAL_TEMPO, FINAL_SHIFT = 1.2, 1
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "M7": (0, 4, 7, 11), "6": (0, 4, 7, 9)}
# Équilibre visé (dB par bande, part de l'énergie totale) : moyenne arrondie des mesures de docs/REFERENCE_MK8DX.md.
BANDS = [(20, 60), (60, 150), (150, 400), (400, 1000), (1000, 2500), (2500, 6000), (6000, 14000)]
BALANCE = [-14, -7, -6, -7, -7, -11, -18]
LOUDNESS = -17.0


def pitch(name):
    """« F#5 » ou « Bb3 » en demi-tons MIDI."""
    step = STEPS[name[0]] + name.count("#") - name[1:].count("b")
    return step + 12 * (int(name[-1]) + 1)


def chord(name):
    size = 2 if name[1:2] in ("#", "b") else 1
    return pitch(name[:size] + "0") % 12, CHORDS[name[size:]]


def hertz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12)


# --- Instruments : chacun rend un son mono pour une hauteur et une durée (s) ---

def clock(duration):
    return np.arange(int(duration * RATE)) / RATE


def shape(t, attack, hold, release):
    """Montée, tenue, extinction exponentielle."""
    return np.minimum(t / attack, 1.0) * np.where(t < hold, 1.0, np.exp(-np.maximum(t - hold, 0.0) / release))


def filtered(noise, low, high):
    spectrum = np.fft.rfft(noise)
    f = np.fft.rfftfreq(len(noise), 1 / RATE)
    gain = 1 / np.sqrt(1 + (low / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / high) ** 4)
    return np.fft.irfft(spectrum * gain, len(noise))


def noise(duration, low, high, seed=1):
    n = np.random.default_rng(seed).standard_normal(int(duration * RATE))
    n = filtered(n, low, high)
    return n / np.abs(n).max()


def partials(phase, f, weights):
    """Somme d'harmoniques ; `weights(k)` peut varier dans le temps."""
    total = 0.0
    for k in range(1, 40):
        if k * f > 15000:
            break
        total = total + np.sin(TAU * k * phase) * weights(k)
    return total


TAU = 2 * np.pi


def bass(note, duration):
    t = clock(duration + 0.12)
    f = hertz(note)
    body = partials(f * t, f, lambda k: np.exp(-t * (1.5 + 2.2 * k)) / k ** 0.9 * (1 + 0.6 * (k % 2)))
    return np.tanh(1.6 * body * shape(t, 0.004, duration, 0.03))


def brass(note, duration):
    """Section de trois cuivres : l'éclat arrive après l'attaque et retombe un peu."""
    t = clock(duration + 0.25)
    f = hertz(note)
    bright = 3.0 + 9.0 * np.minimum(t / 0.05, 1.0) * np.exp(-t * 1.2)
    total = 0.0
    for detune, late in ((0.0, 0.0), (0.07, 0.006), (-0.08, 0.011)):
        wobble = 0.0016 * np.sin(TAU * (5.3 + detune) * t) * np.minimum(t / 0.4, 1.0) / 5.3
        scoop = -0.012 * np.exp(-t / 0.025) * 0.025
        phase = f * 2 ** (detune / 12) * (t - late + wobble + scoop)
        total = total + partials(phase, f, lambda k: np.exp(-(k - 1) / bright))
    return total * shape(t, 0.02, duration * 0.92, 0.05) / 3


def lead(note, duration):
    """Guitare solo : dents de scie saturées, vibrato tardif."""
    t = clock(duration + 0.3)
    f = hertz(note)
    vibrato = 0.004 * np.sin(TAU * 5.8 * t) * np.clip((t - 0.18) / 0.25, 0, 1) / 5.8
    raw = partials(f * (t + vibrato), f, lambda k: 1 / k * np.exp(-k / 14)) * (0.55 + 0.45 * np.exp(-t * 2.5))
    return np.tanh(2.2 * raw) * shape(t, 0.006, duration, 0.06) * 0.7


def sax(note, duration):
    t = clock(duration + 0.2)
    f = hertz(note)
    vibrato = 0.005 * np.sin(TAU * 5.1 * t) * np.clip((t - 0.15) / 0.3, 0, 1) / 5.1
    bend = -0.02 * 0.03 * np.exp(-t / 0.03)
    formant = lambda k: (np.exp(-((k * f - 700) / 600) ** 2) + 0.6 * np.exp(-((k * f - 1500) / 700) ** 2) + 0.12) / k ** 0.35
    breath = noise(duration + 0.2, 1500, 7000, 3)[:len(t)] * 0.06
    return (partials(f * (t + vibrato + bend), f, formant) * 0.8 + breath) * shape(t, 0.03, duration * 0.95, 0.05)


def clavinet(note, duration):
    t = clock(min(duration, 0.35) + 0.15)
    f = hertz(note)
    comb = lambda k: abs(np.sin(np.pi * k * 0.13)) * np.exp(-t * (3 + 1.3 * k)) / k ** 0.35
    return partials(f * t, f, comb) * shape(t, 0.002, min(duration, 0.35), 0.02)


def keys(note, duration):
    """Piano électrique par modulation de fréquence."""
    t = clock(duration + 0.5)
    f = hertz(note)
    tine = np.sin(TAU * 14 * f * t) * np.exp(-t * 18) * 0.5 if 14 * f < 15000 else 0.0
    return (np.sin(TAU * f * t + 1.5 * np.exp(-t * 3) * np.sin(TAU * f * t) + tine)) * np.exp(-t * 1.6) * shape(t, 0.003, duration, 0.12)


def organ(note, duration):
    t = clock(duration + 0.08)
    f = hertz(note) * (t + 0.0009 * np.sin(TAU * 6.4 * t))
    drawbars = ((0.5, 0.7), (1, 1.0), (1.5, 0.5), (2, 0.6), (3, 0.25), (4, 0.3), (6, 0.12))
    return sum(a * np.sin(TAU * k * f) for k, a in drawbars) * shape(t, 0.006, duration, 0.02) * 0.5


def steel(note, duration):
    """Tambour d'acier : partiels 1, 2 et 3 un peu faux, qui s'épanouissent après la frappe."""
    t = clock(0.9)
    f = hertz(note)
    ring = np.sin(TAU * f * t) * np.exp(-t * 4.5) + 0.75 * np.sin(TAU * 2.006 * f * t) * np.exp(-t * 5.5) * np.minimum(t / 0.02 + 0.4, 1)
    ring += 0.35 * np.sin(TAU * 3.01 * f * t) * np.exp(-t * 9) + 0.2 * np.sin(TAU * 4.12 * f * t) * np.exp(-t * 16)
    return ring * np.minimum(t / 0.002, 1)


def marimba(note, duration):
    t = clock(0.5)
    f = hertz(note)
    return (np.sin(TAU * f * t) * np.exp(-t * 9) + 0.4 * np.sin(TAU * 3.95 * f * t) * np.exp(-t * 28)
            + 0.15 * np.sin(TAU * 9.2 * f * t) * np.exp(-t * 60)) * np.minimum(t / 0.0015, 1)


def strings(note, duration):
    t = clock(duration + 0.5)
    f = hertz(note)
    total = 0.0
    for detune, start in ((0, 0.0), (0.09, 0.31), (-0.1, 0.67), (0.04, 0.5)):
        total = total + partials(f * 2 ** (detune / 12) * t + start, f, lambda k: np.exp(-k / 6) / k ** 0.6)
    return total * shape(t, 0.12, duration, 0.18) / 4


def synth(note, duration):
    """Synthétiseur : dents de scie désaccordées, filtre qui se referme."""
    t = clock(duration + 0.25)
    f = hertz(note)
    total = sum(partials(f * 2 ** (detune / 12) * t + start, f, lambda k: np.exp(-k / (4 + 12 * np.exp(-t * 7))) / k ** 0.7)
                for detune, start in ((0, 0.0), (0.12, 0.37), (-0.12, 0.71)))
    return total * shape(t, 0.005, duration, 0.07) / 2.6


def pluck(note, duration):
    """Corde pincée : les harmoniques aiguës s'éteignent les premières."""
    t = clock(max(duration, 0.3) + 0.35)
    f = hertz(note)
    ring = partials(f * t, f, lambda k: abs(np.sin(np.pi * k * 0.21)) * np.exp(-t * (2.6 + 0.75 * k)) / k ** 0.55)
    return (ring + noise((len(t) + 1) / RATE, 1500, 6000, 21)[:len(t)] * np.exp(-t * 160) * 0.35) * shape(t, 0.0015, max(duration, 0.3), 0.08) * 1.1


def pipes(note, duration):
    """Orgue à tuyaux : trois jeux, dont une mixture brillante, et un souffle à l'attaque."""
    t = clock(duration + 0.3)
    f = hertz(note)
    ranks = ((0.5, 0.6), (1, 1.0), (2, 0.7), (3, 0.35), (4, 0.4), (6, 0.18), (8, 0.2), (12, 0.07))
    body = sum(a * (np.sin(TAU * k * f * t) + 0.5 * np.sin(TAU * k * f * 1.003 * t + 1)) for k, a in ranks if k * f < 15000)
    return (body + noise((len(t) + 1) / RATE, 1200, 5000, 22)[:len(t)] * np.exp(-t * 30) * 0.5) * shape(t, 0.025, duration, 0.09) * 0.36


def flute(note, duration):
    t = clock(duration + 0.2)
    f = hertz(note)
    vibrato = 0.004 * np.sin(TAU * 5.0 * t) * np.clip((t - 0.2) / 0.3, 0, 1) / 5.0
    rise = -0.018 * 0.03 * np.exp(-t / 0.03)
    body = partials(f * (t + vibrato + rise), f, lambda k: (1.0, 0.42, 0.2, 0.07, 0.03)[k - 1] if k < 6 else 0.0)
    breath = noise(duration + 0.2, 1800, 8000, 23)[:len(t)] * (0.07 + 0.3 * np.exp(-t * 35))
    return (body + breath) * shape(t, 0.035, duration * 0.96, 0.05) * 0.95


def accordion(note, duration):
    """Anches doubles, légèrement désaccordées : le battement fait le son du bal."""
    t = clock(duration + 0.12)
    f = hertz(note)
    total = sum(partials(f * 2 ** (detune / 12) * t + start, f, lambda k: np.exp(-k / 9) / k ** 0.35 * (1.0 if k % 2 else 0.6))
                for detune, start in ((0.0, 0.0), (0.13, 0.4), (-0.02, 0.8)))
    return total * shape(t, 0.025, duration, 0.035) / 3.4


def bell(note, duration):
    """Célesta : lame claire, partiels de cloche brefs."""
    t = clock(max(duration, 0.5) + 0.6)
    f = hertz(note)
    ring = np.sin(TAU * f * t) * np.exp(-t * 2.8) + 0.45 * np.sin(TAU * 2.0 * f * t) * np.exp(-t * 4) + 0.3 * np.sin(TAU * 4.02 * f * t) * np.exp(-t * 8)
    if 6.7 * f < 15000:
        ring += 0.18 * np.sin(TAU * 6.7 * f * t) * np.exp(-t * 16)
    return ring * np.minimum(t / 0.0015, 1) * 1.1


INSTRUMENTS = {f.__name__: f for f in (bass, brass, lead, sax, clavinet, keys, organ, steel, marimba, strings, synth, pluck, pipes, flute, accordion, bell)}


def drum(name, _duration=0.0):
    if name == "kick":
        t = clock(0.32)
        return np.sin(TAU * (48 * t + 5.2 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11) + 0.25 * np.exp(-t * 400) * np.sin(TAU * 2400 * t)
    if name == "snare":
        t = clock(0.28)
        return noise(0.28, 900, 9000, 5) * np.exp(-t * 17) * 1.3 + 0.7 * np.sin(TAU * (185 * t + 0.9 * (1 - np.exp(-t * 60)))) * np.exp(-t * 24)
    if name == "ghost":
        return drum("snare")[:int(0.09 * RATE)] * 0.3 * np.linspace(1, 0, int(0.09 * RATE))
    if name in ("hat", "open"):
        t = clock(0.3 if name == "open" else 0.07)
        return noise(len(t) / RATE, 6500, 15000, 7) * np.exp(-t * (11 if name == "open" else 60)) * 0.6
    if name == "ride":
        t = clock(0.5)
        bell = sum(np.sin(TAU * f * t) for f in (3170, 4390, 5630, 7110)) * 0.08
        return (noise(0.5, 5000, 14000, 8) * 0.35 + bell) * np.exp(-t * 9)
    if name == "crash":
        t = clock(1.7)
        return noise(1.7, 2500, 14000, 9) * np.exp(-t * 2.6)
    if name == "clap":
        t = clock(0.22)
        hits = sum(np.exp(-np.maximum(t - d, 0) * 130) * (t >= d) for d in (0, 0.011, 0.023)) + np.exp(-t * 22) * 0.6
        return noise(0.22, 900, 5000, 10) * hits * 0.8
    if name == "shaker":
        t = clock(0.09)
        return noise(0.09, 5000, 13000, 11) * np.sin(np.pi * t / 0.09) ** 2 * 0.5
    if name == "tamb":
        t = clock(0.16)
        return (noise(0.16, 7000, 15000, 12) + 0.5 * np.sin(TAU * 8300 * t)) * np.exp(-t * 28) * 0.5
    if name in ("conga", "slap", "tumba"):
        f = {"conga": 330, "slap": 410, "tumba": 210}[name]
        t = clock(0.25)
        return np.sin(TAU * (f * t + 0.25 * (1 - np.exp(-t * 90)))) * np.exp(-t * (38 if name == "slap" else 17)) \
            + noise(0.25, 1200, 5000, 13) * np.exp(-t * 120) * (0.9 if name == "slap" else 0.3)
    if name == "cowbell":
        t = clock(0.2)
        return np.tanh(3 * (np.sin(TAU * 562 * t) + np.sin(TAU * 845 * t))) * np.exp(-t * 22) * 0.4
    if name == "anvil":
        t = clock(0.45)
        return sum(np.sin(TAU * f * t) * np.exp(-t * d) for f, d in ((1130, 9), (1790, 12), (2950, 15), (4470, 22))) * 0.22 + noise(0.45, 2000, 9000, 15) * np.exp(-t * 140) * 0.5
    if name.startswith("tom"):
        t = clock(0.35)
        return np.sin(TAU * (float(name[3:]) * t + 1.1 * (1 - np.exp(-t * 25)))) * np.exp(-t * 10) + noise(0.35, 500, 4000, 14) * np.exp(-t * 60) * 0.2
    raise ValueError(name)


# Niveaux ramenés à l'oreille d'un mix de groupe : un bruit bref sonne bien plus bas que sa crête.
DRUM_LEVELS = {"snare": 2.3, "ghost": 2.0, "hat": 7.0, "open": 6.0, "ride": 5.0, "crash": 5.0, "clap": 2.2, "shaker": 6.0, "tamb": 5.0, "cowbell": 1.5}


# --- Écriture ---

class Song:
    """Partition en temps (noires), rendue en stéréo dans un tampon circulaire."""

    def __init__(self, title, tempo, bars, shift=0, final=False):
        self.title, self.tempo, self.bars, self.shift, self.final = title, tempo, bars, shift, final
        self.size = int(round(bars * 4 * 60 / tempo * RATE))
        self.dry = np.zeros((self.size, 2))
        self.wet = np.zeros((self.size, 2))
        self.cache = {}
        self.random = np.random.default_rng(4)

    def put(self, sound, beat, level, pan, echo):
        start = int(round((beat * 60 / self.tempo + self.random.uniform(0, 0.004)) * RATE))
        start %= self.size
        angle = (pan + 1) * np.pi / 4
        stereo = sound[:, None] * level * np.array([np.cos(angle), np.sin(angle)]) * 1.414
        self._add(self.dry, start, stereo)
        self._add(self.wet, start, stereo * echo)

    @staticmethod
    def _add(buffer, start, stereo):
        """Ajoute le son ; ce qui dépasse la fin de la boucle retombe au début."""
        room = len(buffer) - start
        buffer[start:start + len(stereo)] += stereo[:room]
        if len(stereo) > room:
            buffer[:len(stereo) - room] += stereo[room:]

    def note(self, instrument, note, beat, length, level=1.0, pan=0.0, echo=0.15):
        duration = round(length * 60 / self.tempo, 4)
        key = (instrument, note, duration)
        if key not in self.cache:
            self.cache[key] = INSTRUMENTS[instrument](note + self.shift, duration)
        self.put(self.cache[key], beat, level * self.random.uniform(0.92, 1.0), pan, echo)

    def hit(self, name, beat, level=1.0, pan=0.0, echo=0.06):
        if name not in self.cache:
            self.cache[name] = drum(name) * DRUM_LEVELS.get(name, 1.0)
        self.put(self.cache[name], beat, level * self.random.uniform(0.88, 1.0), pan, echo)

    def fill(self, bar):
        """Roulement de la dernière demi-mesure."""
        for i, name in enumerate(("snare", "snare", "tom210", "tom210", "tom150", "tom150", "tom105", "tom105")):
            self.hit(name, bar * 4 + 2 + i / 4, 0.55 + 0.05 * i, 0.3 - 0.09 * i)

    def melody(self, instrument, bar, text, level=1.0, pan=0.0, echo=0.22, transpose=0, gate=0.92):
        """« A4/.5 r/1 … » : hauteur/durée ; `|` sépare les mesures, vérifiées une à une."""
        for i, measure in enumerate(text.split("|")):
            beat = 0.0
            for token in measure.split():
                name, length = token.split("/")
                if name != "r":
                    self.note(instrument, pitch(name) + transpose, (bar + i) * 4 + beat, float(length) * gate, level, pan, echo)
                beat += float(length)
            assert abs(beat - 4) < 1e-6, f"{self.title}, mesure {bar + i + 1} : {beat} temps"

    def comp(self, instrument, bar, chords, rhythm, level, pan=0.0, center=60, echo=0.15, gate=0.9):
        """Accords plaqués sur un rythme [(temps, durée)], renversés pour rester près de `center`."""
        for i, name in enumerate(chords.split()):
            root, steps = chord(name)
            for step in steps:
                note = root + step
                note += 12 * round((center - note) / 12)
                for beat, length in rhythm:
                    self.note(instrument, note, (bar + i) * 4 + beat, length * gate, level, pan, echo)

    def bassline(self, bar, chords, rhythm, level=1.0):
        """Basse : [(temps, durée, degré)] ; le degré 0, 5, 12… s'ajoute à la fondamentale."""
        for i, name in enumerate(chords.split()):
            root, steps = chord(name)
            low = root + 12 * round((38 - root) / 12)
            for beat, length, degree in rhythm:
                step = steps[1] if degree == 3 else degree
                self.note("bass", low + step, (bar + i) * 4 + beat, length, level, 0.0, 0.02)

    def beat(self, bar, count, patterns, pan=None):
        """Batterie en seizièmes : {instrument: "x...o..."} ; x fort, o faible."""
        for name, (pattern, level) in patterns.items():
            pattern = pattern.replace(" ", "")
            for b in range(bar, bar + count):
                for i, mark in enumerate(pattern):
                    if mark != ".":
                        self.hit(name, b * 4 + i / 4, level * (1.0 if mark == "x" else 0.55), (pan or {}).get(name, 0.0))

    def mix(self, balance=True, reference=None):
        """Réverbération circulaire, équilibre des bandes, niveau et arrondi des crêtes."""
        t = np.arange(min(int(1.6 * RATE), self.size)) / RATE
        spectrum = np.fft.rfft(self.dry, axis=0)
        for side in range(2):
            echo = np.zeros(self.size)
            echo[:len(t)] = noise(len(t) / RATE, 250, 7000, 20 + side)[:len(t)] * np.exp(-t * 4.2) * np.minimum(t / 0.012, 1)
            echo /= np.sqrt((echo ** 2).sum())
            spectrum[:, side] += np.fft.rfft(self.wet[:, side]) * np.fft.rfft(echo) * 1.6
        f = np.fft.rfftfreq(self.size, 1 / RATE)
        spectrum[f < 28] = 0
        if balance:
            power = (np.abs(spectrum) ** 2).sum(1)
            energy = np.array([power[(f >= a) & (f < b)].sum() for a, b in BANDS])
            gap = np.clip(np.array(BALANCE) - 10 * np.log10(energy / energy.sum()), -7, 7)
            centers = [np.sqrt(a * b) for a, b in BANDS]
            reference = (np.interp(np.log(np.maximum(f, 1)), np.log(centers), gap), 1.0)
        curve, gain = reference
        output = np.fft.irfft(spectrum * 10 ** (curve / 20)[:, None], self.size, axis=0)
        if balance:
            gain = 10 ** (LOUDNESS / 20) / np.sqrt((output ** 2).mean())
        output *= gain
        return 0.95 * np.tanh(output / 0.95), (curve, gain)


# --- Morceaux ---

def circuit_one(song, layer):
    """Funk-rock en ré majeur : cuivres, guitare, clavinet."""
    a, b, c = "D D G A Bm G Em7 A7", "Bm7 E7 G D Em7 A7 C A7", "Em7 A7 D6 Bm7 Em7 A7 G A7"
    if layer:
        song.beat(0, 32, {"tamb": ("..x...x...x...x.", 0.8), "conga": ("x..o..x...o.x...", 0.7), "slap": ("...x......x....o", 0.6),
                          "clap": ("....x.......x..x", 0.7)}, {"tamb": 0.4, "conga": -0.45, "slap": -0.35})
        return
    theme = ("A4/.5 D5/.5 E5/.5 F#5/1 E5/.5 D5/1 | r/.5 F#5/.5 A5/1 G5/.5 F#5/.5 E5/1 | G5/1.5 F#5/.5 E5/.5 D5/.5 B4/1 | C#5/.5 D5/.5 E5/1 A4/2 |"
             "B4/.5 D5/.5 F#5/1 E5/.5 F#5/.5 D5/1 | B5/1.5 A5/.5 G5/.5 F#5/.5 G5/1 | E5/.5 F#5/.5 G5/.5 B5/1 A5/.5 G5/.5 F#5/.5 | E5/1 C#5/.5 E5/.5 A5/2")
    below = ("F#4/.5 A4/.5 C#5/.5 D5/1 C#5/.5 A4/1 | r/.5 D5/.5 F#5/1 E5/.5 D5/.5 C#5/1 | B4/1.5 A4/.5 G4/.5 G4/.5 G4/1 | A4/.5 B4/.5 C#5/1 E4/2 |"
             "F#4/.5 B4/.5 D5/1 C#5/.5 D5/.5 B4/1 | G5/1.5 F#5/.5 E5/.5 D5/.5 D5/1 | B4/.5 D5/.5 E5/.5 G5/1 F#5/.5 E5/.5 D5/.5 | C#5/1 A4/.5 C#5/.5 E5/2")
    bridge = ("F#5/1 D5/.5 F#5/1 E5/.5 D5/1 | E5/1 G#5/.5 B5/1.5 r/1 | B5/.5 A5/.5 G5/1 D5/.5 G5/.5 A5/1 | F#5/1.5 D5/.5 A4/2 |"
              "G5/.5 r/.5 G5/.5 A5/.5 B5/1 G5/1 | A5/1.5 G5/.5 E5/1 C#5/1 | C5/.5 E5/.5 G5/1 C6/1 B5/.5 G5/.5 | A5/3 r/1")
    solo = ("r/1 B4/.5 D5/.5 E5/.5 G5/.5 E5/1 | C#5/1.5 E5/.5 r/2 | r/1 A5/.5 F#5/.5 D5/.5 E5/.5 F#5/1 | D5/1.5 B4/.5 r/2 |"
            "E5/.5 E5/.5 r/.5 G5/.5 B5/1 A5/1 | E5/1.5 A5/.5 C#6/1 A5/1 | B5/.5 B5/.5 A5/.5 G5/.5 A5/.5 B5/.5 D6/1 | C#6/1 E6/1 A5/1 r/1")
    song.melody("brass", 0, theme, 0.50, -0.1)
    song.melody("brass", 0, below, 0.30, 0.25)
    song.melody("lead", 8, bridge, 0.66, 0.12)
    song.melody("brass", 16, theme, 0.46, -0.15)
    song.melody("brass", 16, below, 0.28, -0.35)
    song.melody("lead", 16, theme, 0.24, 0.3)
    song.melody("lead", 24, solo, 0.72, 0.05)
    groove = [(0, 0.7, 0), (0.75, 0.2, 12), (1.5, 0.4, 0), (2, 0.4, 7), (2.5, 0.4, 0), (3.25, 0.2, 12), (3.5, 0.45, 7)]
    funk = [(0, 0.2), (0.75, 0.15), (1.5, 0.2), (1.75, 0.15), (2.5, 0.2), (3.25, 0.15), (3.75, 0.15)]
    for bar, chords in ((0, a), (8, b), (16, a), (24, c)):
        song.bassline(bar, chords, groove, 0.62)
        song.comp("clavinet", bar, chords, funk, 0.20, -0.5, 57)
        song.comp("organ", bar, chords, [(0, 3.8)], 0.075, 0.45, 62)
    song.comp("brass", 8, b, [(1.5, 0.25), (3.5, 0.3)], 0.16, -0.4, 66)
    song.comp("brass", 24, c, [(0, 0.3), (2.75, 0.25)], 0.17, -0.3, 66)
    pans = {"hat": 0.3, "open": 0.3, "ride": -0.35, "ghost": 0.05}
    song.beat(0, 8, {"kick": ("x.....x.x..x....", 0.95), "snare": ("....x.......x...", 0.7), "ghost": (".......o.o.....o", 0.7), "hat": ("x.o.x.o.x.o.x...", 0.42), "open": ("..............x.", 0.35)}, pans)
    song.beat(8, 8, {"kick": ("x..x..x...x.....", 0.95), "snare": ("....x.......x...", 0.7), "ghost": (".......o.......o", 0.7), "ride": ("x...x.x.x...x.x.", 0.45)}, pans)
    song.beat(16, 8, {"kick": ("x.....x.x..x....", 0.95), "snare": ("....x.......x...", 0.75), "ghost": (".......o.o.....o", 0.7), "hat": ("xoxoxoxoxoxoxo..", 0.38), "open": ("..............x.", 0.38)}, pans)
    song.beat(24, 8, {"kick": ("x...x...x...x...", 0.95), "snare": ("....x.......x..o", 0.65), "hat": ("..x...x...x...x.", 0.45), "cowbell": ("x.....x.....x...", 0.22)}, pans)
    for bar in (7, 15, 23, 31):
        song.fill(bar)
    for bar in (0, 8, 16, 24):
        song.hit("crash", bar * 4, 0.42, -0.25)
    if song.final:
        song.beat(0, 32, {"tamb": ("x.o.x.o.x.o.x.o.", 0.5), "kick": ("....o.......o...", 0.7)}, {"tamb": 0.4})


def circuit_two(song, layer):
    """Lagune : rythme des îles en si bémol majeur, tambour d'acier, marimba, saxophone."""
    a, b, c = "Bb Gm7 Eb F7 Bb Gm7 Cm7 F7", "EbM7 F7 Dm7 Gm7 Cm7 F7 Bb6 Bb7", "Gm7 Dm7 Eb Bb Cm7 Dm7 Eb F7"
    if layer:
        song.beat(0, 32, {"shaker": ("xoxoxoxoxoxoxoxo", 0.8), "slap": ("..x...x...x..x..", 0.7), "tumba": ("...x..x......xx.", 0.8),
                          "clap": ("....x.......x...", 0.5)}, {"shaker": 0.45, "slap": -0.4, "tumba": -0.5})
        return
    theme = ("F5/.75 D5/.75 F5/.5 Bb5/1 A5/.5 F5/.5 | G5/1.5 F5/.5 D5/2 | r/.5 G5/.5 Bb5/.5 C6/1 Bb5/.5 G5/1 | A5/1.5 G5/.5 F5/1 C5/1 |"
             "D5/.75 F5/.75 D5/.5 Bb5/1 C6/.5 D6/.5 | D6/1 Bb5/.5 G5/.5 F5/2 | Eb5/.5 G5/.5 Bb5/.5 G5/.5 C6/1 Bb5/1 | A5/.5 C6/.5 Eb6/.5 C6/.5 A5/1 r/1")
    bridge = ("G5/2 Bb5/1 D5/1 | C5/1.5 D5/.5 Eb5/1 A5/1 | F5/2 A5/1 C5/1 | D5/1 Bb4/.5 D5/.5 F5/2 |"
              "Eb5/1.5 F5/.5 G5/1 Bb5/1 | A5/1.5 G5/.5 F5/1 Eb5/1 | D5/.5 F5/.5 Bb5/2 G5/1 | Ab5/3 r/1")
    waves = ("G4/.5 Bb4/.5 D5/.5 G5/.5 F5/.5 D5/.5 Bb4/1 | F4/.5 A4/.5 C5/.5 F5/.5 D5/1 A4/1 | G4/.5 Bb4/.5 Eb5/.5 G5/.5 F5/.5 Eb5/.5 Bb4/1 | F5/1 D5/.5 Bb4/.5 F4/2 |"
             "Eb5/.5 Eb5/.5 r/.5 G5/.5 F5/.5 Eb5/.5 C5/1 | F5/.5 F5/.5 r/.5 A5/.5 G5/.5 F5/.5 D5/1 | G5/.5 Bb5/.5 Eb6/1 D6/.5 Bb5/.5 G5/1 | F5/.5 A5/.5 C6/.5 Eb6/.5 F6/1 r/1")
    song.melody("steel", 0, theme, 0.55, 0.12, 0.3)
    song.melody("sax", 8, bridge, 0.42, -0.08, 0.3)
    song.melody("steel", 16, theme, 0.48, 0.2, 0.3)
    song.melody("sax", 16, theme, 0.24, -0.2, 0.3, -12)
    song.melody("marimba", 24, waves, 0.80, 0.0, 0.3)
    song.melody("steel", 24, waves, 0.32, 0.4, 0.35)
    tumbao = [(0, 0.9, 0), (1.5, 0.9, 7), (2.5, 0.45, 12), (3, 0.45, 7), (3.5, 0.4, 0)]
    skank = [(0.5, 0.2), (1.5, 0.2), (2.5, 0.2), (3.5, 0.2)]
    for bar, chords in ((0, a), (8, b), (16, a), (24, c)):
        song.bassline(bar, chords, tumbao, 0.62)
        song.comp("keys", bar, chords, [(0, 1.3), (1.5, 0.9), (3, 0.8)], 0.13, -0.4, 60)
        song.comp("clavinet", bar, chords, skank, 0.16, 0.5, 64)
        song.comp("marimba", bar, chords, [(i * 0.75, 0.2) for i in range(5)], 0.12, -0.55, 70)
    song.comp("strings", 8, b, [(0, 3.7)], 0.10, 0.3, 67, 0.4)
    song.comp("strings", 24, c, [(0, 3.7)], 0.09, 0.3, 67, 0.4)
    pans = {"hat": 0.3, "conga": -0.35, "tumba": -0.45, "shaker": 0.4, "ride": 0.3}
    song.beat(0, 32, {"kick": ("x.....x.x.....x.", 0.85), "conga": ("....x..x....x.xx", 0.45), "tumba": ("..x.......x.....", 0.45), "shaker": ("x.oxx.oxx.oxx.ox", 0.42)}, pans)
    for bar, count in ((0, 8), (16, 16)):
        song.beat(bar, count, {"snare": ("....x.......x...", 0.5), "ghost": ("..........o....o", 0.7), "hat": ("..x...x...x...x.", 0.42)}, pans)
    song.beat(8, 8, {"cowbell": ("x..x..x...x.x...", 0.16), "ride": ("x.x.x.x.x.x.x.x.", 0.34), "snare": ("............x...", 0.45)}, pans)
    for bar in (7, 15, 23, 31):
        song.fill(bar)
    for bar in (0, 8, 16, 24):
        song.hit("crash", bar * 4, 0.36, 0.25)
    if song.final:
        song.beat(0, 32, {"tamb": ("..x...x...x...x.", 0.6), "kick": ("....x.......x...", 0.75), "hat": ("xoxoxoxoxoxoxoxo", 0.3)}, {"tamb": -0.4, "hat": 0.3})


def menu(song, _layer):
    """Funk léger en sol majeur : piano électrique et cuivres doux."""
    a, b = "GM7 Em7 Am7 D7 GM7 Em7 C D7", "CM7 Bm7 Am7 GM7 CM7 Bm7 Am7 D7"
    song.melody("keys", 0, "D5/.75 B4/.75 D5/.5 G5/1 F#5/1 | E5/1.5 D5/.5 B4/2 | C5/.5 E5/.5 G5/1 E5/.5 C5/.5 A4/1 | F#4/.5 A4/.5 C5/.5 E5/.5 D5/2 |"
                "D5/.75 B4/.75 D5/.5 G5/1 A5/1 | B5/1.5 G5/.5 E5/2 | E5/.5 G5/.5 C6/1 B5/.5 G5/.5 E5/1 | F#5/.5 E5/.5 D5/1 A4/1 r/1", 0.55, 0.1, 0.25)
    song.melody("sax", 8, "E5/2 G5/1 B4/1 | D5/3 r/1 | C5/1.5 D5/.5 E5/1 A5/1 | G5/1 F#5/.5 G5/.5 D5/2 |"
                "E5/2 G5/1 C6/1 | B5/1.5 A5/.5 F#5/2 | E5/.5 G5/.5 A5/1 G5/.5 E5/.5 C5/1 | D5/2 F#5/1 r/1", 0.36, -0.1, 0.3)
    for bar, chords in ((0, a), (8, b)):
        song.bassline(bar, chords, [(0, 0.9, 0), (1.5, 0.4, 0), (2, 0.4, 12), (2.75, 0.2, 7), (3, 0.45, 3), (3.5, 0.4, 7)], 0.55)
        song.comp("keys", bar, chords, [(0, 1.4), (1.5, 0.4), (2.5, 1.2)], 0.15, -0.35, 60, 0.25)
        song.comp("clavinet", bar, chords, [(0.75, 0.15), (1.75, 0.15), (3.25, 0.15)], 0.14, 0.5, 62)
    song.comp("brass", 8, b, [(3.5, 0.25)], 0.12, 0.3, 65)
    song.beat(0, 16, {"kick": ("x......x..x.....", 0.85), "snare": ("....x.......x...", 0.5), "ghost": (".......o.o.....o", 0.6), "hat": ("x.oxx.oxx.oxx.ox", 0.32),
                      "shaker": ("..x...x...x...x.", 0.4)}, {"hat": 0.3, "shaker": -0.4})
    song.hit("crash", 0, 0.25, 0.2)
    song.fill(15)


def results(song, _layer):
    """Tableau d'arrivée : boucle courte et détendue en ré majeur."""
    chords = "D6 Bm7 G A7 D6 Bm7 Em7 A7"
    song.melody("brass", 0, "F#5/.5 r/.5 F#5/.5 E5/.5 D5/1 A4/1 | B4/.5 D5/.5 F#5/1 D5/2 | G5/.5 r/.5 G5/.5 F#5/.5 E5/1 D5/1 | E5/1 C#5/1 A4/2 |"
                "F#5/.5 r/.5 F#5/.5 G5/.5 A5/1 F#5/1 | B5/1 A5/.5 F#5/.5 D5/2 | E5/.5 G5/.5 B5/1 A5/.5 G5/.5 E5/1 | A5/2 C#5/1 r/1", 0.36, 0.0, 0.3)
    song.bassline(0, chords, [(0, 0.9, 0), (1, 0.4, 7), (1.5, 0.4, 12), (2, 0.9, 0), (3, 0.45, 7), (3.5, 0.4, 3)], 0.55)
    song.comp("organ", 0, chords, [(0.5, 0.3), (1.5, 0.3), (2.5, 0.3), (3.5, 0.3)], 0.11, -0.4, 62)
    song.comp("keys", 0, chords, [(0, 1.9), (2, 1.9)], 0.13, 0.35, 60, 0.25)
    song.beat(0, 8, {"kick": ("x.......x.x.....", 0.85), "snare": ("....x.......x...", 0.5), "clap": ("....x.......x...", 0.35), "hat": ("x.x.x.x.x.x.x.x.", 0.34)}, {"hat": 0.3})
    song.fill(7)


SONGS = {"circuit_one": (circuit_one, 144, 32, True), "circuit_two": (circuit_two, 126, 32, True), "menu": (menu, 108, 16, False), "results": (results, 104, 8, False)}
SONGS.update({title: (songs.arrange(title), score["tempo"], 32, True) for title, score in songs.SCORES.items()})


def save(folder, title, samples):
    path = os.path.join(folder, title + ".ogg")
    data = (np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", path], input=data, check=True)
    return f"{title:20} {len(samples) / RATE:6.2f} s  crête {np.abs(samples).max():.2f}  {os.path.getsize(path) // 1024} Ko"


def produce(job):
    folder, title, final = job
    write, tempo, bars, racing = SONGS[title]
    speed, shift = (FINAL_TEMPO, FINAL_SHIFT) if final else (1.0, 0)
    lines, reference = [], None
    for layer in ([False, True] if racing else [False]):
        song = Song(title, tempo * speed, bars, shift, final)
        write(song, layer)
        samples, used = song.mix(not layer, reference and (np.zeros_like(reference[0]), reference[1] * 1.1))
        reference = used
        lines.append(save(folder, title + ("_final" if final else "") + ("_lead" if layer else ""), samples))
    return "\n".join(lines)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "music")
    os.makedirs(target, exist_ok=True)
    jobs = [(target, title, final) for title in (sys.argv[2:] or SONGS) for final in ([False, True] if SONGS[title][3] else [False])]
    with ProcessPoolExecutor(3) as pool:
        for line in pool.map(produce, jobs):
            print(line, flush=True)
