extends RefCounted

var stage
var items=[]
var quads
var rng=RandomNumberGenerator.new()
var clock=.0
var seedtime=.0
var tglint=.0
var dust
var bloom
const FIREWORK=preload("res://shaders/fireworks.gdshader")
const GLITTER=preload("res://shaders/glitter.gdshader")
const GLINTS=["ffcd18","fff5a2","fff7ce","fff7e2","ffb223"]
const COLORS=["ff2044","ffb711","39eb53","2fbaff","fb52bb","ffe842"]

func setup(isle):
    stage=isle
    rng.seed=716394
    quads=QuadMesh.new()
    quads.size=Vector2.ONE
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=quads
    mm.instance_count=352
    for i in mm.instance_count:
        var sc=rng.randf_range(.046,.206)
        mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*sc),Vector3(rng.randf_range(-6.,6.),rng.randf_range(.04,8.),rng.randf_range(-14.,14.))))
    dust=MultiMeshInstance3D.new()
    dust.multimesh=mm
    dust.custom_aabb=AABB(Vector3(-20,-2,-265),Vector3(40,25,300))
    dust.material_override=stage.art.enamel({"pollen":true},GLITTER)
    dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    stage.add_child(dust)
    bloom=MultiMesh.new()
    bloom.transform_format=MultiMesh.TRANSFORM_3D
    bloom.mesh=quads
    bloom.instance_count=48*11
    bloom.custom_aabb=AABB(Vector3(-4,-6,-3),Vector3(8,10,6))
    for i in bloom.instance_count:bloom.set_instance_transform(i,Transform3D.IDENTITY)

func choose(seq):
    return seq[rng.randi_range(0,seq.size()-1)]

func reset():
    for item in items:
        if is_instance_valid(item.obj):item.obj.queue_free()
    items.clear()

func add(obj,v,gravity,lifetime,kind,rate=4.):
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    items.append({"obj":obj,"v":v,"g":gravity,"life":lifetime,"age":.0,"base":obj.scale,"kind":kind,"rate":rate})

func glint(p,velocity,color,sz,life,g=.0):
    var m=stage.obj(stage.fx,quads,p,stage.art.enamel({"hue":Color(color),"burst":true},GLITTER))
    m.scale=Vector3.ONE*sz
    add(m,velocity,g,life,"star")

func spray(p,amount,size,palette,force=2.3):
    for i in amount:
        var a=i*TAU/amount+.383
        glint(p,Vector3(cos(a),rng.randf_range(-.23,1.6),sin(a))*rng.randf_range(.26,1.12)*force,choose(palette),size*rng.randf_range(.51,1.31),rng.randf_range(.26,.64),3.64)

func ring(p,count,energy):
    for i in count:
        var a=i*TAU/count
        var v=Vector3(cos(a),rng.randf_range(.1,.76),sin(a))
        var m=stage.ball(stage.fx,p+v*.266,rng.randf_range(.081,.153),"fff5df",.054,9)
        m.scale=Vector3(1,.761,1)
        add(m,v*energy,1.59,rng.randf_range(.22,.38),"poof")

func confetti(p,n=28):
    for i in n:
        var v=Vector3(rng.randf_range(-3.52,3.54),rng.randf_range(1.7,6.41),rng.randf_range(-2.41,2.4))
        var m=stage.box(stage.fx,p,Vector3(.108,.151,.018),choose(COLORS),.32)
        m.rotation=Vector3(rng.randf(),rng.randf(),rng.randf())*TAU
        add(m,v,7.36,rng.randf_range(1.06,2.81),"confetti",rng.randf_range(5.3,17.42))

