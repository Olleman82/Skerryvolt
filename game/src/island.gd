extends Node3D
const Course = preload("res://src/course.gd")
const Library=preload("res://src/library.gd")
const SOFT=preload("res://shaders/blob.gdshader")
var art=Library.new()
var coast=preload("res://src/coast.gd").new()
var world := Node3D.new()
var vault := Node3D.new()
var atmosphere=Environment.new()
var night=Environment.new()
var lighting=WorldEnvironment.new()
var sun=DirectionalLight3D.new()
var bounce=DirectionalLight3D.new()
var flag
var lens
var banks=[]
var ocean
var course
var cellar_coins=[]
var rng=RandomNumberGenerator.new()
var mcache={}
var camera:Camera3D
var cloud_banks=[]
var last_room=false
var mood:float=0.
var total=0.0
var hero
var coin_light
var lamps=[]
var gate_light
var movers={}
var shell_shadow
var entrances=[]
var fx
var sunset_lamps=[]
var first=Node3D.new()
var finish_area=Node3D.new()
var district
var zone:=""

func setup(parent,plan,cam):
    parent.add_child(self)
    rng.seed=57163
    camera=cam
    course=plan
    add_child(world)
    add_child(vault)
    vault.visible=false
    world.name="Overworld"
    vault.name="Treasury"
    environment()
    paths()
    coast.setup(self)
    scenery()
    var before_goal=world.get_child_count()
    goal()
    var after_goal=world.get_child_count()
    shoreline()
    underground()
    var originals=world.get_children()
    world.add_child(first)
    world.add_child(finish_area)
    for i in originals.size():
        var parent_node=finish_area if i>=before_goal and i<after_goal else first
        originals[i].reparent(parent_node,false)
    shell_shadow=shadow(world)
    hero=art.actor(world,"Hero")
    hero.visible=false
    fx=Node3D.new()
    add_child(fx)

func simple(color,glow=0.,rough=.52):
    if OS.has_feature("web"):
        return art.enamel({"ink":Color(color),"luminous":float(glow)},preload("res://shaders/trim.gdshader"))
    var key=hash([color,glow,rough])
    if not mcache.has(key):
        var m=StandardMaterial3D.new()
        m.albedo_color=Color(color)
        m.roughness=rough
        if glow>0:
            m.emission_enabled=true
            m.emission=m.albedo_color
            m.emission_energy_multiplier=glow
        mcache[key]=m
    return mcache[key]

func obj(parent,mesh,p,mat):
    var m=MeshInstance3D.new()
    m.mesh=mesh
    if mat!=null:m.material_override=mat
    m.position=p
    parent.add_child(m)
    return m

func box(parent,p:Vector3,size,color,glow=0.):
    var mesh=BoxMesh.new()
    mesh.size=size
    return obj(parent,mesh,p,simple(color,glow))

func cylinder(parent,p:Vector3,h,r,color,glow=0.,t=-1.,sides=32):
    var mesh=CylinderMesh.new()
    mesh.height=h
    mesh.radial_segments=sides
    mesh.top_radius=t if t>=0. else r
    mesh.bottom_radius=r
    return obj(parent,mesh,p,simple(color,glow,.32))

func ball(parent,p:Vector3,r,color,glow=0.,sides=20):
    var mesh=SphereMesh.new()
    mesh.radial_segments=sides
    mesh.rings=sides/2
    mesh.radius=r
    mesh.height=r*2
    return obj(parent,mesh,p,simple(color,glow,.31))

func lamp(parent,p,color,energy,r):
    var l=OmniLight3D.new()
    parent.add_child(l)
    l.position=p
    l.light_color=Color(color)
    l.light_energy=energy
    l.omni_range=r
    l.omni_attenuation=1.41
    l.light_specular=.28
    return l

func shadow(parent):
    var mesh=PlaneMesh.new()
    mesh.size=Vector2(1,1)
    var m=obj(parent,mesh,Vector3.ZERO,art.enamel({},SOFT))
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return m

