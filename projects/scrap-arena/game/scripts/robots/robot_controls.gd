class_name RobotControls
extends RefCounted

## What drives a PlayerRobot in place of the player: set as its `controls`, it
## moves, aims and fires the robot, and the robot then reads neither the global
## Input nor the camera rig. The debug hangar's preview loop fills one in each
## tick; the editor's orbit camera reads the player's WASD from Input meanwhile.

## Where it is told to go, in the Input.get_vector(MOVE_LEFT, MOVE_RIGHT,
## MOVE_FORWARD, MOVE_BACK) convention: x is right, y is back, so (0, -1) is
## forward. It is relative to the robot's own heading. The robot reads it with
## its length limited to 1, as keys give at most: a diagonal (1, -1) goes no
## faster than W and D together.
var move := Vector2.ZERO
## Whether it fires: its weapons whose arc covers aim_point shoot, but only
## while it is aiming.
var fire := false
## The world point its weapons and its rotating joints turn towards.
var aim_point := Vector3.ZERO
## Whether it aims at aim_point (the player's mouse being captured, say).
var aiming := false
