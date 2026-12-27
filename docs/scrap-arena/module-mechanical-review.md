# Scrap Arena module mechanical review

Visual review of the 21 catalog sheets, covering 105 module designs across Scrap, Normal and Industrial. The review identifies interface and motion ambiguities and supplies revised concept art for 14 modules plus one common coupling. The 50 assembly studies are candidates for the 3D assembly pass. Dimensions, hidden geometry, load ratings and collision sweeps remain open.

## Interface proposal for this revision

A00 is a proposed common double-ended square coupling insert, awaiting the owner's evaluation. It joins two matching female sockets. The insert has a central seating shoulder and a positive retention feature on both ends. It is assembly hardware, outside the numbered weapon, joint and utility inventories. This addresses the original catalog's repeated female-to-female interfaces at concept level. Keep the port profile identical across tiers, with 90-degree orientation steps on the existing 0.5 m placement grid. The grid pitch does not establish a socket dimension or load capacity.

In 3D, each port needs a local origin, outward normal, orientation reference, occupied state and owner rigid body. Face normals oppose at assembly. The insert engages both bores fully and the retention features remain reachable. A moving joint has a fixed input body and a moving output body. Payloads attach to output ports. Additional bracing must belong to the same rigid group or explicitly form a compatible linkage.

Treat the square port as a structural interface. Power, cooling and control routing need their own service connections. Continuous rotation needs a suitable rotary service path or a limited turn range. A cable shown in a still image does not establish unlimited rotation.

## Revised concepts

The correction sheets supersede the following cells of the original catalog. The originals remain useful as appearance history.

| ID | Observed ambiguity or mismatch | Revised drawing requirement |
|---|---|---|
| A00 | All ports appeared female, with no mating part | Male bridge insert between matching sockets, seating shoulder and retention |
| J05 | Round clevis holes did not match the square port family | Rigid fork with square outputs on both prongs |
| J08 | The top rotating platter had a circular hole and no square output | Centered square socket belonging to the platter |
| J09 | Pedestal chassis interface was unclear | Visible fixed base input and rotating head output |
| J11 | Outputs appeared attached to bearing supports | Fixed base input, output sockets on shaft ends, bearing separation |
| J16 | A second base ring implied an extra rotational axis | Fixed rectangular base and one elbow axis |
| J18 | Coil appearance did not explain hinge return torque | Torsion spring around pivot with an anchor on each member |
| J20 | Visible sockets were on rail end supports | Square output on moving carriage, separate fixed input |
| J22 | Traveling block lacked a standardized payload port | Carriage output with accessible mating face |
| J23 | Payload attachment and spring return path were ambiguous | Output on recoil carriage, spring reacting against fixed frame |
| U08 | A latch and telescopic appearance contradicted a rigid crossbar | Fixed reinforced member with central and end ports |
| U09 | Rack lacked clear deck payload sockets | Structural deck sockets with access above the rack |
| U10 | Gantry became a hoist with no top attachment | Rigid gantry with top payload sockets and two base mounts |
| U11 | Side outrigger was drawn as a ground stabilizer, overlapping U22 | Rigid gusseted side bracket with outboard output |
| U24 | A socket appeared to be part of the rotating wheel face | Stationary axle carrier with clear concentric bearing separation |

[Scrap correction sheet](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-scrap.png), [Normal correction sheet](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-normal.png), [Industrial correction sheet](../../projects/scrap-arena/art/studies/module-catalog/review/corrections-industrial.png).

## Remaining module dispositions

Every ID is covered below. A condition here is a requirement for the next 3D pass, rather than a claim of simulated validity.

