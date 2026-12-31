"""How far down a first-person eye sees before its own machine is in the way.

Run from the repository root. Reads the player's machines and their modules from
the game's data and treats every cube as a full box; the models are thinner. The
eye turns with the turret about the turret's axis. "ahead" is with the hull
facing the same way, "worst" the least over a full turn, in steps of 15 degrees.
Angles are the first whole degree below level at which the view's middle meets
the machine; 56 means never, the view stops at 55.
"""
import math
import re
D='projects/scrap-arena/game/data/'
def cubes(t):
    s=open(D+f'modules/{t}.tres').read(); m=re.search(r'^cubes = .*$',s,re.M)
    return [tuple(map(int,x)) for x in re.findall(r'Vector3i\((-?\d+), (-?\d+), (-?\d+)\)',m[0])] if m else [(0,0,0)]
def rot(c,f):
    x,y,z=c
    return {(0,-1):(x,y,z),(0,1):(-x,y,-z),(1,0):(-z,y,x),(-1,0):(z,y,-x)}[(f[0],f[2])]
def load(n):
    s=open(D+f'robots/{n}.tres').read(); out=[]
    for l in s.splitlines():
        m=re.match(r'\{"type": &"(\w+)"',l)
        if not m: continue
        v=lambda k:(lambda q:tuple(map(int,q.groups())) if q else None)(re.search(rf'"{k}": Vector3i\((-?\d+), (-?\d+), (-?\d+)\)',l))
        c,f,mt=v('cell'),v('facing') or (0,0,-1),v('mount')
        out.append((m[1],[tuple(a+b for a,b in zip(c,rot(q,f))) for q in cubes(m[1])],mt))
    return out
H=.5
def hit(o,d,boxes):
    for lo,hi in boxes:
        t0,t1=0,1e9
        for i in range(3):
            if abs(d[i])<1e-9:
                if not lo[i]<=o[i]<=hi[i]: t0=1;t1=0;break
                continue
            a,b=(lo[i]-o[i])/d[i],(hi[i]-o[i])/d[i]
            t0=max(t0,min(a,b)); t1=min(t1,max(a,b))
        if t0<=t1: return True
    return False
for n in ('vehicle','tank'):
    ms=load(n); allc=[c for _,cs,_ in ms for c in cs]
    top=(max(c[1] for c in allc)+1)*H
    core=[c for t,cs,_ in ms if t=='core' for c in cs]
    cx=sum(c[0]+.5 for c in core)/len(core)*H; cz=sum(c[2]+.5 for c in core)/len(core)*H
    joint={t:cs for t,cs,m in ms if 'turret_ring' in t or t=='vehicle_turret'}
    print(n,'top',top,'core',(round(cx,2),round(cz,2)),'x',min(c[0] for c in allc)*H,(max(c[0] for c in allc)+1)*H,'z',min(c[2] for c in allc)*H,(max(c[2] for c in allc)+1)*H)
    for t,cs,m in ms: print('  ',t,[(min(c[i] for c in cs)*H,(max(c[i] for c in cs)+1)*H) for i in range(3)],'mounted' if m else '')
    jc=next(iter(joint.values())); jx=sum(c[0]+.5 for c in jc)/len(jc)*H; jz=sum(c[2]+.5 for c in jc)/len(jc)*H
    print('  joint axis',jx,jz)
    for side in (0,.75,1,1.25):
        for up in (.25,.5,.75,1):
            res=[]
            for yawd in range(0,360,15):
                y=math.radians(yawd)
                # In the turret's frame: the view looks along -Z, the hull turns.
                bx=[]
                for t,cs,m in ms:
                    for c in cs:
                        if m: bx.append((tuple(v*H for v in c),tuple((v+1)*H for v in c)))
                hull=[c for t,cs,m in ms if not m for c in cs]
                hb=[(tuple(v*H for v in c),tuple((v+1)*H for v in c)) for c in hull]
                o=(jx-side,top+up,jz)
                def torot(p,vec=False):
                    x,yy,z=p
                    if not vec: x-=jx; z-=jz
                    r=(x*math.cos(y)+z*math.sin(y),yy,-x*math.sin(y)+z*math.cos(y))
                    return r if vec else (r[0]+jx,yy,r[2]+jz)
                p=0
                while p<56:
                    d=(0,-math.sin(math.radians(p)),-math.cos(math.radians(p)))
                    if hit(o,d,bx) or hit(torot(o),torot(d,True),hb): break
                    p+=1
                res.append(p)
            print('  side',side,'up',up,'ahead',res[0],'worst',min(res),'ground ahead m',round((top+up)/math.tan(math.radians(max(res[0],1))),1),'worst',round((top+up)/math.tan(math.radians(max(min(res),1))),1))

# The driver's eye in the vehicle's cabin: its own cabin left out, since from
# inside it is windows, posts and roof. Hull ahead, the view straight ahead.
rest=[(tuple(v*H for v in c),tuple((v+1)*H for v in c)) for t,cs,_ in load('vehicle') if t!='vehicle_cabin' for c in cs]
for height in (2.0,2.15,2.25):
    o=(-.6,height,0.0)
    if any(all(a<v<b for a,v,b in zip(lo,o,hi)) for lo,hi in rest):
        print('driver',height,'inside another module'); continue
    p=0
    while p<56 and not hit(o,(0,-math.sin(math.radians(p)),-math.cos(math.radians(p))),rest): p+=1
    print('driver',height,'down to',p,'ground m',round(height/math.tan(math.radians(max(p,1))),1),'roof edge at',round(math.degrees(math.atan((2.5-height)/1.0)),1),'up')
