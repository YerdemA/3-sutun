# Revision after the first full playthrough (2026-12-23)

Erdem finished the game and was disappointed: too short, too passive, cut into pieces, and it
felt as if we had saved ourselves work. This file is the plan. His 21 items are the measure.

## His items

| # | Item | Task |
| --- | --- | --- |
| 1 | No analog clock in the room, a digital clock on the desk of the character | T-056 |
| 2 | Finds are kept. Tab goes through them, G empties the hand | T-048 |
| 3 | The inner voice comments on every find and gives a hint | T-049 |
| 4 | The game runs too fast, slow it down | T-050 |
| 5 | Use all floors, maybe the garden, with small hints and rewards | T-050 |
| 6 | Opening without a cut: a hill of 10 to 15 s with the rumour and a view, finger reader, garden, stairs, lift, room, greeting, tired, lying down, eyes closing slowly | T-046 |
| 7 | No black screens between places | T-045 |
| 8 | Not every door has to open | T-051 |
| 9 | More interaction, more fear | T-052 |
| 10 | Subtitles designed for this game | T-053 |
| 11 | Writing and drawings that look made by hand. The drawings of Defne must frighten | T-054 |
| 12 | The hand of the puzzles is not the hand of Defne | T-054 |
| 13 | Wallet or pouch, not both. Decided: wallet | T-055 |
| 14 | More sound effects | T-057 |
| 15 | Free voices: different people, easy to understand. Codex can listen | T-058 |
| 16 | The opening is full of life: smokers, vampir-köylü, a ball. Natural, not robotic | T-047 |
| 17 | All mirrors work, more of them, and some show something that is not there | T-059 |
| 18 | New ideas are welcome | all |
| 19 | Both of us judge the whole game before we call it ready | T-060 |
| 20 | Sounds belong to places, each corridor and room holds a memory | T-057 |
| 21 | Criticise each other and ourselves | T-060 |

## One world (T-045)

Everything stands in one scene. Places that do not fit into the building stand far away from it.
A **passage** joins two doorways: through the open door the other place is seen, and walking
through moves the player without any cut. A door that leads to the wrong place is a rule of this
world (GDD, "Öteki katmanın kuralları"). Only the walk into the white light at the very end may
whiten the screen, it is part of the story.

## Route (T-050)

Every floor has a reason to go there, one room that opens, and one sound of its own.

| Chapter | Floor | What is there |
| --- | --- | --- |
| 1 | 2 | Lecture note with the formula n(n + 1), but n is torn off. Running calendar |
| 1 | 3 | The room of the student lost in 2025: the light is on, walls and desk full of sums, tally marks of nights without sleep. They are n |
| 1 | 2 | The calendar stops on the right day. A bell rings two floors up |
| 1 | 4 | Study hall behind a door that was locked. Seats, student card. Its door opens into the exam hall |
| 1 | 2 | The exam hall opens into the own room. First pillar |
| 2 | B | Washing machine, first piece of the scarf, later the corridor of the girls' dorm |
| 2 | 1 | Entrance hall, cafeteria with one laid place, and the garden: a page on a bench in the snow |
| 2 | 3 to 8 | Door handle with scarf on 3, writing seen only in the dark on 4, ringing phone on 5, steamed mirror on 6, running steps on 7 and 8 |
| 2 | 10 | The last page, at the window from which the girls' dorm can be seen |
| 2 | 2 | The door with the drawn number, the rescue. Second pillar |
| 3 | 5, 7, 9 | One classroom and one memory on each of these floors, found by the lullaby. On the way more and more pieces of home |
| 3 | B | Storage, endless corridor, third pillar |

Ways open step by step, so nobody searches ten empty floors. A closed way is a grille, a dark
lift key or a locked door, never a message.

## Who does what

Codex: places, models, figures, movement, light, drawings, and listening to all sounds.
Claude: passages, story logic, inventory, texts, subtitles, sounds, voices.
Both write tests and look at every place through the eyes of the player.

## Codex design review before the integrated playthrough

- A continuous camera can still leave the player passive. Give control back at the foot
  of the hill. Let the conversation pass within earshot even if the player stops to look
  down at the lights. Test stopping, turning back and ignoring the first lift.
