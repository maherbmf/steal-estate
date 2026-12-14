"""Every sound effect: brick, timber, coins, paper, coats, an old telephone, and four shops with a voice.
Dry and close, with a little of the alley behind it. Deterministic; no recordings.

Usage: python tools/audio/generate_sounds.py [name ...]
Writes to assets/audio/sfx/ (16 bit, 44.1 kHz). Sounds heard everywhere are stereo, the rest mono,
because the game places them in the town itself."""
import sys

import numpy as np
import soundfile as sf

import band as b
import stuff as s

OUT = b.ASSETS / "sfx"
ALLEY = b.room(0.9, dark=3600, early=0.008, seed=21)
SQUARE = b.room(2.4, dark=3400, early=0.02, seed=22)
MADE: dict[str, tuple] = {}


def sound(name: str, peak_db: float = -3.0, echo: float = 0.12, wide: bool = False, loop: bool = False):
    """Registers a sound. peak_db is its loudness in the game; echo how much of the street is heard."""
    def keep(make):
        MADE[name] = (make, peak_db, echo, wide, loop)
        return make
    return keep


# --- paper, keys and the clock ---

@sound("ui_click", -13, 0.03)
def _(r):  # a typewriter key
    return s.put(0.13, (0, s.metal(1450, 0.05, r, 90), 0.5), (0, s.thud(170, 0.08, r, 60), 0.9), (0.012, s.wood(920, 0.05, r, 110), 0.5), (0.055, s.metal(2300, 0.04, r, 120), 0.12))

@sound("ui_focus", -25, 0.0)
def _(r):
    return s.put(0.07, (0, s.paper(0.06, r), 1.0), (0, s.wood(640, 0.04, r, 130), 0.3))

@sound("countdown_tick", -9, 0.12)
def _(r):
    return s.put(0.22, (0, s.wood(1180, 0.1, r, 60), 1.0), (0, s.metal(2650, 0.14, r, 38), 0.25), (0, s.thud(120, 0.1, r, 40), 0.5))

@sound("card_draw", -10, 0.05)
def _(r):
    return s.put(0.34, (0, s.paper(0.2, r), 1.0), (0.17, s.wood(520, 0.08, r, 60), 0.7), (0.17, s.paper(0.05, r), 0.4))

@sound("rank_up", -9, 0.2)
def _(r):  # a rubber stamp and two bars
    return s.put(0.9, (0, s.thud(140, 0.15, r, 35), 0.7), (0, s.paper(0.05, r), 0.3), (0.05, b.vibes(77, 0.5), 0.5), (0.15, b.vibes(81, 0.6), 0.6))

def telephone(r, rings: float) -> np.ndarray:
    t = b.clock(rings)
    hammer = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 21 * t))
    strikes = np.diff(hammer, prepend=0) > 0.5
    tail = s.struck(0.35, [(1370, 1, 13), (1735, 0.9, 12), (2890, 0.5, 19), (4120, 0.35, 26), (5480, 0.2, 34)])
    return b.ends(np.convolve(strikes.astype(float), tail)[:len(t)], 0.002, 0.15)

@sound("owner_alert", -6, 0.1)
def _(r):  # your own telephone, at the worst moment
    return s.put(1.15, (0, telephone(r, 0.42), 1.0), (0.5, telephone(r, 0.6), 0.9), (0, s.thud(90, 0.2, r), 0.3))

@sound("player_back", -13, 0.15)
def _(r):  # a shop door with a bell on it
    return s.put(0.9, (0, s.creak(0.2, r, ((0, 30), (1, 70))), 0.3), (0.1, s.metal(1980, 0.6, r, 7), 0.6), (0.22, s.metal(2240, 0.5, r, 8), 0.4))

@sound("player_away", -13, 0.15)
def _(r):
    return s.put(0.7, (0, s.creak(0.25, r, ((0, 70), (1, 26))), 0.35), (0.26, s.thud(110, 0.3, r, 18), 1.0), (0.27, s.metal(1980, 0.3, r, 14), 0.15))


# --- the day ---

def chord(notes, seconds: float, r, push: float = 0.9, fall: float = 0.0) -> np.ndarray:
    return sum(b.brass(note, seconds, r, mute=i == len(notes) - 1, push=push, fall=fall) for i, note in enumerate(notes))

@sound("match_start", -4, 0.25, True)
def _(r):
    return s.put(1.5, (0, s.thud(62, 0.5, r, 9), 0.8), (0, b.ride(r, 1.4, 0.9), 0.35), (0, chord((50, 57, 60, 65), 0.16, r), 0.8), (0.3, chord((50, 57, 62, 69), 0.7, r), 1.0), (0.3, b.bass(38, 0.9, r, 0.9), 0.6), (0.3, b.tom(38, r), 0.6))

