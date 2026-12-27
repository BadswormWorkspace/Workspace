"""Reopen source timelines and compare clean GLB reimports at travel endpoints."""
import json
import shutil
import tempfile
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree

HERE=Path(__file__).resolve().parent
MODELS=HERE/'models'
TOLERANCE=1e-5


def design(v):
    return Vector((v.x,v.z,-v.y))


def blender(v):
    return Vector((v[0],-v[2],v[1]))


def geometry():
    graph=bpy.context.evaluated_depsgraph_get()
    result={}
    for obj in bpy.context.scene.objects:
        if obj.type!='MESH':continue
        evaluated=obj.evaluated_get(graph)
        mesh=evaluated.to_mesh()
        result[obj.name]=[design(evaluated.matrix_world@v.co) for v in mesh.vertices]
        evaluated.to_mesh_clear()
    return result


def error_between(source,target):
    assert set(source)==set(target),'Export mesh names changed'
    worst=0
    # Both directions: glTF may split vertices at seams but cannot omit geometry.
    for left,right in ((source,target),(target,source)):
        for name,points in left.items():
            tree=KDTree(len(right[name]))
            for i,p in enumerate(right[name]):tree.insert(p,i)
            tree.balance()
            for p in points:worst=max(worst,tree.find(p)[2])
    assert worst<TOLERANCE,f'Export positional error: {worst}'
    return worst


def verify(case):
    manifest=json.loads((MODELS/f'{case}.json').read_text())
    bpy.ops.wm.open_mainfile(filepath=str(MODELS/f'{case}.blend'))
    scene=bpy.context.scene
    assert (scene.frame_start,scene.frame_end,scene.render.fps)==(1,121,30)
    positions=[]
    fixed=bpy.data.objects['guide_input']
    fixed_initial=design(fixed.matrix_world.translation)
    for frame in range(1,122):
        scene.frame_set(frame)
        q=design(bpy.data.objects['moving_carriage'].location).dot(Vector(manifest['axis']))
        assert manifest['limits_m'][0]-TOLERANCE<=q<=manifest['limits_m'][1]+TOLERANCE
        positions.append(q)
        assert (design(fixed.matrix_world.translation)-fixed_initial).length<TOLERANCE
        for pair in manifest['couplings']:
            host=bpy.data.objects[pair['host']];guest=bpy.data.objects[pair['guest']]
            normal=design(host.matrix_world.to_3x3()@blender((0,0,1))).normalized()
            other=design(guest.matrix_world.to_3x3()@blender((0,0,1))).normalized()
            gap=design(guest.matrix_world.translation-host.matrix_world.translation)
            assert (gap-normal*.04).length<TOLERANCE and normal.dot(other)<-.99999
        for name in ['carriage_output','J03_input','J03_output','payload_input']:
            origin=next(p['position'] for p in manifest['ports'] if p['id']==name)
            expected=Vector(origin)+Vector(manifest['axis'])*q
            assert (design(bpy.data.objects[name].matrix_world.translation)-expected).length<TOLERANCE
    assert abs(max(positions)-manifest['limits_m'][1])<TOLERANCE
    assert abs(min(positions)-manifest['limits_m'][0])<TOLERANCE
    source={}
    samples=[(1,0),(31,manifest['limits_m'][1])]
    if case=='C04':samples.append((91,manifest['limits_m'][0]))
    for frame,q in samples:
        scene.frame_set(frame);source[q]=geometry()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with tempfile.TemporaryDirectory(prefix='scrap-carriage-import-') as temporary:
        exported=Path(temporary)/f'{case}.glb'
        shutil.copy2(MODELS/f'{case}.glb',exported)
        bpy.ops.import_scene.gltf(filepath=str(exported))
        mesh_count=sum(o.type=='MESH' for o in bpy.context.scene.objects)
        errors=[]
        spring_ends=[]
        for _,q in samples:
            bpy.data.objects['moving_carriage'].location=blender(Vector(manifest['axis'])*q)
            if case=='C09':
                bpy.data.objects['J23_return_spring'].data.shape_keys.key_blocks['Compressed'].value=q/.15
            bpy.context.view_layer.update()
            imported=geometry()
            errors.append(error_between(source[q],imported))
            if case=='C09':
                points=imported['J23_return_spring']
                ends=(min(p.z for p in points),max(p.z for p in points))
                assert abs(ends[0]-(.22+q))<TOLERANCE and abs(ends[1]-.49)<TOLERANCE
                spring_ends.append({'q_m':q,'moving_end_z':ends[0],'fixed_end_z':ends[1]})
    return {'id':case,'result':'pass','source_frames_checked':121,'ports_checked_per_frame':6,
            'duration_s':4,'neutral_and_endpoint_export_poses':len(samples),
            'meshes':mesh_count,'max_world_vertex_error_m':max(errors),
            'tolerance_m':TOLERANCE,'spring_endpoints':spring_ends,
            'scope':'source timeline evaluation and copied GLB reimport; no dynamic simulation'}


if __name__=='__main__':
    results=[verify(case) for case in ['C04','C09']]
    (HERE/'verification.json').write_text(json.dumps(results,indent=2)+'\n')
    print('VERIFIED',json.dumps(results))
