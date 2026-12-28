"""Build the approved W09, W37 and six-cell W17 review scenes and neutral GLBs."""

import math
import sys
from itertools import product
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_vehicle_trials as trials


HERE = trials.HERE
OUTPUT = HERE / 'review-pass'
SOURCE = 'Weapon_Model_Review.blend'
BENCH = 'Weapon review fit bench'
CODES = ('W09', 'W37', 'W17')
weapons, kit, shape = trials.weapons, trials.kit, trials.shape
DETAIL, GROUP, PORT, TUBE, b = trials.DETAIL, trials.GROUP, trials.PORT, trials.TUBE, trials.b


def muzzle(root):
    """Make an octagonal visual frame around a single recessed face."""
    def profile(width, height, corner, z):
        x, y = width / 2, height / 2
        return [
            (-x + corner, -y, z), (x - corner, -y, z), (x, -y + corner, z),
            (x, y - corner, z), (x - corner, y, z), (-x + corner, y, z),
            (-x, y - corner, z), (-x, -y + corner, z),
        ]

    vertices = (
        profile(.50, .33, .061, -.52) + profile(.47, .30, .055, -.645)
        + profile(.329, .19, .032, -.645) + profile(.31, .178, .03, -.505)
    )
    faces = [
        (start + i, start + (i + 1) % 8, (start + 8) % 32 + (i + 1) % 8,
         (start + 8) % 32 + i)
        for start in range(0, 32, 8) for i in range(8)
    ]
    shape.mesh('W09 octagonal muzzle rim', vertices, faces, root, 'steel')
    DETAIL('W09 recessed face', (0, 0, -.502), (.343, .206, .029), root, 'inset', bevel=.008)


def impact_cannon():
    root = weapons.root_with_input('W09', 'Impact_Cannon')
    DETAIL('W09 receiver', (0, 0, -.317), (.382, .267, .453), root, 'payload', bevel=.027)
    DETAIL('W09 nose collar', (0, 0, -.497), (.452, .294, .055), root, 'fixed', bevel=.022)
    muzzle(root)
    for sign in (-1, 1):
        DETAIL('W09 orange cheek', (sign * .19, 0, -.346), (.064, .228, .212), root, 'moving', bevel=.021)
        DETAIL('W09 cheek recess', (sign * .222, -.026, -.319), (.012, .060, .077), root, 'fixed', bevel=.006)
        for y in (-.119, .119):
            weapons.fastener('W09 rim bolt', (sign * .171, y, -.646), root, radius=.010)
    DETAIL('W09 top strap', (0, .143, -.339), (.246, .041, .154), root, 'fixed', bevel=.013)
    DETAIL('W09 rear grip', (0, .153, -.231), (.116, .044, .103), root, 'steel', bevel=.013)
    return root


def door_shield():
    bpy.ops.import_scene.gltf(filepath=str(trials.MODELS.parent / 'alternate-concepts/W37.glb'))
    root = next(obj for obj in bpy.context.selected_objects if obj.get('module_id') == 'W37')
    # Keep the reclaimed door meshes and reinforce the rear next to the keyed input.
    DETAIL('W37 rear frame left', (-.147, -.035, -.122), (.043, .297, .050), root, 'fixed', bevel=.008)
    DETAIL('W37 rear frame right', (.147, -.035, -.122), (.043, .297, .050), root, 'fixed', bevel=.008)
    for x, y in product((-.147, .147), (-.141, .069)):
        weapons.fastener('W37 rear frame bolt', (x, y, -.094), root, (0, 0, 1))
    return root


def six_cell_pod():
    root = weapons.w17(compact=True)
    root['face_columns'], root['face_rows'] = 3, 2
    return root


BUILDERS = {'W09': impact_cannon, 'W37': door_shield, 'W17': six_cell_pod}


def fit_bench(scene):
    scene.name = BENCH
    scene.unit_settings.system = 'METRIC'
    weapons.materials()
    for index, (code, build) in enumerate(BUILDERS.items()):
        root = build()
        weapons.attach_collection(root)
        kit.export_selection(root, OUTPUT / (code + '.glb'))
        point = ((index - 1) * 1.06, .48, 0)
        root.location = b(point)
        weapons.test_stand(code, point)


def install(builder, owner, point, stem):
    host = PORT(stem + '_output', point, (0, 0, -1), (0, 1, 0), owner)
    root = builder()
    shape.coupling(stem, host, {'id': root['module_id'] + '_rear_input'}, owner)
    root.parent = owner
    root.location = b((point[0], point[1], point[2] - .04))
    return root, trials.find(bpy.context.scene, host['id'])


