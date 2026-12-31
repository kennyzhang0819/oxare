# The look

A look is one file, a resource of the type `Style` (`styles/style.gd`) with every colour, light and weather setting in it, each with a tooltip in the inspector. Turning one while a level is open in the editor shows at once. `Level.look()` says which one a level is seen in.

- **Dusk** (`styles/dusk.tres`) is the game's: rooms on an endless plane of still water that mirrors a light blue sky going pink, pale stone, and far off in the haze arches, columns and one great ring (`world/far.gd`). Clouds heap up along the horizon (*Banks*), low cloud lies on the water (*Mist*), thin round the feet and closing up far off, and specks of light drift in the air (*Motes*). Calm, a little sad.
- **Rain** (`styles/rain.tres`) is what the ball's levels hang in: grey, rain over plain metal.

## The hero

`hero/figure.gd` builds it from simple shapes and moves it by hand every frame, from how fast it goes and whether it stands on something: black hair over one eye with one pink lock, a dark coat, a pink scarf in the wind, a halo. The scarf is posed by bones. Never make its mesh afresh every frame: the renderer then prepares it anew each time, which cost 180 ms a frame. Its echo is the same figure in light (`hero/echo.gdshader`).

## Colours mean something

In a room everything is stone, water and sky but for this: what belongs to one circuit has one of the four colours, rose, gold, aqua or violet (*Hue*, `Paint.Hue`), dull until it has light and bright when it does. Stars are gold, and glint: facets that flash as they turn, a glare with fine rays (`flare.gdshader`) and small glints round them. They leave no mark on the floor. Where a level starts is a small white star lying on it. Nothing is coloured only to look nice.

## Dark is in your way, lit is yours

The one rule a player has to learn, so every piece keeps to it:

This holds for the pieces of both looks, rooms and the ball's levels.

- **Obstacles** are dark metal and have no light anywhere. They stand, sweep, rise or swing in the way: barrier, blockade, posts, pillar, column, block, sweeper (`spinner`), press (`piston`), pendulum, turnstile, capsule (`bean`), the weight on a chain (`gate`), and the `fence`. A check fails one that has anything but dark metal on it.
- **Interactables** are white metal with light in them. The ball collects them, presses them, pushes them, or is thrown by them: star, plate, cell, winch, speed pad (`booster`), ramp (`kicker`), jump pad, bumper, magnet.
- **Machines** run on light, and are dark or in pieces until they have it: shutter, span, rig, crane.

What is not lit yet, but could be, breathes faintly. Platforms are neither: plain metal, with no light in them.

What the ball touches answers in the same moment. A star is gone and its sparks fly on the one step; only what follows takes time.

All of them are built from one stock, so that they look like one set: thin bars an even step apart, open enough to see through. No colour, and nothing painted on: no stripes, arrows or marked corners.

| Built as | Means |
| --- | --- |
| A black foot | it stays put |
| A cage with a core of light hanging in it | it is loose, the ball can push it |
| A coil spring | it throws the ball back |
| Light running along it, bent to a point | it sends the ball that way |
| Slats between two black rails | it swings, tips, or is a bridge |

A platform is two thin plates, one over the other, with a black core set back between them.

The ball is polished metal, the brightest thing in view, with a black band and a line of light round it so its roll can be read. A check measures that it stands out from the deck.

## Drawing a piece

`Machined` (`pieces/machined.gd`) is the stock: how thick a bar is and how far it is to the next, and the shapes made of them: a barrier, a square of blades, a cage with light in it, rods round in a ring, a coil, a spoked wheel, a round grille, slats, stacked plates, a strut. Use those before drawing something new. Paint with the materials in `art/paint.gd` only: `BLACK` and `IRON` for obstacles, `WHITE` with `LIGHT` or `POWER` for the rest.

`metal.gdshader` is brushed metal in any of the tones, black, iron, grey and white. `light.gdshader` is a steady line of light, `run.gdshader` one with a pulse running along it, and `power.gdshader` one that is lit as far as its `reach`: `UV.x` says how far along each part is (`Machined.measured()`), so a plate's frame, a dial or a wire fills up by turning one number. Under an even sky metal has nothing to mirror and looks like paint, so `studio()` in `style.gdshaderinc` lets the ball and the white bars mirror a light sky overhead and a bright skyline that are not there.

## How it works

`Style.paint()` sets one palette for every shader at once (`style_*` under `[shader_globals]` in `project.godot`, declared in `art/shaders/style.gdshaderinc`), so no material holds a colour of its own. `Surroundings.wear()` (`world/world.gd`) does the sky, sea, light, low cloud and rain. The low cloud (`world/mist.gdshader`) is one sheet over the whole view that marches each pixel's ray through the layer; *Mist* on a style says how much, and it only shows with a *Plane*. Godot does not convert global shader colours to linear light, so `paint()` does.
