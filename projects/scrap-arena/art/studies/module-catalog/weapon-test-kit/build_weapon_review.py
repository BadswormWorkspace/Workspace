"""Build the approved W09, W37 and six-cell W17 review scenes and neutral GLBs."""

import math
import sys
from itertools import product
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_vehicle_trials as trials
import weapon_review_art as art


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
        profile(.648, .392, .079, -.769) + profile(.617, .365, .071, -.903)
        + profile(.414, .238, .037, -.903) + profile(.386, .213, .033, -.747)
    )
    faces = [
        (start + i, start + (i + 1) % 8, (start + 8) % 32 + (i + 1) % 8,
         (start + 8) % 32 + i)
        for start in range(0, 32, 8) for i in range(8)
    ]
    rim = shape.mesh('W09 octagonal nose casting', vertices, faces, root, 'machined')
    bevel = rim.modifiers.new('Cast edge radius', 'BEVEL')
    bevel.width, bevel.segments = .006, 3
    rim.modifiers.new('Face normals', 'WEIGHTED_NORMAL')
    DETAIL('W09 dark recessed face', (0, 0, -.742), (.416, .243, .036), root, 'recess', bevel=.021)


def impact_cannon():
    root = weapons.root_with_input('W09', 'Impact_Cannon')
    art.socket_finish(root, 'W09')
    DETAIL('W09 sealed receiver casting', (0, .016, -.436), (.507, .349, .615),
           root, 'frame', bevel=.053)
    DETAIL('W09 shoulder transition', (0, .006, -.711), (.581, .35, .141), root, 'gunmetal', bevel=.030)
    DETAIL('W09 tapered rear port backing', (0, .013, -.177), (.332, .270, .128),
           root, 'gunmetal', bevel=.037)
    muzzle(root)
    for sign in (-1, 1):
        DETAIL('W09 painted side service casting', (sign * .25, .040, -.487), (.098, .268, .420),
               root, 'oxide', bevel=.028)
        DETAIL('W09 side relief', (sign * .300, .033, -.509), (.018, .112, .215),
               root, 'recess', bevel=.017)
        for z in (-.575, -.534, -.493, -.452):
            DETAIL('W09 side relief ribs', (sign * .311, .034, z), (.022, .078, .019),
                   root, 'gunmetal', bevel=.005)
        for y, z in product((-.056, .126), (-.641, -.335)):
            weapons.fastener('W09 casing bolt', (sign * .299, y, z), root,
                             (sign, 0, 0), .012, 'machined')
        for y in (-.144, .144):
            weapons.fastener('W09 nose flange bolt', (sign * .233, y, -.904), root,
                             radius=.014, finish='gunmetal')
        DETAIL('W09 underside wear rail', (sign * .188, -.164, -.478), (.087, .069, .370),
               root, 'machined', bevel=.014)
    DETAIL('W09 removable top cover', (0, .191, -.474), (.375, .073, .449),
           root, 'sand', bevel=.032)
    for z in (-.680, -.274):
        DETAIL('W09 cover retaining strap', (0, .217, z), (.359, .035, .066),
               root, 'gunmetal', bevel=.008)
    for x, z in product((-.130, .130), (-.642, -.301)):
        weapons.fastener('W09 top cover fastener', (x, .231, z), root,
                         (0, 1, 0), .014, 'machined')
    return root


def door_shield():
    bpy.ops.import_scene.gltf(filepath=str(trials.MODELS.parent / 'alternate-concepts/W37.glb'))
    root = next(obj for obj in bpy.context.selected_objects if obj.get('module_id') == 'W37')
    art.socket_finish(root, 'W37')
    for obj in root.children_recursive:
        if obj.type == 'MESH' and not obj.name.startswith('W37_'):
            for vertex in obj.data.vertices:
                vertex.co.x *= 1.14
                vertex.co.z *= 1.17
    art.match_finish(root, {'door_upper': 'oxide', 'door_lower': 'door_blue',
                            'open_window': 'oxide', 'window_grille': 'gunmetal',
                            'door_beltline': 'frame', 'door_panel_rivet': 'machined',
                            'retained_orange': 'oxide', 'salvaged_door_handle': 'machined',
                            'shield_backing': 'frame', 'shield_boss_crown': 'machined',
                            'shield_boss': 'gunmetal'})
    for sign in (-1, 1):
        x = sign*.174
        DETAIL('W37 back frame upright', (x, -.072, -.141), (.054, .386, .059),
               root, 'frame', bevel=.012)
        for y in (-.216, .071):
            weapons.fastener('W37 former door frame bolt', (x, y, -.109),
                             root, (0, 0, 1), .013, 'machined')
    DETAIL('W37 lower folded edge', (-.020, -.391, -.255), (.507, .044, .055),
           root, 'gunmetal', bevel=.015)
    DETAIL('W37 rear cross brace', (0, -.202, -.139), (.397, .057, .065),
           root, 'gunmetal', bevel=.013)
    return root


