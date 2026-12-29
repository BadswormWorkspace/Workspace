"""Presentation materials, assembly details and studio lighting for the weapon review."""

import bpy
from mathutils import Vector

import build_vehicle_trials as trials


box, tube, b = trials.DETAIL, trials.TUBE, trials.b
fastener = trials.weapons.fastener

FINISHES = {
    'oxide': ((.32, .105, .021), .30, .49),
    'sand': ((.295, .234, .158), .19, .62),
    'frame': ((.060, .074, .080), .57, .51),
    'gunmetal': ((.099, .118, .132), .72, .43),
    'machined': ((.28, .31, .32), .84, .34),
    'tread': ((.072, .077, .081), .62, .60),
    'recess': ((.024, .031, .036), .26, .71),
    'door_blue': ((.065, .142, .145), .32, .55),
    'optic': ((.035, .15, .175), .40, .21),
}


def materials():
    for name, (color, metal, roughness) in FINISHES.items():
        label = 'Review ' + name
        trials.shape.MATERIALS[name] = (
            bpy.data.materials.get(label) or trials.shape.material(label, color, metal, roughness)
        )


def render_materials():
    """Keep the viewport and GLB palette simple, and age the Blender render surfaces."""
    for name, (color, _, roughness) in FINISHES.items():
        material = bpy.data.materials['Review ' + name]
        nodes = material.node_tree.nodes
        links = material.node_tree.links
        shader = next(node for node in nodes if node.type == 'BSDF_PRINCIPLED')
        noise = nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value = 142
        noise.inputs['Detail'].default_value = 2.8
        coordinates = nodes.new('ShaderNodeTexCoord')
        bump = nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = .16 if name != 'optic' else .035
        bump.inputs['Distance'].default_value = .00055 if name == 'machined' else .0012
        links.new(coordinates.outputs['Object'], noise.inputs['Vector'])
        links.new(noise.outputs['Fac'], bump.inputs['Height'])
        links.new(bump.outputs['Normal'], shader.inputs['Normal'])
        if name == 'optic':
            continue
        mottling = nodes.new('ShaderNodeTexNoise')
        mottling.inputs['Scale'].default_value = 18
        mottling.inputs['Detail'].default_value = 5
        mottling.inputs['Roughness'].default_value = .73
        links.new(coordinates.outputs['Object'], mottling.inputs['Vector'])
        tint = nodes.new('ShaderNodeValToRGB')
        dark, light = tint.color_ramp.elements
        dark_value, light_value = (.77, 1.07) if name == 'machined' else (.57, 1.15)
        dark.position, dark.color = .24, (*(component * dark_value for component in color), 1)
        light.position, light.color = .68, (*(component * light_value for component in color), 1)
        links.new(mottling.outputs['Fac'], tint.inputs['Fac'])
        scuff = nodes.new('ShaderNodeMapRange')
        scuff.inputs['From Min'].default_value = .3
        scuff.inputs['From Max'].default_value = .72
        scuff.inputs['To Min'].default_value = max(.15, roughness - .14)
        scuff.inputs['To Max'].default_value = min(1., roughness + .20)
        links.new(noise.outputs['Fac'], scuff.inputs['Value'])
        links.new(scuff.outputs['Result'], shader.inputs['Roughness'])
        links.new(tint.outputs['Color'], shader.inputs['Base Color'])


def finish(obj, material):
    obj.data.materials.clear()
    obj.data.materials.append(trials.shape.MATERIALS[material])


def match_finish(root, mapping):
    for obj in root.children_recursive:
        if obj.type != 'MESH':
            continue
        for prefix, material in mapping.items():
            if obj.name.startswith(prefix):
                finish(obj, material)
                break


def socket_finish(root, code):
    match_finish(root, {code + '_rear_input_wall_': 'frame', code + '_backplate': 'gunmetal'})


def round_vertical_bearing(obj):
    for face in obj.data.polygons:
        face.use_smooth = abs(face.normal.z) < .7
    bevel = obj.modifiers.new('Bearing edge chamfer', 'BEVEL')
    bevel.width, bevel.segments = .002, 2


