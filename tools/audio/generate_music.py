"""The score: a small jazz band on a late heist. D minor for the job, F major when there is money.
Deterministic; no recordings.

Usage: python tools/audio/generate_music.py [name ...]
Writes to assets/audio/music/ (stereo Ogg Vorbis, each repeats without a seam):
  match_base, match_lead, match_heat  three layers of one 32-bar tune, mixed live by feedback.gd
  rush      the last call        payday    the payday show
  menu      the front page       results   the Gazette
  city      the town at night, under everything"""
import sys

import numpy as np
import soundfile as sf

import band as b

OUT = b.ASSETS / "music"
CLUB = b.room(1.5, dark=3800, seed=5)
PLATE = b.room(2.6, dark=5200, early=0.02, seed=9)
ALLEY = b.room(3.4, dark=3200, early=0.03, seed=13)

# Name: (bass note, the hand's notes without the root, notes to walk on).
CHORDS = {
    "Dm6": (38, (53, 57, 59, 64), (38, 41, 45, 47)), "Dm9": (38, (53, 57, 60, 64), (38, 41, 45, 48)),
    "Gm9": (43, (58, 62, 65, 69), (43, 46, 50, 41)), "Bb7": (34, (56, 60, 62, 67), (34, 38, 41, 44)),
    "A7b9": (33, (55, 61, 65, 70), (33, 37, 40, 43)), "C13": (36, (58, 62, 64, 69), (36, 40, 43, 46)),
    "Fmaj9": (41, (57, 60, 64, 67), (41, 45, 48, 40)), "Bbmaj": (34, (57, 62, 64, 69), (34, 38, 41, 45)),
    "Em7b5": (40, (55, 58, 62, 64), (40, 43, 46, 38)), "F6": (41, (57, 60, 62, 67), (41, 45, 48, 50)),
    "D7": (38, (54, 60, 64, 69), (38, 42, 45, 48)), "Gm7": (43, (58, 62, 65, 69), (43, 46, 50, 41)),
    "F7": (41, (57, 60, 63, 67), (41, 45, 48, 39)), "Bo": (35, (56, 59, 62, 65), (35, 38, 41, 44)),
    "E7": (40, (56, 59, 62, 65), (40, 44, 47, 38)), "Am7": (45, (55, 60, 64, 67), (45, 48, 40, 43)),
}


class Tune:
    """A looping stretch of music. Beats are counted from its start; off-beats swing."""

    def __init__(self, bpm: float, bars: int, swing: float, seed: int) -> None:
        self.beat = 60.0 / bpm
        self.bars = bars
        self.swing = swing
        self.rng = np.random.default_rng(seed)
        self.length = int(bars * 4 * self.beat * b.RATE)
        self.parts: dict[str, np.ndarray] = {}

    def seconds(self, beats: float) -> float:
        return beats * self.beat

    def put(self, part: str, beat: float, wave: np.ndarray, gain: float = 1.0, side: float = 0.0, loose: float = 0.006) -> None:
        whole, rest = divmod(beat, 1.0)
        rest = rest * 2 * self.swing if rest <= 0.5 else self.swing + (rest - 0.5) * 2 * (1 - self.swing)
        at = int(((whole + rest) * self.beat + self.rng.normal(0, loose)) * b.RATE)
        if wave.ndim == 1:
            wave = b.pan(wave, side)
        track = self.parts.setdefault(part, np.zeros((self.length, 2)))
        np.add.at(track, (at + np.arange(len(wave))) % self.length, wave * gain)

    def touch(self, value: float = 1.0) -> float:
        return value * self.rng.uniform(0.82, 1.08)

    def mix(self, rooms: dict[str, tuple]) -> np.ndarray:
        """rooms: part -> (place, how much of it, loudness)."""
        out = np.zeros((self.length, 2))
        for part, (place, amount, gain) in rooms.items():
            out += b.within(self.parts[part], place, amount, loop=True) * gain
        return out


