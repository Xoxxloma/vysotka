"""Paper shredder. Blender 4.2 -b --factory-startup -P tools/models/shredder.py -- --movie"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import tier3_blender as kit
from tier3_blender import *

out=Path(__file__).resolve().parents[2]/'assets/characters/shredder'
if '--out' in sys.argv:
    out=Path(sys.argv[sys.argv.index('--out')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
kit.smooth=True
sides=[(-1,'Right'),(1,'Left')]
machine=Part()
flex=Part()
weights=[]
skin='A39691'
skin_dark='725E59'
crease='4D3D3B'
shirt='B3B2B4'
suit='494A50'
twill='404147'
lapel='57595E'
hair='25242A'
paper='D1D0CD'
lamp_color='F4F6F8'
mats[3].node_tree.nodes.get('Principled BSDF').inputs['Emission Color'].default_value=(*linear(lamp_color),1)

def aim(p,q):
    return Z.rotation_difference((V(q)-V(p)).normalized()).to_matrix()

def wire(a,b,pts,r,c,n=5):
    # Catmull-Rom centreline; clamp the two contact stretches to their sockets.
    points=list(map(V,pts))
    samples=[]
    for i,(p,q) in enumerate(zip(points,points[1:])):
        u,v=points[max(0,i-1)],points[min(len(points)-1,i+2)]
        for t in (0,.5):
            samples.append(p+((q-u)*t+(2*u-5*p+4*q-v)*t*t+(3*(p-q)+v-u)*t**3)*.5)
    samples.append(points[-1])
    frame(a,part=flex)
    start=len(flex.verts)
    idx=len(flex.faces)
    cable(samples,r,c,n)
    for k in range(idx,len(flex.faces)-2):
        flex.round_faces.add(k)
    if a==b: return
    for i in range(len(samples)):
        t=max(0,min(1,(i-1)/(len(samples)-3)))
        weights.append((list(range(start+i*n,start+i*n+n)),a,b,t*t*(3-2*t)))

def strap(path,w,c):
    loft([[p+X*x+Y*y for x,y in [(-w/2,0),(w/2,0),(w/2,1.15),(-w/2,1.15)]]
          for p in map(V,path)],c)

def legs():
    frame('Hips')
    rings([(81,8,7),(84,16,11),(90,20,13),(99,18,11)],twill,16)
    for s,side in sides:
        hip=V((s*10,1,93))
        knee=V((s*22,-12-s*9,53))
        ankle=V((s*34,-s*12,9))
        turn=rot(21*s,'Z')
        add(side+'UpLeg',hip,knee,'Hips')
        add(side+'Leg',knee,ankle,side+'UpLeg')
        add(side+'Foot',ankle,ankle+turn@V((0,-18,-5)),side+'Leg')
        frame(side+'UpLeg',knee,aim(knee,hip))
        rings([(-5,7.3,7),(-1,8.6,8.2),(3,7.9,8.1),(6.1,9.3,9.81),(9,8.84,8.72),
               (15,9.68,10.06),(27,10.32,11),(36,10.61,11.3),(46,10.2,11.16)],twill,14,.98)
        cable([(s*8.15,-3,6),(s*9,-3,14),(s*9.67,-3,25),(s*10,-3,35)],.32,black,4)
        frame(side+'Leg',ankle,aim(ankle,knee))
        rings([(3,6.52,6.7),(8,7.54,7.48),(10,6.94,7.12),(14,8.56,8.36),
               (17.8,7.17,7.66),(23,8,8.35,.8),(31,8.6,9,1.13),(37,7.49,8.28,.6),
               (41,8.11,8.34),(45,8.72,8.82),(49,7.15,7.8)],twill,13,1.1)
        frame(side+'Foot',ankle,turn)
        rings([(-9,7.1,14.4,-6),(-8.23,7.39,14.6,-6),(-6,7.34,14.51,-6)],ink,14)
        rings([(-6,7.25,14.4,-6),(-3.2,7.01,14.1,-6),(-.7,6.34,13,-5.51),
               (1.34,5.93,9.41,-2.16),(4,5.89,6.86),(8,6.35,6.36)],rubber,14)
        cable([(-5.83,-12,-4),(-4.51,-12,-.33),(0,-12,.27),(4.51,-12,-.33),(5.83,-12,-4)],.47,ink,5)
        for k in range(4):
            box((0,-10.65+k*1.12,.52+1.12*k),(7.7,.98,1.16),black,R=rot(34))
        box((0,3,-7.3),(12,7,3.33),black)
    frame('LeftUpLeg',knee,aim(knee,hip))
    for z in [19,28]:
        rings([(z,10.7,11.54),(z+3.46,10.87,11.9)],black,14)
    frame('LeftUpLeg',(29,-10,76),rot(65,'Z')@rot(-15))
    plate((0,0,0),12.8,20.25,6.42,1.6,black)
    plate((0,-3.37,0),11.61,18.3,1.79,1.31,iron)
    for z in [-5.5,0,5.5]:
        box((0,-4.42,z),(8.2,.69,3.92),rubber)
    box((0,-4.88,5.5),(5.49,.47,1.41),eye)

def torso():
    frame('Spine2')
    rings([(87,21.5,14),(96,20.8,14),(104,20.18,13.43,-1),(113,21.4,14.3,-1.7),
           (122,23,15.2,-2.77),(131,26,16.3,-3.7),(139,28.8,16.83,-4.6),
           (145,29.3,14.1,-4.7),(150,25.9,11.67,-4.7),(154,10.36,8.7,-5)],suit,18,.5)
    rings([(95,21.68,14.67),(100.2,21.13,14.64)],black,18)
    frame('Neck')
    rings([(144,9,9,-5),(151,7.72,8.27,-7),(157,7.37,8.18,-10),(163,8.5,8.13,-13)],skin,14)
    frame('Spine2')
    rings([(147,10.24,10.4,-7),(153,9.3,9.57,-8),(155,8.86,9.66,-9)],shirt,16)
    for s,_ in sides:
        def flap(pts,c):
            panel([(s*x,y,z) for x,y,z in pts],(0,2.1,0),c)
        flap([(0,-20,150),(12,-18.48,148),(8,-21.24,131),(0,-20.3,122)],shirt)
        flap([(1,-21.3,149),(7.32,-22.67,142.54),(11.3,-18.11,150),(6.67,-15.31,155)],shirt)
        flap([(8.5,-14,154),(18,-16.73,148),(14,-19.82,144),(17,-19.99,140),(5,-22.35,125)],lapel)
        flap([(12,-13,102),(19,-9.6,104),(26,-10.54,82),(17,-17.84,84)],suit)
        strap([(s*18,-27,132),(s*18,-21.73,141),(s*19,-15.55,150),(s*18.6,-7.33,153.51),
               (s*18,1,152.6),(s*17,8,148),(s*16,13,132)],5.65,black)
        strap([(s*18,-27.5,132),(s*18,-22.36,141),(s*19,-16.1,150),(s*18.6,-7.52,154),
               (s*18,1,153),(s*17,8.4,148)],3.81,iron)
        for z,y in [(138,-24.71),(146,-19.4)]:
            plate((s*18.4,y,z),7.2,4.91,1.83,.71,steel,rot(-32))
            plate((s*18.4,y-.82,z+.51),5.41,3,1,.41,black,rot(-32))
    rings([(143,1.83,1.66,-22.1),(147,3.56,2.24,-21.8),(149,2.51,1.68,-21)],black,8)
    strap([(0,-22.7,144),(0,-23.25,136),(0,-22.67,126)],5.9,black)

def claw(s,side,wrist):
    hand=side+'Hand'
    grip=side+'Grip'
    R=rot(-s*19,'Z')@rot(22)@rot(s*51,'Y')
    add(hand,wrist,wrist-R@Y*10,side+'ForeArm')
    add(grip,wrist-R@Y*8,wrist-R@Y*16,hand)
    frame(hand,wrist,R)
    rings([(-3.51,3.52,4.91,-4.15),(-2.41,5.42,5.94,-4.81),(1.34,5.28,6.26,-4.93),
           (2.34,4.63,5.87,-4.7),(3.17,3.16,4.66,-4.53)],skin,12)
    cable([(-s*3.23,-4,0),(-s*6.86,-6.15,.42),(-s*8.49,-10.26,-.66),
           (-s*8.1,-13.86,-2.95),(-s*7.44,-14.53,-3.21)],1.62,skin,8)
    for k in range(4):
        x=s*(k-1.5)*2.56
        frame(grip,wrist,R)
        l=[.9,0,1.14,2.86][k]
        path=[(x,-8.25,.18),(x*1.17,-11.18,.39),(x*1.49,-15.64+l,-.2),
              (x*1.5,-17.66+l,-1.91-k*.34),(x*1.51,-17.83+l,-4.14-k*.36),
              (x*1.37,-16.42+l,-6.26-k*.19),(x*1.29,-15.75+l,-6.38-k*.19)]
        profile=[]
        for j,p in enumerate(map(V,path)):
            u=(V(path[min(j+1,6)])-V(path[max(0,j-1)])).normalized()
            a=u.cross(X).normalized()
            b=u.cross(a)
            radius=[1.55,1.46,1.33,1.26,1.16,1.02,.52][j]*(1-.049*k)
            profile.append([p+radius*(a*cos(tau*m/7)+b*sin(tau*m/7)) for m in range(7)])
        loft(profile,skin,rounded=True)
        rod((x*1.45,-17.97+l,-3.22-k*.34),(x*1.36,-17.48+l,-5.24-k*.26),.64,'C3B1A5',6)

def arms():
    for s,side in sides:
        arm,fore=side+'Arm',side+'ForeArm'
        shoulder=V((s*25,-4,143))
        elbow=V((s*52,-12,128))
        wrist=V((s*67,-38,112+s*2))
        add(side+'Shoulder',(s*7,-5,146),shoulder,'Spine2')
        add(arm,shoulder,elbow,side+'Shoulder')
        add(fore,elbow,wrist,arm)
        frame(arm,elbow,aim(elbow,shoulder))
        rings([(-5,5.2,5.51),(-1,7.21,7.74),(3,8.32,8.4),(8,8.77,9.4),(16,8.94,9.22),
               (23,9.81,10.38),(29,10.3,10.72),(34,9.31,9.87),(38,6.31,6.57),(39,4,4)],suit,13,.83)
        rings([(7,9.95,10.43),(12.48,10.07,10.43)],black,13)
        p=elbow+V((s*1,-3,10.14))
        frame(arm,p,rot(s*32,'Z')@rot(-56)@rot(s*49,'Y'))
        plate((0,0,0),16,12,4.3,1.33,black)
        plate((0,-2.31,0),14.7,10.52,1.44,1,steel)
        box((0,-3.12,0),(13,.55,9),lamp)
        box((0,-3.51,0),(11.5,.51,7.55),'93979B')
        for k,w in enumerate([8,6,9,8]):
            box((w/2-4.5,-3.89,2.23-k*1.51),(w,.29,.69),lamp)
        R=aim(elbow,wrist)
        frame(fore,elbow,R)
        rings([(-6,6.78,6.42),(0,7,7.47),(3,8.54,8.91),(7,8.16,8.4),(10,9.21,9),
               (14,8.31,8.41),(19,7.81,7.94),(25,7,7),(28,7.81,7.42),(31,6.81,6.76)],suit,12,.87)
        rings([(16,8.91,9),(20.3,8.42,8.54)],black,12)
        rings([(30.11,6.62,6.53),(32,6.42,6.48)],shirt,12)
        rod((0,0,29),(0,0,35),4.61,skin)
        q=elbow+R@V((s*5.87,2,18))
        rod((s*4,2,18),(s*10,3,18),2.01,iron,8)
        wire(arm,fore,[p,(s*60,-14,138),(s*68,-18,134),(s*70,-23,125),q],.91,lamp)
        wire('Spine2',arm,[(s*19,24,139),(s*30,26,139),(s*39,19,129),
                           (s*44,10,122),(s*43,-1,118),(s*44,-8,131)],1.33,black,6)
        claw(s,side,wrist)

def head():
    frame('Head',(0,-14,168))
    rows=[]
    for z,rx,front,back in [
            (-14,2.4,-9,-5),(-13,5.1,-11,0),(-11.48,6.8,-11.3,3),(-10,7.24,-10.97,5),
            (-8.4,7.45,-11.4,6),(-6.14,7.84,-11.1,7.4),(-4.3,8.35,-10.86,8.4),
            (-2.41,9.52,-10.89,9),(-.31,9.37,-10.61,10.14),(1.4,9.61,-10.68,10.6),
            (3.4,9.97,-11.37,11),(6,9.82,-11.27,11.43),(10,8.75,-10.12,10),
            (12.52,6.5,-7.3,7.1),(14,3,-4.1,3.8)]:
        row=[]
        for j in range(24):
            a=tau*j/24
            d=math.copysign(abs(cos(a))**.81,cos(a))
            x=rx*sin(a)
            cheek=math.exp(-((abs(x)-5.9)/2.45)**2)*max(0,d)
            depth=(front+back-d*(back-front))/2
            depth+=cheek*(.86*math.exp(-((z+5)/2)**2)-1.2*math.exp(-((z+2)/1.44)**2))
            row.append((x,depth,z))
        rows.append(row)
    loft(rows,skin,rounded=True)
    rings([(-6.2,.88,.79,-11.4),(-5.42,1.66,1.54,-12.24),(-4.52,1.78,1.95,-12.38),
           (-2.64,1.3,1.69,-11.88),(.58,.98,1.38,-11.02),(2.62,1.37,1.21,-10.49)],skin,12)
    for s,_ in sides:
        def cheek(pts,c,y):
            panel([(s*x,y+.246*(x-3.5),z) for x,z in pts],(0,1.27,0),c)
        cheek([(1.1,.94),(4.5,1.71),(7.81,1.27),(5.9,-1.33),(3.48,-1.51),(1.89,-1.07)],'63534D',-11.14)
        # Art bible 1-2: an enemy's eyes are red (were the cold white of the concept).
        cheek([(1.86,-.36),(4.1,.43),(5.88,.23),(4.86,-.74),(3.51,-.85)],eye,-11.47)
        cheek([(.91,2.34),(2.6,3.82),(6.72,4.52),(8.64,2.4),(6.02,2.69),(2.21,.69)],skin,-11.31)
        cheek([(1,.98),(2.4,.53),(6.17,1.67),(7.87,1.08),(6.46,2.41),(4.68,2.4)],hair,-11.94)
        rings([(-5.4,.87,.82,-11.91,s*1.41),(-4.72,1.08,1.22,-11.64,s*1.54),
               (-4.2,.81,.83,-11.52,s*1.45)],skin,7)
        rod((s*.88,-13.03,-5.43),(s*2.15,-12.38,-5.07),.36,crease,6,.22)
        cable([(s*2.41,-11.19,-4.85),(s*3.93,-10.68,-6.49),(s*5.26,-9.41,-9.8)],.14,skin_dark,5)
        cable([(s*1.67,-11.2,2),(s*.98,-11.42,3.67),(s*2.47,-11.06,5.14)],.19,skin_dark,4)
        rings([(-5,1.41,1.1,.3,s*9.38),(-1,1.75,2.5,0,s*9.61),(2,1.5,1.82,.1,s*9.51)],skin,8)
    for z,w in [(5.5,4.1),(6.93,3.45)]:
        cable([(-w,-10.75,z),(0,-11.42,z-.36),(w,-10.75,z)],.1,skin_dark,4)
    for s,_ in sides:
        panel([(0,-11.89,-7.28),(s*1.6,-11.81,-7.18),(s*4.03,-10.54,-8.29),(s*3.92,-10.6,-9.47),
               (s*1.81,-11.4,-9.45),(0,-11.67,-9.53)],(0,1.2,0),ink)
        for k in range(4):
            x=.48+k*.91
            box((s*x,-11.81+.092*x*x,-7.72-.062*x*x),(.86,.34,.6-.023*x*x),'68605D',.08,rot(s*x*10,'Z'))
        # The lower row rides the jaw.
        for k in range(3):
            x=.48+k*.91
            box((s*x,-11.62+.092*x*x,-9.02+.05*x*x),(.84,.3,.5),'68605D',.08,rot(-s*x*10,'Z'))
    cable([(s,-11.48+.084*s*s,-9.81+.013*s*s) for s in [-3,-1.5,0,1.5,3]],.39,'856E68',6)

def locks():
    frame('Head',(0,-14,168))
    rows=[]
    for r,h in [(.87,0),(1.02,.24),(.95,.57),(.64,.85),(.3,1)]:
        row=[]
        for j in range(24):
            a=j*tau/24
            f=max(0,cos(a))
            z=2.6+5.73*cos(a)+4.8*abs(sin(a))*f
            row.append((r*10.47*sin(a),h*2.68-r*12*cos(a),z*(1-h)+15.6*h))
        rows.append(row)
    loft(rows,hair,rounded=True)
    for k in range(-5,6):
        x=k*1.74
        g=abs(k)/5
        h=16.48-g*g*8
        path=[(x*.84,-10.06+.064*x*x,8.87+abs(k)*.72-.116*k*k),
              (x*1.03,-10.71+.075*x*x,h*.53+4.04),(x*1.24+2.18,-6.25+.064*x*x,h-.65),
              (x*1.15+2.76,1,h+.52+sin(k*4.56)*.93),(x*1.13+1.19,8,h-.73),
              (x*1.07+1,12.7,h-1.3),(x*1.17+1,14.2+1.92*(k%2),h-2.3+1.51*(k%2))]
        sections=[]
        for i,p in enumerate(map(V,path)):
            tangent=(V(path[min(6,i+1)])-V(path[max(i-1,0)])).normalized()
            if not i:
                a=tangent.cross(V((.15*k,-1,.22))).normalized()
            else:
                # Parallel transport prevents twists at the upturned tips.
                a=(previous.rotation_difference(tangent)@a).normalized()
            previous=tangent
            up=a.cross(tangent).normalized()
            w=[.31,1.27,1.76,1.94,2.1,1.95,.11][i]
            sections.append([p+w*a*cos(tau*j/6)+up*w*(.83 if i>=4 else .59)*sin(tau*j/6) for j in range(6)])
        loft(sections,hair,lambda i,j:('36373E' if j==1 and k%3 else hair,1),rounded=True)
    for s,_ in sides:
        frame('Head',(0,-14,168),part=machine)
        plate((s*10.18,-.21,2.34),9.46,12.41,3.71,1.83,iron,rot(s*90,'Z'))
        rod((s*11.74,0,1),(s*12.77,0,1),4.13,black,10)
        rod((s*12.65,0,1),(s*13.31,0,1),2.87,steel,10)
        box((s*9.08,-6.77,5.38),(7.92,2.24,4.54),iron,.7,rot(s*58,'Z'))
        box((s*10.01,-7.46,5.38),(5.66,.57,2.81),lamp,R=rot(s*58,'Z'))
        for x,y,z,d in [(8,-7.08,-4.38,0),(6.02,-8.44,-10,3.28)]:
            rod((s*(x-1.02),y+.86,z),(s*(x+.72),y-.82,z),1.25,steel)
            cable([(s*x,y,z),(s*(x+3.46),y-1,z-2),(s*14,-6.33,z-2.43),(s*(16+d*.38),1,z),
                   (s*(15+d*.34),4,z+3.24),(s*11.3,2,z+5.82)],.68,black,6)
        wire('Head','Spine2',[(s*10,-12,171),(s*13,-6,174),(s*16,6,171),
                               (s*17,13,165),(s*17,17,150)],1.26,rubber,6)

def pack():
    frame('Spine2',part=machine)
    plate((0,18,126),45,53,21,3.71,black)
    plate((0,25.24,126),43,51,13,2.76,iron)
    plate((0,32.13,128),34.21,43,1.64,2.35,black)
    plate((0,33.02,132),29,31.54,1.28,1.6,slate)
    for z in range(122,139,3):
        box((0,33.97,z),(23,.8,1.46),ink)
    box((0,34,144),(12,.8,1.67),lamp)
    for s,_ in sides:
        frame('Spine2',part=machine)
        for z in (113,146):
            rod((s*20,20,z),(s*25,20,z),3.7,black)
            rod((s*24,20,z),(s*26,20,z),2.83,steel)
        for x in (11,17):
            rod((s*x,17,149),(s*x,17,156),2.12,steel)
            rod((s*x,17,155),(s*x,17,157),1.8,black)
        wire('Spine2','Spine2',[(s*11,17,156),(s*11,17,161),(s*14,16,164),(s*17,17,161),
                                 (s*17,17,156)],1.13,black,6)
        wire('Spine2','Spine2',[(s*25,20,146),(s*33,19,145),(s*36,18,133),
                                 (s*32,15,113),(s*25,14,100),(s*20,-1,96),(s*16,-21,94)],1.62,black,7)

def boxwork():
    # Recessed mouth with clear space between the intake lips.
    frame('Spine2',part=machine)
    plate((0,-24,113),46,47,19,3,black)
    plate((0,-28,113),45.4,46,16,2.64,iron)
    box((0,-39.13,102.74),(45.71,13,25.53),iron,1.5)
    # The dark maw behind the knives, seen when the slot opens.
    box((0,-36.4,121),(40,.5,15),ink)
    # The slot's upper jaw: the front block and the lid hinge at the lid's back.
    frame('SlotTop',part=machine)
    box((0,-39.2,130.23),(45.71,13,9.5),steel,1.64)
    box((0,-29,135.32),(45.52,27.7,2.25),steel,.71)
    box((0,-30.4,136.59),(31,6.67,.67),ink)
    box((0,-30.31,138.3),(26,1.57,6.4),iron,.66,rot(12))
    box((0,-45.9,130.18),(11.6,.89,2.1),black)
    frame('Spine2',part=machine)
    for z in [99,102,105]:
        box((0,-45.83,z),(30,.67,1.45),ink)
    for s,_ in sides:
        frame('Spine2',part=machine)
        plate((s*21.05,-31.63,112.81),7.51,45.75,27.8,1.71,slate)
        plate((s*22.51,-31.04,112.84),27.75,45.38,4.92,3.17,steel,rot(90,'Z'))
        for z in [93,130]:
            bolt((s*21.56,-45.74,z),.94)
        for j in range(4):
            box((s*25,-22-j*2.28,130),(1.18,.92,3.9),ink)
        for x,r,c in [(24,8.62,black),(26,7.72,edge),(27,6.15,iron),(28,4.81,black)]:
            rod((s*(x-1),-33,119),(s*(x+1),-33,119),r,c,14)
        plate((s*25,-35.1,100),12,11,1.7,1.14,iron,rot(90,'Z'))
        for i in [0,1]:
            z=98+i*4
            rod((s*25,-36,z),(s*28,-36,z),1.93,black)
            rod((s*27,-36,z),(s*29,-36,z),1.58,edge)
            wire('Spine2','Spine2',[(s*28,-36,z),(s*(36+i*3),-32,z-5),(s*(39+i*2),-17,z-5),
                   (s*(36+i*2),-4,z+5),(s*30,11,110+i*4),(s*25,20,113)],.86 if i else 1.24,lamp if i else rubber,6)
        wire('Spine2','Spine2',[(s*25,-23,120),(s*29,-18,116),(s*29,-9,115),(s*18,-6,118)],1.42,black,6)
    frame('SlotTop',part=machine)
    for y in [-22,-28,-35,-40]:
        box((19,y,136.58),(4.24,3.75,1.24),black,.35)
        box((19,y,137.22),(3.21,2.86,.51),eye if y==-40 else slate)
    frame('Spine2',part=machine)
    for i in [0,1]:
        wire('Spine2','LeftUpLeg',[(12+i*7,-31,93),(16+i*7,-28,84),(22+i*6,-22,78),
               (30,-17,73+i*6),(32,-12,73+i*6)],.91 if not i else 1.21,lamp if not i else black,6)

def drums():
    for s,name in [(-1,'Feed'),(1,'Cut')]:
        center=V((0,-39,120.4+s*5.53))
        add(name,center,center+X*16,'SlotTop' if s>0 else 'Spine2')
        frame(name,center,part=machine)
        rod((-18,0,0),(18,0,0),4.72,black,12)
        for i in range(12):
            x=(i-5.5)*2.87
            rod((x-.98,0,0),(x+.98,0,0),5.41,steel if s>0 else iron,12)
            # Knives: the two drums' toothed discs interleave.
            if i%2==(s>0):
                for k in range(6):
                    R=rot(60*k+23*i)
                    box(R@V((0,-5.85,0))+X*x,(1.3,1.7,.95),polish if s>0 else edge,R=R@rot(28))
        for i in range(3):
            R=rot(120*i)
            box(R@V((0,-5.26,0)),(34,.45,1.14),black,R=R)

def forms():
    add('Files',(0,-37,120),(0,-71,120),'Spine2')
    # Stagger the folios and their printed margins.
    for j in range(7):
        R=rot((j%3-1)*1.6,'Z')@rot([24,18,10,9,8,7,6][j])
        frame('Files',((j%3-1)*.52,-38,119.24+.29*j),R,machine)
        length=[41,38,33,35,34.4,33.6,34][j]
        box((0,-length*.5,0),(23.31,length,.32),paper if j%2==0 else '908D8E')
        if j<2:
            for k,w in enumerate([18,9,16,14,9]):
                box((w/2-9,-length+2+k*1.4,.21),(w,.36,.15),slate)
    for y,w,x in [(-30,15,1),(-27,19,0),(-24,17,1),(-22,12,3.5),(-18,8,-5),(-16,13,2.5),
                  (-14,16,1.5),(-11,7,5),(-9,15,2),(-7,17,0)]:
        box((x,y,.21),(w,.63 if y==-30 else .32,.13),iron)
    for x in [-9.64,-2.61,9.23]:
        box((x,-21.5,.23),(.3,10.68,.17),slate)
    for j in range(11):
        x=(j-5)*2.89
        frame('Files',(x,-40,120.98),part=machine)
        path=[(0,0,0),(0,-6,0),(0,-11,-1.6),(x*.05,-15,-2.4),(x*.13,-20,-2.5+sin(j*3.73)*2.17)]
        loft([[V(p)+V((a,0,b)) for a,b in [(-1,0),(1,0),(1,.16),(-1,.16)]] for p in path],paper)

def build():
    add('Hips',(0,0,93),(0,0,102))
    add('Spine',(0,0,102),(0,-2,118),'Hips')
    add('Spine1',(0,-2,118),(0,-3,133),'Spine')
    add('Spine2',(0,-3,133),(0,-5,150),'Spine1')
    add('Neck',(0,-5,150),(0,-11,159),'Spine2')
    add('Head',(0,-11,159),(0,-14,181),'Neck')
    jaw((0,-15,160.5),(0,-25,154.5))
    add('SlotTop',(0,-16,135.5),(0,-46,135.5),'Spine2')
    head()
    locks()
    clean=range(len(body.faces))
    legs()
    torso()
    arms()
    pack()
    boxwork()
    drums()
    forms()
    rig=skeleton('Shredder')
    objects=[body.build('Clerk'),machine.build('Shredder unit'),flex.build('Harness')]
    for obj in objects:
        obj.parent=rig
        obj.modifiers.new('Skin','ARMATURE').object=rig
    groups=objects[-1].vertex_groups
    for ids,a,b,w in weights:
        name='mixamorig:'+b
        dst=groups.get(name) or groups.new(name=name)
        dst.add(ids,w,'REPLACE')
        groups['mixamorig:'+a].add(ids,1-w,'REPLACE')
    # The face's mouth is already open (a dark panel): it stretches, no slab.
    mouth(objects[0],159.5,4.0,-17,slab=0,tear=2.)
    return rig,objects,clean

def animate(rig):
    scene.render.fps=25
    scene.frame_start,scene.frame_end=0,75
    previous={}
    def pose(name,R,parent=I):
        pb=rig.pose.bones['mixamorig:'+name]
        rest=pb.bone.matrix_local.to_3x3()
        q=(rest.transposed()@parent.transposed()@R@rest).to_quaternion()
        if name in previous and q.dot(previous[name])<0:
            q.negate()
        previous[name]=q
        pb.rotation_quaternion=q
        pb.keyframe_insert('rotation_quaternion',frame=f)
        return pb
    def ramp(start,end):
        t=max(0,min(1,(f-start)/(end-start)))
        return t*t*(3-2*t)
    for f in range(76):
        wind=ramp(0,20)-ramp(47,54)
        gather=ramp(11,49)-ramp(50,58)
        bite=ramp(50,54)-ramp(55,64)
        squeeze=ramp(48,54)-ramp(58,74)
        twitch=sin(tau*f/6.5)*wind
        spine=rot(-7.3*wind+3*gather+19*bite+2.76*squeeze+.58*twitch)
        pose('Spine',spine)
        pose('Head',rot(-7.4*wind+13.2*bite+4*squeeze+.8*twitch)@rot(-4*gather,'Z'),spine)
        for s,side in sides:
            upper=spine@rot(-s*(7*wind+13*gather+24*squeeze),'Z')@rot(-s*(7*wind+8*gather+2*squeeze),'Y')
            fore=spine@rot(-s*(9*wind+7*gather+12*squeeze),'Z')@rot(-22*wind-5*gather-18*squeeze)
            hand=fore@rot(-24*wind+14*gather+26*squeeze)
            pose(side+'Arm',upper,spine)
            pose(side+'ForeArm',fore,upper)
            pose(side+'Hand',hand,fore)
            basis=rot(-s*19,'Z')@rot(22)@rot(s*51,'Y')
            pose(side+'Grip',hand@basis@rot(-13*wind+14*gather+29*squeeze)@basis.transposed(),hand)
        # The slot is a mouth: it gapes and chatters through the pull, the knives
        # spin, then it slams shut on the chew (overshoot) and settles.
        gape=ramp(2,14)*(1-ramp(49,52))
        lid=-24*gape+1.6*sin(tau*f/4)*ramp(2,14)*(1-ramp(46,49))+4*(ramp(50,53)-ramp(54,62))
        top=spine@rot(lid)
        pose('SlotTop',top,spine)
        # The face yells with it and bites when the slot does.
        key_bone(rig,'Jaw',rot(16*ramp(4,16)*(1-ramp(49,52))+.9*sin(tau*f/5)*ramp(4,16)*(1-ramp(46,49))
                            -5*(ramp(50,53)-ramp(55,64))),f)
        # Counter-rotate by an integral number of revolutions to close the loop.
        angle=1440*ramp(0,52)+360*ramp(41,63)
        for sign,name in [(-1,'Feed'),(1,'Cut')]:
            parent=top if sign>0 else spine
            pose(name,parent@rot(-sign*angle),parent)
        feed=pose('Files',spine@rot(6*wind+3*twitch-5*gather),spine)
        feed.scale.y=1-.47*ramp(0,50)-.48*ramp(50,54)+.95*ramp(60,75)
        feed.keyframe_insert('scale',frame=f)
    draw=rig.animation_data.action
    draw.name='Shredder_Draw'
    def slot(f,kind,v):
        top=rot(-(4 if kind=='Talk' else 18)*v)
        turn=0 if kind=='Talk' else 720*f/30
        key_bone(rig,'SlotTop',top,f)
        key_bone(rig,'Cut',top@rot(-turn),f,top)
        key_bone(rig,'Feed',rot(turn),f)
    clips=mouth_clips(rig,'Shredder',9,22,25,extra=slot)
    stash(rig,[('Shredder_Draw',draw),('Shredder_Talk',clips[0]),('Shredder_Shout',clips[1])])
    play(rig,draw)
    scene.frame_set(0)
    bpy.context.view_layer.update()
    return draw,clips

def export():
    paint(objects,'Shredder',clean_faces=clean)
    for mat,color in [(mats[3],lamp_color),(mats[4],eye)]:
        tree=mat.node_tree
        tex=bpy.data.images.new('Shredder_'+mat.name,width=8,height=8,alpha=False)
        tex.pixels.foreach_set([*(int(color[k:k+2],16)/255 for k in (0,2,4)),1.0]*64)
        tex.update()
        tex.pack()
        node=tree.nodes.new('ShaderNodeTexImage')
        node.image=tex
        tree.links.new(node.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Emission Color'])
    export_clips(out/'model.glb',[rig,*objects])
    play(rig,draw)
    scene.frame_set(0)

def render_views():
    view=studio()
    view(30,25,2.4,(0,-.16,.94))
    render=save_scene(out,'shredder.blend')
    if '--draft' in sys.argv:
        scene.cycles.samples=3
    render('shredder')
    scene.frame_set(54)
    render('bite')
    scene.frame_set(35)
    render('pull')
    scene.frame_set(0)
    view(12,9,.56,(0,-.13,1.66))
    render('face')
    view(0,0,2.36,(0,0,.94))
    render('front')
    view(-150,18,2.38,(0,-.09,.93))
    render('back')
    view(29,45,2.42,(0,-.16,.96))
    render('game_view')
    if '--movie' in sys.argv:
        view(29,23,2.41,(0,-.15,.94))
        scene.render.resolution_x=560
        scene.render.resolution_y=680
        scene.cycles.samples=3
        scene.frame_end=74
        scene.render.image_settings.file_format='FFMPEG'
        scene.render.ffmpeg.format='MPEG4'
        scene.render.ffmpeg.codec='H264'
        scene.render.ffmpeg.constant_rate_factor='HIGH'
        scene.render.filepath=str(out/'draw.mp4')
        bpy.ops.render.render(animation=True)
    if '--movie' in sys.argv or '--mouth' in sys.argv:
        view(12,9,.5,(0,-.25,1.6))
        movie(out/'mouth.mp4',rig,clips)
        # The chest mouth: the pull, the chew, from above the front.
        view(18,32,.9,(0,-.3,1.37))
        movie(out/'chew.mp4',rig,[draw],width=640,height=640)
        play(rig,draw)

rig,objects,clean=build()
draw,clips=animate(rig)
if '--draft' not in sys.argv:
    export()
render_views()

