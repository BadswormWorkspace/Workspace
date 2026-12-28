"""Build six fictional Scrap Arena props, their shared fixture and two fit scenes."""

import importlib.util
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector


HERE = Path(__file__).resolve().parent
MODELS, EVIDENCE = HERE / 'models', HERE / 'evidence'
BASE = HERE.parent
spec = importlib.util.spec_from_file_location('utility_helpers', BASE / 'payload-test-kit/build_kit.py')
kit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kit)
kit.EVIDENCE = EVIDENCE
a, shape = kit.a, kit.shape
BOX, DETAIL, TUBE, PORT, GROUP = a.BOX, a.detail_box, a.TUBE, a.PORT, a.GROUP


def materials():
    kit.load_materials()
    for key, color in {'arc_core':(.42,.88,.97),'door':(.16,.38,.43)}.items():
        shape.MATERIALS[key] = bpy.data.materials.get(key) or shape.material(key,color)


def root_with_input(code, label):
    root = GROUP(code+'_'+label)
    root['module_id'] = code
    root['frame'] = '+X right, +Y up, -Z forward'
    root['asset_scope'] = 'Scrap Arena fictional game prop'
    PORT(code+'_rear_input',(0,0,0),a.AFT,a.UP,root)
    DETAIL(code+'_backplate',(0,0,-.099),(.194,.193,.041),root,'steel',bevel=.012)
    return root


def fastener(name, point, root, direction=(0,0,-1), radius=.009, finish='steel'):
    start = Vector(point)
    return TUBE(name,start,start+.006*Vector(direction),radius,0,root,finish,steps=12)


def w01():
    root = root_with_input('W01','Rivet_Repeater')
    DETAIL('receiver',(0,0,-.254),(.252,.163,.311),root,'payload',bevel=.020)
    DETAIL('receiver_front',(0,-.010,-.408),(.231,.134,.039),root,'inset',bevel=.012)
    DETAIL('front_shroud',(0,.058,-.385),(.250,.045,.089),root,'moving',bevel=.009)
    for x in (-.066,0,.066):
        for y in (-.044,.008):
            TUBE('small_face_ring',(x,y,-.424),(x,y,-.437),.022,.013,root,'steel',steps=16)
            TUBE('sealed_face_dot',(x,y,-.422),(x,y,-.428),.013,0,root,'inset',steps=16)
    DETAIL('offset_service_cover',(.126,.012,-.232),(.032,.126,.159),root,'moving',bevel=.012)
    DETAIL('service_notch',(-.125,.006,-.233),(.022,.103,.119),root,'fixed',bevel=.007)
    DETAIL('status_tab',(.143,.025,-.219),(.008,.028,.052),root,'amber',bevel=.004)
    for z in (-.174,-.218,-.262):
        DETAIL('receiver_top_rib',(-.026,.082,z),(.125,.013,.018),root,'fixed',bevel=.004)
    return root


def w04():
    root = root_with_input('W04','Disc_Launcher')
    DETAIL('disc_rear_housing',(0,.038,-.183),(.32,.204,.149),root,'payload',bevel=.019)
    for sign in (-1,1):
        DETAIL('tray_cheek',(sign*.157,-.020,-.325),(.039,.099,.302),root,'fixed',bevel=.011)
        DETAIL('cheek_cap',(sign*.151,.049,-.290),(.042,.056,.117),root,'payload',bevel=.010)
    DETAIL('low_disc_tray',(0,-.073,-.357),(.294,.042,.298),root,'steel',bevel=.012)
    TUBE('disc_at_exit',(0,-.054,-.436),(0,-.027,-.436),.128,.028,root,'steel',steps=48)
    TUBE('disc_rim_insert',(0,-.029,-.436),(0,-.024,-.436),.109,.088,root,'moving',steps=48)
    TUBE('disc_hub',(0,-.050,-.436),(0,-.026,-.436),.023,0,root,'inset',steps=24)
    for y in (.040,.074,.108):
        TUBE('exposed_disc_stack',(0,y-.012,-.236),(0,y+.004,-.236),.118,.051,root,'steel',steps=48)
    TUBE('magazine_cap',(0,.121,-.225),(0,.148,-.225),.134,.051,root,'fixed',steps=48)
    DETAIL('magazine_lock',(.081,.129,-.134),(.045,.037,.055),root,'moving',bevel=.009)
    return root


