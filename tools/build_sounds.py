"""Builds the night sounds of the dorm from noise and sine waves.

Usage: python tools/build_sounds.py [name ...]   (needs numpy and ffmpeg)
With names, only those files are written.
"""

import json
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "night"
VO = OUT.parent / "vo"
CAST = json.loads((Path(__file__).parent / "voice_cast.json").read_text(encoding="utf8"))
SPOKEN = [k for k, v in CAST["lines"].items() if not CAST["people"][v["who"]].get("waiting")]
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


def save(name, x, peak, ogg=True, folder=OUT):
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        return
    if folder == VO and name not in sys.argv[1:] and name in SPOKEN:
        return  # tools/build_voices.py has a real voice for it.
    x = x - x.mean()
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    path = folder / f"{name}.wav"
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
VO.mkdir(exist_ok=True)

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


def struck(modes, decay, seconds=0.5):
    """Something small that is struck: a few uneven tones that die quickly, and the blow itself."""
    t = np.arange(int(seconds * RATE)) / RATE
    x = sum(rng.uniform(0.4, 1) * np.sin(2 * np.pi * f * rng.uniform(0.98, 1.02) * t + rng.uniform(0, 6)) * np.exp(-t * decay * (f / modes[0]) ** 0.7) for f in modes)
    blow = band(noise(seconds), modes[0] * 0.6, modes[-1] * 1.5) * np.exp(-t * decay * 4)
    return x / len(modes) + 0.5 * blow / blow.std() * 0.12


def friction(seconds, rate, modes, grain=0.35):
    """Stick and slip: single jerks at an uneven pace that make wood or iron answer."""
    m = int(seconds * RATE)
    pace = np.interp(np.arange(m) / m, np.linspace(0, 1, len(rate)), rate)
    x, at = np.zeros(m), 0.0
    while at < m:
        x[int(at)] = rng.uniform(0.3, 1) * np.sin(np.pi * at / m) ** 0.6
        at += RATE / pace[int(at)] * rng.uniform(1 - grain, 1 + grain)
    x = formants(x, [(f, 1 / (1 + k * 0.6)) for k, f in enumerate(modes)], 0.07)
    return x / np.abs(x).max()


def fade_out(x, seconds):
    n = int(seconds * RATE)
    x = x.copy()
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return x


def formants(source, peaks, width=0.09):
    spectrum = np.fft.rfft(source)
    f = np.fft.rfftfreq(len(source), 1 / RATE)
    gain = sum(g * np.exp(-(((f - p) / (p * width + 40)) ** 2)) for p, g in peaks)
    return np.fft.irfft(spectrum * gain, len(source))


def iron(pitch, decay, seconds):
    """A long tube or a plate: many crooked tones, none of them clean, most of them gone at once."""
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.zeros(len(t))
    for k in range(1, 15):
        f = pitch * k**1.23 * rng.uniform(0.94, 1.06)
        x += rng.uniform(0.2, 1) / k**0.4 * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * decay * rng.uniform(0.6, 2.2) * k**0.3)
    blow = band(noise(seconds), 150, 2600) * np.exp(-t * 90)
    return x / 5 + 0.7 * blow / np.abs(blow).max()


# A water pipe that almost sounds like somebody walking, then does not. The blows never fall
# evenly, the clamps rattle on, and water runs behind them.
knocks, at = [], 0.1
for gap in (0.55, 0.71, 0.5, 0.98, 0.33, 1.3, 0.0):
    knocks.append((at, rng.uniform(0.45, 1) * iron(rng.uniform(88, 101), 13, 0.7)))
    spot, force = at + rng.uniform(0.03, 0.08), rng.uniform(0.2, 0.45)
    while force > 0.05:
        knocks.append((spot, force * iron(rng.uniform(290, 420), 60, 0.12)))
        spot += rng.uniform(0.02, 0.11)
        force *= rng.uniform(0.6, 0.9)
    at += gap
pipe = place(6.2, knocks)
flow = band(noise(6.2), 200, 700)[: len(pipe)]
pipe += 0.05 * flow / flow.std() * np.interp(np.arange(len(pipe)) / RATE, (0, 1, 4.4, 6.2), (0, 1, 0.7, 0))
save("far_pipe", fade_out(hall(band(pipe, 70, 1500), 2.2, 0.55), 0.6), -6)

# A heavy door that nobody has oiled: it moves in short jerks with rests between them. Every
# jerk is a few dry snaps in the wood and the iron. Then the leaf falls to, then the latch.
door, at = [], 0.0
while at < 1.7:
    length = rng.uniform(0.05, 0.16)
    snap = at
    while snap < at + length:
        blow = band(noise(0.05), rng.uniform(250, 500), rng.uniform(900, 2200)) * np.exp(-np.arange(int(0.05 * RATE)) / RATE * rng.uniform(90, 180))
        door.append((snap, rng.uniform(0.1, 0.4) * blow / np.abs(blow).max()))
        snap += rng.uniform(0.008, 0.028)
    at += length + rng.uniform(0.03, 0.2)
leaf = band(noise(0.7), 40, 420) * np.exp(-np.arange(int(0.7 * RATE)) / RATE * 14)
door += [(1.95, leaf / np.abs(leaf).max() + 0.4 * iron(70, 16, 0.7)[: len(leaf)]), (2.02, 0.35 * iron(480, 45, 0.25)), (2.15, 0.2 * iron(520, 60, 0.2))]
save("far_door", fade_out(hall(band(place(3.0, door), 45, 1700), 2.8, 0.55), 0.6), -6)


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

