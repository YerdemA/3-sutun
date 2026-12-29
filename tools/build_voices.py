"""Speaks the lines of the dialogue files with FreyaTTS (Apache 2.0), on this computer.

The men speak with VoxCPM2 (tools/voice_men.py), always after the same sample of their voice.

Usage, with the Python of the model folder:
    python tools/build_voices.py audition 0 24        one sentence by each of these seeds
    python tools/build_voices.py                      every line of the cast
    python tools/build_voices.py find_note mother_call   only these lines
Then run tools/check_voices.py: it tells what the files really say.
The folder of the model is D:/Yazilim/Tools/freyatts, or FREYA_DIR.
"""

import json
import os
import re
import subprocess
import sys
import types
from pathlib import Path

import numpy as np
import voice_men
from scipy.signal import butter, fftconvolve, resample_poly, sosfiltfilt

ROOT = Path(__file__).resolve().parent.parent
FREYA = Path(os.environ.get("FREYA_DIR", "D:/Yazilim/Tools/freyatts"))
OUT = ROOT / "assets" / "audio" / "vo"
CAST = json.loads((ROOT / "tools" / "voice_cast.json").read_text(encoding="utf8"))
RATE = 48000
rng = np.random.default_rng(306)


def load_model():
    """Loads the weights from the folder, without the parts of voxcpm that are not needed."""
    import torch

    torch.set_num_threads(max(1, (os.cpu_count() or 4) // 2))
    sys.path[:0] = [str(FREYA / "src" / "FreyaTTS-main"), str(FREYA / "vox" / "voxcpm" / "modules")]
    from audiovae import AudioVAEConfigV2, AudioVAEV2

    def load_audio_vae(device="cpu", token=None):
        vae = AudioVAEV2(AudioVAEConfigV2())
        state = torch.load(FREYA / "vae" / "audiovae.pth", map_location="cpu", weights_only=True)
        vae.load_state_dict(state.get("state_dict", state), strict=False)
        return vae.float().eval()

    stub = types.ModuleType("freyatts.vae")
    stub.load_audio_vae = load_audio_vae
    sys.modules["freyatts.vae"] = stub
    # Only needed to download, and everything is here already.
    hub = types.ModuleType("huggingface_hub")
    hub.hf_hub_download = None
    sys.modules.setdefault("huggingface_hub", hub)
    from freyatts import FreyaTTS

    return FreyaTTS.from_pretrained(str(FREYA / "model"), device="cpu")


def lines():
    """Every line with an id: what is said, without the name of who says it."""
    found = {}
    for path in sorted((ROOT / "dialogue").glob("*.dialogue")):
        for row in path.read_text(encoding="utf8").splitlines():
            match = re.match(r"\s*(?:- )?(.*?)\s*\[ID:(\w+)\]", row)
            if match:
                text = re.sub(r"\[[^\]]*\]", "", match.group(1))
                # Whoever speaks stands before the first colon, as in Dialogue Manager.
                found[match.group(2)] = re.sub(r"^[^:]*:\s*", "", text)
    return found


def band(x, low, high):
    return sosfiltfilt(butter(3, (low, min(high, RATE / 2 - 100)), "bandpass", fs=RATE, output="sos"), x)


def trim(x):
    loud = np.flatnonzero(np.abs(x) > 0.02 * np.abs(x).max())
    x = x[max(0, loud[0] - 1200) : loud[-1] + 3600].copy()
    edge = min(600, len(x) // 4)
    x[:edge] *= np.linspace(0, 1, edge)
    x[-edge:] *= np.linspace(1, 0, edge)
    return x


def room(x, seconds, wet, top):
    t = np.arange(int(seconds * RATE)) / RATE
    tail = band(rng.standard_normal(len(t)), 120, top) * np.exp(-6 * t / seconds)
    echo = fftconvolve(x, tail)
    dry = np.pad(x, (0, len(echo) - len(x)))
    return dry * (1 - wet) + echo / np.abs(echo).max() * np.abs(x).max() * wet


def pitch(x, steps):
    """Moves a voice by half tones together with its size: a deeper or a smaller person."""
    if not steps:
        return x
    return resample_poly(x, 1000, round(1000 * 2 ** (steps / 12)))


def whisper(x):
    """Keeps the mouth and takes the vocal cords away: the outline of every moment, made of breath."""
    size, hop = 1536, 384
    window = np.hanning(size)
    many = len(x)
    x = np.pad(x, size)
    out = np.zeros(len(x) + size)
    for at in range(0, len(x) - size, hop):
        spectrum = np.abs(np.fft.rfft(x[at : at + size] * window)) + 1e-7
        cepstrum = np.fft.irfft(np.log(spectrum))
        cepstrum[70:-70] = 0
        outline = np.exp(np.fft.rfft(cepstrum).real)
        breath = np.fft.rfft(rng.standard_normal(size) * window)
        out[at : at + size] += np.fft.irfft(breath * outline) * window
    return band(out[size : size + many], 350, 9000)


def dry(x):
    return x


def thought(x):
    """Inside the head: close, dark and without a room."""
    return room(band(x, 90, 6500), 0.25, 0.06, 1800)


def ear(x):
    """A real whisper, right behind the own ear: only the rumble goes, and hardly any room comes."""
    return room(band(x, 110, 11000), 0.3, 0.05, 3000)


def near(x):
    """A recording that is a whisper already, somewhere in the dark."""
    return room(band(x, 150, 9000), 0.9, 0.12, 2600)


def spoken(x):
    return room(x, 0.5, 0.12, 3500)


def whispered(x):
    return room(whisper(x) + 0.12 * band(x, 200, 5000), 0.9, 0.16, 2600)


def hushed(x):
    """For one or two words, which a real whisper would swallow: a quiet voice with some breath."""
    return room(band(x, 180, 6500) + 0.35 * whisper(x), 0.5, 0.08, 3000)


def phone(x):
    x = band(x, 330, 3200)
    return band(np.tanh(1.8 * x / np.abs(x).max()), 330, 3200)


def tannoy(x):
    x = np.concatenate([np.zeros(RATE // 3), band(x, 380, 3400)])
    return room(np.tanh(1.6 * x / np.abs(x).max()), 2.0, 0.25, 2400)


def tape(x):
    """An old home video: narrow, a little unsteady."""
    drift = np.cumsum(1 + 0.003 * np.sin(np.arange(len(x)) / RATE * 5.1))
    x = np.interp(np.clip(drift, 0, len(x) - 1), np.arange(len(x)), x)
    return band(np.tanh(1.2 * x / np.abs(x).max()), 200, 4200)


def corridor(x):
    return room(band(x, 100, 6000), 1.1, 0.15, 2600)


def save(path, x, peak):
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    data = (x * 32767).astype("<i2").tobytes()
    command = ["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-"]
    subprocess.run(command + ["-ar", "32000", "-c:a", "libvorbis", "-q:a", "4", str(path)], input=data, check=True)


def tone_of(x):
    """The middle pitch in Hz, to tell a deep voice from a high one."""
    x = resample_poly(x, 1, 6)
    found = []
    for at in range(0, len(x) - 640, 320):
        frame = x[at : at + 640] - x[at : at + 640].mean()
        if frame.std() < 0.3 * x.std():
            continue
        same = np.fft.irfft(np.abs(np.fft.rfft(frame, 1280)) ** 2)[:640]
        lag = 20 + int(np.argmax(same[20:115]))
        if same[lag] > 0.45 * same[0]:
            found.append(8000 / lag)
    return float(np.median(found)) if found else 0.0


def audition(first, last):
    target = FREYA / "audition"
    target.mkdir(exist_ok=True)
    tts = load_model()
    for seed in range(first, last):
        x = trim(tts.synthesize(CAST["audition"], seed=seed))
        save(target / f"seed_{seed:03d}.ogg", x, -3)
        print(f"seed {seed} {tone_of(x):.0f} Hz {len(x) / RATE:.1f} s", flush=True)


def main():
    if sys.argv[1:2] == ["audition"]:
        audition(int(sys.argv[2]), int(sys.argv[3]))
        return
    texts = lines()
    wanted = sys.argv[1:] or [name for name in texts if name in CAST["lines"] or name.startswith(tuple(CAST["thoughts"]))]
    models = {}
    for name in wanted:
        line = CAST["lines"].get(name, {"who": "self", "how": "thought"})
        who = CAST["people"][line["who"]]
        if who.get("waiting"):
            continue  # Nobody has been found for this role yet.
        text = line.get("say", texts[name])
        if ":" in text:
            sys.exit(f"{name}: a name would be spoken: {text}")
        seed = line.get("seed", who["seed"])
        if "sample" in who:
            men = models.get("men") or models.setdefault("men", voice_men.load())
            x = trim(voice_men.speak(men, text, seed, line.get("manner", ""), FREYA / "men" / who["sample"]))
        else:
            tts = models.get("freya") or models.setdefault("freya", load_model())
            x = pitch(trim(tts.synthesize(text, seed=seed)), who.get("pitch", 0))
        x = globals()[line["how"]](x)
        save(OUT / f"{name}.ogg", x, line.get("peak", -9))
        print(f"{name} {len(x) / RATE:.1f} s {tone_of(x):.0f} Hz", flush=True)


if __name__ == "__main__":
    main()
