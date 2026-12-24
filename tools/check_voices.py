"""Writes down what every voice file really says and compares it with its line.

Run it after tools/build_voices.py. It needs the whisper filter of ffmpeg and the model
ggml-large-v3-turbo-q5_0.bin in D:/Yazilim/Tools/whisper, or WHISPER_DIR.

Usage, with the Python of build_voices.py:
    python tools/check_voices.py                     every file in assets/audio/vo
    python tools/check_voices.py passer_ran          only these lines
    python tools/check_voices.py --from FOLDER       the files of another folder
"""

import difflib
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import build_voices

FOLDER = Path(os.environ.get("WHISPER_DIR", "D:/Yazilim/Tools/whisper"))
MODEL = "ggml-large-v3-turbo-q5_0.bin"
ENOUGH = 0.9


def plain(text):
    """Only the letters, so that commas and capitals do not count."""
    text = text.replace("I", "ı").replace("İ", "i").lower().replace("30", "otuz")
    return " ".join(re.sub(r"[^a-zçğıöşüâîû ]", " ", text).split())


def heard(path):
    # Silence on both sides, because short sounds are easily missed. No drive letters in a filter.
    chain = (
        "aresample=16000,aformat=channel_layouts=mono,adelay=500,apad=pad_dur=1.5,"
        f"whisper=model={MODEL}:language=tr:queue=30:use_gpu=false:destination=-"
    )
    command = ["ffmpeg", "-v", "error", "-i", str(Path(path).resolve()), "-af", chain, "-f", "null", "-"]
    done = subprocess.run(command, cwd=FOLDER, capture_output=True, check=True)
    return " ".join(done.stdout.decode("utf8", "replace").split())


def main():
    sys.stdout.reconfigure(encoding="utf8")
    wanted = sys.argv[1:]
    folder = build_voices.OUT
    if wanted[:1] == ["--from"]:
        folder, wanted = Path(wanted[1]), wanted[2:]
    texts = build_voices.lines()
    # The main character only murmurs, nobody is meant to understand that.
    own = [name for name, line in build_voices.CAST["lines"].items() if line["who"] == "self"]
    names = wanted or sorted(path.stem for path in folder.glob("*.ogg") if path.stem not in own)
    wrong = 0
    with ThreadPoolExecutor(3) as pool:
        for name, words in zip(names, pool.map(lambda n: heard(folder / f"{n}.ogg"), names)):
            line = build_voices.CAST["lines"].get(name, {}).get("say", texts[name])
            same = difflib.SequenceMatcher(None, plain(line), plain(words)).ratio()
            wrong += same < ENOUGH
            print(f"{'ok   ' if same >= ENOUGH else 'CHECK'} {same:.2f} {name}: {line} | {words}", flush=True)
    print(f"{len(names) - wrong} of {len(names)} files say their line")
    sys.exit(1 if wrong else 0)


if __name__ == "__main__":
    main()
