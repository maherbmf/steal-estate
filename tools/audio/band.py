"""The instruments: plucked strings, electric piano, vibraphone, brushes, muted brass, strings, and
the rooms they stand in. Everything is computed; no recordings are used. 44.1 kHz, stereo as (n, 2)."""
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt, sosfiltfilt

RATE = 44100
ASSETS = Path(__file__).resolve().parents[2] / "assets" / "audio"


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def clock(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def band(wave: np.ndarray, low: float | None, high: float | None, order: int = 2) -> np.ndarray:
    """Keeps what lies between two frequencies; None leaves that side open."""
    if low is None:
        return sosfilt(butter(order, min(high, 20000), "low", fs=RATE, output="sos"), wave, axis=0)
    if high is None:
        return sosfilt(butter(order, low, "high", fs=RATE, output="sos"), wave, axis=0)
    return sosfilt(butter(order, (low, min(high, 20000)), "band", fs=RATE, output="sos"), wave, axis=0)


def ring(wave: np.ndarray, freq: float, width: float) -> np.ndarray:
    """One resonance, as in a wooden body or a mouth, about as loud as what goes in."""
    r = np.exp(-np.pi * width / RATE)
    angle = 2 * np.pi * freq / RATE
    return lfilter([(1 - r * r) * 0.5, 0, -(1 - r * r) * 0.5], [1, -2 * r * np.cos(angle), r * r], wave)


def ends(wave: np.ndarray, attack: float = 0.002, release: float = 0.01) -> np.ndarray:
    wave = wave.copy()
    a, r = min(int(attack * RATE), len(wave)), min(int(release * RATE), len(wave))
    shape = (slice(None),) + (None,) * (wave.ndim - 1)
    if a:
        wave[:a] *= np.linspace(0, 1, a)[shape]
    if r:
        wave[-r:] *= (np.linspace(1, 0, r) ** 2)[shape]
    return wave


def pan(wave: np.ndarray, side: float = 0.0) -> np.ndarray:
    """side -1 is left, 1 is right. Equal power, and a hair of delay for the far ear."""
    angle = (side + 1) * np.pi / 4
    late = int(abs(side) * 0.0004 * RATE)
    left, right = wave * np.cos(angle), wave * np.sin(angle)
    if late:
        far = left if side > 0 else right
        far[late:] = far[:-late].copy()
        far[:late] = 0
    return np.stack([left, right], axis=1) * 1.2


def level(wave: np.ndarray, peak_db: float) -> np.ndarray:
    return wave * (10 ** (peak_db / 20) / max(np.max(np.abs(wave)), 1e-9))


def warm(wave: np.ndarray, drive: float = 1.0) -> np.ndarray:
    """Soft saturation, like tape."""
    return np.tanh(wave * drive) / np.tanh(drive)


# --- strings under tension ---

def string(midi: float, seconds: float, rng, *, sustain: float, dull: float, soft: float,
        where: float = 0.2) -> np.ndarray:
    """A plucked string: a burst of noise going round a loop that loses its highs. sustain is the
    time to fade by 60 dB, dull 0..0.5 how fast the highs go, soft the colour of the finger."""
    freq = hz(midi)
    period = RATE / freq - dull
    whole = int(period)
    part = period - whole
    n = int(seconds * RATE)
    burst = rng.uniform(-1, 1, whole + 1)
    burst = band(np.concatenate([burst, burst]), None, soft, 1)[whole + 1:]
    burst -= burst.mean()
    excite = np.zeros(n)
    count = min(len(burst), n)
    excite[:count] = burst[:count]
    # Plucked near one end: some overtones cancel.
    shift = max(int(period * where), 1)
    excite[shift:] -= 0.8 * excite[:-shift].copy()
    gain = 10 ** (-3.0 / (freq * sustain))
    tail = np.convolve([1 - dull, dull], [1 - part, part]) * gain
    back = np.zeros(whole + 3)
    back[0] = 1.0
    back[whole:whole + 3] -= tail
    out = lfilter([1.0], back, excite)
    return ends(out / max(np.max(np.abs(out)), 1e-9), 0.001, 0.03)


def bass(midi: int, seconds: float, rng, hard: float = 0.7) -> np.ndarray:
    """Upright bass: dark string, big wooden body, a finger that slides a little into the note."""
    raw = string(midi, seconds + 0.12, rng, sustain=2.6, dull=0.42, soft=500 + 900 * hard, where=0.16)
    t = np.arange(len(raw)) / RATE
    body = raw * 0.55 + ring(raw, 98, 40) * 1.2 + ring(raw, 196, 60) * 0.9 + ring(raw, 720, 260) * 0.35
    body += 0.5 * np.sin(2 * np.pi * hz(midi) * t) * np.exp(-2.2 * t) * (1 - np.exp(-60 * t))
    thump = band(rng.normal(0, 1, len(raw)), 60, 420) * np.exp(-70 * t) * 0.35 * hard
    damp = np.clip((seconds + 0.12 - t) / 0.1, 0, 1)
    return ends((body + thump) * damp, 0.003, 0.02) * 0.6


def guitar(midi: float, seconds: float, rng, *, shake: float = 5.2, depth: float = 0.35) -> np.ndarray:
    """Hollow electric guitar through a small warm amplifier with tremolo."""
    raw = string(midi, seconds, rng, sustain=4.2, dull=0.2, soft=1300, where=0.2)
    t = np.arange(len(raw)) / RATE
    amp = band(raw, 90, 3600, 2) + ring(raw, 420, 200) * 0.5 + ring(raw, 2100, 900) * 0.4
    amp = warm(amp * 1.2, 1.6)
    return ends(amp * (1 - depth * 0.5 * (1 + np.sin(2 * np.pi * shake * t))), 0.002, 0.08) * 0.5


# --- keys and bars ---

def epiano(midi: int, seconds: float, hard: float = 0.6) -> np.ndarray:
    """Electric piano: a tine and a tone bar; harder playing is brighter."""
    t = clock(seconds + 0.25)
    f = hz(midi)
    bite = hard * 1.7 * np.exp(-5.0 * t) + 0.22 * hard
    tone = np.sin(2 * np.pi * f * t + bite * np.sin(2 * np.pi * f * t))
    tine = np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * f * 14.0 * t) * np.exp(-22 * t)) * np.exp(-9 * t)
    sub = 0.18 * np.sin(2 * np.pi * f * 2.0 * t + 0.4) * np.exp(-4 * t)
    fade = np.exp(-(1.1 + midi / 90.0) * t)
    off = np.clip((seconds + 0.25 - t) / 0.22, 0, 1) ** 1.5
    return ends((tone * 0.8 + tine * 0.35 * hard + sub) * fade * off, 0.004, 0.02) * 0.4


