"""Musiques des circuits à thème, écrites comme des données et jouées par tools/make_music.py. Thèmes originaux.

Forme commune de 32 mesures : A (thème), B (pont), A (thème doublé), C (troisième idée). Chaque morceau choisit sa
tonalité, son tempo, ses instruments, sa basse et sa batterie.
    chords   accords des parties A, B et C, un par mesure
    tunes    mélodies de A, B et C : (instrument, niveau, texte)
    double   instrument qui double le thème à la reprise : (instrument, niveau, transposition)
    bass     [(temps, durée, degré)], voir Song.bassline
    comps    accompagnements : (instrument, rythme, niveau, place, hauteur centrale)
    pad      nappe des parties B et C : (instrument, niveau)
    drums    batteries de A, B et C ; lead : percussions jouées en tête ; final : ajout du dernier tour"""

PANS = {"hat": 0.3, "open": 0.3, "ride": -0.35, "ghost": 0.05, "shaker": 0.42, "tamb": 0.4, "conga": -0.4, "slap": -0.35,
        "tumba": -0.45, "cowbell": 0.25, "anvil": -0.3, "clap": 0.1}
ROCK = {"kick": ("x.....x.x..x....", 0.95), "snare": ("....x.......x...", 0.72), "ghost": (".......o.o.....o", 0.6), "hat": ("x.o.x.o.x.o.x.o.", 0.42)}
FOUR = {"kick": ("x...x...x...x...", 0.95), "snare": ("....x.......x...", 0.65), "open": ("..x...x...x...x.", 0.3), "hat": ("xo.oxo.oxo.oxo.o", 0.3)}
LEAD = {"tamb": ("..x...x...x...x.", 0.8), "conga": ("x..o..x...o.x...", 0.7), "slap": ("...x......x....o", 0.6), "clap": ("....x.......x..x", 0.6)}
FINAL = {"tamb": ("x.o.x.o.x.o.x.o.", 0.5), "kick": ("....o.......o...", 0.7)}
EIGHTHS = [(i / 2, 0.3) for i in range(8)]
OFFBEAT = [(i + 0.5, 0.2) for i in range(4)]

