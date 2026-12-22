# Tasks

Status: `todo` → `doing` → `review` → `done`. Owner: `claude`, `codex` or `erdem`.
Take only `todo` tasks with no owner. One agent per task.

| ID | Task | Status | Owner | Notes |
| --- | --- | --- | --- | --- |
| T-000 | Dev environment setup: tool check, folder layout, addons, MCP check, smoke test | done | claude | Branch claude/T-000-setup |
| T-001 | Playable room: empty 4-bed dorm room (graybox), first-person controller (walk, look, crouch off), basic lighting | review | codex | Done when the room runs and a GUT test checks player spawn |
| T-002 | PS1 rendering: low internal resolution, vertex snapping, dithering, fog using `shaders/` | review | codex | After T-001 |
| T-003 | Dialogue setup: Dialogue Manager installed, `dialogue/intro.dialogue` with 3 sample inner-voice lines, subtitle UI | review | codex | Text from docs/GDD.md only |
| T-004 | Sculta props v1: bunk bed with number plate, locker, desk, chair as .glb | review | codex | Low poly, see AGENTS.md §7 |
| T-005 | `data/exam_config.tres`: exam duration, random time-cut range, extra-time, hint turns + GUT tests | review | codex | Numbers from docs/GDD.md Bölüm 1 |
| T-006 | Rebuild the playable dorm room and furniture from local reference proportions | review | codex | Keep photos local |
| T-007 | Match furniture and bed order, connect the room, bathroom and corridor with working doors | review | codex | Local references only |
| T-008 | Build the dorm facade and walkable courtyard from local references | review | codex | Fictional signage, three entrance pillars |
| T-009 | Connect the garden, entrance hall, corridor and dorm room | review | codex | Walkable in both directions |
| T-010 | Rework the garden and entry, connect the upstairs room by stairs and elevator | review | codex | Two working lifts and stairs between Z and 1 |
| T-011 | Connect mirrored wings, floor selection and garden access | review | codex | B and 1–10, twin wings and automatic entrances |
| T-012 | Open all room doors, rebuild basement and restore exterior views | review | codex | 136 rooms, 40 landing windows and separate basement wings |
| T-013 | Stabilize rendering, seal gaps and differentiate numbered rooms | review | codex | 134 student rooms, two service rooms and shared furniture meshes |
| T-014 | Exam hall and study hall graybox, distant analog clock, shared pillar collapse animation | doing | codex | Pillars 1 and 2 are seen from the window of the player's room. No visible proctor |
| T-015 | Exam loop logic: time cuts, rounds, extra time, hints, question generator + GUT tests | review | claude | `ExamLoop` in `scripts/exam_hall/logic/`, no scenes |
| T-016 | Trace counter for Bölüm 2: 15 traces, area thresholds, hidden room, scarf + GUT tests | review | claude | `TraceProgress` in `scripts/traces/`, no scenes |
| T-017 | Connect `ExamLoop` to the exam hall | todo | codex | After T-014 and T-015 |
| T-018 | General interaction: `player.gd` calls `interact(actor)` on whatever the player looks at, instead of naming doors, lifts and the reader one by one | todo | claude | Needed by the exam paper, traces and notes. Start after T-014, which may touch the player |
| T-019 | Lower draw calls and frame time in corridors and stairs | todo | codex | T-013 measured a 22 ms median on a GTX 1650 Ti; 60 FPS needs under 16.7 ms |
