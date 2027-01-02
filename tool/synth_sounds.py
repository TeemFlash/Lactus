"""Synthesizes the game's 8-bit sound effects into assets/audio/.

Every sound is a square wave (plus a puff of seeded noise for the landing
thump) shaped by a short envelope, so the files are original and the same on
every run. Run from anywhere with numpy installed:

    python3 tool/synth_sounds.py
"""

from pathlib import Path
import wave

import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / 'assets' / 'audio'


def square(freq, duty=0.5):
    """A square wave following the per-sample frequencies in freq."""
    phase = np.cumsum(freq / SR) % 1.0
    return np.where(phase < duty, 1.0, -1.0)


def env(n, attack=0.004, release=None):
    """A quick linear attack and a squared fade over the release time."""
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    if release is None:
        release = t[-1]
    r = np.clip(1 - t / release, 0, 1) ** 2
    return a * r


def tone(f0, f1, dur, duty=0.5):
    """A square tone sliding from f0 to f1 Hz over dur seconds."""
    n = int(SR * dur)
    return square(np.linspace(f0, f1, n), duty), n


def write(name, x, vol):
    """Writes mono 16-bit PCM, with a tiny fade at the end against clicks."""
    x = np.clip(x * vol, -1, 1)
    x[-64:] *= np.linspace(1, 0, 64)
    data = (x * 32767).astype(np.int16)
    with wave.open(str(OUT / name), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# land: a soft low thump with a pitch drop and a puff of noise.
x, n = tone(260, 90, 0.11, 0.5)
noise = np.random.default_rng(3).uniform(-1, 1, n) * np.exp(
    -np.arange(n) / (SR * 0.012)
)
write('land.wav', (x * 0.55 + noise * 0.45) * env(n, 0.002, 0.11), 0.42)

# coin: two quick notes for a new island.
a, na = tone(988, 988, 0.06, 0.5)
b, nb = tone(1319, 1319, 0.16, 0.5)
write(
    'coin.wav',
    np.concatenate([a * env(na, 0.002, 0.09), b * env(nb, 0.002, 0.16)]),
    0.32,
)

# perfect: a bright rising arpeggio for a landing in the middle.
parts = []
for f, d in [(1047, 0.055), (1319, 0.055), (1568, 0.055), (2093, 0.18)]:
    s, ns = tone(f, f, d, 0.25)
    parts.append(s * env(ns, 0.002, d * 1.2))
write('perfect.wav', np.concatenate(parts), 0.3)

# warp: a wobbling rising sweep for a portal.
n = int(SR * 0.7)
t = np.arange(n) / SR
f = 180 * (2 ** (t / 0.7 * 2.6)) * (1 + 0.06 * np.sin(2 * np.pi * 14 * t))
write(
    'warp.wav',
    square(f, 0.4) * env(n, 0.02, 0.7) * (0.6 + 0.4 * np.sin(np.pi * t / 0.7)),
    0.28,
)
print(f'wrote land, coin, perfect and warp to {OUT}')
