class_name Palette
# Every colour a level is drawn in; docs/colors.md shows them. The level is drawn in the few colours just below and
# nothing else: each piece's group only says which of them it wears.

const WHITE := Color("e9eef3")
# Reserved: only the goal disc, the platforms' side strip and the magnet.
const BLACK := Color("343b43")
const LIGHT_GREY := Color("b4bdc5")
const DARK_GREY := Color("5f6975")
# Accent strips and glows.
const CYAN := Color("2fe6ff")
const GREEN := Color("3fe87a")
const ORANGE := Color("ff7a2e")
const RED := Color("ff2b2b")
const DARK_RED := Color("6e2630")
const TUBE_GLASS := Color("5ad2e6")

# Floor tiles: the white in TILE_SHADES fixed shades, each a step darker; every tile takes one.
const TILE_SHADES := 5
const TILE_STEP := 0.012

const PROPS := {"white": WHITE, "grey": DARK_GREY, "tread": DARK_GREY, "hinge": DARK_GREY, "cyan": CYAN, "green": GREEN}
# Supports, columns and gates take the pillar's colours.
const PILLAR := {"white": WHITE, "slate": DARK_GREY, "pale": LIGHT_GREY}
const PLATFORM := {"tile": WHITE, "lip": WHITE, "lip_line": LIGHT_GREY, "recess": BLACK, "rim": WHITE, "border": LIGHT_GREY, "block": DARK_GREY, "plank": LIGHT_GREY, "glass": TUBE_GLASS}
# The circuit board every obstacle carries (barrier, kicker back, stool, bumper, magnet, barrel, gate).
const BOARD := {"edge": DARK_GREY, "board": DARK_GREY, "trace": LIGHT_GREY, "pad": WHITE, "hole": DARK_GREY, "chip": LIGHT_GREY, "chip_top": LIGHT_GREY}
const BLOCKADE := {"plate": LIGHT_GREY}
const BARRIER := {"grille": LIGHT_GREY, "louvre": DARK_GREY}
const START_PAD := {"top": WHITE, "side": WHITE, "centre": LIGHT_GREY, "centre_dark": LIGHT_GREY, "centre_light": WHITE, "groove": DARK_GREY}
const CRATE := {"body": WHITE, "cross": DARK_GREY, "screen": LIGHT_GREY, "shine": WHITE, "light": GREEN}
const STOOL := {"screen": DARK_GREY}
const GOAL := {"disc": BLACK, "spokes": LIGHT_GREY, "hub": LIGHT_GREY}
const BUMPER := {"rubber": RED}
const MAGNET := {"glow": RED, "lower": DARK_RED, "groove": BLACK, "upper": BLACK}
const KICKER := {"light": ORANGE, "slide_tread": DARK_GREY}
const TUBE := {"glass": TUBE_GLASS}
const RAILS := {"rail": WHITE, "stripe": CYAN}
# The cube, on its own and hanging from a gate.
const CUBE := {"body": DARK_GREY, "plate": LIGHT_GREY, "top": WHITE, "glow": GREEN}
const TREADMILL := {"rod": LIGHT_GREY, "groove": DARK_GREY, "arrow": ORANGE, "bed": DARK_GREY}
const BEAN := {"cap": LIGHT_GREY, "stripe": RED, "band": WHITE, "body": DARK_GREY, "dot": WHITE}

# Effects, not pieces, keep their own colours: the jump pad's rising squares, the magnet's aura and the ball.
# (The goal's beam, the sky and the sea are coloured in their own shaders.)
const JUMP_HOLO := Color("f0c45a")
const MAGNET_AURA := Color("ff2828")
const BALL := {"light": Color("5592f2"), "mid": Color("417ee8"), "dark": Color("326bd2"), "bevel": Color("86b4fa"), "groove": Color("143584"), "dash": Color("2fd9f2")}
const SPINNER := Color("ff8a3d")


# The colour scaled by k (below 1 darker), for shades of one colour.
static func shade(c: Color, k: float) -> Color:
	return Color8(clampi(roundi(c.r8 * k), 0, 255), clampi(roundi(c.g8 * k), 0, 255), clampi(roundi(c.b8 * k), 0, 255))
