# Credits and licenses

Every third-party asset, model, sound, music track, shader or voice model used in the game.

| File / folder | Source (URL) | Author | License | Notes |
| --- | --- | --- | --- | --- |
| `addons/gut/` | https://github.com/bitwes/Gut/releases/tag/v9.7.1 | Butch Wesley and contributors | MIT (`addons/gut/LICENSE.md`) | GUT 9.7.1, godot_4_7 line; test tool, not shipped in game logic |
| `addons/dialogue_manager/` | https://github.com/nathanhoad/godot_dialogue_manager/releases/tag/v4.2.0 | Nathan Hoad and contributors | MIT (`addons/dialogue_manager/LICENSE`) | Dialogue Manager 4.2.0 ("for Godot 4.7") |
| `addons/godot_ai/` | https://github.com/hi-godot/godot-ai/releases/tag/v4.6.2 | Godot AI contributors | MIT (`addons/godot_ai/LICENSE`) | Godot AI 4.6.2, release asset `godot-ai-v4-plugin.zip` (SHA-256 checked against release manifest); editor tool only |
| `shaders/psx/` | https://github.com/MenacingMecha/godot-psx-style-demo/releases/tag/v2.3.0 | MenacingMecha | MIT (`shaders/psx/LICENSE`) | Shaders, `psxdither.png` and 5 materials from v2.3.0. Paths changed to `res://shaders/psx/`; `psx-lit_mat.tres` was `crystal_ground_mat.tres`, `psx-light-volume_mat.tres` was `light-shaft_mat.tres` |
| `assets/audio/vo/` (women's lines) | https://github.com/freyavoiceai/FreyaTTS | Freya Voice | Apache-2.0 | Spoken by FreyaTTS-small on this computer with `tools/build_voices.py`; the model is not part of the repository |
| `assets/audio/vo/` (same files) | https://huggingface.co/openbmb/VoxCPM2 | OpenBMB | Apache-2.0 | Its audio decoder is used by FreyaTTS. The whole model speaks the lines of the two roommates and the two passers with `tools/voice_men.py`; it is not part of the repository |