# The invigilator has no shoes: weight, a wide wet sole and blunt claws on stone.
for i in range(4):
    weight = thump(46 + 5 * i, 15, 0.6) + 0.4 * thump(88 + 7 * i, 26, 0.6)
    n = int(0.22 * RATE)
    sole = band(noise(0.22), 160, 1100) * np.exp(-np.arange(n) / RATE * 26)
    claw = struck([830 + 60 * i, 1430, 2210], 95, 0.09)
    events = [(0, weight), (0.015, 0.2 * sole), (0.085, 0.09 * claw), (0.105 + 0.006 * i, 0.07 * claw)]
    save(f"beast_step_{i + 1}", hall(place(0.7, events), 1.0, 0.25), -4, False)

# One slow breath through a large chest: in, held, out.
t = np.arange(int(3.4 * RATE)) / RATE
air = np.clip(np.sin(np.pi * t / 1.3), 0, None) * (t < 1.3) * 0.55
air += np.clip(np.sin(np.pi * (t - 1.5) / 1.9), 0, None) * (t > 1.5)
throat = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(23 + 5 * np.sin(t * 2.1)) / RATE))
low = band(noise(3.4), 60, 420) * throat
save("beast_breath", hall(fade_out(band(low + 0.25 * band(noise(3.4), 500, 1500), 50, 1500) * air, 0.4), 0.8, 0.2), -6)

# A sheet slides over wood, turns in the air twice and lies down.
t = np.arange(int(1.9 * RATE)) / RATE
path = np.exp(-((t - 0.45) / 0.3) ** 2) * 0.6 + np.exp(-((t - 1.0) / 0.09) ** 2) * 0.5
path += np.exp(-((t - 1.3) / 0.08) ** 2) * 0.4 + np.exp(-((t - 1.62) / 0.04) ** 2)
save("sheet_fall", hall(band(noise(1.9), 700, 5200) * path, 0.9, 0.25), -12)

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


# Voices made of noise and formants, so they are breath and murmur instead of speech.
VOWELS = {
    "a": (750, 1250, 2500), "e": (530, 1850, 2500), "ı": (400, 1400, 2400),
    "i": (300, 2250, 3000), "o": (480, 900, 2400), "ö": (430, 1500, 2300),
    "u": (330, 850, 2300), "ü": (300, 1750, 2250),
}
HISS = {"s": (4300, 8500), "ş": (2300, 5200), "ç": (2500, 5600), "f": (1500, 8000), "h": (600, 3000)}
STOPS = {"p": 900, "t": 3600, "k": 1900, "b": 500, "d": 2600, "g": 1500}


def voice(text, pitch=0.0, size=1.0, pace=1.0):
    """Whispers `text`, or murmurs it when `pitch` is above zero."""
    parts = []
    for letter in text:
        if letter == " ":
            parts.append((np.zeros(int(0.11 * pace * RATE)), 0.0))
        elif letter in VOWELS:
            n = int(rng.uniform(0.12, 0.17) * pace * RATE)
            source = noise(1)[:n]
            if pitch:
                drift = pitch * (1 + 0.04 * np.sin(np.linspace(0, 3, n)))
                source = 3 * (2 * (np.cumsum(drift) / RATE % 1) - 1) + 0.2 * source
            f1, f2, f3 = (size * f for f in VOWELS[letter])
            parts.append((formants(source, [(f1, 1), (f2, 0.8), (f3, 0.4)]), 1.0))
        elif letter in HISS:
            x = band(noise(0.13 * pace), *HISS[letter])
            parts.append((x, 0.5))
        elif letter in STOPS:
            n = int(0.04 * pace * RATE)
            burst = band(noise(0.035), STOPS[letter] * 0.6, STOPS[letter] * 1.7)
            parts.append((np.concatenate([np.zeros(n), burst]), 0.45))
        else:
            x = formants(noise(0.075 * pace), [(280 * size, 1), (1300 * size, 0.3)])
            parts.append((x, 0.3))
    fade = int(0.018 * RATE)
    out = np.zeros(sum(len(x) for x, _ in parts) + fade)
    at = 0
    for x, level in parts:
        x = x / (x.std() + 1e-9) * level if level else x
        ramp = np.minimum(1, np.minimum(np.arange(len(x)), np.arange(len(x))[::-1]) / fade)
        out[at : at + len(x)] += x * ramp
        at += len(x) - fade // 2
    return out


for name, text in {
    "whisper_leave_me": "ne olur peşimi bırak",
    "whisper_is_it_gone": "gitti mi",
    "whisper_anyone": "kimse yok mu",
    "whisper_market": "yine kimse aramayacak",
    "roll_call_reply": "kim o",
}.items():
    save(name, hall(voice(text, size=1.17, pace=1.15), 1.5, 0.4), -9, folder=VO)
murmur = band(voice("buradayım", pitch=108, size=0.95), 70, 1100)
save("roll_call_answer", murmur, -12, folder=VO)

# What the character thinks is only a breath behind the teeth: two whispers at once that
# never meet, so no word can be made out of either.
for i, (near, far) in enumerate((
    ("sahe fışına ute hasıf keşi avus hite", "ışe hufas çite asuh fete"),
    ("hıfa seşu tahis efuş kahı süfe hasa", "fuşe hıta sefu ahış çufa"),
    ("üşef hasıt fehu saşı tehif asuş kıfe", "sıha fuşet ahis hefü şata"),
    ("faşı hetus sıfah üşe tasuh çefi haşu", "hase fıtu şihe usaf tehış"),
)):
    first = band(voice(near, size=0.93, pace=0.92), 350, 5200)
    second = band(voice(far, size=1.06, pace=1.2), 500, 6500)
    own = place(max(len(first), len(second)) / RATE + 0.4, [(0, first / first.std()), (0.17, 0.6 * second / second.std())])
    save(f"inner_whisper_{i + 1}", hall(own, 0.5, 0.18), -17)

