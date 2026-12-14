extends Node3D
# A scene lives only for the current stage. Lighting and the distant scenery
# change at the mouth of a pipe, without replacing the camera or the controls.
const STONE=preload("res://shaders/coursestone.gdshader")
const CURRENT=preload("res://shaders/current.gdshader")
const ENAMEL=preload("res://shaders/enamel.gdshader")
const MOTES=preload("res://shaders/motes.gdshader")
var host
var art
var plan
var rng=RandomNumberGenerator.new()
var environments={}
var roots={}
var root
var shapes={}
var batches={}
var discs=[]
var trims=[]
var tokens=[]
var rotor_nodes=[]
var floats=[]
var wheels=[]
var torches=[]
var boss
var hero_pad
var lever_sign
var ending_light
var gate_disc
var switch_handle
var clock=.0
var beams=[]
var sky_orbs=[]
var lamps=[]
var active_zone=""
var static_material
var pearl
var pearl_glints=[]
var shoal=[]

func group(parent,p=Vector3.ZERO):
    var n=Node3D.new()
    parent.add_child(n)
    n.position=p
    return n

func setup(isle,course):
    host=isle
    art=isle.art
    plan=course
    rng.seed=81337+course.stage
    static_material=art.enamel({"grain":art.GRAIN},ENAMEL)
    shapes.cube=BoxMesh.new()
    for sides in [6,10,16]:
        var rod=CylinderMesh.new()
        rod.height=1.
        rod.top_radius=.5
        rod.bottom_radius=.5
        rod.radial_segments=sides
        shapes["rod"+str(sides)]=rod
        var gem=rod.duplicate()
        gem.top_radius=.0
        shapes["tip"+str(sides)]=gem
        var orb=SphereMesh.new()
        orb.radius=.5
        orb.height=1.
        orb.radial_segments=sides
        orb.rings=sides/2
        shapes["orb"+str(sides)]=orb
    for name_key in ["day","works","water","keep"]:
        roots[name_key]=group(self)
        roots[name_key].name=name_key
    if plan.stage==2:
        cavern("works","101332","799dff","2c3aaa",.021,.76)
        cavern("water","045793","72eeff","038bc4",.051,.91)
        root=roots.works
        mine()
        commit()
        root=roots.water
        grotto()
        commit()
        root=roots.day
        coastline()
    elif plan.stage==3:
        root=roots.day
        orchard()
    else:
        cavern("keep","290e28","c4a4ca","85253b",.019,.69)
        root=roots.keep
        fortress()
    commit()
    for o in plan.fixed:
        root=roots[place(o.p)]
        build_piece(o)
    for b in plan.blocks:
        root=roots[place(b.p)]
        b.node=preload("res://src/capacitor.gd").new()
        b.node.mount(host,root,b)
    for token in plan.gold+plan.rings:
        root=roots[place(token.p)]
        var rare=token in plan.rings
        var coin=art.instance(root,"Medallion" if rare else "Coin",token.p)
        coin.scale=Vector3.ONE*(1.12 if rare else .86)
        tokens.append([token,coin,rare])
        if rare:glow(token.p,"ffd22b",1.14,3.28)
    for key in roots:
        root=roots[key]
        commit()
    activate(place(Vector3.ZERO))

func place(p):
    if plan.stage==2:
        if -p.z>222.:return "water"
        if -p.z<173.41:return "works"
    if plan.stage==4:return "keep"
    return "day"

func region(sim):
    if plan.stage==2 and sim.course.underwater:return "water"
    if plan.stage==2 and sim.destination.z== -175.:return "day"
    return place(sim.player.p)

func activate(which):
    active_zone=which
    for key in roots:roots[key].visible=key==which

func cavern(id,background,tint,fog,density,energy):
    var env=host.night.duplicate()
    env.background_color=Color(background)
    env.ambient_light_color=Color(tint)
    env.ambient_light_energy=energy
    env.fog_light_color=Color(fog)
    env.fog_density=density
    env.fog_light_energy=.79
    env.glow_intensity=.61
    env.glow_bloom=.042
    env.glow_hdr_threshold=1.18
    env.adjustment_saturation=1.07
    environments[id]=env
    var key=DirectionalLight3D.new()
    roots[id].add_child(key)
    key.light_color=Color("ffb486" if id=="keep" else "a4deff")
    key.light_energy=.94 if id=="keep" else 1.12
    key.rotation_degrees=Vector3(-52,33,0)

# Props use a vertex-tinted MultiMesh per shape and section of track. In the
# orchard alone this avoids thousands of small individual draw submissions.
func decorate(shape,p,size,hex,energy=.0,rot=Vector3.ZERO):
    var cell=str(root.name)+"/"+shape+"/"+str(floori(-p.z/25.))
    if not batches.has(cell):batches[cell]=[root,shape,[]]
    var tr=Transform3D(Basis.from_euler(rot).scaled_local(size),p)
    batches[cell][2].append([tr,Color(hex).srgb_to_linear(),energy])

func commit():
    for batch in batches.values():
        var mm=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_colors=true
        mm.use_custom_data=true
        mm.mesh=shapes[batch[1]]
        mm.instance_count=batch[2].size()
        var i=0
        for item in batch[2]:
            mm.set_instance_transform(i,item[0])
            mm.set_instance_color(i,item[1])
            mm.set_instance_custom_data(i,Color(item[2],0.,0.,1.))
            i+=1
        var node=MultiMeshInstance3D.new()
        node.multimesh=mm
        node.material_override=static_material
        node.visibility_range_end=108.
        batch[0].add_child(node)
    batches.clear()
    art.flush(root)

func glow(p,color,energy,r):
    var l=host.lamp(root,p,color,energy,r)
    l.distance_fade_enabled=true
    l.distance_fade_begin=16.
    l.distance_fade_length=6.
    lamps.append([l,energy])
    return l

func stone(parent,p,size,color,scale=1.,warmth=.0,shine=.0):
    var mesh=BoxMesh.new()
    mesh.size=size
    var mat=art.enamel({"grain":art.GRAIN,"stone":Color(color),"span":scale,"warmth":warmth,"gloss":shine},STONE)
    return host.obj(parent,mesh,p,mat)