def piano(midi: int, seconds: float, rng, hard: float = 0.5) -> np.ndarray:
    """Felt piano: three slightly different strings per note, stiff wire, soft hammer."""
    t = clock(seconds + 0.5)
    f = hz(midi)
    out = np.zeros_like(t)
    stiff = 0.0004 * (midi / 60.0) ** 3
    for tune in (-0.6, 0.0, 0.7):
        for n in range(1, 15):
            freq = f * n * np.sqrt(1 + stiff * n * n) * 2 ** (tune / 1200)
            if freq > 9000:
                break
            size = n ** -(2.1 - hard) * abs(np.sin(np.pi * n * 0.12)) * 2.2
            out += size * np.sin(2 * np.pi * freq * t + rng.uniform(0, 6)) \
                * (0.75 * np.exp(-(1.4 + 0.5 * n) * t * midi / 60) + 0.25 * np.exp(-(0.4 + 0.12 * n) * t))
    felt = band(rng.normal(0, 1, len(t)), 150, 1100) * np.exp(-90 * t) * 0.5
    off = np.clip((seconds + 0.5 - t) / 0.4, 0, 1) ** 2
    return ends((out / 3 + felt) * off, 0.003, 0.02) * 0.3


def vibes(midi: int, seconds: float, hard: float = 0.5, motor: float = 4.6) -> np.ndarray:
    """Vibraphone: a metal bar's own overtones and a slow turning fan."""
    t = clock(seconds + 0.6)
    f = hz(midi)
    wave = np.sin(2 * np.pi * f * t) * np.exp(-0.9 * t) + 0.28 * hard * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-3.5 * t) \
        + 0.10 * hard * np.sin(2 * np.pi * f * 10.2 * t) * np.exp(-14 * t)
    fan = 1 - 0.22 * (1 + np.sin(2 * np.pi * motor * t)) * np.clip(t * 4, 0, 1)
    off = np.clip((seconds + 0.6 - t) / 0.5, 0, 1)
    return ends(wave * fan * off, 0.002, 0.02) * 0.4


