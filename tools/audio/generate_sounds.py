"""Synthesizes the placeholder sound effects (task 2.17). Deterministic, no downloaded audio.

Usage: python tools/audio/generate_sounds.py
Writes mono 16-bit WAVs to assets/audio/sfx/. Every pitched sound is in C major.
"""
from pathlib import Path

import numpy as np
import soundfile as sf

RATE = 44100
PEAK = 10 ** (-3 / 20)  # -3 dBFS
FADE_S = 0.003
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"

G3, C4, E4, G4 = 196.00, 261.63, 329.63, 392.00
C5, D5, E5, G5, A5 = 523.25, 587.33, 659.25, 783.99, 880.00
C6, E6, G6 = 1046.50, 1318.51, 1567.98

MARIMBA = ((1.0, 1.0), (4.0, 0.25), (10.0, 0.06))
BELL = ((1.0, 1.0), (2.0, 0.5), (3.0, 0.25), (4.2, 0.12))
BRASS = ((1.0, 1.0), (2.0, 0.6), (3.0, 0.4), (4.0, 0.25), (5.0, 0.15))


def times(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def fade(wave: np.ndarray) -> np.ndarray:
    n = int(FADE_S * RATE)
    ramp = np.linspace(0.0, 1.0, n)
    wave[:n] *= ramp
    wave[-n:] *= ramp[::-1]
    return wave


def note(freq: float, seconds: float, partials=MARIMBA, decay: float = 8.0) -> np.ndarray:
    t = times(seconds)
    wave = sum(amp * np.sin(2 * np.pi * freq * ratio * t) for ratio, amp in partials)
    return fade(wave * np.exp(-decay * t))


def noise(seconds: float, decay: float, smooth: int, seed: int) -> np.ndarray:
    t = times(seconds)
    raw = np.random.default_rng(seed).uniform(-1.0, 1.0, len(t))
    soft = np.convolve(raw, np.ones(smooth) / smooth, mode="same")
    return fade(soft * np.exp(-decay * t))


def mix(*parts: tuple[float, np.ndarray]) -> np.ndarray:
    """Each part is (start in seconds, wave)."""
    length = max(int(start * RATE) + len(wave) for start, wave in parts)
    out = np.zeros(length)
    for start, wave in parts:
        at = int(start * RATE)
        out[at:at + len(wave)] += wave
    return out


def thump(seconds: float, high: float, low: float) -> np.ndarray:
    t = times(seconds)
    freq = low + (high - low) * np.exp(-30.0 * t)
    return fade(np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-16.0 * t))


def sounds() -> dict[str, np.ndarray]:
    return {
        # Success rises in pitch, failure falls (spec 12).
        "claim_done": mix((0.0, note(G4, 0.25)), (0.09, note(C5, 0.4))),
        "street_complete": mix(
            (0.0, note(C5, 0.3, BELL)), (0.11, note(E5, 0.3, BELL)),
            (0.22, note(G5, 0.3, BELL)), (0.33, note(C6, 0.7, BELL, 5.0))),
        "cash_pickup": mix((0.0, note(E6, 0.08, BELL, 25.0)), (0.05, note(G6, 0.18, BELL, 18.0))),
        "deposit": mix(
            (0.0, noise(0.06, 60.0, 4, 1)), (0.06, note(C6, 0.45, BELL, 7.0)),
            (0.06, 0.6 * note(E6, 0.45, BELL, 7.0))),
        "crack_hit": mix((0.0, 0.7 * noise(0.02, 200.0, 2, 2)), (0.0, note(A5, 0.12, MARIMBA, 30.0))),
        "crack_miss": mix((0.0, note(E4, 0.14, BRASS, 10.0)), (0.1, note(C4, 0.26, BRASS, 8.0))),
        "crack_success": mix(
            (0.0, noise(0.03, 120.0, 3, 3)), (0.04, note(G5, 0.2)), (0.13, note(C6, 0.2)),
            (0.22, note(E6, 0.45, BELL, 6.0))),
        "alarm": mix(*[
            (i * 0.14, note(A5 if i % 2 == 0 else D5, 0.14, BRASS, 2.0)) for i in range(7)]),
        "tackle_hit": mix((0.0, thump(0.25, 220.0, 55.0)), (0.0, 0.8 * noise(0.1, 40.0, 12, 4))),
        "rush_start": mix(*[
            (start, note(freq, length, BRASS, decay))
            for start, length, decay, freqs in (
                (0.0, 0.14, 6.0, (G3, C4)), (0.18, 0.14, 6.0, (G3, C4)),
                (0.36, 0.7, 2.5, (C4, E4, G4, C5)))
            for freq in freqs]),
    }


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, wave in sounds().items():
        wave = fade(wave * (PEAK / np.max(np.abs(wave))))
        sf.write(OUT / f"{name}.wav", wave, RATE, subtype="PCM_16")
        print(f"{name}.wav  {len(wave) / RATE:.2f} s")


if __name__ == "__main__":
    main()
