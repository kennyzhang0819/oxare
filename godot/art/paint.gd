class_name Paint
# What pieces are made of. Colours come from the game's Style, not from here (docs/styles.md).

# The colour of a circuit: what is lit together, or opens together, has the same.
enum Hue { LIGHT, ROSE, GOLD, AQUA, VIOLET }

const BLACK := preload("res://art/materials/black.tres")
const IRON := preload("res://art/materials/iron.tres")
const WHITE := preload("res://art/materials/white.tres")
const LIGHT := preload("res://art/materials/light.tres")
const RUN := preload("res://art/materials/run.tres")
const RUN_IN := preload("res://art/materials/run_in.tres")
const BOOST := preload("res://art/materials/boost.tres")
const POWER := preload("res://art/materials/power.tres")
const WIRE := preload("res://art/materials/wire.tres")
const STONE := preload("res://art/materials/stone.tres")
const CAP := preload("res://art/materials/cap.tres")
const VEIL := preload("res://art/materials/veil.tres")
const STAR := preload("res://art/materials/star.tres")
const FLARE := preload("res://art/materials/flare.tres")
const WAVE := preload("res://art/materials/wave.tres")
const RISING := preload("res://art/materials/rising.tres")
const HOVER := preload("res://art/materials/hover.tres")
const BEAM := preload("res://art/materials/beam.tres")
const DECK := preload("res://art/materials/deck.tres")
const DECK_GREY := preload("res://art/materials/deck_grey.tres")
const RIM := preload("res://art/materials/rim.tres")
const BELT := preload("res://art/materials/belt.tres")
const GLASS := preload("res://art/materials/glass.tres")

# Paint stands off a face in layers, three of them fitting in OFF, so nothing drawn on a prop reads as a ledge the ball
# would not feel.
const OFF := 0.005
const LAYER := OFF / 3.5