def six_cell_pod():
    root = weapons.w17(compact=True)
    art.socket_finish(root, 'W17')
    root['face_columns'], root['face_rows'] = 3, 2
    art.match_finish(root, {'bank_housing': 'frame', 'bank_front_frame': 'gunmetal',
                            'capped_missile_cell': 'machined', 'sealed_cell_face': 'recess',
                            'pod_back': 'frame', 'pod_outer_shield': 'oxide',
                            'pod_top_band': 'oxide', 'side_status': 'gunmetal'})
    for sign in (-1, 1):
        DETAIL('W17 rear side guard', (sign*.158, .009, -.159), (.063, .154, .082),
               root, 'gunmetal', bevel=.014)
        for height in (-.079, .079):
            weapons.fastener('W17 removable face fastener', (sign*.163, height, -.410),
                             root, radius=.010, finish='machined')
        for z in (-.309, -.227):
            weapons.fastener('W17 side cover screw', (sign*.211, .051, z),
                             root, (sign, 0, 0), .009, 'gunmetal')
    DETAIL('W17 receiver cover latch', (0, .121, -.201), (.108, .035, .044),
           root, 'gunmetal', bevel=.009)
    return root


BUILDERS = {'W09': impact_cannon, 'W37': door_shield, 'W17': six_cell_pod}