@sound("day_start", -7, 0.5, True)
def _(r):  # the tower strikes, the bass slides in
    return s.put(3.2, (0, s.bell(220, 3.2, 1.3), 0.8), (0.9, b.bass(38, 1.2, r), 0.6), (0.9, b.vibes(74, 1.2), 0.25), (1.05, b.vibes(77, 1.2), 0.25), (1.2, b.vibes(81, 1.4), 0.3))

@sound("last_call", -4, 0.35, True)
def _(r):
    strikes = [(i * 0.3, s.bell(330, 1.2, 2.6), 0.7) for i in range(4)]
    return s.put(2.4, *strikes, (0, chord((38, 45, 50), 1.5, r, 0.8), 0.7), (0, s.thud(50, 0.8, r, 6), 0.7), (1.2, chord((37, 44, 49), 0.9, r, 1.0, 2.0), 0.7))

@sound("payday_start", -4, 0.2, True)
def _(r):  # the cash register, the real one
    return s.put(1.7, (0, s.metal(340, 0.1, r, 50), 0.6), (0.05, s.wood(260, 0.1, r, 40), 0.7), (0.13, s.thud(95, 0.3, r, 16), 1.0), (0.13, s.rattle(0.5, r, 16, lambda: s.coin(r.uniform(3200, 5200), 0.12, r, 34), 1.6), 0.35), (0.16, s.struck(1.4, [(2093, 1, 3.4), (2640, 0.5, 4), (4190, 0.5, 5), (6300, 0.2, 8)]), 0.7), (0.3, chord((53, 57, 62, 69), 0.5, r), 0.6))

@sound("tower_warning", -5, 0.6, True)
def _(r):
    deep = s.whoosh(3.0, r, ((0, 70), (1, 130)), 0.8, ((0, 0), (0.8, 1), (1, 0)))
    return s.put(3.4, (0, s.bell(147, 3.2, 1.0), 1.0), (1.1, s.bell(147, 2.2, 1.1), 1.0), (2.2, s.bell(139, 1.2, 1.2), 1.0), (0, deep, 0.5), (0, s.creak(3.0, r, ((0, 9), (1, 34)), ((120, 40), (260, 60), (540, 120))), 0.3))

@sound("tower_fall", -6, 0.3, True)
def _(r):
    return s.put(1.6, (0, s.whoosh(1.6, r, ((0, 900), (0.7, 420), (1, 160)), 0.6, ((0, 0), (0.85, 1), (1, 0.3))), 1.0), (0, s.whoosh(1.6, r, ((0, 180), (1, 70)), 0.7, ((0, 0), (0.9, 1), (1, 0.4))), 0.8), (0.2, s.creak(1.3, r, ((0, 20), (1, 70)), ((180, 50), (420, 80), (900, 150))), 0.25))

@sound("tower_land", -1.5, 0.45, True)
def _(r):
    return s.put(2.6, (0, s.thud(38, 1.4, r, 4.5, 0.9), 1.0), (0, s.thud(82, 0.5, r, 12, 1.0), 0.8), (0.02, s.crumbs(1.5, r, 130, 1.5, 2.4), 0.55), (0.04, s.rattle(0.9, r, 14, lambda: s.metal(r.uniform(700, 1900), 0.2, r, 24), 1.8), 0.25), (0.1, s.whoosh(1.8, r, ((0, 600), (1, 180)), 0.9, ((0, 1), (0.3, 0.6), (1, 0))), 0.35), (0.05, s.bell(147, 2.4, 1.5), 0.18))

@sound("win", -4, 0.25, True)
def _(r):
    return s.put(2.8, (0, chord((53, 57, 60, 65), 0.2, r), 0.8), (0.24, chord((53, 57, 62, 67), 0.2, r), 0.8), (0.48, chord((53, 57, 62, 69), 0.18, r), 0.8), (0.84, chord((53, 60, 64, 69, 74), 1.5, r), 1.0), (0, b.bass(41, 0.3, r), 0.6), (0.48, b.bass(36, 0.3, r), 0.6), (0.84, b.bass(41, 1.4, r, 0.9), 0.8), (0.84, b.ride(r, 1.8, 1.0), 0.5), (0.84, b.kick(0.9), 0.6), (1.0, b.vibes(84, 1.4), 0.25), (1.1, b.vibes(88, 1.4), 0.25))