func pool(p,width,depth,fire=false):
    var mesh=PlaneMesh.new()
    mesh.size=Vector2(width,depth)
    mesh.subdivide_depth=roundi(depth*1.6)
    mesh.subdivide_width=roundi(width)
    var water=host.obj(root,mesh,p,art.enamel({"grain":art.GRAIN,"fire":fire},CURRENT))
    water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func drift(tone,count,start,end,width,speed,sz):
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=QuadMesh.new()
    mm.instance_count=count
    for i in count:
        mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-width,width),rng.randf_range(.0,10.),-rng.randf_range(start,end))))
    var flurry=MultiMeshInstance3D.new()
    flurry.multimesh=mm
    flurry.material_override=art.enamel({"accent":Color(tone),"drift":speed,"width":sz},MOTES)
    flurry.extra_cull_margin=6.
    flurry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(flurry)

func hoop(parent,p,r,thick,color,lum=.0):
    var m=TorusMesh.new()
    m.inner_radius=r-thick
    m.outer_radius=r+thick
    m.rings=32
    m.ring_segments=8
    return host.obj(parent,m,p,host.simple(color,lum,.3))

func signboard(p,caption,scale=.022,color="fffac7"):
    var sign=Label3D.new()
    sign.text=caption
    sign.font_size=64
    sign.pixel_size=scale
    sign.outline_size=16
    sign.modulate=Color(color)
    sign.outline_modulate=Color("112145")
    sign.position=p
    sign.double_sided=false
    sign.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    root.add_child(sign)
    return sign

func build_piece(o):
    var p=o.p
    var mid=Vector3(p.x,(o.bottom+o.top)*.5,p.z)
    var size=Vector3(o.w*2,o.top-o.bottom,o.d*2)
    var top=Vector3(p.x,o.top,p.z)
    match o.kind:
        "Rock","Wall","Reef","Keep":
            var fort=o.kind=="Keep"
            var underwater=o.kind=="Reef"
            var ink="65576c" if fort else ("147997" if underwater else "466697")
            stone(root,mid,size,ink,1.26,.083 if fort else 0.,.26 if not fort else .14)
            if o.kind=="Wall":return
            for side in [-1,1]:
                var edge=top+Vector3((o.w-.111)*side,-.07,0)
                decorate("cube",edge,Vector3(.208,.174,o.d*2),"d99752" if fort else "86becc",.14)
                decorate("cube",edge+Vector3(-side*.147,.081,0),Vector3(.055,.014,o.d*2),"ffc348" if fort else "38ffec",1.24)
                if o.top>0.:continue
                for j in range(1,int(o.d*2),3):
                    var stud=edge+Vector3(0,.1,o.d-j)
                    decorate("rod10",stud,Vector3(.126,.04,.126),"ffe098" if fort else "ecffff",.53)
            for s in [-1,1]:
                decorate("cube",top+Vector3(0,-.18,s*o.d),Vector3(o.w*2,.24,.051),"c88144" if fort else "78bded",.29)
        "Crown","Meadow":crown(o)
        "Step":
            for j in int(o.top):
                for lane in [-1.5,-.5,.5,1.5]:
                    art.place("Step",p+Vector3(lane*1.1,j+.5,0),0.,Vector3(1.1,1.,1.))
            art.flush(root)
        "Dock":tube(o)
        "Lift":
            var n=group(root,p)
            o.node=n
            var bed=Vector3(0,.174,0)
            host.box(n,bed,size,"b65b24")
            for side in [-1,1]:
                host.box(n,bed+Vector3(0,.043,side*o.d),Vector3(size.x,.21,.068),"ffd033",.3)
                for k in range(-2,3):
                    host.ball(n,bed+Vector3(k*o.w*.406,.046,side*(o.d+.045)),.059,"cd7629",.0,10)
                host.box(n,bed+Vector3(side*(o.w-.107),.168,0),Vector3(.213,.065,size.z),"ffe566",.48)
                host.cylinder(n,bed+Vector3(side*(o.w-.29),-.208,0),.34,.33,"9e491c")
            for j in 9:
                host.box(n,Vector3(0,.36,(j-4)*size.z/9.),Vector3(size.x-.42,.019,size.z/9.-.016),"ea9834" if j%2==0 else "ffb947")
            var emblem=hoop(n,Vector3(0,.376,0),.677,.048,"fff8b4",.83)
            emblem.scale.y=.25
        "Bridge":
            var plank=group(root,p)
            o.node=plank
            host.box(plank,Vector3(0,.202,0),Vector3(size.x,.394,.965),"203852")
            host.box(plank,Vector3(0,.407,0),Vector3(size.x-.18,.045,.944),"43738b")
            var strip=host.box(plank,Vector3(0,.44,0),Vector3(size.x-.73,.04,.48),"48ffec",1.3)
            strip.name="line"
            strip.visible=false
            for s in [-1,1]:
                host.box(plank,Vector3((o.w-.27)*s,.372,0),Vector3(.47,.149,.956),"4b3b50")
                host.cylinder(plank,Vector3((o.w-.27)*s,.447,0),.062,.108,"ffca46",.31,-1.,8)
        "Catwalk":
            stone(root,mid,size,"6d628a" if plan.stage==2 else "795264",1.13)
            for side in [-1,1]:
                decorate("cube",mid+Vector3(o.w*side,0,0),Vector3(.099,size.y,size.z),"c88330",.11)
                decorate("cube",mid+Vector3(0,-.065,o.d*side),Vector3(size.x,.082,.099),"ffcf56",.83)
        "Pivot":
            stone(root,mid,size,"42334d",1.1)
            for side in [-1,1]:
                var disk=host.cylinder(root,mid+Vector3(0,0,side*.54),.147,.433,"ed972d",.34,-1.,10)
                disk.rotation.x=PI*.5
                host.ball(root,mid+Vector3(0,0,side*.617),.251,"ff4314",1.6)
    if batches.size()>52:commit()

func tube(o):
    var open=false
    var text=""
    var color="64ffe7"
    var p=Vector3(o.p.x,o.top,o.p.z)
    for g in plan.gates:
        if g.p.distance_to(p)<.1:
            open=true
            text=g.name
            if text in ["Blue grotto","Loop"]:color="77dcff"
            if text=="Daylight":color="ffff83"
            if text.begins_with("S4"):color="ff8659"
            if text.begins_with("S3"):color="a9ff6b"
    art.instance(root,"Dock"+str(roundi(o.top-o.bottom)),o.p,0.,Vector3(1.47,1.,1.47))
    var mesh=PlaneMesh.new()
    mesh.size=Vector2(2.42,2.42)
    var shade=host.obj(root,mesh,p-Vector3.UP*1.44,art.enamel({"entrance":open},preload("res://shaders/depth.gdshader")))
    discs.append(shade)
    if open:
        var ring=hoop(root,p,.984,.039,color,1.44)
        trims.append([ring,p])
        if o.bottom>6:
            signboard(p+Vector3(0,.92,0),"GROTTO" if text=="Blue grotto" else text.split("  ")[0],.011,color)
        elif -p.z<220.:
            for i in 3:
                var a=Vector3(0,1.4-i*.265,0)
                for side in [-1,1]:
                    var arrow=host.box(ring,a+Vector3(.17*side,0,0),Vector3(.422,.096,.105),color,1.27)
                    arrow.rotation.z=side*.51