def tracked_chassis(root):
    """Give the T05 deck edge rails, protected cooling and visible track structure."""
    match_finish(root, {'wedge_hull': 'frame', 'track_loop': 'recess', 'tread_bar': 'tread',
                        'track_hub': 'gunmetal', 'track_skirt': 'sand',
                        'rear_radiator_volume': 'frame', 'front_armor': 'gunmetal'})
    for obj in list(root.children):
        if obj.name.startswith('tread_bar'):
            bpy.data.objects.remove(obj, do_unlink=True)

    profile = ((.071, -1.61), (.071, 1.62), (.27, 1.85),
               (.51, 1.78), (.51, -1.77), (.27, -1.85))
    lateral = Vector((-1, 0, 0))
    for first, last in zip(profile, (*profile[1:], profile[0])):
        a = Vector((0, *first))
        step = Vector((0, *last)) - a
        length = step.length
        tangent = step.normalized()
        normal = Vector((0, -tangent.z, tangent.y))
        shoe_count = max(2, round(length / .159))
        for i in range(shoe_count):
            point = a + step * ((i + .5) / shoe_count) + normal * .030
            for side in (-1, 1):
                position = point + Vector((side * .920, 0, 0))
                box('T05 cast track shoe', position, (.475, .052, length / shoe_count - .011),
                    root, 'tread', bevel=.009, basis=(lateral, normal, tangent))
                box('T05 track shoe cleat', position + normal * .031,
                    (.328, .018, .046), root, 'gunmetal', bevel=.007,
                    basis=(lateral, normal, tangent))

    glacis_axes = tuple(map(Vector, ((1, 0, 0), (0, .563, .826), (0, -.826, .563))))
    box('T05 front glacis panel', (0, .51, -1.503), (1.13, .685, .082), root, 'sand',
        bevel=.039, basis=glacis_axes)
    for x in (-.41, -.22, .22, .41):
        fastener('T05 glacis stud', (x, .568, -1.486), root, (0, .826, -.563), .018, 'gunmetal')

    for sign in (-1, 1):
        x = sign * .97
        for z in (-1.45, -.74, 0, .74, 1.43):
            tube('T05 road wheel rim', (sign * 1.152, .28, z), (sign * 1.176, .28, z),
                 .157, .106, root, 'gunmetal', steps=32)
            tube('T05 wheel center', (sign * 1.172, .28, z), (sign * 1.183, .28, z),
                 .073, 0, root, 'machined', steps=24)
        for z, length in ((-1.11, .52), (-.50, .60), (.18, .67), (.87, .62), (1.42, .37)):
            box('T05 side armor panel', (sign * 1.001, .528, z), (.405, .20, length),
                root, 'sand', bevel=.037)
            for corner in (-1, 1):
                fastener('T05 skirt bolt', (sign * 1.209, .572, z + corner * (length / 2 - .066)),
                         root, (sign, 0, 0), .017, 'machined')
        box('T05 deck longitudinal member', (sign * .507, .751, -.09), (.157, .094, 2.45),
            root, 'frame', bevel=.016)
        box('T05 forward service hatch', (sign * .442, .797, -.832), (.28, .067, .385),
            root, 'sand', bevel=.030)
        box('T05 deck towing lug', (sign * .438, .477, -1.631), (.131, .102, .090),
            root, 'oxide', bevel=.025)
        box('T05 lamp recess', (sign * .416, .400, -1.620), (.119, .062, .047),
            root, 'recess', bevel=.01)
        box('T05 amber lens', (sign * .416, .401, -1.647), (.079, .032, .020),
            root, 'amber', bevel=.007)
    box('T05 radiator armor', (0, .961, 1.244), (.69, .358, .436), root, 'frame', bevel=.041)
    box('T05 radiator recess', (0, .970, 1.016), (.561, .250, .038), root, 'recess', bevel=.022)
    for level in range(4):
        box('T05 cooling grille', (0, .884 + level * .054, .993), (.485, .021, .034),
            root, 'machined', bevel=.004)
    for side in (-1, 1):
        box('T05 radiator corner armor', (side * .307, .971, 1.013), (.069, .299, .059),
            root, 'oxide', bevel=.013)


def carriage_finish(root):
    match_finish(root, {'guide_rail': 'machined', 'guide_backbone': 'frame',
                        'end_support': 'gunmetal', 'carriage_bearing': 'gunmetal',
                        'carriage_bridge': 'oxide', 'J03_column': 'gunmetal',
                        'J03_foot': 'frame', 'J03_gusset': 'gunmetal',
                        'chassis_mount': 'frame', 'chassis_foot': 'frame',
                        'J23_return_spring': 'machined', 'spring_': 'gunmetal',
                        'J03_input_wall': 'frame', 'J03_output_wall': 'frame',
                        'carriage_output_wall': 'frame', 'fixture_output_wall': 'frame',
                        'guide_input_wall': 'frame',
                        'A00_': 'machined'})
    for name in ('end_support', 'guide_backbone', 'carriage_bridge', 'J03_column',
                 'J03_foot', 'J03_gusset', 'chassis_mount', 'chassis_foot'):
        for obj in root.children_recursive:
            if obj.type == 'MESH' and obj.name.startswith(name):
                bevel = obj.modifiers.new('Machined edge break', 'BEVEL')
                bevel.width, bevel.segments = .004, 2
                obj.modifiers.new('Face normals', 'WEIGHTED_NORMAL')