# The names on the loudspeaker: somebody is reading, nobody can say what.
for i, name in enumerate(("mehağa sıroğlo", "hürıma değen", "ösafe yoldağa", "abuğı ınsaloğ")):
    spoken = voice(name, pitch=122 + 4 * i, pace=1.05)
    broken = spoken * (0.35 + 0.65 * (np.interp(
        np.arange(len(spoken)), np.arange(0, len(spoken) + 900, 900),
        rng.random(len(np.arange(0, len(spoken) + 900, 900)))) > 0.32))
    speech = np.concatenate([np.zeros(int(0.35 * RATE)), broken, np.zeros(int(0.3 * RATE))])
    speech = np.tanh(3.5 * speech / speech.std() * 0.4)
    static = 0.16 * noise(5)[: len(speech)] * np.minimum(1, np.arange(len(speech)) / 3000)
    radio = band(speech + static, 420, 2500)
    save(f"roll_name_{i + 1}", hall(radio, 2.4, 0.45), -9)


def radio(spoken, dropout):
    """An old loudspeaker: narrow, overdriven, with holes in the words."""
    steps = np.arange(0, len(spoken) + 900, 900)
    held = np.interp(np.arange(len(spoken)), steps, rng.random(len(steps))) > dropout
    x = np.concatenate([np.zeros(int(0.5 * RATE)), spoken * (0.3 + 0.7 * held)])
    x = np.concatenate([x, np.zeros(int(0.4 * RATE))])
    x = np.tanh(1.4 * x / x.std())
    static = 0.12 * rng.standard_normal(len(x)) * np.minimum(1, np.arange(len(x)) / 3000)
    return band(x + static, 420, 2700)


call = "kayıp bir kız çocuğu bulunmuştur  ailesinin danışmaya gelmesi rica olunur"
save("market_announcement", hall(radio(voice(call, pitch=188, size=1.12), 0.2), 2.6, 0.45), -7, folder=VO)

# A market full of people who are not there: dozens of voices, no word to hold on to.
length = 24
size = length * RATE
crowd = np.zeros(size)
syllables = ("ba", "ge", "lu", "mı", "do", "re", "ka", "şe", "nu", "ta", "bü", "sı", "yo", "le", "gö", "pa")
for person in range(46):
    words = " ".join(
        "".join(rng.choice(syllables, rng.integers(1, 4))) for _ in range(rng.integers(5, 12))
    )
    man = person % 2
    tone = rng.uniform(95, 150) if man else rng.uniform(170, 260)
    line = voice(words, pitch=tone, size=rng.uniform(0.88, 1.2), pace=rng.uniform(0.75, 1.15))
    line = band(line, 90, rng.uniform(900, 2600)) * rng.uniform(0.25, 1)
    # Wrapped around the end, so the loop has no seam.
    np.add.at(crowd, (np.arange(len(line)) + rng.integers(size)) % size, line)
wet = hall(crowd, 2.8, 0.6)
wet[: len(wet) - size] += wet[size:]
save("market_crowd", wet[:size], -8)

# The rescue: wool over wool, a pencil on skin, a voice close by and a chord like morning.
t = np.arange(int(1.6 * RATE)) / RATE
wool = band(noise(1.6), 300, 2600) * (np.sin(np.pi * t / 1.6) ** 2) * (0.6 + 0.4 * np.sin(t * 17))
save("scarf_cloth", wool, -20)
t = np.arange(int(3.6 * RATE)) / RATE
line = band(noise(3.6), 900, 4200) * (0.35 + 0.65 * np.abs(np.sin(t * 5.2) * np.sin(t * 2.1 + 0.4)))
save("pencil_skin", line * np.minimum(1, (3.6 - t) / 0.3), -24)
thanks = voice("beni gördüğün için", size=1.17, pace=1.3)
warm = band(voice("beni gördüğün için", pitch=205, size=1.17, pace=1.3), 120, 2600)
both = np.zeros(max(len(thanks), len(warm)))
both[: len(thanks)] += 0.6 * thanks / thanks.std()
both[: len(warm)] += warm / warm.std()
save("rescue_heart", hall(both, 0.7, 0.18), -9, folder=VO)
t = np.arange(int(15 * RATE)) / RATE
chord = np.zeros(len(t))
for i, f in enumerate((130.8, 196.0, 261.6, 329.6, 392.0, 493.9)):
    swell = np.clip((t - 0.9 * i) / 4.0, 0, 1) ** 1.5 * np.clip((15 - t) / 6.0, 0, 1) ** 1.5
    for detune in (-0.4, 0.0, 0.5):
        chord += swell * np.sin(2 * np.pi * (f + detune) * t + i) / (1 + 0.5 * i)
save("warm_light", hall(chord, 2.5, 0.4), -13)

# Bölüm 3. The lullaby has no words: she hums it, and the corridors hum it after her.
TUNE = (
    (0, 1.5), (3, 0.5), (5, 1.5), (3, 0.5), (2, 1), (0, 1), (-2, 2),
    (0, 1.5), (3, 0.5), (7, 1.5), (5, 0.5), (3, 1), (2, 1), (0, 2),
)


def hum(pitch, beat):
    out, phase, before = [], 0.0, pitch
    for step, beats in TUNE:
        n = int(beats * beat * RATE)
        goal = pitch * 2 ** (step / 12)
        glide = before + (goal - before) * np.minimum(1, np.arange(n) / (0.09 * RATE))
        before = goal
        depth = 0.006 * np.minimum(1, np.arange(n) / (0.4 * RATE))
        turn = phase + np.cumsum(glide * (1 + depth * np.sin(2 * np.pi * 4.6 * np.arange(n) / RATE))) / RATE
        phase = turn[-1]
        tone = sum(np.sin(2 * np.pi * k * turn) / k**1.7 for k in range(1, 9))
        out.append(tone * np.interp(np.arange(n) / n, (0, 0.12, 0.8, 1), (0.35, 1, 0.8, 0.35)))
    x = np.concatenate(out)
    ends = np.minimum(1, np.minimum(np.arange(len(x)), np.arange(len(x))[::-1]) / (0.25 * RATE))
    x = formants(x, [(280, 1), (1050, 0.18), (2300, 0.08)], 0.3) * ends
    return x + 0.012 * x.std() * band(rng.standard_normal(len(x)), 500, 3500)