func crown(o):
    var top=Vector3(o.p.x,o.top,o.p.z)
    var canopy=o.kind=="Crown"
    var z=o.d*2.
    var x=o.w*2.
    if canopy:
        decorate("cube",top-Vector3.UP*.57,Vector3(x-.24,1.07,z-.18),"558a1f")
        decorate("cube",top-Vector3.UP*1.08,Vector3(x-.76,.44,z-.77),"355b22")
        for i in range(ceili(z/6.)):
            var at=top+Vector3(0,-8.22,(i-(ceili(z/6.)-1)*.5)*5.24)
            decorate("rod10",at,Vector3(x*.58,14.4,4.),"9a4521")
            for j in 10:
                var theta=j*PI*.2
                decorate("rod6",at+Vector3(cos(theta)*x*.265,.0,sin(theta)*1.8),Vector3(.386,14.14,.36),"bb6130" if j%2 else "753b27")
            for side in [-1,1]:
                decorate("rod10",at+Vector3(side*x*.266,5.75,0),Vector3(.68,4.,1.),"924a23",.0,Vector3(.0,.0,-side*.71))
    else:
        stone(root,top-Vector3.UP*4.,Vector3(x-.07,7.89,z-.055),"b66032",1.03)
    # Keep grass below the mortar on paved landings. The tile faces sit at y = 0.
    decorate("cube",top-Vector3.UP*(.147 if canopy else .227),Vector3(x,.294,z),"92d929")
    for s in [-1,1]:
        for i in ceili(z):
            var p=top+Vector3(s*(o.w-.19),-.038,o.d-i-.5)
            art.place("Lawn",p,.0,Vector3(.54,.77,1.))
            if canopy:
                decorate("orb10",p+Vector3(0,-.56,.0),Vector3(1.17,1.12,1.46),"6bb825" if i%2 else "8cd522")
            if rng.randf()<.69:art.place("Ivy",p+Vector3(.24*s,-.18,.0),PI if s<0 else .0)
            for j in 3:
                art.place("Grass"+str(j),p+Vector3(0,.0,j*.28-.3),rng.randf()*TAU,Vector3.ONE*rng.randf_range(.62,1.04))
            if rng.randf()<.45:art.place("Daisy"+str(rng.randi_range(0,3)),p,rng.randf_range(-1.,1.),Vector3.ONE*rng.randf_range(.54,1.17))
        for i in roundi(x):
            var p=top+Vector3(-o.w+i+.5,-.5,o.d*s)
            if canopy:decorate("orb10",p,Vector3(1.26,.99,.721),"8cdc30" if i%2 else "a6e43b")
    for i in roundi(z):
        for lane in range(-1,2):
            var width=(x-.86)/3.
            var p=top+Vector3(lane*width,0,o.d-i-.5)
            if canopy:
                art.place("Lawn",p+Vector3.UP*.025,.0,Vector3(width,.58,1.))
            else:art.place("Tile"+str(rng.randi_range(0,3)),p+Vector3.UP*.01,.0,Vector3(width,1.,1.))
    art.flush(root)

func geode(p,h,tone):
    for i in 5:
        var height=h*(1. if i==0 else rng.randf_range(.33,.86))
        var tilt=Vector3(rng.randf_range(-.44,.44),rng.randf_range(0,PI),rng.randf_range(-.43,.43))
        var axis=Basis.from_euler(tilt).y
        var foothold=p+Vector3(rng.randf_range(-.66,.66),0,rng.randf_range(-.6,.6))
        var w=.29*height
        decorate("rod6",foothold+axis*height*.34,Vector3(w,height*.68,w),tone,.73,tilt)
        decorate("tip6",foothold+axis*height*.84,Vector3(w,height*.324,w),tone,1.52,tilt)

func lantern(p,ember=false):
    var beam="ff7336" if ember else "ffc54d"
    decorate("rod10",p,Vector3(.34,.693,.34),beam,2.52)
    for i in [-1,1]:
        decorate("rod10",p+Vector3.UP*i*.345,Vector3(.53,.162,.53),"392536")
        decorate("rod10",p+Vector3.UP*i*.414,Vector3(.421,.057,.421),"ffbe40",.16)
    for side in [-1,1]:decorate("rod6",p+Vector3(side*.165,0,.033),Vector3(.057,.68,.057),"784022")
    glow(p,beam,2.46,5.75)

func gear(p,r,side):
    var mount=group(root,p)
    mount.rotation.z=side*PI*.5
    var g=group(mount)
    hoop(g,Vector3.ZERO,r*.82,r*.094,"e69532",.063)
    host.cylinder(g,Vector3.ZERO,r*.44,r*.224,"553957",.0,-1.,10)
    host.cylinder(g,Vector3.ZERO,r*.47,r*.144,"fab443",.13,-1.,10)
    for i in 12:
        var a=i*PI/6.
        var cog=host.box(g,Vector3(sin(a),0,cos(a))*r*.931,Vector3(.23,.193,.214)*r,"ffb244")
        cog.rotation.y=a
        if i%2==0:
            var arm=host.box(g,Vector3(sin(a),0,cos(a))*r*.53,Vector3(.123,.143,.596)*r,"b97531")
            arm.rotation.y=a
    wheels.append([g,side/r])

