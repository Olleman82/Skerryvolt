extends RefCounted

# Fixed-rate simulation. There is deliberately no dependency on a viewport,
# graphics, audio, or the real-time clock. Gamepad, mouse and replays use the
# same inputs and collision rules.
const Course = preload("res://src/course.gd")
const STEP = 1.0/120.0
const JUMP = 14.95
const GRAVITY = 23.45
const SPEED = 6.18
const SPRINT = 9.18
const CHAINS = [100,200,400,800,1000,2000,4000,8000]
const PLAIN=0
const SUPER=1
const FIRE=2

class Body:
    var home:Vector3
    var p := Vector3.ZERO
    var prev := Vector3.ZERO
    var v := Vector3.ZERO
    var grounded := false
    var radius: float
    var height: float
    var kind: String
    var node
    var blob
    var gone := false
    var dead := 0.0
    var flip := false
    var active := false
    var age := 0.0
    var delay := 0.0
    var source_y := 0.0
    var phase := 0.0
    var facing := 0.0
    var chain := 0
    var cooldown := 0.0
    var ceiling := false
    var obstacle := false
    func _init(name:String,pos:Vector3,w:float,h:float,velocity:=Vector3.ZERO):
        home=pos
        kind=name
        p=pos
        prev=p
        radius=w
        height=h
        v=velocity

var course=Course.new()
var coast=course
var stage:=1
var entry:Dictionary={}
var next_stage:=2
var route:=""
var gate={}
var destination:=Vector3.ZERO
var found:=0
var guardian:Body
var hp:=0
var warned:=false
var launched:=false
var battle_time:=0.
var attack_in:=0.
var embers:Array[Body]=[]
var swim_delay:=0.
var swims:=0
var pearl_taken:=false
var went_high:=false
var collection_done:=false
var player:Body
var foes: Array[Body]=[]
var drops: Array[Body]=[]
var shots: Array[Body]=[]
var events: Array = []
var status := "play"
var phase := 0.0
var world_time := 0.0
var timer := 400.0
var elapsed := 0.0
var invincible := 0.0
var immunity := 0.0
var cooldown := 0.0
var state := PLAIN
var score := 0
var coins := 0
var lives := 3
var underground := false
var checkpoint := false
var warp := false
var secret := false
var vault_count := 0
var chain := 0
var star_chain := 0
var jump_buffer := 0.0
var coyote := 0.0
var rise := false
var crouch := false
var since_jump := 0.0
var y_before := 0.0
var facing := Vector3.FORWARD
var flag_bonus := 0
var flag_height := 0.0
var fireworks := 0
var tally := 0
var hurry := false
var approach := Vector3.ZERO
var route_time := 0.0
var death_cause := ""
var last_block
var kills := 0
var journal
var medals:=0
var last_safe=Vector3.ZERO
var last_bay=-1
var visited:=0

func _init():
    begin()

func begin(number:=1,carry:Dictionary={}):
    stage=clampi(number,1,4)
    if course.stage!=stage:
        course=coast if stage==1 else Course.new(stage)
    entry=carry.duplicate()
    next_stage=stage+1
    score=int(entry.get("score",0))
    coins=int(entry.get("coins",0))
    lives=int(entry.get("lives",3))
    elapsed=0
    checkpoint=false
    secret=false
    warp=false
    kills=0
    medals=0
    visited=0
    found=0
    collection_done=false
    pearl_taken=false
    route=""
    went_high=false
    course.trails.reset()
    for token in course.gold+course.rings:
        token.taken=false
    respawn()
    state=int(entry.get("state",PLAIN))
    player.height=1.05 if state==PLAIN else 1.81
    entry=carry_over()

func carry_over() -> Dictionary:
    return {"score":score,"coins":coins,"lives":lives,"state":state}

func route_key() -> String:
    if stage==1:return "warp" if warp else "land"
    return str(stage)+"-"+route_label()

func route_label() -> String:
    match stage:
        1:return "Spark vault shortcut" if warp else "Coastal run"
        2:return route if route!="" else "Crystal Works"
        3:return "All 23 sparks" if found==23 else "Cloud Orchard"
        _:return "Guardian defeated" if launched else "Grid restart"

