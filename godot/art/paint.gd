class_name Paint
# What pieces are made of. Colours come from the game's Style, not from here (docs/styles.md). What a piece does shows in
# its marks: white corners can be shoved, running arrows launch, black and white stripes hit back.

const BLACK := preload("res://art/materials/black.tres")
const IRON := preload("res://art/materials/iron.tres")
const GREY := preload("res://art/materials/grey.tres")
const STEEL := preload("res://art/materials/steel.tres")
const WHITE := preload("res://art/materials/white.tres")
const CASE := preload("res://art/materials/case.tres")
const STRIPES_ROUND := preload("res://art/materials/stripes_round.tres")
const STRIPES_BAR := preload("res://art/materials/stripes_bar.tres")
const LIGHT := preload("res://art/materials/light.tres")
const ARROWS := preload("res://art/materials/arrows.tres")
const RISING := preload("res://art/materials/rising.tres")
const BEAM := preload("res://art/materials/beam.tres")
const DECK := preload("res://art/materials/deck.tres")
const DECK_IRON := preload("res://art/materials/deck_iron.tres")
const DECK_STEEL := preload("res://art/materials/deck_steel.tres")
const RIM := preload("res://art/materials/rim.tres")
const EDGE := preload("res://art/materials/edge.tres")
const BELT := preload("res://art/materials/belt.tres")
const GLASS := preload("res://art/materials/glass.tres")
const TUBE_GLASS := preload("res://art/materials/tube_glass.tres")

# Paint stands off a face in layers, three of them fitting in OFF, so nothing drawn on a prop reads as a ledge the ball
# would not feel.
const OFF := 0.005
const LAYER := OFF / 3.5
