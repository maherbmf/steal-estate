"""What the effects are made of: struck things, broken things, air, water, cloth, creaks and throats."""
import numpy as np

import band as b
from band import RATE, band, clock, ends, level, ring


def noise(rng, seconds: float) -> np.ndarray:
    return rng.normal(0, 1, int(seconds * RATE))


def struck(seconds: float, tones, dull: float = 0.0, rng=None) -> np.ndarray:
    """A thing that rings: (frequency, loudness, fade per second) for each of its tones."""
    t = clock(seconds)
    out = sum(size * np.sin(2 * np.pi * f * t + i) * np.exp(-fade * t) for i, (f, size, fade) in enumerate(tones))
    if rng is not None:
        out = out + band(noise(rng, seconds), 300, 5000) * np.exp(-t * 320) * (0.5 - dull * 0.4)
    return ends(out, 0.0006, 0.02)


def wood(f: float, seconds: float, rng, fade: float = 34) -> np.ndarray:
    return struck(seconds, [(f, 1, fade), (f * 2.57, 0.45, fade * 1.6), (f * 4.9, 0.2, fade * 2.4)], rng=rng)


def metal(f: float, seconds: float, rng, fade: float = 9) -> np.ndarray:
    return struck(seconds, [(f, 1, fade), (f * 1.52, 0.6, fade * 1.2), (f * 2.31, 0.55, fade * 1.5), (f * 3.17, 0.4, fade * 2),
                            (f * 4.4, 0.3, fade * 2.6), (f * 5.9, 0.2, fade * 3.4)], rng=rng)


def bell(f: float, seconds: float, fade: float = 1.6) -> np.ndarray:
    """A cast bell: hum, strike, minor third, fifth, octave."""
    return struck(seconds, [(f * 0.5, 0.5, fade * 0.5), (f, 0.8, fade), (f * 1.19, 0.5, fade * 1.3), (f * 1.5, 0.35, fade * 1.6),
                            (f * 2.0, 0.6, fade * 1.5), (f * 2.74, 0.25, fade * 3), (f * 3.76, 0.15, fade * 4.5), (f * 5.1, 0.1, fade * 7)])


def coin(f: float, seconds: float, rng, fade: float = 16) -> np.ndarray:
    """A heavy old coin: several close high tones, and it settles."""
    out = struck(seconds, [(f, 1, fade), (f * 1.07, 0.7, fade * 1.1), (f * 2.13, 0.6, fade * 1.5), (f * 2.71, 0.35, fade * 1.9),
                           (f * 3.46, 0.25, fade * 2.6)], rng=rng)
    return out * 0.6


def thud(f: float, seconds: float, rng, fade: float = 15, dirt: float = 0.5) -> np.ndarray:
    """Weight meeting the ground."""
    t = clock(seconds)
    low = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.3 * np.exp(-t * 45))) / RATE) * np.exp(-t * fade)
    slap = band(noise(rng, seconds), 90, 1300, 1) * np.exp(-t * fade * 2.2) * dirt
    return ends(b.warm(low + slap, 1.5), 0.001, 0.04)