def write(name: str, wave: np.ndarray, gain: float) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    wave = np.tanh(wave * gain * 1.1) / 1.1
    path = OUT / f"{name}.ogg"
    with sf.SoundFile(path, "w", b.RATE, 2, format="OGG", subtype="VORBIS") as file:
        for start in range(0, len(wave), 8192):
            file.write(wave[start:start + 8192])
    print(f"{name:12s} {len(wave) / b.RATE:5.1f} s  peak {np.max(np.abs(wave)):.2f}  rms {20 * np.log10(np.std(wave)):.1f} dB  {path.stat().st_size // 1024} KB")


def loud(wave: np.ndarray, rms_db: float = -20.0) -> float:
    """The gain that brings a mix to a given average level."""
    return 10 ** (rms_db / 20) / np.std(wave)


# --- players ---

def walk(tune: Tune, part: str, bar: int, chord: str, following: str, beats=(0, 1, 2, 3)) -> None:
    root, _, steps = CHORDS[chord]
    goal = CHORDS[following][0]
    for beat in beats:
        note = root if beat == beats[0] else steps[(beat + bar) % 4]
        if beat == 3:
            note = goal + (1 if (bar % 2 == 0) else -1)
        while note < 31:
            note += 12
        tune.put(part, bar * 4 + beat, b.bass(note, tune.seconds(0.9), tune.rng, tune.touch(0.7)), tune.touch(0.9), 0.0, 0.004)


def creep(tune: Tune, part: str, bar: int, chord: str, following: str) -> None:
    """The sneaking bass line: lots of air, and a chromatic step into the next bar."""
    root, _, steps = CHORDS[chord]
    goal = CHORDS[following][0]
    line = [(0, root, 1.2), (1.5, root, 0.35), (2, steps[2], 0.9), (3.5, goal - 1 if bar % 2 else goal + 1, 0.4)] if bar % 2 == 0 \
        else [(0, root, 0.8), (1, steps[1], 0.4), (1.5, steps[2], 0.45), (2.5, steps[3], 0.8), (3.5, goal - 1, 0.4)]
    for beat, note, long in line:
        while note < 31:
            note += 12
        tune.put(part, bar * 4 + beat, b.bass(note, tune.seconds(long), tune.rng, tune.touch(0.75)), tune.touch(0.95), 0.0, 0.004)


def brushes(tune: Tune, part: str, bar: int, busy: float = 0.5) -> None:
    rng = tune.rng
    for beat in range(4):
        tune.put(part, bar * 4 + beat, b.swirl(rng, tune.seconds(0.95)), 0.7, -0.15)
        if beat % 2:
            tune.put(part, bar * 4 + beat, b.brush(rng, hard=0.7), tune.touch(0.6), 0.1)
            tune.put(part, bar * 4 + beat, b.hat(rng, 0.5), 0.45, 0.35)
        elif rng.random() < busy:
            tune.put(part, bar * 4 + beat + 0.5, b.brush(rng, 0.12, 0.35), tune.touch(0.4), 0.1)
    tune.put(part, bar * 4, b.kick(0.4), 0.5)
    if rng.random() < busy:
        tune.put(part, bar * 4 + 2.5, b.kick(0.3), 0.4)


def cymbal(tune: Tune, part: str, bar: int, gain: float = 0.5) -> None:
    for beat in (0, 1, 1.5, 2, 3, 3.5):
        tune.put(part, bar * 4 + beat, b.ride(tune.rng, 1.2, 0.6 if beat == int(beat) else 0.35), tune.touch(gain), 0.4)


def comp(tune: Tune, part: str, bar: int, chord: str, hits, instrument: str = "epiano", gain: float = 0.34) -> None:
    for beat, long in hits:
        for index, note in enumerate(CHORDS[chord][1]):
            wave = b.epiano(note, tune.seconds(long), tune.touch(0.55)) if instrument == "epiano" \
                else b.piano(note, tune.seconds(long), tune.rng, 0.45)
            tune.put(part, bar * 4 + beat + index * 0.012, wave, tune.touch(gain), -0.35 + index * 0.12, 0.004)


