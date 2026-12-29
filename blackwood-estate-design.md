# Blackwood Estate — Setting, Layout & Visual Target

> **Canon spec.** Reinstated by Hetansh on 7 Dec 2026 as the design to build: the "first theme", inspired by the game Granny. (The Hollowmere Estate variant is shelved and is not used in this project.)
> This file is the source of truth. The game is built to it exactly. Only Hetansh changes it.

## 1. Setting & Visual Tone
**Blackwood Estate:** an abandoned 1920s Victorian-Gothic manor isolated on a wooded ridge. Rain-slicked stone, tall pines, wrought-iron gates, peeling wallpaper, dark oak panelling, rusted cellar pipes.

- **Outdoors:** cold, moonlit slate-blue fog with warm amber lantern glow near the gatehouse and porch.
- **Indoors:** pitch-black shadows cut by the cool-white flashlight beam and occasional flickering warm-orange tungsten wall sconces.
- **The Ghost:** tall, gaunt silhouette in tattered 1920s mourning attire. Pale, sunken features, subtle dark mist around her feet, faint glowing/reflective eyes only visible when the flashlight catches her.

## 2. Core Game Rules — the Granny Mechanic (locked 8 Dec 2026)
- **Every chapter's tasks are timed.** When a task starts (opening the fuse box panel, starting the clock puzzle, aligning the portraits, turning the boiler valves, performing the altar ritual), a countdown begins: roughly 90 seconds to 3 minutes depending on the task, tuned per chapter in the room-by-room notes below.
- **Run out of time and the ghost hunts.** When the timer hits zero, the ghost enters a full hunting state: she knows roughly where the player is, moves faster, and actively searches the current area. The only escape is a hiding spot (wardrobe, locker, under furniture, alcove). Stay hidden and still until she gives up and drifts back to dormant/stalking.
- **If she catches you, you die and restart the chapter.** Death restarts the current chapter from its beginning (objectives and key items for that chapter reset; completed earlier chapters stay complete). No permadeath, no restarting the whole game.
- **The timer must always be visible or audible** in some form (a ticking clock, her humming getting louder, a UI timer styled as a pocket watch) so failure never feels unfair. The player should always know time is running out.
- **Difficulty comes from the timer + her patrols, not from combat.** There is no way to fight the ghost. (Only the fire in Chapter 6 ends her.)

## 3. Sound Design & Creepy Environment (locked 8 Dec 2026)
Sound and environment do most of the scaring. Budget real effort for these in every chapter.

