extends RefCounted

var cam: Camera3D
var island
var fists=[]
var yaw=.0
var pitch=.022
var base_fov=69.
var swing=.0
var land=.0
var run=.0
var kick=.0
var bop=.0
var punch=.0
var punch_side=1
var clock=.0
var intensity=.75
var follow=.0
var jump_weight=.0
var stroke=.0
var look_damping=Vector2.ZERO
var eye=.902
var pipe_look=.0
var foot=0
var start_pos=Vector3.ZERO
var start_rot=Vector3.ZERO
var start_fov=69.
var delay=.0

func setup(view,isle):
    cam=view
    island=isle
    cam.near=.023
    cam.far=162
    for s in [-1,1]:
        var root=Node3D.new()
        cam.add_child(root)
        var fist=island.art.instance(root,"Gauntlet")
        var sleeve=island.art.instance(root,"Sleeve")
        for part in [fist,sleeve]:
            part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            part.material_override=island.art.paint["Fist"]
        fists.append(root)
    reset()

func reset():
    yaw=0.
    pitch=.022
    swing=.0
    run=.0
    land=.0
    kick=.0
    jump_weight=.0
    stroke=.0
    follow=.0
    punch=.0
    bop=.0
    eye=.902
    look_damping=Vector2.ZERO
    delay=0
    cam.fov=base_fov

func look(input:Vector2):
    yaw=wrapf(yaw-input.x,-PI,PI)
    pitch=clampf(pitch-input.y,-1.34,1.337)
    look_damping=(look_damping+input*.357).limit_length(.11)
    if absf(input.y)>.0009:delay=.575

func point_ahead():
    yaw=.0
    pitch=.018
    delay=0.

func handle(key,value):
    match key:
        "land":land=minf(float(value),1.)
        "jump":kick=.41
        "swim":stroke=1.
        "bump":bop=1.
        "fire":
            punch=1.
            punch_side*=-1
        "spawn":reset()
        "pipe":
            pipe_look=pitch
            start_rot=cam.rotation
        "surface","cellar":
            point_ahead()
            if key=="cellar":pitch=-.095
        "die","goal":
            start_pos=cam.position
            start_rot=cam.rotation
            start_fov=cam.fov

func at_title(t):
    for n in fists:n.visible=false
    var m=island
    m.hero.visible=true
    m.dress(false)
    m.flag.position.y=10.664
    m.lens.visible=false
    m.gate_light.light_energy=0.
    var pos=Vector3(-.311,.003,-15.217)
    var breathe_phase=sin(t*2.85)
    m.pose(pos,-.298+sin(t*.72)*.084,breathe_phase*.054,0.,0.,1.02)
    m.hero.get_node("head").rotation.y=-.123+.092*sin(t*.71)
    m.hero.get_node("head").rotation.x=-.051+sin(t*1.41)*.034
    var wave=pow(maxf(0.,sin(t*1.26)),3.)
    m.hero.get_node("arm1").rotation.z=.37+wave*(1.9+sin(t*12.)*.316)
    m.hero.get_node("arm1").rotation.x=-.27-.32*wave
    m._blob(m.shell_shadow,pos,1.41)
    cam.position=Vector3(-2.01+.194*sin(t*.37),1.25+.12*sin(t*.46),-11.958-.093*cos(t*.61))
    cam.look_at(Vector3(-.06,1.455,-17.371))
    cam.rotate_y(.265)
    cam.fov=51.3+sin(t*.53)*.94