lullaby = hum(207, 0.86)
save("lullaby_near", hall(lullaby, 0.6, 0.15), -12)
save("lullaby_far", hall(np.concatenate([lullaby, np.zeros(3 * RATE)]), 3.4, 0.75), -14)


def tape(x):
    """The narrow, warm sound of an old home video."""
    slow = 1 + 0.004 * np.sin(np.arange(len(x)) / RATE * 5.1)
    at = np.clip(np.cumsum(slow), 0, len(x) - 1)
    return band(np.tanh(1.2 * np.interp(at, np.arange(len(x)), x) / (x.std() * 3)), 220, 3300)


def mother(text, breath):
    """Voice with breath in it. Both are cut to the same length."""
    air = voice(text, size=1.13, pace=1.28)
    tone = voice(text, pitch=206.0, size=1.13, pace=1.28)
    at = np.linspace(0, len(air) - 1, len(tone))
    air = np.interp(at, np.arange(len(air)), air)
    return breath * air / air.std() + (1 - breath) * band(tone / tone.std(), 110, 2700)


save("memory_table", tape(mother("bitmese de olur oğlum  hadi sofraya", 0.25)), -8, folder=VO)
save("memory_window", tape(mother("ne yapacaksın onu  al sende kalsın", 0.25)), -8, folder=VO)
call = "saçımı hala taşıyor musun oğlum   bodrumda bekliyorum"
save("mother_call", hall(mother(call, 0.5), 2.2, 0.35), -8, folder=VO)

# Tape hiss with crackle, as a loop. A board that dies. A kitchen behind some wall.
size = 8 * RATE
hiss = band(rng.standard_normal(size), 700, 6000) * 0.35
for spot in rng.integers(0, size - 400, 60):
    crack = band(rng.standard_normal(400), 900, 7000) * np.exp(-np.arange(400) / 50)
    hiss[spot : spot + 400] += rng.uniform(0.5, 3) * crack
t = np.arange(size) / RATE
save("film_hiss", hiss + 0.25 * np.sin(2 * np.pi * 50 * t) + 0.12 * np.sin(2 * np.pi * 150 * t), -26)
t = np.arange(int(1.4 * RATE)) / RATE
fall = np.sin(2 * np.pi * np.cumsum(900 * np.exp(-t * 5) + 45) / RATE) * np.exp(-t * 4)
save("board_off", fall + 0.3 * band(rng.standard_normal(len(t)), 400, 4000) * np.exp(-t * 9), -17)


def clink(pitch, decay):
    t = np.arange(int(0.6 * RATE)) / RATE
    parts = ((1, 1), (2.76, 0.6), (5.4, 0.3))
    return sum(a * np.sin(2 * np.pi * pitch * k * t) * np.exp(-t * decay * k) for k, a in parts)


events = []
for at in np.sort(rng.uniform(0.3, 13, 11)):
    # Tin and china, held in a hand, so nothing rings for long.
    events.append((at, rng.uniform(0.3, 0.8) * struck((rng.uniform(700, 1500), 2600, 3900), rng.uniform(28, 60))))
for at in (2.2, 7.6, 11.3):
    m = int(0.8 * RATE)
    scrape = band(noise(0.8), 350, 2400) * np.sin(np.pi * np.arange(m) / m) ** 1.4 * (0.6 + 0.4 * rng.random(m))
    events.append((at, 0.2 * scrape + 0.25 * friction(0.8, (60, 140, 90), (480, 1300))))
    events.append((at + 0.82, 0.8 * thump(130, 30)))
kitchen = place(14, events)
flow = np.interp(np.arange(len(kitchen)) / RATE, (0, 4, 4.4, 8.5, 9, 14), (0, 0, 0.12, 0.12, 0, 0))
kitchen += band(rng.standard_normal(len(kitchen)), 500, 3200) * flow
save("far_kitchen", hall(band(kitchen, 150, 1900), 1.8, 0.55), -15)

# Something lets go when the hair lies on the pillow.
t = np.arange(int(6 * RATE)) / RATE
breath = band(rng.standard_normal(len(t)), 120, 900) * np.sin(np.pi * t / 6) ** 2
low = np.sin(2 * np.pi * np.cumsum(55 + 2 * t) / RATE) * np.sin(np.pi * t / 6)
save("let_go", hall(breath / breath.std() * 0.5 + low, 3, 0.5), -13)

# The morning. A friend who has slept well, birds outside, the pouch and nothing in it.
save("roommate_what", hall(voice("ne oldu sana", pitch=118, size=0.96, pace=0.95), 0.4, 0.12), -9, folder=VO)
friend = voice("okuldan geldin yattın  sabaha kadar uyudun", pitch=114, size=0.96, pace=0.92)
save("roommate_slept", hall(friend, 0.4, 0.12), -9, folder=VO)


# The opening. Two students in passing, and the announcement of the phone, thin and close.
save("passer_missing", voice("geçen sene biri kaybolmuş", pitch=128, size=0.95, pace=1.0), -10, folder=VO)
save("passer_ran", voice("yurttan kaçmıştır", pitch=108, size=1.0, pace=1.02), -10, folder=VO)
announcer = voice("aradığınız kişiye şu an ulaşılamıyor", pitch=205, size=1.14, pace=0.95)
save("call_unreachable", band(announcer, 420, 3000), -11, folder=VO)
gust = band(noise(4.5), 120, 900) * np.sin(np.pi * np.linspace(0, 1, int(4.5 * RATE))) ** 2
save("gate_wind", gust, -14)
beep = np.sin(2 * np.pi * 440 * np.arange(int(1.0 * RATE)) / RATE)
beep *= np.minimum(1, np.minimum(np.arange(len(beep)), np.arange(len(beep))[::-1]) / (0.02 * RATE))
save("phone_ring", np.concatenate([beep, np.zeros(int(2.0 * RATE))]), -20)