def sing(tune: Tune, part: str, start_bar: int, phrases, play, gain: float, side: float = 0.0) -> None:
    for index, phrase in enumerate(phrases):
        for beat, note, long in phrase:
            tune.put(part, (start_bar + index) * 4 + beat, play(note, tune.seconds(long)), tune.touch(gain), side, 0.009)


# --- the match: 32 bars, A A B A ---

A = ["Dm6", "Dm6", "Gm9", "Gm9", "Dm6", "Bb7", "A7b9", "Dm6"]
B = ["Gm9", "C13", "Fmaj9", "Bbmaj", "Em7b5", "A7b9", "Dm9", "A7b9"]
THEME = [
    [(0.5, 62, 0.5), (1, 64, 0.5), (1.5, 65, 1.4), (3, 64, 0.9)], [(0, 61, 1.4), (1.5, 62, 2.2)],
    [(0.5, 65, 0.5), (1, 67, 0.5), (1.5, 70, 1.4), (3, 69, 0.9)], [(0, 67, 1.3), (1.5, 65, 0.5), (2, 62, 1.8)],
    [(0.5, 62, 0.5), (1, 64, 0.5), (1.5, 65, 1.4), (3, 69, 0.9)], [(0, 68, 1.4), (1.5, 67, 0.5), (2, 65, 1.8)],
    [(0, 64, 0.9), (1, 67, 0.9), (2, 70, 0.9), (3, 69, 0.9)], [(0, 62, 3.2)],
]
BRIDGE = [
    [(0, 74, 1.4), (1.5, 70, 1.3), (3, 69, 0.9)], [(0, 69, 1.8), (2, 64, 1.8)],
    [(0, 72, 1.4), (1.5, 69, 1.3), (3, 67, 0.9)], [(0, 69, 1.8), (2, 65, 1.8)],
    [(0, 70, 1.4), (1.5, 67, 1.3), (3, 65, 0.9)], [(0, 67, 0.9), (1, 64, 0.9), (2, 61, 1.8)],
    [(0.5, 62, 0.5), (1, 65, 0.5), (1.5, 69, 2.2)], [(0, 70, 0.9), (1, 69, 0.9), (2, 67, 0.9), (3, 64, 0.9)],
]
ANSWER = [
    [], [(2, 81, 0.5), (2.5, 77, 0.5), (3, 76, 1)], [], [(2.5, 77, 0.5), (3, 74, 1)],
    [], [(2, 80, 0.5), (2.5, 79, 0.5), (3, 77, 1)], [], [(1, 69, 0.5), (1.5, 74, 0.5), (2, 76, 2)],
]