func hands(active,sim,dt):
    var dim=cam.get_viewport().get_visible_rect().size
    var aspect=dim.x/maxf(1,dim.y)
    var fy=tan(deg_to_rad(cam.fov*.5))
    var fx=fy*clampf(aspect,.46,2.15)
    var i=0
    for side in [-1,1]:
        var arm=fists[i]
        i+=1
        arm.visible=active
        if not active:continue
        var slide=sin(swing)*run*side
        var raise=jump_weight*(1. if side==1 else -.18)
        var hit=punch if side==punch_side else 0.
        var height=0.356
        var offset=Vector3(
            (side*(.66-.057*slide-.118*raise-hit*.17)*fx + look_damping.x)*height,
            (-.81+(.16*slide+.023*sin(clock*2.11+side)+.057*land-.05*kick)*intensity
            +raise*.164+hit*.209+.048*bop+look_damping.y)*fy*height,
            -height-.04*slide*intensity-hit*.177-.036*raise)
        var size=.411*fy/.69*(1. if sim.state==0 else 1.074)*clampf(aspect*.67+.343,.69,1.)
        var tilt=Vector3(.34+.165*slide*intensity+.417*raise-.245*hit,
            side*(.41+.09*slide*intensity+.145*hit),side*(.3+.117*slide*intensity-.39*raise))
        if sim.course.underwater:
            var sweep=sin(stroke*PI)
            var push=.5-.5*cos(stroke*TAU)
            offset.x+=side*(.118*sweep-.079)*height*fx
            offset.y+=(.127-.093*push+.033*sin(clock*2.4))*height*fy
            offset.z-=.054*sweep
            tilt.x-=.33+.36*sweep
            tilt.z+=side*(.29-.67*push)
        arm.transform=Transform3D(Basis.from_euler(tilt).scaled_local(Vector3(side*size,size,size)*.322),offset*.322)
        arm.get_child(1).material_override=island.art.paint["Flame" if sim.state==2 else "Fist"]
        var flash=1. if sim.invincible>2. or (sim.invincible>0 and sin(sim.world_time*24)>.0) else .0
        for mesh in arm.get_children():
            mesh.set_instance_shader_parameter("flash",flash)

func frame(sim,dt,alpha,mode):
    clock+=dt
    if mode in ["menu","levels","options"]:
        at_title(clock)
        return
    var a=sim.player
    var pos=a.prev.lerp(a.p,alpha)
    if sim.status in ["goal","won"]:
        ending(sim)
        return
    if sim.status in ["dead","over"]:
        var t=sim.phase if sim.status=="dead" else 2.4
        hands(false,sim,dt)
        cam.position=start_pos+Vector3.UP*(.79*sin(minf(t,1.0)*PI)-.45*smoothstep(.35,1.45,t))
        cam.rotation=start_rot+Vector3(.25,0,.225)*smoothstep(.0,.97,t)*intensity
        cam.fov=lerpf(start_fov,77.,smoothstep(0,.66,t))
        return
    look_damping*=exp(-dt*11.)
    delay=maxf(0,delay-dt)
    var forward=Vector3(-sin(yaw),0,-cos(yaw))
    var speed=Vector2(a.v.x,a.v.z).length()
    run=lerpf(run,clampf(speed/7.,0,1.1) if a.grounded else .0,1.-exp(-dt*9.3))
    jump_weight=lerpf(jump_weight,1. if not a.grounded and a.v.y>-.6 else .0,1.-exp(-dt*8.6))
    swing+=dt*(2.21*speed+1.1)
    if a.grounded and speed>1. and sim.status=="play" and not sim.course.underwater:
        if foot!=floori(swing/PI):
            sim.event("foot",pos,run)
            foot=floori(swing/PI)
    var desired=a.height-.149
    eye=lerpf(eye,desired,1.-exp(-dt*15.1))
    var head=Vector3(.018*sin(swing)*run,.014*cos(swing*2.)*run-.138*land+.041*kick-.056*bop+.007*sin(clock*2.22),0)*intensity
    head.y+=eye
    # Look a little toward the next landing. Mouse pitch always has priority.
    var auto=.0
    if sim.status=="play":
        var at=pos+forward*3.92
        var floor_level=sim.course.floor_below(at,sim.underground)
        if floor_level< -4:floor_level=pos.y-2.
        if a.p.y>.18 or not a.grounded:
            auto=-clampf((pos.y-floor_level)*.084+maxf(-a.v.y*.003,0),-.08,.401)
            if a.grounded and not sim.underground:auto=minf(auto,-.147)
        if sim.underground and pos.y<3 and -pos.z<5:auto=.283
        if sim.can_warp():auto=-.318
        elif sim.course.underwater:
            var s=-pos.z
            if s<241.:auto=clampf((5.52-pos.y)*.112,-.16,.22)
            elif s<250.:auto=clampf((1.37-pos.y)*.123,-.34,.0)
            else:auto=clampf((2.44-pos.y)*.111,-.34,.16)
        if sim.stage>1 and not sim.underground and not sim.course.underwater:
            if a.grounded and sim.stage==3:
                auto=minf(auto,-.122)
            if not a.grounded and a.v.y<2.:
                auto=minf(auto,-.286)
            if sim.stage==4 and -pos.z>145 and a.grounded:auto=.04
        if pos.y<.2 and a.grounded:
            for obstacle in sim.course.nearby(pos.z-1.42,sim.underground):
                if absf(obstacle.p.x-pos.x)<obstacle.w+.12 and obstacle.top>=2. and obstacle.kind in ["Dock","Step"] and obstacle.p.z<pos.z and forward.z<-.5:
                    auto=maxf(auto,.212)
        if absf(pitch)>.56 or delay>0:auto=0.
    follow=lerpf(follow,auto*minf(1.,intensity*1.32),1.-exp(-dt*5.82))
    var roll=(-.008*cos(swing)*run+.015*Vector2(a.v.x,a.v.z).rotated(yaw).x/8.+.009*bop)*intensity
    var aim=clampf(pitch+follow,-1.42,1.42)
    if sim.status in ["enter","exit","emerge"]:
        var portion=smoothstep(.0,.53,sim.phase)
        yaw=lerp_angle(start_rot.y,0.,portion)
        aim=lerpf(pipe_look,(-1.39 if sim.status=="enter" else .09),portion)
        if sim.status=="emerge":aim=lerpf(.442,.017,smoothstep(.24,1.259,sim.phase))
    cam.position=pos+head
    cam.rotation=Vector3(aim,yaw,roll)
    var fov=base_fov+(clampf(speed-6.,0.,4.)*1.62+kick*2.-land*1.62+(2.2 if sim.invincible>0 else 0.))*intensity
    cam.fov=lerpf(cam.fov,fov,1.-exp(-dt*7.))
    hands(sim.status=="play",sim,dt)
    stroke=move_toward(stroke,.0,dt/.345)
    land*=exp(-dt*13.)
    kick*=exp(-dt*8.45)
    bop*=exp(-dt*11.41)
    punch=move_toward(punch,0.,dt*4.44)