func environment():
    add_child(lighting)
    lighting.environment=atmosphere
    var e=atmosphere
    e.background_mode=Environment.BG_SKY
    e.sky=Sky.new()
    e.sky.sky_material=art.enamel({"grain":art.GRAIN,"sun":Vector3(1.,.823,-.71)},preload("res://shaders/day.gdshader"))
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("c4d2ff")
    e.ambient_light_energy=.34
    e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    e.tonemap_mode=Environment.TONE_MAPPER_ACES
    e.tonemap_exposure=.81
    e.tonemap_white=4.36
    e.adjustment_enabled=true
    e.adjustment_saturation=1.17
    e.adjustment_contrast=1.077
    e.fog_enabled=true
    e.fog_light_color=Color("68baff")
    e.fog_light_energy=1.04
    e.fog_density=.014
    e.fog_sky_affect=.07
    e.fog_aerial_perspective=.17
    e.fog_sun_scatter=.13
    e.fog_mode=Environment.FOG_MODE_DEPTH
    e.fog_depth_begin=7.8
    e.fog_depth_end=101
    e.fog_depth_curve=1.24
    e.fog_density=.91
    e.ssao_enabled=true
    e.ssao_radius=.93
    e.ssao_intensity=2.2
    e.ssao_power=1.58
    e.ssao_detail=.72
    e.ssao_light_affect=.42
    e.ssao_sharpness=.865
    e.glow_enabled=true
    e.glow_intensity=.41
    e.glow_strength=.9
    e.glow_bloom=.013
    e.glow_hdr_threshold=1.16
    e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    e=night
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color("040925")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("8caeef")
    e.ambient_light_energy=.38
    e.tonemap_mode=Environment.TONE_MAPPER_ACES
    e.tonemap_white=5.8
    e.glow_enabled=true
    e.glow_intensity=.76
    e.glow_bloom=.15
    e.glow_hdr_threshold=.91
    e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    e.ssao_enabled=true
    e.ssao_radius=.89
    e.ssao_intensity=2.38
    e.ssao_power=1.56
    e.ssao_light_affect=.56
    e.fog_enabled=true
    e.fog_light_color=Color("2443a7")
    e.fog_density=.0141
    e.adjustment_enabled=true
    e.adjustment_saturation=1.14
    add_child(sun)
    sun.light_color=Color("ffedce")
    sun.light_energy=1.97
    sun.light_angular_distance=1.72
    sun.look_at(Vector3(-1.,-.823,.71))
    sun.shadow_enabled=true
    sun.directional_shadow_max_distance=36
    sun.directional_shadow_blend_splits=true
    sun.directional_shadow_split_1=.086
    sun.directional_shadow_split_2=.218
    sun.directional_shadow_split_3=.46
    sun.shadow_bias=.046
    sun.shadow_normal_bias=.85
    sun.shadow_opacity=.93
    add_child(bounce)
    bounce.look_at(Vector3(.61,-.32,-1.))
    bounce.light_energy=.68
    bounce.light_color=Color("fff7f1")
    bounce.light_specular=.49
    var sheet=PlaneMesh.new()
    sheet.size=Vector2(235,386)
    sheet.subdivide_depth=155
    sheet.subdivide_width=85
    ocean=obj(world,sheet,Vector3(0,-3.55,-98),art.enamel({"grain":art.GRAIN},preload("res://shaders/ocean.gdshader")))
    ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func paths():
    for segment in Course.LAND:
        for index in range(segment[0],segment[1]):
            var z=-index-.5
            for lane in range(-1,2):
                art.place("Tile"+str(rng.randi_range(0,3)),Vector3(lane,0,z),rng.randi_range(0,3)*PI*.5)
            art.place("Rock",Vector3(0,-.4,z),0,Vector3(3.92,1.43,1))
            art.place("Rock",Vector3(0,-1.81,z),0,Vector3(3.88,2.4,1))
            for side in [-1,1]:
                art.place("Lawn",Vector3(1.804*side,.058,z),0,Vector3(.68,1,1))
                if course.trails.solid(Vector3(2.42*side,0.,z),.12):continue
                if rng.randf()<.72:
                    art.place("Ivy",Vector3(side*2.03,-.034,z),PI if side<0 else 0)
                for k in 6:
                    art.place("Grass"+str(k%3),Vector3(side*rng.randf_range(1.612,2.03),-.021,z+rng.randf_range(-.5,.5)),rng.randf()*TAU,Vector3.ONE*rng.randf_range(.67,1.22))
                if rng.randf()<.38:
                    var n=rng.randi_range(1,3)
                    for k in n:
                        art.place("Daisy"+str(rng.randi_range(0,3)),Vector3(side*rng.randf_range(1.72,2.036),-.02,z+k*.17-.15),rng.randf_range(-1.3,1.3),Vector3.ONE*rng.randf_range(.52,1.14))
            if index%15==0:art.flush(world)
        art.flush(world)
    var wings=RandomNumberGenerator.new()
    wings.seed=4245
    for pair in [[1,6],[-1,11],[1,17],[-1,28],[1,43],[1,50],[-1,62],[-1,75],[1,83],[-1,96],[1,110],[-1,131],[1,142],[-1,161],[1,171],[-1,178],[1,194]]:
        for i in wings.randi_range(1,3):
            var home=Vector3(pair[0]*wings.randf_range(1.78,2.24),wings.randf_range(.017,.331),-pair[1]-i*.78)
            art.place("Flutter"+str(wings.randi_range(0,2)),home,.0,Vector3.ONE*wings.randf_range(.61,.96))
        if pair[1] in [28,62,110,161]:art.flush(world)
    art.flush(world)
    for o in course.fixed:
        if o.kind=="Dock":
            art.instance(world,"Dock"+str(int(o.top)),o.p,0,Vector3(Course.PIPE_R,1,Course.PIPE_R))
            var shade=cylinder(world,o.p+Vector3.UP*(o.top-1.46),.055,1.19,"02101b")
            var disk=PlaneMesh.new()
            disk.size=Vector2(2.42,2.42)
            shade.mesh=disk
            shade.material_override=art.enamel({"entrance":absf(o.p.z+Course.ENTRANCE)<.1},preload("res://shaders/depth.gdshader"))
            shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            entrances.append(shade)
        else:
            for i in int(o.top):
                for lane in [-1.5,-.5,.5,1.5]:
                    art.place("Step",o.p+Vector3(lane,i+.5,0))
    art.flush(world)
    for b in course.blocks:
        b.node=preload("res://src/capacitor.gd").new()
        b.node.mount(self,world,b)
    for s in [72.3,145.5,160.8]:
        art.instance(world,"Sign",Vector3(-1.85,0,-s),1.136,Vector3.ONE*.99)
    for s in [2,3,4,5,6,7,32,33,34,60,61,62,82,83,84,110,111,112,113,145,146,147,192,193,194,195,196,197,200,201,202]:
        var side=1 if (s>25 and s<70) or (s>131 and s<160) else -1
        if course.trails.solid(Vector3(2.26*side,0.,-s-.5),.26):continue
        art.place("Fence",Vector3(2.045*side,0,-s-.5),-side*PI/2)
    art.flush(world)

