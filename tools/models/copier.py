"""Copier. Blender 4.2 -b --factory-startup -P tools/models/copier.py -- --movie"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

kit.smooth=True
out=Path(__file__).resolve().parents[2]/'assets/characters/copier'
if '--out' in sys.argv:
    out=Path(sys.argv[sys.argv.index('--out')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
sides=[(-1,'Right'),(1,'Left')]
gear,flex=Part(),Part()
uniform='68696E'
trouser='55565A'
lapel='A5A4A4'
skin='BDA59A'
hair='312A28'
strand='50433B'
shade='755951'
lip='703D40'
glove='424247'
sheets={}
weights=[]
add('Hips',(0,0,92),(0,0,103))
add('Spine',(0,0,103),(0,-1,118),'Hips')
add('Spine1',(0,-1,118),(0,-2,130),'Spine')
add('Spine2',(0,-2,130),(0,-3,145),'Spine1')
add('Neck',(0,-3,145),(0,-4,155),'Spine2')
add('Head',(0,-4,155),(0,-5,176),'Neck')
add('Scanner',(0,17,116),(0,17,168),'Spine2')

def sheet(points,c):
    part=kit.geo
    ids=[part.vertex(v) for v in points]
    sheets[part,tuple(sorted(ids))]=ids
    part.face(ids,c)

def stripe(x,y,z,w,h,c):
    sheet([(x+i*w/2,y,z+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],c)

def screen(name,centre,R,w,h,style=0):
    frame(name,centre,R,gear)
    plate((0,0,0),w,h,2.1,1.1,iron)
    plate((0,-1.16,0),w-1,h-1,.8,.67,edge)
    stripe(0,-1.64,0,w-1.6,h-1.6,lamp)
    stripe(0,-1.78,0,w-2.65,h-2.65,'70767C')
    if style==2:
        stripe(0,-1.91,0,w-3.25,h-3.25,'A2A6AA')
        stripe(-w*.17,-2,.15,w*.19,.39,lamp)
        return
    stripe(0,-1.91,h*.29,w*.68,.55,lamp)
    for k in range(4):
        width=(.42 if k in [0,2] else .3)*w
        stripe(w*.32-width/2,-1.93,h*(.135-.115*k),width,.42 if k else .71,lamp)
    stripe(-w*.23,-1.92,-.035*h,.16*w,h*.41,lamp)
    stripe(-w*.23,-2.05,-.035*h,.11*w,h*.34,'9EA2A6')
    if style:
        stripe(0,-1.9,-h*.32,w*.67,.51,lamp)

def tape(points,w,c,axis=X):
    rails=[]
    for p in points:
        a=V(p)-axis*w/2
        b=a+axis*w
        rails.append([a,b,b+Y*.64,a+Y*.64])
    loft(rails,c,rounded=True)

def oval(p,r,c,n=10):
    x,y,z=p
    rings([(z+sin(a)*r[2],cos(a)*r[0],cos(a)*r[1],y,x)
           for a in map(radians,[-77,-39,0,39,77])],c,n)

def limb(p,q):
    return Z.rotation_difference((V(q)-V(p)).normalized()).to_matrix()

# One continuous surface through brow, cheekbones, jaw and chin.
face_origin=V((0,-5,163))
frame('Head',face_origin)
rows=[]
for z,w,front,back,cheek in [
    (-12.3,1.63,-9.4,-3,0),(-11.6,3.54,-10.07,1,0),(-10,5.08,-10.26,3,.12),
    (-8.4,6.12,-10.14,5.1,.12),(-6.9,6.97,-10.45,6.1,.03),(-4.3,7.88,-10.31,7.5,.4),
    (-2.4,8.48,-10.18,8.42,.84),(-1.25,8.67,-10.09,9,.56),(.15,8.8,-9.93,9.78,-.31),
    (1.7,8.94,-10.34,10.1,.09),(3.1,9,-10.59,10.21,.13),(6.1,9,-10.56,10,0),
    (9.1,7.95,-9.34,8.8,0),(11.8,5.7,-6.83,6.34,0),(13.1,2.8,-3.3,3,0)]:
    row=[]
    for j in range(28):
        a=j*tau/28
        x=w*sin(a)
        d=math.copysign(max(0,1-abs(sin(a))**2.48)**(1/2.48),cos(a))
        y=(back+front-(back-front)*d)/2
        y-=cheek*max(0,d)*math.exp(-((abs(x)-5)/2.45)**2)
        row.append((x,y,z))
    rows.append(row)
loft(rows,skin,rounded=True)
rings([(-5.3,.77,.71,-10.62),(-4.88,1.71,1.27,-10.94),(-4.14,1.55,1.74,-11.19),
       (-3.54,1.23,1.7,-11.1),(-1.1,.92,1.22,-10.42),(1.6,1.08,.67,-10.14)],skin,12)
for s,side in sides:
    def makeup(path,y,c):
        panel([(s*x,y+.23*(x-3.7),z) for x,z in path],(0,.64,0),c)
    makeup([(1.45,-.08),(3.2,.69),(5.4,.85),(6.84,1.04),(5.23,-.67),(3.7,-.9),(2.18,-.56)],-10.65,'352729')
    makeup([(1.8,-.13),(3.66,.24),(5.87,.45),(4.68,-.41),(3.4,-.58)],-10.78,'A18A83')
    makeup([(3.12,.18),(4.45,.29),(4.53,-.34),(3.9,-.57),(3.21,-.46)],-10.91,eye)
    makeup([(1.13,1.39),(1.42,2.25),(4.87,3.04),(6.99,2.31),(5.05,2.47),(2,1.41)],-11.06,hair)
    oval((1.15*s,-11.18,-4.75),(.62,.54,.43),skin,7)
    rod((.77*s,-11.89,-4.96),(1.45*s,-11.56,-4.87),.18,shade,5,.11)
    panel([(0,-10.78,-7.16),(.74*s,-10.84,-6.87),(1.49*s,-10.74,-6.98),
           (2.84*s,-10.12,-7.64),(1.2*s,-10.76,-7.55),(0,-10.84,-7.51)],(0,.56,0),lip)
    panel([(0,-10.84,-7.55),(2.76*s,-10.14,-7.57),(1.42*s,-10.63,-8.12),
           (0,-10.71,-8.24)],(0,.63,0),'915859')
    cable([(0,-10.92,-7.52),(1.3*s,-10.8,-7.55),(2.88*s,-10.18,-7.64)],.11,ink,4)
# Combed hair, a tight knot and the headset band.
rings([(-7,5.3,4.2,5.1),(-2,8.8,7.2,3.9),(3,9.72,9.51,1.72),(7,9.95,10.77,.44),
       (10.4,8.73,10.37,.54),(13.48,6.32,7.88,.8),(14.82,3.5,4.9,1.12)],hair,18)
oval((0,12.76,9.53),(7.63,6.36,7.39),hair,14)
rod((0,8.4,7.2),(0,10.59,8.34),6.6,ink,12)
for s,side in sides:
    for k in range(4):
        line=[(s*(.47+2*k),-10.58+.81*k,6.86+.35*k),(s*(1.55+2.25*k),-9+1.26*k,10.56-.55*k),
              (s*(2.22+2.28*k),-5+k,13.66-1.59*k),(s*(2.49+2.19*k),1,14.48-1.64*k),
              (s*(2.06+1.88*k),6.5,13.46-1.38*k),(s*(1.47+k),10,10.66-.72*k)]
        sections=[]
        for i,p in enumerate(map(V,line)):
            up=V((s*k*.24,[-1,-.8,-.35,0,.39,.78][i],[.19,.57,.91,1,.9,.7][i])).normalized()
            a=(V(line[min(5,i+1)])-V(line[max(i-1,0)])).cross(up).normalized()
            w=[.76,1.6,2.04,2.13,1.89,1.25][i]
            sections.append([p+w*a*cos(j*tau/6)+up*w*.63*sin(j*tau/6) for j in range(6)])
        loft(sections,hair,lambda i,j:(strand if j==1 else hair,1),rounded=True)
    for k in range(2):
        cable([(s*(1+3*k),9,15),(s*(2+3*k),14.7,16-k),(s*(3+3*k),18.6-k,11),
               (s*(3.6+2*k),17.6-k,6),(s*3,14.2,3.2)],.65,strand,5)
clean=range(len(body.faces))
frame('Head',face_origin,part=gear)
for r,c,d in [(11.16,black,4.8),(11.95,steel,4.1)]:
    band=[]
    for j in range(17):
        a=pi*j/16
        band.append([((r+k)*cos(a),y,1+(r+k)*1.3*sin(a)) for k,y in [(0,-d/2),(0,d/2),(.84,d/2),(.84,-d/2)]])
    loft(band,c)
for s,side in sides:
    frame('Head',face_origin,part=gear)
    rod((s*8.15,0,-.8),(s*11.7,0,-.8),5,black,10)
    plate((s*11.4,0,-.5),9,10,3.9,1.3,slate,rot(90*s,'Z'))
    plate((s*13.53,0,-.5),6.8,7,1,1,steel,rot(90*s,'Z'))
    for i in range(3):
        box((s*14.1,-1.7+1.7*i,-.6),(.48,.86,4),rubber)
    box((s*11.88,-4.66,-1.7),(1.31,.86,2.5),red)
    rod((s*10.56,-2,3.4),(s*8.06,-8.6,4.9),1.2,iron)
    screen('Head',face_origin+V((s*6.91,-8.84,5.93)),rot(41*s,'Z')@rot(-4),9.48,6.53,2)
frame('Head',face_origin,part=gear)
cable([(-11.6,-2,-2.9),(-10,-5.6,-6.5),(-8.2,-9.4,-8.1),(-4.6,-12.1,-8.56)],.76,black,7)
rod((-6,-11.4,-8.51),(-3.2,-12.8,-8.61),1.11,iron)

# Buttoned service uniform, collar and harness.
frame('Neck')
rings([(141,6.6,6,-2),(148,5.23,5.45,-2.5),(154,5.1,5.38,-3),(159,6.18,6.42,-3)],skin,14)
frame('Spine2')
rings([(88,21.6,13.93),(90,21.77,14.14),(94,20.23,13.58),(101,17.4,11.38),(109,14.4,10.12,-.6),
       (118,14.85,10.9,-1.1),(122,16.3,11.9,-1.6),(128,17.78,13.43,-2.55),
       (133,18.54,12.73,-2.54),(139,19.65,10.78,-2.54),(143,19.7,9.24,-2.52),
       (146,15.5,7.88,-2.61),(148,7,6,-2.64)],uniform,18,.17)
rings([(144,7.6,7.84,-2.18),(149,7,6.67,-2.67),(150.6,6.53,6.44,-3)],lapel,16)
rings([(143,1.2,1.29,-13),(145.38,2.52,1.81,-12.16),(147,2.35,1.74,-11.08)],black,8)
tape([(0,-13.6,145),(0,-15,139),(0,-17.5,130),(0,-14.5,121),(0,-12.44,113),(0,-12,108)],5.38,black)
panel([(-2.66,-12.28,109),(2.66,-12.28,109),(0,-12.39,105.6)],(0,1.5,0),black)
tape([(-4,-14,88),(-4,-13.64,94),(-4,-11.4,104),(-4,-11.25,115),(-4,-13.47,122),(-4,-16,129)],.65,rubber)
for z,y in [(94,-13.64),(108,-11.22),(115,-11.94),(121,-13.4)]:
    bolt((-5.29,y,z),1,iron)
rings([(99,18.9,12.4),(100,19,12.63),(104,18,12.11)],black,18)
box((0,-12.7,101.4),(8.2,1.86,5.24),steel,.52)
box((0,-13.75,101.4),(5.5,.51,3.14),black)
for s,side in sides:
    frame('Spine2')
    panel([(s*x,y,z) for x,y,z in [(1.4,-12,147),(5.4,-14.6,140.4),(8.1,-10,145.5),(6.1,-7,150)]],(0,1.1,0),lapel)
    tape([(s*9,-17,132),(s*12,-12.04,140),(s*14,-8,145.6),(s*14.36,-2,147.2),
          (s*14.6,4,145.76),(s*13.9,10,140),(s*11,14,123)],4.64,black)
    cable([(s*10.1,-15,129.2),(s*15.3,-10.78,126),(s*17,-3,122),
           (s*16.8,4,120),(s*14,12,120)],1.82,black,7)
    R=rot(28*s,'Z')@rot(-25)
    plate((s*12,-12.67,139),6.35,5,1.6,.6,steel,R)
    plate((s*12,-13.32,139.5),4.67,3,1,.41,black,R)
    box((s*9.97,-11.03,101.6),(2,2.91,6),rubber,.4,rot(31*s,'Z'))
    tape([(s*10.2,-12.85,89),(s*9,-9.41,105),(s*8.46,-9.71,114),(s*10.3,-10.3,121)],.69,iron)
    panel([(s*x,y,z) for x,y,z in [(11,-12.34,96),(17.2,-8,97.3),(17.7,-8.55,94.1),(11,-12.88,92.63)]],(0,1.3,0),trouser)
frame('Spine2',part=gear)
plate((0,-17.23,131.5),21,15.2,5.3,1.83,black,rot(-17))
screen('Spine2',(0,-20.3,132.45),rot(-17),19.7,14,1)
box((0,-.8,7.21),(3.36,.96,.78),badge)
for s,_ in sides:
    rod((s*9.01,0,-3),(s*11.37,0,-3),1.72,iron)
    bolt((s*9.3,-1.3,-4.21),.55,red)

# Split stance and steel-toe boots. Heights are measured from the floor.
frame('Hips')
rings([(85,9,7),(90,18.29,11),(97,18.92,12.47),(101,16.5,10)],trouser,18)
for s,side in sides:
    hip=V((s*9,0,94))
    knee=V((s*17,6*s-8.3,52))
    ankle=V((s*24,11*s,9))
    toe=ankle+rot(23*s,'Z')@V((0,-16,-4))
    add(side+'UpLeg',hip,knee,'Hips')
    add(side+'Leg',knee,ankle,side+'UpLeg')
    add(side+'Foot',ankle,toe,side+'Leg')
    frame(side+'UpLeg',knee,limb(knee,hip))
    rings([(-4,6.75,7.2),(-.7,7.54,8.15),(3,7.45,7.71),(6.5,8.74,9.15),
           (9,7.87,8.75),(14,9.4,9.65),(25,9.84,10.7),(34,10.68,11.66),(42,10.19,11.48),(46,9.17,10.32)],trouser,14,.91)
    cable([(s*x,-2,z) for x,z in [(6.67,.2),(8.1,7),(8.9,14),(9.39,25),(9.93,34)]],.43,iron,5)
    frame(side+'Leg',ankle,limb(ankle,knee))
    rings([(3,6.16,6.3),(7,6.27,6.52),(9.4,7.71,7.53),(11.8,6.39,6.43),(15,8.36,8.33),
           (17.85,6.79,6.87),(21,7.79,8.22),(27,7.77,8.57,.96),(33,7.38,8,.8),(38,6.97,7.41),
           (41,7.31,7.68),(46,6.25,6.7)],trouser,12,.94)
    rings([(4,6.28,6.55),(6.1,6.9,6.97),(8.1,6.95,7.11)],black,12)
    frame(side+'Foot',ankle,rot(23*s,'Z'))
    rings([(-9,6.79,13.4,-5.7),(-8.34,6.95,13.59,-5.7),(-5.71,6.94,13.46,-5.7)],ink,14)
    rings([(-5.7,6.93,13.45,-5.69),(-3.52,6.81,13.28,-5.68),(-1.18,6.46,12.6,-5.31),
           (1,5.79,9,-2.38),(3,5.68,6.59),(6.91,5.78,6.1)],rubber,14)
    plate((0,-13.73,-1.19),10.85,8.36,1.73,2,iron,rot(-74))
    cable([(-5.41,-11,-3.18),(-4.3,-11,-.37),(0,-11,.48),(4.3,-11,-.37),(5.41,-11,-3.18)],.52,ink,5)
    for k in range(4):
        box((0,-9.78+1.27*k,.76+k*1.14),(8,.98,1.16),black,R=rot(32))
    for y in [-13,-7,2]:
        box((0,y,-7.07),(12.48,2.13,2.3),black)

# Shoulder-mounted photocopier with a split scan gate and central paper rollers.
frame('Scanner',part=gear)
plate((0,21,130),45,64,23,4,black)
plate((0,29,130),47,61,14,3,slate)
plate((0,36.4,130),40,52,2.8,2.5,iron)
plate((0,38.2,128),34,33,1.8,1.3,black)
plate((0,39.3,128),30,29,1.5,1,slate)
for z in [120,124,128,132,136]:
    box((0,40.34,z),(25,.86,1.81),ink)
box((0,38.18,149),(23,1.6,3),lamp)
plate((0,26,168),50,50,21,2.78,ink)
plate((0,26,186),47,15,22.64,2.38,black)
plate((0,25.9,157),47,20,22.55,1.36,iron)
plate((0,26.8,172.5),46,10,17,1.52,black)
rod((-21,17.8,172),(21,17.8,172),2.88,steel,10)
for x in range(-18,20,4):
    rod((x-1.11,17.8,172),(x+1.11,17.8,172),3,black)
box((0,14.74,181),(42,1.5,3.6),iron)
for s,side in sides:
    x=33*s
    plate((s*25.39,26,168),4.8,48,20,1.6,rubber)
    plate((x,26,168),14.6,52,22,2.32,rubber)
    plate((x,15,168),13.3,49,3,1.7,steel)
    plate((x,13.32,168),10,45,2,1.17,ink)
    plate((x,12.13,168),6.53,41.7,1.32,1,lamp)
    plate((x,37.22,168),10,43,2,1.39,black)
    box((x,38.35,168),(3.5,1,37.4),lamp)
    for z in [146,190]:
        bolt((x,12.24,z),.7,black)
    for z in [149,183,189]:
        bolt((s*20,14.56,z),.93)
    box((40.87*s,26,168),(3,16,19),rubber,1)
    box((s*42.61,26,168),(1.2,11,13),slate)
    for z in [164,168,172]:
        box((s*43.29,26,z),(.6,8,2.13),black)
    plate((s*22.48,21,126),7,48,18,2,iron)
    box((s*22.81,12.03,144),(6,2,7.91),steel,.82)
    bolt((s*22.8,10.98,144),1.35,badge)
    cable([(s*11,18,158),(s*11,10.7,158),(s*13,8,155),(s*15,8.41,151),(s*16,15,148)],1.76,black,7)
    cable([(s*9.36,-.9,158),(s*12.7,2.7,153),(s*14.25,6.2,149),(s*13.8,13,144)],1.14,rubber,6)
    cable([(s*10.9,-18.95,128.8),(s*13,-18.41,122),(s*17.53,-14.84,117),
           (s*19.56,-8,115.5),(s*20.39,4,117),(s*20,13,122)],1.28,black,7)

def hose(points,r,c,joint):
    # A smooth loop with skin weights fading from the scanner to the wrist.
    frame('Scanner',part=flex)
    knots=list(map(V,points))
    path=[]
    for i,(b,d) in enumerate(zip(knots,knots[1:])):
        a,e=knots[max(i-1,0)],knots[min(i+2,len(knots)-1)]
        for t in (0,.25,.5,.75):
            path.append(b+(d-a)*t*.5+(2*a-5*b+4*d-e)*t*t*.5+(3*(b-d)+e-a)*t**3*.5)
    path.append(knots[-1])
    start=len(flex.verts)
    face_start=len(flex.faces)
    cable(path,r,c,7)
    for j in range(face_start,len(flex.faces)-2):
        flex.round_faces.add(j)
        flex.colors[j]=(c,1.38 if (j-face_start)//7%2 else .81)
    for i in range(len(path)):
        t=i/(len(path)-1)
        w=t*t*(3-2*t)
        weights.append((list(range(start+i*7,start+(i+1)*7)),joint,w))

for s,side in sides:
    arm,fore,hand=side+'Arm',side+'ForeArm',side+'Hand'
    shoulder=V((s*19,-2,140))
    elbow=V((s*27,-12,112 if s<0 else 113))
    A=rot(3 if s<0 else 15,'Z')@rot(-6 if s<0 else -10)
    wrist=elbow+A@V((0,-28.3,0))
    H=A@rot(-s*10,'Z')@rot(9 if s<0 else 4)@rot(-s*9,'Y')
    add(side+'Shoulder',(s*7,-2,143),shoulder,'Spine2')
    add(arm,shoulder,elbow,side+'Shoulder')
    add(fore,elbow,wrist,arm)
    add(hand,wrist,wrist+H@V((0,-13,0)),fore)
    frame(arm,elbow,limb(elbow,shoulder))
    rings([(-6,4.7,5.6),(-3,6.52,7.44),(2,6.69,7.51),(5,7.44,8.29),(8,6.78,7.61),
           (13,7.22,7.63),(22,7.89,8.1),(28,8.51,8.4),(32,7.88,7.84),
           (35,5.79,6.05),(36.55,3.54,4.28)],uniform,12,.56)
    rings([(14,7.81,8.34),(18,8.31,8.67)],black,12)
    screen(arm,elbow+V((s*4.59,1.28,17.8)),rot(s*70,'Z')@rot(-19),12.8,17.1,1)
    frame(fore,elbow,A@rot(90))
    rings([(-3,5.25,5.41),(1,7.2,7.12),(5,7.83,7.79),(8,6.7,6.54),(12,6.54,6.57)],uniform,11,.75)
    # Control bracers slope around the radius, exposing the screen from above.
    frame(fore,elbow,A,gear)
    for y,r,end,col in [(7,7.26,9,black),(9,7.69,24,iron),(24,7.11,26,steel),(26,5.71,28.8,black)]:
        rod((0,-y,0),(0,-end,0),r,col,12,r*.956)
    B=A@rot(-36 if s<0 else -6,'Y')
    screen(fore,elbow+B@V((0,-16.68,7.11)),B@rot(-90),13.58,20.23,1)
    frame(fore,elbow,B,gear)
    box((0,-16.68,5.45),(11.74,16.76,2.4),black)
    frame(fore,elbow,A,gear)
    for y in [10,23]:
        box((s*7,-y,-.4),(2.3,3.64,6),slate,.51)
    box((s*7.7,-16.5,.4),(1.4,6,3),black)
    box((s*8.46,-16.5,.4),(.38,4,1.3),steel)
    # Three independent service loops per cuff, clear of the legs.
    for k in range(3):
        z=133-8*k
        q=elbow+A@V((s*(3.46-k*2.7),-19.71+k*4.56,-6.7))
        frame('Scanner',part=gear)
        rod((s*22,23,z),(s*28.3,23,z),3.12,black)
        rod((s*28,23,z),(s*29.57,23,z),2.43,steel)
        frame(fore,q,part=gear)
        rod((0,0,2.1),(0,0,-1.96),2.26,iron)
        rod((0,0,-1.55),(0,0,-2.61),1.98,black)
        hose([(s*29.4,23,z),(s*(36+1.6*k),20,z-4),(s*(45+1.9*k),7,z-15),
              (s*(46+1.86*k),-9,94-k*7),(s*(40+k*1.6),-21,88-k*6.4),
              (q.x+s*2,q.y,92-k*4.2),q-Z*2],1.48-k*.17,[black,rubber,ink][k],fore)
    # Glove backs face up. Both thumbs oppose the index fingers on the medial side.
    frame(hand,wrist,H)
    rings([(-2.87,3.24,4.22,-4),(-1.84,4.22,5.28,-4.45),(1.1,4.42,5.46,-4.45),
           (2.31,3.95,4.43,-4.3),(2.79,3.43,3.6,-4.15)],glove,12)
    def digit(line,r):
        pts=[V((s*x,y,z)) for x,y,z in line]
        for j,(a,b) in enumerate(zip(pts,pts[1:])):
            u=(b-a).normalized()
            rod(a-u*.26,b+u*.36,r*(1-.09*j),glove if j!=1 else slate,7,r*(.925-.09*j))
            rod(a-u*.31,a+u*.29,r*1.09,ink,7)
        rod(b+u*.22,b+u*.97,r*.74,rubber,6,r*.35)
    for i,x in enumerate([-3.03,-.94,1.11,3.06]):
        y=-8.55+.47*abs(i-1)
        if s>0 and i<2:
            digit([(x,y,.57),(x*1.18,-12,.34),(x*1.42,-14.5+i*.46,-.22),(x*1.62,-16.39+i*.8,-.4)],.96)
        elif s<0 and i==0:
            digit([(x,y,.5),(-3.9,-11.2,1.02),(-4.48,-13.1,.64),(-4.75,-14.26,-.46)],1.03)
        else:
            digit([(x,y,.34),(x,y-3.15,-.67),(x-.72,y-4.1,-2.93),(x-1.42,y-3.05,-4.33)],1-.055*i)
    if s<0:
        digit([(-2.92,-3.22,-.74),(-5.26,-5.75,-1.18),(-6.43,-8.4,-1.47),(-6.18,-10.97,-1.83)],1.24)
        # Stylus passes through the pinch, its point projects beyond the glove.
        p,q=V((4.64,-2.1,5.04)),V((5.95,-21.1,-6.86))
        d=(q-p).normalized()
        rod(p,q,.68,black,8)
        rod(p-d*1.4,p+d*1.6,.82,steel)
        rod(p-d*1.56,p-d*1.4,.74,lamp)
        rod(q,q+d*2.89,.71,edge,7,.13)
    else:
        digit([(-2.8,-3.7,-.3),(-5.48,-5.9,-.9),(-6.6,-8,-1.46),(-7.12,-10.28,-1.77)],1.17)
    plate((0,-4.5,2.49),6.82,6.85,.88,.86,iron,rot(-90))

jaw((0,-4,159),(0,-14,152))
rig=skeleton('Copier')
objects=[body.build('Operator'),gear.build('Photocopier'),flex.build('Umbilicals')]
for ob,part in zip(objects,[body,gear,flex]):
    for f in ob.data.polygons:
        ids=sheets.get((part,tuple(sorted(f.vertices))))
        if ids:
            a,b,c=[part.verts[i] for i in ids[:3]]
            if (b-a).cross(c-a).dot(f.normal)<0:
                f.flip()
    ob.data.update()
    ob.parent=rig
    ob.modifiers.new('Skin','ARMATURE').object=rig
groups=objects[2].vertex_groups
for ids,name,w in weights:
    g=groups.get('mixamorig:'+name) or groups.new(name='mixamorig:'+name)
    g.add(ids,w,'REPLACE')
    groups['mixamorig:Scanner'].add(ids,1-w,'REPLACE')
mouth(objects[0],155.47,2.9,-5)
paint(objects,'Copier',clean_faces=clean)
for mat,colour in [(kit.mats[3],lamp),(kit.mats[4],eye)]:
    tree=mat.node_tree
    tex=bpy.data.images.new('Copier_'+mat.name,width=8,height=8,alpha=False)
    tex.pixels.foreach_set([*(int(colour[k:k+2],16)/255 for k in (0,2,4)),1.0]*64)
    tex.update()
    tex.pack()
    node=tree.nodes.new('ShaderNodeTexImage')
    node.image=tex
    node.location=(-520,-320)
    tree.links.new(node.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Emission Color'])

# Thirty frames to expose the copy, thirty to reset. The target lives in the arena.
scene.render.fps=25
scene.frame_start,scene.frame_end=1,61
for f in range(61):
    scene.frame_set(f+1)
    t=tau*f/60
    reach=.5-.5*cos(t)
    stroke=sin(t)*reach
    pose={'Head':rot(1+10*reach-5*stroke)@rot(-7*reach,'Z'),
          'RightArm':rot(-9*reach,'Z')@rot(10*reach),
          'LeftArm':rot(3*reach,'Z')@rot(6*reach),
          'RightForeArm':rot(-13*reach+7*stroke)@rot(23*reach+12*stroke,'Z'),
          'LeftForeArm':rot(-17*reach)@rot(3*reach,'Z'),
          'RightHand':rot(9*reach+16*stroke)@rot(17*reach-14*stroke,'Z'),
          'LeftHand':rot(-11*reach)@rot(-26*reach,'Y')}
    for name in ['Head','RightArm','LeftArm','RightForeArm','LeftForeArm','RightHand','LeftHand']:
        pb=rig.pose.bones['mixamorig:'+name]
        rest=pb.bone.matrix_local.to_3x3()
        parent=pose.get(bones[name][2],I)
        pb.rotation_quaternion=(rest.inverted()@parent.inverted()@pose[name]@rest).to_quaternion()
        pb.keyframe_insert('rotation_quaternion',frame=f+1)
    # The copy's command: the mouth opens with the reach and trembles.
    v=smoothstep(8,16,f)-smoothstep(36,48,f)
    key_bone(rig,'Jaw',rot(12*v*(1+.08*sin(tau*f/3.5))),f+1)
scan=rig.animation_data.action
scan.name='Copier_Scan'
talk_clip,shout_clip=mouth_clips(rig,'Copier',8,16,25)
stash(rig,[('Copier_Scan',scan),('Copier_Talk',talk_clip),('Copier_Shout',shout_clip)])
scene.frame_set(1)
bpy.context.view_layer.update()
export_clips(out/'model.glb',[rig,*objects])
play(rig,scan)
scene.frame_set(1)
view=studio()
view(-42,26,2.42,(0,-.06,1.02))
render=save_scene(out,'copier.blend')
render('scan')
if '--quick' not in sys.argv:
    scene.render.resolution_x=700
    scene.render.resolution_y=840
    view(-35,45,2.32,(0,-.075,1.03))
    render('game_view')
    view(0,0,2.22,(0,0,.97))
    render('front')
    view(150,16,2.33,(0,0,.97))
    render('back')
    if '--movie' in sys.argv:
        scene.render.resolution_x=560
        scene.render.resolution_y=680
        scene.cycles.samples=4
        view(-42,26,2.42,(0,-.06,1.02))
        scene.frame_end=60
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'scan.mp4')
        bpy.ops.render.render(animation=True)
        play(rig,scan)
    if '--movie' in sys.argv or '--mouth' in sys.argv:
        view(12,9,.42,(0,-.15,1.585))
        movie(out/'mouth.mp4',rig,[talk_clip,shout_clip])