def chirp(kind):
    out = []
    for i in range(rng.integers(2, 7)):
        t = np.arange(int(rng.uniform(0.05, 0.11) * RATE)) / RATE
        turn = t / t[-1]
        pitch = kind * (1 + 0.22 * np.sin(np.pi * turn * (1 + i % 2)) - 0.1 * turn)
        out.append(np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.sin(np.pi * turn) ** 2)
        out.append(np.zeros(int(rng.uniform(0.03, 0.1) * RATE)))
    return np.concatenate(out)


calls = []
for at in np.sort(rng.uniform(0.2, 17, 17)):
    calls.append((at, rng.uniform(0.15, 0.8) * chirp(rng.choice((2900, 3600, 4400)))))
birds = place(20, calls)
save("morning_birds", hall(birds + 0.02 * band(rng.standard_normal(len(birds)), 150, 900), 1.2, 0.35), -20)

# A washing machine far below: the drum turns, the water swings. Eight whole turns, no click.
t = np.arange(int(9.6 * RATE)) / RATE
turn = 2 * np.pi * t / 1.2
drum = band(noise(9.6), 40, 420) * (0.55 + 0.45 * np.cos(turn))
motor = 0.5 * np.sin(2 * np.pi * 100 * t) + 0.25 * np.sin(2 * np.pi * 150 * t)
slosh = 0.8 * band(noise(9.6), 500, 1800) * np.clip(np.sin(turn - 0.8), 0, 1) ** 2
save("washer_run", drum / drum.std() + motor * (0.8 + 0.2 * np.cos(turn)) + slosh / slosh.std() * 0.5, -9)

# The own door swings shut by itself: moving air, the leaf in its frame, the latch.
t = np.arange(int(0.55 * RATE)) / RATE
draught = band(noise(0.55), 80, 500) * (t / 0.55) ** 2
falls = thump(74, 15, 0.7) + 0.5 * band(noise(0.7), 60, 600) * np.exp(-np.arange(int(0.7 * RATE)) / RATE * 22)
shut = [(0, 0.12 * draught / draught.std() * 0.3), (0.5, falls), (0.56, 0.3 * iron(510, 48, 0.25))]
save("door_shut", hall(place(1.5, shut), 1.1, 0.3), -7)
save("door_latch", hall(place(0.6, [(0, 0.5 * iron(620, 60, 0.2)), (0.13, iron(470, 48, 0.25))]), 0.8, 0.3), -14, False)

# A pillar that gives way: the load sinks in jerks and the stone answers.
grind = band(noise(4.6), 28, 150) * (0.35 + 0.65 * np.clip(np.interp(
    np.arange(int(4.6 * RATE)) / RATE, np.linspace(0, 4.6, 24), rng.random(24)), 0, 1) ** 2)
stone = [(0, 0.7 * grind / grind.std() * 0.3)]
for at in np.sort(rng.uniform(0.5, 4.0, 9)):
    n = int(0.25 * RATE)
    crack = band(noise(0.25), 200, 1900) * np.exp(-np.arange(n) / RATE * rng.uniform(35, 90))
    stone.append((at, rng.uniform(0.25, 0.7) * crack / np.abs(crack).max()))
save("pillar_groan", fade_out(hall(place(4.9, stone), 2.4, 0.5), 1.2), -6)

# A handle that is pressed down against a lock, twice.
def rattle():
    parts = []
    for at in (0.0, 0.07, 0.24, 0.3):
        t = np.arange(int(0.12 * RATE)) / RATE
        metal = sum(np.sin(2 * np.pi * f * t) for f in (910, 1730, 2960)) * np.exp(-t * 70)
        parts.append((at, 0.35 * metal + band(noise(0.12), 300, 3500) * np.exp(-t * 55)))
        parts.append((at + 0.01, 0.8 * thump(140, 40, 0.15)))
    return place(0.6, parts)


save("door_locked", hall(rattle(), 0.7, 0.25), -11, False)

# Knuckles on the inside of a wooden door. Slow, and not angry.
knock = lambda p: thump(p, 34, 0.25) + 0.25 * band(noise(0.25), 400, 1800) * np.exp(-np.arange(int(0.25 * RATE)) / RATE * 80)
save("door_knock", hall(place(2.1, [(0, knock(172)), (0.62, 0.8 * knock(165)), (1.3, 0.55 * knock(160))]), 1.3, 0.35), -11)

# A grille falls open on another floor.
t = np.arange(int(1.6 * RATE)) / RATE
grille = sum(np.sin(2 * np.pi * f * t + f) / k for k, f in enumerate((187, 311, 523, 811, 1290), 1)) * np.exp(-t * 3.4)
bolt = band(noise(1.6), 300, 2600) * np.exp(-t * 26)
save("gate_open", hall(place(3.2, [(0, 0.5 * bolt), (0.45, grille + bolt), (0.86, 0.45 * grille), (1.1, 0.2 * grille)]), 3.2, 0.7), -7)

# Hot water into a basin. Circular, so it loops.
water = band(noise(6), 700, 6500) + 0.7 * band(noise(6), 180, 700)
t = np.arange(len(water)) / RATE
save("tap_water", water * (0.9 + 0.1 * np.sin(2 * np.pi * t / 1.5)), -14)

# A finger that writes on wet glass.
t = np.arange(int(2.6 * RATE)) / RATE
strokes = np.clip(np.sin(2 * np.pi * 1.7 * t), 0, 1) ** 0.5
squeak = np.sin(2 * np.pi * np.cumsum(1250 + 260 * np.sin(2 * np.pi * 1.7 * t) + 40 * band(noise(2.6), 0, 30)) / RATE)
save("glass_finger", hall((0.25 * squeak + 0.5 * band(noise(2.6), 900, 4000) / 0.4) * strokes, 0.9, 0.3), -22)