def match() -> None:
    tune = Tune(108, 32, 0.60, 21)
    rng = tune.rng
    chords = A + A + B + A
    low = [(57, 62), (58, 62), (58, 65), (57, 62)]
    for bar, chord in enumerate(chords):
        following = chords[(bar + 1) % 32]
        bridge = 16 <= bar < 24
        (walk if bridge else creep)(tune, "bass", bar, chord, following)
        brushes(tune, "drums", bar, 0.7 if bridge else 0.45)
        comp(tune, "keys", bar, chord, [(0, 1.1), (1.5, 0.4)] if bar % 2 == 0 else [(2.5, 1.2)] if not bridge else [(0.5, 0.4), (2, 1.2)])
        if bar % 4 == 3:
            tune.put("drums", bar * 4 + 3.5, b.rim(rng), 0.5, 0.3)
        # The layer for when somebody is being robbed: toms, shaker, short strings.
        root = CHORDS[chord][0] + (12 if CHORDS[chord][0] < 36 else 0)
        for eighth in range(8):
            beat = bar * 4 + eighth * 0.5
            tune.put("heat_drums", beat, b.shaker(rng, 0.6 if eighth % 2 else 0.35), 0.8, 0.45)
            if eighth in (0, 3, 6):
                tune.put("heat_drums", beat, b.tom(38 if eighth else 33, rng, 0.8), tune.touch(0.9), -0.2 if eighth else 0)
            pick = (root + 24, root + 24, CHORDS[chord][1][0] + 12, root + 24, CHORDS[chord][1][1] + 12,
                    root + 24, CHORDS[chord][1][0] + 12, root + 23)[eighth]
            tune.put("heat_bows", beat, b.bows(pick, tune.seconds(0.38), rng, attack=0.018, bright=2600), tune.touch(0.55 if eighth % 3 else 0.8))
        cymbal(tune, "heat_drums", bar, 0.4)
        if bar % 8 in (5, 6):
            for note in (low[bar % 4][0] + 12, low[bar % 4][1] + 12):
                tune.put("heat_bows", bar * 4 + 1.5, b.brass(note, tune.seconds(0.4), rng, push=0.9), 0.9, 0.2)
    strum = lambda note, long: b.guitar(note, long + 0.5, rng)
    bars_of_metal = lambda note, long: b.vibes(note, long, 0.5)
    sing(tune, "guitar", 0, THEME, strum, 0.85, 0.25)
    sing(tune, "guitar", 8, THEME, strum, 0.85, 0.25)
    sing(tune, "vibes", 8, ANSWER, bars_of_metal, 0.42, -0.4)
    sing(tune, "vibes", 16, BRIDGE, bars_of_metal, 0.62, -0.3)
    sing(tune, "guitar", 24, THEME, strum, 0.85, 0.25)
    sing(tune, "vibes", 24, ANSWER, bars_of_metal, 0.42, -0.4)
    base = tune.mix({"bass": (CLUB, 0.06, 0.85), "drums": (CLUB, 0.16, 1.0), "keys": (CLUB, 0.2, 1.0)})
    lead = tune.mix({"guitar": (PLATE, 0.3, 0.9), "vibes": (PLATE, 0.35, 0.8)})
    heat = tune.mix({"heat_drums": (CLUB, 0.2, 0.75), "heat_bows": (PLATE, 0.2, 0.8)})
    gain = loud(base, -20.5)
    write("match_base", base, gain)
    write("match_lead", lead, loud(lead, -23.5))
    write("match_heat", heat, loud(heat, -22.5))


def rush() -> None:
    tune = Tune(164, 20, 0.5, 33)
    rng = tune.rng
    chords = ["Dm6", "Dm6", "Bb7", "A7b9"] * 5
    for bar, chord in enumerate(chords):
        root, hand, steps = CHORDS[chord]
        low = root if root >= 33 else root + 12
        rise = bar / 20
        for eighth in range(8):
            beat = bar * 4 + eighth * 0.5
            note = (low, low, low + 12, low, steps[3] if steps[3] > 31 else steps[3] + 12, low, low + 12, low + (1 if bar % 2 else -1))[eighth]
            tune.put("bass", beat, b.bass(note, tune.seconds(0.42), rng, 0.95), tune.touch(0.8), 0, 0.002)
            tune.put("drums", beat, b.ride(rng, 0.7, 0.7 if eighth % 2 == 0 else 0.4), tune.touch(0.5), 0.4, 0.003)
            climb = (0, 1, 2, 3, 2, 1, 2, 3)[eighth]
            tune.put("bows", beat, b.bows(hand[climb] + 12, tune.seconds(0.36), rng, attack=0.012, bright=3200), tune.touch(0.6 + 0.3 * rise), 0, 0.003)
            if eighth % 2 == 0:
                tune.put("drums", beat, b.kick(0.8, 0.25), 0.8, 0, 0.002)
                tune.put("drums", beat, b.rim(rng), 0.45, 0.5, 0.001)
            if eighth in (3, 6, 7) or (bar % 4 == 3 and eighth > 3):
                tune.put("drums", beat, b.tom(45 - eighth, rng, 0.8), tune.touch(0.8), -0.3, 0.003)
        for beat in (1, 3):
            tune.put("drums", bar * 4 + beat, b.brush(rng, 0.25, 0.95), 0.9, 0.1, 0.003)
        for beat, long in ([(0, 0.3), (1.5, 0.3)] if bar % 2 == 0 else [(0.5, 0.3), (2.5, 1.2)]):
            for index, note in enumerate(hand):
                tune.put("brass", bar * 4 + beat, b.brass(note, tune.seconds(long), rng, push=0.95), 0.75, -0.5 + index * 0.33, 0.005)
    out = tune.mix({"bass": (CLUB, 0.05, 0.6), "drums": (CLUB, 0.16, 0.8), "bows": (PLATE, 0.2, 0.75), "brass": (CLUB, 0.25, 1.1)})
    write("rush", out, loud(out, -18.5))


