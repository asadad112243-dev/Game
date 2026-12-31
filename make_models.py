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
G=None
L=[]
F=[]
def floor_(): F.append(bpy.context.object)
def paint(c):
    bpy.context.object.data.materials.append(mat(c))
    if G is not None: G.append(bpy.context.object)
def loose(fn,x,y,tag='loose'):
    global G
    G=[]; fn(x,y); L.append((tag,G)); G=None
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
    box(x,y,.4,.4,2,'7a4a2a')
    for dx,dy,z,r in ((0,0,3.2,1.5),(.8,.3,2.6,1),(-.7,-.4,2.7,1.1)):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=(x+dx,y+dy,z))
        paint(random.choice(['4f9d45','67b04a','3f8a46']))
def car(x,y,c,along=True):
    w,d=(2,4.2) if along else (4.2,2)
    box(x,y,w,d,.7,c,.35); box(x,y,w*.85 if along else w*.5,d*.5 if along else d*.85,.6,'2e3f55',1.05)
    for a in (-1,1):
        for b in (-1,1): box(x+a*w*(.5 if along else .32),y+b*d*(.32 if along else .5),.45,.45,.7,'1b1b1f')
    for a in (-.6,.6): box(x+a,y+2.12,.35,.08,.2,'fff2a0',.65)
def lamp(x,y):
    k=-1 if x>0 else 1
    box(x,y,.55,.55,.45,'39474f'); box(x,y,.24,.24,5.2,'2f5d5a',.4)
    box(x+k*.9,y,2.0,.18,.18,'2f5d5a',5.45); box(x+k*1.85,y,.8,.45,.25,'39474f',5.3); box(x+k*1.85,y,.55,.3,.1,'fff2a0',5.2)
def soft(r=.3):
    o=bpy.context.object
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mod=o.modifiers.new('round','BEVEL'); mod.width=r; mod.segments=3
    bpy.ops.object.modifier_apply(modifier=mod.name)
def mesh(v,f,c):
    me=bpy.data.meshes.new('m'); me.from_pydata(v,[],f); o=bpy.data.objects.new('m',me)
    bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.context.view_layer.objects.active=o; paint(c)
def slab(p,c,t=.14):
    mesh(p+[(a,b,z-t) for a,b,z in p],[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],c)
WHITE,GLASS,DARK='f2efe6','3d5a78','33302e'
def win(x,f,k,z=1.0,w=1.3,h=1.2,shut=None):
    box(x,f+k*.03,w+.2,.08,h+.2,WHITE,z-.1); box(x,f+k*.07,w,.04,h,GLASS,z)
    box(x,f+k*.075,w,.04,h*.28,'7fa8c8',z+h*.7)
    box(x,f+k*.1,.07,.03,h,WHITE,z); box(x,f+k*.1,w,.03,.07,WHITE,z+h*.5)
    box(x,f+k*.12,w+.36,.24,.1,'bfb6a6',z-.18)
    if shut:
        for s in (-1,1): box(x+s*(w/2+.3),f+k*.06,.34,.08,h+.1,shut,z-.05)
def side(x,y,k):
    box(x+k*.03,y,.08,1.4,1.4,WHITE,.95); box(x+k*.08,y,.04,1.2,1.2,GLASS,1.05); box(x+k*.1,y,.03,.07,1.2,WHITE,1.05)
def house(x,y,wall,roofc,door,shut):
    w,d,h,r=7,6,3,1.7; f=y+d/2
    box(x,y,w+.16,d+.16,.45,'8c867c'); box(x,y,w,d,h,wall,s=True)
    for a in (-1,1):
        for b in (-1,1): box(x+a*w/2,y+b*d/2,.18,.18,h,WHITE)
        X=x+a*w/2; mesh([(X,y-a*d/2,h),(X,y+a*d/2,h),(X,y,h+r)],[(0,1,2)],wall)
        side(X,y,a)
    W,D,lo,hi=w/2+.4,d/2+.45,h-.15,h+r+.14
    slab([(x-W,y-D,lo),(x+W,y-D,lo),(x+W,y,hi),(x-W,y,hi)],roofc)
    slab([(x+W,y+D,lo),(x-W,y+D,lo),(x-W,y,hi),(x+W,y,hi)],roofc)
    box(x,y,w+.85,.28,.14,DARK,hi-.08)
    for b in (-1,1): box(x,y+b*D,w+.8,.12,.12,'d8d8d8',lo-.16)
    box(x+w/2+.1,f+.1,.1,.1,h-.2,'d8d8d8')
    box(x-w*.27,y-d*.18,.8,.7,2.0,'9a4534',h+.4); box(x-w*.27,y-d*.18,.96,.86,.14,DARK,h+2.4)
    box(x,f+.03,1.5,.08,2.45,WHITE); box(x,f+.08,1.2,.08,2.32,door)
    for z in (.25,1.3): box(x,f+.125,.8,.03,.78,WHITE,z); box(x,f+.135,.68,.03,.66,door,z+.06)
    box(x+.42,f+.18,.1,.1,.1,'e8c040',1.12); box(x,f+.7,2.2,1.3,.16,'a8a298')
    slab([(x+1.3,f+1.35,2.55),(x-1.3,f+1.35,2.55),(x-1.3,f,2.98),(x+1.3,f,2.98)],roofc,.1)
    for a in (-1.15,1.15): box(x+a,f+1.2,.13,.13,2.45,WHITE)
    for a in (-2.3,2.3): win(x+a,f,1,w=1.2,shut=shut); win(x+a,y-d/2,-1)