def crumbs(seconds: float, rng, count: int, size: float = 1.0, lean: float = 2.0) -> np.ndarray:
    """Bricks, mortar and gravel coming down: many small knocks, fewer as time passes."""
    out = np.zeros(int(seconds * RATE) + RATE // 4)
    for _ in range(count):
        at = int(seconds * rng.random() ** lean * 0.95 * RATE)
        f = rng.uniform(240, 1900) / size
        piece = struck(0.09, [(f, 1, 60), (f * 1.83, 0.6, 85), (f * 3.1, 0.4, 120)], rng=rng) * rng.uniform(0.1, 1) ** 2
        out[at:at + len(piece)] += piece
    return ends(out[:int(seconds * RATE)], 0.001, 0.05)


def whoosh(seconds: float, rng, points, width: float = 0.7, shape=((0, 0), (0.45, 1), (1, 0))) -> np.ndarray:
    """Moving air. points: how high it sounds over time."""
    n = int(seconds * RATE)
    centre = b.smooth(points, n)
    air = noise(rng, seconds)
    out, size, hop = np.zeros(n + 1024), 1024, 256
    window = np.hanning(size)
    freqs = np.fft.rfftfreq(size, 1 / RATE)
    for start in range(0, n - size, hop):
        spectrum = np.fft.rfft(air[start:start + size] * window)
        spectrum *= np.exp(-(np.log2(np.maximum(freqs, 1) / centre[start + size // 2]) / width) ** 2)
        out[start:start + size] += np.fft.irfft(spectrum) * window
    return ends(out[:n] * b.smooth(shape, n), 0.004, 0.02)


def creak(seconds: float, rng, rate, tones=((310, 60), (690, 90), (1250, 160), (2300, 300)), rough: float = 0.25) -> np.ndarray:
    """Old timber or a hinge under load: it sticks and slips, faster or slower over time."""
    n = int(seconds * RATE)
    speed = b.smooth(rate, n)
    out = np.zeros(n)
    at = 0.0
    while at < n:
        out[int(at)] = rng.uniform(0.5, 1) * rng.choice((1, 1, -0.6))
        at += RATE / speed[int(at)] * rng.uniform(1 - rough, 1 + rough)
    return ends(sum(ring(out, f, width) * 3 for f, width in tones), 0.01, 0.04)


def cloth(seconds: float, rng, folds: int = 3) -> np.ndarray:
    """A heavy coat."""
    n = int(seconds * RATE)
    shape = np.zeros(n)
    t = np.linspace(0, 1, n)
    for _ in range(folds):
        shape += rng.uniform(0.4, 1) * np.exp(-((t - rng.uniform(0.15, 0.75)) / rng.uniform(0.06, 0.14)) ** 2)
    grain = 0.6 + 0.4 * np.repeat(rng.uniform(0, 1, n // 90 + 1), 90)[:n]
    return ends(band(noise(rng, seconds), 350, 3400, 1)[:n] * shape * grain, 0.005, 0.03)


def paper(seconds: float, rng) -> np.ndarray:
    n = int(seconds * RATE)
    grain = np.repeat(rng.uniform(0, 1, n // 60 + 1) ** 3, 60)[:n]
    return ends(band(noise(rng, seconds), 1500, 8000, 1)[:n] * grain * np.sin(np.pi * np.linspace(0, 1, n)) ** 0.7, 0.002, 0.02)


def water(seconds: float, rng, bubbles: int) -> np.ndarray:
    out = band(noise(rng, seconds), 250, 3800, 1) * b.smooth(((0, 0), (0.03, 1), (0.25, 0.45), (1, 0)), int(seconds * RATE)) * 0.8
    for _ in range(bubbles):
        long = rng.uniform(0.04, 0.16)
        t = clock(long)
        f = rng.uniform(180, 900)
        piece = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * t / long)) / RATE) * np.exp(-t * 30) * rng.uniform(0.2, 0.9)
        at = int(rng.random() ** 1.4 * (seconds - long) * RATE)
        out[at:at + len(piece)] += piece
    return ends(out, 0.002, 0.08)


def rattle(seconds: float, rng, count: int, make, lean: float = 1.0) -> np.ndarray:
    """Many copies of one small sound, scattered."""
    out = np.zeros(int(seconds * RATE) + RATE)
    for _ in range(count):
        piece = make() * rng.uniform(0.25, 1)
        at = int(rng.random() ** lean * seconds * 0.8 * RATE)
        out[at:at + len(piece)] += piece
    return ends(out[:int(seconds * RATE)], 0.001, 0.12)


# A mouth: the five loud regions of a vowel, as (frequency, width, loudness).
VOWELS = {
    "ah": ((620, 80, 1), (1080, 90, 0.5), (2400, 120, 0.25), (2900, 130, 0.2), (3400, 140, 0.1)),
    "oh": ((420, 60, 1), (760, 80, 0.4), (2350, 110, 0.12), (2800, 130, 0.12), (3300, 140, 0.05)),
    "oo": ((300, 50, 1), (640, 70, 0.2), (2200, 110, 0.05), (2700, 120, 0.05), (3200, 140, 0.03)),
    "eh": ((480, 70, 1), (1600, 90, 0.45), (2450, 120, 0.3), (3000, 130, 0.2), (3500, 140, 0.1)),
}


def throat(seconds: float, rng, pitch, vowels, *, size: float = 1.0, rasp: float = 0.2, breath: float = 0.1,
           shake: float = 0.25, loop: bool = False) -> np.ndarray:
    """A voice. pitch: points in Hz; vowels: (position, name); size above 1 is a bigger body."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    wobble = round(5.4 * seconds) / seconds if loop else 5.4
    slow = np.interp(np.arange(n), np.arange(0, n + 900, 900), rng.normal(0, 1, len(np.arange(0, n + 900, 900))))
    if loop:
        slow *= np.sin(np.pi * t / seconds)
    f = b.smooth(pitch, n) * 2 ** ((shake * np.sin(2 * np.pi * wobble * t) + 0.12 * slow) / 12)
    if loop:
        f *= round(f.mean() * seconds) / (f.mean() * seconds)
    phase = np.cumsum(f) / RATE
    turn = phase % 1.0
    # The folds open slowly and shut at once; every second push is a little weaker, which is the rasp.
    push = np.where(turn < 0.62, 0.5 - 0.5 * np.cos(np.pi * turn / 0.62), np.maximum(0, np.cos(np.pi * (turn - 0.62) / 0.3)) * (turn < 0.77))
    push = push * (1 - rasp * ((phase.astype(int) % 2) == 0))
    source = np.diff(push, prepend=push[0]) * 60 + rng.normal(0, 1, n) * breath * push
    if loop:
        source = np.tile(source, 2)
    out = np.zeros(len(source))
    places = [p for p, _ in vowels]
    for index in range(5):
        for k, (place, name) in enumerate(vowels):
            freq, width, gain = VOWELS[name][index]
            weight = np.interp(np.linspace(0, 1, n), places, [1.0 if j == k else 0.0 for j in range(len(places))]) if len(places) > 1 else np.ones(n)
            if loop:
                weight = np.tile(weight, 2)
            out += ring(source, freq / size, width) * gain * weight * 3
    if loop:
        return out[n:]
    return ends(out, 0.03, 0.06)


def put(seconds: float, *pieces) -> np.ndarray:
    """Layers: (start in seconds, sound, loudness)."""
    out = np.zeros(int(seconds * RATE))
    for at, wave, gain in pieces:
        start = int(at * RATE)
        part = wave[:max(len(out) - start, 0)]
        out[start:start + len(part)] += level(part, 0) * gain
    return out
