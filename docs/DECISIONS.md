# Decisions

Newest first. One line each: date · decision · reason · owner.

| Date | Decision | Reason | Owner |
| --- | --- | --- | --- |
| 2026-12-22 | T-014 follows the approved staging in PR #14. Arm WindowView for pillars 1 and 2 in the player's room, DoorView for pillar 3 in the final corridor. Reuse the facade only during these views. | Room 206 faces the rear yard. The real front pillars are behind the observer. Separate views preserve the floor plan and let earlier rubble be restored without replaying it. | codex |
| 2026-12-22 | T-014 supersedes the December 21 ownership rule. Codex owns spaces, models, lighting, animation and scenes. Claude owns gameplay, dialogue, audio logic and saves. | Keep parallel work separate. Claude manages the task rows for T-014 and T-015. | codex |
| 2026-12-22 | Split work by ability (AGENTS.md §8) and let Claude settle shared choices. Replaces the 2026-12-21 rule that both agents take any task. | Erdem asked for parallel work without collisions. | erdem |
| 2026-12-22 | The 10 open story points are settled with the proposals in `docs/SENARYO.md` (PR #14) | Erdem accepted all of them. | erdem |
| 2026-12-22 | T-015: a time cut is paid off by a faster clock, never by a jump. In round one the first correct answer only adds time. A wrong answer costs nothing and can be retried. | The GDD wants cuts to be felt as faster ticking and does not define wrong answers. | claude |
| 2026-12-22 | T-015: writing on the paper during the extra time ends the round at once. After the round 10 hint the paper is gone, so waiting is the only option left. | Immediate cause and effect, and a stuck player can always finish. | claude |
| 2026-12-22 | T-016: at least 4 traces must be reachable before the girls' corridor opens and 8 before the upper floors and cafeteria. The last scarf piece exists only once the hidden door does. | Counts open areas, so a trace behind its own gate would lock the game. | claude |
| 2026-12-22 | E is the general interaction key. The room corridor stays on floor 2. | Answers two open questions; both match what is already built. | claude |
| 2026-12-22 | T-013 reserves B01 and B02 for storage and staff. Number the 134 student rooms by floor and west-to-east door order. Only the player's room has a bare fourth bed. | Preserve mirrored pairs and keep the story clue unique. | codex |
| 2026-12-22 | T-013 keeps dithering but removes vertex snapping. Share static Sculta geometry for non-player rooms. Run `godot --headless --path . -s tools/bake_room_geometry.gd` after changing their layout, variants or meshes. | Prevent thin surfaces from crossing and avoid rebuilding meshes from GPU buffers at startup. Doors and collisions remain independent. | codex |
| 2026-12-22 | T-012 uses the same furnished unit for all 136 rooms. Reflect each adjacent unit before it enters the scene tree. Place landing windows outside reflected stair nodes. | Door hinges and collisions follow the reflected layout, while the operable sash stays on the right on both sides. The basement has two independent landings. | codex |
| 2026-12-22 | T-011 replaces the two-stop layout with B and floors 1–10. Floor 1 is the garden entrance level. Each wing has a normal stair, an escape stair and two lifts. | Keep every stop selectable until story restrictions are defined. Both scenes share the same building, with the original unit on floor 2. | codex |
| 2026-12-22 | T-010 replaces the level passage in T-009 with stairs and two independent lifts. Keep room coordinates local and place the hall 3.6 m below the corridor. | Both starts share one continuous route and retain door and lift positions. Only the ground floor and the room floor are playable. | codex |
| 2026-12-21 | T-009 shares one world and player between the garden, lobby and room. The courtyard scene inherits the room scene and starts outdoors. | Both start points remain playable. A level passage opposite the room connects the corridor to the lobby, preserving open doors on return. | codex |
| 2026-12-21 | T-008 keeps the courtyard in its own playable scene with three separate pillar instances on the entrance facade | The pillars can change independently later. The exterior uses dusk lighting without changing the room or project settings. | codex |
| 2026-12-21 | T-007 keeps the room, bathroom and corridor in one physics world. Doors use layer 1 and check layer 2 for the player before swinging. | Walk through both openings without loading or pushing the player. E is local to the controller for now. | codex |
| 2026-12-21 | T-006 uses four single storage beds and the same numbered headboard for the corridor clue | Owner confirmed the reference layout and GDD change. Dimensions are approximate. Only original Sculta assets ship. | codex |
| 2026-12-21 | T-002 uses a scene-local PS1View with a shared 3D world, nearest scaling toward 216 lines and the existing PSX dither material | Keep future subtitle UI outside the low-resolution pass and avoid global settings. The solid-color shader snaps to viewport pixels without a global precision uniform. | codex |
| 2026-12-21 | T-001 player origin is at floor level, with the camera offset inside the player scene | Spawn positions stay independent of eye height and capsule size | codex |
| 2026-12-21 | GUT 9.7.1 in `addons/gut/` | GUT README lists 9.7.1 (godot_4_7 branch) as the only release for Godot 4.7.x; 9.6.1 and main target 4.6 | claude |
| 2026-12-21 | Dialogue Manager 4.2.0 in `addons/dialogue_manager/` | v4 is officially released; 4.2.0 is the newest "for Godot 4.7" release, 4.3.0 targets Godot 4.8 | claude |
| 2026-12-21 | Godot AI 4.6.2 in `addons/godot_ai/`, from release asset `godot-ai-v4-plugin.zip` | Latest stable release; README requires Godot 4.7+ and names this zip for manual install | claude |
| 2026-12-21 | PSX shaders from godot-psx-style-demo v2.3.0 in `shaders/psx/` | Latest release (Godot 4 format); only shaders, dither texture and texture-free materials copied | claude |
| 2026-12-21 | Autoloads added by addons: `DialogueManager` (set in project.godot) and `_mcp_game_helper` (written by Godot AI in the editor) | Required by the addons themselves; not game autoloads, so §5 list is unchanged for game code | claude |
| 2026-12-21 | Godot project lives in the repo root (moved from nested `3-sutun/`) | AGENTS.md layout and `--path .` commands expect it there | erdem |
| 2026-12-21 | Godot 4.7.x, GDScript only | Addon support (Godot AI 4.7+, GUT 4.7 branch); Godot AI cannot build C# | erdem |
| 2026-12-21 | PS1 / retro low-poly style | Zero budget, hides imperfect agent-made assets, strengthens atmosphere | erdem |
| 2026-12-21 | Both agents may take any task; coordination via TASKS.md and branches | Work split by availability, not by domain | erdem |
| 2026-12-21 | Player-facing text Turkish only, stored in dialogue/data files | Single source; voice-over can be added later per line ID | erdem |
