# Representative assembly contracts

Design review, 2026-12-27. Scope: **C01, C04, C09, C46 and C50**.

These five candidates now have proposed body ownership, port frames, motion
conventions and clearance checks. They are **parametric modeling requirements**,
not validated geometry or game implementation. Dimensions, loads and collision
results remain unset. A00 remains a proposal awaiting the owner's evaluation.

Follow-up: [C04 and C09 blockouts](carriage-blockout-review.md) now instantiate
two of these contracts with proposed dimensions, isolated rigid-clearance
checks and verified exports. The C46 [suspension blockout](suspension-blockout-review.md) verifies spring anchors and independent wheel rotation. The [C50 gimbal blockout](gimbal-blockout-review.md) verifies both axes and records the optical limit. The [C01 Scout mount blockout](vehicle-assembly-blockouts.md#c01--scout-mount) demonstrates the proposed yaw and elevation ranges.

## References inspected

- The selected [Normal](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-normal.png),
  [Scrap](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-scrap.png)
  and [Industrial](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-industrial.png)
  correction sheets.
- Selected [C01–C10](../../projects/scrap-arena/art/studies/module-catalog/review/combinations-01.png)
  and [C41–C50](../../projects/scrap-arena/art/studies/module-catalog/review/combinations-05.png)
  sheets; superseded images were excluded.
- [Mechanical review](module-mechanical-review.md), [assembly list](module-combinations.md)
  and [combinations.json](../../projects/scrap-arena/art/studies/module-catalog/review/combinations.json).

## What the selected drawings establish

| Candidate | Visible reading | Remaining modeling requirement |
| --- | --- | --- |
| C01 | J08 supports J16, which carries W01. | Show the bearing seams and all occupied ports. Avoid treating the weapon's exposed unused socket as its occupied structural attachment. |
| C04 | The bracket visibly sits on J22's traveling block. | Keep that entire bracket and W04 on the carriage; demonstrate travel past both fixed supports. |
| C09 | The bracket sits on a traveling block, but its rail appears transverse to the weapon in this view. J23's external return spring is not identifiable. | Explicitly align external carriage travel with the weapon's forward axis. Show separate fixed and moving spring anchors; the spring visible inside W09 does not establish J23's return mechanism. |
| C46 | A trailing arm, spring and independent wheel are present. | Show a continuous fixed structure from the arm pivot to the spring's upper anchor. The single view does not establish that path or its hidden connection. |
| C50 | The camera is nested inside two gimbal members above the gantry. | Identify the stationary base, outer yaw member and inner pitch cradle. A camera on the outer frame would lose one axis. |

## Shared frame and mating contract

Use a right-handed design frame: **+X right, +Y up, -Z forward**. Distances are
meters and angles are degrees in this document. The existing placement grid is
0.5 m, with 90-degree assembly orientation steps. Internal pivots and socket
depths are not forced onto that grid. Continuous joint motion is independent of
the placement steps.

Each rigid body has a local frame. Each port has one owner body, a local origin
`p`, outward unit normal `n`, and perpendicular unit reference `u`. Its transform
has columns `(u × n, u, n)` and translation `p`. The owner body's world transform
is applied exactly once. Rotation about a port's local +Z normal selects its
quarter-turn mounting orientation.

For host port A and guest port B, the proposed assembled relationship is:

```text
world_port_B = world_port_A * Tz(g) * Rz(k * 90 degrees) * Ry(180 degrees)
k in {0, 1, 2, 3}
```

Here `g` is the seating-face gap imposed by A00's central shoulder, **not an
assumed zero**. Face normals oppose. Solve the guest body transform from its
local port transform; do not align module origins instead of ports. A00 has no
free degree of freedom once both retainers are engaged.

Socket profile, insertion depth, shoulder thickness, key arrangement and
retention/tool-access envelopes remain unmeasured. Use one shared profile across
Scrap, Normal and Industrial. Validate all four mounting orientations after
those dimensions exist. A square silhouette alone does not establish that the
retention hardware fits in every orientation.

### Local port templates

The following are explicit **proposed modeling frames**, not measurements from
pixels. `h`, `d`, `a`, `b`, `L` and `g` are per-module dimensions to be measured or
chosen during blockout; they have no default values. Axis vectors are expressed
in the named owner body's frame at the neutral pose.

| Module / port | Owner and frame origin | Local p | Outward n | Reference u |
| --- | --- | --- | --- | --- |
| J08 input | Fixed base; input seating-face center | (0,0,0) | (0,0,+1) | (0,+1,0) |
| J08 output | Platter; yaw pivot | (0,h,0) | (0,+1,0) | (0,0,-1) |
| J16 input | Fixed housing; input seating-face center | (0,0,0) | (0,0,+1) | (0,+1,0) |
| J16 output | Moving arm; elevation pivot | (0,h,-d) | (0,0,-1) | (0,+1,0) |
| J22 input | Fixed guide; input seating-face center | (0,0,0) | (-1,0,0) | (0,+1,0) |
| J22 output | Carriage; carriage reference center | (0,h,0) | (0,+1,0) | (0,0,-1) |
| J23 input | Fixed guide; input seating-face center | (0,0,0) | (0,0,+1) | (0,+1,0) |
| J23 output | Carriage; carriage reference center | (0,h,0) | (0,+1,0) | (0,0,-1) |
| J03 input | Rigid bracket; input seating-face center | (0,0,0) | (0,-1,0) | (0,0,+1) |
| J03 output | Same rigid bracket | (0,h,-d) | (0,0,-1) | (0,+1,0) |
| W01 / W04 / W09 input | Fixed weapon frame; rear structural face | (0,0,0) | (0,0,+1) | (0,+1,0) |
| J25 input | Fixed suspension frame; input seating-face center | (0,0,0) | (-1,0,0) | (0,+1,0) |
| J25 output | Trailing arm; arm pivot | (+a,0,+L) | (+1,0,0) | (0,+1,0) |
| U24 input | Non-spinning carrier; inboard seating-face center | (0,0,0) | (-1,0,0) | (0,+1,0) |
| U10 inputs A / B | Rigid gantry; midpoint between lower port centers | (-b,0,0) / (+b,0,0) | (0,0,+1) | (0,+1,0) |
| U10 top output | Same rigid gantry | (0,h,0) | (0,+1,0) | (0,0,-1) |
| J29 input | Fixed base; lower seating-face center | (0,0,0) | (0,-1,0) | (0,0,+1) |
| J29 output | Inner pitch cradle; pitch pivot | (0,0,+d) | (0,0,-1) | (0,+1,0) |
| U30 input | Camera housing; rear structural face | (0,0,0) | (0,0,+1) | (0,+1,0) |

This proposal chooses J16's side output for C01, facing forward at neutral.
Its top socket remains unused in this case. W01's rear input mates with that
side output, preserving its neutral forward direction -Z. Model the occupied
rear mount and its support geometry explicitly instead of adding an unexplained
extra adapter. If that cannot fit, revise this proposal before accepting C01.

The pivot position in each fixed body, neutral carriage position, wheel bearing
center, spring anchors and the separation between J29's axes still need numeric
transforms in the blockout. Ports in this table alone do not place those joints.

## Five body and motion contracts

Rigid attachments below include the locked A00 connection. `Fixed` means fixed
relative to the module's input, not fixed to the world. The chassis can move.
Internal weapon action is outside this support-joint pass and needs its own
moving bodies and envelopes later.

### C01 — yaw and elevation

```text
Chassis --rigid--> J08.fixed --yaw--> J08.platter
        --rigid--> J16.fixed --pitch--> J16.arm --rigid--> W01.frame
```

The second line continues from J08.platter. Yaw axis is +Y in J08.fixed. Pitch
axis is +X in J16.fixed after mounting. At the final neutral pose W01 faces -Z;
positive pitch raises its aim. Moving J08 carries the complete J16 assembly;
moving J16 carries W01 but does not rotate J08's housing.

Proposed initial blockout range: yaw -135 to +135 degrees, elevation -10 to +60
degrees. These are review inputs, not approved gameplay limits. No continuous
yaw is assumed with ordinary cables. Check the combined yaw/pitch domain,
including the rear housing, elbow, chassis, couplings and service loops.

### C04 — transverse carriage

```text
Chassis --rigid--> J22.guide --slide--> J22.carriage
        --rigid--> J03 --rigid--> W04.frame
```

Travel axis is +X in the fixed guide and W04 faces -Z. Both rail-end supports
belong to J22.guide. J03 and W04 follow the carriage as one rigid payload group.
The original illustration's stand is only a fixture; the modeled chassis
attachment must use an occupied fixed input port.

Proposed total blockout travel: 0.50 m, centered at neutral (-0.25 to +0.25 m).
Guide length, bearing overlap and end-stop space must be chosen to support it.
Reserve the translated payload volume plus the disc exit sector and lid space.
Do not silently turn this carriage into a telescopic stage.

### C09 — longitudinal recoil carriage

```text
Chassis --rigid--> J23.guide --slide--> J23.carriage
        --rigid--> J03 --rigid--> W09.frame
J23.guide <---- spring / damper ----> J23.carriage
```

W09 faces -Z and positive recoil displacement is +Z, backward along its firing
axis. The entire bracket and weapon frame travel together. The external return
element reacts between the fixed guide and carriage. W09's visible internal
spring is not assigned that job. Do not mount both ends of a return element on
the same moving group.

Proposed external stroke: 0 to 0.15 m. Zero is the forward stop. Spring rate,
damping, preload and impulse remain unset. Reserve full rearward travel, front
exit space, both end stops and spring compression space. J03's vertical offset
creates a pitching moment on the guide; alignment of the travel direction alone
does not establish load capacity. Expose both return anchors in the next model
or sectional view. A corrected longitudinal arrangement may differ from C09's
selected image.

### C46 — trailing arm and independent wheel

```text
Chassis --rigid--> J25.fixed --hinge--> J25.arm
        --rigid--> U24.carrier --bearing spin--> U24.wheel
J25.fixed <---- spring / damper ----> J25.arm
```

Hinge axis is +X. The neutral arm runs backward along +Z from its pivot; with
this convention negative arm angle raises the wheel. The proposed right-side
output faces +X. Mirror placement explicitly for the left side instead of
assuming unchanged motor/limit signs. U24.carrier moves with the arm but does
not spin with the tire. Wheel spin is about its bearing's +X axis and is a
separate degree of freedom.

Proposed arm range: -15 to +15 degrees; wheel rotation is unbounded in this
kinematic case. Spring upper anchor belongs to J25.fixed, lower anchor to the
arm, with a continuous fixed bracket connecting the upper anchor to the pivot
support. The spring does not replace lateral guidance by the arm bearings.

Reserve the swept tire/arm volume against hull and bracket, spring compression
and extension, and the ground-contact region. The wheel center follows an arc,
not a vertical slider. Powered versus passive hub, steering, ride height,
spring tuning and tire deformation remain open.

### C50 — gantry and two-axis camera gimbal

```text
Chassis --rigid at two compatible mounts--> U10
        --rigid--> J29.base --yaw--> J29.outer --pitch--> J29.inner
        --rigid--> U30.camera
```

Yaw axis is +Y in J29.base. Pitch axis is +X in J29.outer and moves with yaw.
The camera is rigidly attached to the inner cradle only; its final neutral
view direction is -Z. Neither a top accessory socket nor the outer ring may
silently become the camera's attachment. Model both U10 lower mounts against
one compatible chassis structure; one mount must not be used to deform the
gantry into alignment with the other.

Proposed ranges: yaw -120 to +120 degrees and pitch -60 to +60 degrees. Do not
infer continuous rotation. Check the combined two-axis sweep, ring-to-camera
clearance, cables, gantry top and the camera's view cone. Sensor field of view
and axis offsets remain unset.

## Clearance, load and destruction acceptance

For each moving group, create a labeled solid envelope from the actual mesh or
conservative collision proxy. Sweep it over the complete allowed joint domain;
compound joints require combinations of angles, not one axis at a time.
Expand by a chosen clearance margin `c` once scale and tolerances are set.
Insertion, retainer-tool access, spring travel, lids and service loops need
separate reserved volumes. Intentional bearings, engaged couplings and tire
contact must be identified rather than treated as arbitrary collision failures.

Check endpoints, neutral pose and intermediate samples first. Those samples
can reveal failures but cannot prove a continuous collision-free sweep. Final
acceptance needs a swept-volume or conservatively bounded check against the
chosen geometry. Record any range reduced to avoid a collision.

Record payload mass, center of mass and inertia before evaluating motors,
bearing loads, response speed or recoil. Increasing payload distance must be
tested with those properties; no strength or speed is established here.

The attachment graph contains rigid couplings and surviving internal joint
links. Removing a failed link triggers connectivity back to the core. In these
single-path fixtures, loss of a joint link detaches its downstream group;
surviving rigid links within that group keep its parts together. An alternate
valid structural route can preserve attachment. A cable or decorative spring
does not create such a route. A brace bridging a moving seam may lock or
overconstrain it; accepting that linkage requires a separate motion definition.

## Review status and next executable pass

- Complete: selected-sheet inspection and proposed body/port/motion contracts.
- Open: owner evaluation of A00 and the proposed frame/range choices; numeric
  dimensions and pivot transforms; geometry, engagement and retention checks;
  continuous clearance, dynamics and engine verification.
- Deferred visual issues: telescopic distinctions in C11/C36/C41/C44/C49,
  reversed elbow ownership in C47 and the two-pad foot in C48.

C04 and C09 are available in Carriage bench. The [C46 clearance review](suspension-clearance-review.md)
identifies three original interference pairs and verifies separation of all 804
checked pairs in the revised blockout. Forces, retention and installed clearances
remain open. The C50 blockout clears the proposed angular travel and proves an
unobstructed local view from −34° to +60° of pitch over the full yaw range. The
C01 blockout passed its sampled surface and joint checks. Coordinate with the
**New game idea** chat before game integration.

## Initial document delivery verification

The editable Module review card passes its shared schema validator; all eight
images load. Its 50 combination IDs remain unique. All 26 local links across
this source, the published copy, the mechanical review and the combination
document resolve. The published document's five image links also return PNGs
successfully in browser preview.

Module review and Assembly mechanics were checked at 1440, 768 and 390 px in
light and dark themes. At narrow widths the navigation was collapsed to give
the document its reading space; the existing expanded sidebar consumes most
of a 390 px window. Wide tables scroll within the document. Full-size image
preview, 100% mode, an actual PNG download and closing the preview passed.
No browser console errors were observed. These are presentation checks only;
no 3D collision, load, suspension or recoil simulation was run.

C46 follow-up: [suspension blockout review](suspension-blockout-review.md) records the editable geometry, independent rotations and anchor verification.
