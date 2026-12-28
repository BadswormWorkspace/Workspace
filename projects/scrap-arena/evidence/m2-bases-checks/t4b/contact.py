"""Which parts of a base touch, at the design placement (each type at its
origin), run as blender -b -P contact.py -- <blend> <base>, e.g. r03. Only the
drawn parts count (objects with a material slot), not proxies or occupancy
shapes. Two rules: within each module every part
is connected to the others by parts within 0.005 m of each other; and the
whole base is connected by parts within 0.010 m, which lets modules meet
across the seams their cells leave between them. Prints each group that
breaks a rule, with its nearest neighbours."""
import sys
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

blend, base = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=blend)
WITHIN, ACROSS = 0.005, 0.010
parts = {}
for obj in bpy.data.objects:
    if obj.type != "MESH" or "slot" not in obj or not obj.name.startswith(base + "_"):
        continue
    verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
    if not verts:
        continue
    lo = Vector([min(v[i] for v in verts) for i in range(3)])
    hi = Vector([max(v[i] for v in verts) for i in range(3)])
    parts[obj.name] = (verts, BVHTree.FromPolygons(verts, [tuple(p.vertices) for p in obj.data.polygons]), lo, hi)
names = sorted(parts)
print("parts", len(names))


def gap(a, b, limit=0.3):
    va, ta, la, ha = parts[a]
    vb, tb, lb, hb = parts[b]
    box = max(max(la[k] - hb[k], lb[k] - ha[k], 0.0) for k in range(3))
    if box > limit:
        return box
    if ta.overlap(tb):
        return 0.0
    return min(min(tb.find_nearest(v)[3] for v in va), min(ta.find_nearest(v)[3] for v in vb))


gaps = {}
for i, a in enumerate(names):
    for b in names[i + 1:]:
        gaps[(a, b)] = gaps[(b, a)] = gap(a, b)


def groups(members, limit):
    seen, out = set(), []
    for n in members:
        if n in seen:
            continue
        stack, group = [n], []
        seen.add(n)
        while stack:
            m = stack.pop()
            group.append(m)
            for k in members:
                if k not in seen and gaps[(m, k)] <= limit:
                    seen.add(k)
                    stack.append(k)
        out.append(sorted(group))
    return out


ok = True
for t in sorted({n.split(".")[0] for n in names}):
    members = [n for n in names if n.startswith(t + ".")]
    gs = groups(members, WITHIN)
    if len(gs) == 1:
        print(f"PASS {t}: its {len(members)} parts are connected within {WITHIN} m")
        continue
    ok = False
    for g in gs:
        rest = [n for n in members if n not in g]
        d, a, b = min((gaps[(a, b)], a, b) for a in g for b in rest)
        print(f"FAIL {t}: group of {len(g)} from {g[0]}, nearest {a} - {b} {d:.4f} m")
gs = groups(names, ACROSS)
if len(gs) == 1:
    print(f"PASS base: all {len(names)} parts are connected within {ACROSS} m")
else:
    ok = False
    for g in gs:
        print("FAIL base: separate group", g)
seams = sorted((d, a, b) for (a, b), d in gaps.items()
               if a < b and a.split(".")[0] != b.split(".")[0] and WITHIN < d <= ACROSS)
for d, a, b in seams:
    print(f"seam {a} - {b} {d:.4f} m")
print(f"contact {base}: PASS" if ok else f"contact {base}: FAIL")