func respawn():
    # Checkpoints are on fixed ground, clear of gaps and early enemies.
    player=Body.new("K-7",course.respawn_at if checkpoint else Vector3(0,0,-2.6),.282,1.05)
    player.grounded=true
    last_safe=player.p
    last_bay=-1
    course.reset()
    foes.clear()
    drops.clear()
    shots.clear()
    events.clear()
    var i=0
    for start in course.spawns:
        if not checkpoint or start[0]>course.checkpoint_s+3.:
            var kind=start[3] if start.size()>3 else "Pincer"
            var tall_bot=kind in ["Cycler","Glider"]
            var enemy=Body.new(kind,Vector3(start[1],start[2],-start[0]),.358,1.44 if tall_bot else .942,Vector3(0,0,1.55 if tall_bot else 1.4))
            enemy.phase=i*1.325
            if kind=="Vent":
                enemy.v=Vector3.ZERO
                enemy.height=1.34
                enemy.p.y-=1.51
            if kind=="Glider":enemy.v=Vector3.ZERO
            foes.append(enemy)
        i+=1
    underground=false
    gate={}
    destination=Vector3.ZERO
    swim_delay=0.
    swims=0
    warned=false
    launched=false
    hp=5 if stage==4 else 0
    guardian=Body.new("Guardian",Vector3(0,0,-172.),1.16,2.88) if stage==4 else null
    battle_time=0.
    attack_in=1.32
    embers.clear()
    status="play"
    phase=0
    world_time=0
    timer=400 if stage<3 else 300
    vault_count=0
    chain=0
    star_chain=0
    invincible=0
    immunity=0
    cooldown=0
    state=PLAIN
    crouch=false
    coyote=0
    jump_buffer=0
    rise=false
    since_jump=99
    hurry=false
    last_block=null
    flag_height=0
    flag_bonus=0
    fireworks=0
    event("spawn",player.p)

func event(key:String,p:=Vector3.ZERO,n=0):
    events.append([key,p,n])

func prize(points:int,at:Vector3):
    score+=points
    event("points",at,points)

func coin_at(at:Vector3):
    coins+=1
    prize(200,at)
    if coins>=100:
        lives+=1
        coins-=100
        event("life",at)
    event("coin",at)

func combo(rank:int,p:Vector3):
    if rank>=CHAINS.size():
        lives+=1
        event("life",p)
    else:
        prize(CHAINS[rank],p)

func die(cause:String):
    if status!="play":
        return
    death_cause=cause
    lives-=1
    event("die",player.p,cause)
    status="dead"
    phase=0
    player.v=Vector3.ZERO
    invincible=0

func hurt():
    if immunity>0 or invincible>0 or status!="play":
        return
    if state==PLAIN:
        die("enemy")
    else:
        state=PLAIN
        player.height=1.05
        immunity=2.1
        player.v*=.42
        event("hurt",player.p)

func collect(thing):
    thing.gone=true
    match thing.kind:
        "Spare":
            lives+=1
            secret=true
            event("life",thing.p+Vector3.UP)
        "Shield","Pulse":
            state=maxi(state,SUPER if thing.kind=="Shield" else FIRE)
            event("power",thing.p,state)
            prize(1000,thing.p+Vector3.UP)
        "Surge":
            invincible=10.6
            star_chain=0
            prize(1000,thing.p+Vector3.UP)
            event("star",thing.p)

func defeat(foe:Body,flipped:bool,points:int):
    if foe.dead>0 or foe.gone:return
    kills+=1
    foe.dead=.6 if flipped else .33
    foe.flip=flipped
    foe.v=Vector3(.68,6.6,-2) if flipped else Vector3.ZERO
    event("kick" if flipped else "stomp",foe.p)
    if points>0:prize(points,foe.p+Vector3.UP)

func hit(b):
    if b.gone or b.bump>0.0:return
    if b.hidden:
        b.hidden=false
    var p=b.p+Vector3.UP
    last_block=b
    b.bump=.184
    event("bump",b.p)
    for f in foes:
        if f.gone or f.dead>0:continue
        if absf(f.p.y-b.top)<.18 and b.overlaps(f.p,.41):
            defeat(f,true,100)
    for d in drops:
        if d.delay<=0 and b.overlaps(d.p,.28) and absf(d.p.y-b.top)<.18:
            d.v.y=6
            d.v.z*=-1
    if b.kind=="Used":
        return
    if b.loot!="":
        b.discharge=1.
        event("discharge",b.p+Vector3.UP*.5)
    b.hits+=1
    match b.loot:
        "coin","multi","hidden":
            coin_at(p+Vector3.UP*.91)
            event("pop",p)
            if b.loot=="multi" and b.deadline<0:
                b.deadline=world_time+4.25
            if b.loot!="multi" or b.hits>=10 or world_time>b.deadline:
                b.kind="Used"
        "power","Spare","Surge":
            var item=b.loot
            if item=="power":
                item="Shield" if state==PLAIN else "Pulse"
            var d=Body.new(item,b.p,.3,1.0)
            d.delay=.63
            d.source_y=b.bottom
            drops.append(d)
            b.kind="Used"
            event("reveal",p,item)
        _:
            if state!=PLAIN:
                b.gone=true
                score+=50
                event("break",b.p+Vector3.UP*.5)