func mine():
    pool(Vector3(0,-3.3,-82),45.,185.)
    drift("76f9ff",810,-4.,171.,7.1,.64,.069)
    stone(root,Vector3(0,16.,-83),42*Vector3.RIGHT+Vector3(0,1.1,185),"2e2857",2.4)
    for side in [-1,1]:
        stone(root,Vector3(side*15.,4.,-82),Vector3(1.,29.,185.),"283358",2.25)
        for i in 55:
            var s=i*3.35-6.
            var p=Vector3(side*rng.randf_range(10.21,14.4),-4.,-s)
            var h=rng.randf_range(5.5,20.1)
            decorate("rod6",p+Vector3.UP*h*.5,Vector3(4.41,h,4.27),"344c86" if i%3 else "403972",.0,Vector3(.0,rng.randf(),-.096*side))
            var col=["10e1ed","8576fa","2088e7","be68fc"][rng.randi_range(0,3)]
            geode(p+Vector3(-1.73*side,rng.randf_range(2.78,4.2),0),rng.randf_range(1.48,5.4),col)
            var v=Vector3(side*rng.randf_range(2.13,11.3),14.7,-s)
            decorate("tip6",v,Vector3(3.21,rng.randf_range(2.82,7.),3.04),"363265",.03,Vector3(PI,.34,.0))
        for i in 12:
            var s=i*14.+4.
            var x=8.51*side
            var p=Vector3(x,3.8,-s)
            decorate("cube",p,Vector3(.97,22.3,.96),"4c3553")
            for y in [-.42,3.3,9.,12.89]:
                decorate("cube",Vector3(x,y,-s),Vector3(1.16,.286,1.22),"c47738",.1)
                decorate("cube",Vector3(x,y+.164,-s),Vector3(1.12,.068,1.21),"f6bf55",.27)
            decorate("cube",Vector3(x*.772,10.6,-s),Vector3(.62,6.12,.71),"865238",.0,Vector3(.0,.0,side*.81))
            if side==1:
                decorate("cube",Vector3(0,12.58,-s),Vector3(17.,.62,.76),"76503e")
                decorate("cube",Vector3(0,12.49,-s+.42),Vector3(16.,.073,.052),"de994b",.48)
            var point=Vector3(side*5.31,5.3,-s)
            if s>90.:point.y=10.
            decorate("rod6",point+Vector3.UP*(12.42-point.y)*.5,Vector3(.059,12.42-point.y,.059),"ab7248")
            lantern(point)
            if i%2==0:
                gear(Vector3(7.71*side,3.03,-s-3.1),2.16 if i%4==0 else 1.71,side)
            if i%3==0:commit()
        for i in range(-1,34):
            var p=Vector3(side*7.8,1.73,-5*i)
            decorate("rod10",p,Vector3(.48,5.04,.48),"9b5644",.0,Vector3(PI*.5,0,0))
            decorate("rod10",p+Vector3(0,0,2.37),Vector3(.64,.26,.64),"f7a543",.2,Vector3(PI*.5,0,0))
    for s in [105.5,141.]:
        for side in [-1,1]:
            var x=side*2.99
            decorate("rod10",Vector3(x,5.,-s),Vector3(.161,20.,.161),"dea447",.23)
            for i in 5:
                var p=Vector3(x,i*1.83,-s)
                decorate("cube",p,Vector3(.407,.108,.41),"fff95e",1.14)
                for j in [-1,1]:
                    decorate("cube",p+Vector3(j*.193,.49,.0),Vector3(.52,.12,.17),"fff271",.86,Vector3(.0,.0,-j*.76))
    for s in [4.,35.,54.,89.,114.,137.,157.]:
        var side=1 if int(s)%2==0 else -1
        var p=Vector3(4.94*side,-1.34,-s)
        geode(p,3.16,"43f3ed")
        glow(p+Vector3(-1.2*side,2.4,.4),"5efcff",2.19,7.23)
    signboard(Vector3(0,4.36,-160.58),"DAYLIGHT",.014)
    signboard(Vector3(2.9,5.41,-89.),"UP",.014,"ffcf57")

func angelfish(p,color,scale,phase):
    var fish=group(root,p)
    fish.scale=Vector3.ONE*scale
    var body=host.ball(fish,Vector3.ZERO,.32,color,.31,12)
    body.scale=Vector3(1.47,.94,.47)
    var tail=group(fish,Vector3(-.386,.0,.0))
    for sign_y in [-1,1]:
        var fin=host.ball(tail,Vector3(-.14,.096*sign_y,0),.13,"ffd66b",.48,10)
        fin.scale=Vector3(1.64,.68,.39)
        fin.rotation.z=-.49*sign_y
    for side in [-1,1]:
        var eye=host.ball(fish,Vector3(.229,.076,.124*side),.093,"fffbe3",.39,10)
        eye.scale.z=.41
        host.ball(fish,Vector3(.256,.078,.152*side),.049,"0a2850",.0,10)
        var stripe=host.ball(fish,Vector3(-.08,.005,.111*side),.12,"fff1bb",.56,10)
        stripe.scale=Vector3(.4,2.4,.31)
        stripe.rotation.z=-.17
    shoal.append([fish,tail,p,phase])

func grotto():
    signboard(Vector3(-4.7,3.34,-261.),"LOOP",.012,"66ffe8")
    signboard(Vector3(0,3.34,-261.),"DAYLIGHT",.011,"ffec71")
    pool(Vector3(0,10.87,-248.),48.,57.)
    drift("b8faff",612,222.,269.,7.5,1.14,.117)
    stone(root,Vector3(0,0,-268.4),Vector3(66.,60.,.5),"145784",2.3)
    # Fluted halves rest either side of the opening. The pearl appears
    # only on a return swim. It shares its position with the collision test.
    pearl=group(root,plan.pearl)
    pearl.visible=false
    host.ball(pearl,Vector3.ZERO,.51,"ffd5ed",1.17,24)
    host.ball(pearl,Vector3(-.18,.21,.391),.114,"fffdeb",2.71,12)
    var trim=hoop(pearl,Vector3.ZERO,.764,.036,"ffbb62",2.)
    trim.rotation.x=1.167
    host.lamp(pearl,Vector3(0,.15,.22),"ffaadb",2.54,3.98)
    for i in 8:
        pearl_glints.append(host.ball(pearl,Vector3.ZERO,.057,"ffffad",2.77,8))
    for i in range(-4,5):
        var a=i*.318
        var q=Vector3(sin(a)*.59,3.27,-241.74-cos(a)*.38)
        decorate("orb10",q,Vector3(.384,.26,1.66),"ffaf87" if i%2==0 else "ec68b4",.23,Vector3(.0,-a,.0))
        decorate("orb10",q+Vector3(.0,.32,-.41),Vector3(.34,.21,1.42),"f492ad" if i%2==0 else "b84392",.19,Vector3(.72,-a,.0))
    # The shoals stay outside the player's lane.
    for i in 10:
        var side=-1. if i%2==0 else 1.
        var high=5.26+sin(i*1.63)*1.13
        angelfish(Vector3(side*4.68,high,-238.8-i*2.35),"ff7346" if i%3 else "ffd039",.77+(i%3)*.153,i*2.12)
    for j in 5:
        var x=(j-2)*1.32
        var y=3.76+absf(x)*.104
        for side in [-1,1]:
            decorate("cube",Vector3(x+side*.157,y,-249.96),Vector3(.394,.083,.086),"74ffff",1.38,Vector3(0,0,side*.54))
    for side in [-1,1]:
        for j in 17:
            var p=Vector3(side*rng.randf_range(5.15,10.),-.51,-226-j*2.6)
            var k=Vector3(4.63,rng.randf_range(2.37,8.5),4.63)
            decorate("orb10",p-Vector3.UP*2.,k,"11688f")
            var tone=["f5787c","2cf8a8","af7bfb","ffd256"][j%4]
            for i in 7:
                decorate("rod6",p+Vector3(rng.randf()-.5,1.3,rng.randf()-.5),Vector3(.176,rng.randf_range(2.4,6.7),.174),tone,.41,Vector3(.08*i,.0,(i-3)*.153))
            if j%4==1:glow(p+Vector3.UP*3.,"74faff",2.13,6.48)
    for j in 25:
        var p=Vector3(rng.randf_range(1.77,3.23)*(-1 if j%2 else 1),.01,-229-j*1.41)
        for k in 5:
            decorate("orb10",p+Vector3(.17*(k-2),.08*sin(k),.1*k),Vector3(.14,.37,.14),"ff7287",.31,Vector3(.0,.0,(k-2)*.49))

