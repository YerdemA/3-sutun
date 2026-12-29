"""Cuts recordings that hold several lines, with long pauses between them, into voice files.

tools/voice_takes.json says which lines a recording holds, in their order. An empty name is a
line that is not used. The recordings lie in one folder as NAME_1.mp3 and NAME_2.mp3, one for
every take. The better take is chosen by ear or with tools/check_voices.py --from FOLDER.

Usage, with the Python of build_voices.py:
    python tools/cut_voices.py FOLDER TARGET          TARGET/1 and TARGET/2 get the takes
"""

import json
import subprocess
import sys
from pathlib import Path

import build_voices
import numpy as np

TAKES = json.loads((build_voices.ROOT / "tools" / "voice_takes.json").read_text(encoding="utf8"))
STEP = build_voices.RATE // 100


def read(path):
    command = ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ar", str(build_voices.RATE), "-ac", "1", "-"]
    return np.frombuffer(subprocess.run(command, capture_output=True, check=True).stdout, "<f4").astype(float)


def spans(x, many):
    """The `many` loud stretches of a recording: it is cut at its longest pauses."""
    blocks = np.sqrt((x[: len(x) // STEP * STEP].reshape(-1, STEP) ** 2).mean(axis=1))
    loud = np.flatnonzero(blocks > 0.03 * np.percentile(blocks, 98))
    gaps = np.diff(loud)
    cuts = np.sort(np.argsort(gaps)[::-1][: many - 1]) if many > 1 else []
    if any(gaps[cut] < 45 for cut in cuts):
        raise ValueError("there are fewer pauses than lines")
    starts = [loud[0], *(loud[cut + 1] for cut in cuts)]
    ends = [*(loud[cut] for cut in cuts), loud[-1]]
    return [x[max(0, a - 6) * STEP : (b + 12) * STEP] for a, b in zip(starts, ends)]


def main():
    folder, target = Path(sys.argv[1]), Path(sys.argv[2])
    for name, entry in TAKES["files"].items():
        for take in range(1, len(entry["takes"]) + 1):
            source = folder / f"{name}_{take}.mp3"
            if not source.exists():
                print(f"missing {source.name}")
                continue
            (target / str(take)).mkdir(parents=True, exist_ok=True)
            for line, x in zip(entry["lines"], spans(read(source), len(entry["lines"]))):
                if not line:
                    continue
                cast = build_voices.CAST["lines"].get(line, {})
                how = entry.get("how") or cast["how"]
                x = getattr(build_voices, how)(build_voices.trim(x))
                build_voices.save(target / str(take) / f"{line}.ogg", x, entry.get("peak", cast.get("peak", -9)))
                print(f"{take} {line} {len(x) / build_voices.RATE:.1f} s", flush=True)


if __name__ == "__main__":
    main()
