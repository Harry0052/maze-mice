# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real (small) fingers. Run this list on real
hardware before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the home screen, in portrait.
- [ ] Nothing important sits under the notch, the camera hole or the rounded corners.
- [ ] Give the phone to three children aged 3 to 7, with a grown-up nearby, and say nothing. Note whether each one draws from the mouse to the hole in the first maze without help.

## Drawing (the blueprint's top risks)

- [ ] The line follows the finger without lag, and never jumps through a hedge, even with a fast swipe.
- [ ] The end of the line is easy to see while drawing; the finger doesn't hide where the line is going.
- [ ] Lifting the finger always keeps the line; the mouse sets off at once.
- [ ] Going back over the line rubs it out in a way that feels natural; touching the mouse starts a new line.
- [ ] A slightly-off touch near the end of the line still continues it.
- [ ] Two fingers at once: nothing strange happens.

## Hazards and stars

- [ ] Yarn balls and pounce toys are easy to read: the dotted track, and the faint copies while there's a line.
- [ ] A bump is gentle (no scary sound or flash), and the mouse is back at the start straight away.
- [ ] A strawberry found before a bump stays found (its star on the map, its ring faint in the maze).
- [ ] Later Pantry mazes are possible for a 6-year-old with a few tries; note any maze that feels unfair.

## Progress and the burrow

- [ ] Each maze opens the next; the map shows stars under each.
- [ ] A lost mouse is rescued at the end of each world, and appears in the burrow.
- [ ] Furnishings open with stars; tapping changes their colour; choosing a mouse changes who runs the mazes.

## Interruptions

- [ ] Halfway through a maze, press the home button, then come back: the mouse and its line are where they were.
- [ ] Halfway through a maze, swipe the app away and open it again: PLAY returns to that maze, with the mouse where it was.
- [ ] Mid-draw, take a phone call (or set an alarm): the line stays and nothing is stuck.
- [ ] Android back button: it pauses a maze, closes dialogs, and leaves from home.

## Grown-ups

- [ ] The settings cog asks a grown-ups question first; a wrong answer goes nowhere.
- [ ] "All sound off" silences everything, music included, even after a restart.
- [ ] Music and sound volumes are separate. Vibration can be switched off.
- [ ] Reset progress asks to confirm, empties the map and the burrow, and keeps the settings.
- [ ] There is no link, store page, share sheet, web view or ad anywhere.

## Sound

- [ ] Listen to every sound on a phone speaker and on headphones: none is harsh or too loud. The cheese squeaks are pleasant, not shrill.
- [ ] The music loops without a click.

## Performance

- [ ] Smooth on a low-end Android phone (2 GB RAM) while drawing and walking in a 7 x 9 maze.
- [ ] Twenty minutes of play: the phone doesn't get warm, and memory stays flat (Godot profiler, or Android Studio).