func ending(sim):
    var t=sim.phase if sim.status=="goal" else 10.
    for arm in fists:arm.visible=false
    var at=sim.player.p
    if sim.stage==2 and sim.flag_bonus==0:
        cam.position=Vector3(1.6,11.86,-157.)
        cam.look_at(Vector3(-2.4,8.85,-166.))
        cam.fov=65.
        return
    if sim.stage==4:
        var pull=smoothstep(.04,1.81,t)
        var turn=smoothstep(1.52,3.33,t)
        var reveal=smoothstep(3.21,6.1,t)
        var close=Vector3(5.43+1.62*pull,3.63+1.13*pull,-186.66-pull*1.11)
        var far=Vector3(4.15+1.25*reveal,2.67+1.41*reveal,at.z+5.25+1.61*reveal)
        var focus=Vector3(0.,clampf(sim.guardian.p.y+.91,.42,4.2),-178.4)
        if sim.launched:
            close=Vector3(5.89,2.17,-178.4)
            focus=Vector3(0.,1.16,-184.1)
        cam.position=close.lerp(far,turn)
        var gaze=focus.lerp(at+Vector3(-2.44*reveal,1.43+1.05*reveal,-1.7),turn)
        cam.look_at(gaze)
        cam.fov=57.8+7.13*sin(PI*turn)
        return
    # Follow the jump through the gantry, then reveal the illuminated station.
    var a=smoothstep(0.,1.95,t)
    var b=smoothstep(1.84,4.14,t)
    var c=smoothstep(3.12,6.6,t)
    var d=smoothstep(4.,6.,t)
    cam.position=Vector3(1.05+1.44*a+2.55*b+.88*c,maxf(2.98,at.y+1.432)+.687*b+3.1*c,-194.84+.693*a-.75*b-1.46*c)
    var gaze=Vector3(-.13,lerpf(at.y+1.152,5.57,d),at.z-(.13+1.064*b))
    var end=6.46+sim.fireworks*.284
    var side=smoothstep(end-1.,end,t)
    gaze+=Vector3(-3.16,-.54,1.55)*side
    if sim.stage==3:
        cam.position+=Vector3(.4,2.17,6.25)*c
        gaze+=Vector3(-1.54*side,1.88,-1.16)*c
    if t<.24:gaze.y+=.16
    cam.look_at(gaze)
    cam.fov=lerpf(46.4,68.6,c)
