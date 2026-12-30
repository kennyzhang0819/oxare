# The Godot version

`godot/` is the whole game on Godot 4.8: menus, play mode, level editor and checks, in GDScript with no add-ons. It is a native port of the web version in `src/`, which still works and is unchanged.

## Run it

Install [Godot 4.8](https://godotengine.org/download) (the standard build), then open `godot/project.godot` and press Play. Or from the repo root:

```
godot --path godot --import   # once after cloning
godot --path godot
```

Opening the project in the editor does the import for you. Without it the scripts can't find each other.

Controls and the level editor work as in [levels.md](levels.md). What a native game adds: Quit on the home screen, and F11 or the Options switch for fullscreen. `Ctrl+Shift+S` on the menu opens the admin panel, with New level, Edit, Duplicate and the rest.

## What the two versions share

- **Levels**: `src/levels/*.json`. Run from the project folder, Godot reads and saves these same files, in the same format and layout, so a level saved in either version plays in both.
- **Menu pictures**: `public/thumbs/`. Saving a level takes its picture again.

An exported build carries its own copy of both, so it plays every level but can't save any.

Player settings and best times are kept in `user://oxare.cfg`, not shared with the browser.

## Export

In the editor: Project > Export, with presets for macOS, Windows and Linux (install the export templates when it asks). `addons/oxare_export` packs the levels and pictures into the build, and `check/` is left out. Builds land in `godot/build/`, which git ignores. The macOS preset signs ad hoc only: to give the build to other people it needs your own signing identity.

## Checks

```
godot --headless --path godot --fixed-fps 120 --script res://check/check.gd
```

It loads, draws and starts every level, runs each piece's physics (the same cases as `npm run check`), and tries every field and button of the editor. After `--`, `part=1/4` runs a quarter of it, so four can run at once, and `only=tube` runs the cases whose name contains "tube". It needs the same import first, and again after adding a script with a `class_name`.

## Where things are

| Web | Godot | |
| --- | --- | --- |
| `level.ts` | `src/level.gd` | the schema, and every piece's shape in local space, drawn and solid alike |
| `levels/index.ts`, dev server | `src/levels.gd` | reading and writing level files |
| `platform.ts`, `floor.ts`, `poly.ts`, `geometry.ts` | `src/platform.gd`, `floor.gd`, `poly.gd`, `geo.gd` | platform shapes and the welded floor ([platforms.md](platforms.md)) |
| `sim.ts` | `src/sim.gd` | the physics, with no nodes |
| `scene.ts`, `rails.ts` | `src/pieces.gd`, `shapes.gd`, `model.gd`, `stage.gd`, `scenery.gd`, `ball.gd` | what is drawn |
| `textures.ts`, `palette.ts` | `src/textures.gd`, `svg.gd`, `board.gd`, `mats.gd`, `palette.gd` | textures (drawn as SVG), materials, colours ([colors.md](colors.md)) |
| shaders in `scene.ts` | `shaders/` | sky, sea, beam, ball, glass |
| `game.ts`, `input.ts`, `stats.ts` | `src/play.gd`, `controls.gd`, `options.gd`, `stats.gd` | play mode |
| `menu.ts`, `loading.ts`, `thumbs.ts`, `style.css` | `src/menu.gd`, `loading.gd`, `thumbs.gd`, `ui.gd` | menus |
| `editor.ts` | `src/editor.gd`, `editor_panel.gd`, `editor_level.gd`, `orbit.gd`, `pick.gd` | the editor |
| `main.ts` | `src/main.gd`, `main.tscn` | switching between screens |

Adding a piece type: its fields and shape in `level.gd` (`PIECE_TYPES`, `new_piece`, `FIELDS`), its colliders in `sim.gd`, its look in `pieces.gd`, and its place and number fields in `editor_panel.gd`.

## Physics: matching the web version's feel

The web version runs on Rapier, this one on Godot's built-in Jolt at the same 120 steps a second. Given the same 5 seconds of input, the ball ends within 0.01 to 0.14 units of where Rapier puts it, on every level. `tuning.gd` holds the same dials with the same values.

What it takes, for anyone changing `sim.gd` or the physics settings in `project.godot`:

- **Friction and bounce.** Rapier averages a pair's values; Godot takes the lower friction and adds the bounces. The ball has friction 1, so every other body is given `(1 + friction) / 2`, and half its bounce.
- **Damping** is applied by the sim after each step, as Rapier does it. The engine's own is switched off.
- **Smooth floors.** Jolt feels any gap between triangles, so welded edges meet exactly and no vertex sits in the middle of a neighbour's edge. The `speculative_contact_distance` of 0.01 rolled over seams most like Rapier, of the values from 0.002 to 0.02.
- **Rounded shapes** are convex hulls with the rounding built into their points. Jolt's own margin shrinks on sharp edges.
- **Treadmills** carry the ball by their rods' surface speed, and by a sloped plate at each end of the opening, so it is not left stuck against the edge.
- **Order of a step.** The engine steps after `_physics_process`, so `Sim.tick()` first finishes the last step (`settle()`), then sets up the next. `_process` calls `settle()` again before drawing, which keeps the picture as fresh as the web version's.
- **Pausing** stops the level's physics space (`sim.paused`): not calling `tick()` is not enough.

## Look

Light strengths, colours and materials were set by comparing pictures of the same scenes in both versions. Known differences:

- Shadows are sharper near the camera, because they follow the view rather than covering the whole level at once.
- The ball's reflection has no shadows in it, so what it mirrors from under itself is dimmed in its shader instead.
- Godot mixes see-through colours as light adds up, the browser as the screen shows them. `Mats.over_pale` and the beam and sea shaders make up for it.
