# Oxare

Ball-rolling sky puzzle game, in two versions that play the same levels (`src/levels/`): the Godot one in `godot/` (Godot 4.8, GDScript, Jolt), and the original web one in `src/` (TypeScript + Vite + Three.js + Rapier). No image assets: levels are JSON, art is procedural geometry.

## Godot (`godot/`)

- docs/godot.md says how to run, check and export it, which file does what, and how the physics is matched to the web version's.
- On every change run the checks: `godot --headless --path godot --fixed-fps 120 --script res://check/check.gd` (`-- part=1/4` splits it; a fresh clone or a new `class_name` needs `godot --headless --path godot --import` first).
- `src/level.gd` is the schema and the single source of each piece's shape; `sim.gd` (physics) and `pieces.gd` (drawing) both build from it. `sim.gd` uses no nodes, so the checks can run it headless.
- Screens (`menu.gd`, `play.gd`, `editor.gd`) are nodes that own all they show; `main.gd` frees one before the next starts.
- Packed arrays are shared by reference: `duplicate()` one before changing it if anything else may hold it.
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