func scenery():
    var rocks=art.enamel({"grain":art.GRAIN},preload("res://shaders/cliffs.gdshader"))
    var beds=RandomNumberGenerator.new()
    beds.seed=9071
    # A succession of inhabited islands unfolds down either side of the track.
    for side in [-1,1]:
        var s=-17.0
        while s<239:
            var x=side*rng.randf_range(7.5,14.7)
            var k=rng.randf_range(3.4,6.6)
            var radius=minf(k,absf(x)-3.4)
            if course.trails.avoid(Vector2(x,s),radius):
                s+=rng.randf_range(8.65,14.45)
                continue
            var island=Vector3(x,-1.23,-s)
            var cliff=cylinder(world,island+Vector3.DOWN*1.72,3.91,radius*.861,"a04c2c",0,radius*.902,32)
            cliff.material_override=rocks
            banks.append(Vector3(x,radius*.874,-s))
            var lawn=ball(world,island+Vector3.UP*.18,radius,"6fc12c",0,36)
            lawn.material_override=simple("65bf27",0,.89)
            lawn.scale.y=.216
            var y=-1.05+radius*.216
            for h in range(2):
                var a=beds.randf_range(-1.,1.)+h*.48
                var variant=beds.randi_range(0,3)
                for j in beds.randi_range(4,9):
                    var q=a+.092*j
                    var u=beds.randf_range(.57,.81)
                    var growth=Vector3(x-side*cos(q)*radius*u,-1.066+radius*.216*sqrt(1.-u*u),-s+sin(q)*radius*u)
                    art.place("Daisy"+str(variant if j%4 else 0),growth,beds.randf_range(-1.3,1.3),Vector3.ONE*beds.randf_range(.75,1.43))
            for j in range(2+rng.randi_range(0,3)):
                var pos=Vector3(x+side*rng.randf_range(-radius*.57,.56),y-.113,-s+rng.randf_range(-k*.53,k*.53))
                var sc=rng.randf_range(.51,.94)
                var item=("Topiary" if j==0 else "Bush")+str(rng.randi_range(0,1))
                art.place(item,pos,rng.randf()*TAU,Vector3.ONE*sc)
            if rng.randf()<.47:
                var height=rng.randf_range(3.0,9.3)
                art.place("Hill"+str(rng.randi_range(0,2)),Vector3(x+side*k*.23,y-.531,-s),-side*rng.randf_range(.38,1.52),Vector3(radius*.54,maxf(4.5,height),radius*.54))
            elif rng.randf()<.58:
                art.place("Dock3",Vector3(x+side*2.,y-.2,-s),0,Vector3.ONE*rng.randf_range(.84,1.28))
            s+=rng.randf_range(8.65,14.45)
        for layer in [0,1]:
            for j in range(-2,20):
                var p=Vector3(rng.randf_range(17,31)*side*(1+layer),-5.3,-13.28*j+rng.randf_range(-6.,6.))
                var k=rng.randf_range(4.8,11.)
                var height=rng.randf_range(9.,22.)+layer*8.
                if course.trails.avoid(Vector2(p.x,-p.z),k):p.x=side*maxf(absf(p.x),24.12+k)
                art.place("Hill"+str(rng.randi_range(0,2)),p,PI if layer or j%3!=0 else -side*rng.randf_range(.28,1.36),Vector3(k*.88,height,k*.88))
        art.flush(world)
    for i in range(-1,22):
        var p=Vector3(rng.randf_range(-47,47),rng.randf_range(12.4,27.),-13.4*i)
        var big=art.instance(world,"Cloud"+str(i%3 if i>=0 else 1),p,rng.randf_range(-.22,.22),Vector3.ONE*rng.randf_range(1.64,3.33))
        big.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        cloud_banks.append([big,p.x])
        for j in 2:
            var k=rng.randf_range(1.2,3.4)
            art.place("Cloud"+str(rng.randi_range(0,2)),p+Vector3(rng.randf_range(-60,60),rng.randf_range(0,12),rng.randf_range(-14,14)),rng.randf_range(-.64,.64),Vector3(k,k*.87,k))
    art.flush(world)
    # End caps keep the landscape continuous when looking back.
    for z in [25.,-237.]:
        for x in [-12,0,14]:
            art.place("Hill1",Vector3(x,-5,z),0,Vector3(9,12+rng.randf()*8,8))
    art.flush(world)