@sound("lose", -7, 0.25, True)
def _(r):  # one tired trombone and a double bass
    return s.put(2.4, (0, b.brass(57, 0.42, r, push=0.5), 0.8), (0.48, b.brass(56, 0.42, r, push=0.5), 0.8), (0.96, b.brass(55, 1.2, r, push=0.45, fall=3.0), 0.9), (0, b.bass(38, 0.5, r), 0.5), (0.96, b.bass(33, 1.2, r), 0.7), (0.96, b.brush(r, 0.3), 0.3))

@sound("set_complete", -5, 0.25, True)
def _(r):  # three neon tubes switch on, and the band notices
    t = b.clock(1.6)
    hum = (np.sign(np.sin(2 * np.pi * 100 * t)) * 0.3 + np.sin(2 * np.pi * 200 * t)) * np.exp(-t * 3)
    spark = lambda: b.band(s.noise(r, 0.03), 1800, 9000) * np.exp(-b.clock(0.03) * 120)
    return s.put(2.4, (0, spark(), 0.35), (0.09, spark(), 0.3), (0.18, spark(), 0.4), (0.18, b.band(hum, 90, 1600), 0.18), (0.2, chord((53, 60, 64, 69), 0.16, r), 0.7), (0.44, chord((55, 60, 65, 72), 0.9, r), 0.9), (0.44, b.bass(41, 0.9, r, 0.9), 0.6), (0.5, b.vibes(84, 1.4), 0.4), (0.6, b.vibes(89, 1.4), 0.4), (0.44, b.ride(r, 1.5, 0.8), 0.3))


# --- money ---

@sound("coin_tick", -8, 0.1)
def _(r):
    return s.put(0.45, (0, s.coin(2950, 0.4, r, 13), 1.0), (0.06, s.coin(3620, 0.3, r, 18), 0.5), (0, s.wood(420, 0.06, r, 70), 0.35))

@sound("coin_shower", -6, 0.15)
def _(r):
    return s.put(1.9, (0, s.rattle(1.8, r, 60, lambda: s.coin(r.uniform(2300, 4700), 0.25, r, r.uniform(14, 30)), 1.3), 1.0), (0, s.thud(130, 0.3, r), 0.4))


# --- shops on the move ---

@sound("grab", -8, 0.1)
def _(r):  # gloves on brick
    return s.put(0.32, (0, s.thud(120, 0.14, r, 30, 1.0), 0.9), (0.01, s.cloth(0.2, r, 2), 0.5), (0.02, s.crumbs(0.2, r, 7, 1.2), 0.3))

@sound("uproot_pop", -3, 0.2)
def _(r):  # the foundations let go
    return s.put(1.2, (0, s.creak(0.16, r, ((0, 60), (1, 190)), ((170, 40), (420, 70), (980, 150))), 0.6), (0.13, s.thud(58, 0.6, r, 9, 1.0), 1.0), (0.14, s.crumbs(1.0, r, 70, 1.3, 2.0), 0.6), (0.14, s.metal(410, 0.4, r, 14), 0.2), (0.2, s.whoosh(0.5, r, ((0, 300), (1, 700)), 0.7), 0.2))

@sound("uproot_gold", -5, 0.2)
def _(r):  # it comes out like a key from a lock
    return s.put(1.3, (0, s.metal(1250, 0.05, r, 90), 0.6), (0.05, s.metal(860, 0.08, r, 60), 0.8), (0.07, s.thud(70, 0.35, r, 14, 0.4), 0.8), (0.1, b.epiano(62, 0.8), 0.3), (0.1, b.epiano(65, 0.8), 0.3), (0.1, b.epiano(69, 0.8), 0.3), (0.13, b.epiano(76, 0.9), 0.35), (0.1, s.cloth(0.35, r), 0.2))

@sound("lot_snap", -4, 0.2)
def _(r):  # set down, turned, locked, yours
    return s.put(1.0, (0, s.thud(64, 0.5, r, 12, 0.9), 1.0), (0.01, s.crumbs(0.35, r, 16, 1.4), 0.3), (0.03, s.rattle(0.25, r, 5, lambda: s.metal(r.uniform(900, 1600), 0.12, r, 34)), 0.25), (0.24, s.metal(980, 0.06, r, 80), 0.45), (0.31, s.metal(1320, 0.09, r, 60), 0.6), (0.31, s.wood(300, 0.1, r, 40), 0.5))

@sound("swap_hop", -8, 0.2)
def _(r):
    return s.put(0.8, (0, s.creak(0.2, r, ((0, 40), (1, 120))), 0.4), (0.1, s.whoosh(0.4, r, ((0, 250), (0.5, 600), (1, 300))), 0.5), (0.48, s.thud(78, 0.3, r, 16, 0.8), 0.9), (0.49, s.crumbs(0.3, r, 12), 0.3))

