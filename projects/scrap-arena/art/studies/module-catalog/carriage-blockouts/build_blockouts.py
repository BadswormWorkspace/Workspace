"""Editable, isolated C04/C09 kinematic blockouts. Run with Blender --background.

All authored coordinates are meters, +X right, +Y up, -Z forward.
Dimensions are modeling proposals, never measurements of the concept sheets.
No game files are read or written. Export is neutral geometry with named bodies;
the .blend timeline additionally contains a non-physical motion demonstration.
"""
import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
OUTPUT = HERE / "models"
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
MATERIALS = {}
PORTS = []
PAIRS = []
PARTS = []


def b(p):
    return C @ Vector(p)


def material(name, color, metallic=.35, roughness=.48):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    bsdf = result.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    result.diffuse_color = (*color, 1)
    return result


def group(name, parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.empty_display_size = .08
    return obj


def mesh(name, vertices, faces, parent, finish, category='solid'):
    data = bpy.data.meshes.new(name)
    data.from_pydata([b(p) for p in vertices], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.data.materials.append(MATERIALS[finish])
    obj['body'] = parent.name
    obj['category'] = category
    PARTS.append(obj)
    return obj


def box(name, center, size, parent, finish='fixed', category='solid', basis=None):
    center = Vector(center)
    axes = basis or (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
    points = [center + sum((axes[j] * size[j] * s[j] / 2 for j in range(3)), Vector())
              for s in ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                        (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
    return mesh(name, points, [(0,3,2,1),(4,5,6,7),(0,1,5,4),
                              (1,2,6,5),(2,3,7,6),(3,0,4,7)], parent, finish, category)


def tube(name, start, end, outer, inner, parent, finish='steel', category='solid', steps=32):
    start, end = Vector(start), Vector(end)
    normal = (end - start).normalized()
    u = normal.cross(Vector((0,1,0)))
    if u.length < .1:
        u = normal.cross(Vector((0,0,1)))
    u.normalize()
    v = normal.cross(u)
    points = []
    for location, radius in ((start,outer),(end,outer),(start,inner),(end,inner)):
        for i in range(steps):
            angle = i * 2 * math.pi / steps
            points.append(location + radius * (math.cos(angle)*u + math.sin(angle)*v))
    faces = []
    for i in range(steps):
        j = (i+1) % steps
        faces.extend([(i,j,steps+j,steps+i),(2*steps+j,2*steps+i,3*steps+i,3*steps+j),
                      (j,i,2*steps+i,2*steps+j),(steps+i,steps+j,3*steps+j,3*steps+i)])
    if inner == 0:
        points = points[:2*steps] + [start, end]
        faces = []
        for i in range(steps):
            j = (i+1) % steps
            faces.extend([(i,j,steps+j,steps+i),(j,i,2*steps),(steps+i,steps+j,2*steps+1)])
    obj = mesh(name, points, faces, parent, finish, category)
    obj['tube_start'] = list(start)
    obj['tube_end'] = list(end)
    obj['outer_radius'] = outer
    obj['inner_radius'] = inner
    return obj


def port(name, p, n, u, owner, finish='socket'):
    p, n, u = Vector(p), Vector(n), Vector(u)
    x = u.cross(n)
    # 104 mm square bore, 180 mm outer width, 80 mm depth, open seating face.
    for i, (off, size) in enumerate([((-.071,0),(.038,.18,.08)),
                                    ((+.071,0),(.038,.18,.08)),
                                    ((0,-.071),(.104,.038,.08)),
                                    ((0,+.071),(.104,.038,.08))]):
        box(name + '_wall_' + str(i), p+x*off[0]+u*off[1]-n*.04,
            size, owner, finish, basis=(x,u,n))
    marker = group(name, owner)
    mat = Matrix((x, u, n)).transposed()
    marker.matrix_local = (C @ mat @ C.transposed()).to_4x4()
    marker.location = b(p)
    marker['port'] = True
    record = {'id':name, 'owner':owner.name, 'position':list(p), 'normal':list(n),
              'up':list(u), 'bore_m':.104, 'depth_m':.08}
    PORTS.append(record)
    return record


def coupling(name, host, guest, owner):
    p, n, u = (Vector(host[k]) for k in ('position','normal','up'))
    basis = (u.cross(n),u,n)
    box(name+'_insert', p+n*.02, (.10,.10,.18), owner, 'coupler', basis=basis)
    box(name+'_shoulder', p+n*.02, (.16,.16,.04), owner, 'coupler', basis=basis)
    PAIRS.append({'id':name,'host':host['id'],'guest':guest['id'],'gap_m':.04,
                  'engagement_each_end_m':.07,'retention':'unmodeled; proposal only'})


def payload(moving, case):
    out = port('carriage_output', (0,.56,0), (0,1,0), (0,0,-1), moving)
    bracket = group('J03_bracket', moving)
    inp = port('J03_input', (0,.60,0), (0,-1,0), (0,0,1), bracket)
    coupling('A00_carriage_bracket',out,inp,moving)
    box('J03_foot',(0,.71,0),(.26,.06,.24),bracket,'moving')
    box('J03_column',(0,.85,.15),(.18,.28,.14),bracket,'moving')
    # Side gussets provide a visible continuous path from foot to column.
    for x in (-.11,.11):
        box('J03_gusset', (x,.79,.06),(.04,.16,.18),bracket,'moving')
    output = port('J03_output',(0,.94,0),(0,0,-1),(0,1,0),bracket)
    weapon = group('W04_frame' if case=='C04' else 'W09_frame',bracket)
    win = port('payload_input',(0,.94,-.04),(0,0,1),(0,1,0),weapon)
    coupling('A00_bracket_payload',output,win,bracket)
    if case=='C04':
        box('W04_housing',(0,.97,-.40),(.46,.26,.56),weapon,'payload')
        box('W04_exit_tray',(0,.85,-.68),(.48,.045,.36),weapon,'steel')
        tube('W04_disc',(0,.88,-.67),(0,.91,-.67),.19,.02,weapon,'coupler')
        tube('W04_top_magazine',(0,1.10,-.32),(0,1.18,-.32),.19,.055,weapon,'steel')
    else:
        box('W09_housing',(0,.97,-.40),(.42,.28,.56),weapon,'payload')
        for x in (-.105,.105):
            tube('W09_impact_channel',(x,.97,-.67),(x,.97,-.88),.075,.046,weapon,'steel')
        box('W09_top_guard',(0,1.125,-.38),(.44,.03,.48),weapon,'moving')
    return weapon


def spring(fixed):
    # This shape key is a geometric interpolation, not a spring-force solver.
    count, sides, turns, radius, wire = 192, 8, 6, .045, .008
    points=[]
    for i in range(count+1):
        t=i/count
        angle=2*math.pi*turns*t
        r=radius*min(1,t*24,(1-t)*24)
        for j in range(sides):
            phi=2*math.pi*j/sides
            points.append((r*math.cos(angle)+wire*math.cos(phi),
                           .32+r*math.sin(angle)+wire*math.sin(phi),.22+.27*t))
    faces=[]
    for i in range(count):
        for j in range(sides):
            k=(j+1)%sides
            faces.append((i*sides+j,i*sides+k,(i+1)*sides+k,(i+1)*sides+j))
    obj=mesh('J23_return_spring',points,faces,fixed,'coupler','deforming-spring')
    obj.shape_key_add(name='Basis')
    compressed=obj.shape_key_add(name='Compressed')
    for i,vertex in enumerate(compressed.data):
        t=(i//sides)/count
        p=Vector(points[i]);p.z += .15*(1-t)
        vertex.co=b(p)
    return obj,compressed


def build(case):
    global MATERIALS,PORTS,PAIRS,PARTS
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PORTS,PAIRS,PARTS=[],[],[]
    MATERIALS={name:material(name,col) for name,col in {
        'fixed':(.17,.22,.25),'moving':(.74,.27,.055),'payload':(.29,.34,.33),
        'steel':(.34,.40,.44),'coupler':(.84,.58,.10),'socket':(.24,.30,.33),
        'fixture':(.08,.11,.14)}.items()}
    root=group(case)
    fixed=group('fixed_guide',root)
    moving=group('moving_carriage',root)
    fixture=group('chassis_fixture',root)
    axis=(1,0,0) if case=='C04' else (0,0,1)
    limits=(-.25,.25) if case=='C04' else (0,.15)
    if case=='C04':
        box('guide_backbone',(0,.17,0),(1.44,.10,.46),fixed)
        for x in (-.64,.64):
            for z in (-.19,.19):
                box('end_support',(x,.32,z),(.18,.22,.15),fixed)
        for z in (-.19,.19):
            tube('guide_rail',(-.65,.32,z),(.65,.32,z),.035,0,fixed,category='rail')
            tube('carriage_bearing',(-.21,.32,z),(.21,.32,z),.075,.041,moving,category='bearing')
        box('carriage_bridge',(0,.43,0),(.42,.10,.50),moving,'moving')
        source=port('guide_input',(-.74,.26,0),(-1,0,0),(0,1,0),fixed)
        # A backing boss ties the square input into the fixed backbone.
        box('input_backing',(-.64,.25,0),(.04,.16,.18),fixed)
        other=port('fixture_output',(-.78,.26,0),(1,0,0),(0,1,0),fixture)
        box('chassis_mount',(-.94,.26,0),(.16,.42,.34),fixture,'fixture')
        box('chassis_foot',(-.94,.03,0),(.48,.06,.68),fixture,'fixture')
    else:
        box('guide_backbone',(0,.17,.10),(.46,.10,1.10),fixed)
        for z in (-.38,.58):
            for x in (-.19,.19):
                box('end_support',(x,.32,z),(.15,.22,.16),fixed)
        for x in (-.19,.19):
            tube('guide_rail',(x,.32,-.38),(x,.32,.58),.035,0,fixed,category='rail')
            tube('carriage_bearing',(x,.32,-.19),(x,.32,.19),.075,.041,moving,category='bearing')
        box('carriage_bridge',(0,.43,0),(.50,.10,.38),moving,'moving')
        source=port('guide_input',(0,.26,.70),(0,0,1),(0,1,0),fixed)
        box('input_backing',(0,.25,.60),(.18,.16,.04),fixed)
        other=port('fixture_output',(0,.26,.74),(0,0,-1),(0,1,0),fixture)
        box('chassis_mount',(0,.26,.90),(.34,.42,.16),fixture,'fixture')
        box('chassis_foot',(0,.03,.90),(.68,.06,.48),fixture,'fixture')
        box('spring_fixed_anchor',(0,.32,.51),(.12,.12,.04),fixed,'fixed')
        box('spring_fixed_support',(0,.24,.53),(.12,.12,.08),fixed,'fixed')
        box('spring_moving_anchor',(0,.35,.21),(.12,.16,.04),moving,'moving')
    coupling('A00_fixture_guide',other,source,fixed)
    payload(moving,case)
    spr,key=spring(fixed) if case=='C09' else (None,None)
    scene=bpy.context.scene
    scene.unit_settings.system='METRIC'
    scene.render.fps=30
    scene.frame_start=1
    scene.frame_end=121
    keys=[(1,0),(31,limits[1]),(61,0),(91,limits[0]),(121,0)]
    for frame,q in keys:
        moving.location=b(Vector(axis)*q)
        moving.keyframe_insert(data_path='location',frame=frame,group='Carriage travel')
        if key:
            key.value=q/.15
            key.keyframe_insert(data_path='value',frame=frame)
    scene.frame_set(1)
    root['status']='experimental kinematic blockout; no physics validation'
    root['axis_convention']='+X right, +Y up, -Z forward in exported GLB'
    root['stroke_min_m'],root['stroke_max_m']=limits
    root['timeline_duration_s']=4.0
    root['retention']='A00 retention hardware intentionally unresolved'
    bpy.context.view_layer.update()
    report=validate_geometry(case,axis,limits,moving)
    manifest={'id':case,'status':'experimental-blockout','units':'meters',
              'coordinates':{'right':'+X','up':'+Y','forward':'-Z'},
              'moving_body':'moving_carriage','fixed_body':'fixed_guide',
              'axis':list(axis),'limits_m':list(limits),'ports':PORTS,'couplings':PAIRS,
              'spring':{'object':'J23_return_spring','morph':'Compressed','rest_length_m':.27,
                        'compressed_length_m':.12,'wire_diameter_m':.016,'turns':6,
                        'fixed_anchor':[0,.32,.49],'moving_anchor':[0,.32,.22]} if spr else None,
              'timeline':{'fps':30,'first':1,'last':121,'duration_s':4,'loop':True,
                          'model':'keyframed kinematics, not force simulation'},
              'export':'neutral GLB; viewer drives named carriage and spring morph',
              'omitted':['retention pins','manufacturing tolerances','loads and fatigue',
                         'service routing','weapon internals','dynamic physics','game integration'],
              'checks':report}
    OUTPUT.mkdir(parents=True,exist_ok=True)
    # Save a useful source viewport and select the moving body for timeline inspection.
    bpy.ops.object.select_all(action='DESELECT')
    moving.select_set(True);bpy.context.view_layer.objects.active=moving
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.region_3d.view_distance=3.0
                area.spaces.active.region_3d.view_location=b((0,.6,-.05))
                area.spaces.active.shading.type='MATERIAL'
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT/f'{case}.blend'))
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT/f'{case}.glb'),export_format='GLB',
        export_yup=True,export_animations=False,export_morph=True,export_extras=True,
        export_cameras=False,export_lights=False)
    (OUTPUT/f'{case}.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return manifest


def bounds(obj):
    # Matrix already evaluated at neutral; transform bounds back to design coordinates.
    points=[C.transposed() @ (obj.matrix_world @ Vector(c)) for c in obj.bound_box]
    return ([min(p[i] for p in points) for i in range(3)],
            [max(p[i] for p in points) for i in range(3)])


def belongs(obj,ancestor):
    while obj:
        if obj==ancestor:return True
        obj=obj.parent
    return False


def validate_geometry(case,axis,limits,moving):
    """Conservative full-travel AABB separation; bearing interfaces checked analytically.

    This proves separation for the listed rigid solids in this translation-only
    blockout, not detailed weapon internals or general moving mechanisms.
    """
    ports={p['id']:p for p in PORTS}
    for pair in PAIRS:
        a,c=ports[pair['host']],ports[pair['guest']]
        assert (Vector(c['position'])-Vector(a['position'])-Vector(a['normal'])*.04).length<1e-6
        assert Vector(a['normal']).dot(Vector(c['normal']))<-.99999
    static=[p for p in PARTS if not belongs(p,moving) and p['category']!='deforming-spring']
    dynamic=[p for p in PARTS if belongs(p,moving)]
    failures=[]; minimum=math.inf; pairs=0; exemptions=[]; bearings=[]
    for a in dynamic:
        alo,ahi=bounds(a)
        lo=[alo[i]+min(axis[i]*limits[0],axis[i]*limits[1]) for i in range(3)]
        hi=[ahi[i]+max(axis[i]*limits[0],axis[i]*limits[1]) for i in range(3)]
        for c in static:
            if a['category']=='bearing' and c['category']=='rail':
                tangent=Vector(axis)
                delta=Vector(a['tube_start'])-Vector(c['tube_start'])
                if (delta-tangent*delta.dot(tangent)).length < 1e-6:
                    gap=a['inner_radius']-c['outer_radius']
                    ends=[Vector(a['tube_start']).dot(tangent)+limits[0],
                          Vector(a['tube_end']).dot(tangent)+limits[1]]
                    rail=[Vector(c['tube_start']).dot(tangent),Vector(c['tube_end']).dot(tangent)]
                    assert gap > 0 and ends[0] >= rail[0] and ends[1] <= rail[1]
                    exemptions.append([a.name,c.name])
                    bearings.append({'bearing':a.name,'rail':c.name,'radial_gap_m':gap,
                                     'minimum_end_margin_m':min(ends[0]-rail[0],rail[1]-ends[1])})
                    continue
            blo,bhi=bounds(c)
            separation=max(blo[i]-hi[i] for i in range(3))
            separation=max(separation,max(lo[i]-bhi[i] for i in range(3)))
            pairs+=1
            if separation < .00999:failures.append({'moving':a.name,'fixed':c.name,'separation_m':separation})
            minimum=min(minimum,separation)
    return {'method':'continuous translation swept AABBs of each rigid part; 10 mm required separation',
            'rigid_pairs':pairs,'minimum_separation_m':minimum,'failures':failures,
            'bearing_rail_exemptions':exemptions,'bearings':bearings,'bearing_radial_gap_m':.006,
            'bearing_overlap_at_limits':'full bearing length stays within both rail endpoints',
            'spring_check':{'minimum_length_m':.12,'turns_times_wire_diameter_m':.096,
                            'axial_allowance_m':.024,'scope':'coil pitch estimate; ends and loads unvalidated'} if case=='C09' else None,
            'port_pairs':len(PAIRS),'result':'pass' if not failures else 'blocked'}


if __name__=='__main__':
    results=[build('C04'),build('C09')]
    (OUTPUT/'manifest.json').write_text(json.dumps(results,indent=2)+'\n')
    for result in results:
        print('BLOCKOUT',result['id'],json.dumps(result['checks']))
    if any(r['checks']['failures'] for r in results):
        raise RuntimeError('Rigid sweep check failed; inspect before publishing.')