def payday() -> None:
    tune = Tune(132, 8, 0.64, 44)
    rng = tune.rng
    halves = [("F6", "F6"), ("D7", "D7"), ("Gm7", "Gm7"), ("C13", "C13"), ("F6", "F7"), ("Bbmaj", "Bo"), ("F6", "C13"), ("F6", "C13")]
    shout = [
        [(0, 72, 0.4), (0.5, 72, 0.3), (1.5, 74, 0.4), (2.5, 77, 1.3)], [(1.5, 78, 0.4), (2.5, 76, 0.4), (3, 72, 0.8)],
        [(0, 74, 0.4), (0.5, 74, 0.3), (1.5, 77, 0.4), (2.5, 81, 1.3)], [(0.5, 79, 0.4), (1.5, 76, 0.4), (2.5, 74, 1.2)],
        [(0, 72, 0.4), (0.5, 72, 0.3), (1.5, 75, 0.4), (2.5, 77, 1.3)], [(0, 81, 0.9), (1.5, 80, 0.4), (2, 80, 1.5)],
        [(0, 81, 0.4), (0.5, 79, 0.4), (1.5, 77, 0.4), (2.5, 74, 0.4), (3, 72, 0.5)], [(0, 77, 0.5), (1.5, 77, 0.25)],
    ]
    for bar, (first, second) in enumerate(halves):
        following = halves[(bar + 1) % 8][0]
        if first == second:
            walk(tune, "bass", bar, first, following)
        else:
            walk(tune, "bass", bar, first, second, (0, 1))
            walk(tune, "bass", bar, second, following, (2, 3))
        cymbal(tune, "drums", bar, 0.6)
        for beat in (1, 3):
            tune.put("drums", bar * 4 + beat, b.snap(rng), 0.9, -0.3)
            tune.put("drums", bar * 4 + beat, b.hat(rng, 0.7), 0.5, 0.3)
            tune.put("drums", bar * 4 + beat, b.brush(rng, 0.2, 0.6), 0.5, 0.1)
        tune.put("drums", bar * 4, b.kick(0.5), 0.6)
        comp(tune, "keys", bar, first, [(0.5, 0.35)], "piano", 0.6)
        comp(tune, "keys", bar, second, [(2.5, 0.35)], "piano", 0.6)
        for beat, note, long in shout[bar]:
            for index, under in enumerate((0, -4 if bar % 2 else -5, -9, -12)):
                tune.put("brass", bar * 4 + beat, b.brass(note + under, tune.seconds(long), rng, mute=index == 0, push=0.85,
                         fall=1.5 if long > 1 else 0), 0.62 if index else 0.85, -0.4 + index * 0.27, 0.007)
        if bar % 2:
            tune.put("vibes", bar * 4 + 3.5, b.vibes(shout[bar][-1][1] + 12, 0.6), 0.4, -0.4)
    tune.parts.setdefault("vibes", np.zeros((tune.length, 2)))
    out = tune.mix({"bass": (CLUB, 0.06, 1.0), "drums": (CLUB, 0.16, 0.9), "keys": (CLUB, 0.18, 0.8), "brass": (CLUB, 0.3, 1.1), "vibes": (PLATE, 0.3, 0.8)})
    write("payday", out, loud(out, -19.0))