func _blocked(a:Body, axis:int, value:float, near:Array) -> bool:
    var next=a.p
    next[axis]=value
    for o in near:
        if o.hidden or o.gone or o.top<=a.p.y+.004 or o.bottom>=a.p.y+a.height-.004:
            continue
        if o.overlaps(next,a.radius):
            # A foot can leave a ledge before the whole body clears the lip.
            # Never impede a motion out of the solid when this happens.
            if o.overlaps(a.p,a.radius) and absf(value-o.p[axis])>=absf(a.p[axis]-o.p[axis]):
                continue
            return true
    if next.y<-.01 and course.surface(next,underground,a.radius*.53):
        return true
    return false

func move(a:Body,dt:float):
    var near=course.nearby(a.p.z,underground)
    a.obstacle=false
    a.ceiling=false
    a.grounded=false
    a.prev=a.p
    if absf(a.v.x)>.0001:
        var x=a.p.x+a.v.x*dt
        if _blocked(a,0,x,near):
            a.v.x=0
            a.obstacle=true
        else:
            a.p.x=clampf(x,-Course.VAULT_LIMIT,Course.VAULT_LIMIT) if underground else x
            if course.underwater:
                # Keep swimmers within the reef walls, including the loop bay.
                a.p.x=clampf(a.p.x,-6.14 if -a.p.z>256. else -3.22,3.22)
    if absf(a.v.z)>.0001:
        var z=a.p.z+a.v.z*dt
        if _blocked(a,2,z,near):
            a.v.z=0
            a.obstacle=true
        else:
            if underground:a.p.z=clampf(z,-14.5,-1.3)
            elif stage==2 and not course.underwater and destination.z== -175. and a==player:
                a.p.z=clampf(z,-199.,-174.)
            else:a.p.z=clampf(z,-course.limit,-229. if course.underwater else .0)
    var y=a.p.y+a.v.y*dt
    if a.v.y<=0:
        var floor_y=course.floor_below(a.p,underground,a.radius*.59)
        if a.p.y>=floor_y-.014 and y<=floor_y and floor_y>-12:
            y=floor_y
            a.v.y=0.0
            a.grounded=true
    else:
        var nearest=null
        var distance=100.0
        for o in near:
            if a.p.y+a.height>o.bottom+.02 or y+a.height<o.bottom or not o.overlaps(a.p,a.radius*.91):
                continue
            if o.hidden and a!=player:continue
            var length=(a.p.x-o.p.x)**2+(a.p.z-o.p.z)**2
            if length<distance:
                distance=length
                nearest=o
        if nearest!=null:
            y=nearest.bottom-a.height
            a.v.y=0
            a.ceiling=true
            if a==player and not underground and nearest in course.blocks:
                hit(nearest)
    a.p.y=y