def joint(root, name, x, y, z, outer, half_width):
    tube(name + ' bearing', (x-half_width, y, z), (x+half_width, y, z),
         outer, 0, root, 'frame', steps=32)
    side = 1 if x >= 0 else -1
    cap = x + side * half_width
    tube(name + ' cap', (cap, y, z), (cap + side * .017, y, z),
         .64 * outer, 0, root, 'machined', steps=24)


def breacher_chassis(root):
    match_finish(root, {'loader_chest': 'frame', 'loader_waist': 'gunmetal',
                        'thigh': 'frame', 'shin': 'frame', 'foot': 'tread',
                        'shovel_upper_arm': 'gunmetal', 'shield_arm': 'gunmetal'})
    box('M06 chest casting', (0, 1.52, -.195), (.838, .421, .229), root, 'sand', bevel=.083)
    box('M06 front service door', (.014, 1.493, -.337), (.57, .258, .070),
        root, 'gunmetal', bevel=.037)
    box('M06 recessed inspection window', (0, 1.548, -.378), (.303, .079, .038),
        root, 'recess', bevel=.016)
    box('M06 inspection glass', (0, 1.549, -.401), (.262, .048, .014),
        root, 'optic', bevel=.007)
    box('M06 replaceable chest bumper', (0, 1.371, -.342), (.490, .061, .079),
        root, 'oxide', bevel=.013)
    box('M06 top hatch', (0, 1.823, .008), (.57, .095, .338),
        root, 'sand', bevel=.031)
    for sign in (-1, 1):
        joint(root, 'M06 hip', sign*.339, 1.04, .060, .137, .102)
        joint(root, 'M06 knee', sign*.411, .651, -.105, .121, .137)
        joint(root, 'M06 ankle', sign*.458, .195, .118, .097, .112)
        upper = (sign*.518, .982, .113)
        middle = (sign*.538, .811, .017)
        lower = (sign*.566, .651, -.089)
        tube('M06 leg actuator casing', upper, middle, .042, 0, root, 'frame', steps=24)
        tube('M06 leg actuator rod', middle, lower, .026, 0, root, 'machined', steps=24)
        tube('M06 actuator sleeve', middle, (sign*.542, .779, -.006),
             .047, .028, root, 'gunmetal', steps=24)
        trials.link_bar('M06 shin armor', (sign*.42, .567, -.216),
                        (sign*.46, .259, -.107), .224, .114, root, 'sand')
        trials.link_bar('M06 thigh plate', (sign*.368, .982, -.067),
                        (sign*.40, .755, -.198), .219, .103, root, 'sand')
        box('M06 reinforced toe', (sign*.461, .102, -.222), (.32, .185, .231),
            root, 'sand', bevel=.058)
        box('M06 toe tread', (sign*.461, .026, -.221), (.334, .047, .251),
            root, 'tread', bevel=.021)
        joint(root, 'M06 shoulder', sign*.480, 1.569, .037, .145, .092)
        box('M06 shoulder guard', (sign*.529, 1.653, .018), (.231, .197, .316),
            root, 'oxide', bevel=.055)
        for y in (1.441, 1.582):
            fastener('M06 chest service bolt', (sign*.209, y, -.377), root, radius=.013, finish='machined')


