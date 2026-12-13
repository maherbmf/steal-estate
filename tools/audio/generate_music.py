"""Synthesizes the adaptive music: menu, main loop, Vault Rush and results, all in C major
or its relative A minor. Deterministic.

Usage: python tools/audio/generate_music.py
Writes menu.wav, loop.wav (the match), rush.wav and results.wav to assets/audio/music/
(mono, 22050 Hz), each made to repeat without a seam.
"""
from pathlib import Path

import numpy as np
import soundfile as sf

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "music"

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


# Menu: Am, F, C, G, slow and roomy.
MENU_CHORDS = [(45, (57, 60, 64)), (41, (57, 60, 65)), (48, (55, 60, 64)), (43, (55, 59, 62))] * 2
MENU_TUNES = [
    [(0, 69), (3, 72), (3.66, 76), (6, 74)],
    [(1, 72), (2.66, 69), (4, 65), (6, 69)],
    [(0, 67), (3, 72), (3.66, 74), (6, 76)],
    [(1, 74), (2.66, 71), (4, 67)],
    [(0, 76), (2, 72), (5, 69), (5.66, 72)],
    [(0, 77), (2.66, 76), (4, 72), (6, 69)],
    [(0, 76), (2, 79), (4, 76), (6, 72)],
    [(0, 74), (3, 67), (6, 71), (6.66, 74)],
]

# Vault Rush: the same four chords from Am, faster and busier.
RUSH_CHORDS = [(45, (57, 60, 64)), (41, (57, 60, 65)), (43, (59, 62, 67)), (43, (59, 62, 67))] * 2
RUSH_TUNES = [
    [(b * 0.5, n) for b, n in enumerate((81, 76, 72, 76, 81, 76, 84, 76, 81, 76, 72, 76, 83, 81, 79, 76))],
    [(b * 0.5, n) for b, n in enumerate((81, 77, 72, 77, 81, 77, 84, 77, 81, 77, 72, 77, 76, 77, 79, 81))],
    [(0, 79), (0.5, 79), (1.5, 83), (3, 86), (4, 79), (4.5, 79), (5.5, 83), (7, 86)],
    [(b * 0.5, n) for b, n in enumerate((67, 69, 71, 72, 74, 76, 77, 79, 81, 83, 84, 86, 88, 86, 83, 79))],
] * 2

# Results: a bouncy C, F, G, C.
RESULTS_CHORDS = [(48, (60, 64, 67)), (41, (60, 65, 69)), (43, (59, 62, 67)), (48, (60, 64, 67))] * 2
RESULTS_TUNES = [
    [(0, 72), (0.5, 76), (1, 79), (2, 84), (4, 79), (5, 76), (6, 79)],
    [(0, 77), (0.5, 81), (1, 84), (2, 81), (4, 77), (6, 81)],
    [(0, 79), (1, 83), (2, 86), (3.5, 83), (4, 79), (5, 74), (6, 79)],
    [(0, 84), (1, 79), (2, 76), (3, 79), (4, 84)],
] * 2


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


def noise_hit(rng, seconds: float, decay: float) -> np.ndarray:
    hit = rng.uniform(-1, 1, int(seconds * RATE))
    return np.diff(hit, prepend=0.0) * np.exp(-decay * np.arange(len(hit)) / RATE)


def kick() -> np.ndarray:
    t = np.arange(int(0.18 * RATE)) / RATE
    pitch = 45.0 + 110.0 * np.exp(-35.0 * t)
    wave = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-18.0 * t)
    wave[-100:] *= np.linspace(1, 0, 100)
    return wave


def render(name: str, bpm: float, chords, tunes, style: str) -> None:
    beat_s = 60.0 / bpm
    length = int(len(chords) * 8 * beat_s * RATE)
    track = np.zeros(length)
    rng = np.random.default_rng(7)

    def add(beat: float, wave: np.ndarray, gain: float) -> None:
        at = int(beat * beat_s * RATE)
        # Tails wrap round to the start, so the loop has no seam.
        track[(at + np.arange(len(wave))) % length] += gain * wave

    for index, ((bass, chord), tune) in enumerate(zip(chords, tunes)):
        start = index * 8
        for beat in range(8):
            if style == "menu":
                # A lazy walking bass with soft brushes.
                if beat % 2 == 0:
                    add(start + beat, tone(bass if beat % 4 == 0 else bass + 7, 0.8, ((1, 1.0), (2, 0.2)), 4.0), 0.42)
                add(start + beat + 0.66, noise_hit(rng, 0.08, 45.0), 0.05)
                continue
            low = bass if beat % 4 in (0, 1) else bass + 7
            add(start + beat, tone(low, 0.45, ((1, 1.0), (2, 0.3)), 7.0), 0.5)
            add(start + beat + 0.5, tone(low + 12, 0.1, ((1, 1.0),), 30.0), 0.06)
            add(start + beat + 0.5, noise_hit(rng, 0.05, 90.0), 0.10 if beat % 2 else 0.06)
            if style in ("rush", "results"):
                if style == "rush" or beat % 2 == 0:
                    add(start + beat, kick(), 0.55)
                add(start + beat + 0.25, noise_hit(rng, 0.03, 140.0), 0.05)
                add(start + beat + 0.75, noise_hit(rng, 0.03, 140.0), 0.05)
            if style == "rush":
                # Driving eighth notes in the bass and a ticking clock on top.
                add(start + beat + 0.5, tone(low, 0.2, ((1, 1.0), (2, 0.5), (3, 0.25)), 14.0), 0.32)
                add(start + beat, tone(96, 0.05, ((1, 1.0),), 80.0), 0.07)
        if style == "menu":
            for beat in (0, 4):
                for midi in chord:
                    add(start + beat + 0.02, tone(midi, 1.6, ((1, 1.0), (2, 0.2)), 2.5), 0.09)
        else:
            for beat in (1, 3, 5, 7):
                for midi in chord:
                    add(start + beat, tone(midi, 0.22, ((1, 1.0), (3, 0.2)), 14.0), 0.11)
        for beat, midi in tune:
            add(start + beat, tone(midi, 0.6, ((1, 1.0), (4, 0.18), (10, 0.04)), 6.0), 0.26)

    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.wav"
    sf.write(path, track * (10 ** (-6 / 20) / np.max(np.abs(track))), RATE, subtype="PCM_16")
    print(f"{path.name}  {length / RATE:.1f} s  {path.stat().st_size // 1024} KB")


def main() -> None:
    render("loop", 104.0, CHORDS, TUNES, "match")
    render("menu", 88.0, MENU_CHORDS, MENU_TUNES, "menu")
    render("rush", 138.0, RUSH_CHORDS, RUSH_TUNES, "rush")
    render("results", 116.0, RESULTS_CHORDS, RESULTS_TUNES, "results")


if __name__ == "__main__":
    main()
