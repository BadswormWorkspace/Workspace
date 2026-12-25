class_name Debris
extends RigidBody3D

## Blocks that came off a robot. They keep their types so stage 5 can turn them
## into salvage.

var block_types: Array[BlockType] = []