def menu() -> None:
    tune = Tune(70, 16, 0.62, 55)
    rng = tune.rng
    chords = ["Dm9", "Dm9", "Bbmaj", "Bbmaj", "Gm9", "Em7b5", "A7b9", "A7b9", "Dm9", "Fmaj9", "Bbmaj", "Em7b5", "Gm9", "A7b9", "Dm6", "A7b9"]
    tune_line = [
        [(0.5, 69, 0.5), (1, 72, 0.5), (1.5, 76, 2.2)], [(0, 74, 1), (1.5, 72, 0.5), (2, 69, 2)],
        [(0.5, 65, 0.5), (1, 69, 0.5), (1.5, 74, 2)], [(0, 72, 1), (1.5, 69, 2.2)],
        [(0.5, 70, 0.5), (1, 69, 0.5), (1.5, 67, 1.4), (3, 65, 0.9)], [(0, 67, 1.4), (1.5, 64, 2.2)],
        [(0, 61, 1), (1, 64, 1), (2, 67, 1), (3, 70, 1)], [(0, 69, 3.5)],
        [], [(2, 72, 0.5), (2.5, 69, 0.5), (3, 67, 1)], [(0, 69, 2.5)], [(2, 70, 0.5), (2.5, 67, 0.5), (3, 64, 1)],
        [(0, 65, 1.4), (1.5, 62, 2)], [(0.5, 61, 0.5), (1, 64, 0.5), (1.5, 67, 1), (2.5, 65, 1)], [(0, 62, 3.5)], [],
    ]
    for bar, chord in enumerate(chords):
        root, hand, steps = CHORDS[chord]
        root = root if root >= 33 else root + 12
        tune.put("bass", bar * 4, b.bass(root, tune.seconds(1.7), rng, 0.5), 0.9, 0)
        tune.put("bass", bar * 4 + 2, b.bass(steps[2] if steps[2] > 31 else steps[2] + 12, tune.seconds(1.2), rng, 0.45), 0.75, 0)
        if bar % 2:
            tune.put("bass", bar * 4 + 3.5, b.bass(CHORDS[chords[(bar + 1) % 16]][0] % 12 + 35, tune.seconds(0.4), rng, 0.45), 0.6, 0)
        brushes(tune, "drums", bar, 0.15)
        comp(tune, "keys", bar, chord, [(0, 3.2)] if bar % 2 == 0 else [(0, 1.6), (2.5, 1.0)], gain=0.3)
        for index, note in enumerate(hand[:3]):
            tune.put("bows", bar * 4, b.bows(note, tune.seconds(4.5), rng, attack=0.9, bright=1300), 0.30, 0)
        if 8 <= bar < 15:
            for beat, note in ((0, hand[3] + 12), (1.5, hand[2] + 12), (3, hand[1] + 12)):
                tune.put("vibes", bar * 4 + beat, b.vibes(note, tune.seconds(1.4), 0.35), 0.36, -0.45)
    sing(tune, "guitar", 0, tune_line, lambda note, long: b.guitar(note, long + 1.0, rng, depth=0.5), 0.95, 0.2)
    out = tune.mix({"bass": (CLUB, 0.08, 1.0), "drums": (CLUB, 0.18, 0.8), "keys": (PLATE, 0.2, 0.9), "bows": (PLATE, 0.3, 0.8),
                    "vibes": (ALLEY, 0.4, 0.8), "guitar": (ALLEY, 0.38, 0.95)})
    write("menu", out, loud(out, -20.5))