| IDs | Visual disposition and assembly condition |
|---|---|
| W01–W10 | Structural rear mounts are usable as concepts. Keep projectile exits, lid openings and elevation envelopes clear. External joints carry the fixed weapon housing. |
| W11–W15 | Jaw, cutter, hammer, ram and claw require separate internal moving parts. Attach through their fixed frames; reserve the complete working envelope. |
| W16–W25 | Discharge, sweep, recoil and ground-contact directions differ. Orient the whole attachment before choosing its support joint. Energy effects are game behavior. |
| W26–W30 | Suspended ball and bell need a free swing envelope. Foam nozzle and repulsion face need a clear forward sector. |
| W31–W34 | Recognizable salvaged heads need structural backing at the module connection. Heavy or long heads require load review. |
| W35–W36 | Engine flail needs clearance around its chain path. Timber ram needs an axial structural support path. |
| W37–W38 | Door and dish skins need backing frames at their attachment. Their source object shape alone does not establish impact strength. |
| W39–W45 | Check the complete blade, tine, hook, jaw or suspended basket envelope. Include loose-chain and debris motion where relevant. |
| J01–J04, J06–J07 | Fixed connector concepts. Exposed sockets require A00 and clear insertion space. |
| J10, J12–J15 | Port placement is plausible for the stated axis. Model actual separation at bearings and leaves. J13 outputs rotate together unless a separate mechanism is added. |
| J17, J19 | Passive hinge and ratchet need stops, freedom of movement and the intended lock/release behavior. |
| J21 | Telescopic output must belong to the extending stage. Check guide overlap and travel in 3D. |
| J24–J26 | Suspension is a constrained assembly. A spring/damper alone does not define lateral wheel guidance. Identify fixed and moving members. |
| J27 | Universal-joint concept needs supporting bearings; it is not a stand-alone load-bearing chassis articulation. |
| J28–J30 | Ball lock, gimbal and breakaway coupling need explicit limits, locking or separation behavior. Only the gimbal's inner moving member carries the aimed payload. |
| U01–U07 | Armor and beams need accessible structural rear/edge mounts. Hinged skirts and shields must not bridge their own moving seam. |
| U12–U18 | Counterweight, power, cooling and storage bodies are plausible exterior concepts. Check service access, ventilation and separate utility connections. |
| U19–U23 | Magnet, bin, winch, stabilizer and brush need clear work space. Respect tip, cable, ground-contact and rotating-brush envelopes. |
| U25–U26 | Attach to bogie fixed frame and foot ankle interface. Keep treads and ankle travel clear. |
| U27–U30 | Maintain sensor view, smoke outlet and lighting cone clearance. Existing built-in articulation must be included in the assembly graph. |

## Fifty assemblies

[Assembly list and images](module-combinations.md). The machine-readable source is [combinations.json](../../projects/scrap-arena/art/studies/module-catalog/review/combinations.json). The written component chain is authoritative when a generated illustration merges a bracket or hides a connection.

## Delivery checks

All six generation requests that had hit the temporary quota were recovered. Eight final sheets are registered in Scrap Arena's Module review tab. The gallery was checked at 1440, 768 and 390 px, including all eight image loads, full-size preview, an actual image download, closing the preview, and light/dark themes. The assembly source contains 50 unique IDs with valid catalog references, and the local document links resolve.

## Engine verification still required

The [representative assembly contracts](representative-assembly-contracts.md) define proposed body ownership, parametric port frames, initial motion ranges and clearance requirements for C01, C04, C09, C46 and C50. The 2026-12-27 follow-up also flags C09's apparently transverse rail and C46's unestablished fixed spring-support path. These requirements have not been implemented or mechanically validated.

The subsequent [C04/C09 blockout pass](carriage-blockout-review.md) implements two isolated kinematic studies with explicit dimensions, body ownership, ports and rigid swept-volume checks. It corrects C09's rail direction in the new blockout and exposes its external spring. The concept sheets remain unchanged; full mechanical and engine validation remain open.

For each selected assembly, verify socket transforms and engagement, travel endpoints and intermediate collision states, payload attachment to the moving body, load-dependent response, center-of-mass changes, service routing and detachment connectivity. Then exercise the assembly in the normal workshop and arena entry points. These checks require the eventual geometry and game integration.

Godot joints constrain relative motion between physics bodies. Hinge joints provide a rotational constraint; slider joints provide linear travel. More general constraints can lock or limit individual degrees of freedom. These are implementation references for the later prototype. [Joint3D](https://docs.godotengine.org/en/stable/classes/class_joint3d.html), [HingeJoint3D](https://docs.godotengine.org/en/4.8/classes/class_hingejoint3d.html), [SliderJoint3D](https://docs.godotengine.org/en/stable/classes/class_sliderjoint3d.html), [Generic6DOFJoint3D](https://docs.godotengine.org/en/stable/classes/class_generic6dofjoint3d.html).