func shoreline():
    # Bake the distance to the banks once. One texture lookup per fragment
    # keeps shore foam aligned with each round island and both sides of a gap.
    const N=5
    var dist=Image.create(64*N,272*N,false,Image.FORMAT_L8)
    dist.fill(Color.WHITE)
    for bank in banks:
        var r=bank.y
        var center=Vector2(bank.x+32,bank.z+240)*N
        var width=(r+3.)*N+1
        for iz in range(maxi(0,floori(center.y-width)),mini(272*N,ceili(center.y+width))):
            for ix in range(maxi(0,floori(center.x-width)),mini(64*N,ceili(center.x+width))):
                var d=(Vector2(ix+.5,iz+.5).distance_to(center)/N-r)/3.
                if d<dist.get_pixel(ix,iz).r:dist.set_pixel(ix,iz,Color(maxf(.0,d),0,0))
    for segment in Course.LAND+[[198,209]]:
        var edge=4.72 if segment[0]==198 else 1.94
        for iz in range((240-segment[1]-3)*N,(240-segment[0]+3)*N):
            var z=240.-(iz+.5)/N
            for ix in range(24*N,40*N):
                var away=maxf(0.,absf((ix+.5)/N-32.)-edge)
                var beyond=maxf(.0,maxf(segment[0]-z,z-segment[1]))
                var d=Vector2(away,beyond).length()/3.
                if d<dist.get_pixel(ix,iz).r:dist.set_pixel(ix,iz,Color(d,0,0))
    ocean.material_override.set_shader_parameter("shore",ImageTexture.create_from_image(dist))