func coastline():
    pool(Vector3(0,-3.81,-189.),213.,141.)
    for side in [-1,1]:
        for i in 12:
            var p=Vector3(side*rng.randf_range(12.,56.),-4.52,-158.-i*6.37)
            art.place("Hill"+str(i%3),p,.17*i,Vector3.ONE*rng.randf_range(1.41,3.61))
            art.place("Cloud"+str(i%3),p+Vector3(0,13.+i,0),.0,Vector3.ONE*rng.randf_range(.8,2.))
        for i in 15:
            var p=Vector3(side*3.08,.06,-172.-i*1.4)
            art.place("Bush"+str(i%2),p,i*.557,Vector3.ONE*rng.randf_range(.43,.88))
    drift("fff8ab",128,172.,212.,4.,.45,.052)

func balloon(p,shade,size):
    var node=group(root,p)
    node.scale=Vector3.ONE*size
    var bulb=host.ball(node,Vector3(0,3.7,0),2.47,shade,.14,24)
    bulb.scale.y=1.114
    for i in 6:
        var a=PI*i/3.
        var stripe=host.ball(node,Vector3(sin(a),0,cos(a))*.282+Vector3.UP*3.7,2.26,"fff3bd",.086,16)
        stripe.scale=Vector3(.46,1.217,1.)
        stripe.rotation.y=a
    host.cylinder(node,Vector3.UP*1.01,.83,.576,shade,.1,1.41,16)
    host.cylinder(node,Vector3.DOWN*1.64,.8,.61,"a55230",.0,.765,10)
    host.cylinder(node,Vector3.DOWN*1.26,.14,.81,"ffd450",.14,-1.,10)
    for j in [-1,1]:
        host.cylinder(node,Vector3(.57*j,-.34,0),1.92,.044,"643039",.0,-1.,6)
    floats.append([node,p])

func orchard():
    for side in [-1,1]:
        for i in 44:
            var z=-i*5.93+7.
            var far=Vector3(side*rng.randf_range(28.,71.),rng.randf_range(-40.,-16.),z)
            art.place("Hill"+str(i%3),far,rng.randf_range(-.41,.4),Vector3.ONE*rng.randf_range(3.,7.3))
            art.place("Cloud"+str(i%3),Vector3(far.x*.54,rng.randf_range(8.,29.),z),.0,Vector3.ONE*rng.randf_range(.94,2.49))
            art.place("Cloud"+str(i%3),Vector3(side*rng.randf_range(4.,24.),rng.randf_range(-17.,-9.),z),.0,Vector3.ONE*rng.randf_range(1.24,2.51))
            if i%2==0:
                var pos=Vector3(side*rng.randf_range(12.7,24.),rng.randf_range(-10.,4.7),z)
                decorate("rod10",pos-Vector3.UP*17.,Vector3(2.28,33.,2.28),"874526")
                for k in 7:
                    var a=k*TAU/7.
                    decorate("orb10",pos+Vector3(sin(a)*2.,sin(k*3.61),cos(a)*2.),Vector3(4.9,3.93,4.53),["519c2b","83cd3d","79b829"][k%3])
                decorate("orb10",pos+Vector3.UP*1.68,Vector3(6.,4.65,6.),"a5dc41")
            if i%7==0:commit()
        for i in 11:
            art.place("Cloud"+str(i%3),Vector3(side*6,rng.randf_range(-14.,-10.),-i*21.),PI*.72,Vector3.ONE*3.5)
    for a in [[10.5,6.83,-34.,"ef4547",.82],[-16.,8.,-56.,"1fbac8",1.34],[18.,3.,-92.,"ffa72b",.98],[-13.,4.,-122.,"f14460",.68],[16.,9.,-152.,"16bbb7",1.08],[-21.,6.7,-190.,"f67729",1.42]]:
        balloon(Vector3(a[0],a[1],a[2]),a[3],a[4])
    for s in [12.,36.,64.,89.,116.,138.,175.]:
        for i in 4:
            art.place("Flutter"+str(i%3),Vector3(rng.randf_range(-2.6,2.6),rng.randf_range(1.16,4.55),-s+rng.randf()),rng.randf_range(-.9,.9),Vector3.ONE*1.13)
    drift("fff5b0",456,0.,208.,9.2,.43,.075)
    outer_keep()

