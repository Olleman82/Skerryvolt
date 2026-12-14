extends SceneTree

const Sim=preload("res://src/simulation.gd")
const Run=preload("res://src/world_run.gd")
const Journal=preload("res://src/journal.gd")
var bad=0

func test(n,key,extra):
    var s=Sim.new()
    var pilot=Run.new(n,key)
    var entry={"state":2} if key=="fire" else ({"state":1} if key=="early" else {})
    s.begin(n,entry)
    s.events.clear()
    var tape=Journal.new()
    s.journal=tape
    var last=""
    var seen={}
    for i in 14500:
        pilot.action(s)
        for ev in s.events:
            seen[ev[0]]=true
            if ev[0] in ["die","hurt","alarm","damage","cellar","roof","surface","checkpoint","spit","won","land","medal","reveal","power"]:
                last="     "+ev[0]+" "+str(ev[2])+" "+str(s.player.p.snapped(Vector3.ONE*.01))+"  at %.2f"%s.elapsed
                pilot.log.append(last)
        s.events.clear()
        if s.status in ["won","dead"] or pilot.error!="":break
        if pilot.index>=pilot.commands.size() and s.status=="play":break
    var good=s.status=="won" and s.lives>=3 and (key!="fire" or s.launched)
    if key=="fire":good=good and not s.course.bridge[0].gone
    if key=="power":good=good and s.launched and seen.has("power") and not s.course.bridge[0].gone
    if key in ["crystals","branches","treasure"]:good=good and s.medals==4 and s.lives>3
    if key=="treasure":good=good and s.coins==6
    if key=="keep":good=good and seen.has("recharge") and not s.course.bridge[0].gone and not s.launched
    if key=="loop":good=good and s.route=="Grotto loop" and s.pearl_taken and s.lives==4
    if key=="early":good=good and seen.has("break") and seen.has("roof")
    if key=="late":good=good and seen.has("roof") and s.next_stage==3
    if key=="orchard":good=good and s.lives==4 and s.found==23
    if key=="harvest":good=good and s.lives==5 and s.found==23 and s.medals==4 and seen.has("harvest") and seen.has("collection")
    if key=="vault":good=good and seen.has("cellar") and s.coins==23 and s.found==4
    if good and not extra:
        var clone=Sim.new()
        clone.begin(n,entry)
        while tape.advance(clone):clone.events.clear()
        good=clone.status==s.status and clone.carry_over()==s.carry_over() and clone.route_key()==s.route_key() and clone.next_stage==s.next_stage
    print("S%d  %-8s  %s  s=%.2f x=%.2f y=%.2f  %s %s  %d coins  %d stars  %s"%[n,key,"OK" if good else "FAIL",-s.player.p.z,s.player.p.x,s.player.p.y,s.status,s.death_cause,s.coins,s.medals,s.route_label() if good else pilot.error])
    if not good:bad+=1
    if (not good or extra):
        for line in pilot.log.slice(0 if extra else maxi(0,pilot.log.size()-4)):print(line)
        if pilot.index<pilot.commands.size():print("     target ",pilot.commands[pilot.index])
func _init():
    var config=OS.get_cmdline_user_args()
    for path in [[2,"normal"],[2,"vault"],[2,"sky"],[2,"skip"],[2,"swim"],[2,"roof"],[2,"loop"],[2,"early"],[2,"late"],[3,"orchard"],[3,"harvest"],[4,"keep"],[4,"fire"],[2,"crystals"],[3,"branches"],[4,"treasure"],[4,"power"]]:
        if not config.is_empty() and not path[1] in config:continue
        test(path[0],path[1],not config.is_empty())
    print("Routes failed ",bad)
    quit(int(bad>0))
