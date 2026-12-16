"""Shared geometry, texture atlas and Blender studio for hand-built tier 3 characters."""
import bpy, bmesh, math, sys, random
from math import sin, cos, pi, radians, atan2, acos, sqrt, tau
from mathutils import Vector as V, Matrix as M
from pathlib import Path

smooth=False
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
random.seed(2091)
X,Y,Z = (V(v) for v in [(1,0,0),(0,1,0),(0,0,1)])
I = M.Identity(3)
def rot(d,axis='X'):
    return M.Rotation(radians(d),3,axis)

# Dimensions in cm. Individual panels share a vertex-colour palette.
ink='14151B'
black='22232A'
rubber='303037'
iron='444752'
slate='555964'
steel='787F89'
edge='AAB2BC'
polish='D0D6DC'
shirt='9A9592'
fold='736F70'
seam='49464A'
pants='3A3940'
bone='9E9387'
skin='8D817B'
red='DC3030'
# Art bible 1-2: an enemy's red is its eyes and iron. Eyes glow by their own material.
eye='FF2A1C'
lamp='DFEEFF'
glass='364154'
badge='C6A252'

def linear(h):
    return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]

def surface(name, metallic, rough, emit=0, glow=lamp):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    s=tree.nodes.get('Principled BSDF')
    s.inputs['Roughness'].default_value=rough
    m.use_backface_culling=True
    s.inputs['Metallic'].default_value=metallic
    color=tree.nodes.new('ShaderNodeVertexColor')
    color.layer_name='Color'
    color.location=(-470,200)
    tree.links.new(color.outputs[0],s.inputs['Base Color'])
    if emit:
        s.inputs['Emission Color'].default_value=(*linear(glow),1)
        s.inputs['Emission Strength'].default_value=emit
    return m

mats=[surface('Worn cotton',0,.82),surface('Gunmetal',.52,.38),
      surface('Optical glass',.4,.15),surface('Phosphor',.12,.34,1.65),
      surface('Signal',.1,.3,1.3,eye)]
def material(c):
    if c==eye: return 4
    if c==lamp: return 3
    if c==glass: return 2
    return int(c in (iron,slate,steel,edge,polish,bone,badge))

# Proportions over the modelled body (art bible 1, «Враги — монстры, а не люди»):
# key -> (old origin, new origin, scale along world X, Y, Z). The key is the part's
# own (a held object) or the joint the point is modelled on.
reshape={}
def reshaped(key,p):
    p=V(p)
    if key not in reshape: return p
    o,n,k=reshape[key]
    d=p-o
    return n+V((d.x*k[0],d.y*k[1],d.z*k[2]))

class Part:
    def __init__(self,key=None):
        self.verts,self.faces,self.colors,self.bones=[],[],[],[]
        self.round_faces=set()
        self.key=key

    def vertex(self,p):
        self.verts.append(reshaped(self.key or joint,origin + axes @ V(p))*.01)
        self.bones.append(joint)
        return len(self.verts)-1

    def face(self,ids,c,t=1):
        self.faces.append(ids)
        self.colors.append((c,t))

    def build(self,name):
        me=bpy.data.meshes.new(name)
        me.from_pydata(self.verts,[],self.faces)
        for mat in mats: me.materials.append(mat)
        col=me.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
        for f,(c,t) in zip(me.polygons,self.colors):
            f.material_index=material(c)
            f.use_smooth=f.index in self.round_faces
            shade=[min(1,x*t) for x in linear(c)]+[1]
            for i in f.loop_indices: col.data[i].color=shade
        bm=bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        if smooth:
            bm.normal_update()
            for e in bm.edges:
                # Preserve cuffs, seams and the flat ends of metal cylinders.
                e.smooth=(e.is_manifold and all(f.smooth for f in e.link_faces)
                          and e.calc_face_angle()<radians(70))
        bm.to_mesh(me)
        bm.free()
        obj=bpy.data.objects.new(name,me)
        scene.collection.objects.link(obj)
        for group in sorted(set(self.bones)):
            ids=[i for i,n in enumerate(self.bones) if n==group]
            obj.vertex_groups.new(name='mixamorig:'+group).add(ids,1,'REPLACE')
        me.calc_loop_triangles()
        print(name,len(me.loop_triangles),'triangles')
        return obj