# A pencil on paper behind a door: short hurried strokes, now and then a line underneath.
def scribble():
    parts, at = [], 0.1
    order = np.random.default_rng(306)
    while at < 7.0:
        d = order.uniform(0.05, 0.13) if order.random() > 0.12 else 0.42
        m = int(d * RATE)
        stroke = band(noise(d), 1400, 6000)[:m] * np.sin(np.pi * np.arange(m) / m) ** 0.7
        parts.append((at, stroke * order.uniform(0.5, 1)))
        at += d + order.uniform(0.02, 0.07) + (0.45 if order.random() < 0.09 else 0)
    return place(8.0, parts)


save("pencil_paper", scribble(), -16)

# Somebody large who stands close and does not breathe. Felt more than heard.
t = np.arange(int(5 * RATE)) / RATE
weight = np.sin(2 * np.pi * (41 * t + 0.4 * np.sin(2 * np.pi * 0.7 * t))) + 0.35 * np.sin(2 * np.pi * 62.5 * t)
save("mirror_presence", hall((weight + 0.6 * band(noise(5), 60, 260)) * np.sin(np.pi * t / 5) ** 1.5, 1.6, 0.4), -14)


# ---------------------------------------------------------------- memories of places
# One for each floor. They come through a closed door, so the high notes are gone.


def string(pitch, seconds, bright=0.5):
    """A plucked steel string (Karplus and Strong)."""
    size = int(RATE / pitch)
    out = np.zeros(int(seconds * RATE))
    out[:size] = band(rng.standard_normal(size), 0, 2500 + 5000 * bright)
    for start in range(size, len(out), size):
        end = min(start + size, len(out))
        before = out[start - size : end - size]
        shifted = np.concatenate([before[-1:] if start == size else out[start - size - 1 : start - size], before[:-1]])
        out[start:end] = 0.4985 * (before + shifted)
    return out


def behind(x, top=900, seconds=1.4, wet=0.4):
    return hall(band(x, 70, top), seconds, wet)


# 1: the turnstile lets somebody in, again and again.
def beep(pitch):
    t = np.arange(int(0.16 * RATE)) / RATE
    return np.sign(np.sin(2 * np.pi * pitch * t)) * np.minimum(1, np.minimum(t, 0.16 - t) / 0.005)


arm = place(0.9, [(0, thump(120, 30)), (0.12, 0.8 * struck((330, 760, 1490), 24)), (0.3, 0.7 * thump(95, 26)), (0.36, 0.4 * struck((280, 640), 30))])
quiet = band(beep(1180), 300, 1500) * 0.05
save("echo_1", fade_out(hall(band(place(5.0, [(0.2, quiet), (0.7, arm)]), 80, 1900), 2.4, 0.62), 0.8), -12)

# 2: a football match on somebody's radio. The crowd rises and never gets its goal.
t = np.arange(9 * RATE) / RATE
crowd = band(noise(9), 250, 1500) * (0.35 + 0.65 * np.exp(-(((t - 5.6) / 1.5) ** 2)))
talk = band(noise(9), 300, 900) * (np.sin(2 * np.pi * 3.1 * t) * np.sin(2 * np.pi * 0.83 * t + 1) > 0) * 0.8
talk = band(talk + 0.6 * np.sign(np.sin(2 * np.pi * np.cumsum(150 + 40 * np.sin(2.6 * t)) / RATE)) * (np.sin(2 * np.pi * 2.6 * t) > -0.2), 250, 1700)
match = crowd / crowd.std() + 0.5 * talk / talk.std()
save("echo_2", fade_out(behind(match * np.interp(t, (0, 0.5, 7.2, 9), (0, 1, 1, 0)), 1100), 1.0), -13)

# 3: a spoon in a tea glass. Round and round, and laid on the saucer.
stirs, at = [], 0.2
for k in range(15):
    # Every other touch is the far side of the glass, and the tea swallows some of them.
    damp = rng.uniform(18, 26) if k % 2 else rng.uniform(45, 80)
    stirs.append((at, rng.uniform(0.25, 0.9) * struck((rng.uniform(1900, 2500), 3700, 5200), damp, 0.4)))
    at += rng.uniform(0.17, 0.3) * (1 + 0.05 * k)
stirs += [(at + 0.35, 0.9 * struck((1550, 2700, 4100), 22)), (at + 0.52, 0.4 * struck((1700, 3100), 38))]
save("echo_3", fade_out(behind(place(at + 2.0, stirs), 3000, 1.1, 0.32), 0.5), -15)

# 4: somebody practises on a saz and stops before the last note, every time.
scale = {"d": 146.8, "e": 160.2, "f": 174.6, "g": 196.0, "a": 220.0, "b": 233.1, "c": 261.6}


def pluck(pitch, seconds, force):
    """A pair of strings on a small wooden bowl: the nail, a short tone and the wood around it."""
    t = np.arange(int(seconds * RATE)) / RATE
    tone = np.zeros(len(t))
    for late, detune, gain in ((0.0, 1.0, 1.0), (rng.uniform(0.005, 0.016), 1.006, 0.7)):
        wire = string(pitch * detune, seconds, 0.4 + 0.6 * force) * np.exp(-t * rng.uniform(3.2, 4.6))
        i = int(late * RATE)
        tone[i:] += gain * wire[: len(t) - i]
    # The bowl lifts three regions and swallows the bass, so nothing hums on.
    wood = formants(tone, [(270, 1.0), (520, 0.8), (1150, 0.7), (2400, 0.45), (3900, 0.2)], 0.28)
    nail = band(noise(0.03), 1200, 6000) * np.exp(-np.arange(int(0.03 * RATE)) / RATE * 160)
    knock = thump(rng.uniform(230, 280), 60, 0.12)
    x = wood / np.abs(wood).max()
    x[: len(nail)] += rng.uniform(0.1, 0.3) * nail / np.abs(nail).max()
    x[: len(knock)] += 0.14 * knock
    return fade_out(force * x, 0.3)