func _step_player(dt,stick:Vector2,run:bool,jump:bool,held:bool,down:bool,shoot:bool):
    var a=player
    var on_floor=a.grounded
    var h=1.05 if state==PLAIN else 1.81
    crouch=down and on_floor
    if crouch:h=.78 if state==PLAIN else 1.03
    if h>a.height:
        for solid in course.nearby(a.p.z,underground):
            if solid.overlaps(a.p,a.radius) and solid.bottom>=a.p.y+a.height-.01 and solid.bottom<a.p.y+h and not solid.hidden:
                h=a.height
                crouch=true
                break
    a.height=h
    if on_floor:
        coyote=.105
        chain=0
    else:
        coyote-=dt
    jump_buffer=.145 if jump else jump_buffer-dt
    since_jump+=dt
    if course.underwater:
        swim_delay-=dt
        if swim_delay<=0 and (jump or held):
            swim_delay=.345
            a.v.y=6.9
            a.grounded=false
            event("swim",a.p)
    elif jump_buffer>0 and coyote>0:
        jump_buffer=0
        coyote=0
        a.v.y=JUMP
        since_jump=0
        rise=true
        a.grounded=false
        event("jump",a.p,state)
    if not held and rise and a.v.y>6.8 and since_jump>.115:
        a.v.y=6.8
        rise=false
    var speed=SPRINT if run else SPEED
    if course.underwater:speed*=.74
    if crouch:speed*=.32
    var desired=stick.limit_length(1)*speed
    var rate=41.0 if on_floor else 20.5
    if stick.length_squared()<.001:
        rate=47 if on_floor else 10.1
    var motion=Vector2(a.v.x,a.v.z).move_toward(desired,dt*rate)
    a.v=Vector3(motion.x,maxf(-3.76,a.v.y-14.*dt) if course.underwater else maxf(-28.5,a.v.y-GRAVITY*dt),motion.y)
    y_before=a.v.y
    move(a,dt)
    if course.underwater and a.p.y+a.height>8.6:
        a.p.y=8.6-a.height
        a.v.y=minf(.0,a.v.y)
    if a.ceiling:rise=false
    if a.grounded and not on_floor:
        event("land",a.p,clampf(-y_before/15,.1,1.5))
    if stage==1 and a.p.y< -3.08 and not underground and (absf(a.p.x)>2.35 or absf(last_safe.x)>2.32):
        # Slipping off a side trail returns K-7 to dry land. The
        # open channels along the main course still cost a life.
        event("splash",a.p)
        a.p=last_safe+Vector3.UP*.09
        a.prev=a.p
        a.v=Vector3.ZERO
        immunity=maxf(immunity,.96)
        return
    if a.p.y<(-1.64 if stage==4 else -4.25):
        die("lava" if stage==4 else "pit")
        return
    var s=-a.p.z
    if underground:
        for c in course.underground_coins:
            if c.taken:continue
            if absf(c.p.z-a.p.z)<.62 and absf(c.p.x-a.p.x)<.94 and c.p.y>a.p.y-.315 and c.p.y<a.p.y+a.height+.32:
                c.taken=true
                coin_at(c.p)
                vault_count+=1
        if s>12.47 and a.p.y<1.6 and (stick.y<-.05 or down):
            transport("exit")
        return
    if a.grounded and a.p.y<.03 and course.surface(a.p,false,-.49):
        last_safe=a.p
    if stage>1:
        explore(a)
    elif absf(a.p.x)>1.93:
        visit_trail(a)
    else:
        last_bay=-1
    if s>=course.checkpoint_s and not checkpoint and a.p.y>=0 and not course.underwater:
        checkpoint=true
        if stage>1:event("checkpoint",a.p)
    if can_warp() and down:
        gate=current_gate()
        transport("enter")
        return
    if stage==4 and s>=182. and a.p.y>=-.2 and a.p.y<=.62 and absf(a.p.x)<1.86:
        finish()
        return
    if stage<4 and not course.underwater and s>=Course.END-.48 and absf(a.p.x)<2.33 and a.p.y>=-.2:
        finish()
        return
    if shoot and state==FIRE and cooldown<=0 and shots.size()<2:
        cooldown=.226
        var f=facing.normalized()
        var shot=Body.new("Fire",a.p+Vector3.UP*(a.height*.677)+f*.21,.119,.24,f*16.3)
        shot.v.y=clampf(shot.v.y-.7,-11,11)
        shots.append(shot)
        event("fire",shot.p)

func visit_trail(a:Body):
    var trails=course.trails
    var id=trails.in_bay(a.p)
    if id<0:return
    if id!=last_bay and absf(a.p.x)>4.85:
        last_bay=id
        if not (visited & (1<<id)):
            visited|=(1<<id)
            event("bay",a.p,id)
    for c in trails.trail_coins:
        if c.taken or absf(c.p.z-a.p.z)>.74:continue
        if absf(c.p.x-a.p.x)<.74 and c.p.y>a.p.y-.42 and c.p.y<a.p.y+a.height+.41:
            c.taken=true
            coin_at(c.p)
    var ring=trails.rings[id]
    if ring.taken:return
    var v:Vector3=ring.p-a.p
    if v.x*v.x+v.z*v.z<1.22 and v.y>-.6 and v.y<a.height+.61:
        ring.taken=true
        medals+=1
        timer+=30.
        hurry=timer<=100
        prize(2000,ring.p)
        event("medal",ring.p,medals)
        if medals==trails.rings.size():
            lives+=1
            event("collection",ring.p)