func goal():
    var foot=Vector3(0,0,-Course.END)
    # A powered gantry receives the player at any jump height.
    for side in [-1,1]:
        var leg=foot+Vector3(side*2.59,0,0)
        box(world,leg+Vector3.UP*5.77,Vector3(.51,11.54,.65),"163655")
        box(world,leg+Vector3(0,5.75,.342),Vector3(.165,10.75,.078),"43fcea",1.17)
        for i in 5:
            box(world,leg+Vector3(0,1.14+i*2.,0),Vector3(.72,.24,.81),"ffa728")
    box(world,foot+Vector3.UP*11.24,Vector3(5.74,.56,.67),"113355")
    flag=art.instance(world,"Medallion",foot+Vector3.UP*10.664,0.,Vector3.ONE*1.41)
    var home=Vector3(0,0,-Course.STATION)
    art.instance(world,"Station",home)
    for side in [-1,1]:
        sunset_lamps.append(lamp(world,home+Vector3(side*3.1,2.4,3.22),"ff672f",.0,5.15))
    sunset_lamps.append(lamp(world,home+Vector3(.34,6.45,2.49),"ffbb45",.0,5.89))
    lens=art.instance(world,"Medallion",home+Vector3.UP*9.42,0.,Vector3.ONE*1.66)
    for s in [-1,1]:
        var island=Vector3(3.22*s,-.194,-203.64)
        box(world,island+Vector3.DOWN*1.826,Vector3(3.,3.83,11.),"a9421a")
        box(world,island,Vector3(3.,.367,11.),"78cc29")
        for i in 12:
            art.place("Bush0",island+Vector3(s*rng.randf_range(.09,1.41),.15,rng.randf_range(-4.5,4.46)),i*.54,Vector3.ONE*rng.randf_range(.512,.974))
        var p=home+Vector3(1.38*s,1.597,1.916)
        cylinder(world,p+Vector3.DOWN*.234,.287,.058,"5a2c29")
        cylinder(world,p,.37,.11,"ff9922",2.4)
        cylinder(world,p+Vector3.UP*.24,.15,.166,"642a21",0.,.047)
        lamp(world,p+Vector3.BACK*.14,"ffb140",2.1,2.5)
    art.flush(world)
    gate_light=lamp(world,home+Vector3(0,.64,2.),"ff9c28",.0,4)

func underground():
    # A blue brick cistern, warm on the coin axis, dark over the water.
    for i in range(16):
        for lane in range(-3,4):
            art.place("Slate",Vector3(lane,0,-i-.5))
        for side in [-1,1]:
            for h in range(12):
                art.place("Slate",Vector3(side*3.96,h*1.06+1.,-i-.5),0,Vector3(1,2.12,1))
    art.flush(vault)
    for row in range(20):
        for i in range(9):
            art.place("Slate",Vector3(i-4+.5*(row%2),row*.5+.5,-.32))
    for j in range(6):
        for k in range(8):
            art.place("Slate",Vector3(k-3.5+(j%2)*.38,.49*j+.494,-4.24),0,Vector3(1,1,1.08))
    for j in range(2):
        for k in range(8):
            art.place("Slate",Vector3(k-3.5+(j%2)*.38,10.48+.49*j,-4.24))
    art.flush(vault)
    for h in [3.,11.]:
        for i in range(4,11):
            for lane in range(-3,4):
                art.place("Slate",Vector3(lane,h,-i-.5))
        box(vault,Vector3(0,h-1.534 if h<6 else 10.501,-7.612),Vector3(7,2.969 if h<6 else .995,6.78),"134980")
    art.flush(vault)
    box(vault,Vector3(0,11.961,-7.91),Vector3(9,.68,18),"173164")
    for z in range(2,16,2):
        box(vault,Vector3(0,11.34,-z),Vector3(7.7,.62,.34),"154374")
    for s in [1.01,4.1,7.53,10.81,14.52]:
        for side in [-1,1]:
            var x=side*3.264
            var p=Vector3(x,0,-s)
            cylinder(vault,p+Vector3.UP*5.6,11.3,.299,"19689b",0,.283,12)
            for y in [0.27,2.54,3.,8.84,10.,11.1]:
                cylinder(vault,p+Vector3.UP*y,.173,.35,"369dbb",0,.354,12)
            if s==7.53 or s==1.01:
                for h in [1.57,6.118]:
                    var q=p+Vector3(-side*.374,h,0)
                    cylinder(vault,q+Vector3.UP*.145,.417,.093,"6ff8ff",4.)
                    cylinder(vault,q+Vector3.DOWN*.112,.127,.148,"204a5a")
                    cylinder(vault,q+Vector3.UP*.374,.067,.135,"2c6571")
                    lamps.append(lamp(vault,q+Vector3(-side*.17,.1,0),"39deff",3.1,4.38))
    for i in range(0,3):
        var p=Vector3(0,3.94+2.113*i,-7.51)
        lamp(vault,p,"ffb644",2.8,4.35)
    art.instance(vault,"DockShaft",Vector3(0,.417,-15),0,Vector3(1.62,1.24,1.62))
    var gate=art.instance(vault,"Dock3",Vector3(0,1.19,-15.937),0,Vector3(1.237,1,1.237))
    gate.rotation.x=PI/2
    for k in 2:
        for side in [-1,1]:
            var marker=box(vault,Vector3(.171*side,3.073+.363*k,-13.636),Vector3(.482,.092,.057),"b3ff7e",.835)
            marker.rotation.z=side*.593
    box(vault,Vector3(0,5,-16.3),Vector3(8,12,.592),"112c51")
    lamp(vault,Vector3(0,2.65,-11.8),"adff8a",2.48,5.85)
    for c in course.underground_coins:
        var coin=art.instance(vault,"Coin",c.p,0,Vector3(.84,1.07,.965))
        cellar_coins.append(coin)
    coin_light=lamp(vault,Vector3(0,3,-4),"ffe8b3",1.56,4.66)