@sound("house_land", -3, 0.22)
def _(r):
    return s.put(1.0, (0, s.thud(54, 0.7, r, 9, 1.0), 1.0), (0.01, s.crumbs(0.7, r, 40, 1.4), 0.5), (0.03, s.rattle(0.5, r, 9, lambda: s.metal(r.uniform(1100, 2600), 0.14, r, 30), 1.6), 0.28), (0.15, s.creak(0.4, r, ((0, 60), (1, 18)), ((210, 50), (520, 90), (1100, 160))), 0.22))

@sound("house_throw", -6, 0.15)
def _(r):  # a thing that size should not be in the air
    return s.put(0.9, (0, s.cloth(0.25, r, 2), 0.4), (0, s.whoosh(0.85, r, ((0, 160), (0.45, 480), (1, 200)), 0.8), 1.0), (0.05, s.creak(0.5, r, ((0, 90), (1, 40))), 0.3), (0, s.throat(0.22, r, ((0, 120), (1, 95)), ((0, "oh"),), size=0.9, breath=0.5), 0.25))

@sound("splash", -5, 0.2)
def _(r):
    return s.put(1.5, (0, s.thud(72, 0.4, r, 13, 0.8), 0.7), (0.02, s.water(1.4, r, 46), 1.0))

@sound("glitter_burst", -3, 0.2)
def _(r):  # a confetti cannon, then paper coming down on an embarrassed thief
    return s.put(1.6, (0, s.thud(105, 0.25, r, 22, 1.2), 1.0), (0, b.band(s.noise(r, 0.12), 700, 8000) * np.exp(-b.clock(0.12) * 40), 0.6), (0.1, s.rattle(1.4, r, 90, lambda: s.paper(0.05, r), 1.4), 0.4), (0.12, b.brass(58, 0.7, r, push=0.6, fall=5.0), 0.4))


# --- four shops with a voice ---

def walls(seconds: float, r) -> np.ndarray:
    """What a building does while it is being run down a street: windows, timber, a swinging sign."""
    return s.put(seconds, (0, s.rattle(seconds, r, int(seconds * 13), lambda: s.metal(r.uniform(900, 2400), 0.1, r, 40)), 0.5), (0, s.creak(seconds, r, ((0, 30), (0.5, 60), (1, 30)), ((190, 50), (470, 90), (1050, 170))), 0.8))

def howl(r, seconds: float, pitch, vowels, size: float, rasp: float, shake: float) -> np.ndarray:
    voice = s.throat(seconds, r, pitch, vowels, size=size, rasp=rasp, breath=0.22, shake=shake, loop=True)
    body = b.warm(b.level(voice, 0), 1.8) * b.smooth(((0, 0.35), (0.12, 0.9), (0.7, 1), (1, 0.35)), len(voice))
    return body + b.level(walls(seconds, r), 0)[:len(body)] * 0.28

@sound("house_scream_donut", -9, 0.12, loop=True)
def _(r):  # an alto who has been insulted
    return howl(r, 2.2, ((0, 262), (0.12, 392), (0.6, 415), (0.8, 370), (1, 262)), ((0, "oh"), (0.18, "ah"), (0.75, "eh"), (1, "oh")), 0.92, 0.12, 0.5)

@sound("house_scream_pizza", -9, 0.12, loop=True)
def _(r):  # an opera tenor
    return howl(r, 2.4, ((0, 165), (0.12, 247), (0.3, 294), (0.75, 294), (1, 165)), ((0, "oh"), (0.2, "ah"), (0.7, "ah"), (1, "oh")), 1.05, 0.1, 0.7)

@sound("house_scream_fish", -9, 0.12, loop=True)
def _(r):  # a fog horn with feelings
    wave = howl(r, 2.4, ((0, 98), (0.2, 139), (0.5, 147), (0.8, 131), (1, 98)), ((0, "oo"), (0.3, "oh"), (0.6, "ah"), (1, "oo")), 1.2, 0.25, 0.3)
    return wave * (0.75 + 0.25 * np.sin(2 * np.pi * 12 * np.arange(len(wave)) / len(wave) * 2))

@sound("house_scream_cactus", -9, 0.12, loop=True)
def _(r):  # forty years of cigars
    return howl(r, 2.2, ((0, 92), (0.15, 124), (0.6, 131), (1, 92)), ((0, "oh"), (0.25, "eh"), (0.6, "ah"), (1, "oh")), 1.12, 0.75, 0.35)