def shop(x,y,w,d,h,wall,k,a1,a2):
    f=y+k*d/2
    box(x,y,w+.2,d+.2,.35,'8c867c'); box(x,y,w,d,h,wall,s=True); box(x,y,w,d,.06,'6a6662',h)
    for b in (-1,1):
        box(x,y+b*d/2,w+.34,.34,.45,'d8d2c4',h); box(x+b*w/2,y,.34,d+.34,.45,'d8d2c4',h)
        side(x+b*w/2,y,b)
    for dx,dy in ((w*.22,0),(-w*.25,-d*.2)):
        box(x+dx,y+dy,1.4,1.1,.7,'c8ccd0',h+.06); box(x+dx,y+dy,.8,.8,.06,DARK,h+.76)
    for s in (-1,1):
        X=x+s*w*.3; W=w*.3
        box(X,f+k*.03,W+.2,.08,2.2,DARK,.35); box(X,f+k*.07,W,.04,2.0,'4d7590',.45)
        box(X,f+k*.08,W,.04,.5,'8fb8d4',1.95); box(X,f+k*.11,.07,.03,2.0,DARK,.45)
        box(x+s*.48,f+k*.09,.86,.06,2.25,'6f98b4',.1); box(x+s*.16,f+k*.15,.06,.06,.6,'e0e0e0',.9)
    box(x,f+k*.03,2.0,.08,2.45,DARK)
    n=int(w/.7); s=w/n/2
    for i in range(n):
        c=x-w/2+(2*i+1)*s; o,lo,hi=f+k*1.1,h-1.3,h-.85
        slab([(c+k*s,o,lo),(c-k*s,o,lo),(c-k*s,f,hi),(c+k*s,f,hi)],a1 if i%2 else a2,.08)
    box(x,f+k*.15,w*.7,.2,.9,'2a3550',h-.75)
def container(x,y,c):
    box(x,y,3,7,3,c,s=True)
    for a in (-1,1):
        for b in (-1,1): box(x+a*1.48,y+b*3.48,.18,.18,3.08,DARK)
        for z in (0,2.92): box(x+a*1.48,y,.15,7,.15,DARK,z); box(x,y+a*3.48,3,.15,.15,DARK,z)
    f=y+3.5; box(x,f+.02,.07,.04,2.75,DARK,.15)
    for dx in (-1.1,-.5,.5,1.1): box(x+dx,f+.06,.07,.07,2.75,'c8ccd0',.15)
    for dx in (-.8,.8): box(x+dx,f+.1,.45,.05,.09,'c8ccd0',1.2)
def fence(x,y):
    for k in range(-4,5): box(x+k,y,.15,.15,.9,'f0f0e0')
    box(x,y,8.2,.1,.12,'f0f0e0',.65)
# ground: x = east, y = north
box(0,0,64,64,.2,'7cb356',-.2)
box(0,0,16+3,64,.02,'4a474f'); box(0,0,64,8,.025,'4a474f')
for s in (-1,1):
    box(0,s*18,3,28,.12,'6fae4c'); floor_()
    for t in (-1,1):
        box(s*10.5,t*19,2,26,.15,'d8cfb8'); floor_(); box(s*21.75,t*5,20.5,2,.15,'d8cfb8'); floor_()
        box(s*1.7,t*18,.15,28,.01,'e0a030',.03)
        for k in range(8): box(s*5.5,t*(7+k*3.4),.15,1.6,.01,'e8e8e0',.03)
    for k in range(6): box(s*(12+k*3.6),0,1.6,.15,.01,'e0a030',.035)
    for t in (-1,1): loose(lamp,s*10.8,t*7,'brk2lamp'); loose(lamp,s*10.8,t*25,'brk2lamp')
