extends SceneTree

const Sim=preload("res://src/simulation.gd")
var passed=0
var failed=0
func check(ok,label):
    if ok:
        passed+=1
    else:
        failed+=1
        printerr("FAIL  ",label)

func at(s,p):
    s.player.p=p
    s.player.prev=p
    s.player.grounded=true
    s.player.v=Vector3.ZERO

func wait_for(s,seconds):
    for i in roundi(seconds*120):
        s.tick()

func portals(s):
    s.begin(2)
    for gate in s.course.gates:
        s.begin(2)
        at(s,gate.p)
        s.course.underwater=gate.p.z<-220
        check(s.can_warp(),"pipe usable "+str(gate))
        s.tick(Vector2.ZERO,false,false,false,true)
        check(s.status=="enter","began descent "+str(gate))
        wait_for(s,1.42)
        if gate.name=="Spark vault":
            check(s.underground,"vault transfer")
            at(s,Vector3(0,0,-12.63))
            s.tick(Vector2.UP)
            wait_for(s,2.52)
            check(s.status=="play" and not s.underground and s.player.p.is_equal_approx(s.course.open_exit),"vault return")
        elif gate.name in ["S3  Cloud Orchard","S4  Ember Keep"]:
            check(s.status=="won" and s.next_stage==int(gate.name[1]),"warp destination")
        else:
            wait_for(s,1.5)
            check(s.status=="play" and s.player.p.distance_to(gate.to)<.02,"pipe destination "+str(s.player.p)+" vs "+str(gate))
            check(s.course.underwater==(gate.name in ["Blue grotto","Loop"]),"underwater state")

func challenges(s):
    s.begin(2)
    at(s,Vector3(0,3,-73))
    check(not s.can_warp(),"a vent is not a travel pipe")
    s.tick(Vector2.ZERO,false,false,false,true)
    check(s.status=="play","crouching on a vent")
    s.begin(2)
    at(s,Vector3(0,2,-53))
    s.tick(Vector2.ZERO,false,false,false,true)
    var before=s.timer
    wait_for(s,1.27)
    check(s.timer==before and not s.underground,"do not spend time inside the pipe")
    wait_for(s,.2)
    check(s.underground and s.course.underground_coins.size()==19,"second vault")
    s.begin(2)
    s.emerge(Vector3(0,2,-233))
    wait_for(s,1.44)
    check(not s.pearl_visible(),"no pearl on first lap")
    for i in 168:s.tick(Vector2.ZERO,false,false,true)
    check(s.player.p.y>3.64 and s.player.p.y+s.player.height<=8.61,"hold to swim")
    wait_for(s,3.)
    check(s.player.grounded,"sink to the bottom")
    s.emerge(Vector3(0,2,-233))
    wait_for(s,1.44)
    check(s.pearl_visible(),"reveal pearl on return")
    at(s,s.course.pearl-Vector3.UP*.42)
    s.explore(s.player)
    s.explore(s.player)
    check(s.lives==4 and not s.pearl_visible(),"claim pearl once")
    s.emerge(Vector3(0,2,-233))
    wait_for(s,1.44)
    check(not s.pearl_visible() and s.lives==4,"no pearl farming")
    s.respawn()
    check(s.swims==0 and s.pearl_taken and not s.pearl_visible(),"life bonus survives death")
    s.begin(2)
    check(s.swims==0 and not s.pearl_taken,"fresh pearl on restart")
    s.emerge(Vector3(0,2,-175))
    wait_for(s,1.45)
    for i in 250:s.tick(Vector2.DOWN)
    check(s.checkpoint and -s.player.p.z>=174.,"no backtracking into hidden mine")
    s.begin(3)
    var flyer=s.foes[1]
    at(s,flyer.p+Vector3.UP*flyer.height)
    s.player.grounded=false
    s.y_before=-1.
    s._contact(flyer,true)
    check(flyer.kind=="Cycler" and s.player.v.y>10.,"first stomp removes wings")
    s.begin(4)
    at(s,Vector3(0,0,-18.6))
    wait_for(s,.65)
    check(s.status=="dead" and s.death_cause=="lava" and s.lives==2,"lava takes a life")
    s.begin(4)
    var hot=s.course.rotors[0].points[2]
    at(s,hot-Vector3.UP*.43)
    s.keep_hazards(s.STEP)
    check(s.status=="dead","fire contact")
    s.begin(4,{"state":2})
    at(s,s.course.rotors[0].points[2]-Vector3.UP*.43)
    s.keep_hazards(s.STEP)
    s.keep_hazards(s.STEP)
    check(s.state==0 and s.immunity>1. and s.status=="play","temporary immunity on hit")
    s.begin(4)
    at(s,Vector3(0,5,-183))
    s.player.grounded=false
    s.tick()
    check(s.status=="play","switch requires contact")
    wait_for(s,1.)
    check(s.status=="goal","landing on switch")
    s.begin(4)
    at(s,Vector3(0,0,-148))
    wait_for(s,1.7)
    check(s.warned and s.embers.size()==1,"guard attack")
    s.respawn()
    check(not s.warned and s.hp==5 and s.embers.is_empty() and not s.course.bridge[0].gone,"reset guardian")
    s.begin(4,{"lives":1})
    s.die("test")
    wait_for(s,2.1)
    check(s.status=="over" and s.lives==0,"game over")
    s.begin(4,s.entry)
    check(s.lives==1 and s.hp==5 and s.status=="play","new attempt")

