class_name PieceType
extends Resource

## A kind of building piece, such as a pillar, a floor or a wall. A piece's
## health and mass grow with its volume, so a tall pillar takes more shots and
## a wide floor crushes harder.

@export var id: StringName
@export var display_name := ""
@export var health_per_cubic_metre := 10.0
## Mass per cubic metre.
@export var density := 8.0
@export var color := Color(0.6, 0.6, 0.6)
## What the piece is made of in the district's cel-shaded look: &"asphalt",
## &"concrete", &"brick", &"steel" or &"glass". Empty in the M1 arena.
@export var surface: StringName
## The material its box is drawn with, one of data/materials/; null draws it
## in color, as the M1 arena does.
@export var material: Material
