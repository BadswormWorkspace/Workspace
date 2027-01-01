# Scrap Arena: the view in the arena

Issue #325, 2026-12-31, by lena, for the owner's requests. **Approved by the
owner**, 2027-01-01, in ilan's chat, as ilan reported it: "telecamera centrale
(#328= facciamola". Not built: the code is #326.

The owner, in lena's chat, 2026-12-31: "la telecamera e' come sulla spalla,
starebbe meglio centrale. e la possibilità di ruotare la telecamera senza
spostare la mira attuale. e la possibilità da giocare in prima persona". The
words are the owner's; how each one works below is lena's proposal.

## 1. The camera in the middle

Today the camera sits 1.8 m to the right (`shoulder_offset` in
`camera_rig.gd`), which keeps the robot left of the crosshair. In the middle,
the robot is under the crosshair: the camera's pivot is at the robot's top
(`arena.gd`, `_spawn_player`), so it has to stand higher than that.

- Offset 0.
- The pivot above the robot's top by a margin, 1 m as a first value, set on
  captures of every design the player can choose.
- **Passes when:** at the starting pitch, nothing of the player's robot is
  within 24 px of the crosshair, turret turned any way; the checks of the camera
  near walls stay green.

Looking steeply down, the robot covers the middle in any case; the aim already
passes through it.

## 2. Looking round without moving the aim

| | Proposal |
|---|---|
| Key | hold the right mouse button, free in a fight |
| While held | the mouse turns the view all round; the aim stays on the point it was on when the button went down |
| The point | a place in the world, not on an enemy: nothing locks on |
| The robot | drives as before: the keys keep meaning what they meant before the button. Weapons follow the point and fire |
| On screen | the crosshair is drawn where the point is, or as an arrow at the edge when it is out of view |
| Release | the view goes back behind the aim in 0.15 s |

For the build: `player_robot.gd` reads `camera_rig.yaw` both to move and to aim,
so the free view needs angles of its own and leaves that one alone. In the
workshop the right button keeps taking a part off.

**The arrow to the aim point** (a look added by lena after the approval): the
crosshair's small cross with an open chevron pointing outwards, white with a dark
edge, 32 px in from the edge of the screen. The threat arrows are filled
triangles on a ring round the middle, so the two differ in shape and place. It
never lies over the HUD's panel or top lines: there it slides along the edge.

**Passes when:** holding the button and turning half round, the aim point does
not move and the robot's heading with a key held does not change; releasing puts
the crosshair on the same point.

## First person: not in this design

It is #327, the game designer's. Notes for it, from lena: **V** to switch
between third and first person, the choice remembered; and to settle before
building:

- where the eye is on each machine (turret, cabin, head), and what of the own
  robot is hidden;
- what the player loses by not seeing the robot: damage, which the HUD then has
  to say, and what is behind, which the threat indicator has to cover;
- the specification says third person in the arenas (`README.md`): the game
  designer updates it, and the partner records it in `direction.md`.
