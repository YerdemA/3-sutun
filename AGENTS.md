# AGENTS.md — 3 Sütun

Shared rules for every coding agent on this repo (Claude Code and Codex).
Read this file fully at the start of every session. Keep answers and diffs small.

## 1. Project in one paragraph

**3 Sütun** is a single-player, first-person, 3D psychological horror game set in a
fictional Turkish KYK dorm (Yüksektepe Erkek Öğrenci Yurdu). Engine: **Godot 4.7.x,
GDScript only** (no C#). Platform: **PC (Windows first)**. Visual style: **PS1 / retro
low-poly**. All player-facing text is **Turkish only**. Budget is **zero**: never use a
paid service, paid asset or paid API.

## 2. Source of truth

- `docs/GDD.md` is the only source for story, characters, puzzles and rules of the world.
  Never invent story, names, dates or mechanics. If something is missing or contradictory,
  stop and add a question to `docs/QUESTIONS.md`, then continue with work that does not
  depend on it.
- `docs/TASKS.md` is the task board. `docs/DECISIONS.md` is the decision log.
- If the GDD and code disagree, the GDD wins. Point out the mismatch in your summary.

## 3. Non-negotiable design rules

1. **No visible creatures, monsters or enemies. Ever.** Fear comes from sound, light,
   space and traces (drawings, writing, whispers). Nothing can hurt the player.
   Two exceptions (Erdem, 2026-12-23): a **mirror** may show a dark figure that is not there,
   and the **invigilator** of the exam shows only its legs, only while the eyes are on the paper.
2. **No jump scares.** No sudden loud stingers paired with something popping on screen.
3. The main character has **no name**. Never add one in text, UI, files or comments.
4. The mother's face is **never** clearly visible.
5. Real names are forbidden: no real dorm, university, city landmark or person.
6. Player-facing strings live **only** in dialogue/data files (see §6), never hardcoded.
7. Puzzle numbers (exam time, time cuts, trace thresholds) live in data resources, not in
   code, so they can be tuned without code changes.
8. **Everything happens through the character's eyes.** No input boxes, pop-up panels,
   notifications or on-screen widgets when the same thing can be done on the object itself:
   press the button in the lift, mark the paper on the desk. Show the character's arm with
   an animation where it helps. Subtitles stay.
9. **Nothing hangs in the air and nothing is illogical**, unless `docs/DECISIONS.md` lists it
   as a deliberate story anomaly. Every part touches what carries it: doors have a frame and
   a track or hinges, rails end in a wall or a post, lamps, signs and pipes reach the wall or
   ceiling. `tests/test_supports.gd` checks this. Add every new area to it, and look at the
   place from the player's eyes before calling it done.

## 4. Repository layout

```
addons/          third-party Godot addons (do not edit; see §9)
assets/
  models/        .glb exported from Sculta or Blender
  textures/      small PNGs (64–256 px)
  audio/         .ogg (music, ambience), .wav (short SFX)
  source/        .blend and .sculta source files
data/            .tres resources with tunable numbers
dialogue/        Dialogue Manager files (.dialogue), Turkish text
scenes/          .tscn, one folder per area (room/, corridor/, exam_hall/ ...)
scripts/         .gd files, mirrored by area; autoloads in scripts/autoload/
shaders/         PS1 shaders and materials
tests/           GUT tests (test_*.gd)
docs/            GDD.md, TASKS.md, DECISIONS.md, QUESTIONS.md
tools/           helper scripts for agents (PowerShell / Python)
```

Do not create new top-level folders without a decision in `docs/DECISIONS.md`.

## 5. GDScript conventions

- Static typing everywhere: `var speed: float = 3.0`, typed function arguments and returns.
- Files and folders: `snake_case`. Classes: `PascalCase` with `class_name` only when reused.
- One script per scene root; keep scripts under ~300 lines, split otherwise.
- Prefer signals over direct references between scenes. No `get_node("../../..")` chains.
- Autoloads allowed: `GameState`, `AudioDirector`, `SaveSystem`, `PillarManager`.
  Adding another autoload needs a decision entry.
- Run `gdformat` before every commit; `gdlint` must pass.
- Comments in English, short, only where intent is not obvious.

## 6. Text, dialogue and voice

- All Turkish text (inner voice, Defne's whispers, notes, wall writing, UI) is written in
  `dialogue/*.dialogue` (Dialogue Manager) or `data/*.tres`. One line = one key/ID.
- Keep each line short (subtitle length). Use correct Turkish characters (ç ğ ı İ ö ş ü).
- Voice-over is undecided. Every line must stay playable as subtitle + murmur sound, and
  each line ID must be able to map to an audio file later (`assets/audio/vo/<id>.ogg`).

## 7. Asset pipeline

- **Hard-surface props and architecture** (beds, lockers, desks, doors, corridors, the three
  pillars): generate with **Sculta** (MCP `sculta` or CLI), export `.glb` to
  `assets/models/`, keep the `.sculta` source in `assets/source/`.
- **Organic or detailed models** (silhouettes, clothes, remains, scarf): **Blender** via the
  `blender` MCP. Keep `.blend` files in `assets/source/`.
- Low poly by default. Textures 64–256 px, nearest filtering, PS1 materials from `shaders/`.
- Never use Blender MCP's paid or cloud tools (`generate_3d`, `generate_image`,
  `generate_video`, `render_cloud`). Never download third-party assets unless the license is
  CC0 and you record the source in `assets/CREDITS.md`.
- Reference photos of the real dorm are only for proportions. Never put a real photo,
  sign, room number or face into the game.

## 8. Working together (two agents, one repo)

1. Pick a task from `docs/TASKS.md` with status `todo`. Write your agent name
   (`claude` or `codex`) in the Owner column and set status `doing` in your first commit.
2. Work on a branch: `claude/T-012-short-name` or `codex/T-012-short-name`.
   Never commit directly to `main`. Never force-push.
3. Never work on a task owned by the other agent. If you need a file the other agent is
   changing, write a note in the task row and pick something else.
4. Small commits, imperative messages: `T-012: add exam timer resource`.
5. Finish with a PR (`gh pr create`) that lists: what changed, how you verified it,
   open questions. The other agent or the human reviews before merge.
6. Split by ability. **Codex:** spaces, Sculta and Blender models, light, shaders, animation
   (`scenes/`, `assets/`, `shaders/`, `scripts/exam_hall/presentation/` and the other area
   scripts). **Claude:** game logic, dialogue, audio logic, save (`scripts/autoload/`,
   `scripts/exam_hall/logic/`, `scripts/traces/`, `dialogue/`, `data/exam_config.tres`,
   `data/trace_config.tres`). Each agent writes tests for its own code and reviews the
   other's PRs. When a shared choice is needed, Claude decides and records it.
7. The main folder, the live Godot editor and Blender belong to Codex by default. Claude
   works in `.claude/worktrees/` with headless Godot. Only Claude edits the rows of
   `docs/TASKS.md`; report status changes in the PR.
8. Go beyond the task when it clearly makes the game better, within §3 and the GDD.
   List each extra in the PR.
9. Record any choice that future work depends on in `docs/DECISIONS.md` (date, decision,
   reason, owner).

## 9. Verify before saying "done"

Run these and report the results in your summary. Do not claim success without them.

```powershell
gdformat --check scripts tests
gdlint scripts tests
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

- New logic (timers, thresholds, state changes) needs at least one GUT test in `tests/`.
- For visual work, take a screenshot through the Godot or Blender MCP and check it yourself.
- If a check cannot run (missing tool, editor closed), say so explicitly.

## 10. Cost and context discipline

- Read only what the task needs. Search first (`rg`), then open the specific file.
- Never open or paste: `.godot/`, `*.import`, `*.glb`, `*.blend`, images, audio, `addons/`.
- Do not print long logs; show the relevant 20 lines.
- Prefer editing over rewriting whole files. Prefer one focused task per session.
- Use Context7 (or the Godot docs) for Godot APIs you are not sure about instead of
  guessing and retrying. This project targets Godot 4.7.

## 11. Safety

- Never commit secrets (itch.io butler key, tokens). They belong in GitHub Secrets.
- Do not delete or overwrite assets in `assets/source/` without the human's approval.
- Do not edit third-party code in `addons/`; updating an addon is its own task.
- Blender MCP runs with `BLENDER_MCP_SAFE_MODE=1` and `DISABLE_TELEMETRY=true`.
- Ask the human before: deleting files, changing project settings that affect all scenes,
  adding a dependency, or publishing anything.