func set_quality(tier):
    var port=get_viewport()
    if district!=null:
        for env in district.environments.values():
            env.ssao_enabled=tier>=1 and RenderingServer.get_current_rendering_method()!="gl_compatibility"
    if RenderingServer.get_current_rendering_method()=="gl_compatibility":
        port.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
        port.msaa_3d=Viewport.MSAA_2X if tier==2 else Viewport.MSAA_DISABLED
        port.scaling_3d_scale=[.72,1.,1.][tier]
        for env in [atmosphere,night]:
            env.ssao_enabled=false
            env.glow_enabled=false
            env.adjustment_saturation=1.029
            env.adjustment_contrast=1.008
            env.ambient_light_energy=.48
        sun.light_energy=1.16
        bounce.light_energy=.39
        sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
        sun.directional_shadow_split_1=.29
        sun.directional_shadow_max_distance=[14.,24.,32.][tier]
        sun.shadow_enabled=tier>0
        sun.shadow_opacity=.82
        sun.light_angular_distance=0.
        RenderingServer.directional_shadow_atlas_set_size([1024,2048,2048][tier],true)
        return
    port.msaa_3d=Viewport.MSAA_2X if tier==2 else Viewport.MSAA_DISABLED
    port.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if tier<2 else Viewport.SCREEN_SPACE_AA_DISABLED
    port.scaling_3d_scale=[.72,1.,1.][tier]
    atmosphere.ssao_enabled=tier>=1
    night.ssao_enabled=tier>=1
    atmosphere.ssil_enabled=tier==2
    atmosphere.ssil_intensity=.54
    atmosphere.ssil_radius=1.27
    sun.directional_shadow_max_distance=[24.,35.,44.][tier]
    sun.light_angular_distance=[.0,1.54,1.87][tier]
    RenderingServer.directional_shadow_atlas_set_size([2048,4096,4096][tier],true)

func _blob(blob,p,diameter,inside=false):
    var y=course.floor_below(p,inside,.006)
    blob.visible=y> -5. and p.y-y<9.0
    if blob.visible:
        blob.position=Vector3(p.x,y+.014,p.z)
        blob.scale=Vector3.ONE*(diameter+minf(4,maxf(0,p.y-y))*.146)

func flush_actors():
    for key in movers:
        for m in movers[key]:m.queue_free()
    movers.clear()

func show_actor(b):
    if not movers.has(b):
        var n
        if b.kind=="Fire":
            n=ball(world,Vector3.ZERO,.164,"ff8314",3.1)
            lamp(n,Vector3.ZERO,"ff6706",1.14,2.52)
            var spark=ball(n,Vector3(.0,.018,.016),.132,"fffcc1",4.1)
            spark.scale=Vector3(1.,1.,1.33)
        elif b.kind in ["Vent","Glider","Ember"]:
            n=district.creature(world,b.kind)
        else:
            n=art.actor(world,b.kind)
            if b.kind in ["Surge","Pulse","Spare","Shield"]:
                var l=lamp(n,Vector3.UP*.71,"ffa21e" if b.kind!="Spare" else "96fc41",.89,2.51)
                l.light_specular=.0
        b.node=n
        b.blob=shadow(world)
        movers[b]=[n,b.blob]
    if b.kind in ["Rotor","Cycler"] and (b.node.has_node("head")!=(b.kind=="Cycler") or b.node.has_node("wing1")):
        b.node.queue_free()
        b.node=art.actor(world,b.kind)
        movers[b][0]=b.node
    return b.node

