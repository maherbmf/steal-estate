"""Synthesizes the background loop: a light sneaky tune in C major. Deterministic.

Usage: python tools/audio/generate_music.py
Writes assets/audio/music/loop.wav (mono, 22050 Hz), made to repeat without a seam.
"""
from pathlib import Path

import numpy as np
import soundfile as sf

RATE = 22050
BEAT = 60.0 / 104.0
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "music" / "loop.wav"

# Two bars each: C, Am, F, G, twice.
CHORDS = [(48, (60, 64, 67)), (45, (57, 60, 64)), (41, (57, 60, 65)), (43, (59, 62, 67))] * 2
# (beat within the two bars, note), one phrase per chord; None lets the backing breathe.
TUNES = [
    [(0, 76), (1.5, 79), (2, 76), (3, 72), (5, 74), (6, 76)],
    [(0, 72), (1.5, 76), (2, 72), (3, 69), (5, 71), (6, 72)],
    [(0, 69), (1, 72), (2, 77), (3.5, 76), (4, 72), (6, 69)],
    [(0, 71), (1, 74), (2, 79), (4, 77), (5, 74), (6.5, 71)],
    [(0, 84), (1.5, 83), (2, 79), (4, 76), (5, 79)],
    [(0, 81), (1.5, 79), (2, 76), (4, 72), (5, 76)],
    [(0, 77), (1, 76), (2, 74), (3, 72), (4, 69), (6, 72)],
    [(0, 74), (1, 71), (2, 67), (4, 71), (5, 74), (6, 77), (7, 79)],
]


def freq(midi: int) -> float:
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def tone(midi: int, seconds: float, partials, decay: float) -> np.ndarray:
    t = np.arange(int(seconds * RATE)) / RATE
    wave = sum(amp * np.sin(2 * np.pi * freq(midi) * ratio * t) for ratio, amp in partials)
    wave *= np.exp(-decay * t)
    ramp = int(0.005 * RATE)
    wave[:ramp] *= np.linspace(0, 1, ramp)
    wave[-ramp:] *= np.linspace(1, 0, ramp)
    return wave


def main() -> None:
    length = int(len(CHORDS) * 8 * BEAT * RATE)
    track = np.zeros(length)
    rng = np.random.default_rng(7)

    def add(beat: float, wave: np.ndarray, gain: float) -> None:
        at = int(beat * BEAT * RATE)
        # Tails wrap round to the start, so the loop has no seam.
        track[(at + np.arange(len(wave))) % length] += gain * wave

    for index, ((bass, chord), tune) in enumerate(zip(CHORDS, TUNES)):
        start = index * 8
        for beat in range(8):
            low = bass if beat % 4 in (0, 1) else bass + 7
            add(start + beat, tone(low, 0.45, ((1, 1.0), (2, 0.3)), 7.0), 0.5)
            add(start + beat + 0.5, tone(low + 12, 0.1, ((1, 1.0),), 30.0), 0.06)
            tick = rng.uniform(-1, 1, int(0.05 * RATE))
            tick = np.diff(tick, prepend=0.0) * np.exp(-90 * np.arange(len(tick)) / RATE)
            add(start + beat + 0.5, tick, 0.10 if beat % 2 else 0.06)
        for beat in (1, 3, 5, 7):
            for midi in chord:
                add(start + beat, tone(midi, 0.22, ((1, 1.0), (3, 0.2)), 14.0), 0.11)
        for beat, midi in tune:
            add(start + beat, tone(midi, 0.6, ((1, 1.0), (4, 0.18), (10, 0.04)), 6.0), 0.26)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sf.write(OUT, track * (10 ** (-6 / 20) / np.max(np.abs(track))), RATE, subtype="PCM_16")
    print(f"{OUT.name}  {length / RATE:.1f} s  {OUT.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