def w17(*, compact=False):
    root = root_with_input('W17','Missile_Pod')
    height_delta = .104 if compact else 0
    rows = (-.052,.052) if compact else (-.104,0,.104)
    DETAIL('pod_back',(0,0,-.164),(.332,.293-height_delta,.123),root,'fixed',bevel=.020)
    DETAIL('bank_housing',(0,0,-.276),(.386,.341-height_delta,.219),root,'inset',bevel=.022)
    DETAIL('bank_front_frame',(0,0,-.381),(.368,.327-height_delta,.055),root,'fixed',bevel=.014)
    for x in (-.110,0,.110):
        for y in rows:
            TUBE('capped_missile_cell',(x,y,-.398),(x,y,-.439),.046,.036,root,'steel',steps=24)
            TUBE('sealed_cell_face',(x,y,-.406),(x,y,-.420),.034,0,root,'inset',steps=24)
    for sign in (-1,1):
        DETAIL('pod_outer_shield',(sign*.188,0,-.273),(.039,.278-height_delta,.175),root,'moving',bevel=.012)
    DETAIL('pod_top_band',(0,.174-height_delta/2,-.260),(.291,.025,.140),root,'moving',bevel=.007)
    for y in (-.035,.001,.036):
        DETAIL('side_status',(.210,y,-.260),(.014,.019,.052),root,'amber',bevel=.004)
    return root


def w05():
    root = root_with_input('W05','Cluster_Mortar')
    DETAIL('mortar_rear_bracket',(0,-.027,-.139),(.228,.177,.083),root,'fixed',bevel=.012)
    DETAIL('mortar_low_cradle',(0,-.075,-.232),(.301,.136,.247),root,'fixed',bevel=.017)
    lift = Vector((0,.889,-.458)).normalized()
    depth = Vector((0,-lift.z,lift.y))
    basis = (Vector((1,0,0)),lift,depth)
    center = Vector((0,.075,-.278))
    DETAIL('angled_mortar_block',center,(.339,.234,.273),root,'payload',bevel=.023,basis=basis)
    DETAIL('mortar_top_armor',center+lift*.105,(.329,.039,.266),root,'moving',bevel=.010,basis=basis)
    for x in (-.074,.074):
        for z in (-.071,.071):
            p = center + Vector((x,0,0)) + depth*z
            TUBE('upward_capped_cell',p+lift*.118,p+lift*.164,.058,.041,root,'steel',steps=32)
            TUBE('sealed_crown',p+lift*.134,p+lift*.144,.040,0,root,'inset',steps=32)
    for sign in (-1,1):
        DETAIL('mortar_side_band',center+Vector((sign*.163,0,0))-lift*.034,
               (.033,.132,.191),root,'fixed',bevel=.010,basis=basis)
    return root


def w25():
    root = root_with_input('W25','Cutting_Beam')
    DETAIL('optics_back',(0,0,-.153),(.266,.203,.093),root,'fixed',bevel=.019)
    DETAIL('beam_housing',(0,0,-.300),(.288,.193,.303),root,'payload',bevel=.020)
    DETAIL('laser_front_guard',(0,0,-.449),(.251,.170,.043),root,'inset',bevel=.015)
    DETAIL('single_rectangular_optic',(0,0,-.471),(.145,.097,.012),root,'amber',bevel=.009)
    DETAIL('optic_highlight',(-.006,.017,-.478),(.093,.016,.005),root,'arc_core',bevel=.003)
    for sign in (-1,1):
        DETAIL('beam_side_sleeve',(sign*.146,-.006,-.321),(.032,.132,.197),root,'fixed',bevel=.008)
        DETAIL('beam_side_status',(sign*.164,-.015,-.330),(.009,.028,.132),root,'amber',bevel=.004)
    for z in (-.192,-.231,-.270,-.309):
        DETAIL('optics_top_fin',(0,.098,z),(.177,.024,.021),root,'fixed',bevel=.004)
    DETAIL('beam_top_cover',(0,.098,-.378),(.223,.032,.069),root,'moving',bevel=.008)
    return root