notes, at = [], 0.2
phrases = ((("a", 1), ("a", 0.5), ("b", 0.5), ("c", 1.6)), (("b", 0.5), ("a", 0.5), ("g", 1), ("a", 0.5), ("g", 0.5), ("f", 0.75), ("e", 1.6)))
for phrase in phrases:
    for index, (name, beats) in enumerate(phrase):
        force = rng.uniform(0.35, 0.65) + (0.35 if index == 0 else 0)
        notes.append((at, pluck(scale[name], 1.9, force)))
        if index % 3 == 0:
            notes.append((at + 0.02, 0.45 * pluck(146.8, 1.4, 0.5)))
        at += 0.46 * beats * rng.uniform(0.94, 1.1)
    # The hand lies down on the strings.
    notes.append((at, 0.25 * thump(210, 45, 0.2)))
    at += 0.5
save("echo_4", fade_out(behind(place(at + 2.4, notes), 1900, 1.3, 0.35), 0.8), -12)

# 5: a shower that nobody turns off.
t = np.arange(8 * RATE) / RATE
shower = band(noise(8), 900, 5200) + 1.2 * band(noise(8), 150, 500) * (1 + 0.4 * np.sin(2 * np.pi * 0.4 * t))
save("echo_5", behind(shower * np.minimum(1, np.minimum(t, 8 - t) / 0.8), 1500, 1.6, 0.45), -15)

# 6: a ball that is kept in the air, and then is not.
bounces = [(0.3 + 0.52 * k + rng.uniform(-0.03, 0.03), rng.uniform(0.7, 1) * thump(150, 26, 0.4)) for k in range(7)]
at, gap = 4.3, 0.5
while gap > 0.05:
    bounces.append((at, (gap / 0.5) ** 0.8 * thump(118, 22, 0.4)))
    at, gap = at + gap, gap * 0.74
save("echo_6", behind(place(7.4, bounces), 1200, 1.6, 0.45), -11)

# 7: game tiles are mixed on a table and set up one by one.
tile = lambda force: force * (struck((rng.uniform(1100, 1500), 2350, 3300), rng.uniform(150, 230), 0.12) + 0.5 * thump(rng.uniform(220, 300), 90, 0.12))
tiles, at = [], 0.2
while at < 2.7:
    tiles.append((at, tile(rng.uniform(0.15, 0.6))))
    at += rng.exponential(0.035) + 0.008
at = 3.3
for k in range(10):
    tiles.append((at, tile(rng.uniform(0.6, 1))))
    at += rng.uniform(0.16, 0.5)
save("echo_7", fade_out(behind(place(at + 1.2, tiles), 1900, 1.1, 0.3), 0.5), -13)

# 8: an iron bed. Somebody turns over and cannot sleep.
def spring(seconds, low, high):
    m = int(seconds * RATE)
    f = low + (high - low) * np.sin(np.pi * np.arange(m) / m)
    return np.sign(np.sin(2 * np.pi * np.cumsum(f + 9 * rng.standard_normal(m)) / RATE)) * np.sin(np.pi * np.arange(m) / m) ** 2


sigh = band(noise(1.7), 300, 1500) * np.sin(np.pi * np.arange(int(1.7 * RATE)) / int(1.7 * RATE)) ** 2

def turn_over(seconds):
    """Cloth moves first, and the iron under it gives a little."""
    m = int(seconds * RATE)
    cloth = band(noise(seconds), 200, 1300) * np.sin(np.pi * np.arange(m) / m) ** 1.5
    coils = [(seconds * rng.uniform(0.3, 0.7), rng.uniform(0.15, 0.5) * iron(rng.uniform(380, 640), 22, 0.4)) for _ in range(5)]
    return place(seconds + 0.4, [(0, 0.35 * cloth / np.abs(cloth).max()), *coils])


bed = [(0.2, turn_over(1.1)), (2.6, 0.12 * sigh / sigh.std() * 0.4), (4.9, 0.7 * turn_over(1.4))]
save("echo_8", fade_out(behind(place(7.0, bed), 1500, 1.2, 0.35), 0.5), -14)

# 9: a suitcase is pulled over the joints of the tiles, away from here.
t = np.arange(7 * RATE) / RATE
wheels = band(noise(7), 120, 900) * 0.4
for k in range(24):
    i = int((0.1 + 0.28 * k) * RATE)
    joint = 1.5 * thump(190, 60, 0.12)
    wheels[i : i + len(joint)] += joint[: len(wheels) - i]
save("echo_9", behind(wheels * np.interp(t, (0, 0.4, 6, 7), (0, 1, 0.12, 0)), 1300, 2.2, 0.55), -12)

# 10: wings against a window, and the wind that is looking for a way in.
t = np.arange(8 * RATE) / RATE
gust = band(noise(8), 250, 620) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8 - 1.3)) ** 2 + 0.25 * band(noise(8), 40, 200)
beats = []
for start, force, many in ((1.4, 0.55, 8), (4.9, 0.28, 6)):
    at = start
    for k in range(many):
        length = rng.uniform(0.07, 0.13)
        flap = band(noise(length), 180, 1100 + 700 * force)
        beats.append((at, force * rng.uniform(0.5, 1) * flap * np.hanning(len(flap))))
        at += rng.uniform(0.05, 0.1) * (1 + 0.09 * k)
save("echo_10", fade_out(hall(fade_out(gust / gust.std() + 3.6 * place(8, beats), 1.2), 1.6, 0.35), 1.0), -13)

