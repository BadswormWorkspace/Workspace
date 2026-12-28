import importlib.util,json,math,shutil,sys,tempfile
from pathlib import Path
import bpy
from mathutils import Vector
HERE=Path(__file__).resolve().parent
revision=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'r1'
if revision not in ('r1','r2'):
    raise ValueError(f'Unsupported C46 revision: {revision}')
models=HERE/'models' if revision=='r1' else HERE/'models/r2'
spec=importlib.util.spec_from_file_location('verification',HERE.parent/'carriage-blockouts/verify_blockouts.py')
v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v)
bpy.ops.wm.open_mainfile(filepath=str(models/'C46.blend'))
scene=bpy.context.scene
for frame in range(1,122):
    scene.frame_set(frame);arm=bpy.data.objects['J25_arm'];q=arm.rotation_euler.x
    assert abs(q)<=math.radians(15)+1e-6
    for a,b,n in [('chassis_output','J25_input',(1,0,0)),('J25_output','U24_input',(1,0,0))]:
        delta=v.design(bpy.data.objects[b].matrix_world.translation-bpy.data.objects[a].matrix_world.translation)
        assert (delta-Vector(n)*.04).length<1e-5
    spring=bpy.data.objects['J25_spring'].evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=spring.to_mesh()
    start=sum((v.design(spring.matrix_world@p.co) for p in mesh.vertices[:8]),Vector())/8
    end=sum((v.design(spring.matrix_world@p.co) for p in mesh.vertices[-8:]),Vector())/8
    expected=Vector((0,.50+.10*math.cos(q)-.40*math.sin(q),-.35+.10*math.sin(q)+.40*math.cos(q)))
    assert (start-expected).length<1e-5 and (end-Vector((0,1,-.10))).length<1e-5, (frame, q, list(start), list(expected), [(k.name,k.value) for k in bpy.data.objects['J25_spring'].data.shape_keys.key_blocks])
    spring.to_mesh_clear()
source={}
for frame in [1,31,91]:scene.frame_set(frame);source[frame]=v.geometry()
with tempfile.TemporaryDirectory() as temp:
    file=Path(temp)/'C46.glb';shutil.copy2(models/'C46.glb',file)
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(file))
    errors=[]
    for frame,angle,spin in [(1,0,0),(31,15,90),(91,-15,270)]:
        q=math.radians(angle);bpy.data.objects['J25_arm'].rotation_mode='XYZ';bpy.data.objects['U24_wheel'].rotation_mode='XYZ';bpy.data.objects['J25_arm'].rotation_euler.x=q
        carrier=bpy.data.objects['U24_carrier'];before=carrier.matrix_local.copy()
        bpy.data.objects['U24_wheel'].rotation_euler.x=math.radians(spin)
        assert carrier.matrix_local==before
        keys=bpy.data.objects['J25_spring'].data.shape_keys.key_blocks
        keys['SinTravel'].slider_min=-1;keys['SinTravel'].value=math.sin(q);keys['CosTravel'].slider_max=4;keys['CosTravel'].value=100*(1-math.cos(q))
        bpy.context.view_layer.update();errors.append(v.error_between(source[frame],v.geometry()))
result={'result':'pass','source_frames':121,'copied_GLB_poses':3,'max_vertex_error_m':max(errors),'tolerance_m':1e-5,'spring_anchors':'fixed upper and exact rotating lower at all evaluated frames','wheel':'independent rotation; carrier local transform unchanged','collision_validation':'not performed','physics':'not simulated'}
receipt=HERE/'verification.json' if revision=='r1' else models/'verification.json'
if revision=='r2':
    result['collision_validation']='evaluated separately in the R2 cross-body clearance receipt'
receipt.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