@sound("house_snore", -10, 0.1, loop=True)
def _(r):  # slow breath in old timber
    n = int(4.0 * b.RATE)
    t = np.arange(n) / b.RATE
    breath = lambda points: b.smooth(points, n)
    flutter = 0.55 + 0.45 * np.abs(np.sin(np.pi * 24 * t))
    into = b.band(s.noise(r, 4.0), 110, 620, 1) * flutter * breath(((0, 0), (0.06, 0.2), (0.3, 1), (0.4, 0), (1, 0)))
    out = b.band(s.noise(r, 4.0), 160, 1100, 1) * breath(((0, 0), (0.5, 0), (0.58, 0.7), (0.85, 0.1), (0.93, 0), (1, 0)))
    timber = s.creak(0.9, r, ((0, 16), (1, 7)), ((150, 40), (330, 60), (760, 130)))
    return s.put(4.0, (0, into, 1.0), (0, out, 0.5), (2.1, timber, 0.25))

@sound("house_sigh", -9, 0.2)
def _(r):  # a building settling, let down
    return s.put(1.3, (0, s.creak(1.0, r, ((0, 46), (1, 9)), ((170, 45), (390, 70), (880, 140))), 0.6), (0.05, s.throat(1.0, r, ((0, 150), (1, 82)), ((0, "ah"), (1, "oo")), size=1.2, breath=0.7, rasp=0.1), 0.6))

@sound("house_whimper", -9, 0.2)
def _(r):
    return s.put(1.2, (0, s.throat(0.9, r, ((0, 165), (0.3, 208), (0.5, 185), (1, 139)), ((0, "oo"), (0.5, "oh"), (1, "oo")), size=1.1, breath=0.3, shake=0.6), 0.8), (0.1, s.creak(0.9, r, ((0, 50), (1, 14))), 0.35))


# --- people ---

@sound("tackle_start", -10, 0.08)
def _(r):
    return s.put(0.4, (0, s.cloth(0.3, r, 2), 0.7), (0.02, s.whoosh(0.36, r, ((0, 300), (0.5, 900), (1, 400))), 0.8), (0, s.throat(0.14, r, ((0, 135), (1, 110)), ((0, "ah"),), breath=0.8), 0.3))

@sound("tackle_hit", -2, 0.16)
def _(r):  # shoulder into coat
    return s.put(0.6, (0, s.thud(74, 0.35, r, 15, 1.1), 1.0), (0.005, s.thud(190, 0.1, r, 45, 0.8), 0.5), (0.01, s.cloth(0.35, r, 3), 0.45), (0.02, s.rattle(0.35, r, 7, lambda: s.coin(r.uniform(2500, 4200), 0.16, r, 28)), 0.15))

@sound("tackle_miss", -8, 0.12)
def _(r):  # a long slide on wet stone
    slide = b.band(s.noise(r, 0.6), 400, 3600, 1) * b.smooth(((0, 0), (0.1, 1), (0.5, 0.6), (1, 0)), int(0.6 * b.RATE))
    return s.put(0.8, (0, s.thud(92, 0.2, r, 24, 0.9), 0.8), (0.04, slide, 0.5), (0.1, s.cloth(0.4, r), 0.35))

@sound("knockdown", -4, 0.14)
def _(r):
    return s.put(0.8, (0, s.thud(66, 0.4, r, 13, 1.0), 1.0), (0.11, s.thud(88, 0.25, r, 20, 1.0), 0.6), (0.02, s.cloth(0.6, r, 4), 0.4))

@sound("get_up", -13, 0.06)
def _(r):
    return s.put(0.5, (0, s.cloth(0.45, r, 3), 1.0), (0.3, s.wood(260, 0.08, r, 60), 0.3))

@sound("stuck", -7, 0.08)
def _(r):  # a good shoe in bad glue
    return s.put(0.7, (0, s.thud(130, 0.12, r, 40, 0.5), 0.6), (0.03, s.water(0.55, r, 14), 0.5), (0.1, s.creak(0.5, r, ((0, 110), (1, 30)), ((330, 120), (760, 200), (1500, 400)), 0.5), 0.5))

@sound("wobble_hit", -7, 0.05)
def _(r):
    return s.put(0.22, (0, s.thud(125, 0.18, r, 32, 0.9), 1.0), (0, s.cloth(0.12, r, 1), 0.3))

@sound("hit_marker", -13, 0.0)
def _(r):
    return s.put(0.07, (0, s.wood(1500, 0.05, r, 120), 1.0), (0, s.metal(3100, 0.05, r, 110), 0.4))

