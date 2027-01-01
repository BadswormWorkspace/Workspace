class_name Reaction
extends Resource

## The numbers of an explosion, as data: how far it reaches, how hard it hits
## and how fast it throws. Explosion is the rule that reads them.

## How far it reaches from its centre, in metres.
@export var blast_radius := 6.0
## The damage a cube takes at the centre.
@export var blast_damage := 45.0
## The speed it gives a loose body at the centre, in metres per second.
@export var blast_push := 8.0
