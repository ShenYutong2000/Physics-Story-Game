# Footnotes to the World — Prologue and Chapter I prototype

Godot 4.7.2 project for a 2D storybook adventure about Kath, Wick, and the lost explanations behind a mechanical world. The playable route runs from the Grand Archive's library hall through the Observatory Castle rescue and ends with an unfinished record pointing to the Floating Isles. The Floating Isles is a next-chapter lead, not a playable map in this prototype.

## Start and continue

Open `project.godot` in Godot 4.7.2 and press **F5**. The title screen offers **New Game** and, when a valid single-slot checkpoint exists, **Continue**. Starting over with a checkpoint requires a second Enter confirmation. Continue restores the latest observations, mechanism states, castle orientation, and scene at a safe entrance. It does not restore Kath's exact position inside the room or an unfinished modal choice.

The game saves on room transitions and about every five seconds while Kath is freely exploring, paused, or viewing the chapter end card. Press **Esc** in exploration to pause, then **Q** to save and quit. A new run replaces the old slot. The file lives in Godot's `user://footnotes-chapter1-save.json`; Godot manages its actual system location. Checkpoints are written through a temporary file and retain a `.bak` copy; Continue falls back to that copy if the primary file is damaged. Direct **F6** scene previews are developer previews and do not enable disk saves.

The revised hall uses checkpoint version 2. Earlier prototype saves do not offer **Continue**; start a **New Game** to play the revised patrol. The existing New Game confirmation still protects a valid version 2 journey.

**Settings** are available on the title screen or with **S** while paused. Adjust master, ambience and effect volume; text size from 100% to 115%; optional H hints; and the interaction, notes and hint letter keys. Story progress and preferences are separate files. Esc closes Settings and returns to the title or paused game.

## Controls

- **A/D** or **Left/Right**: walk; select items in certain close views.
- **E**: interact with a nearby object or person—examine, read, talk, take, move, operate, climb, or enter, depending on the prompt.
- **H**: request an optional hint. Each press reveals one of three increasingly specific hints; the level resets when the objective or its evidence changes.
- **Enter**: advance dialogue or confirm a close view.
- **Esc**: close a view; pause while exploring. **Enter/Esc** resumes from pause.
- **J**: open or close Notes. **Up/Down** scrolls them.
- **Up arrow** beside the hall shelves: start the optional shelf observation after unfolding the checklist.
- **W/S** or **Up/Down**: climb ladders; control the shaft winch when its view is open.
- **Space**: apply the stronger basket brake during Erin's descent.
- **S** on the pause screen: settings. **Q**: save and quit.

Nearby inspectable objects show a small storybook mark before Kath is close enough to use E. At the original interaction distance the mark is joined by the exact E action prompt. After about 75 seconds of free exploration without a new observation or mechanism change, Wick briefly points toward an unfinished lead and Kath gets a short objective reminder. H gives more detail only when requested. Turning optional hints off removes Wick's timed guidance and H hints, while the nearby object marks and E prompts remain available.

## Play route

1. **Grand Archive · evening.** Press J or click the notebook and unfold **EVENING ROUNDS**. Complete three checks in any order. Slide the door lock from the sun to the moon, fasten the high window, and wind the old clock until its brass weight reaches the worn mark. Each also works by holding the interaction key. Each check saves independently and stays ticked in J. The key rack, notice, glass, pendulum and shelf are optional observations. After the last check, return to the door on the left to go downstairs. In this first stage no key pickup is required. Existing v2 saves keep completed work, including both checks represented by the former combined door/window record.
2. **Basement watch and upstairs leak.** On the work platform, read the auxiliary load and the separate Castle home status. Use Left/Right or drag the pencil along its arc, then confirm the night reading. The control guide and route diagram are optional. Return by the left stairs and follow the drip upstairs. Slide the bucket beneath the leak and wait for a drop to land in it. Watch the seam, the fall, and the splash. Enter traces three equal-time positions in the falling-water view. The optional repair probe requires the ladder. Record all four observations at the dry desk, then roll and lock the ladder by the high shelf, climb, and collect the torn page. In Kath's room, light the lamp, align the page with the notebook, tidy the papers, rest, and pack at dawn.
3. **Alarm and the Castle approach.** Return downstairs and follow the alarm to the machine room. Compare the current load with last night's pencil mark if you wish. Put lever 2 in **HOLD**, lever 4 in **ISOLATED**, and stop the Archive unit. You can stop the unit first. Send the **KEEP CLEAR** warning, look out the observation window, and confirm the incident record. Take the right-hand exit and release the service gate by holding the interaction key or dragging the latch left. At the chapter card, Enter opens the control walkway and Esc returns to the road. The walkway's left exit leads back through the open gate approach.
4. **On-site inversion.** At the control walkway, compare the dial with the visible wing and speak with Erin. The failed return test turns the wing to the separate inverted maintenance catch. Enter the lower passage. In the inverted room, optionally mark a prediction about which way is down at the chalk patch, then test it against falling water and the plumb weight. Inspect and climb the maintenance ladder.
5. **Rescue in the fixed shaft.** Contact Erin through the speaking tube, load tools from the safe platform, raise the basket, and let her open the bent upper rail. Bring the empty basket down, lock it, take the long rope, and rethread through the basket pulley. In the short empty test, compare the moving rope marks with the basket's rise and the changed winch rhythm. Raise and dock the empty basket again, then let Erin board. Take up slack, confirm the four load checks, release the upper catch, and lower her with measured braking. Lock the lower dock and use the loading spur to bring her onto the fixed platform.
6. **Restore the castle.** Enter the engine room with Erin. Inspect the chart, wet track, linkage, brake, and signal. Return to the chart to compare the fault sequence and choose a safe repair order. Isolate the automatic drive, remove the obstruction, test the home stop, brake, and lock, then hold Left at the maintenance drive to return the wing slowly to its normal position.
7. **Archive and ending.** Cross into the observatory. Open the shaken drawer and read its signed work record, Floating Isles comparison slip, and unexplained withdrawn page in any order. At the worktable, stitch the torn leaf into Kath's notebook. Return to Erin in the engine room for the final conversation and the Chapter I completion card. Enter or Esc closes the card and leaves the restored castle explorable.

