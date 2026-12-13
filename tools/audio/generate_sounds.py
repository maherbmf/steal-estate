"""Synthesizes the placeholder sound effects (task 2.17). Deterministic, no downloaded audio.

Usage: python tools/audio/generate_sounds.py
Writes mono 16-bit WAVs to assets/audio/sfx/. Every pitched sound is in C major.
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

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


def sweep(seconds: float, start: float, end: float, decay: float, partials=((1.0, 1.0),)) -> np.ndarray:
    """A tone gliding from one pitch to another."""
    t = times(seconds)
    phase = 2 * np.pi * np.cumsum(np.geomspace(start, end, len(t))) / RATE
    wave = sum(amp * np.sin(ratio * phase) for ratio, amp in partials)
    return fade(wave * np.exp(-decay * t))


def run(step: float, freqs: tuple[float, ...], seconds: float, partials=MARIMBA,
        decay: float = 12.0) -> np.ndarray:
    """Notes one after another, `step` seconds apart."""
    return mix(*[(i * step, note(freq, seconds, partials, decay)) for i, freq in enumerate(freqs)])


def quiet_sounds() -> dict[str, tuple[float, np.ndarray]]:
    """Name -> (peak in dB below the loud sounds, wave)."""
    return {
        "ui_click": (-15.0, note(C6, 0.05, MARIMBA, 70.0)),
        "ui_focus": (-22.0, note(G5, 0.04, MARIMBA, 80.0)),
        "card_draw": (-10.0, mix((0.0, noise(0.09, 30.0, 6, 5)), (0.05, 0.5 * note(E6, 0.1, MARIMBA, 30.0)))),
        "card_play": (-12.0, mix((0.0, noise(0.05, 60.0, 3, 6)), (0.02, note(G5, 0.1, MARIMBA, 30.0)))),
        "action_start": (-14.0, run(0.05, (C5, E5), 0.08, decay=30.0)),
        "grapple": (-8.0, mix(
            (0.0, sweep(0.22, G3, G5, 6.0)), (0.2, 0.6 * noise(0.03, 120.0, 2, 7)),
            (0.2, note(G5, 0.1, BELL, 30.0)))),
        "zip": (-9.0, mix((0.0, sweep(0.3, C5, C6, 5.0, BRASS)), (0.0, noise(0.3, 8.0, 8, 8)))),
        "smoke": (-8.0, noise(0.6, 6.0, 24, 9)),
        "dart_fire": (-9.0, mix((0.0, noise(0.06, 50.0, 3, 10)), (0.0, sweep(0.12, C6, C5, 25.0)))),
        "dart_hit": (-8.0, mix((0.0, thump(0.1, 400.0, 150.0)), (0.04, sweep(0.25, E5, E4, 10.0)))),
        "trap_set": (-11.0, run(0.07, (E5, G4), 0.06, decay=50.0)),
        "glue": (-6.0, mix((0.0, sweep(0.3, G4, G3 / 2, 8.0, BRASS)), (0.0, noise(0.15, 20.0, 30, 11)))),
        "splash": (-7.0, mix((0.0, noise(0.4, 10.0, 6, 12)), (0.05, 0.4 * sweep(0.2, C4, G3, 14.0)))),
        "drop_incoming": (-8.0, mix((0.0, sweep(0.5, C6, C5, 2.0)), (0.5, note(G5, 0.3, BELL, 9.0)))),
        "drop_landed": (-7.0, mix((0.0, thump(0.3, 180.0, 45.0)), (0.0, 0.5 * noise(0.12, 35.0, 16, 13)))),
        "drop_taken": (-8.0, run(0.07, (E5, G5, C6), 0.2, BELL)),
        "toll": (-8.0, run(0.09, (E6, C6, G5), 0.14, BELL, 18.0)),
        "debt": (-9.0, run(0.12, (G4, E4), 0.2, BRASS, 10.0)),
        "tax_day": (-8.0, run(0.14, (C5, G4, E4), 0.25, BRASS, 9.0)),
        "collector": (-10.0, run(0.08, (G5, A5, G5, A5), 0.08, BRASS, 25.0)),
        "collector_failed": (-10.0, sweep(0.3, G5, C4, 7.0, BRASS)),
        "tackle_start": (-10.0, mix((0.0, noise(0.15, 18.0, 10, 14)), (0.0, sweep(0.15, C4, G4, 14.0)))),
        "knockdown": (-6.0, mix((0.0, thump(0.3, 160.0, 40.0)), (0.08, sweep(0.3, C5, C4, 8.0)))),
        "deed_taken": (-8.0, mix((0.0, noise(0.08, 40.0, 5, 15)), (0.05, run(0.08, (C5, G5), 0.18)))),
        "deed_banked": (-7.0, run(0.1, (G5, C6, E6), 0.35, BELL, 9.0)),
        "deed_returned": (-10.0, run(0.11, (E5, C5), 0.3, BELL, 9.0)),
        "swapped": (-9.0, mix((0.0, sweep(0.16, C5, G5, 8.0)), (0.14, sweep(0.16, G5, C5, 8.0)))),
        "big_job": (-6.0, run(0.16, (C4, E4, G4, E4), 0.25, BRASS, 7.0)),
        "sudden_death": (-6.0, run(0.2, (G4, G4, C5), 0.35, BRASS, 6.0)),
        "match_start": (-6.0, run(0.12, (C5, E5, G5, C6), 0.4, BELL, 7.0)),
        "player_away": (-13.0, run(0.1, (G4, C4), 0.15)),
        "player_back": (-13.0, run(0.1, (C4, G4), 0.15)),
    }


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


def tinkle(seed: int, count: int, seconds: float) -> np.ndarray:
    """Loose coins knocking together."""
    rng = np.random.default_rng(seed)
    return mix(*[
        (rng.uniform(0.0, seconds),
         rng.uniform(0.4, 1.0) * note(rng.uniform(2600.0, 4600.0), 0.06, BELL, 60.0))
        for _ in range(count)])


def band(wave: np.ndarray, low: float, high: float) -> np.ndarray:
    sos = signal.butter(3, (low, high), "bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, wave)


def oink() -> np.ndarray:
    """A toy pig: two nasal, buzzy grunts that bend upwards."""
    buzz = tuple((float(k), 1.0 / k ** 0.6) for k in range(1, 16))
    first = band(sweep(0.11, 170.0, 260.0, 6.0, buzz), 500.0, 1700.0)
    second = band(sweep(0.16, 200.0, 330.0, 7.0, buzz), 600.0, 2000.0)
    return fade(mix((0.0, first), (0.13, second)))


def gun_sounds() -> dict[str, tuple[float, np.ndarray]]:
    """Cartoon weapons: coins, a safe door, a pouch thump and a till."""
    return {
        "gun_oinkers": (-10.0, mix((0.0, tinkle(61, 3, 0.07)), (0.0, noise(0.04, 60.0, 2, 62)))),
        "gun_vaultie": (-4.0, mix((0.0, thump(0.35, 190.0, 40.0)), (0.0, noise(0.22, 18.0, 6, 63)))),
        "gun_sackett": (-7.0, mix((0.0, thump(0.18, 260.0, 90.0)), (0.02, tinkle(64, 4, 0.15)))),
        "gun_ching": (-6.0, mix((0.0, noise(0.08, 45.0, 1, 65)), (0.0, sweep(0.1, C6, C5, 30.0)),
                                (0.04, note(C6 * 2, 0.18, decay=22.0)))),
        "reload_oinkers": (-10.0, mix((0.0, tinkle(66, 10, 0.6)), (0.65, thump(0.08, 300.0, 120.0)))),
        "reload_vaultie": (-9.0, mix((0.0, noise(0.1, 30.0, 8, 67)), (0.5, thump(0.15, 140.0, 60.0)),
                                     (1.0, thump(0.2, 110.0, 45.0)))),
        "reload_sackett": (-10.0, mix((0.0, noise(0.25, 10.0, 14, 68)), (0.4, tinkle(69, 6, 0.3)))),
        "reload_ching": (-8.0, mix((0.0, thump(0.1, 220.0, 90.0)), (0.25, note(C6, 0.3, decay=9.0)),
                                   (0.37, note(C6 * 1.5, 0.45, decay=7.0)))),
        "pouch_burst": (-5.0, mix((0.0, thump(0.25, 150.0, 45.0)), (0.0, tinkle(70, 14, 0.4)))),
        "hit_marker": (-9.0, note(C6 * 1.5, 0.07, decay=50.0)),
    }


def character_sounds() -> dict[str, tuple[float, np.ndarray]]:
    """Object noises only (spec 10.3): steps and knockdowns for each character."""
    clank = ((1.0, 1.0), (2.76, 0.6), (5.4, 0.35), (8.9, 0.2))
    return {
        "oinkers_oink": (-8.0, oink()),
        "oinkers_step": (-19.0, tinkle(21, 4, 0.05)),
        "oinkers_down": (-7.0, mix((0.0, oink()), (0.12, tinkle(22, 16, 0.4)))),
        "vaultie_step": (-17.0, mix((0.0, thump(0.09, 190.0, 80.0)), (0.0, 0.25 * note(420.0, 0.07, clank, 60.0)))),
        "vaultie_down": (-6.0, mix(
            (0.0, thump(0.35, 150.0, 40.0)), (0.0, 0.6 * note(180.0, 0.5, clank, 9.0)),
            *[(0.3 + 0.06 * i, 0.5 * noise(0.015, 250.0, 2, 30 + i)) for i in range(6)])),
        "sackett_step": (-17.0, band(noise(0.11, 28.0, 2, 23), 1200.0, 6000.0)),
        "sackett_down": (-7.0, mix(
            (0.0, thump(0.2, 130.0, 50.0)), (0.0, noise(0.35, 9.0, 5, 24)),
            (0.12, 0.35 * sweep(0.3, 900.0, 300.0, 6.0)))),
        "ching_step": (-20.0, mix((0.0, noise(0.02, 180.0, 2, 25)), (0.012, 0.5 * note(E6, 0.07, BELL, 55.0)))),
        "ching_down": (-6.0, mix(
            (0.0, noise(0.07, 40.0, 4, 26)), (0.07, thump(0.12, 300.0, 120.0)),
            (0.1, note(E6, 0.12, BELL, 20.0)), (0.2, note(G6, 0.55, BELL, 6.0)))),
        "crack_tick": (-18.0, mix((0.0, noise(0.012, 350.0, 2, 27)), (0.0, 0.4 * note(C6, 0.03, MARIMBA, 150.0)))),
        "get_up": (-12.0, mix((0.0, sweep(0.18, C4, C5, 7.0)), (0.15, note(G5, 0.14, MARIMBA, 24.0)))),
        "toll_received": (-8.0, run(0.09, (G5, C6, E6), 0.14, BELL, 18.0)),
        "owner_alert": (-6.0, run(0.1, (C6, G5, C6, G5), 0.11, BRASS, 8.0)),
        "countdown_tick": (-9.0, note(C6, 0.09, BELL, 40.0)),
        "win": (-5.0, mix(
            (0.0, run(0.13, (C5, E5, G5), 0.3, BRASS, 8.0)),
            *[(0.4, note(freq, 0.8, BELL, 4.0)) for freq in (C5, E5, G5, C6)])),
        "lose": (-7.0, mix(
            (0.0, run(0.2, (G4, E4, D5 / 2), 0.3, BRASS, 8.0)),
            (0.6, sweep(0.5, C4, G3, 4.0, BRASS)))),
    }


def radio(wave: np.ndarray, seed: int) -> np.ndarray:
    """A police-scanner sound: squelch click, narrow band, light distortion, hiss and tail."""
    body = mix((0.09, wave / np.max(np.abs(wave))))
    body = np.concatenate((body, np.zeros(int(0.1 * RATE))))
    hiss = np.random.default_rng(seed).uniform(-1.0, 1.0, len(body))
    body = np.tanh(2.2 * body) + 0.07 * hiss
    squelch = noise(0.05, 30.0, 1, seed + 1)
    body[:len(squelch)] += 1.2 * squelch
    body[-len(squelch):] += 0.9 * squelch
    return fade(band(body, 320.0, 3100.0))


def announcer_stings() -> dict[str, tuple[float, np.ndarray]]:
    """Radio stings in place of spoken lines: one short motif per big moment."""
    def motif(step: float, *freqs: float) -> np.ndarray:
        return run(step, freqs, step * 1.6, BRASS, 5.0)

    motifs = {
        "announce_breakin": motif(0.11, A5, D5, A5, D5, A5),
        "announce_street": motif(0.12, C5, E5, G5, C6, G5, C6),
        "announce_bigjob": motif(0.17, G4, G4, E4, C4),
        "announce_drop": mix((0.0, sweep(0.45, C6, G4, 2.0)), (0.45, motif(0.09, G5, G5))),
        "announce_rush": motif(0.09, G4, C5, E5, G4, C5, E5, G5),
        "announce_countdown": motif(0.2, C6, C6, C6),
        "announce_winner": motif(0.14, G4, C5, E5, G5, E5, G5, C6),
    }
    return {name: (-6.0, radio(wave, 100 + 2 * i)) for i, (name, wave) in enumerate(motifs.items())}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    loud = {name: (0.0, wave) for name, wave in sounds().items()}
    for name, (level_db, wave) in (loud | quiet_sounds() | character_sounds() | gun_sounds() | announcer_stings()).items():
        wave = fade(wave * (PEAK * 10 ** (level_db / 20) / np.max(np.abs(wave))))
        sf.write(OUT / f"{name}.wav", wave, RATE, subtype="PCM_16")
        print(f"{name}.wav  {len(wave) / RATE:.2f} s")


if __name__ == "__main__":
    main()