def scoop_point(u,t,z_offset=0):
    return (u*(.155+.095*t), .174-.420*t,
            -.608-.104*t+.094*math.sin(math.pi*t)-.026*u*u+z_offset)


def scoop_patch(name, u0, u1, t0, t1, z_off, root, material, steps_u, steps_t, thickness):
    points = [scoop_point(u0+(u1-u0)*i/steps_u,t0+(t1-t0)*j/steps_t,z_off)
              for j in range(steps_t+1) for i in range(steps_u+1)]
    stride = steps_u+1
    faces = [(j*stride+i,j*stride+i+1,(j+1)*stride+i+1,(j+1)*stride+i)
             for j in range(steps_t) for i in range(steps_u)]
    obj = shape.mesh(name,points,faces,root,material)
    for face in obj.data.polygons:
        face.use_smooth = True
    thicken = obj.modifiers.new('Closed scoop shell','SOLIDIFY')
    thicken.thickness = thickness
    thicken.offset = -1
    return obj


def w32():
    root = root_with_input('W32','Shovel_Axe')
    TUBE('salvaged_handle',(0,0,-.108),(0,.116,-.592),.040,0,root,'steel',steps=24)
    TUBE('clamp_sleeve',(0,.017,-.176),(0,.067,-.381),.049,.030,root,'moving',steps=24)
    DETAIL('scoop_back_brace',(0,.118,-.580),(.119,.123,.062),root,'moving',bevel=.015)
    scoop_patch('curved_snow_shovel',-1,1,0,1,0,root,'door',12,16,.014)
    scoop_patch('continuous_bolted_edge',-1,1,.872,1,-.009,root,'steel',12,3,.010)
    for u in (-.62,-.31,0,.31,.62):
        scoop_patch('pressed_scoop_rib',u-.020,u+.020,.11,.865,-.010,root,'fixed',2,14,.009)
    for u in (-.85,-.56,-.28,0,.28,.56,.85):
        fastener('cutting_strip_rivet',scoop_point(u,.929,-.016),root,radius=.008)
    return root


BUILDERS = {'W17':w17,'W05':w05,'W01':w01,'W25':w25,'W04':w04,'W32':w32}


def attach_collection(root):
    scene = bpy.context.scene
    collection = bpy.data.collections.new(root.name)
    scene.collection.children.link(collection)
    for obj in [root,*root.children_recursive]:
        for previous in list(obj.users_collection):
            previous.objects.unlink(obj)
        collection.objects.link(obj)


def test_stand(code, location):
    stand = GROUP(code+'_test_stand')
    stand.location = shape.b(location)
    host = PORT(code+'_fixture_output',(0,0,.040),a.FWD,a.UP,stand)
    guest = {'id':code+'_rear_input', 'position':[0,0,0]}
    shape.coupling(code+'_A00_preview',host,guest,stand)
    DETAIL('fixture_backing',(0,0,.158),(.225,.219,.078),stand,'fixed',bevel=.012)
    DETAIL('fixture_upright',(0,-.204,.159),(.187,.312,.130),stand,'fixed',bevel=.010)
    DETAIL('fixture_foot',(0,-.386,.101),(.324,.062,.36),stand,'fixture',bevel=.014)
    collection = bpy.data.collections.get('Test stands')
    if not collection:
        collection = bpy.data.collections.new('Test stands')
        bpy.context.scene.collection.children.link(collection)
    for obj in [stand,*stand.children_recursive]:
        for previous in list(obj.users_collection):
            previous.objects.unlink(obj)
        collection.objects.link(obj)