func explore(a:Body):
    if pearl_visible():
        var dist=course.pearl-a.p
        if dist.x*dist.x+dist.z*dist.z<1.38 and dist.y>-.6 and dist.y<a.height+.61:
            pearl_taken=true
            lives+=1
            event("pearl",course.pearl)
    if stage==2 and a.p.y>=6.91 and -a.p.z>84. and -a.p.z<171. and a.grounded and not went_high:
        went_high=true
        event("roof",a.p)
    for coin in course.gold:
        if coin.taken or absf(coin.p.z-a.p.z)>.7:continue
        if absf(coin.p.x-a.p.x)<.84 and coin.p.y>a.p.y-.42 and coin.p.y<a.p.y+a.height+.41:
            coin.taken=true
            found+=1
            coin_at(coin.p)
            if stage==3 and found==course.gold.size() and not collection_done:
                collection_done=true
                lives+=1
                event("harvest",coin.p)
    for ring in course.rings:
        if ring.taken:continue
        var delta=ring.p-a.p
        if delta.x**2+delta.z**2<1.22 and delta.y>-.6 and delta.y<a.height+.61:
            ring.taken=true
            medals+=1
            timer+=30.
            hurry=timer<=100
            prize(2000,ring.p)
            event("medal",ring.p,medals)
            if medals==4:
                lives+=1
                event("collection",ring.p)

func pearl_visible() -> bool:
    return course.underwater and swims>=2 and not pearl_taken

func current_gate() -> Dictionary:
    if underground or not player.grounded:return {}
    if stage==1:
        if absf(player.p.y-4)<.07 and absf(-player.p.z-Course.ENTRANCE)<1.53 and absf(player.p.x)<1.5:
            return {"p":Vector3(0,4,-Course.ENTRANCE),"name":"Spark vault","to":Vector3.ZERO}
    for g in course.gates:
        var v=player.p-g.p
        if absf(v.y)<.07 and v.x*v.x+v.z*v.z<2.57:return g
    return {}

func can_warp() -> bool:
    return not current_gate().is_empty()

func transport(direction):
    phase=0
    status=direction
    approach=player.p
    player.v=Vector3.ZERO
    shots.clear()
    jump_buffer=0
    event("pipe",approach)

func emerge(at:Vector3):
    destination=at
    underground=false
    course.underwater=-at.z>226.
    if course.underwater:swims+=1
    checkpoint=checkpoint or (not course.underwater and -at.z>=course.checkpoint_s)
    status="emerge"
    phase=0
    player.p=at-Vector3.UP*2.6
    player.prev=player.p
    event("pipe",player.p)

func _step_pipe():
    var a=player
    a.prev=a.p
    if status=="enter":
        a.p=approach.lerp(gate.p,smoothstep(0,.35,phase))
        a.p.y-=3.5*smoothstep(.34,1.36,phase)
        if phase>=1.4:
            if gate.name in ["S3  Cloud Orchard","S4  Ember Keep"]:
                next_stage=4 if gate.p.x<0 else 3
                route="Sky dock to S"+str(next_stage)
                warp=true
                route_time=elapsed
                flag_bonus=0
                status="won"
                phase=0
                event("won",a.p,score)
                return
            if gate.to!=Vector3.ZERO:
                if gate.name=="Loop":
                    route="Grotto loop"
                elif gate.name=="Blue grotto":
                    warp=true
                    route="Blue grotto"
                elif route=="":route="Daylight exit"
                emerge(gate.to)
                return
            underground=true
            route="Spark vault"
            warp=true
            a.p=Vector3(0,7.3,-1.98)
            a.prev=a.p
            a.grounded=false
            status="play"
            phase=0
            event("cellar",a.p)
    elif status=="exit":
        a.p=approach.lerp(Vector3(0,0,-15),smoothstep(0,1.04,phase))
        if phase>=1.05:
            emerge(course.open_exit)
    else:
        a.p.y=lerpf(destination.y-2.6,destination.y,smoothstep(.05,1.37,phase))
        if phase>=1.4:
            a.grounded=true
            status="play"
            phase=0
            if stage==2:immunity=maxf(1.05,immunity)
            vault_count=vault_count if gate.get("name","")=="Spark vault" else 0
            event("surface",a.p)

func _touch(other:Body,extra:=.0) -> bool:
    var a=player
    if other.p.y>a.p.y+a.height+.035 or other.p.y+other.height<a.p.y-.04:
        return false
    return (a.p.x-other.p.x)**2+(a.p.z-other.p.z)**2 < (other.radius+a.radius+extra)**2