func outer_keep():
    # The last treetop opens onto the outer wall of the next stage.
    # The original gate, flag animation and finish trigger stay in place.
    stone(root,Vector3(0,1.8,-210.31),Vector3(16.,8.18,3.8),"833d46",1.3,.04)
    stone(root,Vector3(0,5.86,-210.31),Vector3(16.6,.38,4.2),"cd754b",1.46,.06)
    for i in range(-6,7):
        decorate("cube",Vector3(i*1.28,6.49,-208.61),Vector3(.78,1.11,.84),"984344")
        decorate("cube",Vector3(i*1.28,7.05,-208.61),Vector3(.89,.112,.95),"ef9960",.13)
    for side in [-1,1]:
        for layer in 2:
            var high=10.62 if layer==0 else 13.41
            var width=3.91 if layer==0 else 3.28
            var p=Vector3(side*(5.04 if layer==0 else 3.68),.0,-206.99-layer*5.1)
            decorate("rod10",p+Vector3.UP*(high*.5-6.),Vector3(width,high+12.,width),"87383c" if layer==0 else "633048")
            for h in [1.73,5.26,high-1.4,high-.48]:
                decorate("rod10",p+Vector3.UP*h,Vector3(width+.26,.335,width+.26),"cf6d42")
                decorate("rod10",p+Vector3.UP*(h+.2),Vector3(width+.35,.085,width+.35),"ffb566",.14)
            for k in 10:
                var a=k*TAU/10.
                var dir=Vector3(sin(a),0,cos(a))
                var rot=Vector3(0,a,0)
                var merlon=p+dir*(width*.46)+Vector3.UP*(high+.08)
                decorate("cube",merlon,Vector3(width*.183,1.,.47),"8c4144",.02,rot)
                decorate("cube",merlon+Vector3.UP*.51,Vector3(width*.197,.134,.53),"e38952",.15,rot)
                var at=p+dir*(width*.5)+Vector3.UP*(high-3.23)
                decorate("cube",at,Vector3(.51,1.53,.152),"311e3c",.0,rot)
                decorate("cube",at+dir*.081,Vector3(.259,1.25,.079),"ff7e1a",1.69,rot)
                decorate("cube",at+dir*.126+Vector3.UP*.18,Vector3(.313,.106,.05),"762e35",.02,rot)
            if layer==0:
                decorate("rod10",p+Vector3.UP*(high+.076),Vector3(width+.09,.19,width+.09),"ba653d")
                var crest=p+Vector3(0,3.58,width*.51)
                decorate("cube",crest,Vector3(1.14,2.68,.112),"b4192a",.06)
                decorate("cube",crest+Vector3.BACK*.077,Vector3(.6,.6,.076),"ffae23",.52,Vector3(0,0,.785))
            else:
                decorate("tip10",p+Vector3.UP*(high+1.47),Vector3(width+.31,3.81,width+.31),"57345d")
                decorate("orb10",p+Vector3.UP*(high+3.46),Vector3.ONE*.43,"ffbd5b",.73)
            glow(p+Vector3(0,high-2.37,width*.63),"ff6619",2.5,4.61)


func fortress():
    pool(Vector3(0,-1.69,-98),48.,234.,true)
    drift("ff9c23",1460,-2.,204.,10.4,1.56,.092)
    for side in [-1,1]:
        stone(root,Vector3(side*15.,4.7,-98.),Vector3(1.,27.,224.),"37273e",2.35,.18)
        for i in range(-1,15):
            var s=i*14.+2.
            var x=side*10.34
            var p=Vector3(x,5.,-s)
            stone(root,p,Vector3(2.23,23.,2.71),"544359",1.82,.21)
            for y in [-.47,.1,7.63,8.17,11.44]:
                decorate("cube",Vector3(x,y,-s),Vector3(2.88,.386,3.22),"976042" if y>1. else "794048",.19)
                decorate("cube",Vector3(x,y+.22,-s),Vector3(2.89,.116,3.24),"f6a342",.44)
            for a in 6:
                var rad=PI*(a+.5)/12.
                decorate("cube",Vector3(cos(rad)*x,7.87+sin(rad)*7.94,-s),Vector3(1.71,2.77,2.01),"654054" if a%2 else "795261",.04,Vector3(0,0,rad*side))
                decorate("cube",Vector3(cos(rad)*x*.921,7.87+sin(rad)*7.1,-s+1.01),Vector3(.138,2.51,.128),"ed9e4c",.55,Vector3(0,0,rad*side))
            var q=Vector3(side*12.,5.54,-s-7.)
            decorate("cube",q,Vector3(.46,13.3,4.35),"431839")
            decorate("cube",q+Vector3(-side*.288,0,0),Vector3(.17,12.,3.81),"fd6617",1.86)
            for k in 5:decorate("cube",q+Vector3(-side*.418,0,(k-2)*.94),Vector3(.18,12.42,.26),"4e2f42")
            for k in 4:decorate("cube",q+Vector3(-side*.507,3.41*k-5,0),Vector3(.18,.281,4.28),"4e2f42")
            var pendant=Vector3(side*8.55,5.6,-s)
            decorate("cube",pendant,Vector3(.118,4.2,1.58),"b72335",.23)
            for k in [-1,1]:
                decorate("cube",pendant+Vector3(-side*.075,0,k*.73),Vector3(.054,4.17,.085),"ffbf44",.55)
            decorate("cube",pendant+Vector3(-side*.12,.3,0),Vector3(.086,.811,.811),"ffb12b",.73,Vector3(.785,0,0))
            if s<180. or side<0:lantern(Vector3(side*6.37,2.6,-s-1.),true)
            if i%3==0:commit()
    stone(root,Vector3(0,16.02,-98),Vector3(35.,1.4,226.),"37273e",2.42)
    for i in [17,35,55,80,104,121,140,165,176]:
        for side in [-1,1]:
            var p=Vector3(side*5.25,-.54,-i)
            decorate("rod10",p,Vector3(.87,4.6,.87),"4f3543")
            decorate("rod10",p+Vector3.UP*2.35,Vector3(1.4,.46,1.4),"965144",.09)
            decorate("rod10",p+Vector3.UP*2.61,Vector3(1.38,.088,1.38),"ffae2c",1.13)
            var fire=group(root,p+Vector3.UP*2.77)
            torches.append(fire)
            for k in 5:
                var tongue=host.cylinder(fire,Vector3((k-2)*.164,.42,0),rng.randf_range(.85,1.65),.23,"ff6e13" if k%2 else "ffb922",2.32,0.,7)
                tongue.rotation.z=(2-k)*.24
            glow(p+Vector3.UP*3.1,"ff681d",3.1,7.)
    for arm in plan.rotors:
        for i in arm.points.size():
            var dot=group(root)
            host.box(dot,Vector3.ZERO,Vector3(.34,.34,.34),"e34cb2",1.05).rotation.z=PI*.25
            host.box(dot,Vector3.ZERO,Vector3(.11,.49,.11),"ffed74",2.83)
            if (i%4)==0:host.lamp(dot,Vector3.ZERO,"ff641c",1.28,3.19)
            rotor_nodes.append([arm,i,dot])
    for side in [-1,1]:
        var at=Vector3(side*3.06,0,-170.95)
        for j in range(21):
            var p=at+Vector3(0,-.52,j-10.)
            var link=hoop(root,p,.394,.071,"ba7334",.053)
            link.rotation.z=PI*.5 if j%2==0 else .19
            link.scale.z=1.69
            beams.append([link,mini(19,20-j)])
    switch_handle=group(root,Vector3(0,0,-183.))
    host.cylinder(switch_handle,Vector3.UP*.13,.26,1.29,"593749",.0,1.22,10)
    host.cylinder(switch_handle,Vector3.UP*.34,.28,.96,"ed3623",.39,-1.,16)
    hoop(switch_handle,Vector3.UP*.473,.83,.057,"ffde60",1.67)
    lever_sign=group(switch_handle,Vector3.UP*1.72)
    var plate=host.box(lever_sign,Vector3.ZERO,Vector3(.93,.93,.21),"ffb124",1.03)
    plate.rotation.z=PI*.25
    for side in [-1,1]:
        host.box(lever_sign,Vector3(.163*side,0,.137),Vector3(.447,.153,.106),"8f2327").rotation.z=side*.71
    glow(Vector3(0,2.62,-183.),"ffb235",2.39,4.82)
    boss=guardian()
    # The generator lights the coast when the last circuit closes.
    stone(root,Vector3(0,6.,-201.3),Vector3(34.,24.,1.57),"4e385b",2.12)
    var gate=Vector3(0,4.81,-199.77)
    for j in range(3):
        hoop(root,gate+Vector3.BACK*j*.28,5.72-j*.4,.216,"ffb43f" if j%2==0 else "71333a",.51 if j%2==0 else .08).rotation.x=PI*.5
    gate_disc=host.cylinder(root,gate,.146,4.96,"221642")
    gate_disc.rotation.x=PI*.5
    for i in 16:
        var a=i*PI/8.
        var ring=host.box(root,gate+Vector3(sin(a)*5.82,cos(a)*5.82,.334),Vector3(.81,.81,.62),"fed452",.4)
        ring.rotation.z=.785-a
    ending_light=glow(gate+Vector3.BACK*3.,"ffca4c",5.5,13.)
    hero_pad=group(root,Vector3(0,3,-197.7))
    host.ball(hero_pad,Vector3.ZERO,1.26,"ffad20",1.07,32)
    for i in 12:
        var a=i*PI/6.
        var ray=host.cylinder(hero_pad,Vector3(sin(a),cos(a),0)*1.51,.76,.296,"ffca39",1.4,.0,7)
        ray.rotation.z=-a
    for side in [-1,1]:
        host.ball(hero_pad,Vector3(side*.342,.124,1.2),.128,"421b38").scale.y=1.7
        host.ball(hero_pad,Vector3(side*.53,-.214,1.14),.147,"ff6541",.29).scale.y=.56
    for i in 7:
        host.ball(hero_pad,Vector3((i-3)*.075,-.33+.014*(i-3)**2,1.214),.052,"562036",.0,10)
    for j in range(16):
        var a=j*PI/8.
        var gem=art.instance(root,"Medallion",gate+Vector3(sin(a)*4.19,cos(a)*4.19,1.16),.0,Vector3.ONE*.604)
        sky_orbs.append(gem)

