# ROADMAP — Blackwood Estate

> **Status, 31 Dec 2026: Chapters 1-4 can be played to the end. Next: the plan for Chapter 5 (the attic), then building it.**
> Engine: **Godot 4.7.2 stable** (the version on Hetansh's laptop). Language: GDScript.

## Playtime built so far
**About 150 min of the 180 min target** (31 Dec, honest guess for a first-time player on Easy):
- Chapter 1: 15-20 min (not measured with a new player since it grew)
- Chapter 2: 22-26 min (Hetansh's estimate)
- Chapter 3: about 52 min (Hetansh's own tests on Easy added up: 19 + 14 + 12 + 7, including the times he was caught or hunted). The 12 is the lullaby puzzle: about 7 min for the puzzle, the rest from being caught on the way to the Study

- Chapter 4: about 60 min (a guess). Hetansh, who knows every puzzle: 26 min on Easy (caught once), about 41 min on Normal (31 Dec, caught twice, not counting the bug at the altar). Decision: long enough, don't stretch it

Chapters 5 and 6 are not built yet. No new player has tried Chapters 2-4, so these numbers still need a first-time tester.

---

## 1. How we work
1. Claude writes code in this GitHub repo (`hetansh2744/blackwood`) and pushes it.
2. Hetansh **pulls** it to the laptop (GitHub Desktop → "Fetch origin" → "Pull"), opens the project in Godot, runs it and confirms.
3. If Hetansh edits something in Godot, Hetansh commits + pushes, and Claude pulls before the next step. Nothing is overwritten silently.
4. One small step at a time. A commit after every working step, a tag after every milestone.

## 2. Folder structure (inside the Godot project)
```
blackwood/
├── project.godot            # Godot project settings (input map, autoloads, renderer)
├── export_presets.cfg       # Web + Windows export settings
├── CLAUDE.md  ROADMAP.md  ASSETS.md  blackwood-estate-design.md
├── scenes/
│   ├── main/                # main.tscn (boots the game), main_menu.tscn
│   ├── ui/                  # pause menu, settings, HUD, pocket-watch timer, journal
│   ├── player/              # player.tscn (first-person controller + flashlight)
│   ├── ghost/               # ghost.tscn
│   ├── interactables/       # door, key, note, hiding spot, puzzle props
│   └── levels/              # one scene per zone: grounds, ground_floor, second_floor, basement, attic
├── scripts/
│   ├── autoload/            # always-loaded managers: game_state, settings, save_system, audio_manager
│   ├── player/  ghost/  ui/  interactables/  puzzles/
├── assets/
│   ├── models/  textures/  materials/
│   ├── audio/ (ambience, sfx, music, voice)
│   └── fonts/
├── data/                    # chapters, objectives, notes and relics as simple .tres/.json files
└── references/              # Hetansh's image pack (git-ignored, never shipped)
```

## 3. Rendering plan (good looks + playable everywhere)
- **Windows:** Forward+ renderer: SDFGI, volumetric fog, SSAO, glow, real-time flashlight shadows, baked lightmaps for static rooms.
- **Web (itch.io):** Godot's web export uses the **Compatibility** renderer, which has **no SDFGI, no volumetric fog, no SSAO**. Web fallback: baked lightmaps, depth fog, glow, vignette/film-grain shader, fewer shadow-casting lights. A "Quality" setting picks the path automatically.
- **60 fps target:** occlusion culling, one zone loaded at a time where possible, low-poly props with shared materials, limited real-time shadows.
- **itch.io limits:** keep the web build small (aim < 150 MB total, compressed textures/audio). Check size at every milestone.
- **Web-safe code rule:** no OS-specific code, no file paths outside `user://` and `res://`, no threads in web builds.

## 4. Chapter outline — how we reach 3+ hours
Your spec gives each chapter its zone, its main timed puzzle and its hiding spots. A single puzzle per chapter is about 10–15 minutes, so to reach 3 hours each chapter needs a **chain of 4–6 objectives** inside the same rooms. The objective chains below are **my proposal** (all inside the spec's rooms, no new rooms). Change anything you like.

| Ch | Zone | Proposed objective chain (★ = your spec's main timed puzzle) | Target |
|---|---|---|---|
| 1 | Gatehouse & Grounds | Climb past the South Iron Gate → find a lantern/flashlight at the gatehouse → search the Conservatory for the shed key → collect 3 fuses around the grounds → ★ **Fuse Box** in the shed (90–120 s) powers the porch → unlock the Front Porch | 30–35 min |
| 2 | Grand Foyer & East Wing | Explore the Foyer, see the 3-crest seal → find crest 1 (Dining Room, set table) → find the clock key (Kitchen/Pantry) → ★ **Grandfather Clock** in the Servants' Parlour → crest 2 from the clock → crest 3 from the Servants' Quarters → break the seal, open the Central Staircase | 35–40 min |
| 3 | West Wing & Library | Reach the Balcony → Library ladder puzzle for the Gallery key → find portrait clues in the Master Bedroom (fireplace lever) and Study → ★ **Portrait Alignment** in the Gallery → hidden Study bookcase opens to the basement | 40–45 min |
| 4 | Flooded Basement | Descend to the Wine Cellar → find the valve handles (Wine Cellar + corridor) → ★ **Boiler Pressure Valves** drain the Flooded Hall → cross to the Old Chapel → find the ritual item → unlock the dumbwaiter shortcut to the Kitchen | 40–45 min |
| 5 | Attic & Reckoning | Lower the attic stair from the West Wing → search the Nursery for the altar pieces → ★ **Altar Seal** in the Ritual Room (ghost patrols): the door is shut | 60+ min |
| 6 | The Last Night (added 29 Dec) | Back down through the changed house → lamp oil and dry wood → ★ burn the body in the chapel and keep the fire going → sunrise walk | 30–40 min |

**Playtime so far (27 Dec, for a first-time player):** Chapter 1 ~15-20 min (guess), Chapter 2 ~22-26 min (Hetansh's estimate; his 14:00 was a speed run, and in Chapter 1 a new player needed twice his time: 7:06 against 3:43). Together ~40-45 min of the 180. Goal: Chapter 2 ~30 min, Chapters 3-5 ~45 min each. Needs a first-time playtester to check.

**Total:** about 3 h 00 – 3 h 20 first playthrough (deaths restart the chapter, which adds time for most players). **12 Memory Relics** hidden across all zones add 20–40 min for completionists. A completion timer runs all game and shows on the end screen.

**Ghost escalation:** Ch1 stalking only (seen far away) → Ch2 first patrols and first hunt on timer fail → Ch3 patrols the long Gallery → Ch4 hunts in tight corridors and water (splashing is loud) → Ch5 aggressive patrols, then a full chase.

**Not in the spec yet (needs your decision later, before Milestone 7):** the player character, what the notes after Chapter 1 say, exactly where the 12 relics are, and what the ritual vs. banishment endings show. I'll propose these when we get there.

## 5. Asset sources (free only; every asset logged in ASSETS.md)
| Need | Source | Licence |
|---|---|---|
| Textures (stone, oak, wallpaper, brick, marble) | ambientCG.com, polyhaven.com | CC0 |
| HDRI sky (night/fog) | polyhaven.com | CC0 |
| Furniture & props | polyhaven.com models, Kenney.nl (furniture, tools) | CC0 |
| Ghost model | "Terrifying Hooded Horror Woman" by PurplePoint (Sketchfab, CC BY 4.0) + Mixamo animations (chosen by Hetansh 16 Dec) | CC BY (credited) / Mixamo licence |
| Sound effects | freesound.org (CC0 preferred; CC-BY credited), Kenney audio packs | CC0 / CC-BY |
| Music / drones | freesound.org CC0 drones, or made in free tools | CC0 |
| Fonts | Google Fonts (e.g. IM Fell for 1920s notes) | OFL |
No CC-NC (non-commercial) assets, so the game can be sold or released anywhere.

## 6. Milestones
| # | Milestone | Status |
|---|---|---|
| 1 | Project scaffold: folders, input map, main scene, pause, settings, save/load, export presets | **Done** (tag `Milestone-1-complete`): tested in editor, Windows .exe and browser |
| 2 | First-person controller + flashlight with battery | **Done** (tag `Milestone2-complete`): walk, look, sprint/stamina, crouch, head-bob, controller, flashlight, battery, HUD |
| 3 | Interaction: examine, pick up, notes, doors, hiding spots | **Done** (tag `Milestone-3-complete`) |
| 3b | **Chapter 1 grounds** (Gatehouse & Grounds from the spec, realistic look, side buildings, hiding spots, fog, pines, first ambient scares) | **Done** 16 Dec (tag `Milestone-3b-complete`) |
| 4 | Ghost AI (dormant → stalking → hunting), tension, sanity, chapter-restart on death | **Done** 18 Dec (7 steps: patrol, senses, hunts, teleport kill, sanity, sounds, systemic scares) |
| 5 | Chapter/objective system, pocket-watch timer, journal | Steps 1-6 done; step 7 waits for a first-time playtest |
| 6 | Audio: drones, tension layers, stingers, spatial whispers | All 6 steps built 22 Dec, step 6 waiting for Hetansh's test |
| 7 | Story, notes, scripted scares, relics, both endings | |
| 8+ | Build the 5 zones chapter by chapter, then polish & release on itch.io | |

## 7. Milestone 1 — steps (each one is tested before the next)
0. **Setup on your laptop:** install Git + GitHub Desktop, clone this repo to e.g. `C:\Users\<you>\blackwood`, and open it in Godot 4.7.2 later. *(Test: you can see CLAUDE.md in the folder.)*
1. **Create the Godot project** with Forward+, the folder structure above, and `.gitattributes`. *(Test: the project opens in Godot with no errors.)*
2. **Input map:** move (WASD), look (mouse), sprint (Shift), crouch (Ctrl/C), interact (E), flashlight (F), journal (J/Tab), pause (Esc), plus controller buttons. *(Test: Project Settings → Input Map shows them.)*
3. **Main scene + greybox test room:** floor, walls, one light, a placeholder camera. *(Test: press F5 and see the room.)*
4. **Autoloads** (scripts Godot keeps running in every scene): `GameState` and `Settings`. *(Test: a print message appears in the Output panel.)*
5. **Pause menu:** Esc pauses the game and shows Resume / Settings / Quit. *(Test: Esc freezes and unfreezes.)*
6. **Settings menu:** master/music/SFX volume, mouse sensitivity, quality (Low/Medium/High), saved to `user://settings.cfg`. *(Test: change settings, quit, reopen: they stick.)*
7. **Save/load of progress** to `user://save.json` (works in the browser too). *(Test: a debug key saves, restart, it loads.)*
8. **Export presets** for Web and Windows; first test web build in your browser. *(Test: the greybox room runs from a local web server.)*
9. Commit, tag `milestone-1`, update this roadmap.

**Milestone 1 result:** all 9 steps done and tested by Hetansh on an Intel Iris Xe laptop.

## Milestone 2 — steps
1. **Player scene: walk (WASD / left stick) + mouse-look**, gravity, collisions; replaces the placeholder camera. *(Test: walk around the room, can't pass through walls.)*
2. **Sprint with stamina + crouch** (Ctrl/C; can't stand up under something low). *(Test: sprint slows when stamina runs out; crouch lowers the view.)*
3. **Subtle head-bob, controller look, sensitivity** working live from Settings. *(Test: gentle bob when walking; change sensitivity in Settings.)*
4. **Flashlight** (F / Y): cool-white spotlight with shadows, slight sway. *(Test: toggles on/off, lights the room.)*
5. **Battery**: drains while on, flickers when low, dies at 0; test battery pickup; small HUD battery bar. *(Test: watch it drain, pick up a battery.)*
6. Commit, tag, update this roadmap.

**Milestone 2 result:** all steps done and tested by Hetansh. Changes from his playtests: darkness outside the beam ~3%; controller sprint = click L3 (toggle) or hold LB; battery lasts 10 min, spares are hidden per area (1 per level, more in long ones) with a found/total counter.

## Milestone 3 — steps (planned, starts 11 Dec)
1. **Look-at + prompt**: a small dot in the screen centre; looking at something usable shows "E — Pick up battery" etc. A shared `Interactable` script every usable object builds on.
2. **Pick up items + inventory**: keys and key items go into a small inventory; spare batteries switch to press-E.
3. **Examine**: hold an item up close and turn it with the mouse to spot clues (e.g. a number scratched on the back).
4. **Notes**: read letters/diaries on an old-paper overlay; every note is kept for the journal (Milestone 5).
5. **Doors**: swing open/closed; locked doors need the right key ("It's locked." / "Used the Shed Key").
6. **Hiding spots** from the spec: wardrobe/locker (step in, view through the gap, step out) and under furniture (crouch under bed/table).
7. Save picked-up items and read notes with the game; commit, tag, update this roadmap.
8. **Title screen** (Hetansh's request): New Game / Load Game / Settings / Quit; pause menu gets Save Game and Quit to Main Menu.

### Milestone 3b — Chapter 1: Gatehouse & Grounds (80 × 110 m, Hetansh chose 13 Dec) — DONE 16 Dec
1. **Layout**: ground, iron fence, locked South Iron Gate (start), winding gravel driveway, courtyard + dry fountain, mansion front with porch and locked front door, placeholder blocks + signs for the side buildings. New Game now starts here.
2. **Side buildings**: Conservatory (west, glass roof frame, dead vines) and Caretaker's Shed (east, enterable). DONE 15 Dec.
3. **Hiding spots**: Tall Tool Locker in the shed (DONE 15 Dec); overgrown hedge by the Conservatory's south end (DONE 16 Dec, `hiding_hedge.tscn`).
4. **Night outside**: placeholder sky, ankle-to-waist ground fog, tree line/pines (with web-safe fallback). DONE 16 Dec: `GroundFog` FogVolume (Medium/High desktop; height fog is the fallback on Low/web) and ~75 procedural swaying pines (`pine_tree.gd`, `pine_needles.gdshader`).
5. **Walk-through timing (16 Dec):** the full route (gate, Conservatory key, shed battery, front door) is about 220 m, so under 2 minutes of pure walking, or roughly 5-10 minutes on a first, careful play in the dark. The 3-hour target needs about 35 minutes per chapter, so Chapter 1 still needs its timed Fuse Box puzzle, notes, a Memory Relic or two and ghost encounters (Milestones 4-7).
6. **Hooks**: Fuse Box spot in the shed (puzzle comes with the chapter system), hidden spare battery, walk-through timing check.
   - 15 Dec (Hetansh: "can't find a key or battery"): Front Door Key on the small table at the back of the Conservatory (moves behind the Fuse Box puzzle in Milestone 5); spare battery under the shed workbench. Fallen logs, stumps and rocks are now solid.

### Chapter 1 look pass (Hetansh, 14 Dec: "make it look like real buildings, more detailed, darker")
- Done: CC0 Poly Haven textures and models, procedural dead trees (bark-wrapped, snapped/leaning variants), wrought-iron fence, detailed mansion facade, ground shader (forest floor + leaf patches + gravel path from a mask), dry grass, branches/logs/ferns/weeds/wood pile, darker night lighting, Medium/High desktop effects.
- Done 15 Dec: the **Conservatory** (`scenes/environment/conservatory.tscn`): rusted iron-and-glass frame on a stone base, smashed roof with a dead tree growing through it, broken panes and glass on the floor, dead vines (`dead_vines.gd`), rotting potting benches, toppled clay pots, an empty rocking chair.
- Done 15 Dec: the **Caretaker's Shed** (`scenes/environment/caretakers_shed.tscn`): plank walls on a stone footing, a working door, a roof with missing boards, a boarded window, workbench with vice and tools. Inside: the **Tall Tool Locker** hiding spot (`scenes/interactables/tool_locker.tscn`, peek through its vents) and the **Fuse Box** (placeholder `fuse_box.gd`; the timed puzzle hooks into its `FuseBoxSpot` in Milestone 5).

### Ghost model (16 Dec, before Milestone 4)
- Hetansh's reference: a video of a veiled woman, glowing eyes, long gown, still then jerking, head snapping, mouth stretching. He chose the free Sketchfab "Terrifying Hooded Horror Woman" (CC BY) plus Mixamo animations.
- Built: `scenes/characters/ghost.tscn` (`ghost_body.gd`: matte material, animations idle/walk/run/scream/attack/crawl, retargeted through bone maps) and `head_twitch.gd` (the head-snap from the video). Test stage: `scenes/characters/ghost_preview.tscn` (F6, keys 1-6).
- **Milestone 4 plan (steps):**
  1. She walks the yard: navigation mesh for Chapter 1, patrol points, walk/idle (dormant + stalking). **DONE 17 Dec**: `ghost_ai.tscn`/`ghost_ai.gd`, 14 patrol points north of the driveway bend, navmesh `assets/navigation/chapter1_navmesh.res` (re-bake with `tools/bake_chapter1_navmesh.gd` after moving obstacles). She can't hurt you yet.
  2. Senses: sight cone (you're easier to see with the flashlight on), hearing (sprinting, doors), hiding hides you unless she saw you get in. **DONE 17 Dec**: `ghost_senses.gd` (sight 9 m dark / 24 m flashlight, x0.6 crouched, 120° view, 2 m "feels you behind her", walls block, glass + fence bars don't; footsteps 15/5/1.2 m sprint/walk/crouch, doors 8 m). New states: WATCH (stares 2 s), INVESTIGATE, LOOK_AROUND. F4 shows her state in debug runs. The ghost files are now native `ghost_model.scn` + `ghost_animations.res` (originals in `source/`, ignored by Godot).
  3. States driven by tension: dormant, stalking, hunting (faster, searches, gives up after a while). Until the Milestone 5 timer exists, a debug key starts a hunt. **DONE 17 Dec**: tension 0-100 (+50/s while she sees you; seen closer than 7 m = instant hunt; 0.6 s stare, +8 per noise, -2/s fading). DORMANT < 35 <= STALKING (drifts to patrol points near you, 1.4 m/s) < 100 = HUNTING: she shrieks (0.8 s warning; Hetansh 17 Dec: reactions must be instant), runs at 3.6 m/s (you walk 2.5, sprint 4.5), searches 8 m around where she lost you for 20 s, then gives up (back to stalking, 25 s before tension can start another hunt). `sight_starts_hunt` can be switched off per chapter (the outline says Ch1 = stalking only; currently ON for testing). Debug: H starts a hunt, F4 shows mood/state/tension.
  4. Caught: attack-animation jumpscare with a scream, then the chapter restarts. Hetansh (17 Dec): once she can kill you, she must close in FAST (sprint/run animation) and lunge aggressively, so the catch lands as a real jumpscare, not a slow walk-up. **DONE 17 Dec** (Hetansh chose the "mix"): during a hunt, if she sees you within 9 m she VANISHES (0.3 s) and reappears in your face (0.85 m) (17 Dec: Hetansh said 4 m looked like running), shrieks (scream anim + CC0 scream), attacks; red flash, black, "She found you.", chapter restarts (`GameState.restart_chapter()` restores progress from when the level loaded; the play timer keeps counting). Mid-chase she blinks 11 m ahead of you (first after 2 s, then every ~6 s, when 12-22 m away). Hiding: if she saw you get in, she drags you out.
  5. Sanity: drops near her and in the dark; heartbeat, screen distortion, HUD bar. **DONE 18 Dec**: `scripts/player/sanity.gd` (child of Player). Drains near her (up to 5/s), while she is on screen (4/s), in the dark with the light off (0.6/s), during hunts (1/s); recovers 2.5/s after 3 calm seconds. Below 70: heartbeat (50-105 bpm, muffled thump; Hetansh: faster sounded like knocking) + `sanity_effect.gdshader` (wobble, colour split, closing dark edges, desaturation; web-safe). Below 30: whispers, HUD bar flickers. At 0 she senses your fear and hunts (sanity back to 30).
  6. Her sounds: dragging footsteps, off-key humming that grows louder, a stinger when a hunt starts. **DONE 18 Dec**: `ghost_sounds.gd` (child "Sounds" of GhostAI): 3D dragging steps timed to her speed (louder running), looping humming pitched to 0.92 (louder when stalking, cuts out during hunts/blinks), hunt sting via the new `hunt_started` signal. All CC0 Freesound.
  7. Systemic scares: eyes that glint in the flashlight, dark mist at her feet, appearing behind you. **DONE 18 Dec**: `ghost_presence.gd` (eyes on a BoneAttachment3D: faint glow in the dark, bright glint in your beam; CPUParticles3D dark mist trail, web-safe). "Behind you" = new LURK state in `ghost_ai.gd`: every 70-150 s while not hunting she appears 3.5 m behind you (you hear the humming at your back); when you turn and see her she vanishes back to where she was. Debug key J. **Milestone 4 complete** (awaiting Hetansh's test + tag).

### Milestone 5 plan: objectives, timed tasks, journal (proposed 18 Dec)
1. **Objective system**: each chapter has an ordered list of objectives (a simple data file per chapter). The current objective shows as a short line of text (top-left) that fades in when it changes; progress is saved and resets with the chapter on death. **Hetansh chose (18 Dec):** objective text + journal for everyone, plus a faint marker over the next goal only on an Easy difficulty (off by default). **DONE 19 Dec**: `scripts/objectives/` (Objective + ChapterObjectives resources, ObjectiveTracker, ObjectiveArea), chapter data in `data/objectives/chapter1.tres` (edit in the Inspector). Things report events with `GameState.report()` (`picked:<item_id>`, `unlocked:<door>`, `tried_locked:<door>`, `reached:<area>`); counts are saved and reset on death. HUD objective line top-left. Provisional Ch1 list (3 objectives) until step 2.
- **Tuning 22 Dec (Hetansh: she sees too far):** sight with flashlight on 9 m (Easy/Normal) / 16 m (Hard); flashlight off 4 / 5 / 9 m. Instant hunt 4 / 5 / 7 m. Tension from being seen 35/s (was 50: ~3 s from afar), fades 5/s (was 2).
- **Fix 22 Dec (Hetansh: killed in the hedge after ~1 min hidden):** "she saw you hide" was remembered forever, and could even be set by her "behind you" scare or by a glimpse from far away. Now it only counts if she was within 15 m and not lurking, she can only use it within 9 m of the spot, and she forgets it when a hunt ends.
- **Fix 19 Dec (Hetansh's playtest video):** hiding in the hedge, his sanity hit 0 → "fear" hunt → she ran in place at the hedge forever (chasing a spot she couldn't reach) and kept re-hunting. Now: no fear hunts while hidden (and 60 s cooldown), drain x0.4 while hidden; a hunt on a hidden player targets a rough spot 4-7 m off; an unreachable/stuck chase turns into a 20 s search; after giving up she walks to the patrol point farthest from you and calms down (dormant).
2. **Chapter 1 objective chain** (spec rooms only): the gate slams shut behind you → find a way into the mansion (Front Door locked, porch dark) → search the Conservatory for the shed key → collect 3 fuses hidden around the grounds → ★ repair the Fuse Box in the shed → the porch lights come on and the Front Door Key drops / the door unlocks → enter the mansion (end of Chapter 1). The Front Door Key moves from the Conservatory table to this chain. **DONE 19 Dec (steps 2's placeholder Fuse Box)**: objectives in `data/objectives/chapter1.tres`: try the Front Door (locked, "the power must be out") → Shed Key on the Conservatory table → ShedDoor (locked, key used up) → 3 fuses (`fuse_pickup.tscn`: fountain rim, woodpile top, Stump2 by the west fence) → Fuse Box (`fuse_box.gd`, for now just inserts the fuses) reports `power_restored` → PorchPower lamps flicker on (`power_lights.gd`) + Front Door unlocks (`unlock_event`) → "Enter the mansion" (finished in step 6).
3. **Timed tasks + pocket watch**: a reusable "timed task" (starts when you open the panel; 90-120 s for the Fuse Box). A pocket-watch dial in the corner of the screen plus a ticking that speeds up near the end (the spec: the timer must always be visible or audible). Time runs out = the ghost hunts (`start_hunt()`), and you must hide. **DONE 20 Dec**: `scripts/ui/pocket_watch.gd` (in the HUD, group "task_timer": `start_task(name, seconds)`, `finish_task()`, signal `time_ran_out`). Watch dial top-right with a shrinking red wedge + m:ss; CC0 tick once a second, speeding up to 4/s and louder in the last 30%; red pulse in the last 25%. Time limits x1.5 Explore (never fails) / x1.4 Easy / x1 Normal / x0.7 Hard. Fuse Box: open the panel (noise 10 m) → 100 s → push in 3 fuses → main switch; time out = she hunts, panel slams shut, fuses stay in your pocket. Debug key T = 20 s test timer.
4. **Fuse Box puzzle**: insert the 3 fuses, then set the switches to match a wiring diagram found on a note in the shed, all against the clock. Wrong switch = sparks + noise the ghost can hear. **DONE 20 Dec**: after the 3 fuses go in, five switches (1-5, `fuse_switch.gd`, made in code by `fuse_box.gd`) appear, all down. The "Wiring Diagram" note on the shed workbench says 1 UP, 2 DOWN, 3 DOWN, 4 UP, 5 UP (`solution` export on the FuseBox must match the note). Main switch with the wrong pattern = short-circuit sound (CC0), flash + sparks, noise 20 m, -10 s on the watch. Time out resets the switches.
5. **Journal** (J / Tab): pauses the game; pages for current objective, notes read (re-readable), items carried, Memory Relics found (x / 12), spare batteries. (The debug "behind you" key moves from J to G.) **DONE 20 Dec**: `scenes/ui/journal.tscn` + `scripts/ui/journal.gd` (inside the HUD; J / Tab / controller Back, Esc also closes; pauses the game). Pages: Objectives (done ones greyed, current in bold, later ones hidden), Notes (list + re-read), Items (inventory + spare batteries found/total), Progress (chapter, difficulty, relics x/12, notes read, time played). Debug lurk key is now G.
5b. **Difficulty** (Hetansh asked 19 Dec): chosen on New Game, shown in the pause menu. Proposed: **Explore** (no ghost, timers can't fail: learn the map), **Easy** (unlimited battery, faint objective marker, longer timers, slower ghost, slower sanity drain), **Normal** (as built), **Hard** (shorter timers, faster ghost, bigger kill range, faster sanity drain, fewer blinks of warning).
   - **DONE 19 Dec** (moved up after Hetansh's Ch1 playtest): New Game asks Explore / Easy / Normal / Hard (saved). Explore: no ghost + unlimited flashlight. Easy: ghost 20% slower, kill range 6 m, unlimited flashlight, sanity drain x0.6. Hard: ghost 15% faster, kill range 11 m, sanity drain x1.3. Timer changes come with step 3. Not yet shown in the pause menu.
   - **Hints** (Hetansh's design, 19 Dec): items the current objective needs **glint** (Explore/Easy/Normal, visible ~30 m, brighter in the flashlight beam); Explore/Easy also get an **arrow** at the top of the screen to the nearest one; **Hard** gets an area hint ("Something glinted on...") after 5 minutes without progress. Code: scripts/hints/ (works for any chapter via Interactable.hint_events() and hint_area).
   - Chapter 1 now has **3 spare batteries** (shed, Conservatory bench, front porch).
6. **Chapter end**: walking through the Front Door ends Chapter 1: a short title card ("Chapter 1 complete", time taken), autosave, then a "to be continued" card until Chapter 2 is built. **DONE 20 Dec**: invisible `MansionEntrance` area just inside the front door (reached:MansionEntrance). `scripts/ui/chapter_end.gd` (in the HUD): ghost off, watch stops, fade to black, "Chapter 1 Complete" with chapter time, times she found you (`GameState.times_caught`, survives deaths), relics, notes; "To be continued..." + Main Menu. Autosaves at the start of Chapter 2 (`GameState.complete_chapter()`); Load Game says "Chapter 2 is coming soon" until that level exists (`CHAPTER_LEVELS` in main_menu.gd).
7. Playtest pass: tune the Chapter 1 chain to the 30-35 min target, update the playtime estimate. **22 Dec, Hetansh's log:** run 1 ~9 min (caught 3 times, before the sight tuning), run 2 3:43 (knows every spot after ~15-20 runs). Fix: a skipped objective (never trying the locked front door) blocked the ending; now a later objective done = earlier ones done. **Waiting for a first-time player (Hetansh's friend) to playtest before changing Chapter 1's length.** Chapter 1 stays frozen (layout, items, difficulty) until then.

**First-time playtest, 22 Dec (Hetansh's friend, Easy): finished in 7:06, no hunts, no ghost encounters noticed; never died.** So Chapter 1 is really ~7-10 min for a new player (the 15-25 min guess was too high). Fixes:
- The ghost worked, but wandered the big grounds at random and could miss you. Now if she's been over 18 m away for 65 s (Easy) / 50 s (Normal) / 35 s (Hard), she drifts to your part of the grounds (`visit_player()` in ghost_ai.gd; from over 36 m away she skips most of the walk and appears ~25 m from you, outside your view. Hetansh chose to keep that, 22 Dec); she still has to see or hear you. Replays of the friend's route by a test bot on Easy: every run now has a hunt and at least 3 sightings.
- "Behind you" now whispers behind you so you turn round, and retries after 5 s if there was no room.
- Stamina waits 2.5 s (was 1 s) before refilling (friend's suggestion).
- The playtest log also records "ghost appeared behind you" and "ghost drifts over to you".

**Playtest 24 Dec (Hetansh, Normal, first time with the box and fountain):** 40 min, caught 5 times, not finished; later run knowing the answers 12:41 (was 3:43 before the new puzzles). Fixes:
- **Head start, changed 27 Dec (Hetansh: 4 s was too easy): 3 s outside, 1.5 s in the mansion** (`head_start`, `head_start_indoors`). Test with a player who sprints straight to the nearest hiding spot: in the mansion he survives 22/22 hunts at 4 s, about 15/22 at 1.5 s; outside 21/22 at 3 s. Before that:
- **4-second head start**: when a hunt begins she screams and stares for 4 s before running (`head_start` in ghost_ai.gd, all difficulties). Hiding during it always works. Her first blink ahead comes after 5 s (was 2; Hard 3) and 14 m away (was 11). Test bot sprinting away from 5 m on Normal: caught 6/6 before (1.7 s), 2/6 now.
- "Behind you" every 2-5 min (was 1-2.5), and she can't start a hunt for 8 s after it.
- Fountain clues: the carving now says "to the gate" and glints until read, the wiring diagram in the shed mentions the spare fuse, a wrong push hints at the statue.
- Normal gives an area hint after 3 min without progress (Hard stays 5 min).
- Hetansh kept the full chapter restart when caught (24 Dec).

### Grow Chapter 1 to 15-20 min (Hetansh approved 22 Dec; starts after Milestone 6)
One at a time, each tested:
1. **Locked box**: the Shed Key is in a code-locked box in the Conservatory; its code comes from clues around the grounds. **DONE 22 Dec**: `scripts/puzzles/lock_box.gd` + `number_dial.gd` + `number_plate.gd` (all reusable). Box on the little table at the back of the Conservatory with a torn page beside it: "the GATE, the FOUNTAIN, the SHED DOOR". Three brass plates: gate pillar (4), fountain side (7), shed wall (2). Read plates are written in the journal. A wrong try rattles (she hears it 8 m away). Two new objectives: find the three numbers, open the box.
2. **Fountain puzzle**: turn the statue the right way to open a hidden spot with one of the fuses. **DONE 24 Dec**: on the courtyard fountain, going round to the right of the "7" plate: a carved inscription (the riddle), an iron wheel (`statue_wheel.gd`, turns the statue 1/8 circle per press, she hears it 14 m away) and a loose stone (`loose_stone.gd`). Statue facing the gate + push the stone = it slides out with fuse 1. `hidden_item.gd` is a shared helper with the locked box.
3. **Story notes**: 4-5 letters and diary pages (built to the design doc's story), which also hold the clues for 1 and 2. **DONE 24 Dec**: four notes: outside of the gate pillar (notice to the staff), Conservatory (the nurse), shed workbench (the caretaker), front porch (Augusta's letter). They tell the story; the clues for 1 and 2 stay on their own notes. Long notes now shrink to fit small windows.
4. **First 2 of the 12 Memory Relics**, well hidden. **DONE 24 Dec**: `scripts/interactables/memory_relic.gd` (reusable). They never glint; within 9 m you hear a few music-box notes. Hold and turn them, then keep them; listed in the journal (Progress and Notes). **Porcelain Horse** on Edmund's little grave (`scenes/environment/edmunds_grave.tscn`, north-east corner, right of the mansion) and **Child's Spectacles** on the rocking chair in the Conservatory (the nurse's diary points there). Being caught resets them with the chapter.

### Chapter 2 plan: Grand Foyer & East Wing (started 24 Dec)
Level: `scenes/levels/chapter2_house.tscn`. Chapter 1's end screen now has "Continue to Chapter 2". Testing: press **2** in a debug run to jump there (1 = Chapter 1).
1. **Rooms, look and storm. DONE 24 Dec, waiting for Hetansh's walk-through.** Grand Foyer (two storeys, balconies, staircase behind the 3-crest gate), East Hallway, Dining Room, Kitchen, Pantry, Servants' Passage, Servants' Parlour (grandfather clock), two bedrooms. Added by Claude (Hetansh said to improvise): Laundry, a locked service stair in the kitchen (the design doc's Chapter 4 shortcut), and most portraits cut out of their frames. Hiding spots: dining table, pantry cupboard, wardrobe, three beds. 2 spare batteries. `house_rooms.gd` draws only the rooms you can see through open doors; `storm.gd` = rain, lightning, thunder; `flicker_light.gd` = sconces that die now and then.
   - **Hetansh's feedback, 25 Dec. DONE:** place name top right in both chapters (`place_name.gd`; names come from `house_rooms.gd` inside, `area_names.gd` outside). The Easy/Explore arrow goes from door to door instead of through walls (`route()` in `house_rooms.gd`). New objective "Search the rooms of the East Wing (0/7)" (`explore_area.gd`). 6 more hiding spots in the mansion (12 now): foyer curtain and coat cupboard, hallway linen cupboard, kitchen cupboard, laundry basket, parlour curtain. Chapter 1: an old carriage by the fountain (3 hiding spots now). Three scares: a picture falls in the hallway, someone runs along the foyer balcony, a chair rocks by itself in the Cook's Bedroom.
   - **DONE 25 Dec:** 14 real old paintings (Met museum, CC0) in the frames, plus 4 that are clearly CUT out (over the staircase, over the dining room fireplace, one in the foyer, one in the hallway). **The lady in the painting** (Servants' Passage, Hetansh said to go ahead without references): look at her from within 2.6 m and her head comes out of the frame (`lady_painting_scare.gd` + `lady_painting.gdshader`). Her eyes stay black afterwards.
   - **DONE 27 Dec: bats** (Hetansh: "make it yourself, scary, not cute"). `bat.tscn` + `bat_swarm_scare.gd`: a swarm bursts from the Dining Room fireplace, and a smaller one from the back of the Conservatory in Chapter 1. Idea offered: three slow knocks from inside a room, nobody there.
2. **The ghost indoors. DONE 27 Dec, waiting for Hetansh's test.** `indoors` switch in `ghost_ai.gd`: she patrols all 10 rooms, opens doors and closes them behind her (throws them open in a hunt), and her distances are 60% of outside (she kills from 5.4 m on Normal, 3.6 m on Easy). No blinking ahead of you indoors. She starts in the Cook's Bedroom and waits 40 s. Her map: `tools/bake_chapter2_navmesh.gd` (run again after moving walls or furniture). **Footsteps you can hear coming** (both chapters): a heavy foot on wood/stone/gravel plus her dress dragging, muffled when a wall is between you, clear when she's in your room. Timer hunts come with the clock puzzle.
   - **Fairness, 27 Dec (Hetansh: Easy felt right; worried about Normal/Hard sight and teleports). DONE:** inside, nobody is seen from farther than 11 m with the flashlight on / 6.5 m off (`indoor_max_sight`; before, Hard used the outdoor 16 / 9 m). Easy 9 / 4 and Normal 9 / 5 stay. Teleports go through `is_fair_spot()`: at least 15 m away outside; inside at least 10 m, behind a wall, and a real 13 m walk. After one she can't start a hunt for 8 s. Exceptions: the harmless "behind you" scare, and the chase itself (after the 4-second warning).
3. **Three crests open the staircase. DONE 27 Dec, waiting for Hetansh's test.** The chapter can now be played to its end (go up the stairs = chapter complete; Chapter 3 only has its rooms so far).
   - **Playtest 27 Dec (Hetansh's log):** first full run on Explore ~14 min (stopped by the bell bug), speed run on Normal 14:00 with 5 hunts survived. Chapter 2 is really ~15-20 min for a new player so far.
   - **Rare crash fixed 27 Dec:** Godot could crash in its audio mixer when one-shot sounds made and deleted speakers. `world_sound.gd` now reuses 24 speakers; use it for every short sound.
   - **Moon crest** (Dining Room, `serving_covers.gd`): three silver covers; "How to Lay Her Table" says hers is by the fire. A wrong one clatters and she hears it.
   - **Rose crest** (Servants' Passage, `service_bells.gd`): ring Dining Room, Library, Nursery in that order (the Maid's Diary). Every ring can lure her there.
   - **Eye crest** (★ timed, Servants' Parlour, `grandfather_clock.gd`): clock key from the pantry shelf, then set three hours in 100 s (Easy 140, Hard 70): 5:20 (Birth Announcement), 6:30 (Cook's Book), 3:45 (Doctor's Certificate). Wrong = clang, she hears, -10 s. The ticking speeds up. Time out = she hunts, start again.
   - `crest_seal.gd`: put the crests in one by one, the gate sinks into the floor (loud). `puzzle_part.gd` = small reusable "press here" part. The 5 clue notes also tell Edmund's story, so step 4 only needs a few more.
4. **Story notes, Memory Relics, scares. DONE 27 Dec, waiting for Hetansh's test.**
   - **Relics 3, 4, 5 of 12:** Father's Watch (Laundry, window sill), Letter Blocks (Cook's Bedroom, floor by the wardrobe), Leather Ball (comes down the staircase by itself).
   - **3 more notes** (9 in the chapter now): House Rules for the Night (hides tips on her footsteps), The Laundry List, A Letter from Vienna (why there are TWELVE relics: they let him, and it, find the way home).
   - **3 new scares:** `ball_scare.gd` (foyer, after the first crest), `sheet_scare.gd` (somebody under a sheet in the Laundry), `knock_scare.gd` (three slow knocks behind the locked service stair door in the Kitchen).
5. Playtest and tune.

### Chapter 3 plan: West Wing & Library (Hetansh, 27 Dec: "plan looks okay")
Goal: ~45 min for a first-time player. The five rooms of the design doc (Upper Balcony, Portrait Gallery, Two-Storey Library, Master Bedroom, Private Study) plus three on the east side.

**The way through**
1. **Balcony and Gallery** are open. The big portraits have scratched-out faces, and they turn on their hooks, but you can't know yet how they should hang. The Bedroom and the Study are locked.
2. **Library: the rolling ladder.** Roll it along the shelves to reach the upper floor. Augusta's diaries are scattered around the room; put them back in the right order and the secret bookcase alcove opens (a hiding spot from then on). Inside: the Bedroom key.
3. **Master Bedroom: the fireplace lever.** A small riddle about her wedding day finds the hidden lever. It gives the Study key and the first half of the family story.
4. **Private Study:** her husband's desk, a combination drawer, and the second half: who stood next to whom.
5. **★ Portrait Alignment (timed, ~2.5 min):** turn every portrait so it looks at the person it loved. Right: the Study bookcase swings open on the stairs down to the basement (end of the chapter). Out of time: she hunts.

**The tasks in detail (described to Hetansh 27 Dec; NOT built yet, he can still change them)**
- Library (~12 min): the ladder squeaks (she can hear it) and reaches the upper floor in one place. Four diaries have pictures on their spines: ring, cradle, soldier's cap, candle. In the order of her life they open the alcove (Bedroom key).
- Bedroom (~8 min): three carved flowers on the fireplace, set from a letter about her wedding bouquet. Wrong = soot and noise. Right = the Study key.
- Study (~8 min): a desk drawer with a 4-letter lock; the word is in her husband's war letters. Inside: a family tree with the names burned out.
- Gallery (2.5 min, timed): know the five portraits by the ring, the cap and the toy horse. Turn each to face the person it loved; a candle lights under each right one.

**Hiding (design doc):** under the four-poster bed, the bedroom wardrobe, the library alcove. Plus one more in the Gallery (behind a curtain), because it is one long corridor.

**Story: who Augusta was.** Proposed: her husband went to the war in 1917, the year Edmund was born, and never came home. Edmund was all she had left. One portrait shows two sisters, and the other sister is the player's family.

**Relics:** 3 (makes 8 of 12). Then 2 in Chapter 4 and 2 in Chapter 5.

**Step 1 DONE 28 Dec, waiting for Hetansh's test:** all five rooms can be walked through (debug key 3). No ghost, locks or puzzles yet. The upper walkway of the Library can be seen but not reached until the ladder works (step 3). The balcony looks down on the same foyer as Chapter 2. Rooms are made by `chapter3_westwing.tscn`, books by `bookcase.gd`, her future map by `tools/bake_chapter3_navmesh.gd`.

**Hetansh's walk-through, 28 Dec:** likes the design, sounds and lighting. Fixed: wall trim through the bedroom mirror; more hiding spots (Study desk, curtains in the Library, the Gallery and on the Balcony); Medium quality made lighter (he had 44 FPS in the Bedroom).

**The east side (Hetansh chose "yes, three new rooms", 28 Dec). Rooms DONE, waiting for his walk-through:** Music Room (grand piano from `grand_piano.gd`), Guest Room and Edmund's Schoolroom. The three rooms form a loop, so you can circle round her. Each has a hiding spot. Later the iron gates on the stairs keep this side shut until about halfway through the chapter. The new puzzle for it is still to be proposed to Hetansh. Aim: 10 to 15 more minutes (not tested). 28 Dec: Hetansh likes the rooms; the height chart now looks like one and can be read, and the fireplaces have grates, logs and coals.

**Speed:** 33 FPS in the Schoolroom on Medium (Hetansh's speed test, 28 Dec). SSAO alone cost 9 of 29 ms, fog/glow/lamp shadows under 1.5 ms each. Changed: SSAO only on High now; walls and floors use a cheaper material that looks the same (`flat_uv.gd`, all chapters); rooms further than next door are only drawn when their doorway is on screen. Waiting for his new numbers (key **B**). If it's still under 60, next: lower the Medium picture size from 85% to about 77%.

**Step 2 DONE 28 Dec, Hetansh: "works good": Augusta moves in.** She visits 21 places in all 8 rooms, starts in the Private Study and waits 60 s. In our tests she reached every place without getting stuck, crossed the stairs, and all 9 hiding spots kept the player safe during a hunt. Still to come for the hiding spots: the secret Library alcove (step 3).

**Hunt timing, 28 Dec (Hetansh's question: is 1.5 s too quick in small rooms?):** it stays 1.5 s inside, but 2.5 s when she is 4 m away or closer, sliding back to 1.5 s at 9 m (`head_start_close` in ghost_ai.gd). Her search after losing you is random now: 14-28 s on Normal, 12-20 on Easy, 14-35 on Hard (was always 20).

**Step 3 DONE 28 Dec, tested by Hetansh: the Library puzzle.** Push the ladder along the shelves (E while standing beside it; it squeaks and she hears it) until it clicks under the gap in the railing, then climb. Two diaries upstairs, two downstairs. The shelf with four empty places on the east wall takes them in the order of Augusta's life (ring, cradle, cap, candle); a wrong order throws them out with a crash. The bookcase then rolls away: a secret alcove with the Bedroom key and a hiding bench. The Master Bedroom is locked until then, for her too (`door_link.gd`). Loose books can be looked at. The Study stays open until step 4. Scripts: `rolling_ladder.gd`, `diary_book.gd`, `diary_pickup.gd`, `diary_shelf.gd`, `old_book.gd`.

**Hetansh's test, 28 Dec:** Library puzzle done on Easy, first try, about 19 minutes, caught twice. **Fixed: caught while hidden.** A glimpse half a second before you hid counted as "she saw you", even from the next room, and she could then grab you through the wall. Now she must be looking at you, in the same room, at the moment you hide. Tested on 22 hiding spots in Chapters 2 and 3.

**Step 4 DONE 28 Dec, Hetansh: "everything worked just fine", 14 minutes, caught once: Master Bedroom and Private Study.** Bedroom: three stone flowers above the fire can be turned; two notes (her sister's letter, an order for the stone carver) say which flowers and in what order, then you pull the brass handle. Wrong = soot and noise, right = the Study key. Study (locked for her too until you open it): a desk drawer with four letter wheels; the word is hidden in the first letters of his four letters from the war. Inside is the family tree, which says who each portrait should look at (the clue for step 5). Scripts: `flower_lock.gd`, `stone_flower.gd`, `letter_drawer.gd`, `letter_wheel.gd`. She now starts in the Schoolroom.

**Speed, 28 Dec:** the Schoolroom shows 49 FPS on Medium (was 33). Medium now draws the 3D picture at 77% size instead of 85%. Waiting for his new number.

**Speed after the change:** 59 FPS in the Study on Medium (Hetansh, 28 Dec).

**Step 5 DONE 28 Dec, waiting for Hetansh's test: Portrait Alignment and the end of the chapter.** After reading the Family Tree, each of the five portraits can be turned to look at one of the other four. Signs under them tell you who they are (ring, soldier's cap, horse, daisy, walking stick). The first turn starts the watch: 150 s on Normal, 210 on Easy, 105 on Hard. A candle lights under each right one. Too late: they swing back and she hunts. Solved: a bookcase in the Study rolls aside, and stairs lead down. Walking down them ends the chapter ("To be continued" until Chapter 4 exists). Scripts: `portrait_puzzle.gd`, `bookcase_door.gd`. Test key 5 starts right before it.

**Hetansh's test, 28 Dec: portraits done on Easy in about 7 minutes, she hunted him once.** The candles made it a lot easier. Now they only help on Explore and Easy; on Normal they stay dark until you have run out of time once, and on Hard they never help. The watch and the ghost run at the same time: she can still find and hunt you during the puzzle.

**Step 6 DONE 28 Dec, waiting for Hetansh's test: notes, relics, scares, the guide.**
- **Relics 6, 7, 8 of 12** (built in code by `relic_model.gd`): Paper Boat (Library, upstairs, the corner with the blanket), Spinning Top (Schoolroom, on the desk that faces the wall), Tin Whistle (Guest Room, in the open suitcase).
- **4 more notes:** The Captain's Book (Library, beside the boat), A Letter, Not Posted (Guest Room desk: Augusta's sister was going to take Edmund away on 10 November, the day after he died), The Governess's Last Report (Schoolroom desk), The Piano Tuner's Bill (Music Room).
- **6 scares:** the piano plays by itself and stops with a bang when you come close; a book flies across the Library aisle; new words on the blackboard after the governess's letter ("It is not me.", Edmund warning you), and when you look away something else answers in bigger letters: "I CAN SEE YOU" (Hetansh's idea, 28 Dec); the bedroom mirror cracks after the letter on the dressing table; three knocks from inside the Guest Room wardrobe (28 Dec: Hetansh took them for footsteps, so now the wardrobe jumps with every knock and they are louder), then its doors open a crack and an eye in the dark looks up at you until you come close or stare too long (Hetansh's idea); and once you have the Bedroom key, the marble heads in the Gallery turn to face you while you look away.
- **The guide:** 17 new lines (9 for the story, 3 for the relics, 5 when you are stuck). His last one, on the stairs, points to Chapter 4: "You'll find me, if you look."

**Lullaby puzzle DONE 28 Dec (Hetansh chose "Yes, Edmund's lullaby"), waiting for his test.** The east side is shut by an iron gate at first. The fireplace in the Master Bedroom now gives the Iron Gate Key instead of the Study key. Each of the three east rooms has a torn page with three letters and a candle drawn on it; the candle burns down, which gives the order (tall, half, stub): A C E, D C B, C A E. Seven piano keys have paper letters. A wrong note after three right ones growls, and you start again. She hears every note within 9 m. After the last note the piano plays on by itself, a drawer under the keys opens (Study key), and she comes from wherever she is: about 25 s in our test, and the curtain in the Music Room is safe. Augusta starts behind the gate and slips out to your side after 50 to 65 s. She now only jumps to places she can really walk from. New order: Library, Bedroom, gate, lullaby, Study, portraits. Scripts: `iron_gate.gd`, `music_page.gd`, `lullaby_piano.gd`. Test key 6 starts with the gate key in your bag. Found while testing: she could get wedged on a door frame or a railing for many seconds (all chapters). Fixed: she steers to the middle of a doorway and steps away from corners. The 4 guide lines for it make 59 in total.

**Length so far:** Hetansh's test: 19 min for the Library (three tries added up, he was caught twice) and 14 min for the Bedroom and Study (caught once), 12 min for the lullaby (caught once), 7 min for the portraits. Together about 52 min on Easy. His full run on Explore, knowing the answers: 14 min.

**Decided by Hetansh, 28 Dec: being caught restarts the WHOLE chapter, on every difficulty, no checkpoints.** Keeping progress would take away the reason to hide, and a second try is much faster anyway because you know the answers. Saving can't be used to get round it: the save goes back to the start of the chapter too.

**Building steps:** (1) the rooms and their look, (2) the ghost, her routes and the hiding spots, (3) the Library, (4) Bedroom and Study, (5) Portrait Alignment and the end, (6) notes, relics, scares and the guide's lines, (7) playtest and tuning.

**Hetansh's full run, 28 Dec: Explore, no ghost, 14 minutes.** He already knew every answer, so this is close to the shortest the chapter can be. His first tries on Easy added up to 52 minutes. A new player should land somewhere in between or near the 52; only a first-time player can tell us.

### Chapter 4 plan: the Flooded Basement (approved by Hetansh 28 Dec; steps 1 and 2 built 29 Dec)
**Hetansh's rule, 28 Dec: every chapter should be longer and harder than the one before it.** Chapter 3 took him about 52 min on Easy, so Chapter 4 aims for ~60 min and Chapter 5 for more than that. All minutes below are guesses and add up to about 45-50 so far, so the puzzles need more steps than listed here. Rooms from the design doc: Wine Cellar, brick corridor, Boiler Room, Flooded Hall, Old Stone Chapel, service stair up to the Chapter 2 Kitchen.

**The way through**
1. **Wine Cellar (~10 min): the hollow cask.** You come down the stairs behind the bookcase. The boiler needs three valve wheels, and the first is hidden in one of the big casks. The cellar book says which casks should be full. Knock on them and listen: one that should be full sounds hollow. She hears the knocking too.
2. **Corridor and Boiler Room (~8 min): two more wheels.** One is buried in the coal (find the shovel first), one is in the metal locker. Each wheel only fits one pipe.
3. **★ Boiler Pressure Valves (timed, ~2.5 min).** Three gauges, three valves, and every valve moves two needles. Get all three needles into the green before the watch runs out. Right: the water drains out of the Flooded Hall. Too late: steam bursts out and she hunts.
4. **Flooded Hall (~7 min).** Before: too deep to cross at the far end, and something disturbs the water. After: shallow puddles. Every step splashes, so she hears you, and you hear her. The water leaves behind what it was hiding: the guide's coat, his lantern, his notebook and the chapel key.
5. **Old Chapel (~10 min): the five candles.** His notebook tells what Augusta did here before the attic. Light the candles in the order of her ritual, and the altar opens. Inside is the seal you need in Chapter 5.
6. **The way out.** Taking the seal wakes her. Run back through the hall to the service stair, unlock it, and you're in the Kitchen. End of the chapter.

**Two extra rooms (Hetansh said yes, 28 Dec): the cistern and the catacombs from his reference pictures**, behind the chapel, ~8-10 min more. They are not in the design doc. They need their own puzzle: still to be worked out.

**Story: who the guide is.** He was the caretaker. In December 1924 he went down to shut what Augusta had opened, the hall flooded, and he never came back up. He has been talking to you from there. After you find his coat he says so himself, once. We only show his things, not a body. If Hetansh wants to see him, that's a character: reference images first.

**Hiding (design doc):** metal locker in the Boiler Room, barrel alcove in the Wine Cellar. Plus a confessional or a gap behind the altar in the Chapel, and one in the corridor.

**Relics 9 and 10 of 12.** Then the last 2 in Chapter 5.

**Scares:** a cask rolls out of the dark by itself; rings spread on the still water with nobody there; her reflection in the water, but not her; the pews creak one after the other as if people sit down; the furnace door slams open and it's lit. Rats and skeletons only with his reference images.

**The two extra rooms, told to Hetansh 29 Dec:** the chapel altar needs five candles, spread over the cistern and the catacombs. Cistern: sluice wheels change the water level, and each level uncovers another walkway. Catacombs: names and dates on the burial shelves; clues from the notes say which ones to open, a wrong one makes a noise. **What makes the chapter harder:** walking in water is loud, fewer hiding spots, narrow corridors, and puzzles that need things from other rooms.

**Step 1 DONE 29 Dec, waiting for Hetansh's walk-through (debug key 7): all eight rooms.** Wine Cellar, Brick Corridor, Boiler Room, Service Stairs, Flooded Hall, Old Chapel, Catacombs, Cistern. Built after his reference pictures. No ghost, puzzles, objectives or locks yet. The water is already low, so every room can be reached; later it starts high. Our test walked to 27 places without getting stuck. The level is `chapter4_basement.tscn`. New scripts: `stone_arch.gd` (arches and vaults), `wine_cask.gd`, `water_mirror.gd` (the water mirrors the room). Steps splash in water and puddles. Speed on his laptop is not known yet: key **B** now also tests the water mirror.

**The Black Chapel (Hetansh's idea, 29 Dec; look DONE, waiting for his verdict).** The Old Chapel is where Augusta tried to bring Edmund back on five nights and failed, before the attic. On the fifth night something knocked back. We never say what it is (so no Satan by name), and we never show Edmund's body or a child being hurt. An adult tone is fine; put a content warning on the itch page.
- **Built:** piled pews with nail marks, four saints with hacked-off faces, an upside-down cross on chains, writing that gets wilder towards the altar, the circle with five dead crows and five straw beds, altar with knife, bowl, hair and milk teeth. Behind it sits the sewn figure in Edmund's school clothes (`sewn_boy.gd`, poses sit / stand / reach, and a torn mouth). The dripping stops when you enter, and something breathes behind you only while you walk (`chapel_hush.gd`). The confessional is a hiding spot.
- **Added 29 Dec (Hetansh's idea): blood, red powder and her body.** Red blood and powder on and around the circle, splashes, drag marks to the altar and the catacombs. **Augusta lies dead in the middle of the circle** (`augustas_body.gd`, the ghost's own model laid down). How it fits: on 14 December the thing that knocked took her. Her body has been lying here ever since, and what walks upstairs only wears her shape. That is why, on 15 December, the caretaker saw her by the fountain and only her head turned (note in Chapter 1, unchanged). Bloody bare footprints lead away from her body to the cistern door. Needs a note in step 6 that lets the player work it out.
- **Idea for the candles:** at the fourth or fifth candle her body is gone from the circle too.
- **Cask puzzle made clearer 30 Dec (Hetansh: "too hard to understand"):** the cellar book now says outright what to look for and where the mallet is, knocking tells you what the sound means (not on Hard), and the guide says what to do once you find the odd one.
- **Boiler puzzle made clearer 30 Dec (Hetansh: "so confusing i can't complete it"):** on Explore, Easy and Normal you now work from left to right (each valve moves its own needle and pushes the next one along). A lamp turns green for each right needle, the text says what is next, the note explains it, and running out of time no longer shuts the valves. Hard keeps the old version, where the three go round in a circle.
- **Two test runs by an AI player that had never seen the game, 30 Dec.** Whole chapter on Easy: not finished in 21 minutes of game time, caught 7 times (it reacts slower than a person). From the boiler (wheels in hand) to the fifth candle on Explore: 10 minutes of game time, no wrong moves; the clock stands still while it thinks, so a guess for a real first-time player is 15-20 minutes without a ghost. Fixed after it: the arrow goes around corners inside a room, the "E" text sits lower, the boiler explains its clock, the bodies in the graves. Its other ideas: one scare each in the catacombs and the cistern.
- **Step 5a DONE 30 Dec, waiting for Hetansh's test: finding the five candles.** A list on the altar says where they are. Catacombs: ten graves with names and dates; two of four riddles are chosen each time, and a wrong grave makes a noise she hears. Cistern: an upper wheel moves the water (middle, high, and low once the lower wheel is opened); high = the raft floats and you can cross it, middle = you can wade to the offering stone, low = the deepest path comes up. Each candle has something pressed into the wax (tooth, hair, feather, red thread, bloody thumbprint): that is the clue for the order in step 5b. Scripts: `family_graves.gd`, `cistern_water.gd`, `ritual_candle.gd`. Test key 9 = hall drained, chapel key in your pocket. Minutes not measured yet.
- **Step 5b DONE 30 Dec, waiting for Hetansh's test: the ritual.** The candles go on the altar in a random row. Augusta's prayer book (on the bench that still stands) gives the order: tooth, hair, feather, red thread, blood. Explore and Easy: it says so night by night, and a wrong candle just goes out. Normal and Hard: only hints about the order, and a wrong one blows them all out and starts a hunt. Every right candle has its own event (list below), after the fifth the altar opens and the seal lies in a drawer; she hunts 5 seconds later. Scripts: `chapel_ritual.gd`, `altar_seal.gd`. Test key 0. Also new: a grave that knocks after you have both catacomb candles, and something bumps into the raft. **Not built:** the breathing in the confessional.
- **Step 5c DONE 30 Dec, waiting for Hetansh's test: the way out.** Under the seal lies the kitchen stairs key. The pocket watch runs (100 s on Normal), the water comes back into the long hall, the lanterns there go out behind you, and the sewn figure waits at the far end, then behind the gate. Turn the key, then pull the rusty gate open (2 loud pulls on Explore/Easy, 3 on Normal, 4 on Hard). Up the stairs is the Kitchen door: end of the chapter. The guide warns you there not to burn her yet. On Normal and Hard taking the seal always starts a hunt, and the watch starts again after it runs out. Script: `way_out.gd`. Test key: `-` (next to 0). **Chapter 4 can now be played from start to end, and Chapter 3 leads into it.** Still to come: notes, relics 9-10, more scares, tuning.
- **30 Dec, made fairer on Easy.** Hetansh played 39 min on Easy without finishing, and two agent runs didn't finish either (caught 4 times in 10 min, 7 times in 25 min). Cause: she drifted over to the player after about a minute, before her waiting time was over. Now on Easy she stays away for the first 2 minutes, visits half as often, and rests longer after a hunt. During a hunt on Easy the arrow turns red and leads to the nearest hiding place (all chapters). New locker in the cistern next to the way in, a light at the Boiler Room locker.
- **30 Dec, second round for Easy.** A third agent run (whole chapter, Easy, 73 min, stopped by Hetansh) was caught 12 times and only got as far as unlocking the chapel. Several times she pulled the player out of a hiding place because she had seen them get in. Now on Easy: 3 seconds before she runs inside (Hetansh's choice, Normal and Hard keep 1.5), a hiding place you reach is safe unless she is within 2.5 m, every catch gives you a minute more before she first comes (up to three), and the coal needs 3 digs instead of 5.
- **30 Dec, more hiding spots (Hetansh asked).** Two cupboards in the Wine Cellar, a cupboard in the Boiler Room, two red curtains in the chapel (by the way in and by the cistern door), a light at the confessional. Augusta's body is no longer solid, so you can run straight across the circle.
- **31 Dec, fairer escapes (from the agent's playtest).** The red arrow avoids her, keeps its mind made up and doesn't point through benches or door frames; zero sanity can't call her back for 30 s after a hunt; lights at the catacombs hiding places. The agent played 44 min on Easy: 5 catches, best try 1 of 5 candles, not finished. Hetansh, who knows the puzzles, finished in 15 min.
- **31 Dec, a harder Chapter 4 (Hetansh asked).** `tougher` on the ghost: Easy a little (first visit after 90 s, 35 s of peace after a hunt), Normal and Hard clearly more (she comes more often, runs faster, searches longer). Chapters 5 and 6 can switch it on too.
- **31 Dec, agent run 5 on Easy (after the harder settings).** 40 min and 4 catches without finishing; best try had all five candles on the altar after 17:30. The last part, played on its own, ended a few metres from the gate after 2:36. Fixed because of it: she got stuck by the lift, and on Easy you now get 10 s (was 5) to take the seal and hide.
- **31 Dec, second round (Hetansh's test).** Easy: he did the whole boiler puzzle without seeing her. Now her first visit always comes after about 80 s (it was luck before: 117-158 s, plus a minute for every catch), she comes back sooner, and standing 10 m away behind walls no longer counts as a visit. Normal: she saw him at cask 7 from the corridor. In Chapter 4 she now sees 7 m with the flashlight on (was 9) and 4 m with it off (was 5); Hard keeps 11. On Easy and Normal, in every chapter, noise alone can't start a hunt any more: she comes to look, but she has to see you.
- **31 Dec, third round (Hetansh's Normal run): hunted from rooms away.** Most likely cause: when sanity reached zero a hunt began wherever she was, and being near her drains sanity through walls. Now on Easy and Normal (all chapters) she only comes over to look; on Hard it's still a hunt. In Chapter 4 she also grabs you from 3.2 m instead of 5.4 (Hard 5). The test log now says why each hunt began and from how far. The boiler now says clearly which wheel a pipe needs.
- **31 Dec, sanity comes back (Hetansh: "stays down for way too long").** Being within 15 m of her drained sanity through walls, and in the basement she is nearly always that close. Now inside the mansion she only counts when she's in your room, in view, or within 5 m. It also recovers faster: from 20 to full in about 20 s on Easy, 26 s on Normal, 34 s on Hard.
- **31 Dec, Hetansh finished Chapter 4 on Easy in 26 min, caught once** (knows the puzzles; didn't find the two relics). So a first-time player will need clearly longer.
- **31 Dec, agent run 8 on Normal, first findings.** She came every 30 s from the very start: caught 3 times in 3 minutes. Now on Normal the first visit is after a minute (15 s more after every catch), then about every 45 s. The four low cupboards only gave their prompt if you looked down: now every hiding place in the game also gives it when you look straight ahead.
- **31 Dec, agent run 8 on Normal, result: not finished.** First half from the start: 45 min of play, 8 catches, best try had all three wheels at 7:13. Second half, started with the three wheels in hand: 19 min, 5 catches; it solved the boiler, searched the hall, opened the chapel and read the altar list, but found no candle. Most catches: she sees you at 3 m and 1.5-2.5 s is too short for the agent, which reacts slower than a person. Changed because of it: when she's calm she walks away from you (Easy and Normal, Chapter 4), and the boiler gauges are no longer blinding white. Still open: brass plates in the catacombs are hard to read up close with the flashlight.
- **31 Dec, caught while hidden at the open altar (Hetansh).** After the last candle she came back where she had stood, often in the chapel itself. She watched the player hide before the hunt had begun, and then went straight to the hiding place. Now she comes back in another room, and on Easy and Normal (all chapters) she only remembers your hiding place if she was already chasing you when you got in. Test: al.gd.
- **31 Dec, graves easier to read.** Hetansh opened 5-8 wrong graves in most runs. Up close the flashlight circle misses half of the brass plate, so the dates now also stand under the "E" text. On Easy the arrow used to point at wrong graves too; now it stays away until two wrong graves, then shows the right ones.
- **The plan for step 5b was:** the five candles, lit in the order of her five nights (clues in her notes); a wrong one blows them all out and calls her. 1: the breathing starts again behind you. 2: all crows look at you. 3: the figure's head has moved. 4: its seat is empty, small wet footprints lead to you. 5: dark, a child whispers "Mother?", one candle relights, the figure stands in front of you and its stitches tear, then she hunts. The altar opens: the seal for Chapter 5. Also: sometimes something breathes on the other side of the confessional screen.

**Step 2 DONE 29 Dec, waiting for Hetansh's test (debug key 7): the ghost in the basement.** She starts far away in the catacombs, waits a minute, then visits 25 places in all eight rooms, including the feet of her own body. Every step in water (hall, puddles, cistern) can be heard about twice as far as on stone, so walk around it or crouch; this counts for puddles in the other chapters too. Hiding: an empty giant cask in the Wine Cellar (`hollow_cask.tscn`), a cupboard by the Service Stairs, the locker in the Boiler Room, the confessional, two empty burial shelves in the Catacombs where you lie among the dead (`burial_shelf.tscn`) and the keeper's locker in the Cistern. **None in the Flooded Hall.** Our tests: she reached all 25 places, and gave up after a hunt at all seven hiding spots. Her map: `tools/bake_chapter4_navmesh.gd`.

**Step 3 DONE 29 Dec, waiting for Hetansh's test (debug key 7): the three valve wheels.** A note by the boiler tells you to find them.
- **Three spokes, the hollow cask:** twelve small casks have chalk numbers. The Cellar Book says 2, 4, 5, 6, 9 and 11 are empty. Knock on the others: one rings instead of thudding. Then knock out its peg with the wooden mallet (Boiler Room bench). Wrong peg: wine all over the floor, and she hears it. Which cask it is changes every try. Explore and Easy also say "full" or "hollow" in words; Normal and Hard only have the sound.
- **Four spokes, the coal heap:** take the shovel from the Service Stairs and dig five times. Every dig makes noise.
- **Five spokes, the little lift** (changed from "in the metal locker", which was too easy): pull the rope and a bell rings. Pull back exactly as many times. 2 rounds on Explore and Easy, 3 on Normal, 4 on Hard. Wrong: the lift crashes and she hears it. The lift comes down with small wet handprints in it.
- Scripts: `cask_puzzle.gd`, `coal_heap.gd`, `dumbwaiter.gd`, `valve_wheel.gd`, `tool_pickup.gd`. Six new guide lines, 12 own sounds. **Fixed (found by Hetansh):** the casks were see-through from the side.

**Added 29 Dec (Hetansh found that the brick corridor had nowhere to hide):** an alcove in the west wall behind old sacking (`sacking_alcove.tscn`). The Flooded Hall still has none, on purpose.

**Step 4 DONE 29 Dec, waiting for Hetansh's test (debug key 8: you already have the three wheels): the boiler and the draining hall.**
- The Flooded Hall now starts full of water. You can wade in up to your waist, no further. The chapel door behind it is locked, so she starts in the hall and visits the front rooms; the 13 places behind the door join her route when you unlock it.
- **Wheels:** the brass plate under each valve has as many notches as the right wheel has spokes.
- **Boiler (timed: 150 s Normal, 210 Easy, 105 Hard):** every valve has five positions and moves two needles (left: left + middle, middle: middle + right, right: right + left). All three in the green: the water drains. Too late: steam, the valves fall shut, and she hunts. The green places change every try, and there is always exactly one solution.
- **In the empty hall:** the guide's coat (it looks like a person from far away), his lantern, his notebook and the chapel key. In the notebook he says who he is, and that Augusta was already dead on 14 December, one day before he saw her by the fountain.
- Scripts: `boiler_valves.gd`, `hall_flood.gd`, `hanging_coat.gd`. Six new guide lines, 4 own sounds.

**Step 6 DONE 31 Dec, waiting for Hetansh's test: notes, relics, scares, guide lines.**
- **3 more notes:** the Wine Merchant's Answer (Wine Cellar, crate by the table), the Stonemason's Letter (Catacombs, under the lantern by the entrance; why Edmund's grave is in the garden), Loose Pages (Cistern, crate on the first platform; what the ghost really is).
- **Relics 9 and 10 of 12:** Tin Soldier (Boiler Room, on the stone ledge behind the furnace), Glass Marbles (Catacombs, floor of the far west corner).
- **5 scares, once each:** a cask rolls by itself (Wine Cellar, after the note on the boiler), rings on the water (Flooded Hall, before it drains), her reflection in the water beside the first path but nobody above it (Cistern), pews creaking closer (Chapel, after the candle list), breathing on the other side of the screen (hide in the confessional for 4 s while she isn't hunting).
- Scripts: `rolling_cask_scare.gd`, `water_rings_scare.gd`, `reflection_scare.gd`, `creaking_pews_scare.gd`, `confession_scare.gd`; new kinds in `relic_model.gd`; `only_after` in `scare_zone.gd`. Five new guide lines (90 in all). Left out for now: the furnace door slamming open.

**Speed in Chapter 4, 31 Dec:** 40 FPS on Medium by the water (Hetansh's speed test; the picture has 11 lamps with shadows and a water mirror). No single effect is to blame: mirror, glow and lamp shadows cost about 3-4 FPS each, and even a half-size picture only gives 52. Changed on Low and Medium: simpler glow scaling and fewer shadow samples (small savings). The speed test (key **B**) has three new lines (no water, no lighting, only things close by) to find the rest. Target is still 60.

**Building steps:** (1) the rooms and their look, (2) the ghost, her routes, the hiding spots and the water sounds (done), (3) the Wine Cellar and the wheels, (4) the boiler and the draining hall, (5) the Chapel and the way out, (6) notes, relics, scares and the guide's lines, (7) playtest and tuning.

### Milestone 11 plan: Chapter 5, the attic (approved by Hetansh 31 Dec, all seven rooms)
Target 65-75 min for a new player (a guess), longer and harder than Chapter 4. Full plan: https://claude.ai/artifact/QDcTP9FSGj5CdnmdD347Pr
1. **The rooms and their look. DONE 31 Dec, waiting for Hetansh's test.** Attic Landing, the Rafters, Nursery, Nurse's Room, Trunk Room, Roof Walk, Ritual Room, in two loops around the Rafters. Test key **=** (next to -). All doors are open for now; no ghost, no puzzles. Scripts: `dust_sheet.gd` (furniture under sheets), `rain_fall.gd`.
   - **The view from the roof (Hetansh, 31 Dec: "way too empty"). DONE.** You look down on the real Chapter 1 grounds: fountain, driveway, gate, shed with its lamp on, conservatory, woods all around. `tools/bake_grounds_view.gd` copies them from the Chapter 1 level into one light model; run it again after big changes there.
2. The ghost, her routes, creaking floorboards (a little lighter than the others), hiding spots in every room.
3. The mirrors: turn three so the moonlight finds the Nursery key.
4. The doll's house: four dolls in the right rooms at 3:45 = first piece. After that a dark doll shows which room she is in.
5. Hide and seek by sound (second piece); the one warm chimney on the roof (third piece).
6. The voice that lies ("Augusta" instead of "Mrs Blackwood"), then 20 seconds of work to shut the door, in parts, while she attacks.
7. Notes, relics 11 (Teddy Bear, Nursery) and 12 (Paper Kite, Rafters), scares.
8. Playtest and tuning.

**Step 1, second pass, 31 Dec (after Hetansh's walk-through), waiting for a test:**
- Ritual Room: the lone door is chained and boarded up, with blood on both sides and claw marks in the floor. Dolls hang upside down over the twelve stands. Something knocks on the door (`lost_door.gd`). Seven dust sheets stand around the walls and turn to face you when you look away (`sheet_watchers.gd`).
- Nurse's Room: a wardrobe, a linen cupboard, and the nurse's uniform on the wall.
- 22 hiding spots, 2 to 4 in every room. New ones: big trunk, packing crate, table under a dust sheet.
- Roof: drifting mist over the grounds, thicker fog in the distance, lightning bolts you can see (`roof_storm.gd`).
- On hold: making her see less far in the attic. Decide when she's in (step 2).

### The story (idea approved by Hetansh 24 Dec; he let Claude choose the names)
- **Augusta Blackwood**, lady of the house, is the ghost. Her little son **Edmund** died in 1924.
- She sent the staff away, kept the nursery ready for him, and held a ritual in the attic to call him back. Something else came through with him, and she never left.
- **Full story, approved by Hetansh 27 Dec:**
  - 1917: Edmund is born (5:20 in the morning). 9 Nov 1924: he dies at 3:45, aged 7. Augusta sends most staff away and keeps his nursery and his place at supper ready.
  - A letter from Vienna tells her to keep twelve things he loved in the house, so he can find his way home; but such a door never opens for one soul only. Dec 1924: she holds the ritual in the attic, and something answers in Edmund's voice. 14 Dec: every light blows at midnight. 15 Dec: the caretaker finds her at the fountain.
  - Augusta still guards the door she opened. The thing that wore Edmund's voice is still in the house.
  - **The player** is a descendant of Augusta's sister (the unsent letter in Chapter 1) and has inherited the house.
  - Chapter 3: who Augusta was (portraits, her bedroom). Chapter 4: what the ritual really was (the old chapel). Chapter 5: the nursery and the attic, where the door is still open.
  - **Normal ending:** you seal the door and run for the gate. Augusta and Edmund stay trapped; the nursery light comes on as you look back.
  - **Banishment ending (all 12 relics):** you give Edmund's things back, so nothing holds him. He leaves, Augusta goes with him, and the thing is shut out for good.
- **NEW ENDING, approved by Hetansh 29 Dec (their idea; not built yet).** It replaces the run to the gate and the two endings above.
  - One change to the story above: Augusta called from the chapel, and the door opened in the attic, by Edmund's nursery. She died in the chapel on 14 Dec; what walks upstairs only wears her shape.
  - **Chapter 4** ends with the seal and an escape to the Kitchen. The guide warns you not to burn the body yet: while the door is open, it would just come back.
  - **Chapter 5, the attic:** search the nursery for the altar pieces, the last 2 relics, the thing copies the guide's voice, use the seal to shut the door while she attacks. Now it's trapped in the house with you.
  - **Chapter 6, The Last Night (~30-40 min, a guess):** back down through rooms you know, now changed. Bring lamp oil and dry wood to the chapel, burn Augusta's body, and keep the fire going while she attacks and calls in Edmund's voice. No weapons. Then sunrise, and a walk through a bright, quiet house you can live in.
  - **All 12 relics:** Augusta and Edmund fade away together on the lawn. **Not all 12:** a music box still plays upstairs, because Edmund is still there.
  - **Missed relics must be findable in Chapter 6** when you walk back through the house (the grounds too), or one missed relic in Chapter 1 would spoil the good ending without a fair chance.
  - **A hint for them (Hetansh, 31 Dec; planned, not built):** in Chapter 6, before you burn the body, the game says how many relics are missing, and the journal names the room each one is in ("Something of Edmund's is still in the Boiler Room"). The exact spot you find yourself.
- **The relic goal is told right at the start (Hetansh asked 29 Dec; Claude chose how). DONE 29 Dec:** the guide says it in his first line ("Twelve of his things are still about the place. Find them all."), but not why. The journal shows the goal and the count for this chapter, the end screen shows if you missed one, and with his voice switched off the words appear on screen.
- **The guide voice, approved by Hetansh 27 Dec:** a calm, deep voice. He is the caretaker, who died in December 1924 (revealed in Chapter 4). He talks rarely: after chapters and puzzles, a memory of Edmund for each relic, and hints when you are stuck. "She's gone back up" only on Explore and Easy; on Hard only story lines. Subtitles and an off switch for everyone. Late in the game the thing copies his voice once. **DONE 27 Dec for Chapters 1 and 2, waiting for Hetansh's test:** British voice (his pick), 38 lines in `data/voice/guide.json`, `scripts/audio/guide_voice.gd`, new sounds with `tools/voice/make_guide_lines.py`. Every new chapter gets its own lines. **He stays a mystery until Chapter 4 (Hetansh, 27 Dec):** no name and no "caretaker" anywhere the player can see it before then; the game only calls him the guide.

### Milestone 6 plan: audio (proposed 22 Dec)
Chapter 1 isn't changed while we wait for the friend's playtest; audio doesn't change how it plays.
1. **Player footsteps** by surface: gravel driveway, grass/leaves, stone courtyard + Conservatory, wood porch + shed. Quiet when crouched, loud when sprinting, timed to the head-bob. **DONE 22 Dec**: `scripts/player/footsteps.gd` (child of the Player; the player fires `footstep` once per bob wave). Surface = `surface` metadata on the floor you stand on (Porch, shed Walls = wood; Conservatory Structure, Fountain = stone), else the level's `SurfaceMap` (`scripts/environment/surface_map.gd`: driveway from the path mask picture, courtyard circle = stone), else grass. CC0 Freesound recordings cut into single steps.
2. **Living ambience in 3D**: sounds that come from real places (creaking pines, rattling Conservatory glass, the shed door banging, a distant dog/owl), wind gusts that rise and fall. **DONE 22 Dec**: `scripts/environment/place_sound.gd` on 10 speakers under `PlaceSounds` in the level (6 pines, Conservatory glass, loose shed board, an owl, a distant dog). `night_ambience.gd` blows a wind gust every 25-60 s, which sets off the ones with `with_gusts` on. Owl and dog go quiet during a hunt.
3. **Tension music**: a low drone always there, a second layer that fades in as her tension rises, a third for hunts; crossfaded so it never cuts. **DONE 22 Dec**: `scripts/audio/tension_music.gd` (`TensionMusic` node in the level, reusable in every chapter): three loops always play together and only their volumes change. Calm drone always; tension pulse grows from tension 10 to 100; hunt drums hit in 0.5 s, drop 9 dB while she searches, fade out over 5 s. Uses the Music volume slider.
4. **Stingers**: first time you see her, close calls (she passes your hiding spot), objective done. **DONE 22 Dec**: `scripts/audio/stingers.gd` (`Stingers` node in the level, reusable). First sight: she comes into view within 14 m after 60 s unseen. Close call: she comes within 4 m of you while you're hidden (again only after she's been 9 m away). (A falling "sigh" when she leaves was tried and dropped.) First sight remade darker after his feedback. Objective done: two bell notes when the objective changes (not for each fuse).
5. **Spatial whispers** from her direction when she's near or sanity is low. **DONE 22 Dec**: `scripts/audio/whispers.gd` (on the Player, works in every chapter). From her: exactly where she is, within 18 m, every 14 s down to 5 s as she gets closer; silent in hunts. From your mind: below 50 sanity, fake whispers from empty spots around you, more often as it drops (replaces the old flat whisper loop). "Behind you" uses one of the new, louder whispers.
6. **Room sound**: echo inside the shed and Conservatory, muffled sound while hiding. **DONE 22 Dec**: new `World` audio bus (inside SFX) with a reverb and a low-pass filter; everything that exists in the world plays through it (music, heartbeat and UI don't). `scripts/audio/room_sound.gd` on the Player fades them; `scripts/audio/echo_room.gd` on an Area3D gives a room its echo (shed: small and dull, Conservatory: bigger and brighter). Hiding muffles the world. Her voice, steps and humming now follow the SFX slider too. Web: browsers may skip these effects; check at the next web export.

### Scares plan (Hetansh asked 14 Dec for good jumpscares)
Jumpscares work best when rare and earned, so the plan mixes three kinds:
1. **Scripted jumpscares** (one or two per chapter, at story moments): e.g. the ghost's face in a window when the flashlight sweeps it, a figure at the end of the driveway that's gone when the flashlight flickers back, the ghost bursting out of a wardrobe you were about to hide in.
2. **Systemic scares** (from the ghost AI, Milestone 4): the ghost appearing behind you when you turn round, a sudden shriek when it spots you, a chase sting.
3. **Ambient scares** (cheap and constant, no ghost needed): doors slamming, a crow bursting out of a dead tree, footsteps on gravel behind you, whispers, a window lighting up then going dark, the flashlight dying at the worst moment.
- Built in: Milestone 4 (systemic, with the ghost), Milestone 6 (sound stings) and Milestone 7 (scripted). Ambient ones can start in Chapter 1's look pass.
- Anything showing the ghost needs Hetansh's ghost reference images first (CLAUDE.md rule).
- **Built 15 Dec: first ambient scares in Chapter 1** (`scripts/scares/`, each plays once per save):
  - New Game now starts *outside* the South Iron Gate. Walk in and the gate slams shut behind you (it stays shut).
  - Footsteps on the gravel follow you on the driveway; they stop the moment you turn round.
  - Crows burst out of a dead tree at the driveway bend.
  - In the courtyard a light flares in the top turret window with whispers, then every light in the house goes out for a few seconds.
  - Night ambience: wind loop plus random distant crows and creaks.
- **Visible scares to add as the game goes on** (Hetansh, 14 Dec: "we need the ones people can actually see"):
  - A black cat with glowing green eyes watching from the dark, bolting away when the flashlight hits it.
  - Bats flying straight at the player when entering a room (attic, chapel, cellar).
  - Skeletons and bones lying around the map (grounds, cellar, catacomb-like areas).
  - More ideas in the same spirit: a rat swarm in the cellar, a body-shaped sheet that's gone on the next visit, a doll that turns its head, a hanging coat that looks like a person.
  - The cat and the bats are creatures, so Claude asks Hetansh for reference images before building them (CLAUDE.md rule).

## Backlog (noted for later milestones)
- **DONE 24 Dec**: doors (open, close, locked, unlock), pickups, notes and the flashlight switch have their own sounds (`scripts/audio/world_sound.gd` plays a one-off sound at a spot).
- **Tutorial (Hetansh, 20 Dec)**: teach the controls inside Chapter 1's opening (outside the gate, before it slams: a safe zone), not as a separate level. Each control prompt shows once, the first time it's needed: move/look, sprint (on the drive), flashlight F, E to pick up/use, examine, crouch + hide at the hedge, J journal after the first objective. Shows keyboard or controller buttons depending on what's being used; can be switched off in Settings. Build it near the end, once the controls are final.
- Difficulty setting: Easy = unlimited flashlight battery.
- Darkness target (Hetansh): ~3% visibility outside the flashlight beam. Brightness slider added to Settings (14 Dec); a first-launch calibration screen ("adjust until the symbol is barely visible") is still to do.
- HUD (Hetansh's request): on-screen bars so players can see their status. Stamina + flashlight battery in Milestone 2 step 5; sanity added in Milestone 4. (No health bar in the spec, since a catch restarts the chapter: awaiting Hetansh's decision.)
- Remove the temporary debug keys (`scripts/debug/debug_keys.gd`) before release.
- FPS counter (top right, F3 toggles) is on by default for testing: hide it by default (or move it to Settings) before release.
- Performance pass 15 Dec (Hetansh's laptop lagged on High): moon shadows only on High (2 cascades, 40 m), no shadows from grass and fence bars, lighter fence bars, `merge_meshes.gd` merges the Conservatory, Shed and Mansion pieces. Measured in Chapter 1: draw calls ~1000 -> ~350 on High and ~150-250 on Medium, triangles 2.6M -> 0.9M (High) / 0.3-0.6M (Medium).
- **Credits screen** (main menu): must credit "Terrifying Hooded Horror Woman" by PurplePoint (CC BY 4.0) for the ghost model.
- Own game icon and boot splash (replace Godot's defaults).
- Player voice lines / spoken thoughts ("the door closed by itself..."): **kept OUT of the main build** (Hetansh, 17 Dec). He's looking for a voice option; ElevenLabs free plan is non-commercial + needs credit. If it comes back: a subtitle "thoughts" system is ~1 step, audio drops in later.
  - 20 Dec: built for Chapter 1 (Kokoro TTS voice "am_onyx", 19 lines + subtitles + Voice slider) in commit 1906b55, then **removed again at Hetansh's request** (undecided). Decide once the whole game is built; to bring it back: `git revert` the removal commit (or re-apply 1906b55).
- Decide: catacomb reference images, real rooms or just the Flooded Hall's look?
