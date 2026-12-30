# The look

One look for the whole game: a grey, rainy sky over plain metal. It is kept in one file, `styles/rain.tres`, a resource of the type `Style` (`styles/style.gd`) with every colour, light and weather setting in it, each with a tooltip in the inspector. Turning one while a level is open in the editor shows at once.

## Pieces

Plain shapes in four metals, from dark to light: **black, iron, grey, white**. The world and the decks are grey, so pieces are mostly white and black. No colour, and nothing painted on: no stripes, arrows or marked corners. A piece is put together from thin plates, bars and hoops with dark gaps between them, dark below and lighter on top, and at most one line of light.

What a piece does is told by how it is built, so a new one needs the right build:

| Built as | Means | Pieces |
| --- | --- | --- |
| Round black rubber | it hits back | bumper, spinner, bean, pendulum |
| Light running along it | it sends the ball that way | kicker, jump pad, booster, treadmill |
| Open: a cage, slats, a stack | it is loose, the ball can move it | crate, cube, barrel, planks, boards, seesaw, turnstile, stool |
| A lit slot in the deck | what stands on it slides along it | stool, sliding kicker |
| Closed or bolted down | it stays put | blockade, barrier, pillar, column, block, posts |

A platform is two thin plates, one over the other, with a black core set back between them and a line of light round that.

The ball is the lightest thing in view, with a black band and a line of light round it so its roll can be read. A check measures that it stands out from the deck.

## Drawing a piece

Paint with the materials in `art/paint.gd` only. `Machined` (`pieces/machined.gd`) has what they share: a cage round a dark core, plates side by side, a slatted board, a blade cut from plate, a thin rod. `Surf` has the shapes.

`metal.gdshader` is brushed metal in any of the tones, `light.gdshader` a steady line of light and `run.gdshader` one with a pulse running along it.

## How it works

`Style.paint()` sets one palette for every shader at once (`style_*` under `[shader_globals]` in `project.godot`, declared in `art/shaders/style.gdshaderinc`), so no material holds a colour of its own. `Surroundings.wear()` (`world/world.gd`) does the sky, sea, light and rain. Godot does not convert global shader colours to linear light, so `paint()` does.