def register(scene, hull, mount, root, host, connector):
    scene['hull'], scene['mount'], scene['payload'], scene['host'] = (
        hull.name, mount.name, root.name, host.name
    )
    scene['connector'] = connector


def recoil_battery():
    scene = trials.trial('V04 Recoil Battery', 'W09', 'T05 tracked chassis proxy',
                         fixture=str(trials.MODELS.parent.parent / 'carriage-blockouts/models/C09.blend'))
    carriage = trials.find(scene, 'C09')
    bracket = trials.find(scene, 'J03_bracket')
    host = trials.find(scene, 'J03_output')
    dummy = trials.find(scene, 'W09_frame')
    for obj in [*dummy.children_recursive, dummy]:
        bpy.data.objects.remove(obj, do_unlink=True)

    vehicle = GROUP('T05 Recoil Battery proxy')
    deck = trials.tracked_proxy(vehicle, True)
    for obj in list(vehicle.children):
        if obj.name.startswith(('empty_deck_ring', 'ring_cover')):
            bpy.data.objects.remove(obj, do_unlink=True)
    hull = trials.collection(scene, 'T05 chassis proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])
    carriage.location = b((0, deck + .002, -.16))
    for sign in (-1, 1):
        DETAIL('T05 proposed forward mounting pad', (sign * .14, .06, -.31),
               (.15, .12, .25), carriage, 'fixed', bevel=.009)
    root = impact_cannon()
    root.parent = bracket
    root.location = host.location + b((0, 0, -.04))
    for frame, label in ((1, 'Neutral'), (31, 'Rear limit · 0.15 m'), (61, 'Rest')):
        scene.timeline_markers.new(label, frame=frame)
    register(scene, hull, carriage, root, host, 'A00_bracket_payload')
    shots = [
        ('V04-W09-neutral', 1, (2.65, 2.85, -4.4), (0, .87, -.08), 4.08),
        ('V04-W09-limit', 31, (2.55, 2.25, -2.35), (0, 1.24, -.10), 2.11),
    ]
    return scene, shots


def breacher():
    scene = trials.trial('V05 Breacher', 'W37', 'M06 loader and shoulder proxy')
    vehicle = GROUP('M06 loader proxy')
    trials.walker_proxy(vehicle, False)
    for obj in list(vehicle.children):
        if obj.name.startswith(('W37_door_envelope', 'W37_window_envelope')):
            bpy.data.objects.remove(obj, do_unlink=True)
    hull = trials.collection(scene, 'M06 chassis proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])

    shovel_mount = GROUP('J16 shovel elbow')
    shovel_mount.location = b((-.94, 1.14, -.33))
    TUBE('J16 shoulder hinge', (.055, 0, 0), (.265, 0, 0), .12, 0, shovel_mount, 'fixed')
    pitch = GROUP('J16 shovel pitch', shovel_mount)
    TUBE('J16 rotating elbow collar', (-.051, 0, 0), (.054, 0, 0), .085, 0, pitch, 'fixed')
    DETAIL('W32 forearm', (0, 0, -.1225), (.15, .16, .295), pitch, 'moving', bevel=.018)
    trials.install('W32', pitch, (0, 0, -.30), 'Review_W32_A00')
    trials.key_rotation(scene, pitch, 0, [(1, -16, 'Carry'), (25, 18, 'Shovel raised'),
                                         (55, -53, 'Shovel low'), (79, -16, 'Carry')])

    mount = GROUP('J15 door hinge')
    mount.location = b((.80, 1.21, -.47))
    fixed_leaf = DETAIL('J15 fixed leaf', (-.018, 0, .094), (.106, .12, .149),
                        mount, 'fixed', bevel=.01)
    TUBE('J15 fixed upper knuckle', (0, .057, 0), (0, .109, 0), .060, .025, mount, 'fixed')
    TUBE('J15 fixed lower knuckle', (0, -.109, 0), (0, -.057, 0), .060, .025, mount, 'fixed')
    TUBE('J15 hinge pin', (0, -.124, 0), (0, .124, 0), .021, 0, mount, 'steel')
    yaw = GROUP('J15 moving leaf', mount)
    TUBE('J15 moving middle knuckle', (0, -.054, 0), (0, .054, 0), .058, .026, yaw, 'moving')
    DETAIL('J15 moving shield bracket', (.105, -.017, -.009), (.21, .080, .075),
           yaw, 'fixed', bevel=.011)
    root, host = install(door_shield, yaw, (.200, -.020, -.060), 'Breacher_W37_A00')
    trials.key_rotation(scene, yaw, 2, [(1, 0, 'Shield neutral'), (25, 25, 'Shield open limit'),
                                       (55, 25, 'Shield limit · shovel low'), (79, 0, 'Shield neutral')])
    register(scene, hull, mount, root, host, 'Breacher_W37_A00')
    scene['fixed_seat'] = fixed_leaf.name
    shots = [
        ('V05-W37-neutral', 1, (2.30, 2.42, -4.2), (-.12, .93, -.24), 3.42),
        ('V05-W37-limit', 55, (.85, 1.88, -3.2), (0, .90, -.24), 2.99),
        ('V05-W37-hinge', 25, (2.9, 1.7, -1.7), (.88, 1.18, -.50), 1.28),
    ]
    return scene, shots


def watcher():
    scene = trials.trial('V06 Watcher', 'W17', 'M10 chassis and U10 sensor portal proxy')
    vehicle = GROUP('M10 and U10 portal proxy')
    trials.walker_proxy(vehicle, True)
    hull = trials.collection(scene, 'M10 chassis and sensor portal proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])
    mount = GROUP('J09 proposed rear plinth')
    mount.location = b((.62, .74, .50))
    DETAIL('Rear deck edge pad', (-.032, .024, 0), (.35, .046, .34), mount, 'armor')
    TUBE('J09 yaw plinth', (0, .046, 0), (0, .132, 0), .18, 0, mount, 'fixed')
    yaw = GROUP('J09 outward yaw', mount)
    TUBE('J09 yaw table', (0, .134, 0), (0, .196, 0), .153, 0, yaw, 'moving')
    DETAIL('Pod support', (0, .27, .078), (.22, .15, .15), yaw, 'fixed')
    root, host = install(six_cell_pod, yaw, (0, .35, 0), 'Watcher_W17_A00')
    trials.key_rotation(scene, yaw, 2, [(1, 0, 'Neutral'), (28, -30, 'Outward limit · 30°'), (55, 0, 'Neutral')])
    limit = yaw.constraints.new('LIMIT_ROTATION')
    limit.name, limit.owner_space = 'Approved review sweep', 'LOCAL'
    limit.use_limit_z, limit.min_z, limit.max_z = True, math.radians(-30), 0
    register(scene, hull, mount, root, host, 'Watcher_W17_A00')
    shots = [
        ('V06-W17-neutral', 1, (2.7, 2.7, -4.7), (0, .73, -.04), 3.40),
        ('V06-W17-limit', 28, (3.25, 2.40, -3.5), (0, .80, -.02), 3.34),
        ('V06-W17-face', 28, (2.75, 1.50, -3.20), (.76, 1.04, .20), .78),
    ]
    return scene, shots


def shield_shovel_contacts(scene, mount):
    shovel = trials.find(scene, 'J16 shovel elbow')
    pitch = trials.find(scene, 'J16 shovel pitch')
    yaw = trials.find(scene, 'J15 moving leaf')
    left = [obj for obj in shovel.children_recursive if obj.type == 'MESH']
    right = [obj for obj in mount.children_recursive if obj.type == 'MESH']
    contacts = []

    def sample(pose):
        depsgraph = bpy.context.evaluated_depsgraph_get()
        a = {obj.name: trials.baked_mesh(obj, depsgraph) for obj in left}
        b_meshes = {obj.name: trials.baked_mesh(obj, depsgraph) for obj in right}
        for first, second in product(a, b_meshes):
            if trials.contact(a[first], b_meshes[second]):
                contacts.append({'pose': pose, 'parts': [first, second]})

    for frame in range(scene.frame_start, scene.frame_end + 1):
        scene.frame_set(frame)
        sample(frame)

    controls = pitch, yaw
    animation = [control.animation_data for control in controls]
    original = [(data.action, data.action_slot) for data in animation]
    for data in animation:
        data.action = None
    for shovel_angle, shield_angle in product((-53, -16, 18), (0, 25)):
        pitch.rotation_euler.x = math.radians(shovel_angle)
        yaw.rotation_euler.z = math.radians(shield_angle)
        bpy.context.view_layer.update()
        sample({'shovel_deg': shovel_angle, 'shield_deg': shield_angle})
    for data, (action, slot) in zip(animation, original):
        data.action, data.action_slot = action, slot
    scene.frame_set(scene.frame_start)
    return contacts


def audit_scene(scene):
    bpy.context.window.scene = scene
    hull = bpy.data.collections[scene['hull']]
    mount, root, host = (scene.objects[scene[key]] for key in ('mount', 'payload', 'host'))
    code = root['module_id']
    intended = []
    probes = []
    if code == 'W37':
        intended.append((scene['fixed_seat'], trials.find(scene, 'shield_arm').name))
        yaw = trials.find(scene, 'J15 moving leaf')
        for frame, degrees in ((1, 0), (25, 25), (55, 25), (79, 0)):
            scene.frame_set(frame)
            assert abs(math.degrees(yaw.rotation_euler.z) - degrees) < 1e-4
    if code == 'W17':
        cells = [obj for obj in root.children if obj.name.startswith('capped_missile_cell')]
        centers = {(round(cell['tube_end'][0], 4), round(cell['tube_end'][1], 4)) for cell in cells}
        assert len(cells) == len(centers) == 6
        assert (len({x for x, _ in centers}), len({y for _, y in centers})) == (3, 2)
        for i, obj in enumerate(cells, start=1):
            x, y, _ = obj['tube_end']
            probes.append((f'cell {i}', (x, y, -.445), (0, 0, -1)))
        yaw = trials.find(scene, 'J09 outward yaw')
        expected = ((1, 0), (28, -30), (55, 0))
        for frame, degrees in expected:
            scene.frame_set(frame)
            actual = yaw.evaluated_get(bpy.context.evaluated_depsgraph_get())
            assert abs(math.degrees(actual.rotation_euler.z) - degrees) < 1e-4
    if code == 'W09':
        moving = trials.find(scene, 'moving_carriage')
        for frame, travel in ((1, 0), (31, .15), (61, 0)):
            scene.frame_set(frame)
            assert abs(moving.location.y + travel) < 1e-6
    result = trials.audit(scene, hull, mount, root, host, probes, intended)
    if code == 'W37':
        result['shield_yaw_range_deg'] = [0, 25]
        result['shield_shovel_corners'] = 6
        result['shield_shovel_contacts'] = shield_shovel_contacts(scene, mount)
        shovel_input = trials.find(scene, 'W32_rear_input')
        shovel_result = trials.audit(
            scene, hull, trials.find(scene, 'J16 shovel elbow'), shovel_input.parent,
            trials.find(scene, 'Review_W32_A00_output'), [],
            intended=[(trials.find(scene, 'J16 shoulder hinge').name,
                       trials.find(scene, 'shovel_upper_arm').name)],
            connector='Review_W32_A00',
        )
        result['companion_w32'] = shovel_result
        assert shovel_result['max_port_error_m'] < 2e-5 and not shovel_result['surface_contacts'], shovel_result
    if code == 'W17':
        result['face_cells'] = len(probes)
        result['yaw_range_deg'] = [-30, 0]
    print(f"{code}: {result['frames']} frames, {len(result['surface_contacts'])} contact pairs, "
          f"{len(result['modeled_path_obstructions'])} obstructed path/part pairs",
          flush=True)
    assert result['max_port_error_m'] < 2e-5, result
    assert not result['surface_contacts'], result
    assert not result['modeled_path_obstructions'], result
    assert not result.get('shield_shovel_contacts'), result
    return result


def main():
    OUTPUT.mkdir(exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    fit_bench(bpy.context.scene)
    scenes = [build() for build in (recoil_battery, breacher, watcher)]
    for scene, _ in scenes:
        audit_scene(scene)

    kit.EVIDENCE = OUTPUT
    for scene, shots in scenes:
        bpy.context.window.scene = scene
        # Render the neutral shot last so the source opens on a matching camera.
        kit.render_views(scene, shots[1:] + shots[:1])
        scene.frame_set(scene.frame_start)
        scene.render.filepath = '//'

    intro = bpy.data.texts.new('START HERE - Weapon model review')
    intro.write('SCRAP ARENA WEAPON MODEL REVIEW\n\n'
                'Choose V04, V05 or V06 in the scene selector. Each scene opens in its neutral pose.\n'
                'Use the timeline markers to compare neutral and limit poses at 30 fps.\n'
                'The fit bench contains all three neutral modules and their separate keyed test stands.\n'
                'The three chassis are named proxies. Mount fit is a geometric study.\n')
    opening, (neutral, *_) = scenes[0]
    _, _, eye, target, distance = neutral
    bpy.context.window.scene = opening
    direction = tuple(a - b for a, b in zip(target, eye))
    kit.stage_view(target, distance, direction=direction)
    kit.select(trials.find(opening, 'moving_carriage'))
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT / SOURCE))


if __name__ == '__main__':
    main()