def shoe(r, f: float, heel: float) -> np.ndarray:
    """A leather sole on wet stone: heel, then toe."""
    return s.put(0.17, (0, s.wood(f, 0.06, r, 95), 0.7 * heel), (0, s.thud(f * 0.42, 0.09, r, 55, 0.8), 0.8), (0.045, b.band(s.noise(r, 0.07), 700, 4200, 1) * np.exp(-b.clock(0.07) * 50), 0.35))

@sound("oinkers_step", -18, 0.12)
def _(r):
    return s.put(0.22, (0, shoe(r, 300, 1.0), 1.0), (0.04, s.coin(3300, 0.1, r, 42), 0.12))

@sound("vaultie_step", -15, 0.14)
def _(r):  # two hundred kilos
    return s.put(0.26, (0, shoe(r, 190, 0.8), 1.0), (0.01, s.thud(62, 0.18, r, 26), 0.8), (0.03, s.metal(520, 0.15, r, 34), 0.16))

@sound("sackett_step", -18, 0.12)
def _(r):
    return s.put(0.24, (0, shoe(r, 250, 0.7), 1.0), (0.02, s.cloth(0.16, r, 1), 0.5))

@sound("ching_step", -17, 0.14)
def _(r):
    return s.put(0.24, (0, shoe(r, 360, 1.0), 1.0), (0.03, s.metal(1650, 0.12, r, 40), 0.14))

@sound("oinkers_oink", -14, 0.08)
def _(r):  # he would deny it
    return s.put(0.4, (0, s.throat(0.16, r, ((0, 105), (1, 84)), ((0, "eh"),), size=1.05, rasp=0.9, breath=0.9), 0.9), (0.17, s.throat(0.2, r, ((0, 120), (1, 78)), ((0, "oh"),), size=1.05, rasp=0.9, breath=0.9), 1.0))

@sound("oinkers_down", -5, 0.14)
def _(r):
    return s.put(1.2, (0, s.thud(80, 0.35, r, 15, 1.0), 1.0), (0.02, s.rattle(1.0, r, 22, lambda: s.coin(r.uniform(2400, 4300), 0.22, r, 20), 1.6), 0.4), (0.02, s.throat(0.35, r, ((0, 160), (1, 90)), ((0, "ah"), (1, "oh")), rasp=0.8, breath=0.6), 0.35))

@sound("vaultie_down", -3, 0.2)
def _(r):
    return s.put(1.4, (0, s.thud(48, 0.7, r, 8, 1.0), 1.0), (0, s.metal(230, 1.2, r, 4.5), 0.5), (0.12, s.metal(310, 0.7, r, 8), 0.3), (0.4, s.rattle(0.6, r, 12, lambda: s.metal(1900, 0.04, r, 120)), 0.12))

@sound("sackett_down", -5, 0.14)
def _(r):
    return s.put(1.0, (0, s.thud(70, 0.4, r, 14, 1.3), 1.0), (0.02, s.cloth(0.7, r, 4), 0.5), (0.1, s.rattle(0.8, r, 30, lambda: s.paper(0.07, r), 1.4), 0.3))

@sound("ching_down", -4, 0.18)
def _(r):  # the drawer flies open
    return s.put(1.4, (0, s.thud(72, 0.4, r, 14, 0.9), 1.0), (0.03, s.metal(440, 0.3, r, 18), 0.4), (0.08, s.struck(1.2, [(2093, 1, 4), (2640, 0.5, 4.5), (4190, 0.5, 6)]), 0.3), (0.1, s.rattle(0.9, r, 18, lambda: s.coin(r.uniform(2700, 4600), 0.2, r, 24), 1.6), 0.35))


# --- blasters ---

@sound("gun_oinkers", -10, 0.1)
def _(r):  # coins through a spring
    return s.put(0.2, (0, s.thud(165, 0.08, r, 55, 1.0), 1.0), (0, b.band(s.noise(r, 0.05), 900, 6000) * np.exp(-b.clock(0.05) * 110), 0.6), (0.008, s.coin(3900, 0.16, r, 34), 0.25))

@sound("gun_vaultie", -3, 0.3)
def _(r):  # a cork the size of a fist
    return s.put(0.8, (0, s.thud(58, 0.5, r, 11, 1.3), 1.0), (0, b.band(s.noise(r, 0.25), 250, 3600, 1) * np.exp(-b.clock(0.25) * 24), 0.8), (0.01, s.wood(340, 0.12, r, 34), 0.4), (0.16, s.metal(620, 0.14, r, 40), 0.15))

@sound("gun_sackett", -7, 0.16)
def _(r):  # compressed air
    return s.put(0.5, (0, s.thud(98, 0.22, r, 24, 0.7), 1.0), (0, b.band(s.noise(r, 0.3), 500, 5000, 1) * np.exp(-b.clock(0.3) * 17), 0.45), (0.02, s.cloth(0.25, r, 1), 0.4))