func _contact(b:Body,held:bool):
    if b.cooldown>0 or not _touch(b,.065) or status!="play":return
    if invincible>0:
        defeat(b,true,0)
        combo(star_chain,b.p+Vector3.UP)
        star_chain+=1
        return
    var top=b.p.y+b.height
    var stomp=y_before<0 and player.prev.y>=top-.36 and not player.grounded
    if b.kind=="Rotor" and absf(b.v.z)<.1:
        b.v.z=12.1*signf(b.p.z-player.p.z-.001)
        b.chain=1
        b.cooldown=.195
        event("kick",b.p)
        prize(400,b.p+Vector3.UP)
        return
    if not stomp:
        hurt()
        return
    player.p.y=maxf(top,player.p.y)
    player.v.y=13.7 if held else 9.04
    player.grounded=false
    coyote=0.0
    rise=false
    combo(chain,b.p+Vector3.UP)
    chain+=1
    if b.kind=="Glider":
        b.kind="Cycler"
        b.v=Vector3(0,0,1.55)
        b.cooldown=.25
        event("stomp",b.p)
    elif b.kind=="Pincer":
        defeat(b,false,0)
    else:
        b.kind="Rotor"
        b.v.z=0
        b.height=.585
        b.cooldown=.19
        b.age=0
        event("stomp",b.p)

func _step_enemies(dt:float,held:bool):
    for b in foes:
        if b.gone:continue
        if b.dead>0:
            b.dead-=dt
            if b.flip:
                b.p+=b.v*dt
                b.v.y-=34*dt
            if b.dead<=0:b.gone=true
            continue
        if absf(player.p.z-b.p.z)<15.5:b.active=true
        if not b.active or absf(player.p.z-b.p.z)>40:continue
        b.age+=dt
        b.cooldown-=dt
        if b.kind=="Vent":
            b.prev=b.p
            var safe=absf(player.p.z-b.home.z)<1.97 and absf(player.p.x-b.home.x)<1.95 and player.p.y>=b.home.y-.15
            var rise_up=smoothstep(-.4,.58,sin(b.age*1.83+b.phase))
            if safe and b.p.y<b.home.y-1.08:rise_up=0.
            b.p.y=move_toward(b.p.y,b.home.y-1.51+1.52*rise_up,dt*3.1)
            if b.p.y>b.home.y-1.22 and _touch(b,.08):
                if invincible>0:defeat(b,true,200)
                else:hurt()
            continue
        if b.kind=="Glider":
            b.prev=b.p
            b.p=b.home+Vector3(sin(b.age*1.9+b.phase)*1.48,.93*sin(b.age*3.+b.phase),.57*sin(b.age*1.31))
            _contact(b,held)
            continue
        var speed=b.v.z
        if stage==3 and b.kind=="Cycler" and b.grounded:
            if course.floor_below(b.p+Vector3(0,0,.4*signf(speed)),false)<b.p.y-.21:
                b.v.z=-speed
                speed=-speed
        b.v.y=maxf(-24,b.v.y-GRAVITY*dt)
        move(b,dt)
        var old_phase=b.phase
        b.phase+=dt*absf(speed)*5.58
        if b.grounded and b.p.distance_squared_to(player.p)<32.:
            if b.kind=="Rotor":
                if floori(b.phase/(PI*4.))!=floori(old_phase/(PI*4.)):
                    event("spin",b.p)
            elif floori(b.phase/PI)!=floori(old_phase/PI):
                event("patter" if b.kind=="Pincer" else "clack",b.p)
        if b.obstacle:
            b.v.z=-speed
            if b.kind=="Rotor":
                event("bump",b.p)
        if b.p.y<-4.1:
            b.gone=true
            continue
        if b.kind=="Rotor":
            if absf(b.v.z)>1:
                for f in foes:
                    if f==b or f.gone or f.dead>0:continue
                    if f.p.distance_squared_to(b.p)<.8:
                        defeat(f,true,0)
                        combo(b.chain,f.p+Vector3.UP)
                        b.chain+=1
            elif b.age>8.5:
                b.kind="Cycler"
                b.v.z=1.55
                b.height=1.44
        _contact(b,held)
    # Pairs reverse on contact. The approaching test prevents repeated reversals.
    for i in foes.size():
        var a=foes[i]
        if a.gone or a.dead>0 or not a.active or a.kind in ["Rotor","Glider","Vent"]:continue
        for j in range(i+1,foes.size()):
            var b=foes[j]
            if b.gone or b.dead>0 or not b.active or b.kind in ["Rotor","Glider","Vent"]:continue
            if absf(a.p.z-b.p.z)<.795 and absf(a.p.y-b.p.y)<.6 and (a.p.z-b.p.z)*(a.v.z-b.v.z)<0:
                a.v.z*=-1
                b.v.z*=-1

