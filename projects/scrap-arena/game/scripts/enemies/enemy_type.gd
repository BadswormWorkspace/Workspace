class_name EnemyType
extends Resource

## A kind of enemy, as data: a robot design with its own tint, how it moves and
## how it attacks. Every attack is announced by a telegraph, shown for
## telegraph_seconds before the first shot leaves. Damage and shot speed come
## from the weapon modules, as for the player.

enum Movement {
	KEEP_DISTANCE, ## Moves in or back to hold its range.
	CLOSE_IN, ## Moves in to its range and stays there.
}
enum Telegraph {
	LINE, ## A line from each weapon along its aim.
	GLOW, ## A glow growing at each muzzle.
}

@export var id: StringName
@export var display_name := ""
@export var design: RobotDesign
## Replaces the design's tint, to tell enemies from the player's robots.
@export var tint := Color(1, 1, 1)
## The enemy of the final wave: destroying it wins the run.
@export var leader := false

@export_group("Movement")
@export var movement: Movement = Movement.KEEP_DISTANCE
## Distance to the target it tries to hold, in metres.
@export var preferred_range := 15.0
## How far from that range it drifts before it moves.
@export var range_slack := 3.0
## Seconds between changes of the way it circles the target; 0 for no circling.
@export var strafe_seconds := 0.0
## Share of its top speed it moves at.
@export_range(0.0, 1.0) var speed_scale := 0.6
@export var moves_while_attacking := true

@export_group("Attack")
@export var telegraph: Telegraph = Telegraph.LINE
@export var telegraph_seconds := 1.0
## The last part of the telegraph, in which the aim stops following the target.
@export var lock_seconds := 0.3
## A burst fires this many rounds from each weapon, one after another; a spread
## fires this many shots from each weapon at once, fanned out.
@export var shots_per_weapon := 1
## Seconds between the rounds of a burst.
@export var shot_spacing := 0.12
## Width of the fan of a spread, in degrees; 0 for a burst.
@export var spread_degrees := 0.0
## Seconds from the last shot to the next telegraph.
@export var attack_cooldown := 3.0
## It attacks only a target nearer than this.
@export var max_attack_range := 40.0
## Colour of its telegraph, its shots and its marker on the screen.
@export var color := Color(1.0, 0.25, 0.3)
@export var line_width := 0.05
@export var projectile_radius := 0.12