SCORES = {
    # Ville de néons : synthwave en fa dièse mineur.
    "neopolis": dict(
        tempo=132,
        chords=("F#m D A E F#m D E C#7", "D E C#m7 F#m7 D E A A", "Bm7 C#m7 D E Bm7 C#m7 D C#7"),
        tunes=(("synth", 0.5, "C#5/.75 F#5/.75 A5/.5 G#5/1 F#5/.5 E5/.5 | F#5/1.5 E5/.5 D5/1 A4/1 | C#5/.75 E5/.75 A5/.5 B5/1 A5/.5 E5/.5 | G#5/1.5 F#5/.5 E5/2 |"
                "C#5/.75 F#5/.75 A5/.5 C#6/1 B5/.5 A5/.5 | A5/1 F#5/.5 A5/.5 B5/1 A5/1 | G#5/.75 B5/.75 G#5/.5 E5/1 F#5/.5 G#5/.5 | F5/1.5 G#5/.5 C#6/1 r/1"),
               ("lead", 0.62, "F#5/2 A5/1 D6/1 | B5/1.5 A5/.5 G#5/2 | E5/1 G#5/1 B5/1 G#5/1 | A5/3 r/1 |"
                "D6/1 C#6/.5 A5/.5 F#5/2 | E5/.5 F#5/.5 G#5/1 B5/1 G#5/1 | A5/1.5 B5/.5 C#6/2 | E6/1 C#6/1 A5/1 r/1"),
               ("synth", 0.5, "D5/.5 F#5/.5 B5/.5 A5/.5 F#5/.5 D5/.5 B4/1 | E5/.5 G#5/.5 B5/.5 G#5/.5 E5/1 C#5/1 | F#5/.5 A5/.5 D6/.5 A5/.5 F#5/1 D5/1 | E5/.5 G#5/.5 B5/1 E6/1 B5/1 |"
                "D6/1 B5/.5 F#5/.5 D5/1 F#5/1 | E6/1 B5/.5 G#5/.5 E5/1 G#5/1 | A5/.5 F#5/.5 A5/.5 D6/.5 A5/1 F#5/1 | G#5/1 B5/1 C#6/1 r/1")),
        double=("lead", 0.34, -12), bass=[(i / 2, 0.35, 12 if i % 2 else 0) for i in range(8)],
        comps=[("synth", [(i * 0.75, 0.2) for i in range(5)], 0.13, -0.5, 66), ("strings", [(0, 3.8)], 0.10, 0.4, 62)], pad=("strings", 0.07),
        drums=(FOUR, {**FOUR, "clap": ("....x.......x...", 0.4)}, FOUR), lead={**LEAD, "clap": ("....x..x....x.xx", 0.7)}, final=FINAL),
    # Désert et bazar : mode de ré à seconde augmentée.
    "oasis": dict(
        tempo=120,
        chords=("D D Eb D Gm Cm Eb D", "Gm F Eb D Gm F Cm D", "Cm D Cm D Eb Cm Eb D"),
        tunes=(("pluck", 0.75, "D5/.5 Eb5/.25 D5/.25 C5/.5 D5/.5 F#5/1 G5/.5 F#5/.5 | A5/1 G5/.5 F#5/.5 Eb5/.5 F#5/.5 D5/1 | G5/.75 Bb5/.75 A5/.5 G5/1 Eb5/1 | F#5/.5 G5/.5 F#5/.5 Eb5/.5 D5/2 |"
                "Bb5/1 A5/.5 G5/.5 D5/1 G5/1 | Eb5/.75 G5/.75 C6/.5 Bb5/.5 A5/.5 G5/1 | G5/.5 F5/.5 G5/.5 Bb5/.5 A5/.5 G5/.5 Eb5/1 | F#5/.5 Eb5/.5 D5/1 A5/1 r/1"),
               ("sax", 0.46, "D5/1.5 G5/.5 Bb5/2 | A5/1 F5/.5 A5/.5 C6/2 | Bb5/1.5 A5/.5 G5/1 Eb5/1 | F#5/1.5 G5/.5 A5/2 |"
                "Bb5/.5 C6/.5 D6/1 Bb5/1 G5/1 | C6/1.5 A5/.5 F5/1 A5/1 | G5/.5 Eb5/.5 C5/1 Eb5/1 G5/1 | A5/2 F#5/1 r/1"),
               ("flute", 0.5, "G5/.25 G5/.25 G5/.5 Eb5/.5 G5/.5 C6/1 G5/1 | A5/.25 A5/.25 A5/.5 F#5/.5 A5/.5 D6/1 A5/1 | Eb6/.5 D6/.5 C6/.5 Bb5/.5 G5/1 Eb5/1 | F#5/.5 G5/.5 A5/.5 Bb5/.5 A5/2 |"
                "G5/.25 G5/.25 G5/.5 Bb5/.5 G5/.5 Eb6/1 Bb5/1 | C6/.5 Bb5/.5 G5/.5 Eb5/.5 C5/2 | Bb5/.5 A5/.5 G5/.5 F5/.5 Eb5/1 G5/1 | F#5/.5 Eb5/.5 D5/2 r/1")),
        double=("flute", 0.36, 0), bass=[(0, 0.9, 0), (1.5, 0.4, 0), (2, 0.4, 7), (3, 0.45, 12), (3.5, 0.4, 7)],
        comps=[("pluck", [(0, 0.3), (0.75, 0.2), (1.5, 0.3), (2.5, 0.3), (3.25, 0.2)], 0.24, -0.45, 57)], pad=("strings", 0.10),
        drums=({"kick": ("x.....x...x.....", 0.9), "tumba": ("x..x..x.x..x..x.", 0.6), "slap": ("....x..x....x.xx", 0.6), "tamb": ("..x...x...x...x.", 0.5)},
               {"kick": ("x.....x...x.....", 0.9), "conga": ("..x.x...x.x..x..", 0.6), "clap": ("....x.......x...", 0.5), "shaker": ("x.oxx.oxx.oxx.ox", 0.5)},
               {"kick": ("x..x..x.x..x..x.", 0.85), "slap": ("..x..x....x..x..", 0.65), "tamb": ("xoxoxoxoxoxoxoxo", 0.35), "clap": ("....x.......x...", 0.5)}),
        lead={**LEAD, "slap": ("x..x..x.x.xx.x.x", 0.7)}, final=FINAL),
    # Cathédrale hantée : grand orgue et guitares en ré mineur.
    "cathedrale": dict(
        tempo=138,
        chords=("Dm Gm C F Bb Gm A A7", "F C Gm Dm Bb F Gm A7", "Dm Dm Gm Gm C F Bb A7"),
        tunes=(("pipes", 0.55, "D5/.5 E5/.5 F5/.5 E5/.5 F5/.5 G5/.5 A5/1 | Bb5/.5 A5/.5 G5/.5 A5/.5 Bb5/1 G5/1 | E5/.5 F5/.5 G5/.5 F5/.5 G5/.5 A5/.5 Bb5/1 | A5/.5 G5/.5 F5/.5 G5/.5 A5/2 |"
                "D6/1 C6/.5 Bb5/.5 A5/.5 G5/.5 F5/1 | G5/.5 A5/.5 Bb5/.5 A5/.5 G5/.5 F5/.5 D5/1 | E5/.5 C#5/.5 E5/.5 A5/.5 G5/.5 F5/.5 E5/1 | C#5/.5 D5/.5 E5/.5 G5/.5 A5/1 r/1"),
               ("brass", 0.5, "A5/2 C6/1 A5/1 | G5/1.5 A5/.5 G5/2 | Bb5/2 D6/1 Bb5/1 | A5/1.5 G5/.5 F5/2 |"
                "D6/1.5 C6/.5 Bb5/1 F5/1 | C6/1.5 Bb5/.5 A5/2 | Bb5/1 A5/.5 G5/.5 D5/1 G5/1 | E5/1 G5/1 A5/1 r/1"),
               ("pipes", 0.5, "D6/.5 A5/.5 F5/.5 A5/.5 D5/.5 F5/.5 A5/.5 D6/.5 | E6/.5 D6/.5 C6/.5 A5/.5 F5/.5 A5/.5 D5/1 | D6/.5 Bb5/.5 G5/.5 Bb5/.5 D5/.5 G5/.5 Bb5/.5 D6/.5 | Eb6/.5 D6/.5 C6/.5 Bb5/.5 A5/.5 Bb5/.5 G5/1 |"
                "E6/.5 C6/.5 G5/.5 C6/.5 E5/.5 G5/.5 C6/.5 E6/.5 | F6/.5 C6/.5 A5/.5 C6/.5 F5/.5 A5/.5 C6/1 | D6/.5 C6/.5 Bb5/.5 A5/.5 G5/.5 F5/.5 E5/.5 D5/.5 | C#5/.5 E5/.5 G5/.5 Bb5/.5 A5/1 r/1")),
        double=("lead", 0.4, -12), bass=[(0, 0.45, 0), (0.5, 0.45, 0), (1, 0.45, 7), (1.5, 0.45, 0), (2, 0.45, 12), (2.5, 0.45, 7), (3, 0.45, 3), (3.5, 0.45, 7)],
        comps=[("pipes", [(0, 3.7)], 0.10, 0.4, 60), ("lead", [(0, 0.3), (0.5, 0.2), (1.5, 0.3), (2.5, 0.3), (3.5, 0.2)], 0.10, -0.5, 52)], pad=("strings", 0.09),
        drums=(ROCK, {"kick": ("x..x..x...x.....", 0.95), "snare": ("....x.......x...", 0.7), "ride": ("x...x.x.x...x.x.", 0.45)}, {**ROCK, "kick": ("x.x...x.x.x...x.", 0.9)}),
        lead={**LEAD, "tom105": ("x..x..x...x.x...", 0.4)}, final=FINAL),
    # Serre carnivore : funk rampant en sol mineur.
    "serre": dict(
        tempo=116,
        chords=("Gm7 Gm7 C7 C7 Eb7 D7 Gm7 D7", "Cm7 F7 Bb6 Gm7 Cm7 A7 D7 D7", "Gm7 C7 Gm7 C7 Eb7 Cm7 D7 D7"),
        tunes=(("sax", 0.5, "G4/.5 Bb4/.5 C5/.5 C#5/.5 D5/1 r/.5 F5/.5 | D5/.5 C5/.5 Bb4/.5 C5/.5 G4/2 | C5/.5 E5/.5 G5/.5 G#5/.5 A5/1 r/.5 Bb5/.5 | A5/.5 G5/.5 E5/.5 G5/.5 C5/2 |"
                "Bb5/1 G5/.5 Eb5/.5 C#5/1 Eb5/1 | D5/.5 F#5/.5 A5/1 C6/.5 A5/.5 F#5/1 | G5/.5 D5/.5 Bb4/.5 D5/.5 G5/1 F5/1 | F#5/.5 r/.5 D5/.5 r/.5 F#4/1 r/1"),
               ("flute", 0.5, "Eb5/1.5 G5/.5 Bb5/2 | A5/1 C6/.5 A5/.5 F5/2 | D5/1.5 F5/.5 G5/1 Bb5/1 | D6/2 Bb5/1 G5/1 |"
                "C6/1.5 Bb5/.5 G5/1 Eb5/1 | C#5/.5 E5/.5 G5/1 A5/1 C#6/1 | D6/1.5 C6/.5 A5/2 | F#5/1 A5/1 C6/1 r/1"),
               ("marimba", 0.85, "G5/.25 r/.25 G5/.5 Bb5/.5 G5/.5 D5/.5 F5/.5 G5/1 | E5/.25 r/.25 E5/.5 G5/.5 E5/.5 C5/.5 D5/.5 E5/1 | Bb5/.5 A5/.5 Ab5/.5 G5/.5 D5/1 Bb4/1 | C5/.5 C#5/.5 D5/.5 Eb5/.5 E5/1 G5/1 |"
                "Bb5/.5 G5/.5 Bb5/.5 C#6/.5 Bb5/1 G5/1 | C6/.5 Bb5/.5 G5/.5 Eb5/.5 C5/1 Eb5/1 | F#5/.5 A5/.5 C6/.5 A5/.5 Eb6/1 D6/1 | C6/.5 A5/.5 F#5/.5 D5/.5 D5/1 r/1")),
        double=("marimba", 0.6, 0), bass=[(0, 0.6, 0), (0.75, 0.2, 0), (1.5, 0.4, 3), (2.25, 0.2, 12), (2.5, 0.4, 7), (3.5, 0.4, 0)],
        comps=[("clavinet", [(0, 0.2), (0.75, 0.15), (1.5, 0.2), (2.25, 0.15), (3.25, 0.15)], 0.22, -0.5, 57), ("marimba", [(0.5, 0.2), (1.25, 0.2), (2.75, 0.2)], 0.14, 0.5, 70)], pad=("organ", 0.08),
        drums=({"kick": ("x..o....x.x.....", 0.95), "snare": ("....x.......x...", 0.65), "ghost": (".o.....o.o.....o", 0.7), "hat": ("x.xxx.x.x.xxx.x.", 0.34)},
               {"kick": ("x.....x...x.....", 0.9), "snare": ("....x.......x...", 0.6), "conga": ("..x..x.x..x..x.x", 0.5), "shaker": ("xoxoxoxoxoxoxoxo", 0.45)},
               {"kick": ("x..x..x.x..x..x.", 0.85), "tumba": ("x..x..x...x.x...", 0.6), "slap": ("....x.......x..x", 0.6), "cowbell": ("x...x...x...x...", 0.16)}),
        lead=LEAD, final=FINAL),
    # Fonderie : riff lourd en mi mineur, enclume.
    "fonderie": dict(
        tempo=152,
        chords=("Em Em G D Em Em C B7", "C D Em Em Am Bm C B7", "Em G A C Em G Am B7"),
        tunes=(("lead", 0.7, "E4/.5 E4/.25 E4/.25 G4/.5 A4/.5 B4/1 A4/.5 G4/.5 | E4/.5 E4/.25 E4/.25 G4/.5 A4/.5 Bb4/.5 A4/.5 G4/1 | B4/.5 D5/.5 G5/1 F#5/.5 D5/.5 B4/1 | A4/.5 D5/.5 F#5/1 E5/.5 D5/.5 A4/1 |"
                "E5/.5 E5/.25 E5/.25 G5/.5 A5/.5 B5/1 A5/.5 G5/.5 | E5/.5 E5/.25 E5/.25 D5/.5 B4/.5 D5/.5 E5/.5 G5/1 | E5/1 G5/.5 E5/.5 C5/1 E5/1 | D#5/.5 F#5/.5 A5/.5 F#5/.5 B5/1 r/1"),
               ("brass", 0.52, "G5/2 E5/1 G5/1 | A5/1.5 F#5/.5 D5/2 | B5/2 G5/1 E5/1 | E5/.5 F#5/.5 G5/.5 A5/.5 B5/2 |"
                "C6/1.5 B5/.5 A5/1 E5/1 | D6/1.5 C#6/.5 B5/2 | C6/1 B5/.5 A5/.5 G5/1 E5/1 | F#5/1 A5/1 B5/1 r/1"),
               ("lead", 0.66, "B5/.5 G5/.5 E5/.5 G5/.5 B5/.5 C6/.5 B5/1 | D6/.5 B5/.5 G5/.5 B5/.5 D6/1 B5/1 | C#6/.5 A5/.5 E5/.5 A5/.5 C#6/.5 D6/.5 E6/1 | E6/.5 C6/.5 G5/.5 C6/.5 E6/2 |"
                "E6/.5 D6/.5 B5/.5 G5/.5 E5/1 G5/1 | D6/.5 B5/.5 G5/.5 D5/.5 B4/1 D5/1 | E5/.5 A5/.5 C6/.5 A5/.5 E6/1 C6/1 | B5/.5 A5/.5 F#5/.5 D#5/.5 B4/1 r/1")),
        double=("brass", 0.34, 0), bass=[(0, 0.45, 0), (0.5, 0.2, 0), (0.75, 0.2, 0), (1, 0.45, 0), (1.5, 0.45, 7), (2, 0.45, 0), (2.5, 0.45, 12), (3, 0.45, 7), (3.5, 0.4, 5)],
        comps=[("lead", [(0, 0.4), (0.5, 0.2), (0.75, 0.2), (1.5, 0.4), (2, 0.4), (3, 0.4), (3.5, 0.3)], 0.13, -0.55, 50), ("lead", [(0, 1.8), (2, 1.8)], 0.08, 0.55, 57)], pad=("strings", 0.07),
        drums=({**ROCK, "anvil": ("....x.......x.x.", 0.5)}, {"kick": ("x..x..x.x..x..x.", 0.95), "snare": ("....x.......x...", 0.75), "ride": ("x.x.x.x.x.x.x.x.", 0.4), "anvil": ("x.......x.......", 0.45)},
               {**FOUR, "anvil": ("..x..x....x..x..", 0.4)}),
        lead={**LEAD, "anvil": ("x..x..x...x.x..x", 0.7)}, final=FINAL),
    # Station abyssale : électro flottante en do dièse mineur.
    "station": dict(
        tempo=124,
        chords=("AM7 B C#m7 C#m7 AM7 B EM7 EM7", "F#m7 B EM7 C#m7 F#m7 B AM7 B", "C#m7 AM7 EM7 B C#m7 AM7 F#m7 B"),
        tunes=(("bell", 0.6, "C#5/1 E5/.5 G#5/1.5 E5/1 | F#5/1.5 D#5/.5 B4/2 | E5/1 G#5/.5 B5/1.5 G#5/1 | C#6/1.5 B5/.5 G#5/2 |"
                "E5/.5 G#5/.5 C#6/1 B5/.5 G#5/.5 E5/1 | D#5/1 F#5/.5 B5/1.5 F#5/1 | G#5/1.5 B5/.5 D#6/2 | B5/1 G#5/1 E5/1 r/1"),
               ("flute", 0.5, "A5/2 C#6/1 A5/1 | F#5/1.5 A5/.5 B5/2 | G#5/1.5 B5/.5 E6/2 | C#6/1 B5/.5 G#5/.5 E5/2 |"
                "E5/.5 F#5/.5 A5/1 C#6/1 E6/1 | D#6/1.5 B5/.5 F#5/2 | C#6/1 E6/1 C#6/1 G#5/1 | F#5/1 B5/1 D#6/1 r/1"),
               ("synth", 0.46, "C#5/.5 E5/.5 G#5/.5 C#6/.5 B5/.5 G#5/.5 E5/1 | C#5/.5 E5/.5 A5/.5 C#6/.5 B5/.5 A5/.5 E5/1 | B4/.5 E5/.5 G#5/.5 B5/.5 E6/.5 B5/.5 G#5/1 | D#5/.5 F#5/.5 B5/.5 D#6/.5 C#6/.5 B5/.5 F#5/1 |"
                "E6/1 C#6/.5 G#5/.5 E5/1 G#5/1 | C#6/1 A5/.5 E5/.5 C#5/1 E5/1 | A5/.5 C#6/.5 E6/.5 C#6/.5 A5/1 F#5/1 | B5/1 D#6/1 F#5/1 r/1")),
        double=("synth", 0.3, 0), bass=[(0, 0.7, 0), (0.75, 0.6, 0), (1.5, 0.45, 12), (2.5, 0.45, 7), (3, 0.45, 0), (3.5, 0.4, 12)],
        comps=[("strings", [(0, 3.9)], 0.12, 0.35, 62), ("keys", [(0, 0.6), (0.75, 0.6), (1.5, 0.9), (3, 0.6)], 0.14, -0.4, 64)], pad=("strings", 0.06),
        drums=({"kick": ("x...x...x...x...", 0.9), "clap": ("....x.......x...", 0.5), "hat": ("..x...x...x...x.", 0.4), "shaker": ("xoxoxoxoxoxoxoxo", 0.35)},
               {"kick": ("x.....x...x.....", 0.9), "snare": ("....x.......x...", 0.5), "ride": ("x.x.x.x.x.x.x.x.", 0.35)}, FOUR),
        lead=LEAD, final=FINAL),
    # Pontons : ska des îles en fa majeur.
    "pontons": dict(
        tempo=140,
        chords=("F Bb C7 F Dm Gm C7 F", "Bb C Am7 Dm Bb C F F7", "Gm C7 F Dm Gm C7 Bb C7"),
        tunes=(("steel", 0.6, "C5/.5 F5/.5 A5/.5 F5/.5 C6/1 A5/1 | Bb5/.5 A5/.5 G5/.5 F5/.5 D5/1 F5/1 | E5/.5 G5/.5 Bb5/.5 G5/.5 C6/1 Bb5/1 | A5/1.5 G5/.5 F5/2 |"
                "D5/.5 F5/.5 A5/.5 F5/.5 D6/1 A5/1 | Bb5/.5 D6/.5 Bb5/.5 G5/.5 D5/1 G5/1 | E5/.5 F5/.5 G5/.5 A5/.5 Bb5/.5 C6/.5 E5/1 | F5/1 A5/.5 C6/.5 F5/1 r/1"),
               ("brass", 0.5, "D5/1 F5/1 Bb5/1.5 A5/.5 | G5/1.5 E5/.5 C5/2 | E5/1 G5/1 C6/1.5 Bb5/.5 | A5/3 r/1 |"
                "Bb5/1 A5/.5 Bb5/.5 D6/2 | C6/1 Bb5/.5 G5/.5 E5/2 | F5/1 A5/1 C6/2 | Eb6/1.5 C6/.5 A5/1 r/1"),
               ("marimba", 0.85, "G5/.5 G5/.5 Bb5/.5 D6/.5 r/.5 Bb5/.5 G5/1 | E5/.5 E5/.5 G5/.5 Bb5/.5 r/.5 G5/.5 E5/1 | F5/.5 F5/.5 A5/.5 C6/.5 r/.5 A5/.5 F5/1 | D5/.5 F5/.5 A5/.5 D6/.5 C6/1 A5/1 |"
                "Bb5/.5 Bb5/.5 D6/.5 F6/.5 r/.5 D6/.5 Bb5/1 | G5/.5 Bb5/.5 C6/.5 E6/.5 D6/.5 C6/.5 Bb5/1 | D6/1 Bb5/.5 F5/.5 D5/1 F5/1 | E5/.5 G5/.5 Bb5/.5 C6/.5 E6/1 r/1")),
        double=("brass", 0.3, 0), bass=[(0, 0.9, 0), (1, 0.9, 3), (2, 0.9, 7), (3, 0.45, 12), (3.5, 0.4, 7)],
        comps=[("organ", OFFBEAT, 0.16, -0.45, 64), ("clavinet", OFFBEAT, 0.16, 0.5, 60)], pad=("strings", 0.06),
        drums=({"kick": ("x.......x.....x.", 0.9), "snare": ("....x.......x...", 0.6), "hat": ("..x...x...x...x.", 0.5), "conga": ("....x..x....x.xx", 0.45)},
               {"kick": ("x...x...x...x...", 0.85), "snare": ("....x.......x..o", 0.55), "cowbell": ("x..x..x...x.x...", 0.16), "shaker": ("x.oxx.oxx.oxx.ox", 0.45)},
               {"kick": ("x.....x.x.....x.", 0.85), "tumba": ("..x..x....x..x..", 0.6), "clap": ("....x.......x...", 0.5), "shaker": ("xoxoxoxoxoxoxoxo", 0.4)}),
        lead={"shaker": ("xoxoxoxoxoxoxoxo", 0.8), "slap": ("..x...x...x..x..", 0.7), "tumba": ("...x..x......xx.", 0.8), "clap": ("....x.......x...", 0.5)}, final=FINAL),
    # Mine de cuivre : cavalcade de cordes pincées en sol majeur.
    "mine": dict(
        tempo=156,
        chords=("G G C G G D7 G D7", "C G D7 G C G A7 D7", "Em C G D7 Em C D7 D7"),
        tunes=(("pluck", 0.8, "G4/.5 A4/.25 B4/.25 D5/.5 B4/.5 G5/.5 E5/.5 D5/1 | B4/.5 D5/.5 E5/.5 D5/.5 B4/.5 A4/.5 G4/1 | C5/.5 D5/.25 E5/.25 G5/.5 E5/.5 C6/.5 A5/.5 G5/1 | B4/.5 D5/.5 G5/.5 F#5/.5 E5/.5 D5/.5 B4/1 |"
                "G4/.5 A4/.25 B4/.25 D5/.5 B4/.5 G5/.5 A5/.5 B5/1 | A5/.5 F#5/.5 D5/.5 F#5/.5 A5/.5 C6/.5 A5/1 | B5/.5 A5/.5 G5/.5 E5/.5 D5/.5 B4/.5 G4/1 | A4/.5 B4/.5 C5/.5 C#5/.5 D5/1 r/1"),
               ("accordion", 0.5, "E5/1.5 G5/.5 C6/2 | B5/1 G5/.5 B5/.5 D6/2 | C6/1.5 A5/.5 F#5/1 A5/1 | B5/1.5 A5/.5 G5/2 |"
                "E6/1 C6/.5 G5/.5 E5/1 G5/1 | D6/1 B5/.5 G5/.5 D5/2 | C#5/.5 E5/.5 G5/.5 A5/.5 C#6/1 E6/1 | D6/1.5 C6/.5 A5/1 r/1"),
               ("pluck", 0.8, "E5/.5 G5/.5 B5/.5 G5/.5 E6/.5 B5/.5 G5/1 | E5/.5 G5/.5 C6/.5 G5/.5 E6/.5 C6/.5 G5/1 | D5/.5 G5/.5 B5/.5 G5/.5 D6/.5 B5/.5 G5/1 | F#5/.5 A5/.5 C6/.5 A5/.5 D6/1 A5/1 |"
                "B5/.5 B5/.5 r/.5 G5/.5 E5/.5 G5/.5 B5/1 | C6/.5 C6/.5 r/.5 G5/.5 E5/.5 G5/.5 C6/1 | A5/.5 C6/.5 A5/.5 F#5/.5 D5/.5 F#5/.5 A5/1 | D6/.5 C6/.5 B5/.5 A5/.5 F#5/1 r/1")),
        double=("accordion", 0.34, 0), bass=[(0, 0.8, 0), (1, 0.4, 0), (2, 0.8, 7), (3, 0.4, 7), (3.5, 0.4, 5)],
        comps=[("pluck", OFFBEAT, 0.26, -0.5, 62), ("pluck", [(i / 4, 0.2) for i in (1, 3, 5, 7, 9, 11, 13, 15)], 0.10, 0.5, 69)], pad=("strings", 0.08),
        drums=({"kick": ("x.......x.......", 0.95), "snare": ("..o.x.o...o.x.oo", 0.55), "hat": ("..x...x...x...x.", 0.4), "anvil": ("............x...", 0.3)},
               {"kick": ("x...x...x...x...", 0.9), "snare": ("..x...x...x...xo", 0.5), "tamb": ("..x...x...x...x.", 0.4)},
               {"kick": ("x.......x..x....", 0.95), "snare": ("....x.......x...", 0.65), "clap": ("....x.......x...", 0.5), "tamb": ("x.o.x.o.x.o.x.o.", 0.4)}),
        lead={**LEAD, "anvil": ("x.....x...x.....", 0.6)}, final=FINAL),
    # Postes du ciel : flûte et cordes, mi bémol majeur, rebondi.
    "courrier": dict(
        tempo=134,
        chords=("EbM7 Cm7 Fm7 Bb7 EbM7 Cm7 Ab Bb7", "AbM7 Bb7 Gm7 Cm7 Fm7 Bb7 Eb6 Eb7", "Cm7 Gm7 Ab Eb Fm7 Gm7 Ab Bb7"),
        tunes=(("flute", 0.55, "G5/1 Bb5/.5 Eb6/1 D6/.5 Bb5/1 | C6/1 G5/.5 Eb5/.5 G5/2 | Ab5/1 C6/.5 F6/1 Eb6/.5 C6/1 | D6/1 Bb5/.5 Ab5/.5 F5/2 |"
                "G5/.5 Bb5/.5 Eb6/.5 G6/.5 F6/1 Eb6/1 | D6/.5 Eb6/.5 D6/.5 C6/.5 G5/2 | C6/.5 Eb6/.5 C6/.5 Ab5/.5 Eb5/1 Ab5/1 | Bb5/1 D6/.5 F6/.5 Bb5/1 r/1"),
               ("brass", 0.48, "C6/2 Eb6/1 C6/1 | D6/1.5 C6/.5 Bb5/2 | Bb5/1.5 D6/.5 F6/2 | Eb6/1 D6/.5 C6/.5 G5/2 |"
                "Ab5/1 C6/1 F5/1 Ab5/1 | Bb5/1.5 Ab5/.5 F5/1 D5/1 | G5/1 Bb5/1 C6/1 Eb6/1 | C#6/3 r/1"),
               ("bell", 0.6, "Eb5/.5 G5/.5 C6/.5 G5/.5 Eb6/1 C6/1 | D5/.5 G5/.5 Bb5/.5 G5/.5 D6/1 Bb5/1 | C5/.5 Eb5/.5 Ab5/.5 Eb5/.5 C6/1 Ab5/1 | Bb5/.5 G5/.5 Bb5/.5 Eb6/.5 G5/2 |"
                "F5/.5 Ab5/.5 C6/.5 Ab5/.5 F6/1 C6/1 | G5/.5 Bb5/.5 D6/.5 Bb5/.5 F6/1 D6/1 | Eb6/.5 C6/.5 Ab5/.5 C6/.5 Eb6/1 F6/1 | D6/.5 Bb5/.5 F5/.5 Ab5/.5 Bb5/1 r/1")),
        double=("brass", 0.32, -12), bass=[(0, 0.9, 0), (1, 0.45, 7), (1.5, 0.4, 12), (2, 0.9, 7), (3, 0.45, 3), (3.5, 0.4, 0)],
        comps=[("strings", [(0, 0.35), (0.75, 0.3), (1.5, 0.35), (2.5, 0.35), (3.25, 0.3)], 0.14, -0.4, 67), ("keys", OFFBEAT, 0.15, 0.45, 60)], pad=("strings", 0.09),
        drums=({"kick": ("x.....x.x.......", 0.9), "snare": ("....x.......x.oo", 0.55), "hat": ("x.xxx.xxx.xxx.xx", 0.3), "tamb": ("....x.......x...", 0.4)},
               {"kick": ("x..x..x...x.....", 0.9), "snare": ("....x.......x...", 0.55), "ride": ("x...x.x.x...x.x.", 0.42)},
               {"kick": ("x...x...x...x...", 0.85), "clap": ("....x.......x...", 0.5), "hat": ("..x...x...x...x.", 0.42), "shaker": ("xoxoxoxoxoxoxoxo", 0.35)}),
        lead=LEAD, final=FINAL),
    # Port aux cerisiers : flûte, cordes pincées et grands tambours, gamme de cinq notes sur la.
    "cerisiers": dict(
        tempo=128,
        chords=("Am F G Am Am F G Em", "F G Em Am F G C C", "Dm7 Em7 F G Dm7 Em7 F E7"),
        tunes=(("flute", 0.58, "A5/1 C6/.5 D6/.5 E6/1 D6/.5 C6/.5 | A5/1.5 G5/.5 E5/2 | D5/.5 E5/.5 G5/1 A5/.5 G5/.5 D5/1 | E5/3 r/1 |"
                "A5/1 C6/.5 D6/.5 E6/1 G6/1 | E6/.5 D6/.5 C6/.5 A5/.5 C6/2 | D6/.5 C6/.5 A5/.5 G5/.5 A5/.5 C6/.5 D6/1 | B5/1 G5/1 E5/1 r/1"),
               ("lead", 0.6, "C6/2 A5/1 C6/1 | D6/1.5 C6/.5 B5/2 | G5/1.5 A5/.5 B5/1 G5/1 | A5/1 C6/1 E6/2 |"
                "F6/1.5 E6/.5 C6/1 A5/1 | D6/1.5 E6/.5 D6/1 B5/1 | C6/1 G5/.5 C6/.5 E6/2 | D6/.5 C6/.5 A5/.5 G5/.5 C6/1 r/1"),
               ("pluck", 0.8, "D5/.5 F5/.5 A5/.5 C6/.5 A5/.5 F5/.5 D5/1 | E5/.5 G5/.5 B5/.5 D6/.5 B5/.5 G5/.5 E5/1 | C6/.25 C6/.25 C6/.5 A5/.5 C6/.5 E6/1 C6/1 | D6/.25 D6/.25 D6/.5 B5/.5 D6/.5 G6/1 D6/1 |"
                "F6/.5 D6/.5 A5/.5 F5/.5 A5/1 D6/1 | E6/.5 B5/.5 G5/.5 E5/.5 G5/1 B5/1 | A5/.5 C6/.5 A5/.5 F5/.5 C6/1 E6/1 | D6/.5 B5/.5 G#5/.5 E5/.5 E5/1 r/1")),
        double=("pluck", 0.6, 0), bass=[(0, 0.9, 0), (1.5, 0.45, 7), (2, 0.45, 12), (2.5, 0.45, 7), (3.5, 0.4, 0)],
        comps=[("pluck", [(0, 0.4), (0.5, 0.3), (1.5, 0.3), (2, 0.3), (3, 0.4)], 0.24, 0.5, 69), ("strings", [(0, 3.8)], 0.09, -0.4, 60)], pad=("strings", 0.07),
        drums=({"kick": ("x.....x.x.......", 0.9), "tom105": ("x..x..x...x.x...", 0.42), "snare": ("....x.......x...", 0.5), "hat": ("..x...x...x...x.", 0.38)},
               {**ROCK, "ride": ("x...x...x...x...", 0.35)},
               {"kick": ("x...x...x...x...", 0.85), "tom150": ("..x..x....x..x.x", 0.4), "clap": ("....x.......x...", 0.45), "shaker": ("xoxoxoxoxoxoxoxo", 0.35)}),
        lead={**LEAD, "tom105": ("x..x..x.x..x.xx.", 0.6), "tom210": ("....x..x....x..x", 0.4)}, final=FINAL),
    # Port pirate : chant de marins en do mineur, accordéon.
    "pirates": dict(
        tempo=146,
        chords=("Cm Cm Bb Bb Cm Ab G7 Cm", "Eb Bb Cm Gm Ab Eb G7 G7", "Fm Cm G7 Cm Fm Cm D7 G7"),
        tunes=(("accordion", 0.58, "G4/.75 C5/.25 C5/.5 D5/.5 Eb5/.75 D5/.25 C5/1 | G5/.75 F5/.25 Eb5/.5 D5/.5 C5/1 G4/1 | F4/.75 Bb4/.25 Bb4/.5 C5/.5 D5/.75 C5/.25 Bb4/1 | F5/.75 Eb5/.25 D5/.5 C5/.5 Bb4/1 F5/1 |"
                "G5/.75 G5/.25 G5/.5 F5/.5 Eb5/.75 F5/.25 G5/1 | C6/.75 Bb5/.25 Ab5/.5 G5/.5 Ab5/1 Eb5/1 | D5/.75 F5/.25 B5/.5 Ab5/.5 G5/.75 F5/.25 D5/1 | Eb5/.5 D5/.5 C5/1 G4/1 r/1"),
               ("brass", 0.52, "G5/1.5 Ab5/.5 Bb5/2 | F5/1.5 G5/.5 D5/2 | Eb5/1 G5/1 C6/2 | Bb5/1.5 A5/.5 G5/2 |"
                "C6/1.5 Bb5/.5 Ab5/1 C6/1 | Bb5/1.5 Ab5/.5 G5/1 Eb5/1 | D5/1 F5/1 G5/1 B5/1 | D6/2 B5/1 r/1"),
               ("flute", 0.55, "Ab5/.75 G5/.25 F5/.5 Ab5/.5 C6/1 Ab5/1 | G5/.75 F5/.25 Eb5/.5 G5/.5 C6/1 G5/1 | F5/.75 Eb5/.25 D5/.5 F5/.5 B5/1 F5/1 | Eb5/.5 F5/.5 G5/.5 C6/.5 G5/2 |"
                "C6/.75 C6/.25 C6/.5 Ab5/.5 F5/1 Ab5/1 | Eb6/.75 D6/.25 C6/.5 G5/.5 Eb5/1 G5/1 | F#5/.5 A5/.5 C6/.5 A5/.5 D6/1 C6/1 | B5/.75 G5/.25 F5/.5 D5/.5 G5/1 r/1")),
        double=("brass", 0.36, 0), bass=[(0, 0.8, 0), (1, 0.4, 7), (2, 0.8, 0), (3, 0.4, 7), (3.5, 0.4, 12)],
        comps=[("accordion", [(1, 0.35), (3, 0.35)], 0.13, -0.45, 62), ("pluck", [(0.5, 0.2), (1.5, 0.2), (2.5, 0.2), (3.5, 0.2)], 0.22, 0.5, 60)], pad=("strings", 0.09),
        drums=({"kick": ("x...x...x...x...", 0.9), "snare": ("....x..o....x.oo", 0.6), "clap": ("....x.......x...", 0.45), "tamb": ("..x...x...x...x.", 0.4)},
               {"kick": ("x..x..x.x..x..x.", 0.9), "snare": ("....x.......x...", 0.65), "ride": ("x...x.x.x...x.x.", 0.4)},
               {"kick": ("x...x...x...x...", 0.9), "tom105": ("..x...x...x...xx", 0.4), "clap": ("....x.......x...", 0.55), "tamb": ("x.o.x.o.x.o.x.o.", 0.4)}),
        lead={**LEAD, "tom150": ("x..x..x...x.x...", 0.4)}, final=FINAL),
    # Palais de glace : cloches et cordes en mi majeur, grelots.
    "glace": dict(
        tempo=136,
        chords=("E C#m A B E C#m F#m7 B7", "A B G#m7 C#m A B E E7", "C#m G#m A E F#m7 G#m7 A B7"),
        tunes=(("bell", 0.62, "B5/.5 E6/.5 B5/.5 G#5/.5 E5/1 G#5/1 | E6/.5 C#6/.5 G#5/.5 C#6/.5 E6/2 | C#6/.5 E6/.5 C#6/.5 A5/.5 E5/1 A5/1 | B5/.5 D#6/.5 F#6/.5 D#6/.5 B5/2 |"
                "G#6/.5 F#6/.5 E6/.5 B5/.5 G#5/1 B5/1 | C#6/.5 E6/.5 G#6/.5 E6/.5 C#6/1 G#5/1 | A5/.5 C#6/.5 E6/.5 C#6/.5 F#6/1 E6/1 | D#6/.5 B5/.5 A5/.5 F#5/.5 B5/1 r/1"),
               ("brass", 0.46, "C#6/2 E6/1 C#6/1 | D#6/1.5 C#6/.5 B5/2 | B5/1 D#6/1 F#6/2 | E6/1.5 D#6/.5 C#6/2 |"
                "A5/1 C#6/1 E6/1 A5/1 | B5/1.5 C#6/.5 D#6/1 F#6/1 | E6/2 B5/1 G#5/1 | D6/2 B5/1 r/1"),
               ("flute", 0.55, "G#5/1.5 C#6/.5 E6/1 D#6/1 | B5/1.5 G#5/.5 D#5/2 | E5/1 A5/.5 C#6/.5 E6/1 C#6/1 | B5/3 r/1 |"
                "A5/1.5 C#6/.5 E6/1 F#6/1 | D#6/1.5 B5/.5 G#5/2 | C#6/.5 E6/.5 C#6/.5 A5/.5 E5/1 A5/1 | B5/1 D#6/1 F#6/1 r/1")),
        double=("strings", 0.36, -12), bass=[(0, 0.45, 0), (0.5, 0.45, 12), (1.5, 0.45, 12), (2, 0.45, 7), (2.5, 0.45, 12), (3.5, 0.4, 7)],
        comps=[("bell", [(i / 2, 0.3) for i in (1, 3, 5, 7)], 0.12, 0.5, 76), ("strings", [(0, 3.8)], 0.11, -0.35, 62)], pad=("strings", 0.06),
        drums=({"kick": ("x.....x.x.......", 0.9), "snare": ("....x.......x...", 0.55), "tamb": ("x.o.x.o.x.o.x.o.", 0.5), "hat": ("..x...x...x...x.", 0.35)},
               {"kick": ("x...x...x...x...", 0.9), "snare": ("....x.......x...", 0.6), "ride": ("x.x.x.x.x.x.x.x.", 0.35), "tamb": ("..x...x...x...x.", 0.4)},
               {"kick": ("x.....x...x.....", 0.9), "clap": ("....x.......x...", 0.5), "tamb": ("xoxoxoxoxoxoxoxo", 0.4)}),
        lead=LEAD, final=FINAL),
}