func handle(key,p,value):
    match key:
        "spawn","cellar","surface":reset()
        "jump":ring(p,5,1.15)
        "land":
            if value>.62:ring(p,7,1.83)
        "pop":
            var m=stage.art.instance(stage.fx,"Coin",p+Vector3.UP*.172)
            add(m,Vector3.UP*9.34,36.78,.486,"coin",16.)
        "coin":spray(p,12,.357,GLINTS)
        "discharge":
            spray(p,21,.29,["55ffec","ffffff","ffe164"],4.8)
            for ray in 6:
                var axis=Vector3(cos(ray*TAU/6.),0,sin(ray*TAU/6.))
                var start=p+axis*.19
                for j in 4:
                    var end=p+axis*(.32+.17*j)+Vector3.UP*(.132 if (j+ray)%2 else -.132)
                    var arc=stage.cylinder(stage.fx,(start+end)*.5,start.distance_to(end)+.02,.024,"64fbff",2.,-1.,5)
                    arc.quaternion=Quaternion(Vector3.UP,(end-start).normalized())
                    add(arc,Vector3.ZERO,0.,.17,"arc",0.)
                    start=end
        "medal":
            spray(p,31,.54,GLINTS,4.76)
            confetti(p,18)
        "collection","harvest":confetti(p+Vector3.UP*2.7,66)
        "recharge":spray(p,38,.51,["31fbd4","d6ffff","ffe495"],4.5)
        "damage":spray(p+Vector3(0,1.52,1.01),19,.438,["ff5537","ffcb67","fff274"],3.94)
        "switch":confetti(p+Vector3.UP*1.615,26)
        "swim":spray(p,6,.178,["80dbff","b5f5ff","b6eaff"],1.63)
        "pearl":spray(p,34,.37,["ffacb7","ffdf58","ffffff","a3ffff"],4.28)
        "splash":spray(p,22,.427,["90f6ff","71d4ff","ffffff"],4.6)
        "break":
            for j in 8:
                var a=j*TAU/8
                var v=Vector3(cos(a)*2.1,rng.randf_range(2.,6.46),sin(a)*2.1)
                var n=stage.art.instance(stage.fx,"Chunk",p+v*.054)
                add(n,v,21.,.886,"chip",rng.randf_range(-11,11))
            ring(p,8,2.18)
        "power","star","life":
            spray(p,21,.496,COLORS if key=="star" else GLINTS,3.42)
        "hurt","burst":
            spray(p,11,.366,["ff4314","ff9e14","fff43b"],2.3)
        "stomp","kick":
            ring(p+Vector3.UP*.18,9,2.1)
            spray(p+Vector3.UP*.42,9,.316,GLINTS)
        "goal":
            spray(p,18,.694,GLINTS,4.18)
        "firework":
            var c=Color(COLORS[value%COLORS.size()])
            var sparks=MultiMeshInstance3D.new()
            sparks.multimesh=bloom
            sparks.position=p
            sparks.material_override=stage.art.enamel({"hue":c},FIREWORK)
            stage.fx.add_child(sparks)
            stage.lamp(sparks,Vector3.ZERO,c,8.,8.)
            add(sparks,Vector3.ZERO,0.,1.24,"firework")
            glint(p,Vector3.ZERO,"fff1d2",2.,.19)
        "won":
            confetti(Vector3(0,7.84,-202.01),56)

func update(sim,dt):
    clock+=dt
    seedtime-=dt
    tglint-=dt
    if seedtime<=0:
        seedtime=.034
        for fire in sim.shots:
            glint(fire.p,Vector3(0,.33,0),choose(GLINTS),.471,.165)
        if sim.invincible>.0:
            var delta=Vector3(rng.randf_range(-.85,.85),rng.randf_range(.1,2.14),rng.randf_range(-1.85,-.44))
            glint(sim.player.p+delta,Vector3.UP*.581,choose(COLORS),.251,.378)
        for d in sim.drops:
            if d.gone or d.delay>.46:continue
            if d.kind in ["Surge","Pulse"]:
                var a=rng.randf()*TAU
                glint(d.p+Vector3(sin(a)*.37,.81,cos(a)*.37),Vector3(sin(a)*.4,.74,cos(a)*.4),choose(GLINTS),.381,.364)
    if tglint<=0.:
        tglint=.155
        if sim.underground:
            var c=choose(sim.course.underground_coins)
            if not c.taken:
                glint(c.p+Vector3(.21,.21,.08),Vector3.UP*.164,"ffefae",.652,.461)
        else:
            for b in sim.course.blocks:
                if absf(sim.player.p.z-b.p.z)>16. or b.gone or b.kind=="Used" or b.loot=="":continue
                if rng.randf()<.44:
                    glint(b.p+Vector3(rng.randf_range(-.52,.52),rng.randf(),.596),Vector3.UP*.318,"ffef95",.331 if not b.hidden else .137,.435)
            if sim.stage==1 and absf(-sim.player.p.z-58.)<10:
                var a=rng.randf()*TAU
                glint(Vector3(cos(a)*.81,4.382,-58+sin(a)*.81),Vector3.DOWN*.94,"a7ff63",.513,.661)
    for i in range(items.size()-1,-1,-1):
        var it=items[i]
        it.age+=dt
        if not is_instance_valid(it.obj) or it.age>=it.life:
            if is_instance_valid(it.obj):it.obj.queue_free()
            items.remove_at(i)
            continue
        var t=it.age/it.life
        it.v.y-=dt*it.g
        it.obj.position+=it.v*dt
        match it.kind:
            "firework":
                it.obj.set_instance_shader_parameter("age",t)
                it.obj.get_child(0).light_energy=8.*exp(-t*5.2)
            "star":
                it.obj.scale=it.base*sin(t*PI)
            "coin":
                it.obj.rotation.y=it.age*it.rate
            "poof":
                it.obj.scale=it.base*(1-t*t)
            "chip","confetti":
                it.obj.rotate_y(dt*it.rate)
                it.obj.rotate_x(dt*it.rate*.69)
                it.obj.scale=it.base*(1.-smoothstep(.745,1.,t))