func update_actors(sim,dt,alpha,showcase):
    var all=sim.foes+sim.drops+sim.shots+sim.embers
    for b in movers.keys():
        if b.gone or (b.kind=="Fire" and not b in sim.shots) or (b.kind=="Ember" and not b in sim.embers):
            for m in movers[b]:m.queue_free()
            movers.erase(b)
    if sim.underground:return
    var p=sim.player.p
    for b in all:
        if b.gone:continue
        if absf(camera.position.z-b.p.z)>32. and not movers.has(b):
            continue
        var n=show_actor(b)
        n.visible=absf(camera.position.z-b.p.z)<32.
        if not n.visible:
            b.blob.visible=false
            continue
        var f=b.phase
        var at=b.prev.lerp(b.p,alpha) if b.delay<=0 and b.dead<=0 else b.p
        if showcase:
            f+=total*3.
        n.position=at
        var roll=.0
        var pitch=.0
        var target=.0
        if b.dead>0:
            b.blob.visible=false
            if b.flip:
                n.rotation.x+=dt*14
                n.rotation.z+=dt*5
            else:
                var k=pow(b.dead/.33,4.)
                n.scale=Vector3(1.37-.37*k,.06+.94*k,1.1-.1*k)
            continue
        var sz=1.2
        match b.kind:
            "Vent","Glider","Ember":
                district.animate_creature(b,n,at)
                _blob(b.blob,at,.92)
                if b.kind=="Vent":b.blob.visible=false
                continue
            "Pincer","Cycler":
                var walking=b.grounded or showcase or not b.active
                var stride=sin(f)*(.84 if walking else .12)
                var lift=absf(stride)
                n.position.y+=lift*.032
                n.get_node("head").position.y=lift*.037
                roll=stride*.097
                pitch=.035*cos(2*f)
                if b.v.z<0:
                    target=PI
                if b.p.distance_to(p)<5.35 and not showcase:
                    target+=clampf(wrapf(atan2(p.x-at.x,p.z-at.z)-target,-PI,PI),-.42,.42)
                if showcase:target=-.366
                for s in [-1,1]:
                    var shoe=n.get_node("foot"+str(s))
                    shoe.position.y=maxf(.0,s*stride*.147)-.02
                    shoe.position.z=.071+cos(f)*.138*s
                    shoe.rotation.x=.24*stride*s
            "Rotor":
                target=b.facing+dt*b.v.z*1.67
                roll=.074*sin(total*35) if b.age>7.5 and absf(b.v.z)<.1 else 0.
            "Fire":
                target=total*5
                sz=.42
            _:
                sz=.96
                target=atan2(camera.position.x-at.x,camera.position.z-at.z)
                pitch=sin(b.age*5.7)*.055
                if b.kind in ["Surge","Pulse"]:
                    n.position.y+=.083+.083*sin(b.age*5)
                    roll=.163*sin(b.age*4.29)
                    if b.kind=="Surge":
                        target=b.age*5.84
                else:
                    roll=sin(9*b.age)*.074
                if b.delay>0:
                    n.scale=Vector3.ONE*lerpf(.74,1.,smoothstep(.0,.63,.63-b.delay))
        b.facing=lerp_angle(b.facing,target,1.-exp(-dt*12.)) if b.kind in ["Pincer","Cycler"] else target
        n.rotation=Vector3(pitch,b.facing,roll)
        _blob(b.blob,at,sz)

func dress(flame):
    for part in hero.get_children():
        if part is MeshInstance3D:
            var id=String(part.mesh.resource_name)
            if not art.paint.has(id):id="Hero"
            part.material_override=art.paint[("FireSuit" if part.name=="head" else "FlameHero") if flame else id]

func pose(p,yaw,run,jump,hang,model_scale=1.):
    hero.position=p
    hero.rotation=Vector3(-.085*absf(run),yaw,0)
    hero.scale=Vector3.ONE*model_scale
    var head=hero.get_node("head")
    head.rotation.x=-.041*absf(run)
    head.rotation.y=.183*hang
    head.position.y=.018*absf(run)
    for i in [-1,1]:
        var leg=hero.get_node("foot"+str(i))
        var arm=hero.get_node("arm"+str(i))
        leg.rotation.x=i*(.78*run+.561*jump+.348*hang)
        arm.rotation.x=-i*run*.97-(2.56 if i==1 else -.56)*jump-(2.21 if i==1 else 1.21)*hang
        arm.rotation.z=i*(.286+.18*absf(run)+.166*jump-.29*hang)

