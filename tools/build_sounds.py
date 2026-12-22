"""Builds the night sounds of the dorm from noise and sine waves.

Usage: python tools/build_sounds.py [name ...]   (needs numpy and ffmpeg)
With names, only those files are written.
"""

import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "night"
rng = np.random.default_rng(333)


def band(x, low, high):
    """Keeps the frequencies between low and high, with soft edges."""
    spectrum = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = 1 / (1 + (f / high) ** 6)
    if low:
        gain *= 1 - 1 / (1 + (f / low) ** 6)
    return np.fft.irfft(spectrum * gain, len(x))


def noise(seconds):
    return rng.standard_normal(int(seconds * RATE))


def hall(x, seconds, wet):
    """A long empty corridor: the tail loses its high notes first."""
    t = np.arange(int(seconds * RATE)) / RATE
    tail = band(rng.standard_normal(len(t)), 90, 1300) * np.exp(-5.5 * t / seconds)
    size = len(x) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    dry = np.pad(x, (0, size - len(x)))
    return dry * (1 - wet) + echo / np.abs(echo).max() * np.abs(x).max() * wet


def thump(pitch, decay, seconds=0.5):
    t = np.arange(int(seconds * RATE)) / RATE
    attack = np.minimum(t / 0.006, 1)
    body = np.sin(2 * np.pi * pitch * t * (1 - 0.25 * t)) * np.exp(-t * decay)
    return attack * (body + 0.35 * band(noise(seconds), 80, 700) * np.exp(-t * decay * 2))


def place(length, events):
    x = np.zeros(int(length * RATE))
    for at, sound in events:
        i = int(at * RATE)
        x[i : i + len(sound)] += sound[: len(x) - i]
    return x


def save(name, x, peak, ogg=True):
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        return
    x = x - x.mean()
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        target = path.with_suffix(".ogg")
        command = ["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "3", target]
        subprocess.run(command, check=True)
        path.unlink()


OUT.mkdir(parents=True, exist_ok=True)

# Whole periods and circular filtering keep both loops free of clicks.
t = np.arange(16 * RATE) / RATE
swell = 0.75 + 0.25 * np.sin(2 * np.pi * t / 16)
tone = band(noise(16), 25, 170) * swell
tone = tone / tone.std() + 0.5 * np.sin(2 * np.pi * 50 * t) + 0.35 * np.sin(2 * np.pi * 50.25 * t)
tone += 0.12 * band(noise(16), 300, 900) / 0.2 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 8))
save("room_tone", tone, -9)

t = np.arange(4 * RATE) / RATE
buzz = sum(np.sin(2 * np.pi * 100 * k * t + k) / k**0.8 for k in range(1, 16))
buzz *= 0.85 + 0.15 * np.sin(2 * np.pi * 1.5 * t)
save("lamp_buzz", buzz + 0.4 * band(noise(4), 1500, 5000), -10)

t = np.arange(int(0.05 * RATE)) / RATE
save("lamp_click", hall(band(noise(0.05), 900, 5000) * np.exp(-t * 160), 0.5, 0.3), -12, False)

for i in range(4):
    heel = thump(105 + 9 * i, 48, 0.22)
    sole = band(noise(0.22), 500, 3200) * np.exp(-np.arange(len(heel)) / RATE * 42)
    step = place(0.3, [(0, heel), (0.045 + 0.008 * i, 0.09 * sole)])
    save(f"step_{i + 1}", hall(step, 0.6, 0.22), -9, False)

# A water pipe that almost sounds like somebody walking, then does not.
beats = [0.0, 0.62, 1.22, 1.86, 2.44, 3.4]
knocks = [(b, (0.5 + 0.1 * i) * thump(168 - 5 * i, 20)) for i, b in enumerate(beats)]
save("far_pipe", hall(band(place(4.2, knocks), 60, 650), 2.6, 0.75), -6)

groan_t = np.arange(int(1.3 * RATE)) / RATE
sweep = np.cumsum(190 + 60 * np.sin(groan_t * 2.1) + 6 * rng.standard_normal(len(groan_t)))
groan = np.sign(np.sin(2 * np.pi * sweep / RATE)) * np.sin(np.pi * groan_t / 1.3) ** 2
door = place(2.2, [(0, 0.12 * band(groan, 150, 1100)), (1.35, thump(62, 12, 0.8))])
save("far_door", hall(band(door, 40, 800), 3.2, 0.7), -6)


def drop(pitch):
    t = np.arange(int(0.12 * RATE)) / RATE
    return np.sin(2 * np.pi * (pitch * t + 1900 * t**2)) * np.exp(-t * 55) * np.minimum(t / 0.003, 1)


drops = [(0, drop(820)), (1.7, drop(870)), (3.35, 0.8 * drop(790)), (5.1, drop(840))]
save("far_water", hall(place(5.5, drops), 2.2, 0.6), -9)

# The exam hall: a wall clock, hard heels between the desks and a bell behind a wall.
for name, pitch in (("clock_tick", 2100), ("clock_tock", 1650)):
    t = np.arange(int(0.05 * RATE)) / RATE
    tick = np.sin(2 * np.pi * pitch * t) * np.exp(-t * 190) + 0.5 * band(noise(0.05), 900, 6000)[
        : len(t)
    ] * np.exp(-t * 260)
    save(name, hall(tick, 0.7, 0.3), -12, False)

for i in range(3):
    heel = thump(150 + 14 * i, 60, 0.25) + 0.25 * band(noise(0.25), 1200, 4200) * np.exp(
        -np.arange(int(0.25 * RATE)) / RATE * 95
    )
    toe = 0.3 * thump(210 + 10 * i, 75, 0.2)
    save(f"heel_{i + 1}", hall(place(0.4, [(0, heel), (0.11, toe)]), 1.1, 0.4), -9, False)

t = np.arange(int(3.2 * RATE)) / RATE
partials = [(523, 1.0), (1241, 0.5), (1688, 0.32), (2470, 0.15)]
ring = sum(a * np.sin(2 * np.pi * f * t) for f, a in partials)
ring *= 0.65 + 0.35 * np.abs(np.sin(2 * np.pi * 11 * t))
ring *= np.minimum(t / 0.7, 1) * np.minimum((3.2 - t) / 0.9, 1)
save("far_bell", hall(band(ring, 200, 1500), 2.4, 0.6), -9)

t = np.arange(int(1.1 * RATE)) / RATE
pitch = 330 + 90 * np.sin(t * 3.3) + 14 * band(rng.standard_normal(len(t)), 0, 30) * 12
creak = np.sign(np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * np.sin(np.pi * t / 1.1) ** 1.5
save("door_creak", hall(band(creak, 250, 1500), 1.6, 0.6), -12)