# --- air and bow ---

def brass(midi: float, seconds: float, rng, *, mute: bool = True, push: float = 0.7, fall: float = 0.0) -> np.ndarray:
    """Muted trumpets or trombones: overtones arrive one after another, a nasal mute, a little breath."""
    t = clock(seconds)
    out = np.zeros_like(t)
    for player in range(3):
        drift = rng.uniform(-5, 5) / 100 + 0.10 * np.sin(2 * np.pi * rng.uniform(4.8, 5.6) * t + rng.uniform(0, 6)) \
            * np.clip((t - 0.25) * 3, 0, 1)
        scoop = -0.6 * np.exp(-t * 28) - fall * np.clip((t - seconds * 0.55) / (seconds * 0.45), 0, 1) ** 2
        phase = 2 * np.pi * np.cumsum(hz(midi) * 2 ** ((drift + scoop) / 12)) / RATE
        for n in range(1, 18):
            if hz(midi) * n > 9000:
                break
            speak = 1 - np.exp(-t * (75 - 2.4 * n))
            out += n ** -(1.7 - 0.8 * push) * speak * np.sin(n * phase + player)
    if mute:
        out = ring(out, 1350, 500) * 1.5 + ring(out, 2700, 900) * 0.7 + band(out, None, 500) * 0.3
    else:
        out = band(out, None, 2600) + ring(out, 900, 500) * 0.6
    breath = band(rng.normal(0, 1, len(t)), 900, 4500) * 0.05
    shape = np.clip(t / 0.02, 0, 1) * (0.72 + 0.28 * np.exp(-7 * t)) * np.clip((seconds - t) / 0.05, 0, 1)
    return (out / 4 + breath) * shape * 0.3


def bows(midi: float, seconds: float, rng, *, attack: float = 0.5, bright: float = 1800) -> np.ndarray:
    """A small string section, stereo."""
    t = clock(seconds)
    out = np.zeros((len(t), 2))
    for player in range(7):
        bend = (rng.uniform(-7, 7) + 6 * np.sin(2 * np.pi * rng.uniform(4.6, 5.8) * t + rng.uniform(0, 6))) / 100
        phase = np.cumsum(hz(midi) * 2 ** (bend / 12)) / RATE + rng.uniform()
        saw = 2 * (phase % 1.0) - 1
        saw = band(saw, hz(midi) * 0.7, bright, 2)
        out += pan(saw, rng.uniform(-0.8, 0.8))
    shape = np.clip(t / attack, 0, 1) ** 1.3 * np.clip((seconds - t) / min(0.5, seconds * 0.4), 0, 1)
    return out / 7 * shape[:, None] * 0.6


# --- drums ---

def brush(rng, seconds: float = 0.22, hard: float = 0.6) -> np.ndarray:
    """Wire brush on a snare head."""
    t = clock(seconds)
    air = band(rng.normal(0, 1, len(t)), 900, 7500, 1) * np.exp(-t * 20) * (1 - np.exp(-t * 500))
    head = np.sin(2 * np.pi * 186 * t) * np.exp(-t * 34) * 0.45 + np.sin(2 * np.pi * 305 * t) * np.exp(-t * 46) * 0.2
    return ends(air * 0.8 + head * hard, 0.001, 0.02) * hard * 0.5


def swirl(rng, seconds: float) -> np.ndarray:
    """The brush stirring round between the beats."""
    t = clock(seconds)
    air = band(rng.normal(0, 1, len(t)), 1800, 6500, 1)
    return ends(air * np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 1.4, 0.01, 0.03) * 0.12


def ride(rng, seconds: float = 1.3, hard: float = 0.5) -> np.ndarray:
    """Ride cymbal: many metal tones close together and the stick's tick."""
    t = clock(seconds)
    out = np.zeros_like(t)
    for _ in range(34):
        f = rng.uniform(2600, 11500)
        out += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * rng.uniform(2.5, 9)) * rng.uniform(0.2, 1)
    out += 1.4 * np.sin(2 * np.pi * 3420 * t) * np.exp(-t * 11) * hard
    wash = band(rng.normal(0, 1, len(t)), 5000, 13000, 1) * np.exp(-t * 7) * 2
    tick = band(rng.normal(0, 1, len(t)), 2500, 9000) * np.exp(-t * 260) * 6 * hard
    return ends((out + wash + tick) / 22, 0.0005, 0.1) * 0.5


