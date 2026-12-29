import bpy, math, random
random.seed(1)
bpy.ops.wm.read_factory_settings(use_empty=True)
M={}
def mat(c):
    if c not in M:
        m=M[c]=bpy.data.materials.new(c); m.use_nodes=True
        b=m.node_tree.nodes['Principled BSDF']
        lin=lambda v:(v/255)**2.2
        b.inputs['Base Color'].default_value=[lin(int(c[i:i+2],16)) for i in (0,2,4)]+[1]
        b.inputs['Roughness'].default_value=1
    return M[c]
def paint(c): bpy.context.object.data.materials.append(mat(c))
S=[]
def box(x,y,w,d,h,c,z=0,s=False):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+h/2))
    bpy.context.object.scale=(w,d,h); paint(c)
    if s: S.append(bpy.context.object)
def roof(x,y,w,d,z,c):
    bpy.ops.mesh.primitive_cone_add(vertices=4,radius1=.72,depth=1,location=(x,y,z+1),rotation=(0,0,math.pi/4))
    o=bpy.context.object; bpy.ops.object.transform_apply(location=False,rotation=True,scale=False)
    o.scale=(w,d,2); paint(c)
def tree(x,y):
    box(x,y,.4,.4,2,'7a4a2a',s=True)
    for dx,dy,z,r in ((0,0,3.2,1.5),(.8,.3,2.6,1),(-.7,-.4,2.7,1.1)):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=(x+dx,y+dy,z))
        paint(random.choice(['4f9d45','67b04a','3f8a46']))
def car(x,y,c,along=True):
    w,d=(2,4.2) if along else (4.2,2)
    box(x,y,w,d,.7,c,.35); box(x,y,w*.85 if along else w*.5,d*.5 if along else d*.85,.6,'2e3f55',1.05)
    for a in (-1,1):
        for b in (-1,1): box(x+a*w*(.5 if along else .32),y+b*d*(.32 if along else .5),.45,.45,.7,'1b1b1f')
    for a in (-.6,.6): box(x+a,y+2.12,.35,.08,.2,'fff2a0',.65)
def lamp(x,y): box(x,y,.2,.2,6,'2f5d5a',s=True); box(x,y,1.4,.4,.25,'e8f0d0',6)
def building(x,y,w,d,h,c,face):
    box(x,y,w,d,h,c,s=True); box(x,y,w+.5,d+.5,.4,'5b4038',h)
    f=y+face*d/2
    box(x,f,1.3,.15,2.2,'6b3f2a')
    for dx in (-w*.3,w*.3): box(x+dx,f,1.8,.12,1.2,'8fd0e0',1.2)
def out(n):
    bpy.ops.export_scene.gltf(filepath=f'game/{n}.glb',export_apply=True)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
def part(n,pivot,size,c,drop=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pivot)
    o=bpy.context.object; o.name=n
    for v in o.data.vertices: v.co=(v.co.x*size[0],v.co.y*size[1],v.co.z*size[2]-drop)
    paint(c)
part('Body',(0,0,1.01),(.45,.23,.68),'c8443c')
part('Head',(0,0,1.58),(.45,.45,.45),'e0b088')
part('Hair',(0,0,1.83),(.48,.48,.1),'3a2a1e')
for x in (-.1,.1): part('Eye',(x,.23,1.62),(.07,.02,.07),'222233')
for s,n in ((-1,'L'),(1,'R')):
    part('Leg'+n,(s*.113,0,.675),(.22,.23,.675),'34406b',.337)
    part('Arm'+n,(s*.34,0,1.32),(.22,.23,.675),'e0b088',.3)
out('hero')
for i,c in enumerate(['e87820','e8e8e8','3a7ab0']): car(0,0,c); out(f'car{i}')
# ground: x = east, y = north
box(0,0,64,64,.2,'7cb356',-.2)
box(0,0,16+3,64,.02,'4a474f'); box(0,0,64,8,.025,'4a474f')
for s in (-1,1):
    box(0,s*18,3,28,.3,'6fae4c')
    for t in (-1,1):
        box(s*10.5,t*19,2,26,.15,'d8cfb8'); box(s*21.75,t*5,20.5,2,.15,'d8cfb8')
        box(s*1.7,t*18,.15,28,.01,'e0a030',.03)
        for k in range(8): box(s*5.5,t*(7+k*3.4),.15,1.6,.01,'e8e8e0',.03)
    for k in range(6): box(s*(12+k*3.6),0,1.6,.15,.01,'e0a030',.035)
    for t in (-1,1): lamp(s*10.8,t*7)
# north-west: gas station
box(-22,19,19,24,.05,'c9bda0')
building(-24,27,9,6,3.5,'e6e0d0',-1)
box(-20,15,10,7,.6,'e8782a',4.2)
for x in (-24,-16): box(x,15,.35,.35,4.2,'dddddd',s=True)
for x in (-22,-18): box(x,15,.7,1.2,1.5,'d84030',s=True)
# north-east: mart and parking
box(22,19,19,24,.05,'c9bda0')
building(22,24,13,8,4,'8f86b8',-1); box(22,20,7,.3,1,'f0b030',4.4)
for i,c in enumerate(['e8c050','e8e8e8','c03030','3a7ab0']):
    box(14.2+i*3.6,12,.12,5,.01,'ffffff',.06)
# south-west: corner shop
box(-22,-19,19,24,.05,'c9bda0')
building(-20,-13,10,8,4,'7a4a6a',1); box(-20,-9,5,.3,.9,'e85080',3.2)
for i,c in enumerate(['9aa8b0','e88a10','e8c800']): box(-28+i*3.4,-27,3,7,3,c,s=True)
box(-13,-22,2.6,1.6,1.4,'5f9a60',s=True)
# south-east: three houses
for x,y,c in ((18,-13,'e8b878'),(28,-13,'8ab8d8'),(22,-25,'e89080')):
    building(x,y,7,6,3,c,1); roof(x,y,7.6,6.6,3.3,'9a4a38')
    for k in range(-4,5): box(x+k,y-4.6,.15,.15,.9,'f0f0e0')
    box(x,y-4.6,8.2,.1,.12,'f0f0e0',.65)
for p in [(-30,8),(-13,29),(30,28),(13,30),(30,7),(-30,-8),(-13,-30),(13,-21),(30,-24),(14,-30)]: tree(*p)
def join(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.object.join(); objs[0].name=name
rest=[o for o in bpy.context.scene.objects if o not in S]
join(S,'solid-col'); join(rest,'deco')
bpy.ops.export_scene.gltf(filepath='game/map.glb',export_apply=True)
