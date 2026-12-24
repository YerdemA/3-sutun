# Tasks

Status: `todo` → `doing` → `review` → `done`. Owner: `claude`, `codex` or `erdem`.
Take only `todo` tasks with no owner. One agent per task.

| ID | Task | Status | Owner | Notes |
| --- | --- | --- | --- | --- |
| T-000 | Dev environment setup: tool check, folder layout, addons, MCP check, smoke test | done | claude | Branch claude/T-000-setup |
| T-001 | Playable room: empty 4-bed dorm room (graybox), first-person controller (walk, look, crouch off), basic lighting | done | codex | Done when the room runs and a GUT test checks player spawn |
| T-002 | PS1 rendering: low internal resolution, vertex snapping, dithering, fog using `shaders/` | done | codex | After T-001 |
| T-003 | Dialogue setup: Dialogue Manager installed, `dialogue/intro.dialogue` with 3 sample inner-voice lines, subtitle UI | done | codex | Text from docs/GDD.md only |
| T-004 | Sculta props v1: bunk bed with number plate, locker, desk, chair as .glb | done | codex | Low poly, see AGENTS.md §7 |
| T-005 | `data/exam_config.tres`: exam duration, random time-cut range, extra-time, hint turns + GUT tests | done | codex | Numbers from docs/GDD.md Bölüm 1 |
| T-006 | Rebuild the playable dorm room and furniture from local reference proportions | done | codex | Keep photos local |
| T-007 | Match furniture and bed order, connect the room, bathroom and corridor with working doors | done | codex | Local references only |
| T-008 | Build the dorm facade and walkable courtyard from local references | done | codex | Fictional signage, three entrance pillars |
| T-009 | Connect the garden, entrance hall, corridor and dorm room | done | codex | Walkable in both directions |
| T-010 | Rework the garden and entry, connect the upstairs room by stairs and elevator | done | codex | Two working lifts and stairs between Z and 1 |
| T-011 | Connect mirrored wings, floor selection and garden access | done | codex | B and 1–10, twin wings and automatic entrances |
| T-012 | Open all room doors, rebuild basement and restore exterior views | done | codex | 136 rooms, 40 landing windows and separate basement wings |
| T-013 | Stabilize rendering, seal gaps and differentiate numbered rooms | done | codex | 134 student rooms, two service rooms and shared furniture meshes |
| T-014 | Exam hall and study hall graybox, distant analog clock, shared pillar collapse animation | done | codex | Pillars 1 and 2 are seen from the window of the player's room. No visible proctor |
| T-015 | Exam loop logic: time cuts, rounds, extra time, hints, question generator + GUT tests | done | claude | `ExamLoop` in `scripts/exam_hall/logic/`, no scenes |
| T-016 | Trace counter for Bölüm 2: 15 traces, area thresholds, hidden room, scarf + GUT tests | done | claude | `TraceProgress` in `scripts/traces/`, no scenes |
| T-017 | Connect `ExamLoop` to the exam hall | done | codex | After T-014 and T-015. No answer window: see T-023 and AGENTS.md §3.8 |
| T-018 | General interaction: `player.gd` calls `interact(actor)` on whatever the player looks at, instead of naming doors, lifts and the reader one by one | done | claude | Attach `InteractiveBody` or define `interact(actor)`. A small dot shows when something is usable; not yet checked on screen |
| T-019 | Lower draw calls and frame time in corridors and stairs | done | codex | T-013 measured a 22 ms median on a GTX 1650 Ti; 60 FPS needs under 16.7 ms. Checkpoint 4afcdb1 on `codex/T-019-corridor-performance` |
| T-020 | `GameState`, `SaveSystem`, and the way from the exam back to the room with the falling pillar | done | claude | Exported builds continue the save at start, editor runs start fresh. A new game option comes with the start menu |
| T-021 | Pick up traces and the student card in the world | done | codex, claude | 15 traces in `scripts/loneliness/trace_places.gd`. Found pages are held up and read (`held_page.gd`). The cafeteria gate waits for the cafeteria |
| T-022 | Lift: click the floor buttons on the panel inside the cabin, remove the `floor_panel.gd` window | done | codex, claude | AGENTS.md §3.8 |
| T-023 | Exam: sit at the desk and mark answers directly on the paper on it, remove any on-screen paper or answer box | done | claude | AGENTS.md §3.8. Claude adds answer choices to `ExamQuestion` first |
| T-024 | First-person arm model with press and write animations for T-022 and T-023 | done | claude | Blender, low poly |
| T-025 | Bölüm 2 moments, logic only: roll call, Defne's whispers, long look into the mirror, all spoken lines | done | claude | `RollCall`, `WhisperGuide`, `MirrorGaze` in `scripts/loneliness/`. No scenes or sounds yet |
| T-030 | Night in the dorm: dead and moving lamps, moonlight, hum, far sounds, footsteps | done | claude | First atmosphere pass. Numbers in `data/night.tres`, sounds from `tools/build_sounds.py` |
| T-031 | Exam hall and final corridor: dark windows, lamps that die from the far end, clock ticks, unseen invigilator steps, bell | done | claude | `scripts/exam_hall/presentation/exam_sounds.gd`. The spoken announcement waits for voice-over |
| T-032 | Things that change while the player looks away: chairs turn to bed 4, doors stand ajar | done | claude | `scripts/atmosphere/unseen.gd`. Writing on walls follows with the T-021 models |
| T-033 | Wear and dirt on walls, floors and ceilings | done | claude | `shaders/wear.gdshaderinc`, taken over while Codex was out of quota |
| T-034 | Bölüm 2 moments in the building: real mirror without the character, roll call that takes the lights, whispers from the side of Defne | done | claude | `scenes/loneliness/`. Try `loneliness_preview.tscn`. The `Defne` marker moves to the hidden room once it exists |
| T-035 | Bölüm 2: corridor of the girls' dorm behind the laundry with the market and its announcement (Sahne 12 and 16) | done | claude | `scenes/loneliness/market_corridor.tscn`, opens after 4 traces. T-021 can place traces inside |
| T-037 | Bölüm 2: the door with the drawn number, the hidden room, the rescue and the second pillar (Sahne 18 to 20) | done | claude | `scenes/loneliness/hidden_room.tscn`, signs in the room in `scenes/room/room_signs.tscn` |
| T-038 | Bölüm 3: classrooms with the three memories, the storage door and the endless corridor (Sahne 21 to 26) | done | claude, codex | `scenes/longing/`. Ends in the dorm for now, the morning is T-039 |
| T-039 | Final: the morning room, the wallet and the crack in the pillar (Sahne 27 to 29) | done | claude, codex | `scenes/ending/`. After SON the game resets and starts over, until the menu of T-040 |
| T-040 | Start menu inside the world, new game and continue | done | claude | `scenes/opening/opening.tscn` is the main scene. The papers on the board at the gate are the menu |
| T-042 | Opening: the way home, the missing notice, falling asleep at 19:47 and waking at 03:33 (Sahne 1 to 4) | done | claude, codex | `arrival.gd`, `evening.gd`, `waking.gd` in `scripts/opening/`, places and models by codex |
| T-044 | Guidance inside the world: what to do next in every chapter | done | claude | Phone and torn leaves lead to the calendar, stairs and lifts are closed while the story stays on one floor, lamps stay on over traces, the washer and the lullaby call |
| T-043 | Bölüm 1: from the room to the exam, with the running calendar and the study hall (Sahne 5 to 7) | done | claude | `scenes/stress/`: note on desk 1, calendar on the floor board, numbered seats in the study hall |
| T-045 | Seamless passages: doors open straight into the study hall, exam hall, classrooms and corridor, no fade, one world (item 7) | done | claude | `scripts/story/passage.gd`. See docs/REVISION.md |
| T-046 | Opening without a cut: hill road, finger reader, garden, stairs, lift to floor 2, greeting, lying down, eyes closing (item 6) | done | codex, claude | Codex: hill, campus, view. Claude: the walk and the lines |
| T-047 | Lively garden and halls in the opening: smokers, a round of vampir-köylü, a ball, natural movement (item 16) | done | codex | |
| T-048 | Inventory in the hand: everything found is kept, Tab goes through it, G empties the hand (item 2) | done | claude | No window, only the arm |
| T-049 | Inner voice comments on every find and hints at its use (item 3) | done | claude | `dialogue/` |
| T-050 | Slower pace and a route through all floors and the garden, with small rewards on the way (items 4, 5) | done | claude, codex | Route in docs/REVISION.md. Claude built the cafeteria (`scenes/loneliness/canteen.tscn`) and the prints in the snow |
| T-051 | Most room doors stay locked, only rooms with something in them open (item 8) | done | claude | |
| T-052 | More to do with the hands, and a pass for fear in every chapter (item 9) | doing | claude, codex | |
| T-053 | Subtitles that belong to the game (item 10) | done | claude | |
| T-054 | Handwriting and drawings that look made by a person. Three different hands: lecture notes, Defne, the lost student of 2013. New, frightening drawings (items 11, 12) | done | codex | |
| T-055 | The hair lies in the wallet, the pouch is gone (item 13) | done | codex, claude | |
| T-056 | Digital clock on the desk of the character instead of the wall clock in the room (item 1) | done | codex, claude | |
| T-057 | More sounds, and sounds that belong to one place: each corridor and room keeps a memory (items 14, 20) | doing | claude, codex | Codex listens and judges |
| T-058 | Free voices that differ from each other and can be understood (item 15) | doing | claude, codex | Women, announcements and passers done, Codex listened. The main character and the roommates need a model with men's voices |
| T-059 | All mirrors reflect, new ones in the lifts, and some show what is not there (item 17) | done | claude, codex | Codex: frames and the dark figure |
| T-060 | Both agents play and criticise the whole game, fix, and repeat before Erdem is told it is ready (items 18, 19, 21) | done | claude, codex | Findings go to docs/REVISION.md |
| T-061 | Fourth round of notes by Erdem: exam seat, bed four, canteen sign, last morning, mirrors, men's voices | doing | claude, codex | Only the men's voices are left. They wait for the VoxCPM2 download |
| T-041 | Full playthrough, sound balance and the Windows build | todo | claude, codex | The human listens and plays |
| T-036 | Close the open surfaces of the building: ground floor glass, transoms over both entrances, side walls | done | claude | The glass was lost because two parts in `courtyard_front.sculta` shared a name. `tests/test_model_sources.gd` guards this |
