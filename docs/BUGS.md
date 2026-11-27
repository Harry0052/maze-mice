# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never played by a child. | The blueprint's top risks are a finger hiding the path, path smoothing cutting walls, mazes too easy later, and impossible routes. Smoothing can't cut walls: the line is cells, never a curve. Every maze is solved again by the game's rules. The line is thick, with a glowing end, but only scripted touches have tested this. | Run `docs/MANUAL_TEST.md` with real children (with their grown-ups), on a small phone and a tablet. |
| 2 | Timing the hazards may be hard for the youngest. | Hazards move only when the mouse does, and ghost copies show where they'll be at the end of the line. Even so, the Pantry's later mazes need planning around two or three moving things. A bump costs nothing, but repeated bumps could frustrate. | Watch the manual test. Consider easier hazard phases for world 3 (in `data/mazes.json`, checked by `tools/maze_report.gd`). |
| 3 | Mazes 4 to 18 were laid out by a seeded generator, then checked; they were not each drawn by hand. | The blueprint asks for hand-authored mazes. Each one met a brief (size, cheese, hazards, route length, turns, timing needed) and is frozen as data, but none has been play-tested for fun. | Replace or tweak any maze that feels dull in play; the report checks every change. |
| 4 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 5 | Bundle identifier is a placeholder (`com.harry0052.mazemice`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 6 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |
| 7 | Kids-category compliance is not certified. | There are no ads, analytics, network use, links or purchases, and settings are behind a grown-ups gate. Apple's Kids category and Google's Designed for Families each have their own review. | Answer the store questionnaires from `docs/STORE_LISTING.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 8 | The mouse can't wait on the spot. | Timing comes from choosing a longer loop, or from releasing the finger part-way and drawing on. Every maze is checked to be solvable without turning back on the spot, except at a dead end or a pick-up. |
| 9 | There is no on-screen debug overlay for state transitions (blueprint G0). | Transitions are logged (`App.state_log`) and checked by the flow test instead. |
| 10 | Maze pictures (hedges, mice, toys) are not checked by the text audit. | Only labels and buttons are audited for size and contrast. |
| 11 | "Larger text" applies from the next screen, not instantly. | A toast says so. The game needs almost no text. |
| 12 | Names of mazes, mice and furnishings are English only. | They're decorative; play needs no words. |
| 13 | The grown-ups gate is a times-table question. | It's a common pattern, but not proof of age. It guards only the settings. |