def results() -> None:
    tune = Tune(100, 16, 0.64, 66)
    rng = tune.rng
    chords = ["Fmaj9", "D7", "Gm9", "C13", "Am7", "D7", "Gm9", "C13", "F7", "Bbmaj", "Bo", "F6", "D7", "Gm9", "F6", "C13"]
    line = [
        [(0, 69, 1), (1.5, 72, 0.5), (2, 76, 1.5)], [(0, 74, 0.5), (0.5, 72, 0.5), (1.5, 69, 2)],
        [(0, 70, 1), (1.5, 74, 0.5), (2, 77, 1.5)], [(0, 76, 0.5), (0.5, 74, 0.5), (1.5, 70, 2)],
        [(0, 72, 0.7), (1, 76, 0.7), (2, 79, 1.5)], [(0, 78, 0.7), (1, 76, 0.5), (1.5, 72, 2)],
        [(0.5, 70, 0.5), (1, 69, 0.5), (1.5, 67, 0.5), (2, 65, 1.6)], [(0, 64, 1), (1.5, 67, 2)],
        [(0, 69, 1), (1.5, 75, 2)], [(0, 74, 1), (1.5, 69, 2)], [(0, 68, 1), (1.5, 74, 2)], [(0, 72, 1), (1.5, 69, 2)],
        [(0, 66, 0.7), (1, 69, 0.7), (2, 72, 0.7), (3, 74, 0.7)], [(0, 77, 0.7), (1, 74, 0.5), (1.5, 70, 2)], [(0, 69, 0.5), (1.5, 65, 2)], [],
    ]
    for bar, chord in enumerate(chords):
        walk(tune, "bass", bar, chord, chords[(bar + 1) % 16], (0, 1, 2, 3) if bar >= 4 else (0, 2, 3))
        brushes(tune, "drums", bar, 0.5)
        cymbal(tune, "drums", bar, 0.28)
        comp(tune, "keys", bar, chord, [(0, 0.8), (1.5, 0.4)] if bar % 2 == 0 else [(0.5, 0.5), (2.5, 1)], "piano", 0.6)
    sing(tune, "vibes", 0, line, lambda note, long: b.vibes(note, long, 0.45), 0.7, 0.2)
    out = tune.mix({"bass": (CLUB, 0.07, 1.0), "drums": (CLUB, 0.18, 0.85), "keys": (CLUB, 0.22, 0.95), "vibes": (PLATE, 0.3, 0.8)})
    write("results", out, loud(out, -20.5))


def city() -> None:
    """No music: far traffic, a humming sign, water dripping from a gutter, a train once."""
    rng = np.random.default_rng(77)
    n = 48 * b.RATE
    t = np.arange(n) / b.RATE
    around = lambda wave, at: np.roll(np.pad(wave, ((0, n - len(wave)), (0, 0))), int(at * b.RATE), axis=0)

    def steady(low: float, high: float) -> np.ndarray:
        # Filtered in the frequency domain, so that the end meets the beginning.
        spectrum = np.fft.rfft(rng.normal(0, 1, (n, 2)), axis=0)
        f = np.fft.rfftfreq(n, 1 / b.RATE)
        shape = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 3) / np.sqrt(np.maximum(f, 20))
        out = np.fft.irfft(spectrum * shape[:, None], n, axis=0)
        return out / np.std(out)

    swell = 1 + 0.35 * np.sin(2 * np.pi * t / 24)[:, None] + 0.2 * np.sin(2 * np.pi * t / 16 + 1)[:, None]
    out = steady(45, 260) * 0.05 * swell + steady(300, 1600) * 0.010
    for at, side in ((5, -0.8), (17, 0.7), (31, -0.5), (40, 0.6)):
        long = b.clock(6.0)
        car = b.band(rng.normal(0, 1, len(long)), 120, 1100, 1) * np.sin(np.pi * long / 6.0) ** 3
        out += around(b.within(b.pan(car, side), ALLEY, 0.3)[:len(long) + b.RATE], at) * 0.035
    for at in np.sort(rng.uniform(0, 47, 26)):
        drop = b.clock(0.12)
        f = rng.uniform(900, 1900)
        wave = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.5 * drop / 0.12)) / b.RATE) * np.exp(-drop * 45)
        out += around(b.within(b.pan(wave, rng.uniform(-0.9, 0.9)), ALLEY, 0.4)[:2 * b.RATE], at) * rng.uniform(0.008, 0.03)
    long = b.clock(3.2)
    train = sum(np.sin(2 * np.pi * f * long) for f in (277, 330, 415, 466)) * np.clip(long / 0.3, 0, 1) * np.clip((3.2 - long) / 0.8, 0, 1)
    out += around(b.within(b.pan(b.band(train, 200, 900), 0.5), ALLEY, 0.9), 24)[:n] * 0.004
    write("city", out, loud(out, -30.0))


if __name__ == "__main__":
    songs = {"match": match, "rush": rush, "payday": payday, "menu": menu, "results": results, "city": city}
    for name in sys.argv[1:] or songs:
        songs[name]()
