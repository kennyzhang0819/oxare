# The Godot version

`godot/` is the game on Godot 4.8, built the way Godot wants it: levels, pieces and screens are scenes, the look is a resource, and levels are made in Godot's own editor. The web version in `src/` is where it came from and still works by itself.

It is a puzzle game on foot now: a small figure alone on an endless plane at dusk, with nothing to fall off. Its levels are **rooms**, in `levels/dusk/`. The game it grew out of, with a ball and levels in the sky, is still in it, as the sets after that.

## Run it

Install [Godot 4.8](https://godotengine.org/download) (the standard build), open `godot/project.godot` and press Play. Or from the repo root:

```
godot --path godot --import   # once after cloning
godot --path godot
```

The very first import complains that the theme's fonts and icons can't be loaded, as it reaches the theme before them. It only does so once.

| | On foot | The ball |
| --- | --- | --- |
| WASD, arrows, left stick | run | roll, and turn the view |
| Mouse, drag, right stick | turn the view; the wheel goes nearer | turn the view |
| Space, A | jump, higher when held | |
| E, X | pick up a lantern, put it down | |
| Q, B | leave an echo, go back to it | |
| R | back to the start, lanterns too; stars stay collected | back to the last star |

Esc pauses, F11 is fullscreen. On a touch screen there is a joystick, and a button for each of the others.

Run from the project (not from an exported build), **T** opens the dials of whoever is played. Save there writes them to `hero/moves.tres` or `ball/feel.tres`.

## Making rooms

Make one like any level (below), but with `level/room.gd` on its root, a `Room`. It stands on a plane at height 0; there are no platforms to build.

- It needs a `marks/start` with *Flush* on, turned the way the hero first looks, and one `room/halo`, the way out. With stars in the room the halo stays dark until they are all collected.
- *Echoes* on the root lets the hero leave one. *Hint* is a few words shown as it opens, for what is new in it.
- Things that belong together get the same *Hue*: a plate, its wire and its gate. That is what the colours are for; stars are gold.

| | |
| --- | --- |
| `room/wall` | pale stone, any size: walls, ledges, steps |
| `room/lantern` | a cage to carry, and to stand on; it weighs a plate down. 1 high |
| `room/halo` | the way out |
| `interactables/plate`, `wire`, `star`, `machines/shutter` and the rest | as below |

What the hero can do, and so what a wall has to be:

| Height | |
| --- | --- |
| up to 1.55 | jumped onto from the ground |
| up to 2.5 | jumped onto off a lantern |
| 2.8 | not at all: walls and gates are this high |

It leaps 5 across at the very best. So whatever it can stand on is 6 away from a wall it must not get over, or it goes in along the top. It reaches 1.75 for a lantern, but not through a wall or a shut gate.

**The echo** is one key with two meanings. It stands where the hero stood and weighs a plate down, and it is a way back: over a wall, out of somewhere shut, and with whatever the hero carries. There is only ever one. The hero walks through it. R always gets one out of being shut in, and puts the lanterns back.

| Room | Brings |
| --- | --- |
| 1 Arrival | running, jumping, stars |
| 2 Weight | a lantern on a plate, and as a step |
| 3 Echo | an echo on a plate |
| 4 The way back | a gate that needs two weights, with the second one somewhere that has no way out |
| 5 Through | three gates, each opened from behind the one before |

A gate with several wires opens when all of them are lit.

`tests/walks.gd` has a way through each of them, step by step. A new room needs one. It only shows that a room can be solved: look for the ways round its idea yourself.

## Making levels

Open a scene in `levels/`, or make one with Project > Tools > New Level, which also adds it to the catalog. The level is shown in its rain and light as you work, and F6 (Cmd+R on a Mac) plays it.

- **Pieces** are the scenes in `pieces/`. Drag one in and set it up in the inspector; every setting has a tooltip or says what it is.
- **Sizes**: drag the dots on a selected piece's sides. They move in half units, which keeps platforms on the grid their floors are welded on; for the same when moving pieces, turn on snapping (Y) and set it to 0.5 or 1. Hold Alt to size both sides at once.
- **Moving platforms**: put a `mover` in and whatever should ride it under it, then draw its curve; or a `rig` for one that moves when it has light. Beans, tubes, rails and fences are drawn as curves too.
- **Holes**: put a `hole` under the slab it goes through.
- **Its card**: the level select's picture is what the camera named `Picture` sees. A level with stars has two: as it is found, and from when it has been finished with all of them collected. Project > Tools > Take Level Pictures takes them all again; do it after changing the look.
- `levels/catalog.tres` holds the names, the order and which levels or whole sets are hidden. The sets taken over from the original game, Classic and Neo, are: they still open and play from the editor.

Units are the web version's ([levels.md](levels.md) "Units"): 1 along the ground is one grid cell, 1 up is one platform's thickness.

To bring over a level made in the web version's editor, from the repo root: `godot --headless --path godot --script res://tools/import_web_levels.gd -- 05 n01`, with the names of its files in `src/levels/`. It replaces the scene of that name, changes made in Godot included.

## How a level runs on light

Rooms and the ball's first set, `levels/first_light/`, are built on this. The web version has none of it.

- A level with **stars** in it keeps its goal shut until the ball has touched every one. The level finds them by itself; nothing needs connecting. They are counted at the top of the view. The ball, when it falls, comes back to where the last star it touched was, unless that rides on a `mover` or `rig`: give the deck before it one of its own.
- A **wire** carries light from a star, plate or winch to machines. Drag it in, draw its curve from one to the other, and set *From* and *To* in the inspector. The light runs along it at 90 units a second, just slow enough to see where it goes, and is gone at once.
- A **machine** needs light from every wire that ends at it.
- A level can give one *Hint*, a few words shown as it opens. Give one only to a level that brings something new.

| Makes light | |
| --- | --- |
| `interactables/star` | a star of light hanging over the deck. Collected the moment it is touched. Start its wire right under it |
| `interactables/plate` | lights at once when the ball or a cell is on it: for good, only while pressed, or for some seconds, which its frame counts down |
| `interactables/winch` | a wheel to push round, whichever way. Gives as much light as it is wound; stays there and locks once full, or holds a while and runs back |

| Runs on it | |
| --- | --- |
| `machines/shutter` | a gate whose blades sink into the deck |
| `machines/span` | a bridge that assembles itself, near end first |
| `machines/rig` | moves whatever is put under it as a child, by *Shift* and *Turn*. On a winch it goes just as far as that is wound |
| `machines/crane` | a magnet that picks the ball up from its ring and sets it down somewhere else |

| To play with | |
| --- | --- |
| `interactables/cell` | a heavy cage to push onto a plate, or off a ledge onto one. Off the level it comes back to where it began, or to the first lower deck it came to rest on |
| `launchers/booster` | a speed pad: shoots whatever touches it, the ball or a cell, along itself there and then, straight down its middle, whichever way it came. The view swings round with the ball |

Gaps: off a ramp 3 long and 1.6 high the ball flies 10 units by itself, and 16 with a speed pad (*Speed* 17) right before the ramp, so a gap of 12 needs the pad and leaves room for error. Shot off an edge without a ramp it lands about 9 on, 2 further down, and so does a cell, which then slides on until something stops it: put a barrier behind the plate it is meant for. Give the way back a lane of its own, as the back of a ramp is a wall. At a corner put a pad in it, pointing the new way.

What is behind the ball can hide it: unless set otherwise in the options the view is from 4 behind and 2 above. Leave 2.5 units of deck behind a press 1 high before the next thing the ball has to wait for.

| Level | Brings |
| --- | --- |
| 1-1 Spark | stars, and a bridge that needs all three |
| 1-2 Contact | plates: one that stays, one that runs out, two at once; a gate |
| 1-3 Dead weight | cells: straight on, round a corner, over a ledge |
| 1-4 Overdrive | speed pads: over a gap, round two corners, and one to shoot a cell across |
| 1-5 Winch | winches: a bridge to swing in, a deck to pull down and ride up, two that dock in turn |
| 1-6 The works | all of it round one hub, in any order, and a crane |

## Other pieces the web version doesn't have

Most are in `levels/workshop/01_steelyard.tscn`, one after another.

| Piece | |
| --- | --- |
| `obstacles/piston` | a press that comes up out of the platform and sinks back flush. Several with different head starts make a wave, and a tall one is a lift |
| `obstacles/pendulum` | a sprung wheel swinging across the lane, which knocks the ball away |
| `obstacles/turnstile` | barriers round a post that the ball shoves its way through |
| `obstacles/posts` | a field of slim posts to weave through |
| `platforms/turntable` | a round platform that turns; what is put under it as a child turns with it |
| `platforms/roller` | a drum turning under the ball, to steer against |
| `platforms/balance_plate` | a round grille that leans whichever way the ball goes |
| `platforms/drop_plate` | tiles that fall apart a moment after the ball is on them, and come back |
| `rails/chute` | a half-pipe along a curve, half a tube's cage |
| `platforms/slab`, Surface | Grating or Slats, instead of plates or glass |

## Where things are

| | |
| --- | --- |
| `pieces/` | the pieces, by kind: `obstacles/` are in the way, `interactables/` are for using, `machines/` run on light, `launchers/`, `loose/` and `rails/` come from the original; `made.gd` is how each builds itself from its settings |
| `level/` | `Level`, the root of a level for the ball, `Room` of one on foot, and the catalog's resources |
| `levels/` | the levels, their pictures and the catalog |
| `ball/` | the ball and `feel.tres`, its dials |
| `hero/` | the one on foot: `hero.gd` is what it does, `figure.gd` what it looks like and how it moves, `echo` what it leaves, `moves.tres` its dials |
| `play/`, `menu/` | playing a level, `play.tscn` with the ball and `walk.tscn` on foot; the title and level select |
| `ui/` | the theme, the smoked glass, the options |
| `globals/` | `Game` goes from screen to screen, `Settings` remembers choices and best times (`user://oxare.cfg`) |
| `styles/`, `world/` | the look ([styles.md](styles.md)), and the sky, sea, sun and rain it dresses |
| `art/` | materials and shaders |
| `geometry/` | outlines, sweeps and meshes in code, nothing in it knows about the game |
| `addons/level_tools/` | the size handles and the Tools menu entries |
| `tools/`, `tests/` | the importer and the picture taker; the checks. Neither goes into a build |

**A new piece** is a scene with a `@tool` script. It draws and collides from its settings in `_build()`, calls `Made.again(self)` from each setter, and hands everything it makes to `Made`, so none of it is saved into levels. `Model.shared()` keeps one mesh for all pieces set up alike. Paint it with `Paint`'s materials only, and build it so its shape says what it does ([styles.md](styles.md)).

## Physics

Jolt at 120 steps a second, drawn in between by Godot's physics interpolation. Given the same 5 seconds of input the ball ends within 0.01 to 0.12 units of where the web version puts it, on every level but the two where it goes over an edge in that time, as edges are finer here.

- **Friction and bounce**: the web version's engine averages a pair's values; Godot takes the lower friction and adds the bounces. The ball has friction 1, so every other body is given `(1 + friction) / 2`, and half its bounce.
- **The floor is one body.** A level welds its still, level platforms into one mesh as it opens (`FloorMesh`), because separate ones make the ball hop at every seam. Edges only weld where their corners meet, hence the half-unit grid. [platforms.md](platforms.md) has how floors and seams work. An open edge is finer here than in the web version: rounded over 0.16, dropping 0.12 (`Platform.LIP`, `LIP_DROP`), while a seam stays 0.45 wide, or the ball would hop on it.
- **The ball steps last** (`process_physics_priority`), so what pieces did to it this step counts at once.
- **What rides a mover** is its child, and the mover carries it with a tween in the physics step.
- **Layers** are named in the project settings and in `Layers`.

## Graphics

Forward+, with four levels of quality in the options (`world/quality.gd`): resolution scale, antialiasing, shadows, ambient occlusion, reflections, cloud and mist detail and how much weather there is. A graphics card of its own starts on High, anything else on Medium, a phone on Low. Options > Performance stats shows what a frame costs.

## Checks

```
godot --headless --path godot --fixed-fps 120 --script res://tests/run.gd
```

They play every level's start, solve every room with a bot on foot (`tests/walks.gd`) and roll one through the ball's first set (`tests/routes.gd`), run each piece's physics, measure that the ball stands out, and go through the screens from title to finish. A script error anywhere fails them too. After `--`, `part=1/4` runs a quarter, so four can run at once, and `only=tube` the cases whose name contains "tube". A fresh clone or a new `class_name` needs the import above first.

## Export

Project > Export, with presets for macOS, Windows and Linux (install the export templates when it asks). Builds land in `godot/build/`, which git ignores. The macOS preset signs ad hoc only: to give the build to other people it needs your own signing identity.