func guardian():
    # A two-bellows furnace golem, built around a glowing iron mask.
    var n=group(root)
    var body=group(n,Vector3.UP*1.55)
    body.name="mask"
    var shell=host.ball(body,Vector3.ZERO,1.18,"392842",.0,24)
    shell.scale=Vector3(.947,1.04,.779)
    var frame=hoop(body,Vector3(0,.0,.61),.856,.099,"dc742d",.28)
    frame.rotation.x=PI*.5
    host.cylinder(body,Vector3(0,1.066,0),.44,.744,"643345",.0,.883,10)
    host.cylinder(body,Vector3(0,1.299,0),.097,.91,"ffb02f",.74,-1.,10)
    for i in range(-2,3):
        host.box(body,Vector3(i*.15,-.338,.919),Vector3(.085,.498-.039*i*i,.144),"ff7019",2.96)
    for side in [-1,1]:
        var eye=host.ball(body,Vector3(side*.36,.257,.894),.229,"ffd82c",3.14)
        eye.scale=Vector3(1.213,.71,.86)
        eye.rotation.z=side*.38
        host.ball(body,Vector3(.322*side,.277,1.092),.071,"8f2013").scale.y=1.442
        var brow=host.box(body,Vector3(side*.398,.481,.92),Vector3(.796,.167,.216),"b95127",.27)
        brow.rotation.z=side*.39
        var vent=host.cylinder(body,Vector3(.91*side,.829,0),.923,.239,"a05130",.11,.332,8)
        vent.rotation.z=-side*.413
        var flare=host.cylinder(body,Vector3(1.135*side,1.41,0),.486,.245,"ff5813",2.93,.0,7)
        flare.rotation.z=-side*.39
        var fist=group(body,Vector3(1.174*side,-.21,.06))
        fist.name="fist"+str(side)
        host.cylinder(fist,Vector3.ZERO,.63,.387,"a55b38",.1,.528,10)
        host.cylinder(fist,Vector3.DOWN*.188,.095,.447,"ffb332",1.47,-1.,10)
        host.ball(fist,Vector3(0,-.377,.146),.477,"43314a",.09,12)
        for i in 3:
            host.ball(fist,Vector3((i-1)*.243,-.394,.512),.148,"8c493f",.0,8)
        var foot=host.ball(n,Vector3(.526*side,.292,.061),.509,"552d3b",.03,16)
        foot.scale=Vector3(.96,.694,1.35)
        foot.name="boot"+str(side)
    host.lamp(n,Vector3(0,1.72,1.36),"ff5c0a",3.72,4.63)
    return n

func creature(parent,kind):
    if kind=="Glider":
        var node=art.actor(parent,"Cycler")
        for side in [-1,1]:
            var wing=group(node,Vector3(.32*side,.86,0))
            wing.name="wing"+str(side)
            for j in 4:
                var plume=host.ball(wing,Vector3(side*(.21+j*.04),j*.136-.144,-.088),.166,"fff5da",.21,12)
                plume.scale=Vector3(1.68+.26*j,.588,.62)
                plume.rotation.z=side*(.06+j*.147)
        return node
    var node=group(parent)
    if kind=="Ember":
        for i in 4:
            var spark=host.ball(node,Vector3(0,.26,-.37*i),.38-i*.071,"ffaf16" if i%2==0 else "ff5412",2.81,14)
            spark.scale.z=1.51
        host.lamp(node,Vector3.ZERO,"ff7619",1.92,4.1)
    else:
        host.cylinder(node,Vector3.UP*.44,.924,.144,"5a3663",.42,-1.,10)
        host.ball(node,Vector3.UP*.928,.47,"e74d33",.36,16)
        for i in 8:
            var a=i*PI*.25
            var tip=host.cylinder(node,Vector3(sin(a)*.5,.922,cos(a)*.5),.364,.164,"ffbb2a",.83,.0,7)
            tip.rotation=Vector3(PI*.5,a,0)
        for side in [-1,1]:
            host.ball(node,Vector3(.177*side,1.018,.412),.122,"fff049",1.31,10).scale.y=1.33
            host.ball(node,Vector3(.177*side,.998,.516),.05,"301a3b",.0,8)
    return node