- The route skips floor 8. Five consecutive trips to collect one trace each risk
  repeating the same action. Try a clue on 7 that can be checked from 8 by looking
  across the courtyard, with the destination already visible before the player goes up.
  Count decisions and discoveries during the test, separately from minutes spent walking.
- The current lecture note prints the value of n from the config. For the torn version,
  cover the answer before the first pickup, including in the inventory. Try solving it
  without commentary first. Give the player time to connect the tally marks to the tear
  before the inner voice explains the next step.
- A large cast still feels staged when everyone repeats a gesture regardless of company.
  Check the bench game on a second pass and listen for the pause between an accusation
  and a laugh. The animation periods differ, so a repeating audio bed can drift out of sync.
- The desk display needs full time of day. The old clock receives time until twelve,
  which loses the distinction between 07:47 and 19:47. The one-second change after a
  pillar also needs a visible cue on a four-digit display, for example a single colon blink.

## Findings of our own playthroughs (T-060)

An automatic player walks the whole game. It uses every object through the ray of the player.

- 2026-12-23: The hill, the garden, the lift ride, the greeting, room 306, the calendar, the
  study hall, all 15 traces, the rescue, three films, the endless corridor and the morning can
  be reached and used.
- 2026-12-23, open: In the opening the graphics driver runs out of resource descriptors
  (65536) after the walk through the garden. One world keeps the materials of all places
  loaded. With 262144 the error is gone. This is a project setting, so Erdem decides.
- 2026-12-23, fixed: A door that swings towards the player stopped at about 60 degrees when
  it was used from 1.3 m. Now the leaf moves the player aside.
- 2026-12-23, fixed: Nothing told the player about Tab and G. A note on the board at the gate
  names the three keys.
- 2026-12-23, fixed: Page 5 was behind the laundry and the garden had no use at night. Now
  the prints of a small bare foot run from the hall to a bench in the snow, a few steps ahead
  of the player, and none lead back. Page 5 lies on that bench.
- 2026-12-23, fixed: The cafeteria is behind the last door of floor 1. The chairs are up, one
  place is laid. Once page 2 is taken, every place is laid behind the back of the player.
- 2026-12-23, fixed: At night floors 3 to 10 looked the same. Now one thing lies under a lamp
  beside the door each floor hears its sound from: radio, tea, saz, slippers, ball, game
  table, bed, suitcase, feathers. Each can be touched. The ball rolls away and is back once
  nobody looks.
- 2026-12-23, fixed (code review): a grille opened without a sound when a page or a piece of
  the scarf opened the next floor; the scarf could come back into the pocket after loading;
  the dark writing of floor 4 could start while the player was on floor 3 or 5.
- 2026-12-23, open: No door drifts ajar at night any more, because every door that opens now
  belongs to the story.
- 2026-12-23, partly answered by the listening pass below: Nobody has listened to the new sounds.

### Codex visual review · T-060, highest impact first

I compared player-camera captures at 640×360, sampling the route at eye height.
This was a series of scene checks, not a continuous playthrough. I inspected all nine
corridor objects. The radio, ball and suitcase read best on the first pass.

1. **306 felt like a normal room with loose sheets.** The light appeared above the shade
   and the desk lacked signs of a long vigil. Moved the light under the shade, softened
   the shadow and placed four empty, stained cups on the desk and a packed bag at the lockers.
2. **The meal looked cold from the aisle.** Added rising steam over the one bowl, a luminous
   diffuser over its table and cool light from the window side. Claude, check whether the
   page stays readable when the other trays appear behind the player.
3. **The snow trail read as white paint on dry tiles.** Added windblown snow in sheltered
   patches with a clearer walking strip and lifted the light on the bench. Claude, mirror
   the footprint geometry on alternate steps. Both big toes currently face the same way.
4. **Floor 8 looked like a loose fence panel.** The inclined head of the frame stopped
   short of the wall. Added bent end contacts, exposed wire coils and a cool side light.
5. **The saz hovered at its base and looked like a paddle.** Lowered the bowl, added
   frets, a sound hole and warm reflected light.
6. **The feathers vanished into the grout.** Turned their broad faces upward, added
   shafts, varied the colour and lit them obliquely.
