"""Hand-built Typist. Blender 4.2 -b --factory-startup -P tools/models/typist.py -- --movie
-- --tape loop keeps the concept's glowing loop over the platen instead of the sheet;
-- --out <dir> writes the model and renders there instead of the asset folder."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

kit.smooth=True
out=Path(__file__).resolve().parents[2]/'assets/characters/typist'
if '--out' in sys.argv:
    out=Path(sys.argv[sys.argv.index('--out')+1])
    out.mkdir(parents=True,exist_ok=True)
loop='--tape' in sys.argv and sys.argv[sys.argv.index('--tape')+1]=='loop'
# Art bible 2: cold white is neutral, no blue tint - the suit is a plain grey, as on the concept.
coat='939393'
trouser='7B7B7B'
trim='D1D1CF'
paper='E2E2DF'
face='B69F99'
shadow='826966'
hair='232129'
strand='373640'
lip='643D41'

# Art bible 1: the typewriter is her main detail, so it is drawn big: scaled about
# her keys, so the right hand stays on them; the left hand follows the bail it holds.
GROW=1.3
KEYS=V((0,-26,103))
kit.reshape['Machine']=kit.reshape['Carriage']=(KEYS,KEYS,(GROW,)*3)
BAIL=V((0,-37.72,135))
SHIFT=kit.reshaped('Machine',BAIL)-BAIL
kit.reshape['LeftHand']=(V((0,0,0)),SHIFT,(1,1,1))
def pin(p):
    """A machine point that must stay where it is drawn (on her body)."""
    return KEYS+(V(p)-KEYS)/GROW
def at(key,p): return kit.reshaped(key,p)

def mark(part,points,color):
    part.face(tuple(part.vertex(p) for p in points),color)

def tape(points,w,c,axis=X):
    """Tailored braid following the jacket surface."""
    left=[V(p)-axis*w/2 for p in points]
    right=[V(p)+axis*w/2 for p in points]
    loft([[a,b,b+Y*.33,a+Y*.33] for a,b in zip(left,right)],c)

def oval(p,r,c,n=10):
    frame_rows=[]
    x,y,z=p
    for angle in [-78,-31,19,58,79]:
        a=radians(angle)
        frame_rows.append((z+sin(a)*r[2],cos(a)*r[0],cos(a)*r[1],y,x))
    rings(frame_rows,c,n)

# Head. Narrow jaw, high cheekbones and a stern mouth beneath the visor.
frame('Head',(0,-3,163))
rings([(-12,2.65,3.8,-5.1),(-10.8,4.6,5.8,-3.9),(-8.1,6.6,7.3,-2.4),
       (-5.5,7.35,8.35,-1.55),(-2.2,8.52,9.8,-.4),(1,8.9,10.5),
       (6,8.95,10.6),(10,7.2,8.8),(12.3,4,5.5)],face,16)
rings([(-5.3,1.35,.76,-10.04),(-4.65,1.86,1.36,-10.67),
       (-3.86,1.32,1.65,-11.01),(-1,.98,1.21,-10.31),(1,1.17,.73,-10)],face,8)
for s in (-1,1):
    oval((1.12*s,-11.25,-4.75),(.57,.44,.28),shadow,5)
    oval((8.5*s,-.4,-2.4),(1.2,1.9,3.42),face,8)
    rod((9*s,-.45,-2.3),(9.7*s,-.45,-2.3),1.25,iron)
    panel([(0,-10.42,-7.26),(.76*s,-10.51,-6.8),(2.97*s,-9.41,-7.35),
           (1.14*s,-10.26,-7.65),(0,-10.47,-7.5)],(0,.52,0),lip)
    panel([(0,-10.41,-7.63),(2.8*s,-9.5,-7.36),(1.1*s,-10,-8.19),
           (0,-10.2,-8.29)],(0,.63,0),'996961')
    cable([(0,-10.49,-7.58),(1.2*s,-10.39,-7.62),(2.96*s,-9.48,-7.36)],.126,ink,4)

# Swept, ridged hair mass tied high at the back.
rings([(-6,6.2,4.7,4.7),(-1,9.45,7.9,3.65),(5.4,10.04,9.67,1.55),
       (8.5,9.4,10.96,.6),(12,7.8,9.3,1),(14.6,4.5,5.7,1.64),(15.1,2.4,3.2,2)],hair,16)
oval((0,11.76,8.3),(7.7,6.05,7.25),hair,12)
rod((0,8.6,7.2),(0,10.4,8.15),6.95,black,14)
for s in (-1,1):
    for k in range(4):
        pts=[V((s*(.55+1.86*k),-10.23+1.19*k,6.42+.41*k)),
             V((s*(1.9+1.83*k),-9+1.31*k,10.3-.52*k)),
             V((s*(2.2+2*k),-5+k,13.7-1.2*k)),
             V((s*(2.5+2.17*k),1,14.4-1.44*k)),
             V((s*(1.42+1.95*k),6,13.6-1.5*k)),
             V((s*(1.47+k),10,10.66-.72*k))]
        sections=[]
        for i,p in enumerate(pts):
            up=V((s*k*.24,[-1,-.8,-.35,0,.39,.78][i],[.19,.57,.91,1,.9,.7][i])).normalized()
            a=(pts[min(5,i+1)]-pts[max(i-1,0)]).cross(up).normalized()
            w=[.73,1.6,2.04,2.13,1.89,1.25][i]
            sections.append([p+w*a*cos(j*tau/6)+up*w*.63*sin(j*tau/6) for j in range(6)])
        loft(sections,hair,lambda i,j:(strand if j==1 else hair,1),rounded=True)
    cable([(s*9.1,-3,6.4),(s*9.6,.5,4.5),(s*8.46,5.6,1),(s*4.8,9,-3)],1.26,hair,5)
    for k in range(2):
        cable([(s*(1+3*k),9,14),(s*(2+3*k),13.3,14.5-k),(s*(3+3*k),16.7-k,10),
               (s*(3.6+2*k),16-k,5),(s*3,13.2,2.6)],.73,strand,5)

# Curved monitor, thin double bezel, short bands of phosphor data.
def arc(a,z,r=1):
    a=radians(a)
    return V((r*10.34*sin(a),-r*12.22*cos(a),1.2+.88*z+.92*(1-cos(a))))
def band(a,b,z1,z2,r,c,steps):
    if c in (lamp,eye):
        for i in range(steps):
            left=a+(b-a)*i/steps
            right=a+(b-a)*(i+1)/steps
            left,right=sorted([left,right])
            mark(body,[arc(left,z1,r),arc(right,z1,r),arc(right,z2,r),arc(left,z2,r)],c)
        return
    sections=[]
    for i in range(steps+1):
        angle=a+(b-a)*i/steps
        sections.append([arc(angle,z1,r),arc(angle,z2,r),arc(angle,z2,r-.042),arc(angle,z1,r-.042)])
    loft(sections,c,rounded=True)
band(-66,66,-3.42,5.85,1.005,ink,10)
band(-61,61,-3,5.45,1.025,edge,10)
band(-57,57,-2.62,5.15,1.046,'A3A5A7',12)
band(-53,53,4.41,4.77,1.063,lamp,14)
# Art bible 1: an enemy's red is its eyes - two red slits glow under the visor's text.
for s in (-1,1):
    band(29*s,53*s,-2.36,-2.04,1.063,lamp,5)
    band(7*s,26*s,-2.5,-1.5,1.066,eye,4)
band(-4,4,-2.36,-2.04,1.063,lamp,1)
for k in range(5):
    for j in range(4):
        a=-46+j*23
        z=-1.38+k*1.12
        band(a,a+9+(k*7+j*3)%11,z,z+.31,1.071,lamp,1)
for s in (-1,1):
    band(51*s,54*s,-2,4.72,1.068,lamp,1)
    box((s*9.42,-5.3,1.64),(3.25,5.3,8.2),iron,.66,rot(18*s,'Z'))
    box((s*10.95,-5.89,1.85),(1,3.45,5.76),steel,.36)
    box((s*11.51,-6.28,2.4),(.45,1.25,1.8),red)
    cable([(s*9.6,-4,3),(s*10,1,3.8),(s*8,7.4,3.8),(s*5,9.8,2)],1.33,iron,6)
    cable([(s*9,-5,-.4),(s*8,-4,-4.8),(s*6.3,-5,-7)],.69,black,6)

# Tailored tunic with a high dark collar, contrasting lapels and luminous seams.
frame('Spine2')
rings([(141,6.6,6),(148,5.4,5.23,-.52),(154,5.2,5.35,-1),(159,6.18,6.42,-1)],face)
rings([(90,19,12),(92,19.5,12.5),(104,15.4,10.48),(111,13.3,9.3),
       (118,14,10.2,-.18),(123,16,11,-.87),(129,17.5,13.4,-1.7),
       (133,18,12.7,-1.17),(139,19.4,10.8),(143,19.7,9.2),(146,15.5,7.17),
       (148,7,6)],coat,16,.15)
rings([(89.6,19.1,12),(90.6,19.53,12.4)],iron,18)
rings([(144,7.6,7.84,-.8),(149,6.87,6.6,-.9),(151,6.6,6.38,-1.22)],black,14)
panel([(-7,-7,148),(7,-7,148),(0,-15.86,129)],(0,2,0),black)
tape([(0,-8.6,147),(0,-12.1,139),(0,-16,129)],2.3,iron)
tape([(0,-15.77,130),(1,-14.5,126),(1.6,-11.83,122),(1.4,-10.9,118),
      (1,-9.6,111),(1,-10.99,104),(1,-12.9,90)],.76,rubber)
for z,y in [(125,-13.6),(117,-10.75),(109,-10.15),(101,-11.34)]:
    rod((-.81,y+.8,z),(-.81,y-.66,z),1.25,black,10)
    rod((-.81,y-.66,z),(-.81,y-.81,z),.89,steel)
for s in (-1,1):
    lapel=[(s*5.7,-6.8,149.5),(s*11.83,-10.2,142.8),(s*8.15,-11.83,142.2),
           (s*10.4,-13.6,138.6),(s*5.4,-15.54,134.5),(0,-16.3,129)]
    panel(lapel,(0,1.3,0),trim)
    cable(lapel,.54,iron,5)
    cable([V(p)-Y*.37 for p in lapel],.205,lamp,4)
    cable([(s*9,-11.3,135),(s*9.15,-13.42,129),(s*8.1,-11.29,123),
           (s*7.7,-9.5,118),(s*7,-8.45,111),(s*7.6,-9.55,104),
           (s*9.4,-11.13,92)],.49,slate,6)
    cable([(s*9,-11.7,135),(s*9.15,-13.83,129),(s*8.1,-11.69,123),
           (s*7.7,-9.9,118),(s*7,-8.87,111),(s*7.6,-9.95,104),
           (s*9.4,-11.56,92)],.227,lamp,4)
    # Shoulder harness
    tape([(s*15.3,-9.1,130),(s*15.45,-8.5,139),(s*15.9,-6.65,144),
          (s*15.5,-2,146.7),(s*15.6,5.5,145.8),(s*14.5,9,140),
          (s*10,10,124)],3.7,black)
    cable([(s*16.8,-7,133),(s*18,1,125),(s*13,8,121)],1.9,black)
    box((s*15.55,-8.6,140),(4.5,1.9,4.6),steel,.4,rot(24*s,'Z'))
    box((s*15.55,-9.52,140),(3.1,.85,2.7),ink,0,rot(24*s,'Z'))
    box((s*12.7,-9.1,97),(9.1,2.65,4.6),slate,.4,rot(33*s,'Z'))
    box((s*12.7,-10.2,98.8),(9.3,1,1.16),coat,0,rot(33*s,'Z'))
    # Cable from behind ear into back unit
    cable([(s*6,5,163),(s*8.2,10,158),(s*8,13.5,151),(s*6,13,143)],.87,black)
    cable([(s*6.8,5,163),(s*9.3,11,158),(s*10,13,152),(s*8,14,142)],.44,red,5)
R=rot(-31,'Z')
plate((-10.8,-12.1,133.7),10.4,5,1.9,.45,iron,R)
box((-11.3,-13.1,133.7),(9,.5,3.8),edge,0,R)
box((-11.65,-13.36,134.26),(6.9,.36,.95),lamp,0,R)
plate((0,11.4,131),21.8,24.6,8.2,3.2,black)
plate((0,15.35,131),19.6,22.35,2.1,2,slate)
plate((0,16.3,132),16.7,14,.9,1,iron)
for z in [129,131,133,135]: box((0,16.88,z),(12,.6,.85),ink)
box((0,16.95,138),(12.3,.65,.76),lamp)

# Slim uniform trousers, service boots. Grey at the cuffs, bright seam on the outside.
for s,side in [(-1,'Right'),(1,'Left')]:
    frame(side+'UpLeg',(s*8.8,0,94))
    rings([(-45,6,6.8),(-42,6.85,7.2),(-39,6.4,6.8),(-36,7.3,7.6),
           (-33,6.8,7.9),(-22,8,8.6),(-10,9.12,10.7),(-1,9.2,10.5),(4,8.38,9.5)],trouser,10,.64)
    cable([(s*x,0,z) for x,z in [(9,0),(9.13,-11),(8.11,-23),(7.35,-36),(6.46,-42)]],.43,trim,5)
    if s<0:
        rings([(-22,8.65,9.4),(-18,8.9,9.92)],black,12)
        box((-4,-8,-20),(5.4,1.7,3.67),steel,.5,rot(-28,'Z'))
        box((-8.5,-.4,-18),(4,9,18),iron,.87)
        box((-10.55,-.4,-18),(.65,7,13),slate)
        box((-10.85,-.4,-14),(.48,4,1.35),lamp)
    frame(side+'Leg',(s*8.8,0,51))
    rings([(-37,5.53,5.7),(-34,6.43,6.54),(-32,5.74,5.8),(-30,6.2,6),
           (-25,5.78,6),(-14,6.45,7.3,.74),(-8,6.27,6.87),(-4,6,6.1),(1,6.15,6.5),(4,5.5,6.1)],trouser,10,.62)
    cable([(s*x,0,z) for x,z in [(6.24,2),(6.6,-12),(6.31,-24),(6.7,-34)]],.29,lamp,5)
    rings([(-44,5.1,5.4),(-39,5.5,5.92),(-35.5,6.44,6.67),(-34.2,6.55,6.7)],black,10)
    frame(side+'Foot',(s*8.8,0,9))
    rings([(-9,5.92,12,-5),(-8.43,6.15,12.34,-5),(-6.48,6.05,12.49,-5)],ink,10)
    rings([(-6.5,6,12.35,-5),(-3.64,6,12,-5),(-2.2,5.84,11.8,-4.8),
           (-1,5.44,8.6,-2.14),(2.3,5.23,5.7),(3.8,5.1,5.47)],rubber,12)
    box((0,-6,1),(9.9,3,1.65),black,.55,rot(26))
    cable([(-5,-12,-3),(-3,-12.73,-1.44),(0,-13,-1.24),(3,-12.73,-1.44),(5,-12,-3)],.4,ink,5)

# Portable electric typewriter. Its shell, harness, carriage and feed wheel move rigidly.
machine=kit.case
frame('Machine',part=machine)
box((0,-15,98),(23,11,8),black,.88)
box((0,-32,95),(48,34,4),black,1.3)
box((0,-32,98.61),(50,34.8,7.8),slate,1.2)
box((0,-32,102.14),(47,32,1.7),ink,.75)
box((0,-42,104),(47,15,7.17),iron,1.31)
box((0,-42,107.8),(46,13,1.65),steel,.64)
for s in [-1,1]:
    box((s*21,-25.1,102),(7,19,3.8),iron,.76)
    wall=[(s*23,-16,98),(s*23,-16,103),(s*23,-30,105),(s*23,-33,112.5),
          (s*23,-36,114.3),(s*23,-44,114.3),(s*23,-46,106),(s*23,-49,106),(s*23,-49,98)]
    panel(wall,(2.3*s,0,0),slate)
    rim=[V(p)+X*s*2.35 for p in wall]
    cable(rim[1:8],.41,edge,4)
    for y,z in [(-18,99.5),(-34,111),(-46,102),(-46,97)]:
        rod((s*25,y,z),(s*25.8,y,z),.61,ink,6)
    box((s*21.4,-49.2,100),(5.5,2.4,11),rubber,.7)
    plate((s*21.4,-50.32,100),4.4,8.4,.65,.7,steel)
    bolt((s*21.4,-50.6,98),.75)
    for j in range(2):
        rod((s*24,-40.7,99+j*3),(s*26.5,-40.7,99+j*3),1.31,ink)
        rod((s*26,-40.7,99+j*3),(s*27,-40.7,99+j*3),1.12,steel)
    # Braided service cable loops down from lumbar battery
    for j in range(2):
        path=[pin((s*7,14,121)),pin((s*13,15,118)),pin((s*(19+j*2),13,110)),
              (s*(24+j*2),9,98),(s*(27+j*2),4,90),(s*(30+j*2),-4,86-j*2),
              (s*(31+j*2),-12,87-j*2),(s*(30+j*2),-20,94-j*2),
              (s*(29+j*2),-26,98-j*2),(s*(29+j*2),-31,97-j*2),
              (s*(29+j*2),-36,97),(s*(28+j*2),-40.7,99+j*3),(s*26.4,-40.7,99+j*3)]
        cable(path,1.13 if not j else .81,black if not j else iron,5 if not j else 4)
    rod((s*28.85,-23,95),(s*28.85,-25.3,96),2.77,steel,6)
# Front air grille and horizontal return bar
box((0,-49.5,100),(36.7,1.28,8.68),steel,.7)
for i in range(-9,10):
    mark(machine,[(i*1.73+x,-50.2,99.8+z) for x,z in [(-.37,-2.2),(.37,-2.2),(.37,2.2),(-.37,2.2)]],ink)
box((0,-49.33,106.24),(42,1.38,1.52),ink)
box((0,-50,106.27),(38,.35,.47),lamp)
rod((-22,-46,109),(22,-46,109),.64,edge)
cable([(22,-40,112),(23,-39,117),(23,-35,118),(23,-33,122)],.72,steel,6)
rod((23,-33,121),(23,-33,124),1.27,black,6)
# Keys slope upward from space bar to the bank of type slugs.
for j in range(3):
    for i in range(9):
        x=(i-4)*3.95+(j%2)*1.03
        y=-22-4.1*j
        z=104.05+j*.77
        key=[(x+1.52*cos(tau*k/6),y+1.52*sin(tau*k/6),z+.45) for k in range(6)]
        loft([[(a,b,102.49) for a,b,_ in key],key],black,cap=False)
        mark(machine,key,steel)
        mark(machine,[(x+dx,y+dy,z+.49) for dx,dy in [(-.6,-.18),(.6,-.18),(.6,.18),(-.6,.18)]],ink)
box((0,-18,103.3),(19,2.8,1.65),slate,.51)
rod((-23,-40,110.65),(23,-40,110.65),3.29,black,14)
for s in [-1,1]:
    rod((s*22,-40,110.65),(s*26,-40,110.65),1.3,edge)
    rod((s*26,-40,110.65),(s*28,-40,110.65),2.9,ink,12)
    rod((s*28,-40,110.65),(s*28.7,-40,110.65),2.19,iron,10)

frame('Carriage',part=machine)
rod((-22,-44,111),(22,-44,111),.74,edge)
for s in (-1,1):
    box((s*14.2,-44,111.7),(2.3,2.7,4.1),iron,.42)
    box((s*14.2,-44,113.78),(1.54,1.3,.32),lamp)
box((0,-44,111.3),(7.2,2.6,2.7),steel,.34)
frame('Machine',part=machine)
# Art bible 1: red iron - the ribbon's spools, the ammunition she changes in the pause.
# On posts over the keys' deck, either side of the paper, in front of the platen.
for s in [-1,1]:
    x,y=17*s,-32.4
    rod((x,y,103),(x,y,107.6),1.2,black,8)
    rod((x,y,107.6),(x,y,108.5),3.8,red,14)
    rod((x,y,108.5),(x,y,110.6),3.1,black,12)
    rod((x,y,110.6),(x,y,111.5),3.8,red,14)
    rod((x,y,111.5),(x,y,112.3),1.2,ink,8)
    for k in range(3):
        a=tau*k/3
        box((x+2.2*cos(a),y+2.2*sin(a),111.6),(1.1,1.1,.2),ink,0,rot(math.degrees(a),'Z'))
    cable([(x-2.6*s,y-2.2,109.6),(s*10,-37.6,109.8),(s*3,-38.4,110.2)],.38,rubber,4)
if not loop:
    # A typed sheet rising out of the platen, leaning to her under the bail.
    def sheet(t):
        return V((0,-41.8+2.6*t-1.4*sin(pi*t),113+23*t))
    rows=[]
    for i in range(9):
        c=sheet(i/8)
        rows.append([c+V((-11,-.2,0)),c+V((11,-.2,0)),c+V((11,.2,0)),c+V((-11,.2,0))])
    loft(rows,paper,rounded=True)
    for k in range(7):
        t=.12+.11*k
        c=sheet(t)
        for side in (-1,1):
            w=[17,14,18,9,16,12,15][k]
            box(c+V((-8.5+w/2,side*.32,0)),(w,.12,.8),lamp)
else:
  # Cold-white loop of data tape over the cylinder
  for s in [-1,1]:
    path=[]
    for i in range(9):
        a=i*pi/16
        path.append((s*10.36*cos(a),-40+2.25*sin(a)-3.5*sin(2*a),112+20*sin(a)))
    rows=[]
    for i,p in enumerate(path):
        a=i*pi/16
        v=V((s*cos(a),0,sin(a)))
        rows.append([V(p)+v*3.47,V(p)+v*3.47+Y*1.64,V(p)-v*3.47+Y*1.64,V(p)-v*3.47])
    loft(rows,lamp,rounded=True)
    for t in [0,3]:
        cable([r[t] for r in rows],.31,trim,4)
box((0,-37.72,135),(36.2,3.23,3.31),black,.5)
box((0,-39.35,135.37),(30,.52,1.31),steel)
box((0,-39.65,135.33),(25,.13,.61),lamp)

# Model both hands in contact with the machine, then unfold them into the bind pose.
arms={
    'Right': [(-19.5,0,141),(-30,-1.7,112.8),(-15.4,-19.8,111.75),(-8.1,-24.39,111.62)],
    'Left': [(19.5,0,141),V((27,-8,118.5))+SHIFT*.5,V((16.64,-29.37,135.23))+SHIFT,
             V((13.65,-37.72,137.84))+SHIFT]}
for s,side in [(-1,'Right'),(1,'Left')]:
    shoulder,elbow,wrist,tip=map(V,arms[side])
    for is_lower,(a,b) in enumerate([(shoulder,elbow),(elbow,wrist)]):
        joint=side+('ForeArm' if is_lower else 'Arm')
        R=Z.rotation_difference((a-b).normalized()).to_matrix()
        frame(joint,a,R)
        length=(b-a).length
        if not is_lower:
            rings([(-length-2,5.25,5.19),(-length+1,6.1,6.4),(-length+4,5.55,5.76),
                   (-20,6.41,6.6),(-16,6.8,6.95),(-6,7.23,7.3),(0,7.25,7.4),
                   (3.45,5.9,6.23),(5,3.8,4.2)],coat,10,.51)
            rings([(-21.54,6.99,7.02),(-17.5,7.21,7.21)],black,12)
            box((s*6.54,0,-18.54),(3.45,8.4,11.43),iron,.7)
            box((s*8.15,0,-18.52),(1.4,7.2,9.78),steel,.46)
            box((s*8.97,0,-16.13),(.36,5.3,1.67),lamp)
            box((s*8.97,0,-21),(.39,1.06,1.06),red)
            cable([(s*6,-2,-15),(s*7,3,-11),(s*8,3,-6),(s*5,4,0),(0,3,3)],.66,black)
        else:
            rings([(-length,4.93,4.52),(-length+4,5.24,5.01),(-length+8,5.43,5.15),
                   (-9,5.83,6.44),(-5,5.58,5.4),(-2,6.31,6.39),(2.3,5.29,5.4),(4.5,3.28,3.2)],coat,10,.45)
            rings([(-length-.54,4.33,4.18),(-length+2.6,4.56,4.6)],black)
            rings([(-length+.2,5.34,4.93),(-length+5,5.66,5.47)],slate)
            rings([(-length+.5,5.43,5.14),(-length+1.12,5.6,5.26)],lamp)
            cable([(s*5.31,0,-length+1),(s*5.53,0,-length+9),
                   (s*5.94,0,-10),(s*6.19,0,-4),(s*5.91,0,.2)],.32,lamp,5)

hand_start=len(body.faces)
def connect(a,b,nail=False):
    for i in range(len(a)):
        j=(i+1)%len(a)
        body.face((a[i],a[j],b[j],b[i]),'AB8882' if nail and i in (1,2) else face)

def palm(name,profiles):
    # One continuous palm with a dorsal and palmar arc for each finger.
    frame(name)
    radial=radials[name]
    previous=None
    for i,(x,y,z,width,height,roll) in enumerate(profiles):
        angle=radians(roll)
        dorsal=Z*cos(angle)+radial*sin(angle)
        across=radial*cos(angle)-Z*sin(angle)
        if name=='LeftHand' and i>=2:
            across=across.lerp(-X,(i-1)/3).normalized()
        section=[(1,0),(.93,.55),(.75,.82),(.5,.84),(.25,.97),(0,.93),
                 (-.25,.95),(-.5,.82),(-.75,.79),(-.93,.48),(-1,0),
                 (-.93,-.61),(-.75,-.8),(-.5,-.82),(-.25,-.76),(0,-.7),
                 (.25,-.78),(.5,-.95),(.75,-.94),(.93,-.55)]
        row=[body.vertex(V((x,y,z))+across*(a*width)+dorsal*(b*height)) for a,b in section]
        if previous is None:
            body.face(row[::-1],face)
        else:
            connect(previous,row)
        previous=row
    mid=[row[0]]+[body.vertex(V((x,y,z))+across*(a*width)) for a in (.5,0,-.5)]+[row[10]]
    return [[mid[k],row[1+2*k],row[2+2*k],row[3+2*k],mid[k+1],
             row[17-2*k],row[18-2*k],row[19-2*k]] for k in range(4)]

def digit(path,width_dir,web=None):
    points=[V(p[:3]) for p in path]
    previous=web
    for i,(p,(_,_,_,r)) in enumerate(zip(points,path)):
        axis=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        across=(width_dir-axis*width_dir.dot(axis)).normalized()
        back=axis.cross(across)
        row=[body.vertex(p+r*(across*cos(j*tau/8)+back*.92*sin(j*tau/8))) for j in range(8)]
        if previous is None:
            body.face(row[::-1],face)
        else:
            connect(previous,row,i==len(path)-2)
        previous=row
    apex=body.vertex(points[-1]+axis*r*.32)
    for i in range(8):
        body.face((previous[i],previous[(i+1)%8],apex),face)

# The thumb points toward the space bar on the right, under the guide on the left.
radials={'RightHand':V((.52,.854,0)).normalized(),'LeftHand':V((-.948,.318,0)).normalized()}
right_web=palm('RightHand',[(-17.4,-18.45,111.62,2.77,1.9,3),(-15.4,-19.8,111.75,2.83,1.94,3),
                  (-13.6,-21.12,111.66,3.54,2.07,5),(-11.21,-22.67,111.73,3.99,1.94,6),
                  (-9.74,-23.44,111.82,4.18,1.65,5)])
digit([(-14.65,-19.48,111.18,1.65),(-13.07,-18.96,110.61,2.1),
       (-11.6,-18.54,109.64,1.68),(-10.28,-17.67,108.45,1.33),
       (-9.19,-17.58,107.61,1.16),(-7.71,-17.8,106.36,1.02),
       (-7.27,-18,106.15,.55)],V((.2,.72,.69)))

# Each finger pivots at its own knuckle and descends onto a different key.
key_roots=[]
targets=[(-2.28,-25.65,105.32),(-4.04,-26.91,105.32),(-5.04,-29.47,106.09),(-7.98,-30.13,106.09)]
for k,(x,y,z) in enumerate(targets):
    frame('Key'+str(k))
    p=V((-8.59,-24.23,111.74))+radials['RightHand']*(2.97-1.98*k)
    p.z+=[-.12,.15,.06,-.31][k]
    key_roots.append(p)
    q=V((x,y,z))
    r=[.99,1.02,.94,.83][k]
    near=p.lerp(q,.49)+Z*2.15
    bend=p.lerp(q,.8)+Z*1.53
    digit([(*p,1.16*r),(*near,r*.94),
           (*bend,r*.88),(x-.19,y+.08,z+1.91*r,r*.83),
           (x,y,z+.59*r,r*.73),(x,y,z+.115,.43*r)],radials['RightHand'],right_web[k])

left_web=palm('LeftHand',[(17.65,-27.48,133.95,2.71,1.93,0),(16.64,-29.37,135.23,2.86,1.93,1),
                 (15.57,-31.92,136.72,3.56,1.96,2),(14.43,-34.24,137.51,4,1.85,4),
                 (13.71,-36.1,137.85,4,1.53,2)])
digit([(16,-30.51,135.15,1.64),(14.59,-32.12,135.13,2.01),(12.48,-33.51,134.89,1.65),
       (10.91,-34.45,134.12,1.25),(10.05,-35.62,133.06,1.13),
       (10.2,-37.26,132.39,1),(10.53,-37.82,132.35,.49)],V((.48,.2,-.91)))
for k in range(4):
    x=10.6+1.94*k
    r=[.99,1,.93,.82][k]
    dz=[0,.18,.04,-.32][k]
    digit([(x+.27,-37.52,138.02+dz,1.1*r),
           (x,-39.74,137.13+dz,r),(x-.18,-40.63,135.66,r*.91),
           (x-.32,-40.55,134.31-dz,r*.85),(x-.42,-39.38,132.83-dz,r*.78),
           (x-.44,-38.47,132.65-dz,r*.46)],X,[left_web[k][(4-i)%8] for i in range(8)])

hand_faces=range(hand_start,len(body.faces))
body.round_faces.update(hand_faces)

# Rest transforms for the same hierarchy as the other floor-three uniforms.
add('Hips',(0,0,94),(0,0,104))
add('Spine',(0,0,104),(0,0,113),'Hips')
add('Spine1',(0,0,113),(0,0,121),'Spine')
add('Spine2',(0,0,121),(0,0,145),'Spine1')
add('Neck',(0,0,145),(0,-2,153),'Spine2')
add('Head',(0,-2,153),(0,-3,176),'Neck')
jaw((0,-4,156.5),(0,-12,152))
add('Machine',at('Machine',(0,-16,98)),at('Machine',(0,-30,98)),'Spine2')
add('Carriage',at('Carriage',(0,-44,111)),at('Carriage',(5,-44,111)),'Machine')
arm_pose={}
for s,side in [(-1,'Right'),(1,'Left')]:
    points=list(map(V,arms[side]))
    rest=points[0]
    parent=side+'Shoulder'
    add(parent,(s*7,0,141),rest,'Spine2')
    for start,end,limb in zip(points,points[1:],('Arm','ForeArm','Hand')):
        name=side+limb
        delta=end-start
        vector=rot(-s*29,'Y')@(-Z)*delta.length
        R=delta.rotation_difference(vector).to_matrix()
        if limb=='Hand':
            # Resolve roll explicitly. In the bind pose thumbs face forwards.
            fwd=delta.normalized()
            side_axis=Z.cross(fwd).normalized()
            hand_basis=M((fwd,side_axis,fwd.cross(side_axis))).transposed()
            axis=vector.normalized()
            lateral=s*Y
            rest_basis=M((axis,lateral,axis.cross(lateral))).transposed()
            R=rest_basis@hand_basis.transposed()
        arm_pose[name]=R.transposed()
        add(name,rest,rest+vector,parent)
        if name=='RightHand':
            for k,base in enumerate(key_roots):
                add('Key'+str(k),rest+R@(base-start),rest+R@(V(targets[k])-start),name)
        for i,b in enumerate(body.bones):
            if b==name or (b.startswith('Key') and name=='RightHand'):
                body.verts[i]=(rest+R@(body.verts[i]*100-start))*.01
        rest=rest+vector
        parent=name
    def leg(z,y=0): return (8.8*s,y,z)
    add(side+'UpLeg',leg(94),leg(51),'Hips')
    add(side+'Leg',leg(51),leg(9),side+'UpLeg')
    add(side+'Foot',leg(9),leg(3,-13),side+'Leg')
    add(side+'ToeBase',leg(3,-13),leg(3,-18),side+'Foot')

rig=skeleton('Typist')
objects=[body.build('Uniform'),machine.build('Typewriter')]
for obj in objects:
    obj.parent=rig
    obj.modifiers.new('Skin','ARMATURE').object=rig
mouth(objects[0],155.44,3.0,-5,droop=-.2)
paint(objects,'Typist',clean_faces=hand_faces)

# Feet are planted. Upper body, console and hands share one rocking movement.
scene.render.fps=24
scene.frame_start,scene.frame_end=1,49
def type_line(f):
    scene.frame_set(f)
    t=(f-1)/48
    phase=t*tau
    press=min(1,max(0,6*(.77-t)))
    upper=rot(5+1.15*sin(phase*2)+.32*sin(phase*10)*press)
    pose={'Spine':upper,'Head':rot(5+5*sin(phase*2)-7*(1-press)*sin(phase*2)**2)@rot(-9*cos(phase),'Z')}
    # She mutters over the keys.
    pose['Jaw']=pose['Head']@rot(7*talk(2*t))
    offsets={'Hips':-Z*.078,'Carriage':X*(.071*(1-cos(phase))*.5)}
    for side,s in [('Right',-1),('Left',1)]:
        ankle=V((s*17,-20*s,-77.2))
        d=ankle.length
        knee=ankle*.5+ankle*(43**2-42**2)/(2*d*d)
        front=V((s*.44,-1,0))
        front=(front-ankle*front.dot(ankle)/d**2).normalized()
        knee+=front*sqrt(43**2-knee.length_squared)
        pose[side+'UpLeg']=(-Z).rotation_difference(knee).to_matrix()
        pose[side+'Leg']=(-Z).rotation_difference(ankle-knee).to_matrix()
        pose[side+'Foot']=rot(s*26,'Z')
    for b,R in arm_pose.items():
        pose[b]=upper@R
    press_wrist=sin(phase*4)**2*press
    wrist_axis=radials['RightHand']
    pose['RightHand']=upper@rot(-1.85*press_wrist,wrist_axis)@arm_pose['RightHand']
    for k in range(4):
        lift=sin(phase*5+k*pi/4)**2*10*press
        pose['Key'+str(k)]=upper@rot(-lift-1.6*press_wrist,wrist_axis)@arm_pose['RightHand']
    for name,(a,b,parent) in bones.items():
        pb=rig.pose.bones['mixamorig:'+name]
        parent_rot=pose[parent] if parent else I
        current=pose.setdefault(name,parent_rot)
        rest=pb.bone.matrix_local.to_3x3()
        q=(rest.inverted()@parent_rot.inverted()@current@rest).to_quaternion()
        if q.w<0: q.negate()
        pb.rotation_quaternion=q
        pb.keyframe_insert('rotation_quaternion',frame=f)
        if name in offsets:
            pb.location=rest.inverted()@offsets[name]
            pb.keyframe_insert('location',frame=f)
for f in range(1,50): type_line(f)
typing=rig.animation_data.action
typing.name='Typist_Typing'
talk_clip,shout_clip=mouth_clips(rig,'Typist',8,16,24)
stash(rig,[('Typist_Typing',typing),('Typist_Talk',talk_clip),('Typist_Shout',shout_clip)])
export_clips(out/'model.glb',[rig,*objects])
play(rig,typing)
scene.frame_set(1)
bpy.context.view_layer.update()
view=studio()
view(-49,23,2.14,(.03,-.15,.85))
render=save_scene(out,'typist.blend')
render('typing')
if '--quick' not in sys.argv:
    scene.render.resolution_x=700
    scene.render.resolution_y=840
    view(-35,45,2.24,(.025,-.13,.91))
    render('game_view')
    rig.data.pose_position='REST'
    view(0,0,2.34,(0,0,.92))
    render('front')
    view(150,13,2.42,(0,0,.92))
    render('back')
    if '--movie' in sys.argv:
        rig.data.pose_position='POSE'
        scene.render.resolution_x=560
        scene.render.resolution_y=680
        scene.cycles.samples=4
        view(-34,28,2.12,(.025,-.14,.86))
        scene.frame_end=48
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'typing.mp4')
        bpy.ops.render.render(animation=True)
        play(rig,typing)
    if '--movie' in sys.argv or '--mouth' in sys.argv:
        rig.data.pose_position='POSE'
        view(12,9,.42,(0,-.12,1.58))
        movie(out/'mouth.mp4',rig,[talk_clip,shout_clip])