Notes are added once in discovery order. Their observation thread places the machine reading, continuing roof leak, and torn page side by side without assigning a cause. The bucket changes the drops' landing place; it does not stop the rain. Esc cancels an unconfirmed document, inspection, or repair check. The game never assumes the cause of the original roof leak or the reason for a withdrawn record before evidence establishes it.

The completed checklist stays tucked in Kath's notebook for later reading. Notes show the three patrol checks and their completion state. Doors and windows share one check, while each latch saves separately. H hints follow the notebook discovery and unfinished maintenance. The wall notice and shelf observation remain optional.

## Mechanical and physics continuity

HOLD withdraws permission for new automatic return attempts. ISOLATED disconnects the auxiliary feed to the return controls. The separate home-status circuit remains active after the Archive unit stops. The Castle has a separate ring motor and home-stop linkage; stopping the Archive drive cannot directly stop the Castle wing. The fixed tower and service core stay upright while one supported observatory wing rotates. On site, a jammed home rod is the leading explanation for the dark stop signal and missed brake: the ring motor runs past home, the separate inverted catch holds the wing, and the motor overload trips. The Castle feed is still connected until Kath and Erin use its own isolator. The route by which water reached the jammed track and any link to the Archive alarm remain unproven.

In the shaft, one fixed pulley redirects the pull; the alternate route has two strands supporting the basket. For the same empty basket, about two rope marks must be drawn in for one mark of lift. That geometry suggests an ideal pull advantage, while real hand force depends on friction and other losses. The load needle reads rope tension, not mass or weight directly. The final notebook treats `F = ma` as a testable guess about **net** force, mass, and acceleration under comparable conditions, based on the observed change in speed and braking distance.

## Prototype timing

`PrologueState` tracks active play time, excluding pause. When the first Chapter I completion card is reached, Godot prints `CHAPTER_I_PLAYTIME: mm:ss` in Output and stores the same timer fields in the checkpoint. This is an instrument for a fresh-player test, not a claim that the chapter already lasts a measured 25 minutes. The timing and review protocol is in `chapter1-assets/planning/phase3-step7-integration.md`.

## Project and checks

The design canvas is **1672×941** and the default window is **1280×720**, with aspect-preserving scaling. Kath's shared display height is **301.6 scene pixels** and Wick's is **130 scene pixels**; their shared scenes normalize their frames, so do not scale individual instances again. The reusable art source and game PNG layers are under `chapter1-assets/` and `prologue-asset-pack-v1/`.

### Code layout

- `scripts/story_room.gd` (`StoryRoom`) is the base class of every playable room. It owns the shared exploration loop: modes, dialogue, notes, the torn-page view, pause, nearest-hotspot selection, travel, audio players and the Archive weather. Each room script (`library_hall.gd`, `machine_room.gd`, … `chapter1_observatory.gd`) only fills `hotspots`, implements `_inspect()`, and overrides hooks such as `_room_input()` or `_cancel()` where it differs.
- `scripts/prologue_state.gd` (autoload `PrologueState`) holds story flags, notes, castle pose and checkpoints. `scripts/game_settings.gd` (autoload `GameSettings`) holds preferences.
- `scripts/hall_ui.gd` is the shared HUD; its notes panel reads `PrologueState` directly.

### Tests

The S01–S06 acceptance routes start at **New Game**, complete the patrol and emergency, and cross into the Chapter I control walkway. The walkway's return and re-entry, chapter-card Escape, both emergency control orders, remapped keyboard and mouse controls, and selected checkpoint restores were exercised in the game window. The final suite finished with **50 passed, 0 failed**. See [the acceptance record](docs/prologue/HANDOFF.md#s01s06-整体验收与收尾) for the result and review captures.

Each `tests/*_test.gd` script checks one feature and extends `tests/support/story_test.gd`, which provides key presses, scene setup and failure reporting. Run the whole suite headless with:

```powershell
.\tools\run_tests.ps1
```

Use `-Filter hall` to run a subset, or `-CaptureDir <folder>` to open a window and save each test's review screenshots there. Tests never write into the project folder, and the save checks use dedicated temporary filenames that do not touch the player's slot. Run a single test with `godot --headless --path . --script res://tests/<name>_test.gd`.

For a repeatable Windows package, run `tools/build_windows_portable.ps1` with Godot 4.7.2 installed at `D:\Game\Godot-4.7.2` or pass its GUI executable path via `-GodotExe`. The script exports a PCK, pairs it with the engine, copies the engine notice and writes `build/FootnotesToTheWorld-Windows.zip`. Double-click `Play Footnotes.cmd` in the extracted folder. The package uses the installed Godot executable because dedicated Windows export templates are not installed on this development machine.

Asset provenance and the Godot notice are recorded in `docs/ASSET_SOURCES.md` and `GODOT_LICENSE.txt`. `docs/DEVELOPMENT_STATUS.md` identifies the current implementation and marks older planning notes as historical.