### Sound effects
- **The ghost:** dragging footsteps, a faint off-key hum or lullaby that grows louder as she gets closer or the timer runs down, whispered static/breathing when she is stalking nearby, a scream/string stinger the moment a hunt starts or she spots the player.
- **The house:** creaking floorboards (including ones the player didn't step on), distant door slams, pipes groaning in the basement, dripping water, wind through the conservatory's broken glass, the grandfather clock ticking, which speeds up audibly during timed tasks.
- **Player feedback:** heartbeat that rises with the ghost's proximity and with sanity loss, heavy breathing while sprinting, the fuse box sparking, valves hissing.
- **Dynamic audio system:** ambient drone + tension layers that fade in/out with the ghost's state (dormant → stalking → hunting), so an experienced player can hear what state she's in. All audio from free sources, logged in ASSETS.md.

### Environment
- Dust motes drifting in the flashlight beam, cobwebs in doorways, flickering sconces that occasionally die for a few seconds, curtains moving with no wind, portraits whose eyes seem to follow (subtle texture swap), objects occasionally found moved between visits to a room.
- **Weather as a system:** rain against windows throughout, thunder that briefly lights rooms through windows, and can mask or reveal sounds.
- **Set dressing** per the room-by-room notes and the references pack: nothing modern, everything 1920s or older, everything slightly wrong (chairs facing walls, a set table for guests who never came, a nursery kept ready for decades).

## 4. Connected Map Layout
One connected 3D map stacked across vertical layers, with locked shortcuts that open as you progress:

| Layer | Zone / Chapter | Connects To |
|---|---|---|
| Top Floor | Ch 5: Attic, Nursery & Ritual Room | Downstairs to West Wing Hallway |
| 2nd Floor | Ch 3: Balcony, Library, Gallery & Master Bedroom | Downstairs to Grand Foyer; Secret Stair to Basement |
| Ground Floor | Ch 2: Grand Foyer, East Wing (Dining, Kitchen, Servants' Quarters) | Front Door to Grounds; Central Stairs to 2nd Floor |
| Exterior | Ch 1: Gatehouse, Driveway, Conservatory & Caretaker's Shed | Mansion Front Porch (North) |
| Sub-Level | Ch 4: Wine Cellar, Boiler Room, Flooded Hall & Old Chapel | Secret Staircase up to West Wing Study & Kitchen Pantry |

## 5. Room-by-Room

### Chapter 1 — The Gatehouse & Grounds (Exterior)
- Start at the locked **South Iron Gate**; winding gravel driveway north to the **Mansion Front Porch**. **Conservatory** to the West (shattered glass roof, dead vines); **Caretaker's Shed** to the East (small, wooden).
- Thick ankle-to-waist fog, iron fence perimeter, dry stone fountain in the courtyard, swaying pines.
- **Puzzle:** Fuse Box in the Caretaker's Shed (~90–120 s timer once the panel is opened).
- **Hiding:** Tall Tool Locker in the shed; bushes/alcove near the Conservatory.

### Chapter 2 — Grand Foyer & East Wing (Ground Floor)
- **Grand Foyer:** two-storey hall, sweeping **Central Staircase** (blocked by a 3-crest seal). East hallway loops **Dining Room → Kitchen/Pantry → Servants' Quarters** so the player can always circle around the ghost.
- Chequered black-and-white marble floor, dusty chandelier, long banquet table, hanging copper pots, cramped servant bedrooms.
- **Puzzle:** Grandfather Clock in the Servants' Parlour.
- **Hiding:** Under the Dining Table, Pantry Cupboard, Wooden Wardrobe in Servants' Quarters.

### Chapter 3 — West Wing & Library (Second Floor)
- **Upper Balcony** overlooking the Foyer. West: **Portrait Gallery** (long corridor) branching to the **Two-Storey Library** (north), **Master Bedroom** (south), **Private Study** (west).
- Towering dark-oak bookshelves, rolling library ladders, oil portraits with scratched-out faces, four-poster bed, fireplace with a hidden lever.
- **Puzzle:** Portrait Alignment in the Gallery (opens the hidden Study bookcase to the Basement stairwell).
- **East side (added by Hetansh, 28 Dec 2026):** the landing leads across to the East Balcony, with the **Music Room**, the **Guest Room** and **Edmund's Schoolroom** in a loop. It opens halfway through the chapter.
- **Hiding:** Under the Four-Poster Bed, Master Bedroom Wardrobe, Secret Bookcase Alcove in the Library.

### Chapter 4 — The Flooded Basement (Sub-Level)
- Study spiral staircase drops into the **Wine Cellar**; narrow brick corridor past the **Boiler Room** (east) and **Flooded Hallway** (north), ending at the **Old Stone Chapel**. Locked **Service Dumbwaiter/Stair** shortcuts back up to the Ch 2 Kitchen.
- Low arched brick ceilings, dripping pipes, ankle-deep dark water in the flooded hall reflecting the flashlight, rusted furnace gauges, stone pews.
- **Puzzle:** Boiler Pressure Valves in the Boiler Room (drains the flooded hall).
- **Hiding:** Metal Locker in the Boiler Room, Wine Barrel Alcove in the Wine Cellar.

### Chapter 5 — The Attic & Reckoning (Top Floor)
- Pull-down/narrow wooden staircase from the West Wing to the **Attic Landing**, opening into the **Main Attic Rafters**, **Abandoned Nursery** (east), **Ritual Room** (north).
- Exposed sloped roof beams, white dust sheets over old furniture, creaking crib and rocking chair in the Nursery, chalk ritual markings on bare floorboards.
- **Puzzle:** Altar Seal in the Ritual Room (ghost aggressively patrols).
- **Hiding:** Large Wooden Wardrobe in the Nursery, Draped Furniture Alcove in the Attic Rafters.
- **End of the chapter:** the altar seal shuts the door the thing came through. (Until 29 Dec 2026 this was the finale, with a sprint to the Front Gate. Hetansh replaced it with Chapter 6.)

### Chapter 6 — The Last Night (added by Hetansh, 29 Dec 2026)
- Back down through the changed mansion with lamp oil and dry wood to the **Black Chapel** (the Old Stone Chapel), where Augusta's body lies.
- **Task:** burn the body and keep the fire going while the ghost attacks.
- **Hiding:** the spots of the earlier chapters.
- **Finale:** the ghost is gone, the sun rises, and you walk through a bright, quiet house. With all 12 Memory Relics Augusta and Edmund leave together; without them Edmund is still there.

## 6. Reference Images
Visual reference pack: `blackwood-reference-images.pdf` (23 images, grouped zone by zone, including the ghost), gathered 7 Dec 2026. Kept on Hetansh's laptop under `references/`. **Reference only:** these images are not free assets and must never be shipped in the game or committed to a public repo.

## 7. Design decisions added by Hetansh

### Flashlight batteries (10 Dec 2026)
- A full flashlight battery lasts **10 minutes** of light.
- Each level/chapter area hides **1 spare battery**; longer chapters can hide more than one.
- A spare battery refills the flashlight completely.
- **Every chapter starts with a full battery** (including a restart after dying).
- **An empty battery leaves a weak, dim glow (~25%)** instead of total darkness, so the player is in danger but never stuck.
- Planned: an Easy difficulty with unlimited battery.
- The player always knows how many spare batteries are hidden in the current area and how many they've found (HUD: "SPARE BATTERIES found / total").
