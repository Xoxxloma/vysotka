"""Hand-built Tier 3 courier. Run with Blender 4.2 -b --factory-startup -P tools/models/courier.py
Smooth shading (the faceted first probe is kept in assets/characters/courier/faceted as history).
-- --out <dir> writes the model and renders there instead of the asset folder."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

out = Path(__file__).resolve().parents[2] / 'assets/characters/courier'
if '--out' in sys.argv:
    out = Path(sys.argv[sys.argv.index('--out')+1])
    out.mkdir(parents=True,exist_ok=True)
kit.smooth=True
case.key='DispatchCase'

# Art bible 1, «Враги — монстры, а не люди», and the author's line «худой, бегает
# вдвое быстрее»: a lanky runner - long thin legs, a narrow chest, a small head,
# a case the size of his torso. The body is modelled at plain proportions below
# and moved here, joint by joint (kit.reshape).
LEG,ARM,HEAD=1.24,1.1,.8
LIFT=85*(LEG-1)
TORSO=(.82,.86,1)
def squeezed(p): return V((p[0]*TORSO[0],p[1]*TORSO[1],p[2]+LIFT))
for b in ('Hips','Spine','Spine1','Spine2','Neck'):
    kit.reshape[b]=(V((0,0,0)),Z*LIFT,TORSO)
kit.reshape['Head']=(V((0,-4,157)),squeezed((0,-4,157)),(HEAD,)*3)
for s,side in [(-1,'Right'),(1,'Left')]:
    shoulder=squeezed((23*s,0,142))
    kit.reshape[side+'Arm']=(V((23*s,0,142)),shoulder,(.82,.82,ARM))
    elbow=shoulder-Z*31*ARM
    kit.reshape[side+'ForeArm']=(V((23*s,0,111)),elbow,(.85,.85,ARM))
    kit.reshape[side+'Hand']=(V((23*s,0,84)),elbow-Z*27*ARM,(1,1,1))
    hip=V((7.5*s,0,94+LIFT))
    kit.reshape[side+'UpLeg']=(V((9*s,0,94)),hip,(.78,.8,LEG))
    kit.reshape[side+'Leg']=(V((9*s,0,51)),hip-Z*43*LEG,(.78,.8,LEG))
    kit.reshape[side+'Foot']=(V((9*s,0,9)),V((7.5*s,0,9)),(.95,1,1))
# The case about the hand that holds it: near the first probe's size (the author,
# 16 Dec: x1.32 «слишком огромный ... нелепо»), a little thicker so its top edge,
# which the game's camera sees, still reads (x1.55 read as a barrel).
kit.reshape['DispatchCase']=(V((-23,0,84)),kit.reshape['RightHand'][1],(1.2,1.05,1.05))
def at(key,p): return kit.reshaped(key,p)
# Trouser yoke, belt, tucked shirt and frayed tails.
frame('Hips')
rings([(89,14,9),(94,17,11),(101,15,10),(105,14,10)],pants,14,.45)
rings([(100,15.7,11),(105,15.5,10.8)],black,16)
box((0,-11,102.5),(7,1.9,4.6),steel,.4)
box((0,-12,102.5),(5,.3,2.7),ink)
for s in (-1,1):
    box((8*s,-9.6,102.6),(2,2,6),pants,.3,rot(25*s,'Z'))
    plate((s*12,-8,97),5,7,1,.6,rubber,rot(37*s,'Z'))

frame('Spine')
rings([(104,14,10),(106,17,11),(109,15,10),(111,18,11),(114,16,10.7),(120,17,11.3),(125,18,12)],shirt,16,1)
for s in (-1,1):
    panel([(s*14,-6,111),(s*18,-3,109),(s*22,2,99),(s*19,3,101),
           (s*19,5,96),(s*15,6,104),(s*11,5,111)],(0,.7,0),shirt)
frame('Spine2')
rings([(118,16.9,11.5),(124,18.3,12),(135,21,13),(141,22,12),(146,24,10),
       (148,19,8.5),(151,7,7)],shirt,16,.55)
rings([(145,6.6,7),(151,6.3,6.4,-1),(159,6,6,-3),(162,7.3,7,-4)],skin)
for s in (-1,1):
    panel([(s*7,-6,154),(s*11,-10,148),(s*8,-15,140),(s*1,-14,145)],(0,1.5,0),fold)
    panel([(s*7,-6.5,154),(s*10.4,-10.7,148),(s*8,-15.7,141),
           (s*2,-14.5,145)],(0,1,0),'D7D2C9')
    # shoulder braces
    cable([(s*15,-11.8,130),(s*16,-10.9,142),(s*16,-8,148),(s*16,-2,150),
           (s*16,5,149),(s*15,11,142),(s*14,12,124)],3.05,black,8)
    box((s*16,-13,141),(6,2,3.8),steel,.33)
    box((s*16,-14.1,141),(4,.55,2),ink)
    # chest shells and riveted plackets
    R=rot(16*s,'Z')
    p=V((11.3*s,-11.4,129))
    plate(p,16,20,6,3,black,R)
    plate(p-R@(Y*3.1),15,18,1,2.7,slate,R)
    for dx in [-5.7,5.7]:
        for z in (-5.8,5.8):
            bolt(p+R@V((dx,-3.65,z)),.51)
    for z in [122,129]:
        box((17.4*s,0,z),(3.3,18,4.4),black,.45)
        box((18.8*s,0,z),(1.2,6,4.4),steel,.49)
    if s<0:
        plate(p-R@(Y*4),10,6,.8,1,ink,R)
        box(p-R@(Y*4.5),(8.7,.3,4.5),lamp,0,R)
        for k in range(3):
            box(p+R@V((-1,-4.75,k-1)),(4+k,.1,.36),steel,0,R)
    else:
        rod(p-R@(Y*3.6),p-R@(Y*4.5),3,ink,8)
        rod(p-R@(Y*4.5),p-R@(Y*4.8),2.45,badge,8)
        cable([p+R@V((x,-4.95,z)) for x,z in [(-1.5,0),(-.65,-1),(1.4,1.3)]],.36,black,4)
# rear junction
plate((0,11,133),27,21,9,3,black)
plate((0,15,133),25,19,3,3,iron)
plate((0,16.7,134),18,12,.8,2,rubber)
for z in [130,133,136,139]: box((0,17.2,z),(14,.6,1.1),ink)
for s in (-1,1):
    cable([(s*10,13,139),(s*11,15,148),(s*9,13,153),(s*6,7,157),(s*5,1,159)],1.35,black)
    box((s*10,16.6,127),(1.6,.6,2.8),red)
# tie draped across front, with kinked tail
rings([(139,1.6,1.2,-16),(143,3.5,1.8,-15),(145,3.2,1.5,-14)],black,6)
loft([[(x-w,y,z),(x,y-1.1,z),(x+w,y,z),(x,y+.6,z)] for x,y,z,w in
      [(0,-16,141,1.6),(.2,-17,134,2),(1,-18,123,2.9),(5,-20,113,3.6),
       (7,-18,106,4.1),(8,-16,102,.2)]],rubber,lambda i,j:(black if j==0 else rubber,1))

# Five-lens reconnaissance hood with segmented cranium, ear cups and respirator.
frame('Head',(0,-5,169))
rings([(-13,6,7,-1),(-9,9,9.3),(-1,11,11),(5,10.5,10.8),(9,8.8,9),(12,5,5),(12.8,1,1)],iron,16)
rings([(1,11.3,11.5),(5,11,11.2),(9.6,9,9.4),(12.5,5.6,6.1),(13.8,2.3,2.9)],steel,16)
rings([(.3,11.4,11.6),(1.6,11.5,11.7)],black,16)
for s in (-1,1):
    cable([(s*6,-9.8,1.4),(s*6,-9.1,6),(s*6,-6.8,10),(s*6,-2,12.4),
           (s*6,4,11.7),(s*6,8.6,7),(s*6,9.7,1.5)],.32,ink,5)
    for u,v,r,c in [(8,11.4,7,ink),(11.4,12.5,5.9,bone),(12.5,13,4.6,iron),
                    (13,13.3,3.4,black),(13.3,13.7,2.1,steel)]:
        rod((u*s,0,-1),(v*s,0,-1),r,c,12)
    cable([(s*12,0,-4),(s*10,-3,-9),(s*7,-8,-12),(s*4,-11,-12)],1.8,black)
    for a in [25,65,112,150]:
        u=V((s*cos(radians(a)),sin(radians(a)),0))
        rod(u*10.7+Z*5,u*11.4+Z*5,.43,ink,5)
plate((0,-8,-3),19,15,7,4,rubber)
plate((0,-10,-10),10.5,9,5,1.8,steel)
plate((0,-12.7,-10),8,6,1,1.1,ink)
for x in (-2.6,-.9,.9,2.6):
    box((x,-13.35,-10),(1.1,.5,5),iron)
for x,z,r in [(-5.65,-2,5.1),(5.65,-2,5.1),(0,5,4.1),(-8.1,5,2.5),(8.1,5,2.5)]:
    p=V((x,-9 if abs(x)>7 else -10,z))
    u=V((x*.032,-1,.035*z)).normalized()
    for a,b,w,c in [(-.68,.73,1,ink),(.68,.95,.93,steel),(.95,1.03,.82,edge),
                    (1.03,1.09,.73,black),(1.09,1.12,.55,eye)]:
        rod(p+u*a*r,p+u*b*r,w*r,c,12 if r>3 else 8)
    h=p+u*1.13*r+V((-.14,0,.18))*r
    rod(h-u*.14,h+u*.18,r*.14,polish,6)
bolt((0,-12,0),.7,badge)

# Limbs use their own rigid pivots. A single articulated shin, as in concept A.
for s,side in [(-1,'Right'),(1,'Left')]:
    frame(side+'UpLeg',(s*9,0,94))
    rings([(-44,6.8,7.8),(-42,8,8),(-39,7,7),(-37,8.5,8),(-32,7.6,8.3),
           (-23,8,9),(-18,8.7,9),(-16,8,8.8),(-6,9,10),(4,8.9,10)],pants,12,.87)
    cable([(s*x,1,z) for x,z in [(8.8,-5),(8.2,-14),(7.7,-30),(7.2,-38)]],.41,black,4)
    for k in range(8 if s>0 else 0):
        a=k*tau/8
        u=V((cos(a),sin(a),0))
        v=Z.cross(u)
        p=u*7.7-Z*41
        panel([p-3*v+Z*2,p+2*v+Z*2,p+u*1.6+Z*random.uniform(-7,-3)],-u*.7,pants)
    frame(side+'Leg',(s*9,0,51))
    if s>0:
        rod((-6,0,0),(6,0,0),6.9,ink,12)
        for t in [-1,1]:
            rod((t*6,0,0),(t*7,0,0),5.2,steel,10)
            rod((t*7,0,0),(t*7.5,0,0),3.7,iron,10)
        plate((0,-5,-.4),9,11,4,2,slate)
        plate((0,-7.2,-.4),6.4,8,1,1.3,steel)
        for t in [-1,1]:
            a=V((t*3.1,-.3,-4))
            b=V((t*2,-.5,-39))
            rod(a,b,1.4,edge)
            rod(a,a.lerp(b,.56),2.45,iron,8,2.1)
            for k in (.12,.54,.88):
                rod(a.lerp(b,k),a.lerp(b,k+.07),2.49,black)
        panel([(-5,-3,-5),(5,-3,-5),(4,-3,-13),(0,-3,-18),(-4,-3,-13)],(0,2,0),iron)
        cable([(4,2,-4),(6,5,-12),(6,7,-22),(4,7,-31),(3,2,-40)],.95,ink)
        cable([(-4,1,-4),(-5,3,-12),(-6,4,-28),(-3,1,-41)],.67,red)
        rod((-5,0,-41),(5,0,-41),4.4,black,10)
        for t in [-1,1]:
            rod((5*t,0,-41),(5.5*t,0,-41),2.9,steel)
            rod((5.5*t,0,-41),(6*t,0,-41),1.8,ink)
            rod((t*3,-2,-12),(t*2,-2,-36),.79,edge)
    else:
        rings([(-43,6,6),(-39,6.8,7.5),(-36,6.4,6),(-34,7.6,7.5),
               (-31,6.1,6.7),(-27,6.4,7.3),(-16,7.6,8,1),(-9,7.3,7.8),
               (-5,6.7,7.3),(-1,7.4,8),(3,6.4,7.4)],pants,12,.95)
    frame(side+'Foot',(s*9,0,9))
    rings([(-9,6.3,14,-5),(-8.1,7.3,14.9,-5),(-5.4,7.2,14.9,-5)],ink,12)
    rings([(-5.5,7.1,14.6,-5),(-2.2,6.9,14,-5),(-.3,6.1,11,-3.3),
           (2.5,5.6,7.6,-.6),(5,5.7,6.2)],iron if s>0 else rubber,12)
    plate((0,-12,-2.5),11,10,3,2,slate if s>0 else black,rot(-77))
    for k in range(3):
        box((0,-5.7-1.6*k,3.8-1.32*k),(8,.9,1),black if s>0 else iron,0,rot(-28))
    frame(side+'Arm',(s*23,0,142))
    rings([(-20,6.7,7),(-17,7.4,7.6),(-15,6,6.7),(-12,7.7,7.2),
           (-5,7.4,8),(-1,8.4,8.3),(3,7.3,7.3),(5.6,4.4,5)],shirt,12,.78)
    rings([(-30,4.4,4.5),(-21,5.6,5.7),(-16,6.3,6.6)],skin,10,.5)
    rings([(-31,5.1,5),(-27,5.4,5)],black,10)
    for k in range(10):
        a=tau*k/10
        u=V((cos(a),sin(a),0))
        v=Z.cross(u)
        p=u*7-Z*18.6
        panel([p-2.6*v,p+2.6*v,p+u*random.uniform(-1,2.6)+Z*random.uniform(-8,-2)],-u*.5,shirt)
    # torn patch
    panel([(-4,-7.2,-5),(1,-8.7,-8),(3,-7.7,-6),(4,-7.8,-13),(-2,-8,-11)],(0,1,0),fold)
    frame(side+'ForeArm',(s*23,0,111))
    rod((-5,0,0),(5,0,0),5.4,ink,10)
    for t in [-1,1]:
        rod((t*5,0,0),(t*5.7,0,0),4,steel,10)
        rod((t*5.7,0,0),(t*6,0,0),2.7,rubber)
    rod((0,0,-3),(0,0,-27),2.2,steel)
    for t in [-1,1]:
        rod((t*3,0,-3),(t*2.7,0,-26),1.25,edge,6)
        rod((t*3,0,-3),(t*2.85,0,-13),1.9,iron,6)
        rod((t*3,0,-11),(t*2.85,0,-13),2.1,black,6)
    panel([(-4,-2,-2),(4,-2,-2),(3.8,-2,-9),(1.6,-2,-14),(-1.6,-2,-14),(-4,-2,-9)],(0,1.7,0),iron)
    box((0,-2.3,-7),(3,.7,7),ink)
    cable([(s*3,2,0),(s*5,5,-4),(s*6,6,-11),(s*4,4,-17),(s*2,2,-24)],.95,ink)
    cable([(s*2,-.5,-3),(s*1,-3,-9),(s*1,-3,-22),(s*1,0,-26)],.61,red)
    rod((0,0,-24),(0,0,-27),4.7,black)
    rod((0,0,-26),(0,0,-28),4.1,steel)
    frame(side+'Hand',(s*23,0,84))
    rings([(-10,4.1,5.5),(-5.5,4.4,5.8),(-2,3.6,4),(1,3.5,3.6)],skin,8)
    box((s*3,0,-7),(2.6,9.8,6.5),iron,.9)
    for k in range(4):
        y=(k-1.5)*2.65
        cable([(s*3.4,y,-7),(s*3.5,y,-11),(s*2.3,y,-13.6),(s*-1.7,y,-13.6),
               (s*-2.7,y,-11.2)],1.42,black,6)
        box((s*3.9,y,-10.1),(2.4,2.3,3.5),steel,.36)
        box((s*1.2,y,-14.5),(3,2.25,1.5),iron)
    cable([(-s*2.6,-2,-6),(-s*4,-4,-8),(-s*3.5,-5,-11),(-s*2,-3,-12)],1.9,iron)

# Lockable terminal case. Local +X along the long side, face toward character's right.
frame('RightHand',(-23,0,84),rot(-90,'Z'),case)
cable([(-10,0,-21),(-10,0,-13),(-8,0,-11),(8,0,-11),(10,0,-13),(10,0,-21)],1.48,steel,8)
rod((-6,0,-11),(6,0,-11),1.82,ink)
for s in [-1,1]:
    box((10*s,0,-20),(6,6,4),iron,.7)
plate((0,0,-40),67,42,14,4,iron)
plate((0,0,-40),68,43,2.4,4,ink)
for s in [-1,1]:
    R=rot(180 if s==1 else 0,'Z')
    frame('RightHand',(-23,0,84),rot(-90,'Z')@R,case)
    plate((0,-7,-40),65,40,1.8,4,steel)
    plate((0,-8,-40),60,36,1.1,3,iron)
    plate((0,-8.7,-40),55,34,.6,2,slate)
    if s>0:
        plate((0,-9,-40),39,24,1,2.4,rubber)
        for z in (-33,-37,-41,-45):
            box((0,-9.6,z),(31,1,1.3),iron)
        box((33.6,0,-40),(1.3,11,26),rubber,.5)
        continue
    for t in [-1,1]:
        for v in [-1,1]:
            plate((t*28,-6.5,-40+16*v),12,11,4.7,2.5,rubber)
            plate((t*28,-8.9,-40+16*v),11,10,1,2.4,steel)
            bolt((t*29,-9.6,-40+17*v),.82)
        box((t*24,-9.2,-40),(1,.5,20),lamp)
        box((t*19,-3,-19),(6,7,2.3),black,.5)
        box((t*19,-3,-17.9),(5,5,.9),steel)
        plate((t*15,-9.2,-39),14,28,1,1.8,ink)
        plate((t*15,-9.9,-35.6),11.7,17,.6,.8,edge)
        box((t*15,-10.25,-35.6),(10.2,.3,15.7),lamp)
        for k,w in enumerate([6,3,8,7,8,6,4]):
            box((t*15-4+w/2,-10.5,-30-k*1.65),(w,.18,.55),slate)
        box((t*15,-10,-48.4),(10,.6,5),edge)
        for j in [-1,0,1]:
            box((t*15+2.7*j,-10.5,-48.4),(1.6,.6,2.7),lamp)
    for z in (-30,-49.5):
        plate((0,-9.6,z),14,13,1.8,1.3,iron)
        for j in (-1,0,1):
            box((0,-10.6,z+3*j),(11,.6,1.6),ink)
            box((0,-11,z+3*j+.76),(11,.45,.44),steel)
    for j in [-1,1]:
        bolt((j*5,-9.2,-39),.72)
    box((33.6,0,-40),(1.3,11,26),rubber,.5)
    box((34.3,0,-35),(.5,8,10),lamp)
    for j in range(4): box((34.3,0,-44-j*2),(.55,8,.95),ink)
    box((0,-4,-18.96),(29,1,.34),lamp)
    box((0,-7.4,-20.3),(38,1.3,1.25),lamp)
    for k in range(5):
        box((34.62,0,-32.5-1.3*k),(.16,4+k%3,.38),steel)

# Bind in an A pose. Keep each metal assembly on just one joint.
add('Hips',at('Hips',(0,0,94)),at('Hips',(0,0,104)))
add('Spine',at('Spine',(0,0,104)),at('Spine',(0,0,113)),'Hips')
add('Spine1',at('Spine1',(0,0,113)),at('Spine1',(0,0,121)),'Spine')
add('Spine2',at('Spine2',(0,0,121)),at('Spine2',(0,0,149)),'Spine1')
add('Neck',at('Neck',(0,0,149)),at('Head',(0,-4,157)),'Spine2')
add('Head',at('Head',(0,-4,157)),at('Head',(0,-5,182)),'Neck')
for s,side in [(-1,'Right'),(1,'Left')]:
    shoulder=at(side+'Arm',(23*s,0,142))
    add(side+'Shoulder',at('Spine2',(6*s,0,142)),shoulder,'Spine2')
    rest=rot(-s*29,'Y')
    def arm(p): return shoulder+rest@(p-shoulder)
    elbow=at(side+'ForeArm',(23*s,0,111))
    wrist=at(side+'Hand',(23*s,0,84))
    add(side+'Arm',shoulder,arm(elbow),side+'Shoulder')
    add(side+'ForeArm',arm(elbow),arm(wrist),side+'Arm')
    add(side+'Hand',arm(wrist),arm(at(side+'Hand',(23*s,0,71))),side+'ForeArm')
    for part in (body,case):
        for i,joint_name in enumerate(part.bones):
            if joint_name in (side+'Arm',side+'ForeArm',side+'Hand'):
                part.verts[i]=shoulder*.01+rest@(part.verts[i]-shoulder*.01)
    def leg(bone,z,y=0): return at(side+bone,(9*s,y,z))
    add(side+'UpLeg',leg('UpLeg',94),leg('UpLeg',51),'Hips')
    add(side+'Leg',leg('Leg',51),leg('Leg',9),side+'UpLeg')
    add(side+'Foot',leg('Foot',9),leg('Foot',3,-13),side+'Leg')
    add(side+'ToeBase',leg('Foot',3,-13),leg('Foot',3,-19),side+'Foot')

rig=skeleton('Courier')
char=body.build('Uniform')
bag=case.build('DispatchCase')
for obj in (char,bag):
    obj.parent=rig
    obj.modifiers.new('Skin','ARMATURE').object=rig
paint([char,bag],'Courier')
# A single stride for review, computed from the two ankle trajectories.
scene.render.fps=24
scene.frame_start,scene.frame_end=1,17
def stride(f):
    scene.frame_set(f)
    phase=tau*(f-1)/16
    # front landing, loaded, push, lift, recovery and reach
    cycle=[(-34,10,-6),(-11,9,0),(12,9,0),(35,16,24),(34,22,44),
           (32,42,73),(9,40,47),(-24,28,15)]
    height=9+([86,79,81,86][((f-1)//2)%4]-9)*LEG
    thigh_len,shin_len=43*LEG,42*LEG
    pose={'Spine':rot(9),'Spine1':rot(13),'Spine2':rot(7*cos(phase)-6,'Z')@rot(20),
          'Neck':rot(13),'Head':rot(-7,'X')@rot(6*cos(phase),'Z')}
    for s,side in [(-1,'Right'),(1,'Left')]:
        u=s*cos(phase)
        y,z,pitch=cycle[((f-1)//2+(4 if s<0 else 0))%8]
        y,z=y*LEG,9+(z-9)*LEG
        d=min(thigh_len+shin_len-.01,sqrt(y*y+(height-z)**2))
        a=atan2(y,height-z)
        thigh=a-acos((d*d+thigh_len**2-shin_len**2)/(2*thigh_len*d))
        shin=a+acos((d*d+shin_len**2-thigh_len**2)/(2*shin_len*d))
        pose[side+'UpLeg']=rot(-s*3,'Y')@M.Rotation(thigh,3,'X')
        pose[side+'Leg']=rot(s*(4-10*min(u,0)),'Y')@M.Rotation(shin,3,'X')
        pose[side+'Foot']=rot(s*5,'Z')@rot(pitch)
        inv=rot(29*s,'Y')
        pose[side+'Arm']=rot(-s*(29-10*u),'Y')@rot(9-46*u)@inv
        pose[side+'ForeArm']=rot(-s*13,'Y')@rot(-37-33*u)@inv
        pose[side+'Hand']=(rot(-4-18*u if s<0 else -42-22*u)@rot(-s*5,'Y'))@inv
    for name,(a,b,parent) in bones.items():
        pb=rig.pose.bones['mixamorig:'+name]
        parent_rot=pose[parent] if parent else I
        current=pose.setdefault(name,parent_rot)
        rest=pb.bone.matrix_local.to_3x3()
        q=(rest.inverted()@parent_rot.inverted()@current@rest).to_quaternion()
        if q.w<0: q.negate()
        pb.rotation_quaternion=q
        pb.keyframe_insert('rotation_quaternion',frame=f)
        if name=='Hips':
            pb.location=rest.inverted()@(Z*((height-94-LIFT)*.01))
            pb.keyframe_insert('location',frame=f)
for f in range(1,18,2): stride(f)
rig.animation_data.action.name='Courier_Stride'
scene.frame_set(1)
bpy.context.view_layer.update()
for ob in [rig,char,bag]: ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out/'model.glb'),export_format='GLB',use_selection=True,
                          export_animations=True,export_yup=True,export_skins=True,
                          export_frame_range=True,export_rest_position_armature=True)
view=studio()
view(-36,21,2.44,(-.10,-.09,0.94))
render=save_scene(out,'courier.blend')
render('stride')
if '--poses' in sys.argv:
    scene.render.resolution_percentage=42
    scene.cycles.samples=3
    view(-31,20,2.59,(-.08,-.09,0.94))
    for k in range(1,17,2):
        scene.frame_set(k)
        render('../../../.logs/courier/test%02d'%k)
    scene.frame_set(1)
if '--quick' not in sys.argv:
    scene.render.resolution_x=700
    scene.render.resolution_y=840
    view(-35,45,2.53,(-.13,-.09,0.99))
    render('game_view')
    rig.data.pose_position='REST'
    view(0,0,2.59,(-.1,0,1.00))
    render('front')
    view(151,12,2.76,(-.1,0,1.00))
    render('back')
    if '--movie' in sys.argv:
        rig.data.pose_position='POSE'
        scene.render.resolution_x=560
        scene.render.resolution_y=680
        scene.cycles.samples=4
        view(-58,24,2.73,(-.06,-.09,0.97))
        scene.frame_end=16
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'run.mp4')
        bpy.ops.render.render(animation=True)