# Snow under a shoe: the heel lands, the crust gives way, then it is pressed together.
for i, (length, heel, toe, top) in enumerate(((0.42, 1.0, 0.45, 2600), (0.3, 0.7, 0.9, 3000), (0.52, 0.8, 0.5, 2300), (0.46, 1.3, 0.35, 1700))):
    m = int(length * RATE)
    grains = band(rng.standard_normal(m) * (rng.random(m) < 0.2), 350, top)
    shape = np.interp(np.arange(m) / m, (0, 0.05, 0.3, 0.45, 0.7, 1), (0, 0.8, 0.3, toe, 0.12, 0))
    step = place(length, [(0, heel * 0.5 * thump(82 + 6 * i, 38, 0.2)), (0.02, 0.2 * grains / grains.std() * shape)])
    save(f"snow_{i + 1}", fade_out(step, 0.12), -13, False)

# The same shoe on other floors: carpet swallows the heel, bare concrete has grit on it, and
# a wet floor lets go of the sole with a small splash.
for i in range(4):
    soft = band(noise(0.26), 90, 620) * np.interp(np.arange(int(0.26 * RATE)) / RATE, (0, 0.02, 0.09, 0.26), (0, 1, 0.35, 0))
    step = place(0.32, [(0, 0.6 * thump(82 + 6 * i, 62, 0.2)), (0.01 + 0.004 * i, 0.16 * soft / soft.std())])
    save(f"carpet_{i + 1}", fade_out(step, 0.1), -15, False)
    m = int(0.24 * RATE)
    grit = band(rng.standard_normal(m) * (rng.random(m) < 0.05), 1100, 6500) * np.interp(np.arange(m) / m, (0, 0.06, 0.4, 1), (0, 1, 0.45, 0))
    step = place(0.34, [(0, thump(94 + 7 * i, 55, 0.2)), (0.012, 0.075 * grit / grit.std())])
    save(f"concrete_{i + 1}", fade_out(step, 0.08), -9, False)
    splash = band(noise(0.2), 700, 4600) * np.interp(np.arange(int(0.2 * RATE)) / RATE, (0, 0.012, 0.05, 0.2), (0, 1, 0.3, 0))
    drops = [(0.07 + 0.03 * k + 0.01 * i, rng.uniform(0.05, 0.12) * struck((rng.uniform(900, 1900),), 70, 0.08)) for k in range(4)]
    step = place(0.42, [(0, 0.8 * thump(100 + 8 * i, 52, 0.2)), (0.006, 0.15 * splash / splash.std())] + drops)
    save(f"wet_{i + 1}", fade_out(step, 0.1), -10, False)

# The breath of the character, in and out, through a half open mouth.
for i, (length, low, high, shape) in enumerate(((1.05, 700, 3400, (0, 0.55, 1, 0.75, 0)), (1.35, 380, 2300, (0, 1, 0.6, 0.25, 0)))):
    air = band(noise(length), low, high)
    air += 0.6 * band(noise(length), low * 1.3, low * 1.9)
    air *= np.interp(np.arange(len(air)) / len(air), (0, 0.2, 0.45, 0.75, 1), shape) ** 1.4
    save(f"breath_{i + 1}", air, -8, False)

# What was left beside the doors answers when it is touched.
switch = place(0.2, [(0, struck((900, 2100, 3300), 170, 0.1)), (0.03, 0.5 * struck((700, 1800), 150, 0.1))])
static = band(noise(0.9), 500, 2600) * np.interp(np.arange(int(0.9 * RATE)) / RATE, (0, 0.05, 0.5, 0.9), (0, 1, 0.5, 0)) * (0.5 + rng.random(int(0.9 * RATE)))
save("keep_2", hall(place(1.1, [(0, switch), (0.09, 0.09 * static / static.std())]), 0.8, 0.22), -16, False)
save("keep_3", hall(place(0.9, [(0, clink(2450, 12)), (0.13, 0.4 * clink(2050, 15))]), 0.9, 0.3), -17, False)
slide = band(noise(0.16), 900, 4200) * np.hanning(int(0.16 * RATE))
strum = [(0, pluck(146.8, 1.3, 0.8)), (0.05, pluck(220.0, 1.2, 0.6)), (0.12, pluck(293.7, 1.1, 0.5)), (0.62, 0.06 * slide / slide.std()), (0.8, 0.5 * pluck(261.6, 0.8, 0.4))]
save("keep_4", fade_out(hall(place(2.0, strum), 0.9, 0.2), 0.4), -14, False)
slap = lambda d, top: band(noise(d), 180, top) * np.interp(np.arange(int(d * RATE)) / int(d * RATE), (0, 0.08, 0.4, 1), (0, 1, 0.35, 0))
save("keep_5", hall(place(0.9, [(0, slap(0.3, 1900)), (0.05, 0.6 * thump(120, 45, 0.2)), (0.33, 0.7 * slap(0.13, 2900))]), 0.7, 0.28), -17, False)
save("keep_6", hall(place(0.6, [(0, thump(150, 24, 0.4))]), 1.2, 0.4), -13, False)
save("keep_7", hall(place(0.7, [(0, tile(1.0)), (0.004, 0.6 * thump(190, 50, 0.2)), (0.13, tile(0.35)), (0.19, tile(0.15))]), 0.6, 0.22), -15, False)
save("keep_8", hall(place(1.0, [(0, 0.8 * friction(0.6, (40, 75, 50), (430, 1050, 1800), 0.5)), (0.55, 0.3 * struck((310, 820), 25))]), 1.1, 0.35), -17, False)
catch = [(0, struck((1300, 2500, 3700), 130, 0.12)), (0.09, 0.8 * struck((1150, 2300, 3500), 120, 0.12)), (0.17, thump(115, 30, 0.35)), (0.2, 0.25 * struck((500, 900), 60, 0.2))]
save("keep_9", hall(place(0.9, catch), 0.7, 0.22), -15, False)
save("keep_10", hall(0.6 * band(noise(0.7), 1200, 6000) * np.hanning(int(0.7 * RATE)), 0.8, 0.3), -24, False)
