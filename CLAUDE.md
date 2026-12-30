# Oxare

Ball-rolling sky puzzle game, in two versions: the Godot one in `godot/` (Godot 4.8, GDScript, Jolt), which is the one being developed, and the original web one in `src/` (TypeScript + Vite + Three.js + Rapier). Art is procedural geometry, no models or photos.

## Godot (`godot/`)

- docs/godot.md says how to run, check and export it, how levels are made and where things are; docs/styles.md what the look is.
- On every change run the checks: `godot --headless --path godot --fixed-fps 120 --script res://tests/run.gd` (`-- part=1/4` splits it; a fresh clone or a new `class_name` needs `godot --headless --path godot --import` first).
- Levels are scenes (`levels/`) of piece scenes (`pieces/`), edited in Godot's editor. Prefer Godot's own way: nodes, signals, resources, scenes and the inspector, before code that does it by hand.
- Pieces are `@tool` scripts that build themselves from exported settings in `_build()`. Everything generated goes through `Made`, or it is saved into the level.
- One look everywhere: rain at blue twilight, and minimalist black and white metal, no colour. Every piece is built from the one stock in `Machined` (thin bars an even step apart, see-through, one line of light) and painted with `Paint`'s materials only, with nothing drawn on it (no stripes, arrows or marked corners). How it is built says what it does: a black foot stays put, a cage with light in it can be pushed, a coil hits back, running light launches (docs/styles.md).
- Feel numbers are in `ball/feel.tres` (T while playing turns them live).
- The rules below on seams, units, feel, controls and comments hold for both versions.

## Web (`src/`)

- `npm run check` on every change: typecheck plus a headless Rapier run of every level in `src/levels/`.
- `src/level.ts` is the level schema and the single source of each piece's local-space parts (`pieceBoxes`, `pieceSectors`). `sim.ts` (physics) and `scene.ts` (rendering) both consume it; add a piece type there first and both sides follow.
- `sim.ts` must stay free of `three` and DOM so `scripts/check.ts` can run it in Node.
- The physics floor is ONE welded trimesh (`floor.ts`) with Rapier's internal-edge fix; separate cuboids per platform make the ball hop at every seam. Seams weld only where snapped vertices coincide, so keep piece edges on the 0.5 grid. An open edge of the floor carries the same quarter-round as the visuals, so it rounds away. Where two pieces meet, the floor's lip is only a faint cosine dip (`PLATFORM_SEAM_DROP`, 0.015) so the ball rolls through without losing speed, while the visuals keep the full groove; `check.ts` asserts the seam dip is real but tiny and that curves stay flat.
- Units: 1 on x/z is one placement-grid cell, 1 on y is one platform thickness and one height layer (docs/levels.md "Units"). Size new props in those.
- Feel tunables live in `src/tuning.ts` and are editable live in-game (`T`). The user judges feel by playing; do not "fix" the numbers without being asked.
- Controls are Aerox-style: steer input rotates the camera yaw, throttle pushes along the camera forward. Keep it that way.
- Modes (`menu.ts`, `game.ts`, `editor.ts`) own their DOM under `#overlay` and clear it in `dispose()`.
- Comments: only where a dev would otherwise break something; one short plain line. Explanations go in docs/ (levels.md: controls and level format; platforms.md: edge profile, holes, physics floor; level-design.md: what the classic levels do, prop placement and measured kicker and jump ranges), kept up to date.