def hat(rng, hard: float = 0.5) -> np.ndarray:
    t = clock(0.09)
    return ends(band(rng.normal(0, 1, len(t)), 6000, 14000) * np.exp(-t * 70), 0.0005, 0.01) * hard * 0.5


def kick(hard: float = 0.7, seconds: float = 0.4) -> np.ndarray:
    t = clock(seconds)
    phase = 2 * np.pi * np.cumsum(48 + 62 * np.exp(-t * 42)) / RATE
    return ends(np.sin(phase) * np.exp(-t * 11) + 0.12 * np.sin(2 * np.pi * 900 * t) * np.exp(-t * 160), 0.001, 0.05) * hard


def tom(midi: float, rng, hard: float = 0.7) -> np.ndarray:
    t = clock(0.7)
    f = hz(midi)
    phase = 2 * np.pi * np.cumsum(f * (1 + 0.35 * np.exp(-t * 26))) / RATE
    skin = np.sin(phase) * np.exp(-t * 7) + 0.4 * np.sin(phase * 1.59) * np.exp(-t * 13) + 0.2 * np.sin(phase * 2.14) * np.exp(-t * 18)
    return ends(skin + band(rng.normal(0, 1, len(t)), 200, 2500) * np.exp(-t * 60) * 0.35, 0.001, 0.05) * hard * 0.6


def rim(rng) -> np.ndarray:
    t = clock(0.12)
    out = ring(rng.normal(0, 1, len(t)) * np.exp(-t * 500), 1750, 90) * 3 + np.sin(2 * np.pi * 820 * t) * np.exp(-t * 70) * 0.5
    return ends(out, 0.0005, 0.02) * 0.5


def snap(rng) -> np.ndarray:
    """Fingers, two people not quite together."""
    out = np.zeros(int(0.16 * RATE))
    for late, colour in ((0.0, 2300), (0.011, 1750)):
        t = np.clip(np.arange(len(out)) / RATE - late, 0, None)
        click = rng.normal(0, 1, len(out)) * np.exp(-t * 130) * (t > 0)
        out += ring(click, colour, 500) * 1.6 + band(click, 3000, 7000) * 0.2
    return ends(out, 0.0005, 0.02) * 0.6


def shaker(rng, hard: float = 0.4) -> np.ndarray:
    t = clock(0.11)
    return ends(band(rng.normal(0, 1, len(t)), 4500, 11000, 1) * np.sin(np.pi * t / 0.11) ** 2, 0.002, 0.01) * hard * 0.4


# --- rooms ---

def room(seconds: float, *, dark: float = 4500, early: float = 0.012, seed: int = 5) -> np.ndarray:
    """The echo of a place, stereo: first walls, then a tail whose highs die sooner."""
    rng = np.random.default_rng(seed)
    t = clock(seconds)
    tail = np.zeros((len(t), 2))
    for low, high, speed in ((80, 500, 5.2), (500, 2200, 6.9), (2200, dark * 1.6, 10.5)):
        tail += band(rng.normal(0, 1, (len(t), 2)), low, high, 1) * np.exp(-speed * t / seconds)[:, None]
    tail *= np.clip((t - early) / 0.03, 0, 1)[:, None]
    for _ in range(9):
        at = int(rng.uniform(early, early + 0.06) * RATE)
        tail[at, rng.integers(0, 2)] += rng.choice((-1, 1)) * rng.uniform(2, 5)
    return tail / np.sqrt(np.sum(tail ** 2) / 2)


def within(wave: np.ndarray, place: np.ndarray, amount: float, *, loop: bool = False) -> np.ndarray:
    """Puts a sound in a room. A loop's echo runs on into its own beginning."""
    if wave.ndim == 1:
        wave = np.stack([wave, wave], axis=1)
    wet = fftconvolve(wave, place, axes=0)
    if loop:
        n = len(wave)
        out = wave.copy()
        for start in range(0, len(wet), n):
            piece = wet[start:start + n]
            out[:len(piece)] += amount * piece
        return out
    dry = np.zeros_like(wet)
    dry[:len(wave)] = wave
    return dry + amount * wet


def smooth(points, n: int) -> np.ndarray:
    """A curve through (0..1 position, value) points."""
    xs, ys = zip(*points)
    return np.interp(np.linspace(0, 1, n), xs, ys)