func animate_creature(b,n,at):
    if b.kind=="Glider":
        for side in [-1,1]:
            n.get_node("wing"+str(side)).rotation.z=side*(sin(b.age*17.4)*.68+.24)
            n.get_node("foot"+str(side)).rotation.x=.38+.21*sin(b.age*8.+side)
        n.rotation.z=.116*sin(b.age*1.9+b.phase)
    elif b.kind=="Vent":
        n.rotation.y=.56*sin(b.age*2.63)
        n.visible=at.y>b.home.y-1.42
    else:
        n.rotation.z=b.age*7.
        n.rotation.y=atan2(b.v.x,b.v.z)

func update(sim,t,alpha):
    clock=t
    if plan.underwater:
        pearl.visible=sim.pearl_visible()
        if pearl.visible:
            pearl.position.y=plan.pearl.y+.102*sin(t*3.)
            for j in pearl_glints.size():
                var angle=j*PI*.25+t*1.42
                pearl_glints[j].position=Vector3(cos(angle)*.963,sin(angle)*.94,.26*sin(angle*2.))
        for row in shoal:
            var fish=row[0]
            var p=row[2]
            var a=t*.66+row[3]
            fish.position=p+Vector3(sin(a)*.984,.37*cos(a*1.87),sin(a*.72)*1.87)
            fish.rotation.y=atan2(-1.35*cos(a*.72),.984*cos(a))
            fish.rotation.z=.114*sin(a*1.87)
            row[1].rotation.y=.63*sin(t*10.+row[3])
    for row in lamps:
        var l=row[0]
        if absf(sim.player.p.z-l.position.z)<24:l.light_energy=row[1]*(.963+.068*sin(t*4.48+l.position.z))
    for shade in discs:shade.visible=sim.status!="emerge" or sim.phase>.67
    for pair in trims:
        pair[0].position.y=pair[1].y+.106+.058*sin(t*3.42)
    for pair in wheels:pair[0].rotation.y=t*pair[1]*.476
    for pair in floats:
        pair[0].position=pair[1]+Vector3(1.7*sin(t*.13+pair[1].z),.78*sin(t*.63+pair[1].x),0)
        pair[0].rotation.z=.082*sin(t*.686)
    for token in tokens:
        var data=token[0]
        var n=token[1]
        n.visible=not data.taken and absf(sim.player.p.z-data.p.z)<52.
        if n.visible:
            n.position.y=data.p.y+.081*sin(t*3.1+data.p.z)
            n.rotation.y=t*(1.56 if token[2] else 3.13)+data.p.z*.37
            var dist=n.position.distance_to(host.camera.position)
            n.scale=Vector3.ONE*(1.03 if token[2] else .72)*maxf(.001,smoothstep(.49,3.9 if token[2] else 2.42,dist))
            if dist<.51:n.visible=false
    for item in plan.lifts:item.body.node.position=item.body.p
    for row in rotor_nodes:
        row[2].position=row[0].points[row[1]]
        row[2].rotation.y=clock*3.6+row[1]
    if plan.stage!=4:return
    var done=sim.status in ["goal","won"]
    var u=sim.phase if sim.status=="goal" else (10. if done else .0)
    for j in plan.bridge.size():
        var piece=plan.bridge[j]
        piece.node.get_node("line").visible=done and u>.19+(19-j)*.054
    for pair in beams:pair[0].visible=not plan.bridge[pair[1]].gone
    switch_handle.scale.y=.39 if done else 1.
    lever_sign.visible=not done
    lever_sign.position.y=1.62+.23*sin(t*4.03)
    lever_sign.rotation.y=.49*sin(t*2.14)
    var guard=sim.guardian
    boss.visible=guard.p.y>-4. and -sim.player.p.z>114.
    boss.position=guard.prev.lerp(guard.p,alpha) if not done else guard.p
    boss.rotation.z=t*9. if sim.launched else .0
    var face=boss.get_node("mask")
    face.position.y=1.54+.074*sin(t*4.671)+guard.cooldown*1.32
    face.rotation.z=.085*sin(3.021*t)
    face.scale=Vector3.ONE*(1.+guard.cooldown*.63)
    for s in [-1,1]:
        face.get_node("fist"+str(s)).position.y=-.126+sin(4.6*t+s)*.199
        boss.get_node("boot"+str(s)).position.y=.3+maxf(0.,s*sin(t*7.))*.183
    for flame in torches:
        flame.scale.y=.83+.19*sin(14.1*t+flame.position.z)+.17*sin(7.*t)
        flame.rotation.y=2.*t
    var shine=smoothstep(1.86,4.65,u)
    ending_light.light_energy=shine*6.04
    hero_pad.visible=done
    hero_pad.position.y=lerpf(-2.43,3.32,shine)+sin(t*3.)*.143
    hero_pad.rotation.z=sin(t*1.9)*.113
    for med in sky_orbs:
        med.visible=shine>.22
        med.rotation.y=t*1.8+med.position.x*.251
    gate_disc.material_override=host.simple("ff8029",.59) if shine>.72 else host.simple("221642")

func procession(sim):
    var t=sim.phase if sim.status=="goal" else 10.
    var size=.68 if sim.state==0 else 1.
    var pos=sim.player.p
    var jog=sin(t*15.3)*smoothstep(1.89,2.45,t)*(1.-smoothstep(4.97,5.37,t))
    pos.y+=absf(jog)*.055
    host.hero.visible=true
    host.shell_shadow.visible=true
    host.dress(sim.state==2)
    host.pose(pos,PI*smoothstep(1.61,2.36,t)*(1.-smoothstep(5.21,5.72,t)),jog,.0,.0,size)
    host.hero.get_node("arm1").rotation.z+=smoothstep(5.32,5.69,t)*(1.96+.34*sin(t*11.))
    host._blob(host.shell_shadow,pos,1.41*size)