def previews(roots):
    scene = bpy.context.scene
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for code,root in roots.items():
        for other in roots.values():
            for obj in other.children_recursive:
                obj.hide_render = other != root
        points = []
        for obj in root.children_recursive:
            if obj.type=='MESH':
                actual = obj.evaluated_get(depsgraph)
                points.extend(shape.C.transposed() @ (actual.matrix_world @ Vector(v)) for v in actual.bound_box)
        low,high = [Vector(tuple(f(p[i] for p in points) for i in range(3))) for f in (min,max)]
        center = (low+high)*.5
        location = center+Vector((1.12,.91,-2.45))
        kit.render_views(scene,[(code,1,tuple(location),tuple(center),max(.55,max(high-low)*1.51))])
    for root in roots.values():
        for obj in root.children_recursive:
            obj.hide_render = False
    # Evidence-only cameras are excluded from the editable kit.
    scene.camera = None
    for obj in list(scene.objects):
        if obj.type=='CAMERA' and obj.name.startswith('Test Evidence Camera'):
            bpy.data.objects.remove(obj,do_unlink=True)


def build_kit():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    materials()
    scene = bpy.context.scene
    scene.name = 'Six weapon props and mount stations'
    scene.unit_settings.system = 'METRIC'
    roots = {}
    for code,builder in BUILDERS.items():
        root = builder()
        attach_collection(root)
        kit.export_selection(root,MODELS / f'{code}.glb')
        roots[code] = root
    previews(roots)
    # Two depth rows keep the original collection contents separate from fixtures.
    layout = [(.91,.420,.76),(0,.420,.76),(-.91,.420,.76),(.91,.420,-.67),(0,.420,-.67),(-.91,.420,-.67)]
    for (code,root),location in zip(roots.items(),layout):
        root.location = shape.b(location)
        test_stand(code,location)
    kit.select(roots['W01'])
    kit.stage_view((0,.26,-.22),4.45,direction=(-.30,-2.5,4.2))
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / 'Weapon_Test_Kit.blend'))
    kit.render_views(scene,[('weapon-kit',1,(.66,3.2,-5.7),(0,.27,-.23),3.20)])
    manifest = {'weapon_ids':list(roots),'frame':'+X right, +Y up, -Z forward, meters',
                'rear_input_at_local_origin':True,'module_ports':[p for p in shape.PORTS if p['id'].endswith('_rear_input')],
                'bench_ports':[p for p in shape.PORTS if p['id'].endswith('_fixture_output')],
                'fixture_couplings':shape.PAIRS,'selection_rationale':{
                    'W17':'Three banks of large capped cells give the missile module its own silhouette.',
                    'W05':'Four upward-facing cells in a raised block distinguish the mortar.',
                    'W01':'Small sealed face cluster and offset side cover distinguish it from a rocket pod.',
                    'W25':'One wide rectangular optic and side accents identify the laser.',
                    'W04':'Low open disc tray makes the visible disc and magazine read immediately.',
                    'W32':'Curved snow shovel with a continuous cutting strip and visible handle.'}}
    (MODELS / 'weapon-kit-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')


def installed_scene(code,case,path,old_body,host_port,selection):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    bpy.context.preferences.filepaths.save_version = 0
    materials()
    scene = bpy.context.scene
    scene.name = f'{case} · {code} attachment test'
    old = bpy.data.objects[old_body]
    for obj in [*old.children_recursive,old]:
        bpy.data.objects.remove(obj,do_unlink=True)
    host = bpy.data.objects[host_port]
    root = BUILDERS[code]()
    root.parent = host.parent
    root.location = host.location + shape.b((0,0,-.04))
    scene.frame_set(1)
    kit.select(bpy.data.objects[selection])
    center = (0,.55,-.15) if case=='C01' else (-.22,.49,-.13)
    distance = 2.5 if case=='C01' else 3.2
    kit.stage_view(center,distance)
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / f'{case}-{code}-test.blend'))
    kit.render_views(scene,[(f'{case}-{code}-test',1,(1.8,1.8,-3.3),center,1.74 if case=='C01' else 2.58)])


if __name__ == '__main__':
    MODELS.mkdir(parents=True,exist_ok=True)
    EVIDENCE.mkdir(parents=True,exist_ok=True)
    build_kit()
    installed_scene('W01','C01',BASE / 'vehicle-assembly-blockouts/models/C01.blend',
                    'W01_visual_pod','elbow_to_W01_out','C01_Controls')
    installed_scene('W04','C04',BASE / 'carriage-blockouts/models/C04.blend',
                    'W04_frame','J03_output','moving_carriage')