func _step_drops(dt):
    for b in drops:
        if b.gone:continue
        b.age+=dt
        if b.delay>0:
            b.prev=b.p
            b.delay=maxf(0,b.delay-dt)
            b.p.y=b.source_y+smoothstep(.0,.63,.63-b.delay)
            if b.delay<=0 and b.kind!="Pulse":
                b.v.z=-4.4 if b.kind=="Surge" else -2.36
            if b.delay>.33:continue
        else:
            var speed=b.v.z
            b.v.y-=GRAVITY*dt
            move(b,dt)
            if b.obstacle:b.v.z=-speed
            if b.grounded and b.kind=="Surge":b.v.y=10.3
        if _touch(b,.255):
            collect(b)
        if b.p.y< -3.2:b.gone=true

func _step_shots(dt):
    for i in range(shots.size()-1,-1,-1):
        var b=shots[i]
        b.age+=dt
        b.v.y-=27*dt
        move(b,dt)
        if b.grounded:b.v.y=6.21
        var popped=b.obstacle or b.ceiling or b.age>1.085 or b.p.y<-1.2 or absf(b.p.x)>=30.
        if hp>0 and not popped and absf(b.p.z-guardian.p.z)<1.12 and absf(b.p.x-guardian.p.x)<1.38 and b.p.y+.25>guardian.p.y and b.p.y<guardian.p.y+guardian.height:
            hp-=1
            popped=true
            guardian.cooldown=.17
            event("damage",guardian.p,hp)
            if hp<=0:
                launched=true
                guardian.v=Vector3(1.,6.,-.8)
                embers.clear()
                prize(5000,guardian.p+Vector3.UP*3)
                event("kick",guardian.p)
        for f in foes:
            if f.dead>0 or f.gone:continue
            if absf(b.p.z-f.p.z)<.52 and absf(b.p.x-f.p.x)<.49 and b.p.y<f.p.y+f.height and b.p.y+.28>f.p.y:
                defeat(f,true,200)
                popped=true
                break
        if popped:
            shots.remove_at(i)
            event("burst",b.p)

func step_machinery(dt):
    var carried=null
    if player.grounded:
        for lift in course.lifts:
            if absf(lift.body.top-player.p.y)<.01 and lift.body.overlaps(player.p,.167):
                carried=lift
                break
    course.animate(world_time)
    if carried!=null:
        player.p+=carried.delta
        player.p.y=carried.body.top
    elif player.v.y<=0:
        for lift in course.lifts:
            var o=lift.body
            if o.top>player.p.y and o.top-lift.delta.y<=player.p.y+.01 and o.overlaps(player.p,.167):
                player.p.y=o.top
                player.grounded=true
                player.v.y=.0

func move_guardian(dt):
    guardian.prev=guardian.p
    guardian.cooldown=maxf(0.,guardian.cooldown-dt)
    if hp<=0:
        if guardian.p.y>-9.:
            guardian.p+=guardian.v*dt
            guardian.v.y-=20.*dt
        return
    if -player.p.z<142. and not warned:return
    if not warned:
        warned=true
        event("alarm",guardian.p)
    battle_time+=dt
    var leap=fmod(battle_time,3.8)
    guardian.p=Vector3(.93*sin(battle_time*1.67),3.12*sin(PI*clampf((leap-2.28)/1.31,0.,1.)),-172.+sin(battle_time*1.18)*1.98)
    if _touch(guardian,.14):hurt()
    attack_in-=dt
    if attack_in<=0:
        var delta=player.p-guardian.p
        var x=clampf(delta.x/maxf(1.,absf(delta.z)),-.41,.41)
        var spit=guardian.p+Vector3(0,1.22,1.05)
        var ball=Body.new("Ember",spit,.37,.56,Vector3(x,0.,1.).normalized()*7.45)
        ball.source_y=.49 if floori(battle_time/2.68)%2==0 else 1.38
        embers.append(ball)
        attack_in=2.68
        event("spit",spit)
    for i in range(embers.size()-1,-1,-1):
        var ball=embers[i]
        ball.prev=ball.p
        ball.p+=ball.v*dt
        ball.p.y=move_toward(ball.p.y,ball.source_y,3.*dt)
        if _touch(ball,.03):
            hurt()
            embers.remove_at(i)
        elif -ball.p.z<134. or absf(ball.p.x)>5.:embers.remove_at(i)

