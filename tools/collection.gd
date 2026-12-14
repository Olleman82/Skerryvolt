extends SceneTree
# Carry the result of the four-island route into the other three stages,
# then read it back in a fresh process. Player saves are never opened.
const Journal=preload("res://src/journal.gd")
const Run=preload("res://src/world_run.gd")
const TEST_SAVE="res://../work/qa/full-collection.cfg"
var failed=0
var g

func _init():
    call_deferred("run")

func require(ok,description):
    if not ok:
        push_error(description)
        failed+=1
    return ok

func collect():
    g.start()
    var bay=Run.new(1,"islands")
    for step in 14500:
        bay.action(g.sim)
        g.receive()
        if g.sim.status in ["won","dead","over"] or bay.error!="":break
    for i in range(1,5):
        if i>1:
            var prev=g.sim.carry_over()
            g.end_delay=1.
            g.choose("advance")
            if not require(g.sim.stage==i and g.sim.entry==prev and g.campaign,"Carry on stage "+str(i)):return
            var pilot=Run.new(i,["","","crystals","branches","treasure"][i])
            for tick in 14500:
                pilot.action(g.sim)
                g.receive()
                if g.sim.status in ["won","dead","over"] or pilot.error!="":break
        print("COLLECT S",i," ",g.sim.status," ",g.sim.medals,"/4 ",g.sim.carry_over()," route ",g.sim.route_label())
        if not require(g.sim.status=="won" and g.sim.medals==4 and g.best_stars.get(i)==4,"Prisms on S"+str(i)):return
        require(g.sim.lives==3+i,"One extra life per stage")
        require(g.completed==((1<<i)-1),"Correct completion mask")
        if i<4:
            require(g.resume_from.get("stage")==i+1 and g.resume_from.get("carry")==g.sim.carry_over(),"Progress updates on finish")
            require(g.write_progress(TEST_SAVE),"Store level for re-open")
        else:
            require(g.resume_from.is_empty(),"Clear resume on completion")
    require(g.collected_stars()==16,"Prism total")
    if failed==0:print("COLLECTION 16/16, no deaths, 7 lives")

func resume():
    if not require(g.load_progress(TEST_SAVE),"Re-open S4 save"):return
    if not require(g.completed==7 and g.resume_from.get("stage")==4,"Load S4 from disk"):return
    for i in [1,2,3]:
        require(g.best_stars.get(i)==4,"Re-open prism count")
    g.choose("start")
    require(g.sim.stage==4 and g.campaign and g.sim.lives==6 and g.sim.score==g.top_score and g.sim.carry_over()==g.resume_from.carry,"Restored inventory")
    var pilot=Run.new(4,"treasure")
    for step in 14500:
        pilot.action(g.sim)
        g.receive()
        if g.sim.status in ["won","over","dead"] or pilot.error!="":break
    require(g.sim.status=="won" and g.sim.lives==7 and g.completed==15 and g.collected_stars()==16 and g.resume_from.is_empty(),"Finish restored campaign")
    if failed==0:print("RESUMED in second process, 16/16 prisms, final score ",g.sim.score)

func run():
    var args=OS.get_cmdline_user_args()
    if not "--qa=smoke" in args:
        push_error("Use -- --qa=smoke")
        quit(1)
        return
    g=preload("res://main.tscn").instantiate()
    root.add_child(g)
    await process_frame
    if "--resume" in args:resume()
    else:collect()
    g.sound.shutdown()
    await process_frame
    quit(int(failed>0))
