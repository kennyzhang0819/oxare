# Styles

A style is how a level looks: the colours of its platforms, pieces, lights and ball, and the sky, sun, sea, haze and
weather round it. Each is one file in `styles/`, of the resource `Style` (`styles/style.gd`), and every value in it has a
tooltip in the inspector. Changing one while a scene is open shows at once.

- **Platforms**: the tiled deck, the rounded rim, the dark band along the side walls, and the pattern: how big the tiles
  are, how much they differ, whether there are gaps between them and whether those glow.
- **Pieces**: four neutrals from `body` (light) to `dark`. Every piece is painted in these and nothing else, so a style
  can't leave one looking out of place.
- **Lights**: four colours that mean something. `light` stays put, `loose` moves or can be shoved, `launch` throws the
  ball on purpose, `danger` pulls it or knocks it about. Keep the four easy to tell apart.
- **Sky, Sun, Air, Sea, Weather**: the world. `haze` is what distance fades to and where the sea meets the sky.

## Making one

Duplicate a file in `styles/`, rename it and change its `title`. Things worth checking:

- The ball against the deck and against the sky, in sun and in shade. `ball_outline` lights its edge in a dark world.
- A crate, a bumper and a kicker side by side: loose, danger and launch must not be mistaken for one another.
- Platforms far off: with too much haze the way ahead can't be read.

## How it works

`Style.paint()` sets one palette for every shader at once (`style_*` under `[shader_globals]` in `project.godot`,
declared in `art/shaders/style.gdshaderinc`), so no material holds a colour of its own and nothing is rebuilt.
`Surroundings.wear()` (`world/world.gd`) does the rest. Godot does not convert global shader colours to linear light, so
`paint()` does. What can't read the palette on the GPU, such as a decal, joins the group `styled` and is told by
`restyle()`.

The pictures in `art/textures/` are drawn in four greys, which stand for the four neutrals; where a picture's `_glow`
twin is lit, it takes one of the four light colours.