def arrange(title):
    """Fonction d'écriture d'un morceau de SCORES, au format attendu par make_music.SONGS."""
    score = SCORES[title]

    def write(song, layer):
        if layer:
            song.beat(0, 32, score["lead"], PANS)
            return
        a, b, c = score["chords"]
        first, bridge, third = score["tunes"]
        for bar, (instrument, level, text) in ((0, first), (8, bridge), (16, first), (24, third)):
            song.melody(instrument, bar, text, level, 0.1 if bar % 16 else -0.08, 0.26)
        instrument, level, transpose = score["double"]
        song.melody(instrument, 16, first[2], level, 0.3, 0.26, transpose)
        for bar, chords in ((0, a), (8, b), (16, a), (24, c)):
            song.bassline(bar, chords, score["bass"], 0.62)
            for name, rhythm, volume, pan, center in score["comps"]:
                song.comp(name, bar, chords, rhythm, volume, pan, center)
        for bar, chords in ((8, b), (24, c)):
            song.comp(score["pad"][0], bar, chords, [(0, 3.7)], score["pad"][1], 0.3, 67, 0.4)
        main, middle, last = score["drums"]
        for bar, patterns in ((0, main), (8, middle), (16, main), (24, last)):
            song.beat(bar, 8, patterns, PANS)
            song.hit("crash", bar * 4, 0.4, -0.25)
            song.fill(bar + 7)
        if song.final:
            song.beat(0, 32, score["final"], PANS)

    return write