func animate_goal(sim):
    var t=sim.phase if sim.status=="goal" else 10.
    var size=.635 if sim.state==0 else .972
    var leap=sin(PI*smoothstep(.15,1.18,t))
    var jogging=sin(t*16.5)*smoothstep(1.05,1.32,t)
    var pos=sim.player.p
    pos.y+=absf(jogging)*.055
    hero.visible=t<4.196
    shell_shadow.visible=hero.visible
    if hero.visible:
        dress(sim.state==2)
        pose(pos,PI+TAU*smoothstep(.08,1.12,t),jogging,leap,0.,size)
        _blob(shell_shadow,pos,1.15*size)
    flag.rotation.y=t*4.3
    flag.position.y=lerpf(10.664,13.2,smoothstep(.1,1.9,t))
    lens.visible=t>4.22
    lens.position.y=lerpf(7.315,9.42,smoothstep(4.16,5.62,t))
    gate_light.light_energy=3.36*smoothstep(4.01,4.53,t)
    flag.visible=true

func evening(value):
    if mood==value:return
    mood=value
    atmosphere.sky.sky_material.set_shader_parameter("evening",value)
    sun.light_color=Color("ffedce").lerp(Color("ff987a"),value)
    var compat=RenderingServer.get_current_rendering_method()=="gl_compatibility"
    sun.light_energy=lerpf(1.16 if compat else 1.97,.436,value)
    bounce.light_color=Color("fff7f1").lerp(Color("91a2ff"),value)
    bounce.light_energy=lerpf(.39 if compat else .68,.291,value)
    atmosphere.ambient_light_color=Color("c4d2ff").lerp(Color("967ad7"),value)
    atmosphere.fog_light_color=Color("68baff").lerp(Color("a955aa"),value)
    atmosphere.fog_density=.91+.075*value
    atmosphere.glow_intensity=.41+.317*value
    for light in sunset_lamps:
        light.light_energy=2.47*value

func show_course(plan):
    flush_actors()
    if district!=null:
        district.visible=false
        district.queue_free()
        district=null
    course=plan
    first.visible=plan.stage==1
    finish_area.visible=plan.stage!=4
    zone=""
    if plan.stage>1:
        district=preload("res://src/district.gd").new()
        world.add_child(district)
        district.setup(self,plan)

func sync(sim,dt,alpha,showcase=false):
    total+=dt
    if course!=sim.course:show_course(sim.course)
    var next="vault" if sim.underground else ("day" if sim.stage==1 else district.region(sim))
    if next!=zone:
        zone=next
        world.visible=not sim.underground
        sun.visible=zone=="day"
        bounce.visible=sun.visible
        vault.visible=not world.visible
        lighting.environment=night if sim.underground else (atmosphere if zone=="day" else district.environments[zone])
        last_room=sim.underground
        finish_area.visible=sim.stage!=4 and zone=="day"
        if district!=null:district.activate(zone)
    for shade in entrances:
        shade.visible=sim.status!="emerge" or sim.phase>.67
    for b in course.blocks:
        var n=b.node
        n.visible=not b.hidden and not b.gone and absf(camera.position.z-b.p.z)<75
        if not n.visible:continue
        n.animate(b,sim.world_time)
    update_actors(sim,dt,alpha,showcase)
    if sim.underground:
        coin_light.position=sim.player.p+Vector3.UP*.44
        for i in lamps.size():
            lamps[i].light_energy=3.11+.095*sin(total*7.53+i)
        for i in cellar_coins.size():
            cellar_coins[i].visible=not course.underground_coins[i].taken
            cellar_coins[i].position=course.underground_coins[i].p
            cellar_coins[i].rotation.y=total*2.886+i*.317
            cellar_coins[i].position.y=course.underground_coins[i].p.y+sin(total*3.16+i*.548)*.068
    elif sim.stage==1:
        coast.sync(total,camera.position)
        for c in cloud_banks:
            c[0].position.x=c[1]+6.*sin(total*.036+c[1])
    else:
        district.update(sim,total,alpha)
    var dusk=1. if sim.status=="won" else (smoothstep(1.86,5.15,sim.phase) if sim.status=="goal" else .0)
    evening(snappedf(maxf(.24 if sim.stage==3 else .0,dusk),1./84.))
    if sim.stage==4 and sim.status in ["goal","won"]:
        district.procession(sim)
    elif sim.stage==2 and sim.status=="won" and sim.flag_bonus==0:
        hero.visible=false
        shell_shadow.visible=false
    elif sim.status in ["goal","won"]:
        animate_goal(sim)
    elif not showcase:
        hero.visible=false
        flag.visible=true
        flag.position.y=10.664
        lens.visible=false
        gate_light.light_energy=0.
        shell_shadow.visible=not sim.player.grounded and sim.status=="play"
        if shell_shadow.visible:
            _blob(shell_shadow,sim.player.p,.841,sim.underground)