# north-west: gas station
box(-22,19,19,24,.05,'c9bda0'); floor_()
shop(-24,27,9,6,3.6,'e6e0d0',-1,'d84030','f4f4f4'); box(-20,11.48,10,.06,.14,'f4f4f4',4.24)
box(-20,15,10,7,.6,'e8782a',4.2); soft(.25)
for x in (-24,-16): box(x,15,.35,.35,4.2,'dddddd',s=True)
for x in (-22,-18): box(x,15,.7,1.2,1.5,'d84030',s=True); box(x,14.38,.45,.03,.36,'20262e',.95); box(x+.43,15,.07,.07,.9,'222226',.45)
# north-east: mart and parking
box(22,19,19,24,.05,'c9bda0'); floor_()
shop(22,24,13,8,4,'b8664a',-1,'2f7a5a','f4f4f4')
for i,c in enumerate(['e8c050','e8e8e8','c03030','3a7ab0']):
    box(14.2+i*3.6,12,.12,5,.01,'ffffff',.06)
# south-west: corner shop
box(-22,-19,19,24,.05,'c9bda0'); floor_()
shop(-20,-13,10,8,4,'7a4a6a',1,'d84070','f2d032')
for i,c in enumerate(['2f5f8a','a8442f','3f6f4a']): container(-28+i*3.4,-27,c)
box(-13,-22,2.6,1.6,1.4,'5f9a60',s=True)
# south-east: three houses
for x,y,c in ((18,-13,'b07a4a'),(28,-13,'a8503c'),(22,-25,'e8dfcc')):
    house(x,y,c,{'b07a4a':'4a5560','a8503c':'7c4638'}.get(c,'9a4a38'),{'b07a4a':'2f5f4a','a8503c':'33465a'}.get(c,'8a3a30'),'2f5f4a' if c=='e8dfcc' else '3a4a62')
    loose(fence,x,y-4.6,'brk1')
for p in [(-30,8),(-13,29),(30,28),(13,30),(30,7),(-30,-8),(-13,-30),(13,-21),(30,-24),(14,-30)]: loose(tree,*p,tag='brk3')
# small objects (x = east, y = north)
def cyl(x,y,r,h,c,z=0,s=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=r,depth=h,location=(x,y,z+h/2)); paint(c)
    if s: S.append(bpy.context.object)
def blob(x,y,z,r,c,sz=.8):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=(x,y,z)); bpy.context.object.scale=(1,1,sz); paint(c)
def cone(x,y):
    box(x,y,.6,.6,.07,'b4460f')
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=.25,depth=.95,location=(x,y,.54)); paint('ee6a1f')
    cyl(x,y,.15,.14,'f4f4f4',.38)
def bin_(x,y): cyl(x,y,.32,.9,'3f6b57'); cyl(x,y,.36,.1,'2c4a3c',.9)
def bag(x,y): blob(x,y,.3,.38,'2b2b30'); box(x,y,.12,.12,.14,'2b2b30',.55)
def carton(x,y,z=0): box(x,y,.8,.7,.6,'b9925a',z); box(x,y,.82,.14,.02,'8f6e3f',z+.6)
def barrel(x,y):
    cyl(x,y,.35,1,'c8702a'); cyl(x,y,.37,.07,'7d4318',.22); cyl(x,y,.37,.07,'7d4318',.7)
def crate(x,y): box(x,y,.9,.9,.8,'a8743c'); box(x,y,.94,.94,.1,'6e4a22',.35)
def barrier(x,y):
    box(x,y,1.6,.14,.28,'ee6a1f',.55)
    for d in (-.5,.5): box(x+d,y,.28,.16,.3,'f4f4f4',.54); box(x+d*1.3,y,.1,.45,.55,'55555c')
def cart(x,y):
    box(x,y,.6,.9,.04,'8b959e',.45)
    for d in (-.29,.29): box(x+d,y,.05,.9,.42,'aab4bd',.47)
    for d in (-.44,.44): box(x,y+d,.6,.05,.42,'aab4bd',.47)
    box(x,y-.5,.66,.08,.08,'d84030',.95)
    for a in (-.22,.22):
        for b in (-.35,.35): box(x+a,y+b,.08,.08,.45,'44444c')
def bench(x,y):
    k=1 if x>0 else -1
    box(x,y,.55,1.8,.1,'a0662e',.45); box(x+k*.25,y,.1,1.8,.5,'a0662e',.62)
    for d in (-.7,.7): box(x,y+d,.5,.12,.45,'3a3a40')
def hydrant(x,y):
    cyl(x,y,.18,.6,'d2342a'); cyl(x,y,.22,.1,'d2342a',.6); box(x,y,.52,.15,.15,'d2342a',.3)
