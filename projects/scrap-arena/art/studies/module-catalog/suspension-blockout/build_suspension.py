"""C46 kinematic source; Blender --background --python build_suspension.py."""
import importlib.util
import json
import math
import sys
from pathlib import Path
import bpy
from mathutils import Vector

HERE=Path(__file__).resolve().parent
revision=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'r1'
if revision not in ('r1','r2'):
    raise ValueError(f'Unsupported C46 revision: {revision}')
spec=importlib.util.spec_from_file_location('parts',HERE.parent/'carriage-blockouts/build_blockouts.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
bpy.ops.wm.read_factory_settings(use_empty=True)
m.MATERIALS={n:m.material(n,c) for n,c in {'fixed':(.17,.22,.25),'moving':(.74,.27,.055),'steel':(.34,.40,.44),'coupler':(.84,.58,.10),'socket':(.24,.30,.33),'rubber':(.035,.045,.055)}.items()}
m.PORTS=[];m.PAIRS=[];m.PARTS=[]
root=m.group('C46');fixed=m.group('J25_fixed',root)
arm=m.group('J25_arm',root);arm.location=m.b((0,.50,-.35))
carrier=m.group('U24_carrier',arm)
wheel=m.group('U24_wheel',carrier);wheel.location=m.b((.45,0,.55))
for name,p,size in [('fixed_column',(0,.79,-.55),(.12,.68,.12)),('upper_spring_beam',(0,1.10,-.31),(.14,.10,.50))]:m.box(name,p,size,fixed)
if revision=='r2':
    # Leave an open center channel for the complete moving arm root.
    m.box('pivot_backing',(0,.50,-.486),(.24,.14,.168),fixed)
    m.tube('pivot_bearing_inboard',(-.14,.50,-.35),(-.07,.50,-.35),.10,.046,fixed)
    m.tube('pivot_bearing_outboard',(.07,.50,-.35),(.14,.50,-.35),.10,.046,fixed)
else:
    m.box('pivot_backing',(0,.50,-.45),(.16,.14,.24),fixed)
    m.tube('pivot_bearing',(-.14,.50,-.35),(.14,.50,-.35),.10,.046,fixed)
m.tube('arm_pivot',(-.16,0,0),(.16,0,0),.04,0,arm,'steel')
m.box('trailing_arm',(0,0,.275),(.12,.10,.55),arm,'moving')
a=m.port('J25_input',(-.20,.50,-.55),(-1,0,0),(0,1,0),fixed)
m.box('input_backing',(-.09,.50,-.55),(.06,.18,.18),fixed)
fixture=m.group('chassis_fixture',root)
c=m.port('chassis_output',(-.24,.50,-.55),(1,0,0),(0,1,0),fixture)
m.box('fixture_column',(-.40,.30,-.55),(.16,.60,.34),fixture)
m.box('fixture_foot',(-.40,.03,-.55),(.48,.06,.65),fixture)
m.coupling('A00_fixture',c,a,fixed)
out=m.port('J25_output',(.14,0,.55),(1,0,0),(0,1,0),arm)
inp=m.port('U24_input',(.18,0,.55),(-1,0,0),(0,1,0),carrier)
m.coupling('A00_wheel_carrier',out,inp,arm)
m.box('carrier_backing',(.29,0,.55),(.06,.18,.18),carrier,'steel')
m.tube('stationary_spindle',(.29,0,.55),(.48,0,.55),.055,0,carrier)
m.tube('tire',(-.09,0,0),(.09,0,0),.33,.23,wheel,'rubber')
m.tube('rim',(-.08,0,0),(.08,0,0),.23,.065,wheel,'steel')
for i in range(12):
    t=i*math.tau/12
    o=m.box('tread', (0,.334*math.cos(t),.334*math.sin(t)),(.19,.035,.075),wheel,'rubber')
    # A local X rotation rotates the whole geometry about its own tread center.
    center=m.b((0,.334*math.cos(t),.334*math.sin(t)))
    from mathutils import Matrix
    for v in o.data.vertices:v.co=center+Matrix.Rotation(t,3,'X')@(v.co-center)
m.box('spring_lower_anchor',(0,.075,.40),(.10,.10,.10),arm,'moving')
m.box('spring_upper_anchor',(0,1.025,-.10),(.10,.05,.10),fixed)
# The coil follows the moving anchor exactly via sine/cosine morph bases.
lower=Vector((0,.60,.05));upper=Vector((0,1.00,-.10))
points=[];faces=[];segments=160;sides=8
axis=(upper-lower).normalized();u=Vector((1,0,0));v=axis.cross(u)
for i in range(segments+1):
    t=i/segments;angle=math.tau*6*t;r=.045*min(1,t*24,(1-t)*24)
    center=lower.lerp(upper,t)+r*(math.cos(angle)*u+math.sin(angle)*v)
    for j in range(sides):
        phi=math.tau*j/sides
        points.append(center+.006*(math.cos(phi)*u+math.sin(phi)*v))
for i in range(segments):
    for j in range(sides):
        k=(j+1)%sides;faces.append((i*sides+j,i*sides+k,(i+1)*sides+k,(i+1)*sides+j))
spring=m.mesh('J25_spring',points,faces,fixed,'coupler','deforming-spring')
spring.shape_key_add(name='Basis')
sin_key=spring.shape_key_add(name='SinTravel');sin_key.slider_min=-1
cos_key=spring.shape_key_add(name='CosTravel');cos_key.slider_max=4
# Lower anchor relative to pivot is (0,.10,.40).
for i,p in enumerate(points):
    f=1-(i//sides)/segments
    sin_key.data[i].co=m.b(p+f*Vector((0,-.40,.10)))
    cos_key.data[i].co=m.b(p+f*Vector((0,-.001,-.004)))
scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.render.fps=30;scene.frame_start=1;scene.frame_end=121
for frame,deg,spin in [(1,0,0),(31,15,90),(61,0,180),(91,-15,270),(121,0,360)]:
    q=math.radians(deg);arm.rotation_euler.x=q;arm.keyframe_insert(data_path='rotation_euler',frame=frame)
    wheel.rotation_euler.x=math.radians(spin);wheel.keyframe_insert(data_path='rotation_euler',frame=frame)
# Drivers preserve exact anchor following between source timeline keys.
for key,expression in [(sin_key,'sin(q)'),(cos_key,'100*(1-cos(q))')]:
    driver=key.driver_add('value').driver;driver.expression=expression
    var=driver.variables.new();var.name='q';var.type='SINGLE_PROP';var.targets[0].id=arm;var.targets[0].data_path='rotation_euler[0]'
scene.frame_set(1)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_distance=2.8
            area.spaces.active.region_3d.view_location=m.b((0,.6,-.1))
            area.spaces.active.shading.type='MATERIAL'
output=HERE/'models' if revision=='r1' else HERE/'models/r2'
output.mkdir(exist_ok=True,parents=True)
if revision=='r2':
    bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(output/'C46.blend'))
bpy.ops.export_scene.gltf(filepath=str(output/'C46.glb'),export_format='GLB',export_animations=False,export_morph=True,export_extras=True)
manifest={'id':'C46','status':'experimental kinematic blockout','frame':'+X right, +Y up, -Z forward; meters','pivot':[0,.50,-.35],'arm_limits_deg':[-15,15],'wheel_axis':[1,0,0],'wheel_center_arm_local':[.45,0,.55],'spring_fixed':[0,1.00,-.10],'spring_moving_arm_local':[0,.10,.40],'ports':m.PORTS,'couplings':m.PAIRS,'timeline':{'fps':30,'frames':[1,121],'duration_s':4},'collision_status':'not validated; no swept-clearance claim','omitted':['loads','spring forces','damper','retention hardware','tire deformation','ground contact simulation','game integration']}
if revision=='r2':
    manifest.update(revision='r2',collision_status='See the separate C46 R2 cross-body clearance receipt.')
(output/'C46.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Saved C46 source, neutral GLB and port manifest.')