func keep_hazards(dt):
    for arm in course.rotors:
        if absf(player.p.z-arm.p.z)>4.4:continue
        for p in arm.points:
            var dy=clampf(p.y-player.p.y,.12,player.height-.12)
            if (player.p+Vector3.UP*dy).distance_squared_to(p)<.236:
                hurt()
                break
    move_guardian(dt)

func finish():
    status="goal"
    phase=0
    player.v=Vector3.ZERO
    approach=player.p
    flag_height=clampf(player.p.y+player.height*.62,1.38,10.48)
    if flag_height>7.75:flag_bonus=5000
    elif flag_height>6.25:flag_bonus=2000
    elif flag_height>4.5:flag_bonus=800
    elif flag_height>2.9:flag_bonus=400
    else:flag_bonus=100
    if stage==4:
        flag_bonus=5000 if launched else 2500
        embers.clear()
        event("switch",player.p)
    score+=flag_bonus
    invincible=0
    route_time=elapsed
    timer=ceilf(timer)
    tally=int(timer)
    fireworks=1+medals
    if stage==4:fireworks=5
    event("goal",player.p,flag_bonus)

func _step_goal(dt:float):
    var a=player
    a.prev=a.p
    if stage==4:
        if not launched:
            if phase<1.24:
                # Connect the induction rail, then recall the sentry.
                guardian.p.y=move_toward(guardian.p.y,0.,dt*5.)
            else:
                guardian.p.y=12.4*smoothstep(1.24,2.77,phase)
                if phase-dt<1.24:event("recharge",guardian.p)
        if launched and guardian.p.y> -9.:
            guardian.p+=guardian.v*dt
            guardian.v.y-=20.*dt
        a.p=approach.lerp(Vector3(0,0,-184),smoothstep(0.,.6,phase))
        a.p.z-=smoothstep(1.98,5.49,phase)*10.4
    elif phase<1.18:
        var ratio=smoothstep(.0,1.18,phase)
        a.p=approach.lerp(Vector3(0,0,-Course.END-1.11),ratio)
        a.p.y+=sin(ratio*PI)*1.23
    else:
        a.p=Vector3(0,0,-Course.END-1.11-minf(4.43,(phase-1.18)*1.47))
    if phase>=3.06:
        var remain=maxi(0,tally-int((phase-3.06)*164))
        if remain<int(timer):
            score+=(int(timer)-remain)*50
            if int(timer)/14!=remain/14:event("tally",player.p)
            timer=remain
    for i in fireworks:
        var cue=5.42+i*.284
        if phase-dt<cue and phase>=cue:
            event("firework",Vector3((-1 if i%2 else 1)*(4.1+sin(i*7)),8.27+cos(i*4)*.78,-197. if stage==4 else -205.6),i)
            score+=500
    if phase>6.46+fireworks*.284:
        status="won"
        phase=0
        event("won",a.p,score)

func tick(stick:=Vector2.ZERO,run:=false,jump:=false,held:=false,down:=false,shoot:=false):
    if journal!=null and status not in ["won","over"]:
        journal.capture(stick,run,jump,held,down,shoot,facing)
    var dt=STEP
    phase+=dt
    if status=="dead":
        if phase>=2.06:
            if lives>0:
                respawn()
            else:
                status="over"
                phase=0
                event("over",player.p)
        return
    if status=="goal":
        _step_goal(dt)
        return
    if status in ["enter","exit","emerge"]:
        elapsed+=dt
        _step_pipe()
        return
    if status!="play":
        return
    elapsed+=dt
    world_time+=dt
    timer-=dt*2.445
    if timer<=100 and not hurry:
        hurry=true
        event("hurry",player.p)
    if timer<=0:
        timer=0
        die("time")
        return
    invincible=maxf(0,invincible-dt)
    immunity=maxf(0,immunity-dt)
    cooldown-=dt
    for b in course.blocks:
        if b.bump>0:b.bump=maxf(0,b.bump-dt)
        if b.discharge>0:b.discharge=maxf(0.,b.discharge-dt/.46)
    if not underground and stage>1:step_machinery(dt)
    _step_player(dt,stick,run,jump,held,down,shoot)
    if status!="play" or underground:return
    _step_enemies(dt,held)
    _step_drops(dt)
    _step_shots(dt)
    if stage==4 and status=="play":keep_hazards(dt)