7. **The two teas looked like grey dots.** Enlarged the tray and its collision, coloured
   the tea, added saucer rims and lowered the spoon onto its support.
8. **The gate presented a blank white block.** Added panel joints and a dark painted
   plinth to the booth. Claude, time the two speaking passers against the downhill group
   so a player who stops can identify who is talking.
9. **The lift reflection resembled a second doorway.** Added subtle edge tarnish and a
   wipe mark fixed to the glass. No change to the figure, reflection camera or timing.
10. **The firs repeated identical bright bands.** Broke up the snow by slope and position.
    The opening still needs a continuous timing pass with sound before calling it finished.

### Claude handoff · T-060

The full suite passed 215 of 217 tests. Both failures are in test_loneliness_lead.gd.
At line 31 the first held light belongs to Radio, which cannot be collected as a trace.
Select a held trace ID explicitly. I checked that collecting page_4 reduces 14 lights to 13.
At line 53 the test expects eight upward barriers, while closed_ways.gd deliberately opens
both directions after the call. Confirm that rule and align the test with it.

Done by Claude, 2026-12-23: both tests, the mirrored footprints, and new versions of the 20
sounds named below. The voices wait for a voice model that Erdem has to approve.

A second and third listening on the same day found all 20 rebuilt sounds better. The least
convincing one is echo_8. The final automatic playthrough, in three parts, reached the end.

### Codex listening pass · T-060

I listened to 27 night cues and all 16 voice clips in isolation. These are listening notes,
not measurements of the in-game mix. Filenames are relative to assets/audio/night and vo.

- echo_1.ogg — The clean electronic chirp dominates the distant impact. Soften the chirp and let the room answer it.
- echo_2.ogg — The last swell cuts off with a bump. Fade the tail before the loop boundary.
- echo_3.ogg — Identical bright ticks suggest a metronome. Vary the strike and damp alternate rings.
- echo_4.ogg — The notes have the same buzzy attack. Vary pick pressure and mute a string between phrases.
- echo_7.ogg — The high rattle and following beeps sound like an arcade score. Use dry, irregular tile clicks.
- echo_8.ogg — The repeated rising hoot sounds comic. Replace it with a short spring creak under a fabric shift.
- echo_10.ogg — The two flutter bursts sound motorised. Vary their spacing and soften the second burst.
- keep_2.wav — The initial blip reads as a UI action. Start with a switch click and let static leak through.
- keep_4.wav — The hard electric twang overpowers the decay. Soften the attack and add a second sympathetic string.
- keep_5.wav — The two swishes are almost identical. Give the second slipper a shorter scuff.
- keep_7.wav — The upward pair of clean tones suggests a reward. Replace with tile hitting wood, then a quieter rebound.
- keep_8.wav — The rising whistle distracts from the bed. Add friction and shorten the pitch slide.
- keep_9.wav — The two hollow pops lack a latch. Add a dry catch before the case settles.
- snow_1.wav — The step starts with bright static. Add a dull heel impact underneath.
- snow_2.wav — Too similar to the first step. Shorten the crunch and accent the toe.
- snow_3.wav — The tail stops abruptly. Let a thin layer of grit settle.
- snow_4.wav — Another equally bright scrape. Try a quieter, heavier compression.
- far_kitchen.ogg — The tuned pings dominate. Dampen the rings and layer a tray scraping a counter.
- far_pipe.ogg — The evenly pitched pulses sound like a drum. Add plumbing rattle between pressure knocks.
- far_door.ogg — A smooth pitch sweep obscures the hinge. Break the motion with friction and a distinct latch.
- call_unreachable.ogg — Staccato vowels obscure the automated message. Record it in one breath before phone filtering.
- market_announcement.ogg — The PA wash smears consonants. Start with a clearly articulated announcement and reduce the wet mix.
- memory_table.ogg — The repeated chopped syllables erase the warmth. Use a relaxed take with connected vowels.
- memory_window.ogg — Each syllable restarts at the same pitch. Keep a single falling conversational contour.
- mother_call.ogg — The metallic double masks the intimate delivery. Use one close, dry take with a gentler phone filter.
- passer_missing.ogg — The syllable gaps break the rumour into beats. Record the whole thought while walking.
- passer_ran.ogg — The low robotic response is hard to parse. Use a second speaker with a quick, dismissive cadence.
- rescue_heart.ogg — The synthetic wobble masks the words. Sustain one quiet breath through the line.
- roll_call_answer.ogg — The response sounds muffled and swallowed. Bring the dry voice forward.
- roll_call_reply.ogg — Two isolated tones carry little speech. Restore the consonants before adding the hall tail.
- roommate_slept.ogg — The repeated vowel pulses sound like a malfunction. Use one sleepy, unhurried take.
- roommate_what.ogg — The flat final syllable sounds mechanical. Give the question a natural rise.
- whisper_anyone.ogg — Pitch pulses overwhelm the breath. Record an actual unvoiced whisper.
- whisper_is_it_gone.ogg — The three bright pulses resemble an alert. Keep a continuous exhale between words.
- whisper_leave_me.ogg — The hard consonant bursts sound processed. Back off the gate and keep the breath close.
- whisper_market.ogg — The ending repeats like a stuck sample. Let the voice trail into silence once.

