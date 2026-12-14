"""Parametric sculpting tools. Run inside Blender, with tools/models.py."""
import bpy, math, random, functools
from math import sin, cos, sqrt, pi, tau, radians
from mathutils import Vector as V, Matrix, Euler
from contextlib import contextmanager
from pathlib import Path
from mathutils.bvhtree import BVHTree
import numpy as np
ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(81)
scene = bpy.context.scene
objects = []
mat = bpy.data.materials.new("Hand-painted enamel")
mat.use_nodes=True
nodes=mat.node_tree.nodes
vertex=nodes.new("ShaderNodeVertexColor")
vertex.layer_name="Paint"
vertex.location=(-500,200)
mat.node_tree.links.new(vertex.outputs['Color'],nodes.get("Principled BSDF").inputs['Base Color'])
nodes.get("Principled BSDF").inputs["Roughness"].default_value=.42

@functools.lru_cache(None)
def col(c):
    if not isinstance(c,str):return c
    return tuple(((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
def shade(c,k):
    return tuple(v*k for v in col(c))
def mix(a,b,t):
    return tuple(x+(y-x)*t for x,y in zip(col(a),col(b)))
def identity():
    global M,points,faces,colors,norms
    M=Matrix.Identity(4)
    points=[];faces=[];colors=[];norms=[]
identity()

@contextmanager
def move(pos=(0,0,0), rot=(0,0,0), scale=(1,1,1)):
    global M
    orig=M
    m=Euler(rot).to_matrix().to_4x4() if not isinstance(rot,Matrix) else rot.to_4x4()
    M=M@Matrix.Translation(pos)@m@Matrix.Diagonal((*scale,1))
    try:yield
    finally:M=orig

def pt(p,c,n=None):
    points.append(M@V(p))
    colors.append(col(c))
    norms.append((M.to_3x3().inverted_safe().transposed()@V(n)).normalized() if n is not None else None)
    return len(points)-1

def quad(a,b,c,d,flip=False):
    f=list(dict.fromkeys([a,b,c,d]))
    if len(f)>=3:faces.append(f[::-1] if flip else f)

def join(a,b,loop=True,flip=False):
    for j in range(len(a)-int(not loop)):
        k=(j+1)%len(a)
        quad(a[j],a[k],b[k],b[j],flip)
def lathe(pos,prof,color,n=32,rot=(0,0,0),xy=(1,1)):
    # Solid of revolution with painted profile, in (radius, z [, color]) order
    with move(pos,rot,(*xy,1)):
        last=None
        for line in prof:
            r,z=line[:2];c=line[2] if len(line)>2 else color
            if r<=0: ring=[pt((0,0,z),c)]*n
            else: ring=[pt((r*cos(t*tau/n),r*sin(t*tau/n),z),c) for t in range(n)]
            if last:join(last,ring)
            last=ring

def ball(pos,r,c,n=20,rot=(0,0,0),rows=0,base=None):
    if not rows:rows=max(n//2,5)
    if type(r) in (float,int):r=(r,r,r)
    with move(pos,rot,r):
        last=None
        for j in range(rows+1):
            t=pi*j/rows-pi/2;z=sin(t)
            paint=mix(base,c,(z+1)/2) if base is not None else c
            if j in (0,rows):
                ring=[pt((0,0,z),paint,(0,0,z))]*n
            else:
                ring=[]
                for i in range(n):
                    p=(cos(i*tau/n)*cos(t),sin(i*tau/n)*cos(t),z)
                    ring.append(pt(p,paint,p))
            if last:join(last,ring)
            last=ring

def box(pos,size,c,r=.02,rot=(0,0,0),steps=2,bottom=None):
    h=[v*.5 for v in size]
    r=max(.00001,min(r,min(h)*.997))
    core=[v-r for v in h]
    with move(pos,rot):
        for a in range(3):
            b=(a+1)%3;d=(a+2)%3
            def span(i):
                return [s*(core[i]+r*u/steps) for s in (-1,1) for u in (range(steps,-1,-1) if s==-1 else range(steps+1))]
            for side in (-1,1):
                prev=None
                for v in span(d):
                    row=[]
                    for u in span(b):
                        p=[0,0,0];p[a]=h[a]*side;p[b]=u;p[d]=v
                        q=V([max(-core[i],min(core[i],p[i])) for i in range(3)])
                        no=(V(p)-q).normalized()
                        vtx=q+no*r
                        cc=mix(bottom,c,(vtx.z/h[2]+1)/2) if bottom else c
                        row.append(pt(vtx,cc,no))
                    if prev:join(prev,row,False,side==-1)
                    prev=row

def tube(path,rad,c,n=9,roundends=False,loop=False):
    path=list(map(V,path))
    if type(rad) in (int,float):rad=[rad]*len(path)
    last=None
    for i,p in enumerate(path):
        axis=(path[(i+1)%len(path) if loop else min(i+1,len(path)-1)]-path[i-1 if loop or i>0 else 0]).normalized()
        if not i:
            right=axis.orthogonal().normalized()
        right=(right-axis*axis.dot(right)).normalized()
        up=axis.cross(right)
        ring=[]
        for j in range(n):
            normal=(right*cos(j*tau/n)+up*sin(j*tau/n))
            ring.append(pt(p+normal*rad[i],c,normal))
        if last:join(last,ring)
        else:first=ring
        last=ring
    if loop:join(last,first)
    elif roundends:
        ball(path[0],rad[0],c,n)
        ball(path[-1],rad[-1],c,n)
    else:
        faces.extend([first[::-1],last])
def torus(pos,r,t,c,n=32,k=8,rot=(0,0,0),xy=(1,1)):
    with move(pos,rot):
        tube([(xy[0]*r*cos(a*tau/n),xy[1]*r*sin(a*tau/n),0) for a in range(n)],t,c,k,loop=True)

def arc(a,b,d,rad,c,n=14,k=9):
    tube([V(a)*(1-t)**2+V(b)*2*t*(1-t)+V(d)*t*t for t in [i/n for i in range(n+1)]],rad,c,k,True)

def polygon(path,depth,c,bevel=.02):
    # Extruded front silhouette. Soft chamfered lip following an inset polygon.
    path=[V((x,z)) for x,z in path]
    if sum(a.x*b.y-b.x*a.y for a,b in zip(path,path[1:]+path[:1]))<0:path.reverse()
    spans=[]
    for i,p in enumerate(path):
        u=(p-path[i-1]).normalized();v=(path[(i+1)%len(path)]-p).normalized()
        inward=V((-u.y-v.y,u.x+v.x)).normalized()
        spans.append(inward/max(.4,inward.dot(V((-u.y,u.x)))))
    last=None
    for y,off in [(depth/2,bevel),(depth/2-bevel,0),(-depth/2+bevel,0),(-depth/2,bevel)]:
        row=[pt((p.x+d.x*off,y,p.y+d.y*off),c) for p,d in zip(path,spans)]
        if last:join(last,row)
        else:faces.append(row[::-1])
        last=row
    faces.append(last)

def finish(name,ao=0.0,amount=.42,samples=12):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),dtype=bool))
    normals=[n if n else v.normal.copy() for n,v in zip(norms,mesh.vertices)]
    if ao:
        bvh=BVHTree.FromPolygons(points,faces)
        dirs=[V((cos(i*2.39996)*sqrt(1-(i/samples)**2),sin(i*2.39996)*sqrt(1-(i/samples)**2),i/samples)) for i in range(1,samples+1)]
        for idx,(p,n) in enumerate(zip(points,normals)):
            basis=n.to_track_quat('Z','Y')
            start=p+n*.0025
            shadow=0
            for ray in dirs:
                dist=bvh.ray_cast(start,basis@ray,ao)[-1]
                if dist is not None:shadow+=1-dist/ao
            colors[idx]=shade(colors[idx],1-amount*shadow/samples)
    mesh.normals_split_custom_set_from_vertices(normals)
    data=mesh.color_attributes.new(name="Paint",domain="POINT",type="FLOAT_COLOR")
    data.data.foreach_set("color",np.column_stack([np.array(colors),np.ones(len(colors))]).astype('f').ravel())
    mesh.color_attributes.active_color=data
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    objects.append(obj)
    print(f'{name}  {len(points)} vertices')
    identity()
    return obj

def export():
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/art/skerries.glb'),export_format='GLB',export_animations=False,export_texcoords=False,export_vertex_color='ACTIVE',export_materials='EXPORT',export_yup=True,export_extras=False)
    # Editable asset library, laid out on shelves in the Blender source.
    x=y=0
    for obj in objects:
        w,d,h=obj.dimensions
        if x+w>17:x=0;y+=6
        obj.location=(x+w*.5,y,-min(p[2] for p in obj.bound_box))
        x+=w+.8
        obj.asset_mark()
    for scr in bpy.data.screens:
        for area in scr.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.shading.color_type='VERTEX'
                area.spaces.active.shading.show_cavity=True
                area.spaces.active.region_3d.view_distance=14
                area.spaces.active.region_3d.view_location=(7,5,1.3)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source/Skerryvolt.blend'),compress=True)