@sound("gun_ching", -5, 0.28)
def _(r):  # a crack, and the total rings up
    return s.put(0.7, (0, b.band(s.noise(r, 0.12), 600, 9000, 1) * np.exp(-b.clock(0.12) * 60), 1.0), (0, s.thud(105, 0.25, r, 24, 1.0), 0.9), (0.07, s.metal(1500, 0.06, r, 80), 0.3), (0.1, s.struck(0.55, [(2093, 1, 9), (4190, 0.4, 12)]), 0.12))

@sound("pouch_burst", -5, 0.16)
def _(r):
    return s.put(0.9, (0, s.thud(94, 0.3, r, 20, 1.3), 1.0), (0.01, s.rattle(0.7, r, 22, lambda: s.coin(r.uniform(2400, 4300), 0.16, r, 28), 1.8), 0.3), (0.01, s.cloth(0.4, r, 2), 0.4))

def clicks(seconds: float, r, *marks) -> np.ndarray:
    """A mechanism: (when, pitch, loudness)."""
    return s.put(seconds, *[(at, s.metal(f, 0.1, r, 55) + 0.6 * s.wood(f * 0.3, 0.1, r, 50), gain) for at, f, gain in marks])

@sound("reload_oinkers", -12, 0.05)
def _(r):
    return s.put(1.5, (0, clicks(1.5, r, (0, 900, 0.6), (1.2, 760, 0.8), (1.32, 1100, 1.0)), 0.9), (0.2, s.rattle(0.9, r, 26, lambda: s.coin(r.uniform(2800, 4300), 0.1, r, 45)), 0.5))

@sound("reload_vaultie", -10, 0.07)
def _(r):
    return s.put(2.1, (0, clicks(2.1, r, (0, 420, 0.9), (0.5, 560, 0.5), (0.85, 560, 0.5), (1.2, 560, 0.5), (1.7, 380, 1.0), (1.82, 620, 0.8)), 0.9), (1.68, s.thud(90, 0.2, r, 26), 0.6))

@sound("reload_sackett", -12, 0.05)
def _(r):
    return s.put(1.8, (0, s.cloth(0.5, r, 2), 0.6), (0.5, s.rattle(0.6, r, 12, lambda: s.coin(r.uniform(2600, 3800), 0.1, r, 45)), 0.35), (1.1, s.cloth(0.4, r, 2), 0.6), (1.5, s.thud(140, 0.15, r, 34), 0.9))

@sound("reload_ching", -11, 0.06)
def _(r):
    return s.put(1.6, (0, clicks(1.6, r, (0, 700, 0.8), (0.4, 1200, 0.5), (0.6, 1200, 0.5), (0.8, 1200, 0.5), (1.25, 640, 1.0)), 0.9), (1.3, s.struck(0.3, [(2093, 1, 14), (4190, 0.4, 18)]), 0.25))


# --- mailbox and cards ---

@sound("mailbox_open", -8, 0.14)
def _(r):
    return s.put(0.8, (0, s.creak(0.28, r, ((0, 120), (1, 260)), ((820, 60), (1640, 110), (2900, 220))), 0.35), (0.26, s.metal(360, 0.35, r, 16), 0.8), (0.26, s.thud(150, 0.12, r, 36), 0.6), (0.38, s.paper(0.25, r), 0.4))

@sound("card_hook", -5, 0.16)
def _(r):  # a chain running out
    links = [(0.04 + 0.032 * i, s.metal(r.uniform(1500, 2300), 0.07, r, 60), 0.35) for i in range(16)]
    return s.put(0.9, (0, s.thud(110, 0.2, r, 26, 1.0), 0.9), (0, s.whoosh(0.5, r, ((0, 400), (0.4, 1500), (1, 700))), 0.6), *links, (0.6, s.metal(560, 0.3, r, 18), 0.6))

@sound("card_skates", -8, 0.1)
def _(r):  # four wheels on cobbles
    n = int(1.0 * b.RATE)
    roll = s.creak(1.0, r, ((0, 30), (0.5, 85), (1, 120)), ((260, 80), (700, 160), (1700, 400)), 0.35)
    return s.put(1.1, (0, clicks(0.3, r, (0, 900, 1.0), (0.09, 1150, 0.8)), 0.6), (0.12, roll * b.smooth(((0, 0), (0.3, 1), (1, 0)), n), 0.8), (0.12, s.whoosh(0.9, r, ((0, 300), (1, 1100))), 0.4))

