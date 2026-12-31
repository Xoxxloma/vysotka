"""Nomenklatura, drawn in centimetres. Blender 4.2 -b -P tools/models/nomenklatura.py -- --movie"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

kit.smooth=True
out=Path(__file__).resolve().parents[2]/'assets/characters/nomenklatura'
if '--out' in sys.argv:
    out=Path(sys.argv[sys.argv.index('--out')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
chair,drive=Part(),Part()
sides=[(-1,'Right'),(1,'Left')]
cloth='4F5056'
waist='45464B'
trouser='3D3E43'
lining='24252A'
leather='333438'
shirt='C5C3C0'
flesh='A69A97'
shade='827676'
hair='69686B'
ash='919094'
tie='212026'

sheets={}
def strip(points,c):
    """Single sided, ordered from the front."""
    p=kit.geo
    ids=[p.vertex(v) for v in points]
    sheets[p,tuple(sorted(ids))]=ids
    p.face(ids,c)

def ribbon(rows,c):
    for (a,b),(d,e) in zip(rows,rows[1:]):
        strip((a,b,e,d),c)

def pod(p,w,d,h,c,r):
    plate(p,w,d,h,r,c,rot(90))

# The slewing bearing is above the suspension. Four independent track pods.
add('Root',(0,0,0),(0,0,36))
add('Turntable',(0,0,49),(0,0,80),'Root')
frame('Root',part=drive)
rod((0,0,32),(0,0,46),29,black,16)
rod((0,0,44),(0,0,48),27,steel,16)
rod((0,0,47),(0,0,52),25,ink,16)
for s,side in sides:
    for t,axle in [(-1,'Front'),(1,'Rear')]:
        name=side+axle
        base=V((s*57,t*51,0))
        add(name,base+Z*11,base+Z*32,'Root')
        frame(name,base,rot(0 if t<0 else 180,'Z'),drive)
        # Rubber belt with transverse cleats, nested idlers, scalloped guards.
        path=[(-31,8),(-31,15),(-25,22),(25,22),(31,15),(31,8),(25,1),(-25,1)]
        panel([(-8,y,z) for y,z in path],(16,0,0),ink)
        for y in range(-24,25,6):
            box((0,y,1.2),(16.6,4.6,2.4),rubber)
        for e in [-1,1]:
            for y,z,angle in [(28,4.6,46),(31,11.5,90),(28,18,-46)]:
                box((0,e*y,z),(16.6,5.1,2.4),rubber,R=rot(e*angle))
            rod((-8.6,e*20,11.5),(8.6,e*20,11.5),9,rubber,10)
            u=-s*t
            rod((u*8.6,e*20,11.5),(u*9.3,e*20,11.5),6.3,iron,10)
            rod((u*9.3,e*20,11.5),(u*9.8,e*20,11.5),3.7,black)
        panel([(-10,y,z) for y,z in [(-23,17),(-18,24),(12,26),(24,17),(18,10),(-13,10)]],(20,0,0),iron)
        panel([(-9,y,z) for y,z in [(-25,22),(-19,22),(-1,37),(-4,42),(-10,42),(-25,27)]],(18,0,0),slate)
        box((0,-28,22),(18,10,3),steel,R=rot(32))
        box((0,-17.5,35),(11,19,2.1),black,R=rot(45))
        # Light strips set in the dark panels, as the concept's white bars (were white blocks).
        for x in (-2.6,0,2.6):
            box((x,-18.3,35.8),(1.1,15,1),lamp,R=rot(45))
        for e in [-1,1]:
            box((e*8.5,-17.8,35.3),(2,20,1.8),black,R=rot(45))
            box((e*8.5,-18.65,36.15),(.8,17,.8),lamp,R=rot(45))
        # Trailing arm and hoses, with a bright strip against the iron.
        frame('Root',(s*57,t*51,0),rot(0 if t<0 else 180,'Z'),drive)
        rod((-u*44,40,38),(-u*21,26,38),10,iron,8)
        rod((-u*22,27,38),(-u*5,12,32),6,polish)
        panel([(u*x,y,25) for x,y in [(8,0),(8,12),(-11,34),(-25,20),(-7,1)]],(0,0,17),iron)
        box((-u*2,22,34),(3,21,12),slate,R=rot(41*u,'Z'))
        box((-u*.7,23.2,34),(1,16,3),lamp,R=rot(41*u,'Z'))
        for x,y,z,r in [(0,3,31,9),(-18,25,38,10)]:
            rod((u*(x-9),y,z),(u*(x+10),y,z),r,black,10)
            rod((u*(x+10),y,z),(u*(x+11),y,z),r*.75,slate,10)
            rod((u*(x+11),y,z),(u*(x+12),y,z),r*.44,ink)
        cable([(u*3,5,21),(u*9,13,16),(u*10,26,14),(u*3,33,19),(-u*12,32,34)],1.8,black,5)

# Cast base, bent footboard support and swivel motor.
frame('Turntable',part=chair)
rod((0,0,50),(0,0,73),25,iron,16,30)
rod((0,0,61),(0,0,65),29,black,16)
pod((0,0,80),88,68,19,iron,10)
pod((0,0,91),101,76,7,black,8)
pod((0,-57,57),73,42,6,steel,6)
pod((0,-57,60),70,39,2,iron,5)
for y in [-71,-65,-59,-53,-47]:
    box((0,y,61.25),(24,2,1.3),black)
for s,side in sides:
    panel([(s*33,y,z) for y,z in [(-55,55),(-42,56),(-23,81),(-25,90),(-34,89),(-49,65)]],(s*4,0,0),iron)
    for y,z,r in [(-50,61,6),(-25,85,11)]:
        rod((s*32,y,z),(s*40,y,z),r,slate,12)
        rod((s*40,y,z),(s*41,y,z),r*.68,black,10)
    plate((s*44,-28,84),16,26,16,3,slate)
    box((s*44,-36.2,84),(9,1,16),iron)
    box((s*44,-37,84),(3,1,12),lamp)
    rod((s*47,-11,75),(s*47,-11,105),6,steel)
    rod((s*47,22,76),(s*47,22,107),8,black)
    cable([(s*39,29,79),(s*36,44,74),(s*25,48,76),(s*26,47,105)],2.3,ink)
# Chair back, cushions, consoles.
plate((0,37,153),88,118,11,8,iron,rot(-6))
plate((0,44,155),66,97,8,7,black,rot(-6))
plate((0,48,158),51,81,4,5,iron,rot(-6))
for z in range(133,157,4):
    box((0,50+(z-158)*.105,z),(38,2,2),ink,R=rot(-6))
box((0,53,182),(29,2,3),lamp)
def cushion(center,w,d,h,r,angle=0):
    frame('Turntable',center,rot(angle))
    rows=[]
    for y,cut in [(-d/2,r*.72),(-d/2+r*.45,r*.16),(0,0),(d/2,r*.45)]:
        a,b=w/2-cut,h/2-cut
        rows.append([(x,y,z) for x,z in [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),(a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]])
    loft(rows,leather,rounded=True)
cushion((0,29,140),84,18,85,6,-6)
cushion((0,35,195),81,19,32,6,-6)
cushion((0,24,193),44,6,28,3,-6)
cushion((0,-3,101),85,15,70,6,90)
for s,side in sides:
    frame('Turntable',part=chair)
    box((s*49,-5,117),(14,62,20),iron,2)
    box((s*49,-7,128),(17,69,6),steel,1)
    box((s*49,-6,132),(16,66,5),leather,1.8)
    plate((s*49,-42,129),21,16,20,3,iron)
    plate((s*49,-52,129),18,13,1.6,1,steel)
    pod((s*49,-42,138),19,20,3,black,2)
    for x in [-6,6]:
        for z in [125,133]:
            bolt((s*49+x,-52.8,z),.85)
    box((s*56,-5,117),(1,42,7),black)
    box((s*56.5,-18,117),(1,10,2),lamp)
    rod((s*53,18,117),(s*60,18,117),10,slate,12)
    rod((s*60,18,117),(s*61,18,117),7,black,10)

# Seven terminals. Lines and graphs are actual ink on the glass.
def mark(x,z,w,h,c=iron,y=-2.7):
    strip([(x+i*w/2,y,z+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],c)

def document(x,z,w,h):
    mark(x,z,w,h,steel)
    mark(x,z,w-1,h-1,'E0DFDB',-2.85)
    mark(x-w*.18,z+h*.38,w*.41,1,iron,-3)
    mark(x+w*.29,z+h*.36,w*.18,h*.12,slate,-3)
    for i,k in enumerate([.81,.75,.73,.47,.8,.69,.78,.39]):
        mark(x+w*(k-.8)/2,z+h*(.20-i*.062-(.062 if i>3 else 0)),w*k,.36,slate,-3)
    mark(x+w*.21,z-h*.39,w*.23,1,iron,-3)

def graph(x,z,w,h):
    for i in range(4):
        mark(x,z-h/2+h*i/3,w,.25,steel)
    for i,k in enumerate([.13,.26,.18,.37,.45,.28,.22,.38,.53,.44,.51,.73,.66,.79]):
        mark(x-w/2+w*(i+.5)/14,z-h/2+h*k/2,w/24,k*h,steel)
    ribbon([((x+w*(i/10-.5),-2.95,z+h*k+.65),(x+w*(i/10-.5),-2.95,z+h*k))
            for i,k in enumerate([-.2,-.12,-.14,.09,-.05,-.13,.12,.02,.22,.18,.43])],black)

def monitor(s,x,y,z,yaw,tilt,w,h,style):
    R=rot(-s*yaw,'Z')@rot(tilt)
    p=V((x*s,y,z))
    frame('Turntable',part=chair)
    jack=p+R@(Y*5)
    root=V((s*56,18,119))
    elbow=V((s*(x+6),y+9,z-22))
    rod(root,elbow,2.7,iron,6)
    rod(elbow,jack,2.1,steel,6)
    cable([root,V((s*(x+10),y+13,125)),elbow+V((s*6,5,-4)),jack],1,ink,5)
    frame('Turntable',p,R,chair)
    plate((0,0,0),w,h,4,1.3,black)
    plate((0,2,0),w*.83,h*.77,2,1.2,iron)
    plate((0,4,0),13,10,4,1.4,black)
    for i in [-1,1]:
        box((i*w*.29,3.2,0),(2,1,h*.68),rubber)
    mark(0,0,w-3,h-3,lamp,-2.16)
    mark(w*.36,-h*.5+.71,2.7,.45,lamp,-2.14)
    if style==0:
        graph(-w*.1,7,w*.6,h*.35)
        graph(-w*.1,-8,w*.6,h*.29)
        for i in range(13):
            mark(w*.31,12-i*2,w*(.14 if i%4==3 else .18),.6)
    elif style==1:
        document(0,0,w*.64,h*.76)
    elif style==2:
        document(w*.18,0,w*.46,h*.76)
        mark(-w*.23,h*.19,w*.23,2)
        for i in range(6):
            mark(-w*.23,h*(.05-i*.072),w*(.2 if i%3==2 else .27),.6)
    else:
        graph(0,0,w*.78,h*.65)
for s,side in sides:
    monitor(s,62,24,189,30,-3,44,36,0 if s==1 else 2)
    monitor(s,67,13,154,43,-13,42,30,2 if s==1 else 3)
    monitor(s,80,-24,145,98,-22,31,29,1)
monitor(1,84,-14,184,85,-6,39,36,1)

add('Hips',(0,0,114),(0,0,129),'Turntable')
add('Spine',(0,0,129),(0,0,169),'Hips')
add('Neck',(0,-3,169),(0,-5,180),'Spine')
add('Head',(0,-5,180),(0,-5,207),'Neck')
jaw((0,-10,186),(0,-22,180))
frame('Neck')
rings([(163,13,10,0),(177,12,11,-4),(188,11,11,-6)],shade,14)
# Broad temples, recessed eyes, hanging cheeks and a heavy chin.
frame('Head',(0,-9,179))
cloth_state=random.getstate()
def mask(rows,c,n):
    outlines=[]
    for z,w,front,back,cheek,brow in rows:
        ring=[]
        for i in range(n):
            a=tau*i/n
            x=w*sin(a)
            depth=math.copysign(max(0,1-abs(sin(a))**2.7)**(1/2.7),cos(a))
            y=(front+back)/2-(back-front)*depth/2
            if depth>0:
                # Blend the cheekbones and brow into the skin without hard seams.
                cheekbone=math.exp(-((abs(x)-8.1)/3.2)**2)
                ridge=math.exp(-((abs(x)-5.5)/4.5)**2)
                y-=depth*(cheek*cheekbone+brow*ridge)
            ring.append((x,y,z))
        outlines.append(ring)
    loft(outlines,c,rounded=True)
mask([(-2,5,-10,5,0,0),(-.8,8.2,-14,7,0,0),(.5,9.7,-15.22,8.6,0,0),
      (2,10.7,-15.46,10,-.3,0),(3.6,11.44,-14.65,11,.05,0),
      (4.7,11.7,-14.12,11.5,.18,0),(6.4,11.94,-14.27,12,.25,0),
      (9,12.12,-13.8,12.35,.58,0),(11.6,12.38,-13.46,12.76,1.12,0),
      (13.1,12.3,-13.13,12.9,1.27,0),(14.3,12.1,-12.55,13,.63,0),
      (15.4,12,-12.27,13,.16,.3),(16.9,12.1,-13.03,13,0,.91),
      (18.2,12.2,-13.12,13,0,1.04),(19.8,12.15,-13,12.9,0,.32),
      (21.5,12,-12.87,12.7,0,0),(23.8,11.66,-12.42,12.3,0,0),
      (27,10.5,-10.4,11,0,0),(30,7.3,-7,8,0,0),(31,3,-3,3,0,0)],flesh,32)
mask([(8.9,1.6,-16.3,-12,0,0),(9.55,2.75,-17.5,-11,0,0),
      (10.6,3.24,-18.18,-10,0,0),(11.52,2.91,-18.1,-10,0,0),
      (12.36,2.38,-17.42,-10,0,0),(15,1.6,-15.2,-10,0,0),
      (19,1.45,-13.4,-10,0,0)],flesh,16)
for s,side in sides:
    rings([(8.7,1.3,.9,-14.1,s*2.5),(10,1.8,2,-14.6,s*2.4),(11.6,.9,1,-14,s*2)],shade,8)
    rod((s*1.6,-16.38,9.6),(s*3.26,-16.11,9.75),.42,lining,5,.24)
    rings([(8,.9,1,-1,s*11.8),(11,1.9,2.7,-1,s*12.3),(16,2,2.8,-.4,s*12.4),
           (18,1.1,1.7,-.6,s*12.2)],flesh,9)
    rod((s*13.2,-2.8,11),(s*13.65,-2.2,16.3),.82,shade,6,1.1)
    def feature(shape,y,c):
        path=[V((s*x,y+.19*(x-5),z)) for x,z in shape]
        rounded=[a.lerp(b,k) for a,b in zip(path,path[1:]+path[:1]) for k in (.16,.84)]
        panel(rounded,(0,1.5,0),c)
    feature([(1.6,15.8),(9.8,17.4),(9,14.4),(5.4,13.2),(2.5,14)],-13.53,'523D3A')
    feature([(3.1,15.3),(7.8,16.36),(7.4,14.97),(5.4,14.45),(3.8,14.6)],-13.94,eye)
    feature([(1.1,15.5),(2,17.5),(7.1,19),(10.35,18),(7.2,17.7),(3.4,15.6)],-14.42,'524C4D')
    cable([(s*3.6,-15,10.2),(s*5.7,-14,8.4),(s*7.5,-13.57,5),(s*7.8,-13.1,3.6)],.28,shade,4)
    rod((s*.44,-13.6,18),(s*1.62,-13,21),.28,shade,5,.09)
    cable([(0,-14.81,6.35),(s*2.35,-14.7,6.21),(s*4.3,-14.38,5.74),(s*5.55,-14,5.1)],.32,'382E30',6)
    rod((0,-14.42,5.36),(s*4.5,-14,4.87),.71,'917F7C',6,.22)
for z in [21.3,23.2]:
    cable([(-6,-12.25,z+.5),(-3,-12.77,z+.1),(0,-12.91,z),(3,-12.77,z+.1),(6,-12.25,z+.5)],.11,shade,4)
# Brushed-back hair, receding corners at the temples.
rows=[]
for i in range(5):
    row=[]
    for j in range(24):
        a=tau*j/24
        x,y=cos(a),sin(a)
        boundary=16-9*y+2.7*max(0,-y)**6
        r=[.959,1.04,.94,.64,.18][i]
        z=[boundary,boundary+1.4,26+boundary*.121,31.45,32.25][i]
        def contour(k):
            return math.copysign(abs(k)**.72,k)
        row.append((12.42*r*contour(x),13.1*r*contour(y)+i*.45+max(0,-y)**5*2,z))
    rows.append(row)
loft(rows,hair,lambda i,j:(hair,1.4 if j%3==2 else 1),cap=False,rounded=True)
strip(rows[-1],hair)
for j in range(12,25):
    a=rows[0][j%24]
    cable([a,rows[1][j%24],rows[2][j%24],rows[3][j%24],(a[0]*.37+1,6,31.3)],.22,'7D7C80',5)

# The palm rests on the raised grip. Thumbs turn in towards the lap.
# Keep the original sleeve folds independent of face tessellation. The
# former nose, cheek and ear rings consumed one random value per point.
random.setstate(cloth_state)
for _ in range(2*(3*8+4*9+4*9)):
    random.random()
for s,side in sides:
    add(side+'Arm',(s*30,0,162),(s*48,-6,140),'Spine')
    add(side+'ForeArm',(s*48,-6,140),(s*49,-35,144),side+'Arm')
    add(side+'Hand',(s*49,-35,144),(s*49,-49,141),side+'ForeArm')
    frame(side+'Hand',(s*49,-38.5,143.5),rot(-4*s,'Z'))
    rings([(-4,4,5,-4),(-2.2,5.4,6,-5),(1,5.65,6.6,-5),(3.1,4.6,5.8,-4.7),
           (3.9,3.8,3.5,-4)],flesh,12)
    for i,x in enumerate([-3.8,-1.23,1.3,3.65]):
        y=[-15,-16,-15.6,-14][i]
        r=[1.29,1.32,1.23,1.06][i]
        rings([(-10.2+1.15*abs(i-1),r*.64,.7,y+.1,s*x*1.17),
               (-7,r,1.4,y,s*x*1.12),(-3,r,1.5,y+.7,s*x*1.08),
               (.5,r*1.1,2.1,y+2.7,s*x),(2.55,r,2.8,-9,s*x),(3.2,r*.66,1.6,-8,s*x)],flesh,7)
    rings([(-6.3,1,1.1,-10,-6*s),(-5,1.6,2,-9,-6.5*s),(-2.1,2.1,3,-6,-5.7*s),
           (.6,2.2,3.6,-4,-4.2*s),(2,1.7,2.6,-3,-3*s)],flesh,8)
clean=range(len(body.faces))

# Waistcoat shape is shared by the jacket opening, placket and lapels.
frame('Hips')
rings([(102,24,17,-4),(110,33,23,-6),(120,33,24,-6),(126,30,24,-6)],trouser,16)
rings([(119,33,25,-6),(124,33,25.6,-6)],tie,20)
box((0,-32,121.5),(10,1.8,5.4),steel,.4)
box((0,-32.95,121.5),(7,1,3.4),lining)
frame('Spine')
vest=[(123,29,24,-7),(126,33,27,-8),(132,35,29,-9),(139,35.8,30,-9),
      (146,34.5,29,-8),(154,33,26,-6),(163,34,22,-4),(169,32,19,-3),(174,22,16,-2),(176,12,11,-2)]
rings(vest,waist,20)
def front(i,x,offset=0):
    z,w,d,y=vest[i]
    return (x,y-d*sqrt(max(0,1-(x/w)**2))-offset,z)
for i in [1,3,5]:
    bolt(front(i,1,1.2),1.25,steel)
cable([front(i,-1,.42) for i in range(1,7)],.32,lining,5)
# White dickey, tie, shirt collar and notch lapels.
for s,_ in sides:
    ribbon([tuple(front(i,x,1.15) for x in sorted([0,s*w])) for i,w in [(4,.2),(5,5),(6,11),(7,14),(8,12),(9,9)]],shirt)
ribbon([(front(i,-w,2.2),front(i,w,2.2)) for i,w in [(4,.12),(5,3.5),(6,2.4),(7,2)]],tie)
rings([(166,2,2,-25),(170,4,3.2,-23),(173,3.2,2.4,-21)],tie,8)
rings([(170,14,13,-4),(176,15,14,-4),(180,12.6,12,-4)],shirt,16)
for s,side in sides:
    frame('Spine')
    panel([(s*x,y,z) for x,y,z in [(2,-23,173),(10,-27,164),(15,-19.5,175),(12,-14,180)]],(0,1,0),shirt)
    # Half of the open overcoat, with a folded return on the front edge.
    outer=[]
    for i,dg in enumerate([54,54,53,50,45,38,34,30,28,20]):
        z,w,d,y=vest[i]
        arc=[]
        for j in range(10):
            a=radians(dg+(180-dg)*j/9)
            arc.append((s*(w+2.8)*sin(a),y-(d+2.5)*cos(a),z-(6 if i==0 else 0)))
        outer.append(arc if s>0 else arc[::-1])
    loft(outer,cloth,cap=False,rounded=True)
    # Front lip and backing cover the open edge from both sides.
    for a,b in zip(outer,outer[1:]):
        k=0 if s>0 else -1
        panel([a[k],b[k],V(b[k])+Y*2,V(a[k])+Y*2],(-s*.5,0,0),cloth)
    # Each fold follows the curvature of the chest.
    for i,inner,wide,next_inner,next_wide in [(4,.1,1.2,5,16),(5,5,16,11,23),(6,11,23,14,18)]:
        panel([front(j,s*x,3.1) for j,x in [(i,inner),(i,wide),(i+1,next_wide),(i+1,next_inner)]],(0,1,0),'4B4C50')
    panel([front(i,s*x,3.8) for i,x in [(7,13),(8,14),(8,19),(7,23)]],(0,1,0),cloth)
    # Shoulder to elbow, then forward to the cuff.
    frame(side+'Arm')
    rings([(132,8,7,-6,s*47),(137,12,12,-6,s*47),(141,11,13,-5,s*46),
           (144,12,12,-4,s*45),(147,11,11,-3,s*43),(156,12,13,-1,s*39),
           (165,12,12,0,s*34),(170,9,10,1,s*31),(172,5,7,1,s*28)],cloth,12,.6)
    frame(side+'ForeArm',(s*48,-4,140),rot(83))
    rings([(-5,8,8),(2,11,11),(7,12,12),(10,10.6,10),(15,11,11),(23,9.8,10),
           (27,9,9.3),(28,8.8,9)],cloth,12,.55)
    rings([(27,7.6,7.6),(28,7.6,7.6),(28.7,7,7),(34.8,5.9,5.9)],shirt,12)
    for z in [19,22,25]:
        rod((s*8,0,z),(s*(11.2-z*.069),0,z),.95,lining)
    frame('Spine')
    add(side+'UpLeg',(s*16,-4,113),(s*24,-49,111),'Hips')
    add(side+'Leg',(s*24,-49,111),(s*24,-50,70),side+'UpLeg')
    add(side+'Foot',(s*24,-50,70),(s*24,-73,67),side+'Leg')
    # Continuous trouser leg bent around the kneecap.
    frame(side+'Leg')
    sections=[(24,-49,z,w,d,0) for z,w,d in [(69,10.5,10),(73,11.5,11),(77,10,9.6),(81,11,10.4),(97,12,11.8)]]
    for a in [18,36,54,72,90]:
        sections.append((24,-34-15*cos(radians(a)),97+15*sin(radians(a)),12+a/70,12.8,a))
    sections.extend([(21,-24,112,15,14,90),(17,-9,112,16,13,90),(16,4,112,14,12,90)])
    rows=[]
    for j,(x,y,z,w,d,angle) in enumerate(sections):
        rows.append([V((s*x,y,z))+rot(-angle)@V((w*cos(a),d*sin(a),.6*sin(a*3+j)))
                     for a in [k*tau/14 for k in range(14)]])
    loft(rows,trouser,rounded=True)
    for q in range(8*14,len(rows)*14):
        body.bones[q-len(rows)*14]=side+'UpLeg'
    frame(side+'Foot',(s*24,-49,61),rot(s*8,'Z'))
    rings([(0,9,17.7,-9),(2.5,9.6,18.2,-9)],ink,14)
    rings([(2.4,9.6,18.1,-9),(4.5,9,17.8,-9),(7,8.7,17,-9),
           (9,8,12,-5),(14,7.6,8.5,-1)],leather,14)
    for i in range(3):
        box((0,-14+i*2,9+i*.95),(10,1,1),rubber,R=rot(16))
rig=skeleton('Nomenklatura')
objects=[body.build('Chairman'),chair.build('Office'),drive.build('Chassis')]
# Preserve the front of isolated screen graphics and cloth after normal recalculation.
for ob,part in zip(objects,[body,chair,drive]):
    for f in ob.data.polygons:
        ids=sheets.get((part,tuple(sorted(f.vertices))))
        if ids:
            a,b,c=[part.verts[i] for i in ids[:3]]
            if (b-a).cross(c-a).dot(f.normal)<0:
                f.flip()
    ob.data.update()
for ob in objects:
    ob.parent=rig
    ob.modifiers.new('Skin','ARMATURE').object=rig
mouth(objects[0],184.9,5.6,-13,droop=.8)
paint(objects,'Nomenklatura',clean_faces=clean)
# ArtToon in Godot samples emission textures directly. Both glowing
# surfaces use uniform colours, so a small swatch suffices for each.
for mat,colour in [(kit.mats[3],lamp),(kit.mats[4],eye)]:
    tree=mat.node_tree
    swatch=bpy.data.images.new('Nomenklatura_'+mat.name,width=8,height=8,alpha=False)
    swatch.pixels.foreach_set([*(int(colour[k:k+2],16)/255 for k in (0,2,4)),1.0]*64)
    swatch.update()
    swatch.pack()
    node=tree.nodes.new('ShaderNodeTexImage')
    node.image=swatch
    node.location=(-520,-320)
    tree.links.new(node.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Emission Color'])

# A one-second wind-up followed by rotation, brake and recovery. No root motion.
scene.render.fps=24
scene.frame_start,scene.frame_end=1,61
for f in range(61):
    scene.frame_set(f+1)
    pb=rig.pose.bones['mixamorig:Turntable']
    pb.rotation_mode='XYZ'
    u=min(f/24,1)
    v=max(0,min((f-24)/24,1))
    w=max(0,(f-48)/12)
    turns=u*u+2*v-v*v+.017*sin(tau*w)*(1-w)
    pb.rotation_euler=(0,tau*turns,0)
    pb.keyframe_insert('rotation_euler',frame=f+1)
    pb.location.y=-.018*sin(pi*f/60)**2
    pb.keyframe_insert('location',frame=f+1)
    hp=rig.pose.bones['mixamorig:Head']
    rest=hp.bone.matrix_local.to_3x3()
    R=rot(8*sin(pi*f/60)**2+5*sin(tau*w)*(1-w))@rot(-12*sin(tau*f/60),'Z')
    hp.rotation_quaternion=(rest.inverted()@R@rest).to_quaternion()
    hp.keyframe_insert('rotation_quaternion',frame=f+1)
    # He roars through the wind-up and the ram, shuts on the brake.
    v=smoothstep(0,10,f)-smoothstep(40,54,f)
    key_bone(rig,'Jaw',rot(18*v*(1+.07*sin(tau*f/3))),f+1)
spin=rig.animation_data.action
spin.name='Nomenklatura_Spin'
talk_clip,shout_clip=mouth_clips(rig,'Nomenklatura',10,22,24)
stash(rig,[('Nomenklatura_Spin',spin),('Nomenklatura_Talk',talk_clip),('Nomenklatura_Shout',shout_clip)])
scene.frame_set(1)
bpy.context.view_layer.update()
export_clips(out/'model.glb',[rig,*objects])
play(rig,spin)
scene.frame_set(1)
view=studio()
view(-33,24,2.86,(0,-.08,1.05))
render=save_scene(out,'nomenklatura.blend')
render('chair')
if '--quick' not in sys.argv:
    scene.render.resolution_x=700
    scene.render.resolution_y=840
    view(-35,45,2.91,(0,-.09,1))
    render('game_view')
    view(0,0,2.64,(0,0,1.05))
    render('front')
    view(150,16,2.82,(0,0,1.05))
    render('back')
    if '--movie' in sys.argv:
        scene.render.resolution_x=560
        scene.render.resolution_y=680
        scene.cycles.samples=4
        view(-38,24,2.89,(0,-.04,1.05))
        scene.frame_end=60
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'spin.mp4')
        bpy.ops.render.render(animation=True)
        play(rig,spin)
    if '--movie' in sys.argv or '--mouth' in sys.argv:
        view(12,9,.5,(0,-.23,1.86))
        movie(out/'mouth.mp4',rig,[talk_clip,shout_clip])
