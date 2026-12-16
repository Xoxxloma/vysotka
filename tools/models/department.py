"""Department | Blender 4.2 -b --factory-startup -P tools/models/department.py -- --movie"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

kit.smooth = True
out = Path(__file__).resolve().parents[2] / 'assets/characters/department'
if '--out' in sys.argv:
    out = Path(sys.argv[sys.argv.index('--out')+1]).resolve()
out.mkdir(parents=True, exist_ok=True)
sides = [(-1, 'Right'), (1, 'Left')]
roles = ['Terminal', 'Projector', 'Tablets']
cloth = '53545B'
trousers = '45464D'
linen = 'BBBABC'
flesh = 'AD9C94'
glove = '36363D'
stitch = '77777D'
paper = 'A3A6A9'
light = 'D3D7DA'
kit.mats[3].node_tree.nodes.get('Principled BSDF').inputs['Emission Color'].default_value = (*linear('F5F7FF'), 1)


def aim(p, q):
    return Z.rotation_difference((V(q)-V(p)).normalized()).to_matrix()


def band(points, width, color, axis=X):
    d = axis*width/2
    loft([[p-d,p+d,p+d+Y*.64,p-d+Y*.64] for p in map(V,points)],color)


def line(x,y,z,w,h,color):
    # Single-sided display graphics. Restore facing after bmesh normal recalculation.
    ids = [kit.geo.vertex((x+i*w/2,y,z+j*h/2)) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    graphics[tuple(sorted(ids))] = kit.axes @ -Y
    kit.geo.face(ids,color)


def display(w,h,y=0):
    line(0,y,0,w,h,lamp)
    line(0,y-.09,0,w-1,h-1,'7F8388')
    line(-.11*w,y-.18,h*.31,.53*w,.06*h,lamp)
    for k in range(5):
        length = [.72,.56,.63,.45,.72][k]*w
        line(-.36*w+length/2,y-.18,h*(.16-.11*k),length,.032*h,lamp)


def face(role):
    # The lips are continuous with the cheek mesh. Compress the front rings
    # towards the corners of the mouth instead of drawing creases over the skin.
    frame('Head',(0,-7,165))
    w = [1,.94,1.055][role]
    profile=[(-12.9,2.4,-8.8,-3),(-12.3,4.2,-10.07,0),(-11.1,5.75,-10.77,3.8),
             (-9.8,6.42,-10.73,5),(-8.88,6.98,-10.21,5.52),(-8.21,7.23,-10.56,6),
             (-7.72,7.38,-10.99,6.23),(-7.42,7.48,-10.91,6.37),(-7.16,7.5,-11.03,6.5),
             (-6.77,7.67,-10.81,6.76),(-5.6,7.85,-10.45,7.02),(-4.3,8.02,-10.48,7.81),
             (-2.2,8.9,-10.6,9),(2,9.1,-10.2,10),(6,8.86,-10.45,10.2),(9.8,7.26,-9.06,8.52),
             (12,5.1,-6.12,6.14),(13.1,2.4,-3.6,3)]
    rows=[]
    for z,rx,front,back in profile:
        row=[]
        for j in range(32):
            a=tau*j/32
            d=math.copysign(abs(cos(a))**.81,cos(a))
            u=abs(sin(a))
            lip=max(0,1-abs(z+7.4)/2.3)*max(0,d)
            depth=(front+back-d*(back-front))/2
            if -9.8<=z<=-5.6:
                depth+=(-10.56-front)*min(1,(u/.47)**2)*max(0,d)
                depth-=.17*math.exp(-((u-.59)/.19)**2)*max(0,d)
            corner=[-.49,-.41,-.68][role]*min(1,u*2.4)
            height=z+lip*(corner+.085*sin(12*u))
            if j in (2,30) and -8.21<=z<=-6.77:
                depth=(6.3-10.61-16.91*d)/2
                height=-7.31+corner+(z+7.3)*.14
            width=1.18 if j in (2,30) and -8.21<=z<=-6.77 else 1
            row.append((w*rx*sin(a)*width,depth,height))
        rows.append(row)
    def tone(i,j):
        if j in (0,1,30,31):
            return {5:('A38A81',1),6:('494040',1),7:('806762',1),8:('967A71',1)}.get(i,(flesh,1))
        return flesh,1
    loft(rows,flesh,tone,rounded=True)
    rings([(-5.52,.62,.65,-10.48),(-5.08,1.72,1.4,-11.19),(-4.38,1.38,1.83,-11.69),
           (-2.8,1.11,1.44,-11.35),(.35,1.24,.79,-10.36)],flesh,12)
    for s,_ in sides:
        rod((s*.78,-12.1,-5.1),(s*1.52,-11.69,-4.87),.18,'745F55',5,.1)
        rings([(-5,1,1,.1,s*8.2),(-2,1.7,2,0,s*8.64),(2,1.6,1.8,0,s*8.7)],flesh,8)
    hair(role)


def hair(role):
    # Longitudinal comb lines from the uneven front edge down to the nape.
    base=['302E30','201F23','575252'][role]
    shade=['393539','28272B','625D5D'][role]
    rows=[]
    n=36
    for i,t in enumerate([0,.045,.12,.21,.33,.46,.59,.72,.84,.93,1]):
        row=[]
        for j in range(n+1):
            u=(j/n-.5)*(pi-.14)
            k=cos(u)
            v=sin(u)
            quiff=sin(pi*min(t*1.72,1))
            sweep=[.42,-.07,.08][role]*quiff*k
            part=math.exp(-((v+.5)/.09)**2) if role==0 else 0
            wave=.13*sin(38*u+1.3*t)+.18*cos(22*u+sin(7*u))-.96*part
            wave*=k*min(1,.54+quiff)*(.38 if role==2 else 1)
            b=u+sweep+.07*sin(2*pi*t)*k
            height=[.43+.06*v+.09*part,.34+.21*abs(v),.62+.49*abs(v)][role]
            h=height+.023*cos(u*21)
            a=h+(3.86-h)*t
            x=(10.43+wave)*sin(b)
            y=-(12.27+wave-(.62 if i==0 else 0))*cos(b)*cos(a)
            z=3+(11.78+wave)*cos(b)*sin(a)
            y-=quiff*k*[1.02,1.52,0][role]
            z+=quiff*k*[1.22,1.88,.08][role]
            row.append(V((x,y,z)))
        # Tuck the inner edge under the scalp.
        row+= [V((p.x*.76,p.y*.68,2+(p.z-2)*.7)) for p in reversed(row)]
        rows.append(row)
    def tint(i,j):
        if j>=n:
            return base,.57
        if role==0 and j==12 and i<8:
            return '171619',1
        col=shade if j in [3,6,7,10,14,18,19,23,26,30,31,34] and 0<i<9 else base
        return col,1+.32*sin(j*1.76)
    loft(rows,base,tint,rounded=True)


def visor():
    frame('Head',(0,-7,165))
    for s,_ in sides:
        rod((s*8,0,.65),(s*11.18,0,.65),4.67,black,10)
        plate((s*10.83,-.2,.6),7.4,8.5,2.5,1.24,iron,rot(s*90,'Z'))
        rod((s*11.98,0,1),(s*12.44,0,1),2.44,steel)
        rod((s*12.42,0,1),(s*12.61,0,1),1.52,black)
        box((s*11,-4.05,.2),(1.72,.69,2.06),eye)
    for offset,h,c in [(0,4.36,ink),(.68,3.98,steel),(1.06,3.53,glass),(1.31,3.11,paper),(1.52,1.96,lamp)]:
        wrap = []
        for j in range(-6,7):
            a = j*.203
            p = V(((10.25+offset*.48)*sin(a),-(11.7+offset)*cos(a),.75))
            lower = -h+(1.75 if j==0 else .07*abs(j))
            wrap.append([p+Z*z+Y*y for z,y in [(lower,0),(h,0),(h,.84),(lower,.84)]])
        loft(wrap,c)
    for j in (-1,1):
        box((j*9.69,-6.69,.75),(1.15,3.82,8.3),iron,.35,rot(j*23,'Z'))
        box((j*9.52,-8.03,-1.05),(1.17,1.21,1.06),eye)
    cable([(-9,2,2),(-9,7,2),(-6,10.7,2),(0,12.41,2),(6,10.7,2),(9,7,2),(9,2,2)],1.51,black)


def suit(role):
    jacket = [linen,'47474E','595A61'][role]
    frame('Neck')
    rings([(142,7,6,-3),(149,5.7,6,-4),(158,6.37,6,-5)],flesh,12)
    frame('Hips')
    rings([(82,9,7),(88,17,11),(96,18.3,12),(100,16,10)],trousers,16)
    frame('Spine2')
    rings([(95,17.4,11.7),(102,17.8,12),(109,17.4,11.82,-.7),(116,18.1,12,-1),
           (125,20,13.4,-2.5),(133,22.64,14,-3.3),(140,23.4,12.76,-4),
           (145,21,10,-4),(149,14,7,-4),(150,7,6,-4)],jacket,18,.4)
    rings([(145,8.52,8.21,-4),(151,7,6.99,-4),(153,6.4,6.32,-4.5)],linen,14)
    rings([(96,18.4,12.7),(101.24,18.4,12.76)],black,16)
    plate((0,-13,98.6),7.8,4.87,1.3,.51,steel)
    box((0,-13.78,98.6),(5.5,.4,3.34),black)
    rings([(140.6,1.4,1.6,-16.3),(144,3.04,2,-15.86),(146,2.1,1.6,-14.5)],black,8)
    band([(0,-17.35,142),(0,-18.32,134),(0,-17.42,128),(0,-15.58,120),(0,-14.37,115)],5,black)
    box((0,-18.63,132),(6,.61,.8),steel)
    for s,_ in sides:
        def flap(pts,color):
            panel([(s*x,y,z) for x,y,z in pts],(0,1.49,0),color)
        flap([(0,-15.65,145),(9,-14.63,143),(5,-17.31,134),(0,-14.7,116)],linen)
        flap([(1.1,-15,146),(5.86,-17.4,139.65),(8.44,-13.44,145),(5.74,-9.6,152)],light)
        box((s*9,-11.2,98.6),(2.21,2.74,6.63),trousers)
        if role:
            coat(s,jacket,s==(1 if role==1 else -1))
        else:
            band([(s*12,-16,125),(s*13,-15.74,138),(s*14,-12,145),
                  (s*14,-4,150),(s*14,4,147),(s*13,9,139),(s*10,12,120)],4.85,black)
            plate((s*13,-16.04,135),6.1,5.46,1,.6,steel)
            box((s*13,-16.66,135),(4.34,.66,3.4),black)
            band([(s*11,-14.86,124),(s*17,-12.62,119),(s*20,-8,114),(s*21,-2,111),
                  (s*18,7,111),(s*11,11,113),(s*6,12,116),(s*6,12,122)],5,black,Z)
    if not role:
        plate((0,-16,117),32,26,4,2,iron,rot(9))
        plate((0,-18.22,118),29,19,1,1,slate,rot(9))
        box((0,11.9,122),(23,3,7),black,1)
    else:
        frame('Spine2',(15.38,-15.33,130),rot(23,'Z')@rot(-6)@rot(9,'Y'))
        plate((0,0,0),7.81,10.64,1,.45,black)
        box((0,0,6.1),(2.44,1.61,4),steel)
        display(6.32,9,-.63)


def coat(s,c,forward):
    # Split the front skirt along the belt, then fold a notched lapel over the shirt.
    frame('Spine2')
    cross=[]
    for z,rx,ry,y,cut in [(83,25,18.3,-1,.49),(95,22.4,15.7,0,.28),(106,19.5,13.7,-.5,.08),
                           (115,19.7,13.74,-1,-.04),(125,21.6,14.52,-2.54,.18),
                           (134,23.1,14.65,-3.31,.32),(142,23.2,13.67,-4,.42),(146,20,10.8,-4,.5)]:
        row=[]
        for j in range(10):
            a=cut+(pi-cut)*j/9
            flare = (7.5 if z==83 else 2.4 if z==95 else 0) if forward else 0
            # The leading thigh projects diagonally beyond the circular waist.
            side = flare*.55*max(0,sin(2*a))
            row.append(V((s*(rx*sin(a)+side),y-ry*cos(a)-flare*max(0,cos(a)),z+(2 if j==0 and z==83 else 0))))
        cross.append(row+[v+V((-s*.7*sin(pi*j/9),.94*cos(pi*j/9),0)) for j,v in reversed(list(enumerate(row)))])
    start=len(body.verts)
    loft(cross,c,rounded=True)
    # Keep the hem on the pelvis through the lunge. The waist blends into the chest.
    for i,w in enumerate([1,.73,.34]):
        skirt.append((range(start+20*i,start+20*(i+1)),w))
    for pts,col in [
            ([(6,-11,150),(14,-13.4,146),(16,-15.3,139),(11,-17.2,138.3),(6,-17.81,143)],cloth),
            ([(6,-15.5,146),(11,-17.3,138.41),(14,-17.11,135),(1,-16.31,114),(5,-19.35,134)],'62636A'),
            ([(9,-15.8,96),(17,-10.62,99),(17.4,-11.5,95),(9,-16.29,92)],cloth)]:
        panel([(s*x,y-(3.83 if forward and z<100 else 0),z) for x,y,z in pts],(0,1.81,0),col)
    skirt.append((range(len(body.verts)-8,len(body.verts)),.73))
    cable([(s*6,-15.7,146),(s*5,-19.54,134),(s*.9,-16.43,114)],.31,black,4)
    if s<0:
        for z,y in [(115,-15.12),(106,-14.51)]:
            bolt((-2.9,y,z),1,black)
    else:
        start=len(body.verts)
        band([(0,17.1,83),(0,15.33,95),(0,13,106),(0,11.36,134),(0,6.34,146)],.71,iron)
        for i,w in enumerate([1,.73,.34]):
            skirt.append((range(start+4*i,start+4*(i+1)),w))


def leg(s,side,role):
    spread = [30,34,32][role]
    hip=V((s*10,0,92))
    lead=-s if role==1 else s
    knee=V((s*(spread*.67),lead*8-11,54))
    ankle=V((s*spread,lead*11,9))
    turn=rot(s*21,'Z')
    add(side+'UpLeg',hip,knee,'Hips')
    add(side+'Leg',knee,ankle,side+'UpLeg')
    add(side+'Foot',ankle,ankle+turn@V((0,-18,-5)),side+'Leg')
    frame(side+'UpLeg',knee,aim(knee,hip))
    taper=1.6 if role and lead<0 else 0
    rings([(-4,7,7),(2,8,8),(5,9,9.58),(8,8.11,9),(12,9.44,10),
           (21,10,11),(31,11-taper,11.41-taper),(40,10.76-taper,11.52-taper),(44,9.23,10.68)],trousers,12,.87)
    rings([(5,9.75,10.64),(9,9.82,10.84)],black,12)
    cable([(s*8.46,-3,8),(s*9.22,-3.3,16),(s*9.8,-3.26,23),(s*(10.47-taper),-3.69,33)],.39,iron,5)
    frame(side+'Leg',ankle,aim(ankle,knee))
    if role==0 and s<0:
        rod((0,0,4),(0,0,48),3,black,9,5.2)
        for t in [-1,1]:
            rod((t*4,0,8),(t*4,0,40),1.69,steel)
            rod((t*4,0,8),(t*4,0,20),2.28,iron)
        panel([(-5,-6,36),(5,-6,36),(3,-6,23),(0,-6,15),(-3,-6,23)],(0,3,0),iron)
        rings([(3,6.79,6.61),(11,6.4,6.65)],iron,10)
    else:
        rings([(4,6,6),(8,7.23,7),(11,8.07,8.28),(14,6.33,6.7),(17,7.53,8.25),
               (25,7.21,7.7),(33,8.06,8.74,.81),(42,7.55,7.9),(51,7,7)],trousers,12,.98)
    rings([(36,8.61,9.44,.72),(40,8.53,9.26,.66)],black,12)
    frame(side+'Leg',knee,turn@rot(-8))
    plate((0,-7.7,0),15.65,20,5,3,black)
    plate((0,-10.16,.5),13,16,2.74,2.53,iron)
    plate((0,-11.67,1),10.57,12.96,1.06,2,slate)
    for x in [-4,4]:
        for z in [-3.6,5.56]: bolt((x,-12.19,z),.58)
    frame(side+'Foot',ankle,turn)
    rings([(-9,7.15,14.27,-6.25),(-8,7.49,14.67,-6.25),(-5.71,7.43,14.69,-6.25)],ink,14)
    rings([(-5.81,7.29,14.4,-6.11),(-2.04,7.1,14.06,-6.1),(.41,6.15,12.7,-5.56),
           (2.63,5.84,8,-2),(7.7,6.23,6.85),(10,6.6,7)],rubber,14)
    plate((0,-15,-.54),11.54,8.49,2.34,2,iron,rot(-72))
    cable([(-5.8,-11.4,-3.18),(-4.3,-11.4,.01),(0,-11.4,1.17),(4.3,-11.4,.01),(5.8,-11.4,-3.18)],.52,ink,5)
    rings([(5,6.83,7.35),(8,6.9,7.39)],black,12)
    for k in range(4):
        box((0,-10.4+k*1.14,1.56+1.17*k),(8,.99,1.38),ink,R=rot(32))


def terminal():
    frame('Spine2',(0,-40,106))
    plate((0,0,0),55,34,5.1,2.3,iron,rot(-90))
    plate((0,0,2.76),52,30,1.22,1.3,black,rot(-90))
    for k in range(4):
        for j in range(10):
            box(((j-4.5)*4.37,6.5-4*k,3.55),(3.86,3.22,.89),slate if j<9 else steel)
    box((0,11,3.64),(18,3,1),steel)
    rod((-26,-14,4.24),(26,-14,4.24),2.23,black)
    frame('Spine2',(0,-59.6,18.8+106),rot(20))
    plate((0,0,0),55,34,3.68,2,black)
    plate((0,-1.96,0),53,32,1.51,2,slate)
    plate((0,-2.81,-.4),37,27,1.7,1.2,iron)
    plate((0,-3.87,-6),17,11,1.49,.72,black)
    plate((0,-4.64,-6),15,9,.76,.53,slate)
    for s,_ in sides:
        box((s*21.6,-2.89,0),(5,1.03,20),black)
        for z in [-6,0,6]:
            box((s*21.6,-3.54,z),(4.5,.46,2.25),badge if s<0 else steel,R=rot(-24,'Y'))
        for z in [-11,11]: bolt((s*16,-3.71,z),.72)
    frame('Spine2',(0,-59.6,124.8),rot(20)@rot(180,'Z'))
    display(49,28,-1.97)
    for x in (-19,19):
        frame('Spine2')
        rod((x,-9,109),(x,-26,105),2.04,iron)


def projector():
    plate((0,-6,4.3),18,24,7.5,2.1,iron,rot(-90))
    plate((0,-6,8.1),16,21,1.23,1.69,steel,rot(-90))
    for z,r,c in [(8.8,7.1,black),(9.05,6.4,edge),(9.32,5.64,glass),(9.67,4.96,lamp)]:
        rod((0,-7,z-.26),(0,-7,z+.25),r,c,16)
    for x in [-5,-2,1,4]:
        box((x,-18.11,4.59),(1.54,.6,2.95),eye if x==4 else ink)
    for s,_ in sides:
        box((s*9,-6,4.41),(1,12,3.6),black)


def tablet(s):
    # One screen turned towards the clerk, the other presented to the viewer.
    R=rot(14*s,'Z')@rot(-16 if s>0 else 10)@rot(21*s,'Y')
    local=V((s*12,8,-5))
    frame('RightHand' if s<0 else 'LeftHand',wrists[s]-R@local,R)
    # Hook four fingers over the bezel, with the palm and thumb behind it.
    rod(local,(s*13,3,-4.2),3.75,glove,8,4.6)
    rod((s*12,4,-3),(s*6.66,3.31,2.13),1.53,slate,6)
    for j in range(4):
        z=-.6-j*2.39
        path=[(s*13,3,z),(s*13.53,-1.55,z),(s*11.35,-3.19,z),(s*(6.34+.53*j),-3.05,z+.48)]
        for i,(p,q) in enumerate(zip(path,path[1:])):
            rod(p,q,1.18,iron if i!=1 else glove,6,1.07)
        rod((s*12.3,-3.48,z),(s*10.85,-3.48,z),.87,steel,6)
    plate((0,0,0),24,32,2.6,1.57,black)
    plate((0,-1.37,0),22.58,30.38,.67,.91,iron)
    if s>0:
        display(20,27,-1.8)
        bolt((0,-1.83,-14.31),.62,steel)
    else:
        for r,y,c in [(6,-1.87,edge),(5.52,-2,iron),(4.61,-2.15,paper),(4.19,-2.3,iron)]:
            rod((0,y+.24,3),(0,y,3),r,c,16)
        for j in range(3):
            line(0,-2.51,4.5-j*1.41,6-j*1.55,.78,light)
        frame('RightHand',kit.origin,kit.axes@rot(180,'Z'))
        display(21,29,-1.38)


def fingers(s,pose):
    rings([(-3.2,3.8,4.24,-4),(-1.9,4.61,5.25,-4.2),(1.6,4.67,5.22,-4.2),
           (2.86,3.96,4.22,-4)],glove,10)
    plate((0,-4,2.52),7.49,6.45,.86,1.14,iron,rot(-90))
    for j in range(4):
        x=s*(j-1.5)*2.25
        d=1.1 if j<3 else .96
        a=V((x,-7.31,.25))
        b=V((x,-10.65+j*.24,.44))
        if pose=='point' and j==0:
            pts=[a,b,(x,-14.5,.05),(x,-17.4,-.78)]
        elif pose=='keys':
            pts=[a,b,(x,-12.9+j*.31,-1.31),(x,-13+j*.42,-3.56)]
        elif pose=='carry':
            pts=[a,b,(x,-13.5,-1.05),(x,-15.74,-3.36)]
        else:
            pts=[a,b,(x,-11.52,-2.74),(x,-9.41,-5.27)]
        for k,(p,q) in enumerate(zip(pts,pts[1:])):
            u=(V(q)-V(p)).normalized()
            rod(V(p)-u*.3,V(q)+u*.28,d,slate if k==1 else glove,6,d*.93)
        rod(a-Y*.1,a+Y*.64,d*1.14,black,6)
    cable([(-s*3,-3,-.67),(-s*5.33,-5,-1.24),(-s*5.8,-7.6,-2.51),(-s*4.85,-9.71,-3.8)],1.36,glove,6)


def arm(s,side,role):
    upper,fore,hand=side+'Arm',side+'ForeArm',side+'Hand'
    shoulder=V((s*22,-4,140))
    wrist=wrists[s]
    elbow=V([((-31,-9,111),(32,-25,118)),((-31,-12,110),(34,-14,116)),
             ((-32,-14,119),(33,-11,110))][role][int(s>0)])
    add(side+'Shoulder',(s*7,-4,145),shoulder,'Spine2')
    add(upper,shoulder,elbow,side+'Shoulder')
    add(fore,elbow,wrist,upper)
    add(hand,wrist,wrist-Y*12,fore)
    frame(upper,elbow,aim(elbow,shoulder))
    l=(elbow-shoulder).length
    rings([(-4,6.4,6.6),(1,7.63,7.73),(4,8.52,8.23),(7,7.74,7.86),(11,8.31,8.51),
           (l-8,8.67,9.21),(l-2,9.15,9.35),(l+2,8.31,8.53),(l+6,5.9,6.24),(l+7,3,4)],
          linen if not role else '47474E' if role==1 else '595A61',12,.58)
    rings([(3,8.99,9.26),(7,8.75,9.12)],black,12)
    if s<0 or role==1:
        rings([(l-16,9.47,9.42),(l-11,9.57,9.74)],black,12)
        frame(upper,elbow+aim(elbow,shoulder)@V((s*8.81,0,l-12)),rot(s*69,'Z')@rot(-21))
        plate((0,0,0),10.32,14.26,3.8,1.57,iron)
        if role==1:
            display(8.82,12.5,-2.07)
        else:
            rod((0,-1.93,2.73),(0,-2.8,2.73),4.34,black,10)
            rod((0,-2.81,2.73),(0,-3.21,2.73),2.57,lamp,10)
            box((0,-2.23,-4),(5,.94,2.1),steel)
    frame(upper,elbow)
    rod((-8,0,0),(8,0,0),6.2,black,10)
    for x,r,c in [(8,5.6,iron),(9,4.3,black),(10,2.74,steel),(11,1.62,eye)]:
        rod((s*(x-.2),0,0),(s*(x+1),0,0),r,c,10)
    # Insulated loop returns to the elbow, with both ends on the same link.
    frame(upper,elbow,aim(elbow,shoulder))
    cable([(s*7,1,l-10),(s*12,4,l-12),(s*15,7,10),(s*15.32,7,2),
           (s*13,5,-4),(s*8,1,-2)],1.09,black,6)
    bracer(fore,elbow,wrist,s,role)
    if role==2:
        tablet(s)
    elif role==1 and s<0:
        frame(hand,wrist,rot(-8,'Z'))
        projector()
        frame(hand,wrist,rot(-8,'Z')@rot(180,'Y'))
        fingers(s,'carry')
    elif role==1:
        frame(hand,wrist,rot(-63,'Z')@rot(13))
        fingers(s,'point')
    elif s<0:
        frame(hand,wrist,rot(17,'Z'))
        fingers(s,'keys')
    else:
        frame(hand,wrist,rot(-44,'Z')@rot(-90,'Y'))
        fingers(s,'grip')


def bracer(fore,elbow,wrist,s,role):
    L=(wrist-elbow).length
    R=aim(elbow,wrist)
    frame(fore,elbow,R)
    if role==1 or (role==0 and s>0):
        rings([(-3,6,6),(1,7.62,7.68),(5,8,7.86),(8,7,7.25),(13,7.35,7),
               (L-7,6.53,6.32),(L-5,6.16,6.58)],linen if not role else '47474E',12,.65)
        rings([(L-11,7.49,7.49),(L-5,7.03,7.03)],iron,12)
        frame(fore,elbow+R@V((0,6.64,L-10)),R)
        plate((0,0,0),10.6,12.62,2,1.32,black)
        frame(fore,kit.origin+R@Y*1.14,R@rot(180,'Z'))
        display(8.93,10.96)
    else:
        rod((0,0,0),(0,0,L-1),3.72,black,10)
        for t in [-1,1]:
            x=t*4.24
            rod((x,0,1),(x,0,L-3),1.69,polish)
            rod((x,0,2),(x,0,L*.54),2.28,iron)
        box((0,3.82,L*.48),(5.15,1.51,L*.69),slate,.46)
        box((0,4.73,L*.47),(1.31,.62,L*.43),red)
        rings([(2,7,7),(4,7.4,7.4),(6,6.7,6.7)],iron,12)
        rings([(6,6.26,6.26),(7.13,6.26,6.26)],eye,12)
    frame(fore,elbow,R)
    rings([(L-6,6.1,6.1),(L-4,6.43,6.43),(L-2,5.86,5.86)],steel,10)
    rod((0,0,L-3),(0,0,L+2),4.25,black,10)


def key(rig,name,motion,parent,f):
    p=rig.pose.bones['mixamorig:'+name]
    rest=p.bone.matrix_local.to_3x3()
    p.rotation_quaternion=(rest.inverted()@parent.transposed()@motion@rest).to_quaternion()
    p.keyframe_insert('rotation_quaternion',frame=f-1)


def reach(rig,side,spine,offset,f):
    # Two-link solve in the shoulder's local frame keeps machined parts rigid.
    upper,fore,hand=side+'Arm',side+'ForeArm',side+'Hand'
    a,b,_=bones[upper]
    c=bones[fore][1]
    d=(b-a).length
    e=(c-b).length
    target=c+offset-a
    l=min(d+e-.01,target.length)
    u=target.normalized()
    pole=(b-a)-u*u.dot(b-a)
    t=(d*d-e*e+l*l)/(2*l)
    hinge=u*t+pole.normalized()*sqrt(max(0,d*d-t*t))
    U=spine@(b-a).rotation_difference(hinge).to_matrix()
    F=spine@(c-b).rotation_difference(l*u-hinge).to_matrix()
    key(rig,upper,U,spine,f)
    key(rig,fore,F,U,f)
    key(rig,hand,spine,F,f)


def animate(rig,role):
    # Preparation, brief hold, contact and recovery. No translation of the feet.
    timing=[(1,0),(8,-.08),(19,-.59),(23,-.59),(28,1),(30,.94),(35,.52),(45,.03),(51,0)]
    for (a,start),(b,end) in zip(timing,timing[1:]):
        for f in range(a,b+int(b==51)):
            u=.5-.5*cos(pi*(f-a)/(b-a))
            punch=start+(end-start)*u
            R=rot(16*punch)
            key(rig,'Spine',R,I,f)
            key(rig,'Head',rot(6+3*punch),R,f)
            for s,side in sides:
                ext=0 if role==0 else (16 if s<0 else 6) if role==1 else (9 if s<0 else 17)
                reach(rig,side,R,V((0,-ext,ext*.46))*punch,f)
            # The three yell as one on the strike.
            key_bone(rig,'Jaw',rot(18*max(0,punch)),f-1)
    strike=rig.animation_data.action
    strike.name='Department_'+roles[role]+'_Strike'
    clips=mouth_clips(rig,'',8,16,25,names={k:'Department_'+roles[role]+'_'+k for k in ('Talk','Shout')})
    stash(rig,[('Department_Strike',strike),('Department_Talk',clips[0]),('Department_Shout',clips[1])])
    rig['clips']=[strike.name,clips[0].name,clips[1].name]


def character(role):
    global wrists,graphics,skirt
    skirt=[]
    graphics={}
    bones.clear()
    # frame's default argument is the original body. Reuse its buffers between clerks.
    body.__init__()
    add('Hips',(0,0,92),(0,0,103))
    add('Spine',(0,0,103),(0,-1,118),'Hips')
    add('Spine1',(0,-1,118),(0,-3,130),'Spine')
    add('Spine2',(0,-3,130),(0,-4,145),'Spine1')
    add('Neck',(0,-4,145),(0,-6,155),'Spine2')
    add('Head',(0,-6,155),(0,-7,177),'Neck')
    jaw((0,-8,158.5),(0,-16,152))
    wrists=[{-1:(-19,-29,113),1:(30,-50,122)},
            {-1:(-23,-39,109),1:(15,-35,121)},
            {-1:(-14,-39,126),1:(34,-38,111)}][role]
    wrists={s:V(p) for s,p in wrists.items()}
    face(role)
    clean=len(body.faces)
    visor()
    suit(role)
    for s,side in sides:
        leg(s,side,role)
        arm(s,side,role)
    if not role:
        terminal()
    rig=skeleton(roles[role])
    obj=body.build(roles[role]+'_Clerk')
    obj['portrait_faces']=clean
    for ids,w in skirt:
        obj.vertex_groups['mixamorig:Hips'].add(list(ids),w,'REPLACE')
        obj.vertex_groups['mixamorig:Spine2'].add(list(ids),1-w,'REPLACE')
    for f in obj.data.polygons:
        n=graphics.get(tuple(sorted(f.vertices)))
        if n is not None and f.normal.dot(n)<0:
            f.flip()
    obj.data.update()
    obj.parent=rig
    obj.modifiers.new('Skin','ARMATURE').object=rig
    w=[1,.94,1.055][role]
    mouth(obj,157.43,2.8*w,-10,droop=.45)
    animate(rig,role)
    return rig,obj


def export(name,pairs):
    export_clips(out/(name+'.glb'),[ob for pair in pairs for ob in pair])


def clip(rig,k):
    return bpy.data.actions[rig['clips'][k]]


def strikes(group):
    for rig,obj in group:
        play(rig,clip(rig,0))


def place(group):
    for (rig,obj),(x,y,yaw) in zip(group,[(-.9,.87,34),(.9,.87,-33),(0,-.98,18)]):
        rig.location=(x,y,0)
        rig.rotation_euler.z=radians(yaw)
    bpy.context.view_layer.update()


def review(group):
    view=studio()
    view(0,31,3.58,(0,-.08,.82))
    render=save_scene(out,'department.blend')
    scene.render.resolution_x=1040
    scene.render.resolution_y=1180
    if '--draft' in sys.argv:
        scene.cycles.samples=3
    render('department')
    scene.frame_set(27)
    render('strike')
    scene.frame_set(0)
    for (rig,obj),x in zip(group,[-1.28,0,1.28]):
        rig.location=(x,0,0)
        rig.rotation_euler.z=0
    scene.render.resolution_x=1664
    scene.render.resolution_y=960
    view(0,4,3.78,(0,-.05,.92))
    render('front')
    view(164,14,3.91,(0,-.05,.92))
    render('back')
    place(group)
    scene.render.resolution_x=960
    scene.render.resolution_y=1080
    view(0,45,3.66,(0,-.08,.85))
    render('game_view')
    if '--movie' in sys.argv:
        scene.render.resolution_x=720
        scene.render.resolution_y=800
        scene.cycles.samples=4
        scene.frame_end=49
        view(0,31,3.58,(0,-.08,.82))
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'strike.mp4')
        bpy.ops.render.render(animation=True)
    if '--movie' in sys.argv or '--mouth' in sys.argv:
        # The three faces side by side, talk then shout.
        for (rig,obj),x in zip(group,[-.46,0,.46]):
            rig.location=(x,0,0)
            rig.rotation_euler.z=0
        bpy.context.view_layer.update()
        view(0,6,1.5,(0,-.12,1.58))
        movie(out/'mouth.mp4',[rig for rig,obj in group],[[clip(rig,1),clip(rig,2)] for rig,obj in group],
              width=840,height=480)


scene.frame_start,scene.frame_end,scene.render.fps=0,50,25
group=[character(role) for role in range(3)]
scene.frame_set(0)
if '--draft' not in sys.argv:
    # Use the atlas writer's unweathered colour pass for faces and hair.
    # All three portraits are matte in the exported meshes.
    portraits=[f for _,obj in group for f in obj.data.polygons if f.index<obj['portrait_faces']]
    for f in portraits:
        f.material_index=2
    paint([obj for rig,obj in group],'Department')
    for f in portraits:
        f.material_index=0
    for mat,color in [(mats[3],'F5F7FF'),(mats[4],eye)]:
        tree=mat.node_tree
        tex=bpy.data.images.new('Department_'+mat.name,width=8,height=8,alpha=False)
        tex.pixels.foreach_set([*(int(color[k:k+2],16)/255 for k in (0,2,4)),1.0]*64)
        tex.update()
        tex.pack()
        node=tree.nodes.new('ShaderNodeTexImage')
        node.image=tex
        tree.links.new(node.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Emission Color'])
    for role,pair in zip(roles,group):
        export(role.lower(),[pair])
place(group)
if '--draft' not in sys.argv:
    export('model',group)
strikes(group)
review(group)
