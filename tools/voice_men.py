"""The men's voices with VoxCPM2 (Apache 2.0), on this computer without a graphics card.

The two language models run in 8 bits, so that everything fits into 16 GB of memory.
"""

import os
import subprocess
import sys
import types
from pathlib import Path

import numpy as np

FREYA = Path(os.environ.get("FREYA_DIR", "D:/Yazilim/Tools/freyatts"))
MODEL = FREYA / "voxcpm2"
RATE = 48000


def _stub(name, **parts):
    module = types.ModuleType(name)
    for key, value in parts.items():
        setattr(module, key, value)
    sys.modules[name] = module


def _load_sound(path, sr, mono=True):
    command = ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ar", str(sr), "-ac", "1", "-"]
    data = subprocess.run(command, capture_output=True, check=True).stdout
    return np.frombuffer(data, "<f4").copy(), sr


def load():
    import torch
    from safetensors import safe_open
    from torch import nn
    from torch.ao.nn.quantized.dynamic import Linear as SmallLinear
    from torch.ao.quantization import per_channel_dynamic_qconfig
    from transformers import LlamaTokenizerFast

    torch.set_num_threads(max(1, (os.cpu_count() or 4) // 2))
    package = FREYA / "vox" / "voxcpm"
    _stub("librosa", load=_load_sound)
    _stub("torchaudio")
    # Only the second model is needed, not everything the packages import.
    _stub("voxcpm", __path__=[str(package)])
    _stub("voxcpm.model", __path__=[str(package / "model")])
    from voxcpm.model.voxcpm2 import AudioVAEV2, VoxCPM2Model, VoxCPMConfig

    config = VoxCPMConfig.model_validate_json((MODEL / "config.json").read_text(encoding="utf8"))
    config.dtype = "float32"
    vae = AudioVAEV2(config=config.audio_vae_config)
    state = torch.load(MODEL / "audiovae.pth", map_location="cpu", weights_only=True)
    vae.load_state_dict(state.get("state_dict", state), strict=False)
    # The large layers are laid out without memory and filled one after the other.
    plain = nn.Linear.__init__
    nn.Linear.__init__ = lambda self, *a, **k: plain(self, *a, **{**k, "device": "meta"})
    try:
        model = VoxCPM2Model(config, LlamaTokenizerFast.from_pretrained(str(MODEL)), vae, device="cpu")
    finally:
        nn.Linear.__init__ = plain
    with safe_open(str(MODEL / "model.safetensors"), "pt") as weights:
        names = set(weights.keys())
        for name, _ in list(model.named_parameters()):
            if name.startswith("audio_vae."):
                continue
            names.discard(name)
            home, _, last = name.rpartition(".")
            value = nn.Parameter(weights.get_tensor(name).float(), requires_grad=False)
            setattr(model.get_submodule(home) if home else model, last, value)
            part = model.get_submodule(home) if home else model
            is_done = last == ("weight" if getattr(part, "bias", None) is None else "bias")
            if isinstance(part, nn.Linear) and is_done and home.startswith(("base_lm.", "residual_lm.")):
                part.qconfig = per_channel_dynamic_qconfig
                above, _, own = home.rpartition(".")
                setattr(model.get_submodule(above), own, SmallLinear.from_float(part))
    print("left over in the file:", [n for n in names if not n.startswith("audio_vae.")][:5], file=sys.stderr)
    return model.eval()


def speak(model, text, seed, how="", voice=None, steps=10):
    """`how` describes the person or the manner. `voice` is a sound file of the person."""
    import torch

    torch.manual_seed(seed)
    said = f"({how}){text}" if how else text
    sound = model.generate(
        target_text=said,
        reference_wav_path=str(voice) if voice else "",
        inference_timesteps=steps,
        cfg_value=2.0,
        retry_badcase=True,
    )
    return sound.squeeze().float().numpy().astype(float)