def watcher_chassis(root):
    match_finish(root, {'deck': 'frame', 'foot': 'tread', 'upper_leg': 'gunmetal',
                        'lower_leg': 'frame', 'U10_upright': 'oxide',
                        'U10_crossbar': 'frame', 'J29_U30_sensor': 'gunmetal', 'sensor_glass': 'optic'})
    box('M10 beveled bow plate', (0, .661, -.689), (.88, .197, .314), root, 'sand', bevel=.057)
    box('M10 bow sensor recess', (0, .671, -.854), (.290, .082, .022),
        root, 'recess', bevel=.018)
    box('M10 bow glass', (0, .671, -.870), (.207, .047, .013),
        root, 'optic', bevel=.008)
    box('M10 access hatch', (-.147, .754, .157), (.517, .075, .504), root, 'sand', bevel=.037)
    for side in (-1, 1):
        x = side*.499
        box('M10 service raceway', (x, .755, .044), (.198, .083, .453),
            root, 'gunmetal', bevel=.027)
        for z in (-.122, .202):
            fastener('M10 raceway cover screw', (x, .797, z), root,
                     (0, 1, 0), .013, 'machined')
        for z in (-.143, .137):
            box('M10 underside heat shield', (side*.684, .628, z), (.045, .117, .201),
                root, 'frame', bevel=.010)
        for z in (-.60, 0, .60):
            joint(root, 'M10 sprung hip', side*.643, .59, z, .086, .055)
            joint(root, 'M10 knee pivot', side*.935, .538, z, .084, .073)
            trials.link_bar('M10 leg armor', (side*.946, .488, z-.066),
                            (side*1.105, .152, z*1.24-.070), .113, .058, root, 'sand')
            box('M10 ground shoe', (side*1.14, .053, z*1.24), (.286, .102, .288),
                root, 'gunmetal', bevel=.036)
            box('M10 tread insert', (side*1.14, .023, z*1.24), (.277, .043, .276),
                root, 'tread', bevel=.02)
        box('U10 upright base shoe', (side*.38, .761, -.37), (.198, .042, .235),
            root, 'gunmetal', bevel=.011)
        box('U10 brace face', (side*.38, 1.04, -.457), (.079, .317, .029),
            root, 'sand', bevel=.012)
        box('J29 outer yoke cheek', (side*.223, 1.333, -.38), (.055, .204, .164),
            root, 'frame', bevel=.017)
        joint(root, 'J29 sensor trunnion', side*.198, 1.363, -.37, .065, .053)
    box('J29 yoke foot', (0, 1.250, -.385), (.495, .049, .195), root, 'gunmetal', bevel=.010)
    box('U30 sensor front surround', (0, 1.37, -.506), (.264, .181, .093),
        root, 'frame', bevel=.032)
    tube('U30 optical retaining ring', (0, 1.37, -.554), (0, 1.37, -.585),
         .067, .052, root, 'machined', steps=32)
    tube('U30 exposed lens', (0, 1.37, -.566), (0, 1.37, -.579),
         .049, 0, root, 'optic', steps=32)


def studio(scene, shots, output, *, draft=False):
    bpy.context.window.scene = scene
    stage = bpy.data.collections.new('Review studio')
    scene.collection.children.link(stage)
    floor = bpy.data.meshes.new('Studio slate')
    floor.from_pydata([(-60, -60, -.008), (60, -60, -.008), (60, 60, -.008), (-60, 60, -.008)], [],
                     [(0, 1, 2, 3)])
    backdrop = bpy.data.objects.new('Slate backdrop', floor)
    stage.objects.link(backdrop)
    floor_material = trials.shape.material('Review slate', (.072, .085, .098), .02, .67)
    floor.materials.append(floor_material)
    camera = bpy.data.objects.new('Review camera', bpy.data.cameras.new('Review camera'))
    stage.objects.link(camera)
    scene.camera = camera
    camera.data.type = 'ORTHO'
    scene.world = bpy.data.worlds.new('Studio environment')
    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get('Background')
    background.inputs['Color'].default_value = (.58, .69, .83, 1)
    background.inputs['Strength'].default_value = .18
    for name, position, power, size, color in (
        ('Softbox key', (2.9, 5.2, -3.4), 720, 3.1, (1.0, .89, .77)),
        ('Softbox fill', (-3.4, 3.5, -1.7), 285, 3.4, (.78, .87, 1.0)),
        ('Rear rim', (1.2, 4.2, 3.2), 820, 2.8, (.87, .93, 1.0)),
    ):
        data = bpy.data.lights.new(name, 'AREA')
        data.energy, data.shape, data.size, data.color = power, 'DISK', size, color
        light = bpy.data.objects.new(name, data)
        stage.objects.link(light)
        light.location = b(position)
        light.rotation_euler = (b((0, .75, 0)) - light.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 8 if draft else 24
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 5
    scene.render.resolution_x, scene.render.resolution_y = 1200, 900
    scene.render.resolution_percentage = 55 if draft else 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.image_settings.compression = 60
    scene.view_settings.view_transform = 'AgX'
    for name, frame, eye, target, width in shots:
        scene.frame_set(frame)
        camera.location = b(eye)
        camera.rotation_euler = (b(target) - camera.location).to_track_quat('-Z', 'Y').to_euler()
        camera.data.ortho_scale = width
        scene.render.filepath = str(output / f'{name}.png')
        bpy.ops.render.render(write_still=True)
    backdrop.hide_set(True)
