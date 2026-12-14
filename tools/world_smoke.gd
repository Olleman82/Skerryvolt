extends SceneTree

func _init():
    call_deferred("test")

func test():
    var g=preload("res://main.tscn").instantiate()
    root.add_child(g)
    await process_frame
    if g.tester!="smoke":
        push_error("Use -- --qa=smoke to isolate the test from player saves")
        quit(1)
        return
    var old=ConfigFile.new()
    var path="res://../work/qa-legacy.cfg"
    old.set_value("settings","music",35)
    old.set_value("best","routes",{"land":42.2})
    old.set_value("best","score",42000)
    if old.save(path)!=OK or not g.load_progress(path) or g.settings.music!=35 or g.top_score!=42000 or not g.resume_from.is_empty() or g.records.land!=42.2:
        push_error("legacy save load")
    old.set_value("world","resume",{"stage":4,"carry":{"lives":0}})
    if old.save(path)!=OK or not g.load_progress(path) or not g.resume_from.is_empty():
        push_error("invalid resume accepted")
    old.set_value("world","stars",{1:4,2:-2,3:"oops",4:70})
    old.set_value("world","resume",["bad"])
    old.set_value("best","routes",{"land":42.2,"warp":"missing","bad":-1})
    old.set_value("best","score","missing")
    if old.save(path)!=OK or not g.load_progress(path) or g.collected_stars()!=4 or not g.resume_from.is_empty() or g.records!={"land":42.2} or g.top_score!=0:
        push_error("bad record sanitization")
    print("SAVES old settings and scores preserved, invalid resume discarded")
    for level in [2,3,4,1]:
        g.start(level)
        for i in 12:
            g.sim.tick(Vector2.UP)
            g.render_frame(.016)
        print("SCENE ",g.island.course.stage," ",g.island.zone," ",g.island.movers.size())
        g.sim.finish()
        for i in 18:
            for j in 60:g.sim.tick()
            g.render_frame(.016)
        print("RESULT ",g.sim.status)
        if g.sim.status!="won":
            quit(1)
            return
        await process_frame
    g.set_mode("menu")
    g.render_frame(.02)
    g.sound.shutdown()
    await process_frame
    quit()
