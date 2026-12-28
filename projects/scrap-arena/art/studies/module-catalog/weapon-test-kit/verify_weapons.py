"""Verify mount fit, two kinematic swaps and six importable game props."""

import hashlib
import importlib.util
import json
import sys
from itertools import product
from pathlib import Path

import bpy


HERE = Path(__file__).resolve().parent
MODELS = HERE / 'models'
spec = importlib.util.spec_from_file_location('payload_checks', HERE.parent / 'payload-test-kit/verify_kit.py')
payload_checks = importlib.util.module_from_spec(spec)
spec.loader.exec_module(payload_checks)
checks = payload_checks.checks


def sha(name, models=MODELS):
    return hashlib.sha256((models / name).read_bytes()).hexdigest()


def port_error(host,guest):
    host_n = checks.direction(host.parent,(0,0,-1))
    guest_n = checks.direction(guest.parent,(0,0,1))
    delta = checks.origin(guest)-checks.origin(host)
    return max((delta-host_n*.04).length,(host_n+guest_n).length)


def scan(meshes, own, fixture, code, host_connector):
    wall_prefix = code+'_rear_input_wall_'
    expected_seats = {host_connector+'_insert',host_connector+'_shoulder'}
    pairs = [(m,h) for m,h in product(sorted(own),sorted(fixture))
             if not (m.startswith(wall_prefix) and h in expected_seats)]
    return list(payload_checks.touches(meshes,pairs))


def fixture_audit(codes, source=MODELS / 'Weapon_Test_Kit.blend', scene_name=None):
    bpy.ops.wm.open_mainfile(filepath=str(source))
    if scene_name:
        bpy.context.window.scene = bpy.data.scenes[scene_name]
    meshes = checks.geometry()
    report = {}
    for code in codes:
        guest = bpy.data.objects[code+'_rear_input']
        host = bpy.data.objects[code+'_fixture_output']
        weapons = payload_checks.descendants(guest.parent.name)
        fixture = payload_checks.descendants(host.parent.name)
        error = port_error(host,guest)
        hits = scan(meshes,weapons,fixture,code,code+'_A00_preview')
        report[code] = {'fitted_alignment_error_m':error,'unexpected_contacts':hits,'mesh_count':len(weapons)}
    return report


def installed_audit(filename,code,host_name,connector,poses):
    bpy.ops.wm.open_mainfile(filepath=str(MODELS / filename))
    scene = bpy.context.scene
    guest = bpy.data.objects[code+'_rear_input']
    host = bpy.data.objects[host_name]
    assert guest.parent.parent == host.parent
    own = payload_checks.descendants(guest.parent.name)
    fixture = set(checks.geometry()) - own
    peak, hits, count = 0.0,[],0
    for pose in poses(scene):
        peak = max(peak,port_error(host,guest))
        hits.extend({'pose':pose,'parts':pair} for pair in scan(checks.geometry(),own,fixture,code,connector))
        count += 1
    return {'file':filename,'sha256':sha(filename),'pose_count':count,
            'fitted_alignment_error_m':peak,'unexpected_contacts':hits}


def c01_poses(scene):
    scene.frame_set(1)
    rig = bpy.data.objects['C01_Controls']
    rig.animation_data_clear()
    for yaw,pitch in product((-135,0,135),(-10,0,25,60)):
        rig['Yaw degrees'],rig['Pitch degrees'] = float(yaw),float(pitch)
        rig.update_tag()
        bpy.context.view_layer.update()
        yield {'yaw_deg':yaw,'pitch_deg':pitch}


def c04_poses(scene):
    for frame in range(scene.frame_start,scene.frame_end+1):
        scene.frame_set(frame)
        yield {'frame':frame}


def glb_audit(codes,fixtures,models=MODELS):
    result = {}
    for code in codes:
        file = code+'.glb'
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(models / file))
        guest = bpy.data.objects[code+'_rear_input']
        root = guest.parent
        assert root['module_id']==code and not root.parent
        assert root.location.length < 1e-5 and guest.location.length < 1e-5
        count = len(payload_checks.descendants(root.name))
        assert count==fixtures[code]['mesh_count']
        result[code] = {'mesh_count':count,'file':file,'sha256':sha(file,models)}
    return result


def verify_review_pass():
    sys.path.insert(0, str(HERE))
    import build_weapon_review as review

    fixtures = fixture_audit(review.CODES, review.OUTPUT / review.SOURCE, review.BENCH)
    for code, entry in fixtures.items():
        assert entry['fitted_alignment_error_m'] < 2e-5 and not entry['unexpected_contacts'], (code, entry)
    scenes = [scene for scene in bpy.data.scenes if 'payload' in scene]
    trials = [review.audit_scene(scene) for scene in scenes]
    assert sorted(trial['module'] for trial in trials) == sorted(review.CODES)
    report = {
        'source': review.SOURCE,
        'source_sha256': sha(review.SOURCE, review.OUTPUT),
        'fixture_tests': fixtures,
        'installed_trials': trials,
        'glb_reimports': glb_audit(review.CODES, fixtures, review.OUTPUT),
        'scope': 'Integer-frame surface contacts and W17 straight path probes on fixed chassis proxies. '
                 'Includes six W37/W32 pose combinations. No continuous sweep or in-game tests.',
    }
    (review.OUTPUT / 'weapon-model-review-verification.json').write_text(
        json.dumps(report, indent=2) + '\n', encoding='utf-8', newline='\n')
    print('weapon model review: PASS')


def verify_baseline():
    manifest = json.loads((MODELS / 'weapon-kit-manifest.json').read_text())
    codes = manifest['weapon_ids']
    fixtures = fixture_audit(codes)
    mounts = [installed_audit('C01-W01-test.blend','W01','elbow_to_W01_out','elbow_to_W01',c01_poses),
              installed_audit('C04-W04-test.blend','W04','J03_output','A00_bracket_payload',c04_poses)]
    report = {'kit_sha256':sha('Weapon_Test_Kit.blend'),'fixture_tests':fixtures,
              'installed_tests':mounts,'glb_reimports':glb_audit(codes,fixtures),
              'scope':'static fixture and sampled kinematic checks on fictional visual props'}
    (MODELS / 'weapon-kit-verification.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report))
    for entry in [*fixtures.values(),*mounts]:
        assert entry['fitted_alignment_error_m'] < 2e-5 and not entry['unexpected_contacts'],entry


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if args == ['--review-pass']:
        verify_review_pass()
    elif not args:
        verify_baseline()
    else:
        raise SystemExit('Usage: blender -b --python-exit-code 1 --python verify_weapons.py [-- --review-pass]')