def mailbox(x,y): box(x,y,.14,.14,.4,'333338'); box(x,y,.65,.55,.75,'2f62b8',.4); soft(.14)
def vending(x,y,c): box(x,y,1,.8,1.9,c,s=True); soft(.08); box(x-.12,y-.42,.62,.05,1,'bfe6f2',.7)
def sign(x,y): cyl(x,y,.06,2.2,'9aa0a8'); box(x,y,.8,.08,.8,'c8322c',2.1); box(x,y,.58,.11,.58,'f7f7f2',2.21)
def planter(x,y):
    box(x,y,1.6,.5,.35,'8a5a3a')
    for i,c in enumerate(['e8506a','f2d032','f4f4f4','c060d0','ee7a30']): blob(x-.6+i*.3,y,.45,.14,c,1)
for p in [(11.2,16),(11.2,-22),(-11.2,-16)]: loose(bench,*p,tag='brk1')
for p in [(10.1,22),(-10.1,9.5),(-13,4.6)]: loose(hydrant,*p,tag='brk2')
loose(mailbox,-11.2,20,'brk2'); vending(-29.2,23.5,'c8322c'); vending(29.4,19.6,'2f7fc1')
for p in [(11.2,29),(-11.2,-29),(29,4.8),(-29,-4.8)]: loose(sign,*p,tag='brk2sign')
for p in [(15.6,-9.2),(20.4,-9.2),(25.6,-9.2),(30.4,-9.2)]: loose(planter,*p,tag='brk1')
for p in [(-31,25),(-31,19),(-31,-13),(-31,-18),(13,-8),(31,-19),(16,-30),(27,-29),(31,23)]:
    blob(p[0],p[1],.35,.62,'55a447'); blob(p[0]+.6,p[1]+.3,.25,.4,'6fbd52')
for p in [(-3,22),(3.5,-24),(-18,1.5),(17,-1.5)]: cyl(p[0],p[1],.55,.02,'45414c',.02)
poles=[-29,-10,10,29]
for y in poles: cyl(-31.3,y,.15,7.4,'6e4a2e',s=True); box(-31.3,y,1.4,.14,.14,'6e4a2e',7)
for a,b in zip(poles,poles[1:]):
    for d in (-.55,.55): box(-31.3+d,(a+b)/2,.035,b-a,.035,'26262b',7.14)
for p in [(-13.5,10),(-13.5,12),(-13.5,14),(-26,9),(-24.8,9)]: loose(cone,*p)
for p in [(11.1,12),(-11.1,-24),(29,-4.8),(14,19.4)]: loose(bin_,*p)
for p in [(-12.3,-23.9),(-13.3,-24.3),(-12.6,-19.9)]: loose(bag,*p)
for p in [(-15.6,-21.4),(-16.5,-21.2),(-15.9,-19.9)]: loose(carton,*p)
loose(lambda x,y: carton(x,y,.62),-15.6,-21.4)
for p in [(-29.4,16),(-29.4,17),(-28.5,16.5)]: loose(barrel,*p)
for p in [(-17.4,-23.6),(-17.4,-25)]: loose(crate,*p)
for p in [(13.6,-6.9),(15.5,-6.9),(-14,7.1)]: loose(barrier,*p)
for p in [(29.4,13.5),(29.6,15.2),(14,13)]: loose(cart,*p)
def join(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    objs[0].name=name
def gpistol(x,y): box(0,-.14,.08,.38,.1,'2b2b30'); box(0,0,.07,.1,.18,'1c1c1f',-.18)
def gsmg(x,y): box(0,-.22,.1,.6,.13,'2b2b30'); box(0,0,.07,.1,.2,'1c1c1f',-.2); box(0,-.24,.06,.09,.28,'111114',-.28); box(0,.18,.06,.24,.1,'444449')
def gshot(x,y): box(0,-.45,.07,.9,.08,'3a3a40',.02); box(0,.18,.09,.4,.14,'7a4a2a',-.06); box(0,-.4,.11,.26,.09,'8a5a30',-.07)
def grocket(x,y): box(0,-.25,.22,1.2,.22,'4b5d3a'); box(0,-.93,.3,.18,.3,'b03a2e',-.04); box(0,0,.07,.1,.2,'1c1c1f',-.2)
for n,f in [('pistol',gpistol),('smg',gsmg),('shotgun',gshot),('rocket',grocket)]: loose(f,0,0,'gun-'+n)
for t,g in L: join(g,t)
keep=[g[0] for t,g in L]
rest=[o for o in bpy.context.scene.objects if o not in S and o not in keep and o not in F]
join(F,'floor-col')
join(S,'solid-col'); join(rest,'deco')
bpy.ops.export_scene.gltf(filepath='game/map.glb',export_apply=True)
