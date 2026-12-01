# Maze Mice

**[Play it in your browser](https://harry0052.github.io/maze-mice/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original maze game for young children, for phones, built with **Godot 4.7**
and GDScript.

Put a finger on the little mouse and draw a line along the garden paths: to
the cheese, then home to the mouse hole. Lift the finger and the mouse
follows the line like a little train, with every cheese it picks up rolling
along behind it, squeak by squeak.

Yarn balls roll and pounce toys pop up, but only one step each time the mouse
moves. While there's a line, faint copies show where they'll be when the
mouse gets to its end. A bump just sends the mouse gently back to the start.
Strawberries are optional stars, kept for good the moment they're found.

There are 18 mazes in three worlds: the Garden, the Tunnels and the Pantry. A
lost mouse waits at the end of each world. The rescued mice share a cosy
burrow, with four furnishings that open with stars.

Nothing needs to be read: goals are pictures, every button has one, and the
first maze shows a finger drawing the way.

Portrait only, and fully offline. There are no accounts, ads, analytics,
purchases, links or chat. The settings sit behind a grown-ups gate.

| Maze Mice | Draw the way | A little train | Watch the yarn | Rescue lost mice | Pounce toys | 18 mazes | A cosy burrow |
|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_maze_mice.png) | ![](store/screenshots/02_draw_the_way.png) | ![](store/screenshots/03_a_little_train.png) | ![](store/screenshots/04_watch_the_yarn.png) | ![](store/screenshots/05_rescue_lost_mice.png) | ![](store/screenshots/06_pounce_toys.png) | ![](store/screenshots/07_eighteen_mazes.png) | ![](store/screenshots/08_a_cosy_burrow.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the rules:
    - the line can't go through a hedge, or cut a corner diagonally;
    - every maze can be solved the way a child draws, with three stars possible;
    - every hazard needs timing;
    - lifting the finger never erases the line;
    - a bump keeps every star already earned;
    - the game works without reading;
    - progress, rescues, the burrow, save repair, random stress.
  - A content report that solves every maze again.
  - An automated play-through with real touch input, at four portrait screen sizes, with larger text and on a simulated notched phone. It covers:
    - lines drawn with a finger, and a finger across a hedge;
    - the app sent to the background mid-maze;
    - three mazes finished;
    - a strawberry and then a bump from a yarn ball;
    - a rescue, the map and the burrow;
    - the grown-ups gate, and "All sound off".

    On every child-facing screen it checks that no text is smaller than 16 px, that all text has enough contrast, that every button has a picture and is at least 48 px, and that nothing leads outside the game.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play by real children on a physical phone or tablet.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Draw.**
  - Put a finger on the mouse, or on the glowing end of the line, and draw along the paths.
  - The line follows the corridor cell by cell and stops at hedges.
  - Going back over the line rubs it out.
  - Touching the mouse starts a new line.
- **Go.** Lift the finger, and the mouse follows the line. Draw more from where it stops.
- **Goals.** The bar at the top shows the cheese to find, ticked as they're found, and the two strawberries.
  - The mouse hole only lets the mouse in with every cheese.
  - Strawberries are optional stars.
- **Hazards.**
  - A yarn ball rolls back and forth along its dotted track.
  - A pounce toy pops up for two steps, then hides for two.
  - Both move one step each time the mouse does.
  - While there's a line, faint copies show where they'll be when the mouse reaches its end.
  - A bump sends the mouse back to the start; strawberries found stay found.
- **Again** puts the mouse back at the start, with a clear maze.
- **Stars.** Each maze gives a star for finishing, plus one for each strawberry: three at most. Each maze opens the next; stars never gate progress.
- **The burrow.** Stars open a leaf bed (3), a round rug (9), a firefly lamp (18) and an acorn shelf (30). Tap one for another colour. Tap a mouse to choose who runs the mazes.
- **Settings** (behind a simple grown-ups question):
  - music and sound volumes;
  - "All sound off";
  - vibration;
  - reduce motion;
  - larger text;
  - reset progress.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/maze-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, the map, a maze, the burrow
scripts/core/           boot, palette, content loading, the save model
scripts/game/           a maze (drawing, walking, hazards, solving), progress and the burrow
scripts/ui/             screens, the mice and the maze things
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   mazes.json (the 18 mazes), world.json (worlds, mice, furnishings, tuning)
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (maze layout, maze report, audio, icons, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

`scripts/game/maze_sim.gd` holds every rule of a maze with no nodes:
- the line, and how it follows a finger;
- the mouse's steps;
- the hazards;
- a solver.

The maze screen only draws it and feeds it touches, so the tests, the content
report and the bots use exactly the rules a child meets.

## Making mazes

- Mazes are text maps in `data/mazes.json`:
  - `#` is a hedge;
  - `S` is the start;
  - `E` is the mouse hole;
  - `C` is a cheese;
  - `g` is a strawberry.
- Yarn tracks and pounce toys are listed beside each map.
- The first three mazes were drawn by hand. The rest were laid out by `tools/maze_tool.py` from a seeded maze generator and a brief per maze (size, cheese, hazards, route length and turns), then checked and frozen as data.
- After changing a maze, solve every maze again with the game's rules:

```bash
godot --headless --path . --script res://tools/maze_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, mazes, code, art and audio in this repository are original to
this project. See [LICENSE.md](LICENSE.md) for terms and third-party notices:
the Godot Engine, and the Nunito and Baloo 2 fonts under the SIL Open Font
License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
