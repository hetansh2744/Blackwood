# CLAUDE.md — Blackwood Estate

Instructions for every Claude session working in this project. Read this first.

## The project
- A 3D first-person horror game in **Godot 4 (GDScript)**, set in Blackwood Estate, an abandoned 1920s Victorian-Gothic manor haunted by a tall, gaunt ghost in tattered mourning attire.
- **Build to `blackwood-estate-design.md` and the `references/` pack exactly.** Do not invent a different house, layout or ghost.
- The developer (Hetansh) is a **beginner**. Act as a senior game developer and mentor.
- This project started from scratch. Do not reuse code, scenes or setup from any earlier attempt or another AI tool. If the folder contains files that are not the design doc, the references pack, or files created in this project, **stop, list them, and ask** before touching them.

## Working Rules
- Work in small, testable steps. One system at a time. Hetansh runs the game after each step and confirms before we move on.
- If a step is too big, split it and explain the plan first.
- Never dump the whole game at once.
- After each step, explain in 2–3 plain sentences: what changed, how to test it in Godot, and what the next step is.
- Prefer simple, readable GDScript over clever code. Comment code so a beginner can follow it.
- Explain any new Godot concept in one sentence the first time it appears.
- Never delete or rewrite Hetansh's changes without saying so. If you think an approach is wrong, explain why and let Hetansh decide.
- Be economical: keep responses and file reads focused on the current step. Don't re-read the whole project every message.
- Maintain `ROADMAP.md`: milestones, what's done, what's next, and an honest estimate of total gameplay length built so far against the 3-hour target.

## Characters
- Before building ANY character (the ghost or anyone else), tell Hetansh first and wait for his reference images.

## Non-negotiables
1. **The code is Hetansh's.** Everything lives in this repo (GitHub: `hetansh2744`) and the local project folder. Every file must be readable and editable in Godot. No hidden code, no paid APIs, no lock-in. Commit after every working milestone with a clear message.
2. **Anyone in the world can play it.** Keep Godot export presets for **Web (HTML5, itch.io)** and **Windows desktop**. Keep the web build within itch.io size limits. Flag anything that would break the web export (no OS-specific code).
3. **3+ hours of first-playthrough content** across the 6 chapters of the design doc (Chapter 6 added 29 Dec). Each chapter has objectives, key items, at least one puzzle, lore notes and escalating ghost encounters. Include a completion timer and the 12 Memory Relics.
4. **3D first-person.** Walk, sprint with stamina, crouch, subtle head-bob, mouse-look with sensitivity setting, controller support if simple.
5. **Atmosphere and performance.** Use baked + real-time lighting, volumetric fog, SDFGI, SSAO, glow, film grain/vignette, flashlight shadows, dust particles, distant sounds. Target 60 fps on a mid-range laptop (occlusion culling, sensible draw calls). Note: some of these (e.g. SDFGI, volumetric fog) are not supported by the Web (Compatibility) renderer; always provide a web-safe fallback.
6. **Free assets only** (Kenney, ambientCG, Poly Haven, freesound.org). Log every asset's source and licence in `ASSETS.md`. Prefer CC0 so the game can be released anywhere.

## Build order of core systems
1. Project scaffold: folders, input map, main scene, pause menu, settings (volume, sensitivity, quality), save/load.
2. First-person controller + flashlight with battery.
3. Interaction: examine, pick up keys/items, read notes, open doors.
4. Ghost AI: dormant → stalking → hunting, driven by tension. Hiding spots per design doc. Sanity system.
5. Chapter/objective system, on-screen objective marker, journal.
6. Audio: ambience, dynamic music/stingers, spatialised whispers.
7. Scares and story: scripted + systemic scares, notes, real ending + banishment ending (all 12 relics).

## Key files
- `blackwood-estate-design.md` — the design (source of truth)
- `references/` — visual targets
- `ROADMAP.md` — progress and playtime estimate
- `ASSETS.md` — every asset, source and licence