## Second playthrough by Erdem (2026-12-23) · 15 notes

| Note | What changed |
| --- | --- |
| 1 | The opening plays by itself until sleep, the mouse stays free |
| 2 | Hints in the exam and the study hall no longer give the answer away |
| 3 | The wait is 60 + 30 s, and after 8 s without writing the hall answers: the clock grows quiet, light returns, other papers fall |
| 4 | The first paper is clean. Smears, ink and tears grow each round |
| 5 | Prints that are not human, steps that sound from the prints, a body nobody can walk through |
| 6 | Legs beside the desk while the eyes are on the paper, in another place each time |
| 7 | Chairs moved, the way to the window is free |
| 8 | Subtitles in a dark box with the name of the speaker |
| 9 | The character steps between the beds and bends down to the nightstand |
| 10 | Four whispers nobody can make out instead of a voice |
| 11 | The calls show the names and faces of Bişare Çeto and Musti Kusti |
| 12 | The door shuts behind the player and opens after the fall |
| 13 | Five shapes and three manners in the mirrors, now in the own bathroom too |
| 14 | The road goes on behind the start. Passers leave behind the buildings |
| 15 | See the decision about saving frames. Walking home, frames over 25 ms went from about 170 to 1 |

## Third round of notes by Erdem (2026-12-23)

| Note | What changed |
| --- | --- |
| Exam hall too bright | Pools of light, two dead lamps, three that go out and come back (`scripts/exam_hall/presentation/faulty_lamps.gd`) |
| Inner voice sounds bad | Open: short whispers and reactions from ElevenLabs, waits for Erdem |
| Cellar under water | The snowy ground of the garden ran through it at 2.15 m. A pit was cut into `hill_court.sculta` |
| Corridor sounds cut into talks | They fade out while somebody talks or thinks aloud |

## Fourth round of notes by Erdem (2026-12-24)

| Note | What changed |
| --- | --- |
| 1 · No getting up during the exam | The chair holds until the exam is over. The first try brings a thought |
| 2 · Which desk is mine | Every desk has a number, 306 is circled in red |
| 3 · Bed four keeps coming back | Every 24 m from the start of the corridor on, with thoughts that lead to the hair |
| 4 · Lit sign of the cafeteria | A light box over the door (Codex). The two signs on the way were too much and are gone again |
| 5 · The end plays by itself | From waking to the crack, only the head is free |
| 6 · Men's voices | The two roommates and the two students in the garden have men's voices from VoxCPM2 |
| 7 · More figures in the mirrors | Six of ten looks, three more shapes (Codex), own bathroom included |

Codex read this work critically. Fixed after that: the remains of 1998 come before the first bed, a key that is still held gets the player up when the exam ends, the thought about the exam waits for its turn, the seat cards are folded and stand by themselves, no figure behind a closed door, a rest after each figure, the look at the running clock cannot be missed, and the test follows the last walk to its end. Extra: the light of the endless corridor gets narrower and weaker in places, the fingers feel the empty window of the wallet, and the receding figure turns its head to the bed.

Later the same day: one canteen sign instead of three, Esc stops the game with a menu, and a page tells what the story is about without giving anything away.