func _init():
    var s=Sim.new()
    var carry={"score":1337,"lives":5,"state":2,"coins":33}
    for i in range(1,5):
        s.begin(i,carry)
        check(s.stage==i and s.carry_over()==carry,"carry")
        check(s.course.rings.size()==4,"four prisms")
        wait_for(s,.5)
        check(s.player.grounded and s.player.p.y==0 and s.status=="play","safe spawn")
        s.checkpoint=true
        s.die("pit")
        wait_for(s,2.6)
        check(s.player.grounded and s.player.p.distance_to(s.course.respawn_at)<.05 and s.lives==4 and s.state==0,"checkpoint")
        print("S",i,"   platforms ",s.course.fixed.size(),"   coins ",s.course.gold.size(),"   spawns ",s.foes.size())
    portals(s)
    challenges(s)
    s.begin(3)
    check(s.course.gold.size()==23,"orchard count")
    for p in s.course.gold:
        at(s,p.p-Vector3.UP)
        s.explore(s.player)
    check(s.found==23 and s.coins==23 and s.lives==4,"harvest")
    for ring in s.course.rings:
        at(s,ring.p)
        s.explore(s.player)
    check(s.medals==4 and s.lives==5,"full collection")
    s.respawn()
    check(s.found==23 and s.medals==4 and s.course.rings[0].taken,"no repeat reward on death")
    s.begin(3)
    check(s.medals==0 and not s.course.rings[0].taken and s.found==0,"restart pickups")
    for lift in s.course.lifts:
        at(s,Vector3(lift.body.p.x,lift.body.top,lift.body.p.z))
        wait_for(s,5.)
        check(s.player.grounded and s.player.p.distance_to(lift.body.p+Vector3.UP*.37)<.02,"lift carries player through full cycle")
    s.begin(4)
    for b in s.course.blocks:
        if b.loot=="hidden":
            check(b.hidden,"hidden block")
            s.hit(b)
            check(not b.hidden and b.kind=="Used","reveal block")
    check(s.coins==6,"six secrets")
    at(s,Vector3(0,0,-182.5))
    s.tick()
    wait_for(s,8.2)
    check(s.status=="won" and s.course.bridge.all(func(piece):return not piece.gone) and s.guardian.p.y>12.,"rail recharged and sentry recalled")
    s.begin(1)
    check(s.course.fixed.size()==s.coast.fixed.size(),"first level restored")
    var pod=s.course.blocks[0]
    var top=pod.top
    s.hit(pod)
    check(pod.kind=="Used" and pod.discharge==1. and pod.top==top,"pod opens in place")
    check(s.drops.size()==1 and s.drops[0].kind=="Shield","charged pod releases one shield")
    wait_for(s,.5)
    check(pod.discharge==0. and pod.top==top,"shell sealed")
    s.hit(pod)
    check(pod.discharge==0. and s.drops.size()==1,"empty shell stays dark")
    var repeat=s.course.blocks.filter(func(b):return b.loot=="multi")[0]
    var sparks=s.coins
    s.hit(repeat)
    wait_for(s,.24)
    s.hit(repeat)
    check(s.coins==sparks+2 and repeat.kind!="Used" and repeat.discharge==1.,"multi-charge pod reopens")
    s.course.reset()
    check(repeat.discharge==0. and pod.kind=="Relay" and pod.hits==0,"reset restores power")
    print("World   ",passed," passed, ",failed," failed")
    quit(int(failed>0))