def fit_bench(scene, *, export):
    scene.name = BENCH
    scene.unit_settings.system = 'METRIC'
    weapons.materials()
    art.materials()
    for index, (code, build) in enumerate(BUILDERS.items()):
        root = build()
        weapons.attach_collection(root)
        if export:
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
    art.materials()
    carriage = trials.find(scene, 'C09')
    bracket = trials.find(scene, 'J03_bracket')
    host = trials.find(scene, 'J03_output')
    dummy = trials.find(scene, 'W09_frame')
    for obj in [*dummy.children_recursive, dummy]:
        bpy.data.objects.remove(obj, do_unlink=True)

    vehicle = GROUP('T05 Recoil Battery proxy')
    deck = trials.tracked_proxy(vehicle, True)
    art.tracked_chassis(vehicle)
    for obj in list(vehicle.children):
        if obj.name.startswith(('empty_deck_ring', 'ring_cover')):
            bpy.data.objects.remove(obj, do_unlink=True)
    hull = trials.collection(scene, 'T05 chassis proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])
    carriage.location = b((0, deck + .002, -.16))
    for sign in (-1, 1):
        DETAIL('T05 proposed forward mounting pad', (sign * .14, .06, -.31),
               (.15, .12, .25), carriage, 'frame', bevel=.009)
        DETAIL('J03 lower bracing cheek', (sign*.129, .778, .040), (.086, .124, .175),
               bracket, 'gunmetal', bevel=.018)
        weapons.fastener('J03 cheek retaining bolt', (sign*.173, .788, .049),
                         bracket, (sign, 0, 0), .017, 'machined')
    art.carriage_finish(carriage)
    root = impact_cannon()
    root.parent = bracket
    root.location = host.location + b((0, 0, -.04))
    for frame, label in ((1, 'Neutral'), (31, 'Rear limit · 0.15 m'), (61, 'Rest')):
        scene.timeline_markers.new(label, frame=frame)
    register(scene, hull, carriage, root, host, 'A00_bracket_payload')
    shots = [
        ('V04-W09-neutral', 1, (3.4, 2.65, -5.2), (0, .84, -.08), 4.48),
        ('V04-W09-limit', 31, (3.72, 2.36, -2.55), (0, 1.23, -.235), 2.46),
    ]
    return scene, shots


def breacher():
    scene = trials.trial('V05 Breacher', 'W37', 'M06 loader and shoulder proxy')
    art.materials()
    vehicle = GROUP('M06 loader proxy')
    trials.walker_proxy(vehicle, False)
    art.breacher_chassis(vehicle)
    for obj in list(vehicle.children):
        if obj.name.startswith(('W37_door_envelope', 'W37_window_envelope')):
            bpy.data.objects.remove(obj, do_unlink=True)
    hull = trials.collection(scene, 'M06 chassis proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])

    shovel_mount = GROUP('J16 shovel elbow')
    shovel_mount.location = b((-.94, 1.14, -.33))
    TUBE('J16 shoulder hinge', (.055, 0, 0), (.265, 0, 0), .12, 0, shovel_mount, 'gunmetal')
    pitch = GROUP('J16 shovel pitch', shovel_mount)
    TUBE('J16 rotating elbow collar', (-.051, 0, 0), (.054, 0, 0), .085, 0, pitch, 'gunmetal')
    DETAIL('W32 forearm', (0, 0, -.1225), (.15, .16, .295), pitch, 'oxide', bevel=.018)
    shovel, _ = trials.install('W32', pitch, (0, 0, -.30), 'Review_W32_A00')
    art.socket_finish(shovel, 'W32')
    art.match_finish(shovel, {'clamp_sleeve': 'oxide', 'salvaged_handle': 'machined',
                              'scoop_back_brace': 'oxide', 'curved_snow_shovel': 'door_blue',
                              'pressed_scoop_rib': 'gunmetal', 'continuous_bolted_edge': 'machined'})
    art.match_finish(shovel_mount, {'Review_W32_A00_output_wall': 'frame',
                                     'Review_W32_A00_': 'machined'})
    trials.key_rotation(scene, pitch, 0, [(1, -16, 'Carry'), (25, 18, 'Shovel raised'),
                                         (55, -53, 'Shovel low'), (79, -16, 'Carry')])

    mount = GROUP('J15 door hinge')
    mount.location = b((.80, 1.21, -.47))
    fixed_leaf = DETAIL('J15 fixed leaf', (-.018, 0, .094), (.106, .12, .149),
                        mount, 'gunmetal', bevel=.01)
    art.round_vertical_bearing(TUBE('J15 fixed upper knuckle', (0, .057, 0),
                                   (0, .109, 0), .060, .025, mount, 'gunmetal', steps=48))
    art.round_vertical_bearing(TUBE('J15 fixed lower knuckle', (0, -.109, 0),
                                   (0, -.057, 0), .060, .025, mount, 'gunmetal', steps=48))
    art.round_vertical_bearing(TUBE('J15 hinge pin', (0, -.124, 0), (0, .124, 0),
                                   .021, 0, mount, 'machined', steps=48))
    yaw = GROUP('J15 moving leaf', mount)
    art.round_vertical_bearing(TUBE('J15 moving middle knuckle', (0, -.054, 0), (0, .054, 0),
                                   .058, .026, yaw, 'oxide', steps=48))
    DETAIL('J15 moving shield bracket', (.123, -.017, -.009), (.246, .080, .075),
           yaw, 'gunmetal', bevel=.011)
    root, host = install(door_shield, yaw, (.236, -.020, -.060), 'Breacher_W37_A00')
    art.match_finish(mount, {'Breacher_W37_A00_output_wall': 'frame', 'Breacher_W37_A00_': 'machined'})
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
    art.materials()
    vehicle = GROUP('M10 and U10 portal proxy')
    trials.walker_proxy(vehicle, True)
    art.watcher_chassis(vehicle)
    hull = trials.collection(scene, 'M10 chassis and sensor portal proxy')
    trials.move_to(hull, [vehicle, *vehicle.children_recursive])
    mount = GROUP('J09 proposed rear plinth')
    mount.location = b((.62, .74, .50))
    DETAIL('Rear deck edge pad', (-.032, .024, 0), (.35, .046, .34), mount, 'frame')
    art.round_vertical_bearing(TUBE('J09 yaw plinth', (0, .046, 0), (0, .132, 0),
                                   .18, 0, mount, 'gunmetal', steps=64))
    yaw = GROUP('J09 outward yaw', mount)
    art.round_vertical_bearing(TUBE('J09 yaw table', (0, .134, 0), (0, .196, 0),
                                   .153, 0, yaw, 'oxide', steps=64))
    DETAIL('Pod support', (0, .27, .078), (.22, .15, .15), yaw, 'gunmetal')
    for sign in (-1, 1):
        DETAIL('J09 fixed bearing flange', (sign*.122, .041, 0),
               (.124, .039, .232), mount, 'gunmetal', bevel=.012)
        for z in (-.084, .084):
            weapons.fastener('J09 pedestal anchor', (sign*.15, .070, z), mount,
                             (0, 1, 0), .011, 'machined')
    DETAIL('J09 drive housing', (.160, .095, .056), (.112, .073, .125),
           mount, 'gunmetal', bevel=.016)
    root, host = install(six_cell_pod, yaw, (0, .35, 0), 'Watcher_W17_A00')
    art.match_finish(mount, {'Watcher_W17_A00_output_wall': 'frame', 'Watcher_W17_A00_': 'machined'})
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


def main(*, draft=False):
    OUTPUT.mkdir(exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    fit_bench(bpy.context.scene, export=not draft)
    scenes = [build() for build in (recoil_battery, breacher, watcher)]
    for scene, _ in scenes:
        audit_scene(scene)

    art.render_materials()
    if draft:
        draft_output = Path.cwd() / '.cache/weapon-review-draft'
        draft_output.mkdir(parents=True, exist_ok=True)
        for scene, shots in scenes:
            art.studio(scene, shots[:1], draft_output, draft=True)
        return

    for scene, shots in scenes:
        # Render the neutral shot last so the source opens on a matching camera.
        art.studio(scene, shots[1:] + shots[:1], OUTPUT)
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
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if args not in ([], ['--draft']):
        raise SystemExit('Usage: blender -b --python-exit-code 1 --python build_weapon_review.py [-- --draft]')
    main(draft=args == ['--draft'])