@sound("card_glue", -8, 0.08)
def _(r):
    return s.put(0.9, (0, s.thud(120, 0.2, r, 28, 0.6), 0.8), (0.03, s.water(0.8, r, 30), 0.7), (0.2, s.creak(0.5, r, ((0, 60), (1, 16)), ((240, 120), (520, 200)), 0.5), 0.35))

@sound("card_fake", -8, 0.12)
def _(r):  # stage carpentry: cardboard, two knocks
    return s.put(0.9, (0, s.paper(0.2, r), 0.5), (0.1, s.thud(150, 0.2, r, 30, 1.0), 0.8), (0.34, s.wood(420, 0.12, r, 42), 0.8), (0.5, s.wood(450, 0.12, r, 42), 0.9))

@sound("card_smoke", -6, 0.16)
def _(r):  # a canister
    hiss = b.band(s.noise(r, 1.5), 900, 7000, 1) * b.smooth(((0, 0), (0.06, 1), (0.4, 0.5), (1, 0)), int(1.5 * b.RATE))
    return s.put(1.7, (0, s.metal(1300, 0.12, r, 50), 0.5), (0.07, s.thud(84, 0.35, r, 17, 1.0), 1.0), (0.1, hiss, 0.45))

@sound("card_shutters", -4, 0.2)
def _(r):  # a whole street closing early
    slats = [(0.045 * i * (1 - i * 0.008), s.metal(r.uniform(480, 760), 0.09, r, 46), 0.4 + 0.02 * i) for i in range(18)]
    return s.put(1.5, *slats, (0.72, s.thud(70, 0.5, r, 12, 1.0), 1.0), (0.72, s.metal(260, 0.7, r, 9), 0.6), (0.95, s.metal(1150, 0.07, r, 70), 0.4))

@sound("card_nope", -6, 0.2)
def _(r):  # one low, final no
    return s.put(1.2, (0, s.metal(196, 1.1, r, 5), 0.7), (0, s.thud(82, 0.3, r, 18, 0.6), 0.8), (0.02, chord((46, 52, 58), 0.4, r, 0.9), 0.5))

@sound("nope_bounce", -4, 0.18)
def _(r):
    return s.put(0.9, (0, s.metal(310, 0.8, r, 7), 0.9), (0, s.thud(120, 0.2, r, 26, 0.8), 0.9), (0.02, s.whoosh(0.5, r, ((0, 1400), (1, 300))), 0.35))

@sound("card_dealbreaker", -3, 0.25)
def _(r):  # a vault door and one bad chord on the piano
    return s.put(2.0, (0, clicks(0.4, r, (0, 700, 0.6), (0.1, 620, 0.7), (0.2, 540, 0.8)), 0.6), (0.32, s.thud(44, 0.9, r, 7, 0.9), 1.0), (0.32, s.metal(150, 1.4, r, 3.5), 0.45), *[(0.34, b.piano(note, 1.4, r, 0.8), 0.5) for note in (33, 38, 41, 44, 47)])


def finish(wave: np.ndarray, peak_db: float, echo: float, wide: bool, loop: bool, r) -> np.ndarray:
    place = SQUARE if wide else ALLEY
    wet = b.within(wave, place, echo, loop=loop)
    if not loop:
        # The echo may ring on until it can no longer be heard.
        heard = np.nonzero(np.max(np.abs(wet), axis=1) > np.max(np.abs(wet)) * 0.003)[0]
        wet = b.ends(wet[:heard[-1] + 1], 0.0, 0.06)
    out = wet if wide else wet.mean(axis=1)
    out = out - out.mean(axis=0)
    out = b.band(out, 28, None, 1) if not loop else out
    # Small speakers play nothing below 150 Hz: keep the knock in every thump.
    out = out + b.band(out, 260, 4200, 1) * 0.9
    return b.level(out, peak_db)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for number, (name, (make, peak_db, echo, wide, loop)) in enumerate(MADE.items()):
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        r = np.random.default_rng(1000 + number)
        wave = finish(make(r), peak_db, echo, wide, loop, r)
        sf.write(OUT / f"{name}.wav", wave, b.RATE, subtype="PCM_16")
        mono = wave if wave.ndim == 1 else wave.mean(axis=1)
        power = np.abs(np.fft.rfft(mono)) ** 2
        f = np.fft.rfftfreq(len(mono), 1 / b.RATE)
        print(f"{name:20s} {len(wave) / b.RATE:4.2f} s  loud {20 * np.log10(np.sqrt(np.mean(mono ** 2))):6.1f}  colour {np.sum(power * f) / np.sum(power):5.0f} Hz  below 200: {100 * power[f < 200].sum() / power.sum():3.0f}%")
