# The look

One look for the whole game: rain over plain metal, at blue twilight. It is kept in one file, a resource of the type `Style` (`styles/style.gd`) with every colour, light and weather setting in it, each with a tooltip in the inspector. Turning one while a level is open in the editor shows at once.

The one in use is `styles/twilight.tres`, still an experiment. `styles/rain.tres` is the same in grey, without the blue: to go back, name it in `world/world.gd`.

## Pieces

Every piece is built from one stock, so that all of them look like one set: thin white metal bars an even step apart, held by black ones, open enough to see through, with one line of light. What stands or hangs against the sky, tubes, columns, struts and arches, has it the other way round, dark bars through white hoops, or it would fade. No colour, and nothing painted on: no stripes, arrows or marked corners. No solid lumps either.

What a piece does is told by how it is built, so a new one needs the right build:

| Built as | Means | Pieces |
| --- | --- | --- |
| Bars on a black foot | it stays put | barrier, blockade, pillar, column, posts |
| A cage with a core of light hanging in it | it is loose, the ball can push it | crate, cube, barrel, stool |
| A coil spring | it hits back | bumper, bean, pendulum |
| Light running along it | it sends the ball that way | kicker, jump pad, booster, treadmill |
| Slats between two black rails | it swings or tips | planks, boards, seesaw, bridge |
| A cage or a row of bars to roll along | it carries the ball | tube, half-pipe, rails |
| A lit slot in the deck | what stands on it slides along it | stool, sliding kicker |

A platform is two thin plates, one over the other, with a black core set back between them and a line of light round that.

The ball is polished metal, the brightest thing in view, with a black band and a line of light round it so its roll can be read. A check measures that it stands out from the deck.

## Drawing a piece

`Machined` (`pieces/machined.gd`) is the stock: how thick a bar is and how far it is to the next, and the shapes made of them: a barrier, a square of blades, a cage with light in it, rods round in a ring, a coil, a spoked wheel, a round grille, slats, stacked plates, a strut. Use those before drawing something new. Paint with the materials in `art/paint.gd` only.

`metal.gdshader` is brushed metal in any of the tones, black, iron, grey and white, `light.gdshader` a steady line of light and `run.gdshader` one with a pulse running along it. Under an even sky metal has nothing to mirror and looks like paint, so `studio()` in `style.gdshaderinc` lets the ball and the white bars mirror a light sky overhead and a bright skyline that are not there.

## How it works

`Style.paint()` sets one palette for every shader at once (`style_*` under `[shader_globals]` in `project.godot`, declared in `art/shaders/style.gdshaderinc`), so no material holds a colour of its own. `Surroundings.wear()` (`world/world.gd`) does the sky, sea, light and rain. Godot does not convert global shader colours to linear light, so `paint()` does.