body,case=Part(),Part()
def frame(name,center=(0,0,0),matrix=I,part=body):
    global joint,origin,axes,geo
    joint,origin,axes,geo=name,V(center),matrix,part

def loft(rings,c,shade=None,cap=True,rounded=False):
    rows=[[geo.vertex(p) for p in ring] for ring in rings]
    n=len(rows[0])
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        for j in range(n):
            k=(j+1)%n
            rgb,t=shade(i,j) if shade else (c,1)
            if smooth and rounded and geo is body:
                geo.round_faces.add(len(geo.faces))
                t=1+(t-1)*.28
            geo.face((a[j],a[k],b[k],b[j]),rgb,t)
    if cap:
        geo.face(rows[0][::-1],c)
        geo.face(rows[-1],c)

def panel(path,delta,c):
    loft([path,[V(p)+V(delta) for p in path]],c)

def box(p,d,c,b=0,R=I):
    x,y,z=V(d)*.5
    b=min(b,min(x,y,z)*.98)
    prof=[(-z,0),(z,0)] if not b else [(-z,b),(-z+b,0),(z-b,0),(z,b)]
    loft([[V(p)+R@V((i*(x-cut),j*(y-cut),h)) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
          for h,cut in prof],c,lambda i,j:(c,1.24 if b and i==2 else 1))

def plate(p,w,h,d,r,c,R=I):
    # Clipped corners in the XZ plane.
    x,z=w/2,h/2
    pts=[(-x+r,z),(x-r,z),(x,z-r),(x,-z+r),(x-r,-z),(-x+r,-z),(-x,-z+r),(-x,z-r)]
    panel([V(p)+R@V((a,-d/2,b)) for a,b in pts],R@(Y*d),c)

def cable(points,r,c,n=6):
    pts=list(map(V,points))
    rings=[]
    for i,p in enumerate(pts):
        u=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        a=(a-u*a.dot(u)).normalized() if i else u.orthogonal().normalized()
        b=u.cross(a)
        rings.append([p+r*(a*cos(tau*j/n)+b*sin(tau*j/n)) for j in range(n)])
    loft(rings,c,rounded=True)

def rod(p,q,r,c,n=8,r2=None):
    if r<2.6 and n>6: n=6
    elif n>10 and r<6: n=10
    u=(V(q)-V(p)).normalized()
    a=u.orthogonal().normalized()
    b=u.cross(a)
    loft([[V(v)+s*(a*cos(j*tau/n)+b*sin(j*tau/n)) for j in range(n)]
          for v,s in [(p,r),(q,r2 or r)]],c,rounded=n>=8)

def bolt(p,r=.5,c=ink):
    rod(p,V(p)-Y*.32,r,c,6)

def rings(rows,c,n=12,rough=0):
    # z, half width, depth, y, x. Irregular tilted creases for cloth.
    rr=[]
    for i,row in enumerate(rows):
        z,w,h,y,x=(*row,0,0)[:5]
        pts=[]
        for j in range(n):
            a=tau*j/n
            k=rough if i not in (0,len(rows)-1) else 0
            radius=1+k*(.08*sin(3*a+1.5*i)+random.uniform(-.045,.045))
            pts.append((x+w*cos(a)*radius,y+h*sin(a)*radius,z+k*(cos(a+i)*1.25+.42*sin(4*a+i))))
        rr.append(pts)
    def tint(i,j):
        f=random.uniform(.8,1.15) if rough else 1
        return c,f*(.66 if rough and rows[i+1][1]>rows[i][1]+1.2 else 1)
    loft(rr,c,tint,rounded=True)

bones={}
def add(name,start,end,parent=None):
    bones[name]=(V(start),V(end),parent)

def skeleton(label):
    rig=bpy.data.objects.new(label,bpy.data.armatures.new(label))
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    edit=rig.data.edit_bones
    for name,(a,b,parent) in bones.items():
        eb=edit.new('mixamorig:'+name)
        eb.head,eb.tail=a*.01,b*.01
        if parent: eb.parent=edit['mixamorig:'+parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.data.display_type='STICK'
    rig.show_in_front=False

    return rig

# How dark the painted creases and grime are (1: none). The game's toon inks the
# forms itself and turns paint darker than its patch into ink strokes; the first
# probes' .29 crease and .59/.38 grime drew them nearly black in the game.
crease,grime=.65,(.82,.68)

# Project planar islands onto a single, padded colour atlas. Inked edges and
# rubbed paint follow the mesh rather than the camera. No external textures.
def paint(objects,label,clean_faces=()):
    import numpy as np
    from mathutils.bvhtree import BVHTree
    from collections import defaultdict
    rng=np.random.default_rng(2091)
    size=2048
    islands=[]
    for obj in objects:
        me=obj.data
        uv=me.uv_layers.new(name='Surface')
        faces=defaultdict(list)
        verts=[v.co*100 for v in me.vertices]
        tree=BVHTree.FromPolygons(verts,[list(f.vertices) for f in me.polygons])
        for f in me.polygons:
            for e in f.edge_keys: faces[e].append(f)
        for f in me.polygons:
            pts=[verts[i] for i in f.vertices]
            n=f.normal
            u=max((b-a for a,b in zip(pts,pts[1:]+pts[:1])),key=lambda d:d.length).normalized()
            v=n.cross(u).normalized()
            xy=np.array([(p.dot(u),p.dot(v)) for p in pts])
            xy-=xy.min(0)
            cutoff=.35 if f.use_smooth else .67
            creases=[min(g.normal.dot(n) for g in faces[e])<cutoff for e in f.edge_keys]
            color=me.color_attributes['Color'].data[f.loop_start].color[:3]
            # Contact shadows, traced at each corner a little inside the face.
            ao=[]
            for p in pts:
                start=p.lerp(f.center*100,.12)+n*.06
                light=0
                for k in range(10):
                    r=sqrt((k+.5)/10)
                    d=u*(cos(2.4*k)*r)+v*(sin(2.4*k)*r)+n*sqrt(1-r*r)
                    dist=tree.ray_cast(start,d,7)[3]
                    if dist is not None: light+=1-dist/7
                ao.append(1-.078*light)
            islands.append((xy,uv,f,creases,np.array(color),ao))
    scale=6.4
    # The game's toon reads each patch's brightness from a low mip of the atlas
    # (toon.gdshader, patch_lod 4: 16 px blocks). Islands of one colour are packed
    # side by side and the gaps take the colour next to them, so that blur keeps
    # the paint's tone instead of mixing in dark gutters and other parts.
    tone={i:tuple(np.round(isl[4],3)) for i,isl in enumerate(islands)}
    while True:
        rects=[]
        for i,(xy,*_) in enumerate(islands):
            w,h=np.ceil(xy.max(0)*scale).astype(int)+7
            rects.append((h,w,i))
        x=y=row=0
        packing=[]
        for h,w,i in sorted(rects,key=lambda r:(tone[r[2]],r[0],r[1]),reverse=True):
            if x+w>size:
                y+=row
                x=row=0
            row=max(row,h)
            packing.append((x,y,w,h,i))
            x+=w
        if y+row<=size: break
        scale*=.94
    print('Atlas density',scale)
    atlas=np.full((size,size,4),.1,dtype=np.float32)
    atlas[:,:,3]=1
    # Uneven dry-brush flecks at two scales.
    def noise(stride):
        grid=rng.uniform(-1,1,(size//stride+2,)*2)
        q=np.arange(size)/stride
        idx=q.astype(int)
        t=q-idx
        a=grid[:,idx]*(1-t)+grid[:,idx+1]*t
        return (a[idx,:]*(1-t[:,None])+a[idx+1,:]*t[:,None]).astype('f')
    wear=noise(6)*.6+noise(17)*.4
    grain=noise(2)
    for x,y,w,h,i in packing:
        xy,uv,f,creases,col,ao=islands[i]
        pts=xy*scale+3.5
        for li,p in zip(f.loop_indices,pts):
            uv.data[li].uv=((p[0]+x)/size,(p[1]+y)/size)
        patch=atlas[y:y+h,x:x+w,:3]
        if f.material_index>=2:
            patch[:]=col
            continue
        yy,xx=np.ogrid[:h,:w]
        dirt=wear[y:y+h,x:x+w]
        dust=grain[y:y+h,x:x+w]
        dist=np.full((h,w),999.)
        shade=total=0
        for k,(a,b) in enumerate(zip(pts,np.roll(pts,-1,axis=0))):
            dx,dy=xx+.5-a[0],yy+.5-a[1]
            weight=1/(3+dx*dx+dy*dy)
            shade+=ao[k]*weight
            total+=weight
            if creases[k]:
                vx,vy=b-a
                d=abs(vx*dy-vy*dx)/max(.001,math.hypot(vx,vy))
                dist=np.minimum(dist,d)
        shade=shade/total
        metal=f.material_index==1
        if f.id_data==objects[0].data and f.index in clean_faces:
            patch[:]=col*(.25+.75*shade[:,:,None])
            continue
        shade*=1+.12*dirt+.05*dust
        shade[dirt+.43*dust<-.7]*=grime[0]
        shade[dirt+.43*dust<-.9]*=grime[1]
        shade[dist<1.1+.65*dirt]*=crease
        if metal:
            shade[(dist>1.1)&(dist<2.6+1.4*dust)&(dirt>-.19)]*=1.8
            shade[(dist<6)&(dirt+.5*dust>.67)]*=2.0
        patch[:]=col*shade[:,:,None]
    filled=np.zeros((size,size),bool)
    for x,y,w,h,i in packing:
        filled[y:y+h,x:x+w]=True
    for _ in range(24):
        for dy,dx in ((1,0),(-1,0),(0,1),(0,-1)):
            near=np.roll(filled,(dy,dx),(0,1))&~filled
            atlas[near]=np.roll(atlas,(dy,dx),(0,1))[near]
            filled|=near
    tex=bpy.data.images.new(label+'_01',width=size,height=size,alpha=False)
    atlas[:,:,:3]=np.clip(1.055*np.maximum(0,atlas[:,:,:3])**(1/2.4)-.055,0,1)
    tex.pixels.foreach_set(atlas.ravel())
    tex.update()
    tex.pack()
    for m in mats:
        tree=m.node_tree
        src=tree.nodes.new('ShaderNodeTexImage')
        src.image=tex
        src.location=(-510,460)
        tree.links.new(src.outputs[0],tree.nodes.get('Principled BSDF').inputs['Base Color'])

def studio():
    scene.render.engine='CYCLES'
    scene.cycles.samples=6
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=3
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - High Contrast'
    scene.world=bpy.data.worlds.new('Studio')
    scene.world.color=(.12,.14,.18)
    scene.render.film_transparent=True
    def light(pos,power,size,color):
        data=bpy.data.lights.new('Softbox','AREA')
        data.energy=power
        data.shape='DISK'
        data.size=size
        data.color=color
        obj=bpy.data.objects.new('Softbox',data)
        scene.collection.objects.link(obj)
        obj.location=pos
        obj.rotation_euler=(V((0,0,1))-obj.location).to_track_quat('-Z','Y').to_euler()
        obj.hide_set(True)
    light((-2,-3,4),230,2,(1,.96,.93))
    light((2,-1,2.4),54,2,(.74,.84,1))
    light((1,2,3),340,1.8,(.78,.87,1))
    light((-2,1,1.2),85,1.4,(.65,.78,1))
    cam=bpy.data.objects.new('View',bpy.data.cameras.new('View'))
    scene.collection.objects.link(cam)
    scene.camera=cam
    cam.data.type='ORTHO'
    cam.hide_set(True)
    def view(yaw,elev,scale,target):
        cam.data.ortho_scale=scale
        offset=rot(yaw,'Z')@rot(-elev)@V((0,-6,0))
        cam.location=V(target)+offset
        cam.rotation_euler=(-offset).to_track_quat('-Z','Y').to_euler()
    return view

def save_scene(out,filename):
    scene.render.resolution_x=800
    scene.render.resolution_y=1000
    scene.render.resolution_percentage=100
    bpy.ops.object.select_all(action='DESELECT')
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_distance=3
            area.spaces.active.region_3d.view_location=(0,0,.95)
            area.spaces.active.shading.color_type='VERTEX'
            area.spaces.active.overlay.show_overlays=False
    bpy.ops.wm.save_as_mainfile(filepath=str(out/filename))
    scene.use_nodes=True
    tree=scene.node_tree
    tree.nodes.clear()
    rl=tree.nodes.new('CompositorNodeRLayers')
    over=tree.nodes.new('CompositorNodeAlphaOver')
    over.inputs[1].default_value=(.014,.018,.026,1)
    tree.links.new(rl.outputs['Image'],over.inputs[2])
    tree.links.new(over.outputs[0],tree.nodes.new('CompositorNodeComposite').inputs[0])
    def render(name):
        scene.render.filepath=str(out/(name+'.png'))
        bpy.ops.render.render(write_still=True)
    return render
